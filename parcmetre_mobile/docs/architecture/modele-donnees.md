# Modèle de données — Parcmètre Flutter

## 1. Vue d'ensemble

Trois objets Dart représentent les données du cahier des charges :

| Classe | Fichier | Rôle | Équivalent |
|--------|---------|------|-----------|
| `ConfigParcmetre` | `lib/models/config_parcmetre.dart` | Paramètres de l'appareil | Table `Config` |
| `Session` | `lib/models/session.dart` | Une transaction client | Table `Session` |
| `Message` | `lib/models/message.dart` | Message système ou de l'admin | Table `Message` |
| `Arret` | `lib/models/arret.dart` | Une panne et sa période | Table `Arret` |
| `DonneesParcmetre` | `lib/models/donnees_parcmetre.dart` | État persistant complet | Base de données |

Tous sont **immuables** : toute modification produit un nouvel objet via
`copyWith`, ce qui rend les transitions d'état explicites et sûres.

## 2. Table `Config`

| Attribut | Champ Dart | Type | Défaut | Contrainte |
|----------|-----------|------|--------|-----------|
| PrixMinute | `prixMinuteMillimes` | `int` | 10 | ≥ 1 |
| TimeOut | `timeOutSecondes` | `int` | 60 | ≥ 5 |
| MontantMin | `montantMinMillimes` | `int` | 1000 | ≥ 0 |
| Etat | `etat` | `EtatParcmetre` | `enService` | `enService` \| `horsService` |
| Adresse IP | `adresseIp` | `String` | `10.10.2.25` | non vide |
| Localisation | `latitude`, `longitude` | `double` | 36.8406 / 10.1820 | — |
| Zone | `zone` | `String` | `Lafayette` | non vide |
| Commune | `commune` | `String` | `Municipalité de Tunis` | non vide |

### Conversion d'unités

Le cahier des charges parle en dinars (1 DT) et en millimes (10 millimes/min).
Pour éviter les erreurs d'arrondi des nombres flottants sur la monnaie, **tous les
montants sont stockés en millimes entiers** :

```
10 millimes/min  →  prixMinuteMillimes = 10
1 DT minimum     →  montantMinMillimes = 1000
1,200 DT insérés →  montantMillimes = 1200
```

L'affichage convertit à la volée (`formatDT`) :

```dart
String formatDT(int millimes) =>
    '${(millimes / 1000).toStringAsFixed(3).replaceAll('.', ',')} DT';
// 1200 → « 1,200 DT »
```

Dans le formulaire d'administration, le montant minimum est saisi **en dinars**
puis converti : `montantMinMillimes = (montantDT * 1000).round()`.

### Assainissement

`ConfigParcmetre.assainie()` est appelée à chaque enregistrement : elle borne les
valeurs (prix ≥ 1, time-out ≥ 5, montant ≥ 0) et remplace les chaînes vides par
les valeurs par défaut. L'interface réaffiche ensuite les valeurs réellement
enregistrées.

## 3. Table `Session`

| Attribut | Champ Dart | Type | Règle |
|----------|-----------|------|-------|
| ID | `id` | `int` | `max(sessions.id) + 1` à l'ouverture |
| DateHeure | `dateHeure` | `DateTime` | `DateTime.now()` à la première pièce |
| Montant | `montantMillimes` | `int` | Somme des pièces |
| Achevé | `acheve` | `bool` | `true` à la validation, `false` si inachevée |

### Valeurs dérivées

```dart
double get montantDinars => montantMillimes / 1000;

int dureeMinutes(int prixMinuteMillimes) =>
    prixMinuteMillimes <= 0 ? 0 : montantMillimes ~/ prixMinuteMillimes;

DateTime dateFin(int prixMinuteMillimes) =>
    dateHeure.add(Duration(minutes: dureeMinutes(prixMinuteMillimes)));
```

La durée achetée et la date de fin figurent sur le ticket.

### Cycle d'existence

| Moment | `acheve` | Enregistrée ? | Caisse |
|--------|----------|---------------|--------|
| Session ouverte | (objet en mémoire) | Non | Inchangée |
| Bouton rouge | — | **Non** (détruite) | Inchangée |
| Bouton vert | `true` | Oui | + montant |
| Time-out sans réaction | `false` | Oui | + montant |

## 4. `DonneesParcmetre` — état persistant

