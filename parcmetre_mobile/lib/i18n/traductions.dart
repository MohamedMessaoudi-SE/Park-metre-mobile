import 'package:flutter/widgets.dart';

import '../models/config_parcmetre.dart';
import '../state/scope.dart';
import 'langue.dart';

export 'langue.dart';

/// Clés de traduction de l'interface (français / anglais).
enum Cle {
  appTitre,
  ongletClient,
  ongletAdministration,

  // Activité client
  parcometre,
  ticketsEpuises,
  etatEnService,
  etatHorsService,
  fenteOuverte,
  fenteFermee,
  aideGlisser,
  insertionImpossible,
  boutonAnnuler,
  boutonValider,
  inserezPiece,
  montantInsere,
  dureeAchetee,
  minimumRequis,
  tarif,
  alerteDans,
  bandeAlerteTitre,
  bandeAlerteTexte,
  sessionNumero,
  sessionOuverteA,
  msgSignalEnCours,
  msgBobineVide,
  msgHorsService,
  msgPieceRefusee,
  msgTransactionAnnulee,
  msgMontantInsuffisant,
  msgSessionExpiree,
  msgStockFaible,

  // Activité administration
  accesControle,
  saisirCode,
  champCodePin,
  codeIncorrect,
  seConnecter,
  seDeconnecter,
  ongletEncaissements,
  ongletConfiguration,
  ongletMaintenance,

  // Tableau de bord
  tableauDeBord,
  etatAppareil,
  montantCaisse,
  compteurTickets,
  ticketsRestants,
  transactionsInachevees,
  filtreInachevees,
  tpb,
  cgps,

  // Messagerie
  messages,
  aucunMessage,
  toutMarquerLu,
  supprimer,
  messageAuClient,
  messageAuClientAide,
  envoyerMessage,
  messageEnvoye,
  messageVide,
  messageAdministration,

  // Maintenance / dépannage
  historiqueArrets,
  depannage,
  declarerPanne,
  motifPanne,
  remettreEnService,
  arretEnCours,
  arretDuree,
  aucunArret,
  msgPanne,
  msgRemiseEnService,
  msgEcartDetecte,
  msgMachineReinitialisee,
  msgBobineRemplacee,

  verificationMontant,
  montantEncaisseCaisse,
  sommeSessions,
  caisseConcorde,
  ecartDetecte,
  dernierVidage,
  operations,
  operationViderTitre,
  operationViderDetail,
  operationViderBouton,
  confirmerVidage,
  vidageEnregistre,
  caisseDejaVide,
  operationReinitTitre,
  operationReinitDetail,
  operationReinitBouton,
  confirmerReinit,
  machineReinitialisee,
  reinitImpossible,
  resumeSessions,
  resumeSessionsUne,
  tableSession,
  aucuneSession,
  colId,
  colDateHeure,
  colMontant,
  colAcheve,
  oui,
  non,
  tableConfig,
  champPrixMinute,
  champTimeOut,
  champMontantMin,
  champEtat,
  champIp,
  champLatitude,
  champLongitude,
  champZone,
  champCommune,
  enregistrerConfiguration,
  configurationEnregistree,
  bobineTickets,
  stockTickets,
  bobineVide,
  bobinePresqueVide,
  confirmerBobine,
  bobineRemplacee,
  bobineDejaPleine,
  boutonRemplacerBobine,
  compteursMachine,
  compteurEtat,
  compteurReinitialisations,
  compteurVidages,
  compteurIp,
  compteurLocalisation,
  compteurZone,
  compteurTicketsUtilises,

  // Boîtes de dialogue
  confirmation,
  annuler,
  confirmer,

  // Ticket
  fermerTicket,
  emisLe,
  idSession,
  valableJusqua,
  montantEncaisse,
}

