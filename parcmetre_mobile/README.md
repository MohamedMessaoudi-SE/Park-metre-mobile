# Parcmètre — Application mobile Flutter

Simulateur du parcmètre de la **Municipalité de Tunis** (zone *Lafayette*), réalisé
en **Flutter / Dart** d'après le cahier des charges du projet GLSI 2026-2027.

## Prérequis

- Flutter 3.29+ (testé avec **Flutter 3.41.6 / Dart 3.11.4**)
- Un appareil Android, un émulateur, un iPhone ou Chrome (`flutter devices`)

## Lancer l'application

```bash
cd parcmetre_mobile
flutter pub get
flutter run
```

Pour choisir la cible :

```bash
flutter run -d chrome     # navigateur
flutter run -d windows    # bureau Windows (nécessite Visual Studio)
flutter run -d <device>   # appareil ou émulateur Android / iOS
```

## Vérifications

```bash
flutter analyze           # analyse statique
flutter test              # tests unitaires du magasin (règles de gestion)
```

## Construire une application

```bash
flutter build apk --release     # Android (nécessite le SDK Android)
flutter build appbundle         # Android App Bundle
flutter build ipa               # iOS (macOS + Xcode)
flutter build web               # version web
```

## Fonctionnalités

### Interface

- **Sélecteur de langue FR / EN** dans la barre de titre : toute l'interface
  (client, administration, ticket) est traduite ; le choix est persisté avec
  l'état de l'application. Au premier lancement, l'application suit la langue
  du téléphone (français par défaut).

### Activité client

- Insertion de pièces (50, 100, 200, 500 millimes, 1 DT) par **glisser-déposer**
  sur la fente ou par simple appui.
- Ouverture automatique d'une **session** à la première pièce (ID auto-incrémenté,
  DateHeure, Montant, Achevé).
- **Bouton rouge** : annulation, message « récupérez votre argent »,
  la session n'est pas enregistrée.
- **Bouton vert** : validation si le montant minimum (1 DT) est atteint,
  **ticket affiché en toast**, argent encaissé, session enregistrée comme achevée.
- **Time-out** (1 mn par défaut) : signal sonore + vibration pendant **10 secondes** ;
  sans réaction, l'argent est encaissé et la session est enregistrée **inachevée**.

### Activité administration (accès contrôlé)

- Connexion par code PIN — **code par défaut : `1234`**.
- **Tableau de bord** : état de l'appareil, montant en caisse (+ *Vider la
  caisse*), compteur de tickets et jauge de bobine (+ *Remplacer la bobine*),
  transactions inachevées, tableau des sessions avec filtre « inachevées ».
- **Configuration** : table `Config` (PrixMinute, TimeOut, MontantMin, Etat,
  Adresse IP, latitude/longitude, zone, commune), compteurs **Tpb** (tickets
  utilisés) et **Cgps** (relevés GPS), et **message au client** affiché sur
  l'écran client et imprimé sur le ticket.
- **Maintenance** : **dépannage** (déclarer une panne avec motif, remettre en
  service) et **historique des arrêts** (motif, période, durée).
- **Messagerie** : cloche avec badge de non-lus et journal des événements
  système (bobine vide, time-out, écart de caisse, panne, remise en service,
  vidage, remplacement de bobine, réinitialisation) ; marquage lu et suppression.

## Architecture

```
lib/
├── main.dart                    point d'entrée, chargement de l'état, thème
├── theme.dart                   couleurs et thème Material 3
├── models/
│   ├── config_parcmetre.dart    table Config
│   ├── arret.dart               historique des arrêts (maintenance)
│   ├── message.dart             messagerie (journal + message client)
│   ├── session.dart             table Session
│   └── donnees_parcmetre.dart   état global (sessions, caisse, messages…)
├── state/
│   ├── magasin_parcmetre.dart   ChangeNotifier : toutes les règles de gestion
│   ├── scope.dart               InheritedNotifier (accès au magasin)
│   └── stockage.dart            persistance (shared_preferences / mémoire)
├── i18n/
│   ├── langue.dart              Langue (fr / en) et persistance du choix
│   └── traductions.dart         table de traduction FR / EN, helper Trad
├── screens/
│   ├── ecran_accueil.dart       navigation Client / Administration
│   ├── ecran_client.dart        fente, pièces, time-out, ticket
│   ├── ecran_admin.dart         connexion PIN, tableau de bord, config, maintenance
│   └── ecran_messages.dart      journal de la messagerie de l'administrateur
├── widgets/
│   ├── selecteur_langue.dart    bascule FR / EN de la barre de titre
│   └── toast_ticket.dart        ticket imprimé affiché en toast
└── utils/
    └── formats.dart             formats DT, dates et durées
```

Les montants sont stockés en **millimes** (entiers) pour éviter les erreurs
d'arrondi, puis affichés en dinars (`1,200 DT`). L'état est persisté en JSON via
`shared_preferences` sous la clé `parcmetre-state`.

## Réinitialiser les données

- Depuis l'application : *Administration → Encaissements → Vider la caisse →
  Réinitialiser*.
- Sinon, désinstaller l'application ou effacer les données de l'application
  (Android : *Paramètres → Applications → Parcmètre → Stockage → Effacer*).

## Documentation

- `docs/Rapport-Projet-Parcmetre.md` — rapport complet (analyse, UML, tests, améliorations)
- `docs/architecture/ARCHITECTURE-OVERVIEW.md` — architecture, couches, cycle de vie
- `docs/architecture/modele-donnees.md` — tables `Config` / `Session`, persistance
- `docs/architecture/regles-et-diagrammes.md` — règles de gestion, traçabilité, UML
