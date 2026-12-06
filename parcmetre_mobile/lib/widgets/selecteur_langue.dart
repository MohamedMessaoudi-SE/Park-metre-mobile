import 'package:flutter/material.dart';

import '../i18n/traductions.dart';
import '../state/scope.dart';
import '../theme.dart';

/// Sélecteur de langue FR / EN affiché dans la barre de titre.
class SelecteurLangue extends StatelessWidget {
  const SelecteurLangue({super.key});

  @override
  Widget build(BuildContext context) {
    final magasin = ParcmetreScope.of(context);
    return Center(
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1419),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFF283541)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BoutonLangue(
              langue: Langue.fr,
              actuelle: magasin.langue,
              onChoix: magasin.changerLangue,
            ),
            _BoutonLangue(
              langue: Langue.en,
              actuelle: magasin.langue,
              onChoix: magasin.changerLangue,
            ),
          ],
        ),
      ),
    );
  }
}

class _BoutonLangue extends StatelessWidget {
  const _BoutonLangue({
    required this.langue,
    required this.actuelle,
    required this.onChoix,
  });

  final Langue langue;
  final Langue actuelle;
  final ValueChanged<Langue> onChoix;

  @override
  Widget build(BuildContext context) {
    final actif = langue == actuelle;
    return Tooltip(
      message: langue.nom,
      child: InkWell(
        onTap: actif ? null : () => onChoix(langue),
        borderRadius: BorderRadius.circular(7),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: actif ? vertTunis.withValues(alpha: 0.3) : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            langue.code,
            style: TextStyle(
              fontSize: 12,
              fontWeight: actif ? FontWeight.w800 : FontWeight.w500,
              color: actif ? const Color(0xFF7FE0BB) : Colors.white54,
            ),
          ),
        ),
      ),
    );
  }
}
