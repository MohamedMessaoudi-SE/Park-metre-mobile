import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import 'i18n/traductions.dart';
import 'screens/ecran_accueil.dart';
import 'state/magasin_parcmetre.dart';
import 'state/scope.dart';
import 'state/stockage.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final magasin = MagasinParcmetre(StockagePrefs());
  await magasin.charger();
  // Premier lancement : l'interface suit la langue du téléphone.
  if (!magasin.etatRestaure) {
    magasin.appliquerLangueAppareil(
      PlatformDispatcher.instance.locale.languageCode,
    );
  }
  runApp(ParcmetreApp(magasin: magasin));
}

class ParcmetreApp extends StatelessWidget {
  const ParcmetreApp({super.key, required this.magasin});

  final MagasinParcmetre magasin;

  @override
  Widget build(BuildContext context) {
    return ParcmetreScope(
      magasin: magasin,
      child: MaterialApp(
        title: 'Parcmètre — Municipalité de Tunis',
        onGenerateTitle: (context) => Trad.of(context).t(Cle.appTitre),
        debugShowCheckedModeBanner: false,
        theme: themeParcmetre,
        home: const EcranAccueil(),
      ),
    );
  }
}
