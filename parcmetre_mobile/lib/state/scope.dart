import 'package:flutter/material.dart';

import 'magasin_parcmetre.dart';

/// Expose le magasin à tout l'arbre de widgets et reconstruit les widgets
/// dépendants à chaque notification.
class ParcmetreScope extends InheritedNotifier<MagasinParcmetre> {
  const ParcmetreScope({
    super.key,
    required MagasinParcmetre magasin,
    required super.child,
  }) : super(notifier: magasin);

  static MagasinParcmetre of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ParcmetreScope>();
    assert(scope != null, 'ParcmetreScope absent de l\'arbre de widgets');
    return scope!.notifier!;
  }

  /// Lecture sans abonnement (pour les callbacks).
  static MagasinParcmetre lire(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ParcmetreScope>();
    assert(scope != null, 'ParcmetreScope absent de l\'arbre de widgets');
    return scope!.notifier!;
  }
}
