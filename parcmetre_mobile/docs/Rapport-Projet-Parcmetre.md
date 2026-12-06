# Rapport de projet — Parcmètre GLSI 2026-2027

**Application mobile Flutter — Municipalité de Tunis, zone Lafayette**

---

## Sommaire

1. [Présentation du projet](#1-présentation-du-projet)
2. [Analyse du cahier des charges](#2-analyse-du-cahier-des-charges)
3. [Architecture de l'application](#3-architecture-de-lapplication)
4. [Modélisation des données](#4-modélisation-des-données)
5. [Modélisation UML](#5-modélisation-uml)
6. [Description de l'implémentation](#6-description-de-limplémentation)
7. [Tests et vérification](#7-tests-et-vérification)
8. [Plan d'améliorations futures](#8-plan-daméliorations-futures)
9. [Conclusion](#9-conclusion)

---

## 1. Présentation du projet

### 1.1 Contexte

La **Municipalité de Tunis** exploite des parcmètres (horodateurs) dans la zone
**Lafayette**. Chaque appareil délivre un ticket de stationnement après insertion
de pièces de monnaie. Ce projet consiste à réaliser le **logiciel embarqué** de
l'appareil sous la forme d'une **application mobile Flutter**, conformément au
cahier des charges du module GLSI 2026-2027.

### 1.2 Objectifs

| Objectif | Description |
|----------|-------------|
| Activité client | Insertion de pièces, création de session, validation, annulation, gestion du time-out |
| Activité administration | Vérification de la caisse, réinitialisation, configuration, maintenance |
| Persistance | Conservation des sessions, de la caisse et des paramètres entre deux lancements |
| Traçabilité | Chaque session encaissée est enregistrée (achevée ou inachevée) |

### 1.3 Périmètre technique

- **Langage** : Dart 3.11
- **Framework** : Flutter 3.41 (Material 3)
- **Cibles** : Android, iOS (et web / bureau pour la démonstration)
- **Persistance** : `shared_preferences` (JSON)
- **Aucun serveur** : l'application est autonome, comme le calculateur embarqué du parcmètre

---

## 2. Analyse du cahier des charges

### 2.1 Activité de configuration — table `Config`

| Attribut | Valeur demandée | Type | Rôle |
|----------|-----------------|------|------|
| PrixMinute | 10 millimes | entier | Tarif d'une minute de stationnement |
| TimeOut | 1 mn | entier (s) | Délai avant l'avertissement sonore |
| MontantMin | 1 DT | entier (millimes) | Montant minimum pour valider |
| Etat | En service / Hors service | énumération | Autorise ou bloque les insertions |
| Adresse IP | 10.10.2.25 | chaîne | Identification réseau de l'appareil |
| Localisation | Coordonnées GPS | réels (lat., long.) | Position de l'appareil |
| — | Lafayette | chaîne | Zone de stationnement |
| — | Municipalité de Tunis | chaîne | Collectivité propriétaire |

### 2.2 Activité client — table `Session`

| Attribut | Type | Règle |
|----------|------|-------|
| ID | entier | Auto-incrémenté, attribué à l'ouverture |
| DateHeure | DateTime | Instant de création (première pièce) |
| Montant | réel (stocké en millimes) | Somme des pièces insérées |
| Achevé | booléen | `true` si validée, `false` si inachevée |

La session **s'ouvre à l'insertion de la première pièce**.

### 2.3 Règles de gestion

1. **RG1** — À chaque pièce insérée, le montant affiché est mis à jour.
2. **RG2** — Une session est créée à la première pièce ; les pièces suivantes
   s'ajoutent à cette session.
3. **RG3** — Bouton **rouge** : la transaction est annulée, le client est invité à
   récupérer son argent, la session **n'est pas enregistrée**.
4. **RG4** — Bouton **vert** : si `Montant ≥ MontantMin`, un **ticket est imprimé**
   (affiché en toast), l'argent est encaissé et la session est enregistrée
   (`Achevé = true`).
5. **RG5** — Sans action du client pendant `TimeOut`, un **signal sonore de
   10 secondes** l'avertit. S'il ne se manifeste pas, l'argent est encaissé et la
   session est enregistrée **inachevée** (`Achevé = false`).
6. **RG6** — L'administration est **protégée par un code**.
7. **RG7** — L'administrateur vérifie que le **montant encaissé** est égal à la
   **somme des montants des sessions**.
8. **RG8** — La **réinitialisation** de la machine n'est possible qu'**après
   vidage de la caisse**.
9. **RG9** — Opération de **maintenance** : remplacement de la **bobine de tickets**.

### 2.4 Exigences non fonctionnelles

- Interface tactile, lisible en plein soleil (contrastes élevés), en français.
- Insertion des pièces par **glisser-déposer** (drag & drop) comme sur l'appareil réel.
- Temps de réponse immédiat (< 100 ms) : tout est local.
- Fonctionnement **hors ligne**.

---

## 3. Architecture de l'application

### 3.1 Vue en couches

```mermaid
flowchart TB
    subgraph PRES["Couche présentation (widgets Flutter)"]
        ACC["EcranAccueil<br/>navigation Client / Administration"]
        CLI["EcranClient<br/>fente, pièces, time-out, ticket"]
        ADM["EcranAdmin<br/>PIN, encaissements, config, maintenance"]
        TIK["ToastTicket<br/>ticket imprimé"]
    end

    subgraph ETAT["Couche état (ChangeNotifier)"]
        MAG["MagasinParcmetre<br/>règles de gestion"]
        SCO["ParcmetreScope<br/>InheritedNotifier"]
    end

    subgraph MOD["Couche modèle"]
        CFG["ConfigParcmetre"]
        SES["Session"]
        DON["DonneesParcmetre"]
    end

    subgraph PER["Couche persistance"]
        STO["Stockage (interface)"]
        PREFS["StockagePrefs<br/>shared_preferences"]
        MEM["StockageMemoire<br/>tests"]
    end

    ACC --> CLI
    ACC --> ADM
    CLI --> SCO
    ADM --> SCO
    CLI --> TIK
    SCO --> MAG
    MAG --> DON
    DON --> CFG
    DON --> SES
    MAG --> STO
    STO --> PREFS
    STO --> MEM
```

### 3.2 Choix techniques

| Décision | Justification |
|----------|---------------|
| **Flutter** | Un seul code pour Android et iOS, interface riche et tactile |
| **ChangeNotifier + InheritedNotifier** | Gestion d'état native, sans dépendance externe |
| **Montants en millimes (int)** | Évite les erreurs d'arrondi des `double` sur la monnaie |
| **`shared_preferences`** | Persistance clé/valeur simple, adaptée à un état unique |
| **Abstraction `Stockage`** | Permet des tests unitaires sans plugin natif |
| **Time-out dans l'écran client** | Les `Timer` sont liés au cycle de vie du widget (annulés au `dispose`) |
| **Signal sonore `SystemSound` + vibration** | Aucune dépendance audio, fonctionne sur mobile |

### 3.3 Arborescence du code

```
lib/
├── main.dart                    démarrage + chargement de l'état + thème
├── theme.dart                   palette et thème Material 3
├── models/
│   ├── config_parcmetre.dart    table Config + assainissement
│   ├── session.dart             table Session + durée/date de fin
│   └── donnees_parcmetre.dart   état global + sérialisation JSON
├── state/
│   ├── magasin_parcmetre.dart   ChangeNotifier : toutes les règles métier
│   ├── scope.dart               InheritedNotifier : accès au magasin
│   └── stockage.dart            interface Stockage + implémentations
├── screens/
│   ├── ecran_accueil.dart       Scaffold + NavigationBar
│   ├── ecran_client.dart        activité client complète
│   └── ecran_admin.dart         les trois onglets d'administration
├── widgets/
│   └── toast_ticket.dart        ticket en toast + TicketData
└── utils/
    └── formats.dart             formatage DT / dates / durées
```

### 3.4 Flux de données

```mermaid
flowchart LR
    U["Utilisateur"] -->|touche / glisse| W["Widget"]
    W -->|appelle une méthode| M["MagasinParcmetre"]
    M -->|met à jour| D["DonneesParcmetre"]
    M -->|notifyListeners| S["ParcmetreScope"]
    S -->|reconstruit| W
    M -->|écrit JSON| P["shared_preferences"]
    P -->|au démarrage| M
```

Aucun widget ne modifie l'état directement : **toutes les mutations passent par le
magasin**, ce qui garantit un point de vérité unique et des règles testables.

---

## 4. Modélisation des données

### 4.1 Diagramme de classes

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
        +String localisationGps
        +assainie() ConfigParcmetre
        +toJson() Map
        +fromJson(Map)$ ConfigParcmetre
    }

    class EtatParcmetre {
        <<enumeration>>
        enService
        horsService
        +String libelle
    }

    class Session {
        +int id
        +DateTime dateHeure
        +int montantMillimes
        +bool acheve
        +double montantDinars
        +dureeMinutes(int) int
        +dateFin(int) DateTime
        +toJson() Map
        +fromJson(Map)$ Session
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
        +int stockMax
        +sommeSessionsMillimes() int
        +caisseConcorde() bool
        +toJson() Map
        +fromJson(Map)$ DonneesParcmetre
    }

    class MagasinParcmetre {
        -DonneesParcmetre _donnees
        -Session _sessionCourante
        +bool acceptePieces
        +bool montantMinimumAtteint
        +charger() Future
        +insererPiece(int) bool
        +annuler() bool
        +valider() bool
        +expirer() bool
        +verifierCodeAdmin(String) bool
        +majConfiguration(ConfigParcmetre)
        +viderCaisse() bool
        +reinitialiser() bool
        +remplacerBobine() bool
    }

    class Stockage {
        <<interface>>
        +lire() Future~String~
        +ecrire(String) Future
    }

    class StockagePrefs
    class StockageMemoire

    DonneesParcmetre "1" *-- "1" ConfigParcmetre
    DonneesParcmetre "1" *-- "0..*" Session
    ConfigParcmetre --> EtatParcmetre
    MagasinParcmetre --> DonneesParcmetre
    MagasinParcmetre --> Session
    MagasinParcmetre --> Stockage
    Stockage <|.. StockagePrefs
    Stockage <|.. StockageMemoire
```

### 4.2 Structure persistée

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
    { "id": 1, "dateHeure": "2026-01-22T15:19:00.000", "montant": 1200, "acheve": true }
  ],
  "encaisse": 1200,
  "dernierVidage": null,
  "stockTickets": 249,
  "nbReinitialisations": 0,
  "nbVidages": 0,
  "codeAdmin": "1234"
}
```

**Clé de stockage** : `parcmetre-state`.

### 4.3 Correspondance avec la table `Session`

| Attribut SQL | Champ Dart | Remarque |
|--------------|-----------|----------|
| `ID` | `Session.id` | `max(id) + 1` à l'ouverture |
| `DateHeure` | `Session.dateHeure` | ISO 8601 persisté |
| `Montant` | `Session.montantMillimes` | Entier, affiché en DT |
| `Achevé` | `Session.acheve` | `true` = validée, `false` = inachevée |

---

## 5. Modélisation UML

### 5.1 Diagramme de cas d'utilisation

```mermaid
flowchart LR
    C(("Client"))
    A(("Administrateur"))

    subgraph SYS["Système Parcmètre"]
        UC1["Insérer des pièces"]
        UC2["Consulter montant et durée"]
        UC3["Valider et imprimer le ticket"]
        UC4["Annuler la transaction"]
        UC5["Réagir à l'avertissement sonore"]
        UC6["S'authentifier par code"]
        UC7["Vérifier la caisse"]
        UC8["Vider la caisse"]
        UC9["Réinitialiser la machine"]
        UC10["Configurer l'appareil"]
        UC11["Remplacer la bobine"]
    end

    C --> UC1
    C --> UC2
    C --> UC3
    C --> UC4
    C --> UC5
    A --> UC6
    UC6 -.->|include| UC7
    UC6 -.->|include| UC8
    UC6 -.->|include| UC9
    UC6 -.->|include| UC10
    UC6 -.->|include| UC11
    UC9 -.->|extend| UC8
    UC1 -.->|include| UC2
```

### 5.2 Diagramme d'états d'une session

```mermaid
stateDiagram-v2
    [*] --> Inactive
    Inactive --> Active : première pièce insérée (création session)
    Active --> Active : pièce supplémentaire (montant cumulé)
    Active --> Validee : bouton vert et montant ≥ 1 DT
    Active --> Annulee : bouton rouge
    Active --> Alerte : time-out écoulé
    Alerte --> Validee : bouton vert pendant les 10 s
    Alerte --> Annulee : bouton rouge pendant les 10 s
    Alerte --> Inactive : 10 s sans réaction (session inachevée)
    Validee --> Inactive : ticket imprimé, argent encaissé
    Annulee --> Inactive : argent restitué, rien enregistré
```

### 5.3 Séquence — validation et impression du ticket

```mermaid
sequenceDiagram
    autonumber
    actor C as Client
    participant E as EcranClient
    participant M as MagasinParcmetre
    participant P as shared_preferences

    C->>E: glisse une pièce sur la fente
    E->>M: insererPiece(1000)
    M->>M: ouvre la session (id, dateHeure, montant)
    M-->>E: notifyListeners
    E-->>C: affiche montant et durée, démarre le chrono

    C->>E: appuie sur VALIDER
    E->>M: montantMinimumAtteint ? valider()
    M->>M: sessions += session(achevé=true), encaisse += montant, stockTickets--
    M->>P: écriture du JSON
    M-->>E: notifyListeners
    E-->>C: ticket affiché en toast (20 s)
```

### 5.4 Séquence — annulation

```mermaid
sequenceDiagram
    autonumber
    actor C as Client
    participant E as EcranClient
    participant M as MagasinParcmetre

    C->>E: appuie sur ANNULER
    E->>E: arrête le chrono et la sonnerie
    E->>M: annuler()
    M->>M: sessionCourante = null (aucune session enregistrée)
    M-->>E: notifyListeners
    E-->>C: « Transaction annulée : récupérez votre argent »
```

### 5.5 Séquence — time-out et session inachevée

```mermaid
sequenceDiagram
    autonumber
    actor C as Client
    participant E as EcranClient
    participant T as Timer
    participant M as MagasinParcmetre

    C->>E: a inséré une pièce puis ne touche plus rien
    T->>E: 60 s écoulées
    E->>E: phase = alerte
    loop 10 secondes
        E-->>C: signal sonore + vibration (toutes les 0,5 s)
    end

    alt le client valide ou annule pendant les 10 s
        C->>E: bouton vert / bouton rouge
        E->>M: valider() / annuler()
    else aucune réaction
        T->>E: 10 s écoulées
        E->>M: expirer()
        M->>M: sessions += session(achevé=false), encaisse += montant
        E-->>C: « Aucune réponse : argent encaissé, session inachevée »
    end
```

### 5.6 Séquence — administration

```mermaid
sequenceDiagram
    autonumber
    actor A as Administrateur
    participant E as EcranAdmin
    participant M as MagasinParcmetre

    A->>E: saisit le code PIN
    alt code correct
        E-->>A: accès au tableau de bord
    else code incorrect
        E-->>A: « Code incorrect »
    end

    A->>E: onglet Encaissements
    E->>M: lit encaisse et somme des sessions
    E-->>A: concordance ou écart affiché

    A->>E: vide la caisse
    E->>M: viderCaisse() → encaisse = 0, nbVidages++
    A->>E: réinitialise la machine
    M->>M: refuse si encaisse > 0 ou session ouverte
    M->>M: sessions = [], stock = 250, nbRéinit++

    A->>E: onglet Maintenance
    A->>E: remplace la bobine
    E->>M: remplacerBobine() → stock = 250
```

### 5.7 Diagramme d'activité — parcours client

```mermaid
flowchart TD
    D["Écran inactif"] --> Q{"Parcmètre en service<br/>et tickets disponibles ?"}
    Q -->|non| R["Fente fermée<br/>message explicatif"]
    Q -->|oui| I["Client insère une pièce"]
    I --> S["Session ouverte / montant cumulé"]
    S --> CH["Chrono relancé"]
    CH --> A{"Action du client ?"}
    A -->|bouton vert| V{"Montant ≥ 1 DT ?"}
    V -->|oui| T["Ticket imprimé + session enregistrée"]
    V -->|non| N["Message : montant insuffisant"]
    A -->|bouton rouge| X["Annulation, argent restitué"]
    A -->|aucune action| TO["Time-out : 10 s de signal sonore"]
    TO --> Z{"Réaction ?"}
    Z -->|oui| A
    Z -->|non| F["Session enregistrée inachevée<br/>argent encaissé"]
    T --> D
    X --> D
    F --> D
    N --> CH
```

---

## 6. Description de l'implémentation

### 6.1 Le magasin : cœur des règles de gestion

`MagasinParcmetre` centralise toute la logique. Chaque action renvoie un `bool`
indiquant si l'opération a été acceptée, ce qui permet à l'interface d'afficher un
message approprié.

| Méthode | Règle appliquée | Effets |
|---------|-----------------|--------|
| `insererPiece(int)` | RG1, RG2 | Crée ou incrémente la session courante |
| `annuler()` | RG3 | Session détruite, aucun enregistrement |
| `valider()` | RG4 | Session `achevée`, encaissé += montant, ticket consommé |
| `expirer()` | RG5 | Session `inachevée`, encaissé += montant |
| `verifierCodeAdmin(String)` | RG6 | Comparaison au code stocké |
| `viderCaisse()` | RG7, RG8 | Encaissé remis à 0, vidage horodaté |
| `reinitialiser()` | RG8 | Refusé si caisse non vide ou session ouverte |
| `remplacerBobine()` | RG9 | Stock de tickets remis à 250 |
| `majConfiguration(...)` | Configuration | Valeurs assainies puis enregistrées |

### 6.2 Insertion d'une pièce

```dart
bool insererPiece(int montantMillimes) {
  if (montantMillimes <= 0 || !acceptePieces) return false;

  final courante = _sessionCourante;
  if (courante == null) {
    _sessionCourante = Session(
      id: _prochainId(),
      dateHeure: DateTime.now(),
      montantMillimes: montantMillimes,
      acheve: false,
    );
  } else {
    _sessionCourante = courante.copyWith(
      montantMillimes: courante.montantMillimes + montantMillimes,
    );
  }
  notifyListeners();
  return true;
}
```

### 6.3 Gestion du time-out

Le compte à rebours est porté par l'écran client : un `Timer.periodic` d'une seconde
décrémente le temps restant, puis déclenche la phase d'alerte. Une sonnerie de
10 secondes (`Timer.periodic` de 500 ms + `SystemSound` + `HapticFeedback`) précède
l'enregistrement de la session inachevée.

```dart
void _declencherAlerte() {
  setState(() { _phase = _Phase.alerte; _restant = 0; });
  _jouerSignal();
  _sonnerie = Timer.periodic(
    const Duration(milliseconds: 500), (_) => _jouerSignal());
  _finAlerte = Timer(const Duration(seconds: dureeAlerte), _expirerSansReponse);
}
```

Les minuteurs sont annulés dans `dispose()` et à chaque changement d'état, ce qui
évite toute fuite mémoire.

### 6.4 Glisser-déposer des pièces

Chaque jeton est un `Draggable<int>` (valeur en millimes). La fente est un
`DragTarget<int>` qui accepte le dépôt uniquement si l'appareil est en service et
que la bobine n'est pas vide :

```dart
DragTarget<int>(
  onWillAcceptWithDetails: (_) => widget.accepte,
  onAcceptWithDetails: (details) => widget.onPiece(details.data),
  builder: (context, candidats, rejetes) => /* fente animée */,
)
```

Un simple appui sur le jeton insère également la pièce (accessibilité).

### 6.5 Ticket en toast

`ToastTicket` reproduit le ticket demandé :

```
Municipalité de Tunis                    Émis le 22/01/2022 à 15:19
ID session : n° 3
Valable jusqu'à : 22/01/2022 15:22
Durée achetée : 3 min
Zone : Lafayette
Montant encaissé : 1,200 DT
```

Il s'affiche par-dessus l'écran (`Stack` + `Positioned`) et se ferme
automatiquement après 20 secondes.

### 6.6 Persistance

`shared_preferences` conserve une chaîne JSON sous la clé `parcmetre-state`.
L'interface `Stockage` isole cette dépendance : `StockageMemoire` est utilisée dans
les tests, `StockagePrefs` en production. Un JSON corrompu fait retomber
l'application sur la configuration par défaut sans planter.

### 6.7 Interface

- **Écran client** : viseur (commune, état, GPS, IP), afficheur (montant, durée,
  n° de session), bandeau d'alerte, fente à monnaie, palette de pièces, boutons
  rouge/vert, chrono.
- **Écran administration** : connexion par code, puis trois onglets
  *Encaissements* (concordance, sessions, vidage, réinitialisation),
  *Configuration* (table `Config`), *Maintenance* (bobine, compteurs).
- Thème sombre Material 3, contrastes élevés, tout en français.

---

## 7. Tests et vérification

### 7.1 Tests unitaires

`test/magasin_parcmetre_test.dart` — **19 tests**, tous verts
(`flutter test`).

| Groupe | Ce qui est vérifié |
|--------|--------------------|
| Table Config | Valeurs par défaut du cahier des charges ; assainissement (prix ≥ 1, time-out ≥ 5) |
| Insertion | Ouverture de session n° 1 ; cumul des pièces ; refus si hors service ; refus si bobine vide |
| Annulation | Session détruite, aucune session enregistrée, caisse inchangée |
| Validation | Refus sous le minimum ; enregistrement `achevé`, encaissement, ticket consommé ; id suivant = 2 |
| Time-out | Session `inachevée` enregistrée, montant encaissé, stock inchangé |
| Administration | Code 1234 ; concordance caisse/sessions ; vidage ; réinitialisation conditionnelle ; remplacement de bobine |
| Persistance | Sauvegarde puis rechargement ; données corrompues → valeurs par défaut |

### 7.2 Vérifications statiques et de compilation

| Commande | Résultat |
|----------|----------|
| `flutter analyze` | *No issues found!* |
| `flutter test` | 19 tests réussis |
| `flutter build web --release` | Compilation réussie |

### 7.3 Limites de la vérification

- Aucun test d'interface automatisé (`flutter test` ne couvre que le magasin).
- Le signal sonore dépend de la plateforme : sur le web, `SystemSound` est sans
  effet (la vibration non plus), seul l'affichage du bandeau reste.
- La construction d'un APK n'a pas été exécutée : le SDK Android
  (`cmdline-tools`) n'est pas installé sur cette machine.

---

## 8. Plan d'améliorations futures

### Phase 1 — Fiabilisation (priorité haute)

| # | Amélioration | Bénéfice |
|---|--------------|----------|
| 1 | Tests de widgets sur les parcours client et administration | Couvre l'interface et le time-out |
| 2 | Hachage du code administrateur (`crypto`) | Ne plus stocker le PIN en clair |
| 3 | Verrouillage après N codes erronés | Protection contre le forcing |
| 4 | `wakelock` pendant une session ouverte | Éviter la mise en veille pendant le time-out |

### Phase 2 — Conformité métier

| # | Amélioration | Bénéfice |
|---|--------------|----------|
| 5 | Impression réelle du ticket (ESC/POS, Bluetooth) | Remplacer le toast par l'imprimante |
| 6 | Stockage SQLite (`sqflite`) au lieu de JSON | Requêtes, historique volumineux, intégrité |
| 7 | Journal des opérations administrateur | Traçabilité et audit |
| 8 | Export CSV des sessions | Remontée vers la régie municipale |

### Phase 3 — Supervision

| # | Amélioration | Bénéfice |
|---|--------------|----------|
| 9 | Synchronisation vers un serveur (API REST) | Centralisation multi-parcmètres |
| 10 | Signature des tickets (QR code) | Contrôle anti-fraude |
| 11 | Géolocalisation réelle (`geolocator`) | Vérification de la position de l'appareil |
| 12 | Mode hors-ligne avec file d'attente | Résilience réseau |

### Phase 4 — Expérience utilisateur

| # | Amélioration | Bénéfice |
|---|--------------|----------|
| 13 | Accessibilité (TalkBack, contrastes, tailles) | Conformité et inclusivité |
| 14 | Choix de la langue (arabe / français) | Adaptation locale |
| 15 | Paiement sans contact (NFC) | Modernisation |
| 16 | Écran de statistiques (recettes par jour/zone) | Aide à la décision |

**Priorisation retenue** : 1 → 3 → 2 → 6 → 5 (fiabilité et sécurité d'abord).

---

## 9. Conclusion

L'application Flutter réalisée couvre l'ensemble du cahier des charges :

- **Configuration** complète (table `Config`) modifiable par l'administrateur.
- **Activité client** : insertion par glisser-déposer, session auto-incrémentée,
  annulation, validation avec ticket en toast, time-out avec signal sonore de
  10 secondes et enregistrement en session inachevée.
- **Administration protégée** : vérification caisse/sessions, vidage, réinitialisation
  conditionnelle, maintenance de la bobine.
- **Persistance** locale de l'état et **19 tests unitaires** couvrant les règles.

L'architecture en couches (modèle / état / présentation / persistance) rend le code
testable et facilite les évolutions prévues : impression réelle, base SQLite,
synchronisation serveur.
