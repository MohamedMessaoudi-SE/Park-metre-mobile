import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n/traductions.dart';
import '../models/config_parcmetre.dart';
import '../models/donnees_parcmetre.dart';
import '../models/session.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../utils/formats.dart';
import 'ecran_messages.dart';

/// Activité **Administration** (accès contrôlé par code).
class EcranAdmin extends StatefulWidget {
  const EcranAdmin({super.key});

  @override
  State<EcranAdmin> createState() => _EcranAdminState();
}

class _EcranAdminState extends State<EcranAdmin> {
  bool _connecte = false;

  @override
  Widget build(BuildContext context) {
    if (!_connecte) {
      return _Connexion(onOk: () => setState(() => _connecte = true));
    }
    return _TableauBord(
      onDeconnexion: () => setState(() => _connecte = false),
    );
  }
}

// -----------------------------------------------------------------------------
// Connexion
// -----------------------------------------------------------------------------

class _Connexion extends StatefulWidget {
  const _Connexion({required this.onOk});

  final VoidCallback onOk;

  @override
  State<_Connexion> createState() => _ConnexionState();
}

class _ConnexionState extends State<_Connexion> {
  final TextEditingController _code = TextEditingController();
  bool _erreur = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _soumettre() {
    final magasin = ParcmetreScope.lire(context);
    if (magasin.verifierCodeAdmin(_code.text)) {
      widget.onOk();
      return;
    }
    setState(() {
      _erreur = true;
      _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tr = Trad.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.lock_outline, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        tr.t(Cle.accesControle),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr.t(Cle.saisirCode),
                    style: const TextStyle(fontSize: 12, color: Colors.white60),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _code,
                    autofocus: true,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onSubmitted: (_) => _soumettre(),
                    decoration: InputDecoration(
                      labelText: tr.t(Cle.champCodePin),
                      errorText: _erreur ? tr.t(Cle.codeIncorrect) : null,
                      prefixIcon: const Icon(Icons.password, size: 18),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: _soumettre,
                      child: Text(tr.t(Cle.seConnecter)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Tableau de bord administrateur
// -----------------------------------------------------------------------------

class _TableauBord extends StatelessWidget {
  const _TableauBord({required this.onDeconnexion});

  final VoidCallback onDeconnexion;

  void _ouvrirMessages(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranMessages()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final magasin = ParcmetreScope.of(context);
    final tr = Trad(magasin.langue);
    final nonLus = magasin.messagesNonLus;

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr.t(Cle.ongletAdministration),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _ouvrirMessages(context),
                  tooltip: tr.t(Cle.messages),
                  icon: Badge.count(
                    count: nonLus,
                    isLabelVisible: nonLus > 0,
                    child: const Icon(Icons.notifications_outlined, size: 20),
                  ),
                ),
                TextButton.icon(
                  onPressed: onDeconnexion,
                  icon: const Icon(Icons.logout, size: 16),
                  label: Text(tr.t(Cle.seDeconnecter)),
                ),
              ],
            ),
          ),
          TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            indicatorColor: vertTunis,
            tabs: [
              Tab(text: tr.t(Cle.tableauDeBord)),
              Tab(text: tr.t(Cle.ongletConfiguration)),
              Tab(text: tr.t(Cle.ongletMaintenance)),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _OngletTableauDeBord(),
                _OngletConfiguration(),
                _OngletMaintenance(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Onglet Tableau de bord
// -----------------------------------------------------------------------------

class _OngletTableauDeBord extends StatefulWidget {
  const _OngletTableauDeBord();

  @override
  State<_OngletTableauDeBord> createState() => _OngletTableauDeBordState();
}

class _OngletTableauDeBordState extends State<_OngletTableauDeBord> {
  bool _seulementInachevees = false;

  Future<void> _viderCaisse() async {
    final magasin = ParcmetreScope.lire(context);
    final tr = Trad.lire(context);
    final messenger = ScaffoldMessenger.of(context);
    final montant = formatDT(magasin.donnees.encaisseMillimes);
    final confirme = await _confirmer(
      context,
      tr.t(Cle.confirmerVidage, [montant]),
    );
    if (!confirme) return;
    final ok = magasin.viderCaisse();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok ? tr.t(Cle.vidageEnregistre) : tr.t(Cle.caisseDejaVide),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _remplacerBobine() async {
    final magasin = ParcmetreScope.lire(context);
    final tr = Trad.lire(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirme = await _confirmer(context, tr.t(Cle.confirmerBobine));
    if (!confirme) return;
    final ok = magasin.remplacerBobine();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok ? tr.t(Cle.bobineRemplacee) : tr.t(Cle.bobineDejaPleine),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final magasin = ParcmetreScope.of(context);
    final donnees = magasin.donnees;
    final tr = Trad(magasin.langue);
    final sessions = _seulementInachevees
        ? donnees.sessions.where((s) => !s.acheve).toList(growable: false)
        : donnees.sessions;
    final ratio = donnees.stockTickets / DonneesParcmetre.stockMax;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _kpi(
                  tr.t(Cle.etatAppareil),
                  tr.etat(donnees.config.etat),
                  detail:
                      '${donnees.config.zone} · ${donnees.config.localisationGps}',
                ),
                const Divider(height: 20, color: Color(0xFF283541)),
                _kpi(
                  tr.t(Cle.montantCaisse),
                  formatDT(donnees.encaisseMillimes),
                  detail:
                      '${tr.t(Cle.sommeSessions)} : ${formatDT(donnees.sommeSessionsMillimes)}',
                  action: FilledButton.tonal(
                    onPressed:
                        donnees.encaisseMillimes > 0 ? _viderCaisse : null,
                    child: Text(tr.t(Cle.operationViderBouton)),
                  ),
                ),
                const Divider(height: 20, color: Color(0xFF283541)),
                _kpi(
                  tr.t(Cle.compteurTickets),
                  '${donnees.stockTickets}',
                  detail: tr.t(Cle.ticketsRestants, [
                    donnees.stockTickets,
                    DonneesParcmetre.stockMax,
                  ]),
                  action: FilledButton.tonal(
                    onPressed: donnees.stockTickets < DonneesParcmetre.stockMax
                        ? _remplacerBobine
                        : null,
                    child: Text(tr.t(Cle.boutonRemplacerBobine)),
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    backgroundColor: const Color(0xFF0E1419),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ratio < 0.2 ? rougeAlerte : vertTunis,
                    ),
                  ),
                ),
                const Divider(height: 20, color: Color(0xFF283541)),
                _kpi(
                  tr.t(Cle.transactionsInachevees),
                  '${donnees.sessionsInachevees}',
                  detail: donnees.caisseConcorde
                      ? tr.t(Cle.caisseConcorde)
                      : tr.t(Cle.ecartDetecte),
                ),
                if (donnees.dernierVidage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    tr.t(Cle.dernierVidage, [
                      formatDateHeure(donnees.dernierVidage!, magasin.langue),
                    ]),
                    style: const TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr.t(Cle.tableSession, [sessions.length]),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  donnees.sessions.length == 1
                      ? tr.t(Cle.resumeSessionsUne, [
                          donnees.sessions.length -
                              donnees.sessionsInachevees,
                          donnees.sessionsInachevees,
                        ])
                      : tr.t(Cle.resumeSessions, [
                          donnees.sessions.length,
                          donnees.sessions.length -
                              donnees.sessionsInachevees,
                          donnees.sessionsInachevees,
                        ]),
                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr.t(Cle.filtreInachevees),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                    Switch(
                      value: _seulementInachevees,
                      onChanged: (valeur) =>
                          setState(() => _seulementInachevees = valeur),
                    ),
                  ],
                ),
                if (sessions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      tr.t(Cle.aucuneSession),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white54,
                      ),
                    ),
                  )
                else ...[
                  const _EnteteSessions(),
                  const Divider(height: 16, color: Color(0xFF283541)),
                  for (final session in sessions.reversed)
                    _LigneSession(session: session),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _kpi(
    String libelle,
    String valeur, {
    String? detail,
    Widget? action,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                libelle,
                style: const TextStyle(fontSize: 12, color: Colors.white60),
              ),
            ),
            Text(
              valeur,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF7FE0BB),
              ),
            ),
          ],
        ),
        if (detail != null) ...[
          const SizedBox(height: 2),
          Text(
            detail,
            style: const TextStyle(fontSize: 11, color: Colors.white38),
          ),
        ],
        if (action != null) ...[
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: action),
        ],
      ],
    );
  }
}