| Champ | Type | Rôle |
|-------|------|------|
| `config` | `ConfigParcmetre` | Paramètres courants |
| `sessions` | `List<Session>` | Historique enregistré |
| `encaisseMillimes` | `int` | Montant en caisse depuis le dernier vidage |
| `dernierVidage` | `DateTime?` | Horodatage du dernier vidage |
| `stockTickets` | `int` | Tickets restants (max 250) |
| `nbReinitialisations` | `int` | Compteur de maintenance |
| `nbVidages` | `int` | Compteur de maintenance |
| `codeAdmin` | `String` | Code d'accès (défaut `1234`) |
| `langue` | `Langue` | Langue de l'interface (`fr` par défaut) |
| `messages` | `List<Message>` | Journal de la messagerie (100 max) |
| `arrets` | `List<Arret>` | Historique des arrêts (pannes) |
| `nbRelevesGps` | `int` | Compteur **Cgps** : relevés GPS enregistrés |

### Calculs

```dart
int get sommeSessionsMillimes =>
    sessions.fold(0, (total, s) => total + s.montantMillimes);

bool get caisseConcorde => encaisseMillimes == sommeSessionsMillimes;
```

`sommeSessionsMillimes` additionne **toutes** les sessions enregistrées, achevées
et inachevées, car dans les deux cas l'argent a été encaissé. C'est exactement la
vérification demandée à l'administrateur (RG7).

## 5. Persistance

### Format JSON

La clé `parcmetre-state` contient :

```json
{
  "config": {
    "prixMinute": 10,
    "timeOut": 60,
    "montantMin": 1000,
    "etat": "En service",
    "adresseIp": "10.10.2.25",
    "latitude": 36.8406,
    "longitude": 10.182,
    "zone": "Lafayette",
    "commune": "Municipalité de Tunis"
  },
  "sessions": [
    { "id": 1, "dateHeure": "2026-01-22T15:19:00.000", "montant": 1200, "acheve": true },
    { "id": 2, "dateHeure": "2026-01-22T16:02:00.000", "montant": 700, "acheve": false }
  ],
  "encaisse": 1900,
  "dernierVidage": null,
  "stockTickets": 249,
  "nbReinitialisations": 0,
  "nbVidages": 0,
  "codeAdmin": "1234",
  "langue": "fr",
  "messages": [
    {
      "id": 1,
      "dateHeure": "2026-01-22T16:05:00.000",
      "cle": "msgSessionExpiree",
      "arguments": ["0,700 DT"],
      "texte": null,
      "lu": false,
      "pourClient": false
    },
    {
      "id": 2,
      "dateHeure": "2026-01-22T16:10:00.000",
      "cle": null,
      "arguments": [],
      "texte": "Maintenance prévue jeudi",
      "lu": false,
      "pourClient": true
    }
  ],
  "arrets": [
    {
      "id": 1,
      "debut": "2026-01-23T09:00:00.000",
      "fin": "2026-01-23T09:45:00.000",
      "motif": "Monnayeur bloqué"
    }
  ],
  "nbRelevesGps": 2
}
```

La **session ouverte n'est pas persistée** : si l'application est fermée pendant
une transaction, celle-ci est abandonnée (l'argent n'a pas été encaissé). Cela
évite de restaurer une session dont les minuteurs ne peuvent plus être respectés.

### Abstraction du stockage

```dart
abstract class Stockage {
  Future<String?> lire();
  Future<void> ecrire(String contenu);
}
```

| Implémentation | Usage |
|----------------|-------|
| `StockagePrefs` | Production : `SharedPreferences.getString/setString` |
| `StockageMemoire` | Tests : chaîne en mémoire, sans plugin |

### Robustesse

- Lecture : tout JSON invalide ou incomplet lève une exception capturée →
  retour à `DonneesParcmetre.initiales()`.
- Champs manquants : chacun a une valeur par défaut dans `fromJson`.
- `stockTickets` est borné entre 0 et 250 à la lecture, pour éviter une valeur
  aberrante si le fichier a été modifié à la main.

## 6. Diagramme de classes

