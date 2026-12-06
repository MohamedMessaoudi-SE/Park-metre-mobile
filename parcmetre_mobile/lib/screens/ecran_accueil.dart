import 'package:flutter/material.dart';

import '../i18n/traductions.dart';
import '../state/scope.dart';
import '../theme.dart';
import '../widgets/selecteur_langue.dart';
import 'ecran_admin.dart';
import 'ecran_client.dart';

/// Coquille de l'application : en-tête + navigation Client / Administration.
class EcranAccueil extends StatefulWidget {
  const EcranAccueil({super.key});

  @override
  State<EcranAccueil> createState() => _EcranAccueilState();
}

class _EcranAccueilState extends State<EcranAccueil> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final magasin = ParcmetreScope.of(context);
    final tr = Trad(magasin.langue);
    final enService = magasin.acceptePieces;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: enService ? vertTunis : rougeAlerte,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                tr.t(Cle.appTitre),
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
              ),
            ),
          ],
        ),
        actions: [
          const SelecteurLangue(),
          Padding(
            padding: const EdgeInsets.only(left: 6, right: 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 92),
                child: Text(
                  magasin.config.zone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: const [
          EcranClient(),
          EcranAdmin(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.local_parking_outlined),
            selectedIcon: const Icon(Icons.local_parking),
            label: tr.t(Cle.ongletClient),
          ),
          NavigationDestination(
            icon: const Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: const Icon(Icons.admin_panel_settings),
            label: tr.t(Cle.ongletAdministration),
          ),
        ],
      ),
    );
  }
}
