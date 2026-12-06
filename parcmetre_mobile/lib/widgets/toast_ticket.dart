import 'package:flutter/material.dart';

import '../i18n/traductions.dart';
import '../models/config_parcmetre.dart';
import '../models/session.dart';
import '../utils/formats.dart';

/// Données du ticket imprimé (affiché en toast au client).
class TicketData {
  TicketData({
    required this.session,
    required this.config,
    this.messageClient,
  });

  final Session session;
  final ConfigParcmetre config;

  /// Message publié par l'administration, imprimé sur le ticket.
  final String? messageClient;

  int get dureeMinutes => session.dureeMinutes(config.prixMinuteMillimes);
  DateTime get valableJusqua => session.dateFin(config.prixMinuteMillimes);
}

/// Ticket affiché en toast, conformément au cahier des charges.
class ToastTicket extends StatelessWidget {
  const ToastTicket({
    super.key,
    required this.ticket,
    required this.onFermer,
  });

  final TicketData ticket;
  final VoidCallback onFermer;

  @override
  Widget build(BuildContext context) {
    final session = ticket.session;
    final config = ticket.config;
    final tr = Trad.of(context);
    const encre = Color(0xFF2B2B2B);

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF7F3E6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD8CFB4)),
          boxShadow: const [
            BoxShadow(color: Colors.black45, blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    config.commune,
                    style: const TextStyle(
                      color: encre,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onFermer,
                  icon: const Icon(Icons.close, size: 18, color: encre),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: tr.t(Cle.fermerTicket),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              tr.t(Cle.emisLe, [formatDateHeure(DateTime.now(), tr.langue)]),
              style: const TextStyle(color: encre, fontSize: 11),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: Color(0xFFCFC6AB)),
            const SizedBox(height: 8),
            _ligne(tr.t(Cle.idSession), 'n° ${session.id}', encre, important: true),
            _ligne(
              tr.t(Cle.valableJusqua),
              formatDateHeureTicket(ticket.valableJusqua),
              encre,
              important: true,
            ),
            _ligne(tr.t(Cle.dureeAchetee), formatMinutes(ticket.dureeMinutes), encre),
            _ligne(tr.t(Cle.champZone), config.zone, encre),
            if (ticket.messageClient != null &&
                ticket.messageClient!.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              const Divider(height: 1, color: Color(0xFFCFC6AB)),
              const SizedBox(height: 6),
              Text(
                ticket.messageClient!,
                style: const TextStyle(
                  color: encre,
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Divider(height: 1, color: Color(0xFFCFC6AB)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr.t(Cle.montantEncaisse),
                  style: const TextStyle(color: encre, fontSize: 12),
                ),
                Text(
                  formatDT(session.montantMillimes),
                  style: const TextStyle(
                    color: encre,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _ligne(String libelle, String valeur, Color encre, {bool important = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              libelle,
              style: const TextStyle(color: Color(0xFF6B6455), fontSize: 11),
            ),
          ),
          Expanded(
            child: Text(
              valeur,
              style: TextStyle(
                color: encre,
                fontSize: important ? 13 : 12,
                fontWeight: important ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