const Map<Cle, String> _textesFr = {
  Cle.appTitre: 'Projet Parcmètre',
  Cle.ongletClient: 'Client',
  Cle.ongletAdministration: 'Administration',

  Cle.parcometre: 'PARCOMÈTRE',
  Cle.ticketsEpuises: 'Tickets épuisés',
  Cle.etatEnService: 'En service',
  Cle.etatHorsService: 'Hors service',
  Cle.fenteOuverte: 'FENTE À MONNAIE — déposez une pièce ici',
  Cle.fenteFermee: 'FENTE FERMÉE',
  Cle.aideGlisser:
      'Glissez-déposez une pièce sur la fente, ou touchez-la.',
  Cle.insertionImpossible: 'Insertion impossible pour le moment.',
  Cle.boutonAnnuler: 'ANNULER',
  Cle.boutonValider: 'VALIDER',
  Cle.inserezPiece: 'Insérez une pièce pour démarrer',
  Cle.montantInsere: 'Montant inséré',
  Cle.dureeAchetee: 'Durée achetée',
  Cle.minimumRequis: 'Minimum requis : {0}',
  Cle.tarif: 'Tarif : {0} millimes / minute · minimum {1}',
  Cle.alerteDans: 'Alerte sonore dans {0} s',
  Cle.bandeAlerteTitre: 'Signal sonore — réagissez !',
  Cle.bandeAlerteTexte:
      'Aucun bouton pressé depuis {0} s : vous avez {1} s pour valider ou '
          'annuler, sinon votre argent sera encaissé.',
  Cle.sessionNumero: 'Session n° {0}',
  Cle.sessionOuverteA: 'ouverte à {0}',
  Cle.msgSignalEnCours:
      'Signal sonore en cours : validez ou annulez votre transaction.',
  Cle.msgBobineVide: 'Bobine de tickets vide : réassort nécessaire.',
  Cle.msgHorsService: 'Parcmètre hors service : insertion refusée.',
  Cle.msgPieceRefusee: 'La pièce a été refusée par l\'appareil.',
  Cle.msgTransactionAnnulee:
      'Transaction annulée : récupérez votre argent. La session n\'a pas été '
          'enregistrée.',
  Cle.msgMontantInsuffisant: 'Montant insuffisant : minimum {0}.',
  Cle.msgSessionExpiree:
      'Aucune réponse : {0} encaissés, session enregistrée comme inachevée.',
  Cle.msgStockFaible: 'Ticket imprimé. Stock faible : {0} restants.',

  Cle.accesControle: 'Accès contrôlé',
  Cle.saisirCode: 'Saisissez le code d\'administration du parcmètre.',
  Cle.champCodePin: 'Code PIN',
  Cle.codeIncorrect: 'Code incorrect.',
  Cle.seConnecter: 'Se connecter',
  Cle.seDeconnecter: 'Se déconnecter',
  Cle.ongletEncaissements: 'Encaissements',
  Cle.ongletConfiguration: 'Configuration',
  Cle.ongletMaintenance: 'Maintenance',
  Cle.tableauDeBord: 'Tableau de bord',
  Cle.etatAppareil: 'État de l\'appareil',
  Cle.montantCaisse: 'Montant caisse',
  Cle.compteurTickets: 'Compteur tickets',
  Cle.ticketsRestants: 'Restants sur la bobine : {0} / {1}',
  Cle.transactionsInachevees: 'Transactions inachevées',
  Cle.filtreInachevees: 'Uniquement les transactions inachevées',
  Cle.tpb: 'Tpb — total des tickets utilisés',
  Cle.cgps: 'Cgps — relevés GPS',

  Cle.messages: 'Messages',
  Cle.aucunMessage: 'Aucun message.',
  Cle.toutMarquerLu: 'Tout marquer comme lu',
  Cle.supprimer: 'Supprimer',
  Cle.messageAuClient: 'Message au client',
  Cle.messageAuClientAide:
      'Ce texte s\'affiche sur l\'écran du client et sur son ticket.',
  Cle.envoyerMessage: 'Publier le message',
  Cle.messageEnvoye: 'Message publié.',
  Cle.messageVide: 'Saisissez un message avant de publier.',
  Cle.messageAdministration: 'Message de l\'administration',

  Cle.historiqueArrets: 'Historique des arrêts',
  Cle.depannage: 'Dépannage',
  Cle.declarerPanne: 'Déclarer la panne',
  Cle.motifPanne: 'Motif (facultatif)',
  Cle.remettreEnService: 'Remettre en service',
  Cle.arretEnCours: 'En cours depuis {0}',
  Cle.arretDuree: 'Durée : {0}',
  Cle.aucunArret: 'Aucun arrêt enregistré.',
  Cle.msgPanne: 'Parcmètre hors service : {0}.',
  Cle.msgRemiseEnService: 'Parcmètre remis en service.',
  Cle.msgEcartDetecte:
      'Écart entre la caisse et la somme des sessions avant vidage.',
  Cle.msgMachineReinitialisee: 'Machine réinitialisée.',
  Cle.msgBobineRemplacee: 'Bobine de tickets remplacée.',

  Cle.verificationMontant: 'Vérification du montant encaissé',
  Cle.montantEncaisseCaisse: 'Montant encaissé (caisse courante)',
  Cle.sommeSessions: 'Somme des montants des sessions',
  Cle.caisseConcorde: 'La caisse concorde avec la somme des sessions.',
  Cle.ecartDetecte: 'Écart détecté entre la caisse et la somme des sessions.',
  Cle.dernierVidage: 'Dernier vidage : {0}',
  Cle.operations: 'Opérations',
  Cle.operationViderTitre: 'Vider la caisse',
  Cle.operationViderDetail:
      'La caisse doit être vidée physiquement avant d\'enregistrer le vidage '
          '({0}).',
  Cle.operationViderBouton: 'Vider la caisse',
  Cle.confirmerVidage: 'Marquer le vidage de {0} ?',
  Cle.vidageEnregistre: 'Vidage de caisse enregistré.',
  Cle.caisseDejaVide: 'La caisse est déjà vide.',
  Cle.operationReinitTitre: 'Réinitialiser la machine',
  Cle.operationReinitDetail:
      'Autorisé uniquement après le vidage : efface les sessions.',
  Cle.operationReinitBouton: 'Réinitialiser',
  Cle.confirmerReinit:
      'Réinitialiser la machine et effacer toutes les sessions ?',
  Cle.machineReinitialisee: 'Machine réinitialisée.',
  Cle.reinitImpossible:
      'Impossible : videz la caisse et terminez la session en cours.',
  Cle.resumeSessions:
      '{0} sessions enregistrées · {1} achevées · {2} inachevées',
  Cle.resumeSessionsUne:
      '1 session enregistrée · {0} achevée · {1} inachevée',
  Cle.tableSession: 'Table Session ({0})',
  Cle.aucuneSession: 'Aucune session enregistrée.',
  Cle.colId: 'ID',
  Cle.colDateHeure: 'DateHeure',
  Cle.colMontant: 'Montant',
  Cle.colAcheve: 'Achevé',
  Cle.oui: 'Oui',
  Cle.non: 'Non',
  Cle.tableConfig: 'Table Config',
  Cle.champPrixMinute: 'PrixMinute (millimes)',
  Cle.champTimeOut: 'TimeOut (secondes)',
  Cle.champMontantMin: 'MontantMin (DT)',
  Cle.champEtat: 'Etat',
  Cle.champIp: 'Adresse IP',
  Cle.champLatitude: 'Latitude',
  Cle.champLongitude: 'Longitude',
  Cle.champZone: 'Zone',
  Cle.champCommune: 'Commune',
  Cle.enregistrerConfiguration: 'Enregistrer la configuration',
  Cle.configurationEnregistree: 'Configuration enregistrée.',
  Cle.bobineTickets: 'Bobine de tickets',
  Cle.stockTickets: 'Stock : {0} / {1} tickets',
  Cle.bobineVide:
      'Bobine vide : la fente refuse chaque pièce jusqu\'au remplacement.',
  Cle.bobinePresqueVide: 'Bobine presque vide — pensez au remplacement.',
  Cle.confirmerBobine:
      'Remplacer la bobine de tickets (stock rechargé à 100 %) ?',
  Cle.bobineRemplacee: 'Bobine remplacée.',
  Cle.bobineDejaPleine: 'La bobine est déjà pleine.',
  Cle.boutonRemplacerBobine: 'Remplacer la bobine',
  Cle.compteursMachine: 'Compteurs machine',
  Cle.compteurEtat: 'État courant',
  Cle.compteurReinitialisations: 'Réinitialisations',
  Cle.compteurVidages: 'Vidages de caisse',
  Cle.compteurIp: 'Adresse IP',
  Cle.compteurLocalisation: 'Localisation',
  Cle.compteurZone: 'Zone',
  Cle.compteurTicketsUtilises: 'Tickets utilisés',

  Cle.confirmation: 'Confirmation',
  Cle.annuler: 'Annuler',
  Cle.confirmer: 'Confirmer',

  Cle.fermerTicket: 'Fermer le ticket',
  Cle.emisLe: 'Émis le {0}',
  Cle.idSession: 'ID session',
  Cle.valableJusqua: 'Valable jusqu\'à',
  Cle.montantEncaisse: 'Montant encaissé',
};

