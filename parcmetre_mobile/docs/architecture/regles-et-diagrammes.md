# Règles de gestion et diagrammes — Parcmètre Flutter

## 1. Traçabilité cahier des charges → code → test

| # | Règle du cahier des charges | Implémentation | Test |
|---|-----------------------------|----------------|------|
| RG1 | À chaque pièce, le montant est mis à jour | `MagasinParcmetre.insererPiece` + `_Afficheur` | *les pièces suivantes s'ajoutent au montant* |
| RG2 | Session créée à la première pièce (ID auto, DateHeure, Montant, Achevé) | `insererPiece` (branche `sessionCourante == null`) | *la première pièce ouvre une session numérotée 1* |
| RG3 | Bouton rouge : annulation, argent restitué, session non enregistrée | `annuler()` | *la session est détruite et n'est pas enregistrée* |
| RG4 | Bouton vert : ticket si `Montant ≥ MontantMin`, encaissement, session enregistrée | `valider()` + `ToastTicket` | *validation enregistre la session achevée…* |
| RG5 | Time-out : 10 s de signal sonore, puis session inachevée | `_chrono` → `_declencherAlerte` → `expirer()` | *enregistre la session comme inachevée…* |
| RG6 | Accès administration contrôlé | `verifierCodeAdmin` + `_Connexion` | *le code par défaut est 1234* |
| RG7 | Vérifier encaissé == somme des sessions | `caisseConcorde` | *la caisse concorde avec la somme des sessions* |
| RG8 | Réinitialiser après avoir vidé la caisse | `viderCaisse()` puis `reinitialiser()` (garde-fous) | *la réinitialisation exige une caisse vide* |
| RG9 | Maintenance : remplacement de la bobine | `remplacerBobine()` | *le remplacement de bobine recharge le stock* |
| RG10 | Messagerie : journal des événements + message de l'admin au client | `_journaliser`, `publierMessageAuClient`, `EcranMessages` | *un message publié par l'admin…*, *un time-out génère un message système…* |
| RG11 | Dépannage : déclarer une panne / remettre en service, avec historique | `declarerPanne`, `retablirService`, `Arret` | *la panne passe hors service…*, *la remise en service clôt l'arrêt…* |
| RG12 | Compteurs Tpb et Cgps | `ticketsUtilises`, `nbRelevesGps` | *seul un changement de coordonnées compte comme relevé* |
| RG13 | Langue du téléphone au premier lancement | `MagasinParcmetre.appliquerLangueAppareil` | *la langue du téléphone est appliquée au premier lancement* |

## 2. Diagramme de cas d'utilisation

```mermaid
flowchart LR
    Client(("Client"))
    Admin(("Administrateur"))

    subgraph SYSTEME["Système Parcmètre"]
        UC1["UC1 Insérer des pièces"]
        UC2["UC2 Consulter montant et durée"]
        UC3["UC3 Valider et imprimer"]
        UC4["UC4 Annuler"]
        UC5["UC5 Réagir à l'alerte sonore"]
        UC6["UC6 S'authentifier"]
        UC7["UC7 Vérifier la caisse"]
        UC8["UC8 Vider la caisse"]
        UC9["UC9 Réinitialiser"]
        UC10["UC10 Configurer"]
        UC11["UC11 Remplacer la bobine"]
        UC12["UC12 Consulter / publier un message"]
        UC13["UC13 Déclarer une panne"]
        UC14["UC14 Remettre en service"]
        UC15["UC15 Consulter l'historique des arrêts"]
    end

    Client --> UC1
    Client --> UC2
    Client --> UC3
    Client --> UC4
    Client --> UC5
    Admin --> UC6
    UC6 -.-> UC7
    UC6 -.-> UC8
    UC6 -.-> UC9
    UC6 -.-> UC10
    UC6 -.-> UC11
    UC6 -.-> UC12
    UC6 -.-> UC13
    UC6 -.-> UC14
    UC6 -.-> UC15
    UC9 -.->|inclut la condition| UC8
    Client -.->|"lit le message affiché"| UC12
```

## 3. Diagramme d'états — session

```mermaid
stateDiagram-v2
    [*] --> Inactive
    Inactive --> Active : première pièce (création de la session)
    Active --> Active : pièce supplémentaire
    Active --> Validee : bouton vert, montant ≥ 1 DT
    Active --> Annulee : bouton rouge
    Active --> Alerte : time-out écoulé
    Alerte --> Validee : bouton vert dans les 10 s
    Alerte --> Annulee : bouton rouge dans les 10 s
    Alerte --> Inactive : 10 s sans réaction
    Validee --> Inactive : ticket + encaissement
    Annulee --> Inactive : restitution, aucun enregistrement
```

### Correspondance avec l'écran client

| État UML | Champ Dart | Effet visuel |
|----------|-----------|--------------|
| Inactive | `_Phase.inactive` | « Insérez une pièce pour démarrer » |
| Active | `_Phase.active` | Montant, durée, chrono « Alerte dans n s » |
| Alerte | `_Phase.alerte` | Bandeau rouge + son + vibration |
| Validee | retour `inactive` + `_ticket` | Toast du ticket pendant 20 s |
| Annulee | retour `inactive` | Snackbar « récupérez votre argent » |

## 4. Séquence — validation

```mermaid
sequenceDiagram
    autonumber
    actor C as Client
    participant E as EcranClient
    participant M as MagasinParcmetre
    participant S as Stockage

    C->>E: dépose une pièce sur la fente
    E->>M: insererPiece(1000)
    M->>M: session = Session(id, now, 1000, acheve:false)
    M-->>E: notifyListeners()
    E->>E: _demarrerChrono()

    C->>E: appuie sur VALIDER
    E->>M: montantMinimumAtteint ? valider()
    M->>M: sessions += session(acheve:true)
    M->>M: encaisse += montant ; stockTickets--
    M->>S: écrire(JSON)
    M-->>E: notifyListeners()
    E-->>C: ToastTicket (20 s)
```

