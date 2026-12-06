import 'package:flutter/material.dart';

/// États possibles du parcmètre (table Config : Etat).
enum EtatParcmetre {
  enService('En service'),
  horsService('Hors service');

  const EtatParcmetre(this.libelle);

  final String libelle;

  static EtatParcmetre depuisLibelle(String? valeur) {
    return EtatParcmetre.values.firstWhere(
      (e) => e.libelle == valeur,
      orElse: () => EtatParcmetre.enService,
    );
  }
}

/// Table **Config** du cahier des charges.
///
/// Les montants sont stockés en millimes (entiers) pour éviter les erreurs
/// d'arrondi des doubles, puis affichés en dinars (1 DT = 1000 millimes).
@immutable
class ConfigParcmetre {
  const ConfigParcmetre({
    required this.prixMinuteMillimes,
    required this.timeOutSecondes,
    required this.montantMinMillimes,
    required this.etat,
    required this.adresseIp,
    required this.latitude,
    required this.longitude,
    required this.zone,
    required this.commune,
  });

  final int prixMinuteMillimes;
  final int timeOutSecondes;
  final int montantMinMillimes;
  final EtatParcmetre etat;
  final String adresseIp;
  final double latitude;
  final double longitude;
  final String zone;
  final String commune;

  /// Valeurs initiales demandées par le cahier des charges.
  static const ConfigParcmetre defaut = ConfigParcmetre(
    prixMinuteMillimes: 10, // 10 millimes
    timeOutSecondes: 60, // 1 mn
    montantMinMillimes: 1000, // 1 DT
    etat: EtatParcmetre.enService,
    adresseIp: '10.10.2.25',
    latitude: 36.8406,
    longitude: 10.1820,
    zone: 'Lafayette',
    commune: 'Municipalité de Tunis',
  );

  bool get enService => etat == EtatParcmetre.enService;

  String get localisationGps =>
      '${latitude.toStringAsFixed(4)}° N, ${longitude.toStringAsFixed(4)}° E';

  /// Garde-fous : le prix d'une minute et le time-out ne peuvent pas être nuls.
  ConfigParcmetre assainie() {
    return copyWith(
      prixMinuteMillimes: prixMinuteMillimes < 1 ? 1 : prixMinuteMillimes,
      timeOutSecondes: timeOutSecondes < 5 ? 5 : timeOutSecondes,
      montantMinMillimes: montantMinMillimes < 0 ? 0 : montantMinMillimes,
      adresseIp: adresseIp.trim().isEmpty ? defaut.adresseIp : adresseIp.trim(),
      zone: zone.trim().isEmpty ? defaut.zone : zone.trim(),
      commune: commune.trim().isEmpty ? defaut.commune : commune.trim(),
    );
  }

  ConfigParcmetre copyWith({
    int? prixMinuteMillimes,
    int? timeOutSecondes,
    int? montantMinMillimes,
    EtatParcmetre? etat,
    String? adresseIp,
    double? latitude,
    double? longitude,
    String? zone,
    String? commune,
  }) {
    return ConfigParcmetre(
      prixMinuteMillimes: prixMinuteMillimes ?? this.prixMinuteMillimes,
      timeOutSecondes: timeOutSecondes ?? this.timeOutSecondes,
      montantMinMillimes: montantMinMillimes ?? this.montantMinMillimes,
      etat: etat ?? this.etat,
      adresseIp: adresseIp ?? this.adresseIp,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      zone: zone ?? this.zone,
      commune: commune ?? this.commune,
    );
  }

  Map<String, dynamic> toJson() => {
        'prixMinute': prixMinuteMillimes,
        'timeOut': timeOutSecondes,
        'montantMin': montantMinMillimes,
        'etat': etat.libelle,
        'adresseIp': adresseIp,
        'latitude': latitude,
        'longitude': longitude,
        'zone': zone,
        'commune': commune,
      };

  factory ConfigParcmetre.fromJson(Map<String, dynamic> json) {
    const d = defaut;
    return ConfigParcmetre(
      prixMinuteMillimes: (json['prixMinute'] as num?)?.toInt() ?? d.prixMinuteMillimes,
      timeOutSecondes: (json['timeOut'] as num?)?.toInt() ?? d.timeOutSecondes,
      montantMinMillimes: (json['montantMin'] as num?)?.toInt() ?? d.montantMinMillimes,
      etat: EtatParcmetre.depuisLibelle(json['etat'] as String?),
      adresseIp: json['adresseIp'] as String? ?? d.adresseIp,
      latitude: (json['latitude'] as num?)?.toDouble() ?? d.latitude,
      longitude: (json['longitude'] as num?)?.toDouble() ?? d.longitude,
      zone: json['zone'] as String? ?? d.zone,
      commune: json['commune'] as String? ?? d.commune,
    );
  }
}
