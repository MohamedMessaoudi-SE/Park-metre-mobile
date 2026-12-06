import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n/traductions.dart';
import '../models/config_parcmetre.dart';
import '../models/donnees_parcmetre.dart';
import '../models/session.dart';
import '../state/magasin_parcmetre.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../utils/formats.dart';
import '../widgets/toast_ticket.dart';

/// Pièces acceptées par la fente (valeurs en millimes).
class _Piece {
  const _Piece(this.valeur, this.libelle, this.couleur);

  final int valeur;
  final String libelle;
  final Color couleur;
}

const List<_Piece> _pieces = [
  _Piece(50, '50', Color(0xFF9AA5B1)),
  _Piece(100, '100', Color(0xFFC9A227)),
  _Piece(200, '200', Color(0xFFB8963F)),
  _Piece(500, '½ DT', Color(0xFFD6DAE0)),
  _Piece(1000, '1 DT', Color(0xFFAEB6C0)),
];

enum _Phase { inactive, active, alerte }

/// Activité client : insertion des pièces, affichage, validation, annulation
/// et gestion du time-out avec signal sonore de 10 secondes.
class EcranClient extends StatefulWidget {
  const EcranClient({super.key});

  @override
  State<EcranClient> createState() => _EcranClientState();
}

class _EcranClientState extends State<EcranClient> {
  /// Durée du signal sonore d'avertissement (cahier des charges).
  static const int dureeAlerte = 10;

