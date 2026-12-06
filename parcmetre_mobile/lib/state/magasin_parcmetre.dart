import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../i18n/traductions.dart';
import '../models/arret.dart';
import '../models/config_parcmetre.dart';
import '../models/donnees_parcmetre.dart';
import '../models/message.dart';
import '../models/session.dart';
import '../utils/formats.dart';
import 'stockage.dart';

/// Magasin central de l'application (ChangeNotifier) : contient l'état
/// persistant, la session en cours et toutes les règles de gestion du
/// cahier des charges.
class MagasinParcmetre extends ChangeNotifier {
  MagasinParcmetre(this._stockage);

  final Stockage _stockage;

  DonneesParcmetre _donnees = DonneesParcmetre.initiales();
  Session? _sessionCourante;
  bool _etatRestaure = false;

  DonneesParcmetre get donnees => _donnees;
  ConfigParcmetre get config => _donnees.config;

  /// Langue de l'interface.
  Langue get langue => _donnees.langue;

  /// L'état a-t-il été relu depuis le stockage (relance de l'application) ?
  bool get etatRestaure => _etatRestaure;

  /// Journal de la messagerie.
  List<Message> get messages => _donnees.messages;

  /// Historique des arrêts.
  List<Arret> get arrets => _donnees.arrets;

  /// Compteur Cgps : nombre de relevés GPS enregistrés.
  int get nbRelevesGps => _donnees.nbRelevesGps;

  /// Messages adressés à l'administration et encore non lus (badge).
  int get messagesNonLus =>
      _donnees.messages.where((m) => !m.lu && !m.pourClient).length;

  /// Dernier message publié par l'administrateur pour le client.
  Message? get dernierMessageClient {
    for (final message in _donnees.messages.reversed) {
      if (message.pourClient) return message;
    }
    return null;
  }

  /// Arrêt (panne) encore ouvert, s'il y en a un.
  Arret? get arretOuvert {
    for (final arret in _donnees.arrets.reversed) {
      if (arret.enCours) return arret;
    }
    return null;
  }

  /// Changement de langue : l'interface est reconstruite immédiatement et le
  /// choix est persisté avec le reste de l'état.
  void changerLangue(Langue nouvelle) {
    if (_donnees.langue == nouvelle) return;
    _donnees = _donnees.copyWith(langue: nouvelle);
    notifyListeners();
    _sauvegarder();
  }

  /// Au premier lancement, l'interface suit la langue du téléphone.
  void appliquerLangueAppareil(String? code) {
    final langue = langueDepuisCode(code);
    if (_donnees.langue == langue) return;
    _donnees = _donnees.copyWith(langue: langue);
    notifyListeners();
    _sauvegarder();
  }

  /// Session ouverte (non encore validée ni annulée).
  Session? get sessionCourante => _sessionCourante;

  /// Le parcmètre accepte-t-il des pièces ?
  /// Il faut être « En service » ET avoir des tickets sur la bobine.
  bool get acceptePieces =>
      _donnees.config.enService && _donnees.stockTickets > 0;

  /// Montant minimum atteint pour pouvoir valider ?
  bool get montantMinimumAtteint {
    final session = _sessionCourante;
    if (session == null) return false;
    return session.montantMillimes >= _donnees.config.montantMinMillimes;
  }

  // ---------------------------------------------------------------------------
  // Chargement / sauvegarde
  // ---------------------------------------------------------------------------

  Future<void> charger() async {
    try {
      final brut = await _stockage.lire();
      if (brut != null && brut.isNotEmpty) {
        final json = jsonDecode(brut);
        if (json is Map) {
          _donnees = DonneesParcmetre.fromJson(Map<String, dynamic>.from(json));
          _etatRestaure = true;
        }
      }
    } catch (_) {
      // Données illisibles : on repart sur la configuration par défaut.
      _donnees = DonneesParcmetre.initiales();
    }
    notifyListeners();
  }

  Future<void> _sauvegarder() async {
    try {
      await _stockage.ecrire(jsonEncode(_donnees.toJson()));
    } catch (_) {
      // Une erreur de persistance ne doit jamais bloquer le parcmètre.
    }
  }

  int _prochainId() {
    var max = 0;
    for (final session in _donnees.sessions) {
      if (session.id > max) max = session.id;
    }
    return max + 1;
  }

