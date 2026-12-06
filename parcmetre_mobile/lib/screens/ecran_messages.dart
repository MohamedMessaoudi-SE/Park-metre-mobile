import 'package:flutter/material.dart';

import '../i18n/traductions.dart';
import '../models/message.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../utils/formats.dart';

/// Écran **Messages** : journal des événements système et des messages publiés
/// par l'administrateur.
class EcranMessages extends StatelessWidget {
  const EcranMessages({super.key});

  @override
  Widget build(BuildContext context) {
    final magasin = ParcmetreScope.of(context);
    final tr = Trad(magasin.langue);
    final messages = magasin.messages.reversed.toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.t(Cle.messages)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed:
                  magasin.messagesNonLus == 0 ? null : magasin.marquerToutLu,
              icon: const Icon(Icons.done_all, size: 16),
              label: Text(tr.t(Cle.toutMarquerLu)),
            ),
          ),
        ],
      ),
      body: messages.isEmpty
          ? Center(
              child: Text(
                tr.t(Cle.aucunMessage),
                style: const TextStyle(color: Colors.white54),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: messages.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final message = messages[index];
                return _CarteMessage(
                  message: message,
                  nonLu: !message.lu && !message.pourClient,
                  onSupprimer: () => magasin.supprimerMessage(message.id),
                );
              },
            ),
    );
  }
}

class _CarteMessage extends StatelessWidget {
  const _CarteMessage({
    required this.message,
    required this.nonLu,
    required this.onSupprimer,
  });

  final Message message;
  final bool nonLu;
  final VoidCallback onSupprimer;

  @override
  Widget build(BuildContext context) {
    final tr = Trad.of(context);
    final accent = message.pourClient ? vertTunis : const Color(0xFF4A7FA8);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF16202A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: nonLu ? accent.withValues(alpha: 0.7) : const Color(0xFF283541),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            message.pourClient
                ? Icons.campaign_outlined
                : Icons.notifications_outlined,
            size: 18,
            color: accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        message.pourClient
                            ? tr.t(Cle.messageAuClient)
                            : tr.t(Cle.messages),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: nonLu ? Colors.white : Colors.white70,
                        ),
                      ),
                    ),
                    Text(
                      formatDateHeure(message.dateHeure, tr.langue),
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white38,
                      ),
                    ),
                    IconButton(
                      onPressed: onSupprimer,
                      icon: const Icon(Icons.delete_outline, size: 16),
                      tooltip: tr.t(Cle.supprimer),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _texte(message, tr),
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _texte(Message message, Trad tr) {
    final libre = message.texteLibre;
    if (libre != null) return libre;
    final cle = Cle.values.asNameMap()[message.libelleCle];
    if (cle == null) return message.libelleCle ?? '';
    return tr.t(cle, message.arguments);
  }
}
