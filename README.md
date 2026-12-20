# NETT

NETT est l’outil interne de planification, documents, stock et chantiers pour une entreprise de sols résine/époxy. Cette tranche porte uniquement sur le cœur : rappels hors ligne, SQLite/Drift, notifications locales Android et synchronisation.

## État de cette tranche

### Vérifié

- Flutter 3.50.3 : `flutter pub get`, `flutter analyze` et `flutter test` réussissent.
- Drift/SQLite contient véhicules, rappels, paramètres, outbox et conflits; l’interface lit les rappels depuis SQLite.
- Création et édition d’un rappel ainsi que l’opération outbox sont atomiques dans une transaction.
- L’interface affiche le dernier sync et le nombre d’opérations en attente.
- Le client possède push/pull, UUID, curseur serveur et suppression idempotente de l’outbox après succès.
- Android utilise `flutter_local_notifications`, demande les permissions nécessaires, planifie en mode inexact de secours et déclare les receivers de reboot.

### Implémenté mais non vérifié

Les notifications Android après fermeture, le reboot Android, la sync entre deux appareils et le choix utilisateur d’un conflit nécessitent des appareils/environnements réels. Aucun de ces scénarios n’est présenté comme passé.

### Bloqué / non implémenté

- `flutter build apk --debug` n’a pas produit d’APK : Android SDK absent.
- `flutter build windows` n’a pas produit de MSIX : la commande exige Windows; de plus la version résolue de `flutter_local_notifications` ne fournit pas de backend Windows. L’intégration native `ScheduledToastNotification` avec identité MSIX reste à faire sur un poste Windows.
- Aucun écran inventaire, contrat ou chantier n’a été ajouté dans cette itération.

Les détails et sorties exactes sont dans [docs/SLICE_EVIDENCE.md](docs/SLICE_EVIDENCE.md) et la matrice globale dans [docs/TESTS.md](docs/TESTS.md).

## Commandes exactes

```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter build windows
```

Pour régénérer Drift :

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Serveur local

```bash
cd server
python -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
uvicorn app:app --reload --port 8000
```

Le client Android utilise par défaut `http://10.0.2.2:8000`; pour un autre serveur, utiliser `--dart-define=NETT_API_URL=https://...`. Le serveur conserve SQLite pour les tests locaux et doit être configuré avec PostgreSQL/HTTPS en production.

## Vérification du bouton de notification

Sur Android, appuyer sur l’icône « Test notification », accepter les permissions si demandées, fermer l’application et attendre deux minutes. Le résultat exact dépend de l’autorisation d’alarmes; si l’alarme exacte n’est pas autorisée, NETT utilise le mode inexact et l’heure peut être décalée.