  MagasinParcmetre? _magasin;
  _Phase _phase = _Phase.inactive;
  int _restant = 0;
  int _dernierMontant = 0;
  Timer? _chrono;
  Timer? _sonnerie;
  Timer? _finAlerte;
  TicketData? _ticket;
  Timer? _fermetureTicket;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final magasin = ParcmetreScope.lire(context);
    if (!identical(magasin, _magasin)) {
      _magasin?.removeListener(_surChangement);
      _magasin = magasin;
      _magasin!.addListener(_surChangement);
    }
  }

  @override
  void dispose() {
    _magasin?.removeListener(_surChangement);
    _stopperMinuteries();
    _fermetureTicket?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Time-out et signal sonore
  // ---------------------------------------------------------------------------

  void _surChangement() {
    final session = _magasin?.sessionCourante;
    if (session == null) {
      if (_phase != _Phase.inactive) {
        _stopperMinuteries();
        if (mounted) {
          setState(() {
            _phase = _Phase.inactive;
            _restant = 0;
          });
        }
      }
      _dernierMontant = 0;
      return;
    }
    // Le compte à rebours repart à chaque pièce insérée.
    if (session.montantMillimes != _dernierMontant) {
      _dernierMontant = session.montantMillimes;
      _demarrerChrono();
    }
  }

  void _demarrerChrono() {
    final magasin = _magasin;
    if (magasin == null || !mounted) return;
    _stopperMinuteries();
    setState(() {
      _phase = _Phase.active;
      _restant = magasin.config.timeOutSecondes;
    });
    _chrono = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_restant <= 1) {
        timer.cancel();
        _declencherAlerte();
      } else {
        setState(() => _restant -= 1);
      }
    });
  }

  void _declencherAlerte() {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.alerte;
      _restant = 0;
    });
    _jouerSignal();
    _sonnerie = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => _jouerSignal(),
    );
    _finAlerte = Timer(const Duration(seconds: dureeAlerte), _expirerSansReponse);
  }

  void _expirerSansReponse() {
    _sonnerie?.cancel();
    final magasin = _magasin;
    if (magasin == null || !mounted) return;
    final montant = magasin.sessionCourante?.montantMillimes ?? 0;
    magasin.expirer();
    setState(() {
      _phase = _Phase.inactive;
      _restant = 0;
      _dernierMontant = 0;
    });
    _message(
      Trad.lire(context).t(Cle.msgSessionExpiree, [formatDT(montant)]),
    );
  }

  Future<void> _jouerSignal() async {
    try {
      await SystemSound.play(SystemSoundType.alert);
    } catch (_) {
      // Pas de son disponible sur cette plateforme : on garde la vibration.
    }
    try {
      await HapticFeedback.vibrate();
    } catch (_) {
      // Vibration indisponible.
    }
  }

  void _stopperMinuteries() {
    _chrono?.cancel();
    _sonnerie?.cancel();
    _finAlerte?.cancel();
    _chrono = null;
    _sonnerie = null;
    _finAlerte = null;
  }

  // ---------------------------------------------------------------------------
  // Actions client
  // ---------------------------------------------------------------------------

  void _inserer(int valeur) {
    final magasin = _magasin;
    if (magasin == null) return;
    final tr = Trad.lire(context);
    if (_phase == _Phase.alerte) {
      _message(tr.t(Cle.msgSignalEnCours));
      return;
    }
    if (magasin.sessionCourante == null && !magasin.acceptePieces) {
      _message(
        magasin.config.enService
            ? tr.t(Cle.msgBobineVide)
            : tr.t(Cle.msgHorsService),
      );
      return;
    }
    if (!magasin.insererPiece(valeur)) {
      _message(tr.t(Cle.msgPieceRefusee));
    }
  }

  void _annuler() {
    final magasin = _magasin;
    if (magasin == null || magasin.sessionCourante == null) return;
    _stopperMinuteries();
    magasin.annuler();
    setState(() {
      _phase = _Phase.inactive;
      _restant = 0;
      _dernierMontant = 0;
    });
    _message(Trad.lire(context).t(Cle.msgTransactionAnnulee));
  }

  void _valider() {
    final magasin = _magasin;
    if (magasin == null) return;
    final session = magasin.sessionCourante;
    if (session == null) return;
    final tr = Trad.lire(context);
    if (!magasin.montantMinimumAtteint) {
      _message(
        tr.t(Cle.msgMontantInsuffisant, [
          formatDT(magasin.config.montantMinMillimes),
        ]),
      );
      return;
    }

    final messageClient = magasin.dernierMessageClient?.texteLibre;
    final ticket = TicketData(
      session: session,
      config: magasin.config,
      messageClient: messageClient,
    );
    final stockFaible = magasin.donnees.stockTickets <= 50;

    _stopperMinuteries();
    magasin.valider();
    setState(() {
      _phase = _Phase.inactive;
      _restant = 0;
      _dernierMontant = 0;
      _ticket = ticket;
    });

    _fermetureTicket?.cancel();
    _fermetureTicket = Timer(const Duration(seconds: 20), () {
      if (mounted) setState(() => _ticket = null);
    });

    if (stockFaible) {
      _message(
        tr.t(Cle.msgStockFaible, [magasin.donnees.stockTickets]),
      );
    }
  }

  void _message(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texte),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
  }

  // ---------------------------------------------------------------------------
  // Interface
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final magasin = ParcmetreScope.of(context);
    final tr = Trad(magasin.langue);
    final config = magasin.config;
    final session = magasin.sessionCourante;
    final accepte = magasin.acceptePieces;
    final montantOk = magasin.montantMinimumAtteint;
    final messageAdministration = magasin.dernierMessageClient;

    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Viseur(
                config: config,
                accepte: accepte,
                stock: magasin.donnees.stockTickets,
              ),
              const SizedBox(height: 12),
              _Afficheur(
                session: session,
                config: config,
                phase: _phase,
              ),
              if (messageAdministration?.texteLibre != null) ...[
                const SizedBox(height: 12),
                _MessageAdministration(
                  texte: messageAdministration!.texteLibre!,
                ),
              ],
              if (_phase == _Phase.alerte) ...[
                const SizedBox(height: 12),
                _BandeAlerte(timeOut: config.timeOutSecondes),
              ],
              const SizedBox(height: 14),
              _Fente(accepte: accepte, onPiece: _inserer),
              const SizedBox(height: 8),
              Text(
                accepte ? tr.t(Cle.aideGlisser) : tr.t(Cle.insertionImpossible),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.white60),
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final piece in _pieces)
                    _JetonDraggable(
                      piece: piece,
                      actif: accepte && _phase != _Phase.alerte,
                      onInserer: _inserer,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: rougeAlerte,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFF3A2B2B),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: session == null ? null : _annuler,
                        child: Text(
                          tr.t(Cle.boutonAnnuler),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: vertTunis,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFF24332E),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: montantOk ? _valider : null,
                        child: Text(
                          tr.t(Cle.boutonValider),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_phase == _Phase.active) ...[
                const SizedBox(height: 12),
                Text(
                  tr.t(Cle.alerteDans, [_restant]),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: _restant <= 10 ? rougeAlerte : Colors.white54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_ticket != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: ToastTicket(
                ticket: _ticket!,
                onFermer: () => setState(() => _ticket = null),
              ),
            ),
          ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Sous-widgets
// -----------------------------------------------------------------------------

class _Viseur extends StatelessWidget {
  const _Viseur({
    required this.config,
    required this.accepte,
    required this.stock,
  });

  final ConfigParcmetre config;
  final bool accepte;

  /// Tickets restant sur la bobine (compteur affiché au client).
  final int stock;

  @override
  Widget build(BuildContext context) {
    final tr = Trad.of(context);
    final stockFaible = stock <= 50;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF16202A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A3946)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr.t(Cle.parcometre),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    fontSize: 13,
                    color: Colors.white70,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accepte
                      ? vertTunis.withValues(alpha: 0.22)
                      : rougeAlerte.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  accepte
                      ? tr.etat(config.etat)
                      : (config.enService
                          ? tr.t(Cle.ticketsEpuises)
                          : tr.etat(config.etat)),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accepte ? const Color(0xFF7FE0BB) : const Color(0xFFFF9A93),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${config.zone} · ${config.localisationGps}',
            style: const TextStyle(fontSize: 12, color: Colors.white60),
          ),
          const SizedBox(height: 2),
          Text(
            'IP ${config.adresseIp}',
            style: const TextStyle(fontSize: 11, color: Colors.white38),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.confirmation_number_outlined,
                size: 14,
                color: stockFaible ? const Color(0xFFFFB74D) : Colors.white38,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr.t(Cle.ticketsRestants, [stock, DonneesParcmetre.stockMax]),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: stockFaible
                        ? const Color(0xFFFFB74D)
                        : Colors.white54,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MessageAdministration extends StatelessWidget {
  const _MessageAdministration({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    final tr = Trad.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: vertTunis.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: vertTunis.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.campaign_outlined, size: 18, color: Color(0xFF7FE0BB)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr.t(Cle.messageAdministration),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF7FE0BB),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  texte,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Afficheur extends StatelessWidget {
  const _Afficheur({
    required this.session,
    required this.config,
    required this.phase,
  });

  final Session? session;
  final ConfigParcmetre config;
  final _Phase phase;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final tr = Trad.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF080D11),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: phase == _Phase.alerte ? rougeAlerte : const Color(0xFF1F2B35),
        ),
      ),
      child: s != null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ligne(
                  tr.t(Cle.montantInsere),
                  formatDT(s.montantMillimes),
                  true,
                ),
                const SizedBox(height: 6),
                _ligne(
                  tr.t(Cle.dureeAchetee),
                  formatMinutes(s.dureeMinutes(config.prixMinuteMillimes)),
                  false,
                ),
                const SizedBox(height: 6),
                _ligne(
                  tr.t(Cle.sessionNumero, [s.id]),
                  tr.t(Cle.sessionOuverteA, [formatHeure(s.dateHeure)]),
                  false,
                ),
                const SizedBox(height: 10),
                Text(
                  tr.t(Cle.minimumRequis, [formatDT(config.montantMinMillimes)]),
                  style: const TextStyle(fontSize: 11, color: Colors.white38),
                ),
              ],
            )
          : Column(
              children: [
                Text(
                  tr.t(Cle.inserezPiece),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr.t(Cle.tarif, [
                    config.prixMinuteMillimes,
                    formatDT(config.montantMinMillimes),
                  ]),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.white38),
                ),
              ],
            ),
    );
  }

  Widget _ligne(String libelle, String valeur, bool miseEnAvant) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(libelle, style: const TextStyle(fontSize: 12, color: Colors.white54)),
        Text(
          valeur,
          style: TextStyle(
            fontSize: miseEnAvant ? 20 : 14,
            fontWeight: miseEnAvant ? FontWeight.w800 : FontWeight.w600,
            color: miseEnAvant ? const Color(0xFF7FE0BB) : Colors.white,
          ),
        ),
      ],
    );
  }
}

