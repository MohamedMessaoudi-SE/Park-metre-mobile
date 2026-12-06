# Architecture — Parcmètre Flutter (GLSI 2026-2027)

Documentation technique de l'application mobile Flutter du parcmètre
(Municipalité de Tunis, zone Lafayette).

## Sommaire de la documentation

| Fichier | Contenu |
|---------|---------|
| `ARCHITECTURE-OVERVIEW.md` | Ce document : vue d'ensemble, couches, cycle de vie, flux |
| `modele-donnees.md` | Tables `Config` et `Session`, état global, persistance JSON |
| `regles-et-diagrammes.md` | Règles de gestion, traçabilité code, diagrammes UML |
| `../Rapport-Projet-Parcmetre.md` | Rapport complet du projet (analyse, UML, tests, améliorations) |

## 1. Nature de l'application

Application **Flutter** (Dart), **autonome** : elle ne dépend d'aucun serveur et
simule le calculateur embarqué d'un horodateur. Elle est destinée aux appareils
**Android** et **iOS** ; les cibles web et bureau servent à la démonstration et aux
tests.

| Élément | Valeur |
|---------|--------|
| Framework | Flutter 3.41 (Material 3) |
| Langage | Dart 3.11 |
| Gestion d'état | `ChangeNotifier` + `InheritedNotifier` (aucun package externe) |
| Persistance | `shared_preferences`, clé `parcmetre-state`, JSON |
| Son / vibration | `SystemSound` + `HapticFeedback` (SDK Flutter) |
| Glisser-déposer | `Draggable` / `DragTarget` (SDK Flutter) |
| Tests | `flutter_test`, 19 tests unitaires |

## 2. Couches

```mermaid
flowchart TB
    subgraph P["Présentation"]
        A1["EcranAccueil"]
        A2["EcranClient"]
        A3["EcranAdmin"]
        A4["ToastTicket"]
    end
    subgraph E["État"]
        B1["ParcmetreScope<br/>(InheritedNotifier)"]
        B2["MagasinParcmetre<br/>(ChangeNotifier)"]
    end
    subgraph M["Modèle"]
        C1["DonneesParcmetre"]
        C2["ConfigParcmetre"]
        C3["Session"]
    end
    subgraph S["Persistance"]
        D1["Stockage (abstrait)"]
        D2["StockagePrefs"]
        D3["StockageMemoire"]
    end
    P --> E --> M
    B2 --> S
```

### Rôle de chaque couche

**Modèle** — Objets immuables (`@immutable`) avec `copyWith`, `toJson` et
`fromJson`. Aucune logique d'interface, aucune dépendance à Flutter en dehors de
`@immutable`.

**État** — `MagasinParcmetre` contient l'état persistant (`DonneesParcmetre`) et la
session ouverte (`Session?`). Toutes les mutations y sont centralisées et se
terminent par `notifyListeners()` puis, si l'état est persistant, par une écriture
asynchrone. Les méthodes renvoient un `bool` : `true` si l'opération est acceptée,
ce qui permet à l'interface d'afficher un message précis.

**Présentation** — Widgets sans état métier. Ils lisent le magasin via
`ParcmetreScope.of(context)` (abonnement + reconstruction) ou
`ParcmetreScope.lire(context)` (lecture dans un callback, sans abonnement).

**Persistance** — Interface `Stockage` avec deux implémentations ; l'injection
permet de tester le magasin sans plugin natif.

## 3. Cycle de vie et flux

### Démarrage

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final magasin = MagasinParcmetre(StockagePrefs());
  await magasin.charger();          // lecture du JSON persisté
  runApp(ParcmetreApp(magasin: magasin));
}
```

`ParcmetreApp` enveloppe `MaterialApp` dans `ParcmetreScope`, ce qui rend le
magasin accessible depuis tous les écrans.

### Cycle d'une interaction

```mermaid
sequenceDiagram
    participant W as Widget
    participant M as MagasinParcmetre
    participant D as DonneesParcmetre
    participant S as Stockage

    W->>M: méthode métier (insererPiece, valider…)
    M->>D: copyWith(...) → nouvel état immuable
    M->>M: notifyListeners()
    M-->>W: ParcmetreScope reconstruit les widgets abonnés
    M->>S: écriture JSON (asynchrone)
```

## 4. Navigation

`EcranAccueil` est un `Scaffold` avec une `NavigationBar` à deux destinations :

- **Client** → `EcranClient`
- **Administration** → `EcranAdmin`

Les deux écrans sont conservés dans un `IndexedStack` : l'état de la session et du
chrono n'est pas perdu lorsqu'on change d'onglet (comportement attendu : le
parcmètre continue de compter).

L'en-tête affiche une pastille verte lorsque l'appareil accepte des pièces
(`En service` **et** tickets disponibles), rouge sinon.

## 5. Gestion du temps

Le compte à rebours n'est pas dans le magasin mais dans `EcranClient`, car il est
lié au cycle de vie du widget :

| Minuteur | Période | Rôle |
|----------|---------|------|
| `_chrono` | 1 s | Décrémente le temps restant ; à 0 → phase `alerte` |
| `_sonnerie` | 500 ms | Signal sonore + vibration pendant l'alerte |
| `_finAlerte` | 10 s | Enregistre la session inachevée (`expirer()`) |
| `_fermetureTicket` | 20 s | Masque le toast du ticket |

Les quatre minuteurs sont annulés dans `dispose()` et par `_stopperMinuteries()`
avant chaque transition, ce qui évite les fuites et les doubles déclenchements.

**Important** : le chrono est relancé à chaque nouvelle pièce
(`session.montantMillimes` change → `_demarrerChrono()`), conformément au
cahier des charges (« après avoir mis de l'argent… après un time-out »).

## 6. Glisser-déposer

- Chaque pièce est un `Draggable<int>` dont la donnée est sa valeur en millimes.
- La fente est un `DragTarget<int>` qui n'accepte le dépôt que si
  `acceptePieces` est vrai (`onWillAcceptWithDetails`).
- Un appui simple sur la pièce produit le même effet (accessibilité).

## 7. Signal sonore

`SystemSound.play(SystemSoundType.alert)` puis `HapticFeedback.vibrate()`, tous
deux enveloppés dans `try/catch` : sur le web ou sur un appareil sans vibreur,
l'échec est silencieux et le bandeau d'alerte reste visible.

## 8. Thème et ergonomie

- Thème **sombre** Material 3 (`theme.dart`), fond `#11161B`, cartes `#1A222A`.
- Vert `#1F7A5C` pour les actions positives, rouge `#E0453C` pour l'annulation et
  l'alerte.
- Typographie et espacements adaptés à un écran tactile ; boutons de 52 px de haut.

## 9. Déploiement

```bash
flutter build apk --release      # Android
flutter build appbundle          # Play Store
flutter build ipa                # iOS (macOS + Xcode)
flutter build web --release      # démonstration navigateur
```

Aucune configuration réseau n'est nécessaire : pas de permission Internet, pas de
backend.

## 10. Limites connues

| Limite | Conséquence | Piste |
|--------|-------------|-------|
| Code admin en clair dans `shared_preferences` | Accessible sur un appareil rooté | Hachage + Keystore |
| Aucune synchro serveur | Données locales uniquement | API REST + SQLite |
| Ticket affiché en toast | Pas de ticket papier | Imprimante Bluetooth ESC/POS |
| Pas de test de widgets | Interface non couverte | `flutter_test` + `integration_test` |
