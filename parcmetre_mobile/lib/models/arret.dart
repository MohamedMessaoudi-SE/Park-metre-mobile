import 'package:flutter/foundation.dart';

/// Table **Arret** : historique des arrêts (pannes) du parcmètre.
///
/// Un arrêt est ouvert par [MagasinParcmetre.declarerPanne] et refermé par
/// [MagasinParcmetre.retablirService] ; [fin] vaut `null` tant que le
/// parcmètre est hors service.
@immutable
class Arret {
  const Arret({
    required this.id,
    required this.debut,
    required this.motif,
    this.fin,
  });

  final int id;
  final DateTime debut;
  final DateTime? fin;

  /// Motif de l'arrêt saisi lors du dépannage.
  final String motif;

  bool get enCours => fin == null;

  /// Durée de l'arrêt ; pour un arrêt en cours, la durée court jusqu'à
  /// [reference].
  Duration duree(DateTime reference) => (fin ?? reference).difference(debut);

  Arret copyWith({DateTime? fin}) => Arret(
        id: id,
        debut: debut,
        motif: motif,
        fin: fin ?? this.fin,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'debut': debut.toIso8601String(),
        'fin': fin?.toIso8601String(),
        'motif': motif,
      };

  factory Arret.fromJson(Map<String, dynamic> json) {
    return Arret(
      id: (json['id'] as num?)?.toInt() ?? 0,
      debut: DateTime.tryParse(json['debut'] as String? ?? '') ?? DateTime.now(),
      fin: DateTime.tryParse(json['fin'] as String? ?? ''),
      motif: json['motif'] as String? ?? '',
    );
  }
}
