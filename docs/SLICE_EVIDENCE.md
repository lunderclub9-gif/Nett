# Preuves de la tranche verticale

Date d’exécution : 20/12/2026. Environnement : Ubuntu 24.04.5 LTS arm64, Flutter 3.50.3, Dart 3.14.3.

## Commandes exécutées

```text
flutter pub get
EXIT=0
Got dependencies!

flutter analyze
EXIT=0
No issues found! (ran in 1.5s)

flutter test
EXIT=0
00:04 +1: All tests passed!

flutter build apk --debug
EXIT=1
[!] No Android SDK found. Try setting the ANDROID_HOME environment variable.

flutter build windows
EXIT=1
"build windows" only supported on Windows hosts.
```

La génération Drift a également été exécutée avec `dart run build_runner build --delete-conflicting-outputs`, sortie `EXIT=0`, et produit `app/lib/data/database.g.dart`. Le warning de build_runner indique seulement que cette version a retiré l’option `--delete-conflicting-outputs`.

## Résultats par catégorie

### Vérifié

- `flutter pub get`.
- `flutter analyze` sans problème.
- `flutter test` : test de démarrage et test Drift local réussis.
- La base locale contient les tables véhicules, rappels, paramètres, outbox et conflits.
- La création/édition d’un rappel écrit le rappel et son opération outbox dans une transaction Drift.
- Le client affiche le dernier timestamp de synchronisation et le nombre d’opérations en attente.
- Le push serveur déduplique `operation_id`; le pull utilise un curseur.
- Android : le code compile analytiquement avec `flutter_local_notifications`, demande la permission de notifications et la permission d’alarmes exactes, utilise le mode inexact de secours et déclare la réception après redémarrage.

### Implémenté mais non vérifié sur appareil

- Planification Android réelle, fermeture de l’application et restauration après reboot.
- Synchronisation entre deux instances Android/Windows.
- Conservation et choix des versions en conflit sur appareils séparés.
- Exécution serveur arrêté et réseau coupé sur un appareil réel.

### Non implémenté / bloqué

- APK : non produit, car aucun Android SDK n’est installé.
- Windows : non produit, car la commande Flutter Windows exige un hôte Windows et aucun plugin Windows de toast planifié n’est fourni par la version résolue de `flutter_local_notifications` 17.2.4. L’identité MSIX et les ScheduledToastNotification natives doivent encore être intégrées sur un poste Windows.
- T01 à T05 réels : non passés; ils nécessitent Android, Windows/MSIX, deux appareils/instances et des journaux ou captures d’écran collectés pendant l’exécution.

## Procédure T01–T05 sur les postes cibles

1. Installer l’APK de debug sur Android et le paquet MSIX sur Windows.
2. Configurer l’URL API avec `--dart-define=NETT_API_URL=https://...`.
3. T01 : créer une échéance Android, synchroniser, ouvrir Windows et vérifier la ligne et le journal de sync.
4. T02 : programmer une échéance à deux minutes, arrêter l’API et couper le réseau; fermer les deux applications; vérifier les deux notifications.
5. T03 : modifier hors ligne la date d’une échéance; vérifier que l’ancienne notification n’arrive pas et que la nouvelle arrive.
6. T04 : programmer, redémarrer Android, attendre l’heure prévue et conserver le log du receiver de boot.
7. T05 : installer le MSIX avec son AppUserModelId, fermer l’app, programmer un toast Windows natif et conserver la capture de notification.

Le bouton « Test notification » programme une notification Android à deux minutes. Pour la vérifier, appuyer sur le bouton, fermer l’application et attendre; le mode actuellement utilisé est inexact si l’alarme exacte n’est pas autorisée.
