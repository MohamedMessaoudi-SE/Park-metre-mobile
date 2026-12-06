import 'package:flutter/material.dart';

import '../i18n/langue.dart';
import 'arret.dart';
import 'config_parcmetre.dart';
import 'message.dart';
import 'session.dart';

/// État global persistant de l'application (équivalent de la « base » du
/// parcmètre) : configuration, sessions enregistrées, caisse, compteurs,
/// messagerie et historique des arrêts.
@immutable
class DonneesParcmetre {
  const DonneesParcmetre({
    required this.config,
    required this.sessions,
    required this.encaisseMillimes,
    required this.dernierVidage,
    required this.stockTickets,
    required this.nbReinitialisations,
    required this.nbVidages,
    required this.codeAdmin,
    required this.langue,
    this.messages = const <Message>[],
    this.arrets = const <Arret>[],
    this.nbRelevesGps = 0,
  });

  final ConfigParcmetre config;
  final List<Session> sessions;

  /// Montant encaissé depuis le dernier vidage de caisse.
  final int encaisseMillimes;

  /// Date du dernier vidage de caisse (null si jamais vidée).
  final DateTime? dernierVidage;

  /// Tickets restant sur la bobine.
  final int stockTickets;

  final int nbReinitialisations;
  final int nbVidages;

  /// Code d'accès à l'activité Administration.
  final String codeAdmin;

  /// Langue de l'interface (`fr` par défaut).
  final Langue langue;

  /// Journal de la messagerie (messages système et messages de l'admin).
  final List<Message> messages;

  /// Historique des arrêts (pannes) du parcmètre.
  final List<Arret> arrets;

  /// Compteur Cgps : nombre de relevés GPS enregistrés.
  final int nbRelevesGps;

  static const int stockMax = 250;

  /// Taille maximale du journal de messages.
  static const int maxMessages = 100;

  static const String codeAdminDefaut = '1234';

  static const Object _inchange = Object();

  factory DonneesParcmetre.initiales() => const DonneesParcmetre(
        config: ConfigParcmetre.defaut,
        sessions: <Session>[],
        encaisseMillimes: 0,
        dernierVidage: null,
        stockTickets: stockMax,
        nbReinitialisations: 0,
        nbVidages: 0,
        codeAdmin: codeAdminDefaut,
        langue: Langue.fr,
      );

  /// Somme des montants de toutes les sessions enregistrées
  /// (achevées et inachevées, car l'argent est encaissé dans les deux cas).
  int get sommeSessionsMillimes =>
      sessions.fold(0, (total, s) => total + s.montantMillimes);

  /// Vérification demandée à l'administrateur : montant encaissé == somme
  /// des montants des sessions.
  bool get caisseConcorde => encaisseMillimes == sommeSessionsMillimes;

  /// Tpb : total des tickets utilisés depuis le chargement de la bobine.
  int get ticketsUtilises => stockMax - stockTickets;

  /// Transactions inachevées (time-out sans réponse).
  int get sessionsInachevees => sessions.where((s) => !s.acheve).length;

  DonneesParcmetre copyWith({
    ConfigParcmetre? config,
    List<Session>? sessions,
    int? encaisseMillimes,
    Object? dernierVidage = _inchange,
    int? stockTickets,
    int? nbReinitialisations,
    int? nbVidages,
    String? codeAdmin,
    Langue? langue,
    List<Message>? messages,
    List<Arret>? arrets,
    int? nbRelevesGps,
  }) {
    return DonneesParcmetre(
      config: config ?? this.config,
      sessions: sessions ?? this.sessions,
      encaisseMillimes: encaisseMillimes ?? this.encaisseMillimes,
      dernierVidage: identical(dernierVidage, _inchange)
          ? this.dernierVidage
          : dernierVidage as DateTime?,
      stockTickets: stockTickets ?? this.stockTickets,
      nbReinitialisations: nbReinitialisations ?? this.nbReinitialisations,
      nbVidages: nbVidages ?? this.nbVidages,
      codeAdmin: codeAdmin ?? this.codeAdmin,
      langue: langue ?? this.langue,
      messages: messages ?? this.messages,
      arrets: arrets ?? this.arrets,
      nbRelevesGps: nbRelevesGps ?? this.nbRelevesGps,
    );
  }

  Map<String, dynamic> toJson() => {
        'config': config.toJson(),
        'sessions': sessions.map((s) => s.toJson()).toList(),
        'encaisse': encaisseMillimes,
        'dernierVidage': dernierVidage?.toIso8601String(),
        'stockTickets': stockTickets,
        'nbReinitialisations': nbReinitialisations,
        'nbVidages': nbVidages,
        'codeAdmin': codeAdmin,
        'langue': langue.name,
        'messages': messages.map((m) => m.toJson()).toList(),
        'arrets': arrets.map((a) => a.toJson()).toList(),
        'nbRelevesGps': nbRelevesGps,
      };

  factory DonneesParcmetre.fromJson(Map<String, dynamic> json) {
    final initiales = DonneesParcmetre.initiales();
    final sessionsBrutes = json['sessions'];
    final sessions = <Session>[];
    if (sessionsBrutes is List) {
      for (final brut in sessionsBrutes) {
        if (brut is Map) {
          sessions.add(Session.fromJson(Map<String, dynamic>.from(brut)));
        }
      }
    }
    final messagesBruts = json['messages'];
    final messages = <Message>[];
    if (messagesBruts is List) {
      for (final brut in messagesBruts) {
        if (brut is Map) {
          messages.add(Message.fromJson(Map<String, dynamic>.from(brut)));
        }
      }
    }
    final arretsBruts = json['arrets'];
    final arrets = <Arret>[];
    if (arretsBruts is List) {
      for (final brut in arretsBruts) {
        if (brut is Map) {
          arrets.add(Arret.fromJson(Map<String, dynamic>.from(brut)));
        }
      }
    }
    final configBrute = json['config'];
    final stock = (json['stockTickets'] as num?)?.toInt() ?? stockMax;
    return DonneesParcmetre(
      config: configBrute is Map
          ? ConfigParcmetre.fromJson(Map<String, dynamic>.from(configBrute))
          : initiales.config,
      sessions: sessions,
      encaisseMillimes: (json['encaisse'] as num?)?.toInt() ?? 0,
      dernierVidage: DateTime.tryParse(json['dernierVidage'] as String? ?? ''),
      stockTickets: stock.clamp(0, stockMax),
      nbReinitialisations: (json['nbReinitialisations'] as num?)?.toInt() ?? 0,
      nbVidages: (json['nbVidages'] as num?)?.toInt() ?? 0,
      codeAdmin: json['codeAdmin'] as String? ?? codeAdminDefaut,
      langue: langueDepuisNom(json['langue'] as String?),
      messages: messages.length > maxMessages
          ? messages.sublist(messages.length - maxMessages)
          : messages,
      arrets: arrets,
      nbRelevesGps: (json['nbRelevesGps'] as num?)?.toInt() ?? 0,
    );
  }
}