  int _prochainIdMessage() {
    var max = 0;
    for (final message in _donnees.messages) {
      if (message.id > max) max = message.id;
    }
    return max + 1;
  }

  int _prochainIdArret() {
    var max = 0;
    for (final arret in _donnees.arrets) {
      if (arret.id > max) max = arret.id;
    }
    return max + 1;
  }

  /// Ajoute un message au journal sans notifier (l'appelant notifie).
  void _journaliser({
    String? cle,
    List<String> arguments = const <String>[],
    String? texte,
    bool pourClient = false,
  }) {
    final message = Message(
      id: _prochainIdMessage(),
      dateHeure: DateTime.now(),
      libelleCle: cle,
      arguments: arguments,
      texteLibre: texte,
      lu: false,
      pourClient: pourClient,
    );
    final journal = <Message>[..._donnees.messages, message];
    final borne = journal.length > DonneesParcmetre.maxMessages
        ? journal.sublist(journal.length - DonneesParcmetre.maxMessages)
        : journal;
    _donnees = _donnees.copyWith(messages: borne);
  }

  // ---------------------------------------------------------------------------
  // Activité client
  // ---------------------------------------------------------------------------

  /// Insertion d'une pièce. La première pièce ouvre une nouvelle session.
  /// Retourne false si le parcmètre refuse la pièce.
  bool insererPiece(int montantMillimes) {
    if (montantMillimes <= 0 || !acceptePieces) return false;

    final courante = _sessionCourante;
    if (courante == null) {
      _sessionCourante = Session(
        id: _prochainId(),
        dateHeure: DateTime.now(),
        montantMillimes: montantMillimes,
        acheve: false,
      );
    } else {
      _sessionCourante = courante.copyWith(
        montantMillimes: courante.montantMillimes + montantMillimes,
      );
    }
    notifyListeners();
    return true;
  }

  /// Bouton rouge : annulation. L'argent est restitué et la session
  /// n'est pas enregistrée dans la table.
  bool annuler() {
    if (_sessionCourante == null) return false;
    _sessionCourante = null;
    notifyListeners();
    return true;
  }

  /// Bouton vert : validation. Un ticket est imprimé, l'argent est encaissé
  /// et la session est enregistrée comme achevée.
  bool valider() {
    final session = _sessionCourante;
    if (session == null) return false;
    if (session.montantMillimes < _donnees.config.montantMinMillimes) {
      return false;
    }

    final stock =
        _donnees.stockTickets > 0 ? _donnees.stockTickets - 1 : 0;
    _donnees = _donnees.copyWith(
      sessions: [..._donnees.sessions, session.copyWith(acheve: true)],
      encaisseMillimes: _donnees.encaisseMillimes + session.montantMillimes,
      stockTickets: stock,
    );
    // Bobine épuisée : le message alimente la cloche de l'administration.
    if (stock == 0) _journaliser(cle: Cle.msgBobineVide.name);
    _sessionCourante = null;
    notifyListeners();
    _sauvegarder();
    return true;
  }