## 5. Séquence — annulation

```mermaid
sequenceDiagram
    autonumber
    actor C as Client
    participant E as EcranClient
    participant M as MagasinParcmetre

    C->>E: appuie sur ANNULER
    E->>E: _stopperMinuteries()
    E->>M: annuler()
    M->>M: sessionCourante = null
    Note over M: aucune session n'est ajoutée à la table
    M-->>E: notifyListeners()
    E-->>C: « Transaction annulée : récupérez votre argent »
```

## 6. Séquence — time-out

```mermaid
sequenceDiagram
    autonumber
    actor C as Client
    participant E as EcranClient
    participant T as Timers
    participant M as MagasinParcmetre

    C->>E: insère une pièce puis n'agit plus
    T->>E: 60 s écoulées (_chrono)
    E->>E: phase = alerte
    loop 10 s, toutes les 500 ms
        E-->>C: SystemSound + HapticFeedback
    end

    alt le client réagit dans les 10 s
        C->>E: VALIDER ou ANNULER
        E->>M: valider() / annuler()
    else aucune réaction
        T->>E: _finAlerte (10 s)
        E->>M: expirer()
        M->>M: sessions += session(acheve:false) ; encaisse += montant
        E-->>C: « Aucune réponse : argent encaissé, session inachevée »
    end
```

## 7. Séquence — administration

```mermaid
sequenceDiagram
    autonumber
    actor A as Administrateur
    participant E as EcranAdmin
    participant M as MagasinParcmetre

    A->>E: saisit le code PIN
    E->>M: verifierCodeAdmin(code)
    alt code correct
        E-->>A: tableau de bord (3 onglets) + cloche de messages
    else code incorrect
        E-->>A: « Code incorrect »
    end

    A->>E: onglet Tableau de bord
    E->>M: lit encaisse et sommeSessionsMillimes
    E-->>A: concordance (vert) ou écart (orange)

    A->>E: « Vider la caisse » + confirmation
    E->>M: viderCaisse() → encaisse=0, nbVidages++

    A->>E: « Réinitialiser » + confirmation
    E->>M: reinitialiser()
    alt caisse vide et aucune session ouverte
        M->>M: sessions=[], stock=250, nbRéinit++
    else sinon
        M-->>E: refus (garde-fou)
    end

    A->>E: onglet Maintenance → dépannage
    E->>M: declarerPanne(motif) → arret ouvert + hors service + message
    E->>M: retablirService(motif) → arrêt clos + en service + message

    A->>E: Configuration → « Publier le message »
    E->>M: publierMessageAuClient(texte) → écran client + ticket

    A->>E: cloche → journal des messages
    E->>M: marquerToutLu() / supprimerMessage(id)
```

## 8. Diagramme d'activité — parcours client

```mermaid
flowchart TD
    Start(["Écran inactif"]) --> Check{"En service<br/>et tickets > 0 ?"}
    Check -->|non| Bloc["Fente fermée + message"]
    Check -->|oui| Insert["Insertion d'une pièce"]
    Insert --> Session["Session ouverte / montant cumulé"]
    Session --> Chrono["Chrono relancé"]
    Chrono --> Action{"Action ?"}
    Action -->|Vert| Min{"Montant ≥ 1 DT ?"}
    Min -->|non| Info["Message montant insuffisant"]
    Info --> Chrono
    Min -->|oui| Ticket["Ticket + session achevée + encaissement"]
    Action -->|Rouge| Annul["Annulation + restitution"]
    Action -->|Aucune| Alert["Time-out : 10 s de son"]
    Alert --> React{"Réaction ?"}
    React -->|oui| Action
    React -->|non| Inacheve["Session inachevée + encaissement"]
    Ticket --> Start
    Annul --> Start
    Inacheve --> Start
    Bloc --> Start
```

## 9. Garde-fous implémentés

| Situation | Comportement | Où |
|-----------|--------------|----|
| Pièce insérée hors service | Refus + message | `insererPiece` renvoie `false` |
| Pièce insérée avec bobine vide | Refus + message « réassort » | `acceptePieces == false` |
| Validation sous le minimum | Bouton désactivé, message si forcé | `montantMinimumAtteint` |
| Vidage d'une caisse déjà vide | Refusé | `viderCaisse()` → `false` |
| Réinitialisation avec caisse pleine | Refusée | `reinitialiser()` → `false` |
| Réinitialisation pendant une session | Refusée | `sessionCourante != null` |
| Bobine déjà pleine | Remplacement refusé | `remplacerBobine()` → `false` |
| JSON corrompu au démarrage | Retour aux valeurs d'usine | `charger()` avec `try/catch` |
| App fermée pendant une transaction | Session abandonnée (non persistée) | `_sessionCourante` non sérialisée |

## 10. Couverture des tests

```
test/magasin_parcmetre_test.dart
├── Table Config ................. 2 tests
├── Insertion de pièces .......... 4 tests
├── Bouton rouge (annulation) .... 1 test
├── Bouton vert (validation) ..... 3 tests
├── Time-out ..................... 1 test
├── Administration ............... 6 tests
├── Messagerie ................... 2 tests
├── Dépannage .................... 2 tests
├── Compteur GPS (Cgps) .......... 1 test
└── Persistance .................. 3 tests

test/application_test.dart
├── Écran client (démarrage) ..... 1 test
├── Accès administration ......... 1 test
├── Sélecteur FR / EN ............ 1 test
└── Traductions (couverture) ..... 3 tests
```

Exécution : `flutter test` → *All tests passed!*