const Map<Cle, String> _textesEn = {
  Cle.appTitre: 'Parking Meter',
  Cle.ongletClient: 'Customer',
  Cle.ongletAdministration: 'Administration',

  Cle.parcometre: 'PARKING METER',
  Cle.ticketsEpuises: 'No tickets left',
  Cle.etatEnService: 'In service',
  Cle.etatHorsService: 'Out of service',
  Cle.fenteOuverte: 'COIN SLOT — drop a coin here',
  Cle.fenteFermee: 'SLOT CLOSED',
  Cle.aideGlisser: 'Drag a coin onto the slot, or tap it.',
  Cle.insertionImpossible: 'Insertion is not possible right now.',
  Cle.boutonAnnuler: 'CANCEL',
  Cle.boutonValider: 'CONFIRM',
  Cle.inserezPiece: 'Insert a coin to start',
  Cle.montantInsere: 'Amount inserted',
  Cle.dureeAchetee: 'Time purchased',
  Cle.minimumRequis: 'Minimum required: {0}',
  Cle.tarif: 'Rate: {0} millimes / minute · minimum {1}',
  Cle.alerteDans: 'Sound alert in {0} s',
  Cle.bandeAlerteTitre: 'Sound alert — react now!',
  Cle.bandeAlerteTexte:
      'No button pressed for {0} s: you have {1} s to confirm or cancel, '
          'otherwise your money will be collected.',
  Cle.sessionNumero: 'Session no. {0}',
  Cle.sessionOuverteA: 'opened at {0}',
  Cle.msgSignalEnCours:
      'Sound alert in progress: confirm or cancel your transaction.',
  Cle.msgBobineVide: 'Ticket roll empty: restock required.',
  Cle.msgHorsService: 'Meter out of service: coin rejected.',
  Cle.msgPieceRefusee: 'The coin was rejected by the device.',
  Cle.msgTransactionAnnulee:
      'Transaction cancelled: take your money back. The session was not saved.',
  Cle.msgMontantInsuffisant: 'Insufficient amount: minimum {0}.',
  Cle.msgSessionExpiree:
      'No response: {0} collected, session saved as incomplete.',
  Cle.msgStockFaible: 'Ticket printed. Low stock: {0} left.',

  Cle.accesControle: 'Restricted access',
  Cle.saisirCode: 'Enter the parking meter administration code.',
  Cle.champCodePin: 'PIN code',
  Cle.codeIncorrect: 'Incorrect code.',
  Cle.seConnecter: 'Sign in',
  Cle.seDeconnecter: 'Sign out',
  Cle.ongletEncaissements: 'Collections',
  Cle.ongletConfiguration: 'Configuration',
  Cle.ongletMaintenance: 'Maintenance',
  Cle.tableauDeBord: 'Dashboard',
  Cle.etatAppareil: 'Device state',
  Cle.montantCaisse: 'Cash box amount',
  Cle.compteurTickets: 'Ticket counter',
  Cle.ticketsRestants: 'Remaining on the roll: {0} / {1}',
  Cle.transactionsInachevees: 'Incomplete transactions',
  Cle.filtreInachevees: 'Incomplete transactions only',
  Cle.tpb: 'Tpb — total tickets used',
  Cle.cgps: 'Cgps — GPS readings',

  Cle.messages: 'Messages',
  Cle.aucunMessage: 'No messages.',
  Cle.toutMarquerLu: 'Mark all as read',
  Cle.supprimer: 'Delete',
  Cle.messageAuClient: 'Message to the customer',
  Cle.messageAuClientAide:
      'This text is shown on the customer screen and on the ticket.',
  Cle.envoyerMessage: 'Publish message',
  Cle.messageEnvoye: 'Message published.',
  Cle.messageVide: 'Enter a message before publishing.',
  Cle.messageAdministration: 'Message from the administration',

  Cle.historiqueArrets: 'Outage history',
  Cle.depannage: 'Troubleshooting',
  Cle.declarerPanne: 'Report the failure',
  Cle.motifPanne: 'Reason (optional)',
  Cle.remettreEnService: 'Return to service',
  Cle.arretEnCours: 'Ongoing since {0}',
  Cle.arretDuree: 'Duration: {0}',
  Cle.aucunArret: 'No outage recorded.',
  Cle.msgPanne: 'Meter out of service: {0}.',
  Cle.msgRemiseEnService: 'Meter back in service.',
  Cle.msgEcartDetecte:
      'Mismatch between the cash box and the sum of the sessions before emptying.',
  Cle.msgMachineReinitialisee: 'Machine reset.',
  Cle.msgBobineRemplacee: 'Ticket roll replaced.',

  Cle.verificationMontant: 'Collected amount check',
  Cle.montantEncaisseCaisse: 'Amount collected (current cash box)',
  Cle.sommeSessions: 'Sum of the session amounts',
  Cle.caisseConcorde: 'The cash box matches the sum of the sessions.',
  Cle.ecartDetecte:
      'Mismatch between the cash box and the sum of the sessions.',
  Cle.dernierVidage: 'Last emptying: {0}',
  Cle.operations: 'Operations',
  Cle.operationViderTitre: 'Empty the cash box',
  Cle.operationViderDetail:
      'The cash box must be emptied physically before the emptying is '
          'recorded ({0}).',
  Cle.operationViderBouton: 'Empty the cash box',
  Cle.confirmerVidage: 'Record the emptying of {0}?',
  Cle.vidageEnregistre: 'Cash box emptying recorded.',
  Cle.caisseDejaVide: 'The cash box is already empty.',
  Cle.operationReinitTitre: 'Reset the machine',
  Cle.operationReinitDetail:
      'Allowed only after emptying: clears the sessions.',
  Cle.operationReinitBouton: 'Reset',
  Cle.confirmerReinit: 'Reset the machine and clear all sessions?',
  Cle.machineReinitialisee: 'Machine reset.',
  Cle.reinitImpossible:
      'Not possible: empty the cash box and finish the current session.',
  Cle.resumeSessions:
      '{0} saved sessions · {1} completed · {2} incomplete',
  Cle.resumeSessionsUne:
      '1 saved session · {0} completed · {1} incomplete',
  Cle.tableSession: 'Session table ({0})',
  Cle.aucuneSession: 'No saved session.',
  Cle.colId: 'ID',
  Cle.colDateHeure: 'DateTime',
  Cle.colMontant: 'Amount',
  Cle.colAcheve: 'Completed',
  Cle.oui: 'Yes',
  Cle.non: 'No',
  Cle.tableConfig: 'Config table',
  Cle.champPrixMinute: 'PricePerMinute (millimes)',
  Cle.champTimeOut: 'TimeOut (seconds)',
  Cle.champMontantMin: 'MinAmount (DT)',
  Cle.champEtat: 'State',
  Cle.champIp: 'IP address',
  Cle.champLatitude: 'Latitude',
  Cle.champLongitude: 'Longitude',
  Cle.champZone: 'Zone',
  Cle.champCommune: 'Commune',
  Cle.enregistrerConfiguration: 'Save configuration',
  Cle.configurationEnregistree: 'Configuration saved.',
  Cle.bobineTickets: 'Ticket roll',
  Cle.stockTickets: 'Stock: {0} / {1} tickets',
  Cle.bobineVide:
      'Roll empty: the slot rejects every coin until it is replaced.',
  Cle.bobinePresqueVide: 'Roll almost empty — consider replacing it.',
  Cle.confirmerBobine: 'Replace the ticket roll (stock back to 100 %)?',
  Cle.bobineRemplacee: 'Ticket roll replaced.',
  Cle.bobineDejaPleine: 'The roll is already full.',
  Cle.boutonRemplacerBobine: 'Replace the roll',
  Cle.compteursMachine: 'Machine counters',
  Cle.compteurEtat: 'Current state',
  Cle.compteurReinitialisations: 'Resets',
  Cle.compteurVidages: 'Cash box emptyings',
  Cle.compteurIp: 'IP address',
  Cle.compteurLocalisation: 'Location',
  Cle.compteurZone: 'Zone',
  Cle.compteurTicketsUtilises: 'Tickets used',

  Cle.confirmation: 'Confirmation',
  Cle.annuler: 'Cancel',
  Cle.confirmer: 'Confirm',

  Cle.fermerTicket: 'Close the ticket',
  Cle.emisLe: 'Issued on {0}',
  Cle.idSession: 'Session ID',
  Cle.valableJusqua: 'Valid until',
  Cle.montantEncaisse: 'Amount collected',
};

/// Traductions de l'interface pour une langue donnée.
class Trad {
  const Trad(this.langue);

  final Langue langue;

  bool get estFrancais => langue == Langue.fr;

  /// Traduction d'une clé, avec remplacement des jetons `{0}`, `{1}`…
  String t(Cle cle, [List<Object?> arguments = const []]) {
    var texte = (langue == Langue.en ? _textesEn : _textesFr)[cle] ??
        _textesFr[cle] ??
        cle.name;
    for (var i = 0; i < arguments.length; i++) {
      texte = texte.replaceAll('{$i}', '${arguments[i]}');
    }
    return texte;
  }

  /// Traductions de la langue courante ; abonne le widget aux changements.
  static Trad of(BuildContext context) =>
      Trad(ParcmetreScope.of(context).langue);

  /// Traductions de la langue courante, sans abonnement (callbacks).
  static Trad lire(BuildContext context) =>
      Trad(ParcmetreScope.lire(context).langue);
}

extension TradEtat on Trad {
  /// Libellé traduit de l'état du parcmètre (la valeur persistée reste le
  /// libellé français de la table Config).
  String etat(EtatParcmetre etat) => t(
        etat == EtatParcmetre.enService ? Cle.etatEnService : Cle.etatHorsService,
      );
}