  /// Fin du time-out sans réaction du client : l'argent est encaissé et la
  /// session est enregistrée comme inachevée.
  bool expirer() {
    final session = _sessionCourante;
    if (session == null) return false;

    _donnees = _donnees.copyWith(
      sessions: [..._donnees.sessions, session.copyWith(acheve: false)],
      encaisseMillimes: _donnees.encaisseMillimes + session.montantMillimes,
    );
    _journaliser(
      cle: Cle.msgSessionExpiree.name,
      arguments: [formatDT(session.montantMillimes)],
    );
    _sessionCourante = null;
    notifyListeners();
    _sauvegarder();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Messagerie
  // ---------------------------------------------------------------------------

  /// Publie un message libre de l'administrateur sur l'écran client.
  bool publierMessageAuClient(String texte) {
    final propre = texte.trim();
    if (propre.isEmpty) return false;
    _journaliser(texte: propre, pourClient: true);
    notifyListeners();
    _sauvegarder();
    return true;
  }

  /// Marque tous les messages comme lus.
  void marquerToutLu() {
    if (!_donnees.messages.any((m) => !m.lu)) return;
    _donnees = _donnees.copyWith(
      messages: [
        for (final message in _donnees.messages)
          message.lu ? message : message.copyWith(lu: true),
      ],
    );
    notifyListeners();
    _sauvegarder();
  }

  /// Supprime un message du journal.
  bool supprimerMessage(int id) {
    final restants =
        _donnees.messages.where((m) => m.id != id).toList(growable: false);
    if (restants.length == _donnees.messages.length) return false;
    _donnees = _donnees.copyWith(messages: restants);
    notifyListeners();
    _sauvegarder();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Activité administration
  // ---------------------------------------------------------------------------

  bool verifierCodeAdmin(String code) => code.trim() == _donnees.codeAdmin;

  /// Mise à jour de la table Config par l'administrateur.
  /// Un changement des coordonnées GPS compte comme un nouveau relevé (Cgps).
  void majConfiguration(ConfigParcmetre nouvelle) {
    final assainie = nouvelle.assainie();
    final releve = assainie.latitude != _donnees.config.latitude ||
        assainie.longitude != _donnees.config.longitude;
    _donnees = _donnees.copyWith(
      config: assainie,
      nbRelevesGps: releve ? _donnees.nbRelevesGps + 1 : _donnees.nbRelevesGps,
    );
    notifyListeners();
    _sauvegarder();
  }

  /// Dépannage : déclare la panne, passe le parcmètre hors service et ouvre
  /// un arrêt dans l'historique.
  bool declarerPanne(String motif) {
    if (!_donnees.config.enService) return false;
    final propre = motif.trim().isEmpty ? 'Panne signalée' : motif.trim();
    final arret = Arret(
      id: _prochainIdArret(),
      debut: DateTime.now(),
      motif: propre,
    );
    _donnees = _donnees.copyWith(
      config: _donnees.config.copyWith(etat: EtatParcmetre.horsService),
      arrets: [..._donnees.arrets, arret],
    );
    _journaliser(cle: Cle.msgPanne.name, arguments: [propre]);
    notifyListeners();
    _sauvegarder();
    return true;
  }

  /// Dépannage : remet le parcmètre en service et clôt l'arrêt en cours.
  bool retablirService(String motif) {
    final ouvert = arretOuvert;
    if (ouvert == null) return false;
    final propre = motif.trim();
    _donnees = _donnees.copyWith(
      config: _donnees.config.copyWith(etat: EtatParcmetre.enService),
      arrets: [
        for (final arret in _donnees.arrets)
          arret.id == ouvert.id
              ? Arret(
                  id: arret.id,
                  debut: arret.debut,
                  motif: propre.isEmpty ? arret.motif : propre,
                  fin: DateTime.now(),
                )
              : arret,
      ],
    );
    _journaliser(cle: Cle.msgRemiseEnService.name);
    notifyListeners();
    _sauvegarder();
    return true;
  }

  /// Vidage de caisse : l'administrateur a retiré l'argent physiquement.
  /// Retourne false si la caisse est déjà vide.
  bool viderCaisse() {
    if (_donnees.encaisseMillimes <= 0) return false;
    // Un écart entre la caisse et l'historique est signalé avant remise à zéro.
    if (!_donnees.caisseConcorde) {
      _journaliser(cle: Cle.msgEcartDetecte.name);
    }
    _donnees = _donnees.copyWith(
      encaisseMillimes: 0,
      dernierVidage: DateTime.now(),
      nbVidages: _donnees.nbVidages + 1,
    );
    notifyListeners();
    _sauvegarder();
    return true;
  }

  /// Réinitialisation de la machine, autorisée uniquement après vidage.
  bool reinitialiser() {
    if (_donnees.encaisseMillimes > 0) return false;
    if (_sessionCourante != null) return false;
    _donnees = _donnees.copyWith(
      sessions: <Session>[],
      encaisseMillimes: 0,
      dernierVidage: DateTime.now(),
      stockTickets: DonneesParcmetre.stockMax,
      nbReinitialisations: _donnees.nbReinitialisations + 1,
    );
    _journaliser(cle: Cle.msgMachineReinitialisee.name);
    notifyListeners();
    _sauvegarder();
    return true;
  }

  /// Maintenance : remplacement de la bobine de tickets.
  bool remplacerBobine() {
    if (_donnees.stockTickets >= DonneesParcmetre.stockMax) return false;
    _donnees = _donnees.copyWith(stockTickets: DonneesParcmetre.stockMax);
    _journaliser(cle: Cle.msgBobineRemplacee.name);
    notifyListeners();
    _sauvegarder();
    return true;
  }
}