class _EnteteSessions extends StatelessWidget {
  const _EnteteSessions();

  @override
  Widget build(BuildContext context) {
    final tr = Trad.of(context);
    const style = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: Colors.white54,
    );
    return Row(
      children: [
        SizedBox(width: 44, child: Text(tr.t(Cle.colId), style: style)),
        Expanded(child: Text(tr.t(Cle.colDateHeure), style: style)),
        SizedBox(
          width: 84,
          child: Text(
            tr.t(Cle.colMontant),
            style: style,
            textAlign: TextAlign.right,
          ),
        ),
        SizedBox(
          width: 66,
          child: Text(
            tr.t(Cle.colAcheve),
            style: style,
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

class _LigneSession extends StatelessWidget {
  const _LigneSession({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final tr = Trad.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text('${session.id}', style: const TextStyle(fontSize: 12)),
          ),
          Expanded(
            child: Text(
              formatDateHeure(session.dateHeure, tr.langue),
              style: const TextStyle(fontSize: 12),
            ),
          ),
          SizedBox(
            width: 84,
            child: Text(
              formatDT(session.montantMillimes),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          SizedBox(
            width: 66,
            child: Text(
              session.acheve ? tr.t(Cle.oui) : tr.t(Cle.non),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: session.acheve
                    ? const Color(0xFF7FE0BB)
                    : const Color(0xFFFFC178),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Onglet Configuration
// -----------------------------------------------------------------------------

class _OngletConfiguration extends StatefulWidget {
  const _OngletConfiguration();

  @override
  State<_OngletConfiguration> createState() => _OngletConfigurationState();
}

class _OngletConfigurationState extends State<_OngletConfiguration> {
  late TextEditingController _prix;
  late TextEditingController _timeOut;
  late TextEditingController _montantMin;
  late TextEditingController _ip;
  late TextEditingController _latitude;
  late TextEditingController _longitude;
  late TextEditingController _zone;
  late TextEditingController _commune;
  final TextEditingController _message = TextEditingController();
  EtatParcmetre _etat = EtatParcmetre.enService;
  bool _initialise = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialise) return;
    _initialise = true;
    final config = ParcmetreScope.lire(context).config;
    _prix = TextEditingController(text: '${config.prixMinuteMillimes}');
    _timeOut = TextEditingController(text: '${config.timeOutSecondes}');
    _montantMin = TextEditingController(
      text: (config.montantMinMillimes / 1000).toStringAsFixed(3),
    );
    _ip = TextEditingController(text: config.adresseIp);
    _latitude = TextEditingController(text: config.latitude.toString());
    _longitude = TextEditingController(text: config.longitude.toString());
    _zone = TextEditingController(text: config.zone);
    _commune = TextEditingController(text: config.commune);
    _etat = config.etat;
  }

  @override
  void dispose() {
    _prix.dispose();
    _timeOut.dispose();
    _montantMin.dispose();
    _ip.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _zone.dispose();
    _commune.dispose();
    _message.dispose();
    super.dispose();
  }

  double? _nombre(String texte) =>
      double.tryParse(texte.trim().replaceAll(',', '.'));

  void _enregistrer() {
    final magasin = ParcmetreScope.lire(context);
    final config = magasin.config;
    final prix = int.tryParse(_prix.text.trim()) ?? config.prixMinuteMillimes;
    final timeOut = int.tryParse(_timeOut.text.trim()) ?? config.timeOutSecondes;
    final montantDT = _nombre(_montantMin.text);
    final nouvelle = config.copyWith(
      prixMinuteMillimes: prix,
      timeOutSecondes: timeOut,
      montantMinMillimes:
          montantDT == null ? config.montantMinMillimes : (montantDT * 1000).round(),
      etat: _etat,
      adresseIp: _ip.text,
      latitude: _nombre(_latitude.text) ?? config.latitude,
      longitude: _nombre(_longitude.text) ?? config.longitude,
      zone: _zone.text,
      commune: _commune.text,
    );
    magasin.majConfiguration(nouvelle);
    // On réaffiche les valeurs réellement enregistrées (après assainissement).
    final enregistree = magasin.config;
    setState(() {
      _prix.text = '${enregistree.prixMinuteMillimes}';
      _timeOut.text = '${enregistree.timeOutSecondes}';
      _montantMin.text = (enregistree.montantMinMillimes / 1000).toStringAsFixed(3);
      _ip.text = enregistree.adresseIp;
      _latitude.text = enregistree.latitude.toString();
      _longitude.text = enregistree.longitude.toString();
      _zone.text = enregistree.zone;
      _commune.text = enregistree.commune;
      _etat = enregistree.etat;
    });
    _snack(tr.t(Cle.configurationEnregistree));
  }

  void _publierMessage() {
    final magasin = ParcmetreScope.lire(context);
    final ok = magasin.publierMessageAuClient(_message.text);
    if (ok) _message.clear();
    _snack(tr.t(ok ? Cle.messageEnvoye : Cle.messageVide));
  }

  void _snack(String texte) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(texte), behavior: SnackBarBehavior.floating),
      );
  }

  Trad get tr => Trad.lire(context);

  @override
  Widget build(BuildContext context) {
    final magasin = ParcmetreScope.of(context);
    final tr = Trad(magasin.langue);
    final donnees = magasin.donnees;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr.t(Cle.tableConfig),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                _champ(_prix, tr.t(Cle.champPrixMinute), TextInputType.number),
                const SizedBox(height: 10),
                _champ(_timeOut, tr.t(Cle.champTimeOut), TextInputType.number),
                const SizedBox(height: 10),
                _champ(_montantMin, tr.t(Cle.champMontantMin),
                    const TextInputType.numberWithOptions(decimal: true)),
                const SizedBox(height: 10),
                DropdownButtonFormField<EtatParcmetre>(
                  initialValue: _etat,
                  decoration: InputDecoration(labelText: tr.t(Cle.champEtat)),
                  items: [
                    for (final etat in EtatParcmetre.values)
                      DropdownMenuItem(value: etat, child: Text(tr.etat(etat))),
                  ],
                  onChanged: (valeur) {
                    if (valeur != null) setState(() => _etat = valeur);
                  },
                ),
                const SizedBox(height: 10),
                _champ(_ip, tr.t(Cle.champIp), TextInputType.text),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _champ(
                        _latitude,
                        tr.t(Cle.champLatitude),
                        const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _champ(
                        _longitude,
                        tr.t(Cle.champLongitude),
                        const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _champ(_zone, tr.t(Cle.champZone), TextInputType.text),
                const SizedBox(height: 10),
                _champ(_commune, tr.t(Cle.champCommune), TextInputType.text),
                const SizedBox(height: 16),
                SizedBox(
                  height: 46,
                  child: FilledButton(
                    onPressed: _enregistrer,
                    child: Text(tr.t(Cle.enregistrerConfiguration)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _compteur(tr.t(Cle.tpb), '${donnees.ticketsUtilises}'),
                _compteur(tr.t(Cle.cgps), '${donnees.nbRelevesGps}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr.t(Cle.messageAuClient),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr.t(Cle.messageAuClientAide),
                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _message,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: tr.t(Cle.messageAuClient),
                    prefixIcon: const Icon(Icons.campaign_outlined, size: 18),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonal(
                    onPressed: _publierMessage,
                    child: Text(tr.t(Cle.envoyerMessage)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _champ(
    TextEditingController controleur,
    String libelle,
    TextInputType type,
  ) {
    return TextField(
      controller: controleur,
      keyboardType: type,
      decoration: InputDecoration(labelText: libelle),
    );
  }

  Widget _compteur(String libelle, String valeur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              libelle,
              style: const TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ),
          Text(
            valeur,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Onglet Maintenance
// -----------------------------------------------------------------------------

class _OngletMaintenance extends StatefulWidget {
  const _OngletMaintenance();

  @override
  State<_OngletMaintenance> createState() => _OngletMaintenanceState();
}

class _OngletMaintenanceState extends State<_OngletMaintenance> {
  final TextEditingController _motif = TextEditingController();

  @override
  void dispose() {
    _motif.dispose();
    super.dispose();
  }

  void _declarerPanne() {
    final magasin = ParcmetreScope.lire(context);
    final tr = Trad.lire(context);
    final motif = _motif.text.trim();
    if (!magasin.declarerPanne(motif)) return;
    _motif.clear();
    _snack(tr.t(Cle.msgPanne, [motif.isEmpty ? '—' : motif]));
  }

  void _retablirService() {
    final magasin = ParcmetreScope.lire(context);
    final tr = Trad.lire(context);
    if (!magasin.retablirService(_motif.text)) return;
    _motif.clear();
    _snack(tr.t(Cle.msgRemiseEnService));
  }

  void _snack(String texte) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(texte), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final magasin = ParcmetreScope.of(context);
    final donnees = magasin.donnees;
    final tr = Trad(magasin.langue);
    final arret = magasin.arretOuvert;
    final enService = donnees.config.enService;
    final arrets = magasin.arrets.reversed.toList(growable: false);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr.t(Cle.depannage),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  arret == null
                      ? tr.t(Cle.etatEnService)
                      : tr.t(Cle.arretEnCours, [
                          formatDateHeure(arret.debut, tr.langue),
                        ]),
                  style: TextStyle(
                    fontSize: 12,
                    color: arret == null ? Colors.white60 : const Color(0xFFFFC178),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _motif,
                  decoration: InputDecoration(
                    labelText: tr.t(Cle.motifPanne),
                    prefixIcon: const Icon(Icons.build_outlined, size: 18),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonal(
                    onPressed: enService ? _declarerPanne : _retablirService,
                    child: Text(
                      enService
                          ? tr.t(Cle.declarerPanne)
                          : tr.t(Cle.remettreEnService),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr.t(Cle.historiqueArrets),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                if (arrets.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      tr.t(Cle.aucunArret),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white54,
                      ),
                    ),
                  )
                else
                  for (final arret in arrets)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            arret.enCours
                                ? Icons.error_outline
                                : Icons.build_circle_outlined,
                            size: 16,
                            color: arret.enCours ? rougeAlerte : vertTunis,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  arret.motif,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  arret.enCours
                                      ? tr.t(Cle.arretEnCours, [
                                          formatDateHeure(
                                            arret.debut,
                                            tr.langue,
                                          ),
                                        ])
                                      : '${formatDateHeure(arret.debut, tr.langue)} → '
                                          '${formatDateHeure(arret.fin!, tr.langue)}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white38,
                                  ),
                                ),
                                Text(
                                  tr.t(Cle.arretDuree, [
                                    formatMinutes(
                                      arret
                                          .duree(DateTime.now())
                                          .inMinutes,
                                    ),
                                  ]),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white38,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr.t(Cle.compteursMachine),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 10),
                _compteur(tr.t(Cle.compteurEtat), tr.etat(donnees.config.etat)),
                _compteur(
                  tr.t(Cle.compteurReinitialisations),
                  '${donnees.nbReinitialisations}',
                ),
                _compteur(tr.t(Cle.compteurVidages), '${donnees.nbVidages}'),
                _compteur(tr.t(Cle.compteurIp), donnees.config.adresseIp),
                _compteur(
                  tr.t(Cle.compteurLocalisation),
                  donnees.config.localisationGps,
                ),
                _compteur(tr.t(Cle.compteurZone), donnees.config.zone),
                _compteur(
                  tr.t(Cle.compteurTicketsUtilises),
                  '${donnees.ticketsUtilises}',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _compteur(String libelle, String valeur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              libelle,
              style: const TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ),
          Text(
            valeur,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Utilitaire
// -----------------------------------------------------------------------------

Future<bool> _confirmer(BuildContext context, String question) async {
  final tr = Trad.lire(context);
  final reponse = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr.t(Cle.confirmation)),
      content: Text(question),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(tr.t(Cle.annuler)),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(tr.t(Cle.confirmer)),
        ),
      ],
    ),
  );
  return reponse ?? false;
}