class _BandeAlerte extends StatelessWidget {
  const _BandeAlerte({required this.timeOut});

  final int timeOut;

  @override
  Widget build(BuildContext context) {
    final tr = Trad.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: rougeAlerte.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: rougeAlerte.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active, color: rougeAlerte, size: 18),
              const SizedBox(width: 8),
              Text(
                tr.t(Cle.bandeAlerteTitre),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: Color(0xFFFFB3AE),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            tr.t(Cle.bandeAlerteTexte, [
              timeOut,
              _EcranClientState.dureeAlerte,
            ]),
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _Fente extends StatefulWidget {
  const _Fente({required this.accepte, required this.onPiece});

  final bool accepte;
  final ValueChanged<int> onPiece;

  @override
  State<_Fente> createState() => _FenteState();
}

class _FenteState extends State<_Fente> {
  bool _survol = false;

  @override
  Widget build(BuildContext context) {
    final tr = Trad.of(context);
    return DragTarget<int>(
      onWillAcceptWithDetails: (_) => widget.accepte,
      onAcceptWithDetails: (details) {
        setState(() => _survol = false);
        widget.onPiece(details.data);
      },
      onMove: (_) {
        if (!_survol) setState(() => _survol = true);
      },
      onLeave: (_) => setState(() => _survol = false),
      builder: (context, candidats, rejetes) {
        final actif = candidats.isNotEmpty || _survol;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: actif
                ? vertTunis.withValues(alpha: 0.18)
                : const Color(0xFF0E1419),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: actif
                  ? vertTunis
                  : (widget.accepte ? const Color(0xFF33414D) : const Color(0xFF3A2B2B)),
              width: actif ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.input,
                size: 18,
                color: widget.accepte ? Colors.white54 : Colors.white24,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  widget.accepte
                      ? tr.t(Cle.fenteOuverte)
                      : tr.t(Cle.fenteFermee),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.3,
                    fontWeight: FontWeight.w600,
                    color: widget.accepte ? Colors.white60 : Colors.white30,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _JetonDraggable extends StatelessWidget {
  const _JetonDraggable({
    required this.piece,
    required this.actif,
    required this.onInserer,
  });

  final _Piece piece;
  final bool actif;
  final ValueChanged<int> onInserer;

  @override
  Widget build(BuildContext context) {
    final jeton = _Jeton(piece: piece, actif: actif, taille: 62);
    if (!actif) return jeton;
    return Draggable<int>(
      data: piece.valeur,
      feedback: Material(
        color: Colors.transparent,
        child: _Jeton(piece: piece, actif: true, taille: 68, eleve: true),
      ),
      childWhenDragging: Opacity(opacity: 0.3, child: jeton),
      child: GestureDetector(
        onTap: () => onInserer(piece.valeur),
        child: jeton,
      ),
    );
  }
}

class _Jeton extends StatelessWidget {
  const _Jeton({
    required this.piece,
    required this.actif,
    required this.taille,
    this.eleve = false,
  });

  final _Piece piece;
  final bool actif;
  final double taille;
  final bool eleve;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [piece.couleur, piece.couleur.withValues(alpha: 0.55)],
        ),
        border: Border.all(color: Colors.white24, width: 1.5),
        boxShadow: eleve
            ? const [BoxShadow(color: Colors.black54, blurRadius: 16, offset: Offset(0, 6))]
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        piece.libelle,
        style: TextStyle(
          fontSize: piece.libelle.length > 3 ? 13 : 15,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF20262C),
        ),
      ),
    );
  }
}
