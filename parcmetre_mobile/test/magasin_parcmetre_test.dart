import 'package:flutter_test/flutter_test.dart';
import 'package:parcmetre_mobile/models/config_parcmetre.dart';
import 'package:parcmetre_mobile/models/donnees_parcmetre.dart';
import 'package:parcmetre_mobile/state/magasin_parcmetre.dart';
import 'package:parcmetre_mobile/state/stockage.dart';

Future<MagasinParcmetre> magasinNeuf([Stockage? stockage]) async {
  final magasin = MagasinParcmetre(stockage ?? StockageMemoire());
  await magasin.charger();
  return magasin;
}

void main() {
  group('Table Config', () {
    test('les valeurs par défaut respectent le cahier des charges', () {
      const config = ConfigParcmetre.defaut;
      expect(config.prixMinuteMillimes, 10);
      expect(config.timeOutSecondes, 60);
      expect(config.montantMinMillimes, 1000);
      expect(config.etat, EtatParcmetre.enService);
      expect(config.adresseIp, '10.10.2.25');
      expect(config.zone, 'Lafayette');
      expect(config.commune, 'Municipalité de Tunis');
    });

    test('l\'assainissement borne le prix et le time-out', () {
      final assainie = const ConfigParcmetre(
        prixMinuteMillimes: 0,
        timeOutSecondes: 1,
        montantMinMillimes: -200,
        etat: EtatParcmetre.enService,
        adresseIp: '  ',
        latitude: 36.8,
        longitude: 10.1,
        zone: '',
        commune: '',
      ).assainie();

      expect(assainie.prixMinuteMillimes, 1);
      expect(assainie.timeOutSecondes, 5);
      expect(assainie.montantMinMillimes, 0);
      expect(assainie.adresseIp, ConfigParcmetre.defaut.adresseIp);
      expect(assainie.zone, ConfigParcmetre.defaut.zone);
      expect(assainie.commune, ConfigParcmetre.defaut.commune);
    });
  });

  group('Insertion de pièces', () {
    test('la première pièce ouvre une session numérotée 1', () async {
      final magasin = await magasinNeuf();
      expect(magasin.sessionCourante, isNull);

      expect(magasin.insererPiece(500), isTrue);

      final session = magasin.sessionCourante!;
      expect(session.id, 1);
      expect(session.montantMillimes, 500);
      expect(session.acheve, isFalse);
      expect(magasin.donnees.sessions, isEmpty);
    });

    test('les pièces suivantes s\'ajoutent au montant', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(500);
      magasin.insererPiece(200);
      magasin.insererPiece(1000);

      expect(magasin.sessionCourante!.montantMillimes, 1700);
      expect(magasin.sessionCourante!.dureeMinutes(10), 170);
    });

    test('insertion refusée si le parcmètre est hors service', () async {
      final magasin = await magasinNeuf();
      magasin.majConfiguration(
        magasin.config.copyWith(etat: EtatParcmetre.horsService),
      );

      expect(magasin.acceptePieces, isFalse);
      expect(magasin.insererPiece(1000), isFalse);
      expect(magasin.sessionCourante, isNull);
    });

    test('insertion refusée si la bobine de tickets est vide', () async {
      final magasin = await magasinNeuf();
      // 250 validations vident la bobine.
      for (var i = 0; i < DonneesParcmetre.stockMax; i++) {
        magasin.insererPiece(1000);
        magasin.valider();
      }
      expect(magasin.donnees.stockTickets, 0);
      expect(magasin.acceptePieces, isFalse);
      expect(magasin.insererPiece(1000), isFalse);
    });
  });

  group('Bouton rouge : annulation', () {
    test('la session est détruite et n\'est pas enregistrée', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(1000);

      expect(magasin.annuler(), isTrue);
      expect(magasin.sessionCourante, isNull);
      expect(magasin.donnees.sessions, isEmpty);
      expect(magasin.donnees.encaisseMillimes, 0);
      expect(magasin.donnees.stockTickets, DonneesParcmetre.stockMax);
    });
  });

  group('Bouton vert : validation', () {
    test('refusée sous le montant minimum', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(500);

      expect(magasin.montantMinimumAtteint, isFalse);
      expect(magasin.valider(), isFalse);
      expect(magasin.sessionCourante, isNotNull);
    });

    test('enregistre la session achevée, encaisse et consomme un ticket', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(500);
      magasin.insererPiece(1000);

      expect(magasin.montantMinimumAtteint, isTrue);
      expect(magasin.valider(), isTrue);

      expect(magasin.sessionCourante, isNull);
      final sessions = magasin.donnees.sessions;
      expect(sessions, hasLength(1));
      expect(sessions.single.id, 1);
      expect(sessions.single.montantMillimes, 1500);
      expect(sessions.single.acheve, isTrue);
      expect(magasin.donnees.encaisseMillimes, 1500);
      expect(magasin.donnees.stockTickets, DonneesParcmetre.stockMax - 1);
    });

    test('la session suivante reçoit l\'identifiant 2', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(1000);
      magasin.valider();
      magasin.insererPiece(1000);

      expect(magasin.sessionCourante!.id, 2);
    });
  });

  group('Time-out', () {
    test('enregistre la session comme inachevée et encaisse l\'argent', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(800);

      expect(magasin.expirer(), isTrue);

      final session = magasin.donnees.sessions.single;
      expect(session.acheve, isFalse);
      expect(session.montantMillimes, 800);
      expect(magasin.donnees.encaisseMillimes, 800);
      expect(magasin.donnees.stockTickets, DonneesParcmetre.stockMax);
      expect(magasin.sessionCourante, isNull);
    });
  });

  group('Administration', () {
    test('le code par défaut est 1234', () async {
      final magasin = await magasinNeuf();
      expect(magasin.verifierCodeAdmin('1234'), isTrue);
      expect(magasin.verifierCodeAdmin('0000'), isFalse);
    });

    test('la caisse concorde avec la somme des sessions', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(1000);
      magasin.valider();
      magasin.insererPiece(2000);
      magasin.valider();
      magasin.insererPiece(700);
      magasin.expirer();

      expect(magasin.donnees.sommeSessionsMillimes, 3700);
      expect(magasin.donnees.encaisseMillimes, 3700);
      expect(magasin.donnees.caisseConcorde, isTrue);
    });

    test('le vidage de caisse remet l\'encaissé à zéro', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(1000);
      magasin.valider();

      expect(magasin.viderCaisse(), isTrue);
      expect(magasin.donnees.encaisseMillimes, 0);
      expect(magasin.donnees.nbVidages, 1);
      expect(magasin.donnees.dernierVidage, isNotNull);
      // Une fois la caisse vidée, la caisse ne concorde plus avec
      // l'historique conservé : c'est attendu avant réinitialisation.
      expect(magasin.donnees.caisseConcorde, isFalse);

      expect(magasin.viderCaisse(), isFalse);
    });

    test('la réinitialisation exige une caisse vide', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(1000);
      magasin.valider();

      expect(magasin.reinitialiser(), isFalse);

      magasin.viderCaisse();
      expect(magasin.reinitialiser(), isTrue);
      expect(magasin.donnees.sessions, isEmpty);
      expect(magasin.donnees.encaisseMillimes, 0);
      expect(magasin.donnees.nbReinitialisations, 1);
      expect(magasin.donnees.stockTickets, DonneesParcmetre.stockMax);
    });

    test('la réinitialisation est refusée pendant une session ouverte', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(300);

      expect(magasin.reinitialiser(), isFalse);
    });

    test('le remplacement de bobine recharge le stock', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(1000);
      magasin.valider();
      expect(magasin.donnees.stockTickets, DonneesParcmetre.stockMax - 1);

      expect(magasin.remplacerBobine(), isTrue);
      expect(magasin.donnees.stockTickets, DonneesParcmetre.stockMax);
      expect(magasin.remplacerBobine(), isFalse);
    });
  });

  group('Messagerie', () {
    test('un message publié par l\'admin est destiné au client', () async {
      final magasin = await magasinNeuf();
      expect(magasin.publierMessageAuClient('   '), isFalse);
      expect(magasin.publierMessageAuClient('Maintenance jeudi'), isTrue);

      final message = magasin.dernierMessageClient!;
      expect(message.texteLibre, 'Maintenance jeudi');
      expect(message.lu, isFalse);
      // Un message destiné au client ne compte pas dans la cloche admin.
      expect(magasin.messagesNonLus, 0);
    });

    test('un time-out génère un message système non lu', () async {
      final magasin = await magasinNeuf();
      magasin.insererPiece(800);
      magasin.expirer();

      expect(magasin.messages, hasLength(1));
      expect(magasin.messages.single.libelleCle, 'msgSessionExpiree');
      expect(magasin.messagesNonLus, 1);

      magasin.marquerToutLu();
      expect(magasin.messagesNonLus, 0);

      expect(magasin.supprimerMessage(magasin.messages.single.id), isTrue);
      expect(magasin.messages, isEmpty);
    });
  });

  group('Dépannage', () {
    test('la panne passe hors service et ouvre un arrêt', () async {
      final magasin = await magasinNeuf();
      expect(magasin.declarerPanne('Monnayeur bloqué'), isTrue);

      expect(magasin.config.etat, EtatParcmetre.horsService);
      expect(magasin.acceptePieces, isFalse);
      expect(magasin.arretOuvert, isNotNull);
      expect(magasin.arretOuvert!.motif, 'Monnayeur bloqué');
      expect(magasin.declarerPanne('Deuxième panne'), isFalse);
      expect(magasin.donnees.arrets, hasLength(1));
    });

    test('la remise en service clôt l\'arrêt en cours', () async {
      final magasin = await magasinNeuf();
      magasin.declarerPanne('Carte électronique');

      expect(magasin.retablirService('Carte remplacée'), isTrue);
      expect(magasin.config.etat, EtatParcmetre.enService);
      expect(magasin.acceptePieces, isTrue);
      expect(magasin.arretOuvert, isNull);
      expect(magasin.donnees.arrets.single.fin, isNotNull);
      expect(magasin.donnees.arrets.single.motif, 'Carte remplacée');
      // Un message pour la panne, un pour la remise en service.
      expect(magasin.messagesNonLus, 2);
    });
  });

  group('Compteur GPS (Cgps)', () {
    test('seul un changement de coordonnées compte comme relevé', () async {
      final magasin = await magasinNeuf();
      expect(magasin.nbRelevesGps, 0);

      magasin.majConfiguration(
        magasin.config.copyWith(etat: EtatParcmetre.horsService),
      );
      expect(magasin.nbRelevesGps, 0);

      magasin.majConfiguration(magasin.config.copyWith(latitude: 36.9));
      expect(magasin.nbRelevesGps, 1);

      magasin.majConfiguration(magasin.config.copyWith(latitude: 36.9));
      expect(magasin.nbRelevesGps, 1);
    });
  });

  group('Persistance', () {
    test('l\'état est sauvegardé puis rechargé', () async {
      final stockage = StockageMemoire();
      final premier = await magasinNeuf(stockage);
      premier.insererPiece(1200);
      premier.valider();

      final second = await magasinNeuf(stockage);
      expect(second.donnees.sessions, hasLength(1));
      expect(second.donnees.sessions.single.montantMillimes, 1200);
      expect(second.donnees.sessions.single.acheve, isTrue);
      expect(second.donnees.encaisseMillimes, 1200);
      expect(second.donnees.config.prixMinuteMillimes, 10);
    });

    test('la messagerie et l\'historique des arrêts sont persistés', () async {
      final stockage = StockageMemoire();
      final premier = await magasinNeuf(stockage);
      expect(premier.etatRestaure, isFalse);

      premier.declarerPanne('Test');
      premier.retablirService('');
      premier.publierMessageAuClient('Bonjour');

      final second = await magasinNeuf(stockage);
      expect(second.etatRestaure, isTrue);
      expect(second.donnees.messages, hasLength(3));
      expect(second.dernierMessageClient?.texteLibre, 'Bonjour');
      expect(second.donnees.arrets, hasLength(1));
      expect(second.donnees.arrets.single.fin, isNotNull);
    });

    test('des données corrompues retombent sur la configuration par défaut', () async {
      final second = await magasinNeuf(StockageMemoire('{ceci n\'est pas du json'));
      expect(second.donnees.sessions, isEmpty);
      expect(second.donnees.config.prixMinuteMillimes, 10);
    });
  });
}
