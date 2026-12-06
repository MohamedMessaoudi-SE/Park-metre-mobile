import 'package:flutter/material.dart';

/// Table **Session** du cahier des charges.
///
/// S'ouvre à l'insertion de la première pièce de monnaie.
@immutable
class Session {
  const Session({
    required this.id,
    required this.dateHeure,
    required this.montantMillimes,
    required this.acheve,
  });

  /// ID : numérique auto-incrément.
  final int id;

  /// DateHeure de création.
  final DateTime dateHeure;

  /// Montant inséré, en millimes (1 DT = 1000 millimes).
  final int montantMillimes;

  /// Achevé : false tant que la session est ouverte ou inachevée.
  final bool acheve;

  double get montantDinars => montantMillimes / 1000;

  int dureeMinutes(int prixMinuteMillimes) {
    if (prixMinuteMillimes <= 0) return 0;
    return montantMillimes ~/ prixMinuteMillimes;
  }

  DateTime dateFin(int prixMinuteMillimes) =>
      dateHeure.add(Duration(minutes: dureeMinutes(prixMinuteMillimes)));

  Session copyWith({
    int? id,
    DateTime? dateHeure,
    int? montantMillimes,
    bool? acheve,
  }) {
    return Session(
      id: id ?? this.id,
      dateHeure: dateHeure ?? this.dateHeure,
      montantMillimes: montantMillimes ?? this.montantMillimes,
      acheve: acheve ?? this.acheve,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateHeure': dateHeure.toIso8601String(),
        'montant': montantMillimes,
        'acheve': acheve,
      };

  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      id: (json['id'] as num?)?.toInt() ?? 0,
      dateHeure:
          DateTime.tryParse(json['dateHeure'] as String? ?? '') ?? DateTime.now(),
      montantMillimes: (json['montant'] as num?)?.toInt() ?? 0,
      acheve: json['acheve'] as bool? ?? false,
    );
  }
}
