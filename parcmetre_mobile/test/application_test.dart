import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parcmetre_mobile/i18n/traductions.dart';
import 'package:parcmetre_mobile/main.dart';
import 'package:parcmetre_mobile/state/magasin_parcmetre.dart';
import 'package:parcmetre_mobile/state/stockage.dart';

void main() {
  testWidgets('l\'application démarre sur l\'écran client', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final magasin = MagasinParcmetre(StockageMemoire());
    await magasin.charger();

    await tester.pumpWidget(ParcmetreApp(magasin: magasin));
    await tester.pump();

    expect(find.text('Insérez une pièce pour démarrer'), findsOneWidget);
    expect(find.text('Projet Parcmètre'), findsOneWidget);
    expect(find.text('FENTE À MONNAIE — déposez une pièce ici'), findsOneWidget);
  });

  testWidgets('l\'onglet Administration demande le code d\'accès',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final magasin = MagasinParcmetre(StockageMemoire());
    await magasin.charger();

    await tester.pumpWidget(ParcmetreApp(magasin: magasin));
    await tester.pump();

    await tester.tap(find.text('Administration'));
    await tester.pumpAndSettle();

    expect(find.text('Accès contrôlé'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });

  testWidgets('le sélecteur FR / EN bascule toute l\'interface en anglais',
      (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final magasin = MagasinParcmetre(StockageMemoire());
    await magasin.charger();

    await tester.pumpWidget(ParcmetreApp(magasin: magasin));
    await tester.pump();

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(magasin.langue, Langue.en);
    expect(find.text('Parking Meter'), findsOneWidget);
    expect(find.text('Insert a coin to start'), findsOneWidget);
    expect(find.text('COIN SLOT — drop a coin here'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);

    await tester.tap(find.text('Administration'));
    await tester.pumpAndSettle();
    expect(find.text('Restricted access'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);

    await tester.tap(find.text('FR'));
    await tester.pumpAndSettle();
    expect(magasin.langue, Langue.fr);
    expect(find.text('Accès contrôlé'), findsOneWidget);
  });

  group('Traductions', () {
    test('chaque clé est traduite en français et en anglais', () {
      for (final cle in Cle.values) {
        expect(
          Trad(Langue.fr).t(cle),
          isNot(cle.name),
          reason: 'Traduction française manquante : ${cle.name}',
        );
        expect(
          Trad(Langue.en).t(cle),
          isNot(cle.name),
          reason: 'Traduction anglaise manquante : ${cle.name}',
        );
      }
    });

    test('les jetons {0}, {1}… sont identiques dans les deux langues', () {
      final modele = RegExp(r'\{\d+\}');
      for (final cle in Cle.values) {
        final fr = modele
            .allMatches(Trad(Langue.fr).t(cle))
            .map((m) => m.group(0))
            .toList()
          ..sort();
        final en = modele
            .allMatches(Trad(Langue.en).t(cle))
            .map((m) => m.group(0))
            .toList()
          ..sort();
        expect(en, fr, reason: 'Jetons différents : ${cle.name}');
      }
    });

    test('la langue du téléphone est appliquée au premier lancement', () async {
      final magasin = MagasinParcmetre(StockageMemoire());
      await magasin.charger();
      expect(magasin.etatRestaure, isFalse);

      magasin.appliquerLangueAppareil('en-GB');
      expect(magasin.langue, Langue.en);
      expect(langueDepuisCode('fr-FR'), Langue.fr);
      expect(langueDepuisCode('ar-TN'), Langue.fr);
    });
  });
}
