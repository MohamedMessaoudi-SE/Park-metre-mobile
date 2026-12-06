import 'package:flutter/foundation.dart';

/// Table **Message** : journal de la messagerie du parcmètre.
///
/// Un message est soit généré par le système ([libelleCle] + [arguments], la
/// traduction est alors faite à l'affichage), soit rédigé librement par
/// l'administrateur ([texteLibre]) et destiné au client.
@immutable
class Message {
  const Message({
    required this.id,
    required this.dateHeure,
    required this.lu,
    required this.pourClient,
    this.libelleCle,
    this.arguments = const <String>[],
    this.texteLibre,
  });

  /// ID auto-incrément.
  final int id;

  final DateTime dateHeure;

  /// Nom de la clé de traduction (`Cle.name`) pour un message système.
  final String? libelleCle;

  /// Arguments des jetons `{0}`, `{1}`… de la clé de traduction.
  final List<String> arguments;

  /// Texte libre saisi par l'administrateur.
  final String? texteLibre;

  final bool lu;

  /// Message adressé au client (affiché sur l'écran client).
  final bool pourClient;

  bool get estLibre => texteLibre != null;

  Message copyWith({bool? lu}) => Message(
        id: id,
        dateHeure: dateHeure,
        libelleCle: libelleCle,
        arguments: arguments,
        texteLibre: texteLibre,
        lu: lu ?? this.lu,
        pourClient: pourClient,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateHeure': dateHeure.toIso8601String(),
        'cle': libelleCle,
        'arguments': arguments,
        'texte': texteLibre,
        'lu': lu,
        'pourClient': pourClient,
      };

  factory Message.fromJson(Map<String, dynamic> json) {
    final bruts = json['arguments'];
    final arguments = <String>[];
    if (bruts is List) {
      for (final brut in bruts) {
        arguments.add('$brut');
      }
    }
    return Message(
      id: (json['id'] as num?)?.toInt() ?? 0,
      dateHeure:
          DateTime.tryParse(json['dateHeure'] as String? ?? '') ?? DateTime.now(),
      libelleCle: json['cle'] as String?,
      arguments: arguments,
      texteLibre: json['texte'] as String?,
      lu: json['lu'] as bool? ?? true,
      pourClient: json['pourClient'] as bool? ?? false,
    );
  }
}