```mermaid
classDiagram
    class ConfigParcmetre {
        +int prixMinuteMillimes
        +int timeOutSecondes
        +int montantMinMillimes
        +EtatParcmetre etat
        +String adresseIp
        +double latitude
        +double longitude
        +String zone
        +String commune
        +bool enService
        +localisationGps() String
        +assainie() ConfigParcmetre
    }
    class Session {
        +int id
        +DateTime dateHeure
        +int montantMillimes
        +bool acheve
        +montantDinars() double
        +dureeMinutes(int) int
        +dateFin(int) DateTime
    }
    class DonneesParcmetre {
        +ConfigParcmetre config
        +List~Session~ sessions
        +int encaisseMillimes
        +DateTime dernierVidage
        +int stockTickets
        +int nbReinitialisations
        +int nbVidages
        +String codeAdmin
        +sommeSessionsMillimes() int
        +caisseConcorde() bool
    }
    class MagasinParcmetre {
        -DonneesParcmetre _donnees
        -Session _sessionCourante
        +insererPiece(int) bool
        +annuler() bool
        +valider() bool
        +expirer() bool
        +viderCaisse() bool
        +reinitialiser() bool
        +remplacerBobine() bool
        +majConfiguration(ConfigParcmetre)
    }
    class Stockage {
        <<interface>>
        +lire() Future
        +ecrire(String) Future
    }
    DonneesParcmetre "1" *-- "1" ConfigParcmetre
    DonneesParcmetre "1" *-- "0..*" Session
    MagasinParcmetre --> DonneesParcmetre
    MagasinParcmetre --> Session
    MagasinParcmetre --> Stockage
```

## 7. Remise à zéro

Trois niveaux, du plus doux au plus fort :

1. **Vider la caisse** — `encaisseMillimes = 0`, horodatage, `nbVidages++`.
   Les sessions restent (historique conservé).
2. **Réinitialiser la machine** — exige `encaisseMillimes == 0` et aucune session
   ouverte : `sessions = []`, stock remis à 250, `nbReinitialisations++`.
3. **Effacer les données de l'application** (système) — supprime la clé
   `parcmetre-state`, retour à la configuration d'usine.

Les messages et l'historique des arrêts **survivent** au vidage de caisse et à
la réinitialisation : ce sont des journaux d'exploitation, pas des données de
caisse. Seule l'effacement système les supprime.

## 8. Tables `Message` et `Arret`

### `Message` — messagerie interne

| Champ | Type | Rôle |
|-------|------|------|
| `id` | `int` | `max(messages.id) + 1` |
| `dateHeure` | `DateTime` | Horodatage de création |
| `libelleCle` | `String?` | Nom de la clé de traduction (`Cle.name`) pour un message système |
| `arguments` | `List<String>` | Valeurs des jetons `{0}`, `{1}`… |
| `texteLibre` | `String?` | Texte saisi par l'administrateur (message client) |
| `lu` | `bool` | Badge de la cloche |
| `pourClient` | `bool` | `true` : affiché sur l'écran client et le ticket |

Deux natures de messages, une seule table :

- **système** (`libelleCle` non nul) : rédigés par `MagasinParcmetre._journaliser`
  et traduits à l'affichage, donc FR/EN sans duplication de texte ;
- **libres** (`texteLibre` non nul) : publiés par l'administrateur, affichés
  tels quels côté client.

Le journal est borné à `DonneesParcmetre.maxMessages = 100` ; les plus anciens
messages sont supprimés à l'insertion. `messagesNonLus` ne compte que les
messages destinés à l'administration : publier un message au client ne fait pas
sonner sa propre cloche.

### `Arret` — historique du dépannage

| Champ | Type | Rôle |
|-------|------|------|
| `id` | `int` | `max(arrets.id) + 1` |
| `debut` | `DateTime` | Début de l'arrêt (`declarerPanne`) |
| `fin` | `DateTime?` | `null` tant que le parcmètre est hors service |
| `motif` | `String` | Motif saisi (dépanneur) |

`enCours => fin == null` et `duree(reference)` renvoie la durée écoulée.
`MagasinParcmetre.arretOuvert` retourne le dernier arrêt non clos : il n'y en a
jamais plus d'un, ce qui garantit la cohérence avec `Config.etat`.

### Compteurs de la table `Config`

Deux valeurs de la maquette d'administration ne sont **pas** des paramètres
modifiables mais des compteurs dérivés, affichés dans l'onglet Configuration :

| Élément | Calcul |
|---------|--------|
| **Tpb** — total des tickets utilisés | `DonneesParcmetre.stockMax - stockTickets` |
| **Cgps** — relevés GPS | `nbRelevesGps`, incrémenté à chaque changement de coordonnées dans `majConfiguration` |
