# NETT — DEVICE_EVIDENCE

Date des vérifications locales : **20/12/2026**, environnement sandbox Linux arm64, Ubuntu 24.04.5 LTS.

```text
[2026-12-20T23:49:21+01:00] flutter pub get EXIT=0
[2026-12-20T23:49:21+01:00] flutter analyze EXIT=0 — No issues found!
[2026-12-20T23:49:21+01:00] flutter test EXIT=0 — 00:16 +2: All tests passed!
[2026-12-20T23:49:21+01:00] flutter build apk --debug EXIT=1 — No Android SDK found
[2026-12-20T23:49:21+01:00] flutter build windows EXIT=1 — only supported on Windows hosts
```

## CI ajoutée

Deux workflows sont présents :

- `.github/workflows/android.yml` : `ubuntu-latest`, Java 17, Flutter stable, analyse, tests, APK debug, vérification `test -s`, artefact `nett-android-debug-apk`.
- `.github/workflows/windows.yml` : `windows-latest`, Flutter stable, analyse, tests, build Windows, `dart run msix:create --release`, vérification d’un MSIX non vide, artefact `nett-windows-msix`.

Chaque workflow utilise `if-no-files-found: error` et échoue si le fichier attendu est absent.

## Commandes locales exactes

```text
flutter pub get
EXIT=0
Got dependencies!

flutter analyze
EXIT=0
No issues found! (ran in 2.6s)

flutter test
EXIT=0
00:16 +2: All tests passed!

dart run build_runner build --delete-conflicting-outputs
EXIT=0
Built with build_runner/aot in 66s; wrote 14 outputs.

flutter build apk --debug
EXIT=1
[!] No Android SDK found. Try setting the ANDROID_HOME environment variable.

flutter build windows
EXIT=1
"build windows" only supported on Windows hosts.
```

### Artefacts

| Artefact | Nom CI | Taille locale | État |
|---|---|---:|---|
| APK debug | `nett-android-debug-apk` | N/A | Non produit localement : Android SDK absent |
| MSIX Windows | `nett-windows-msix` | N/A | Non produit localement : hôte Linux |

Les tailles et URLs d’artefacts CI ne peuvent être renseignées qu’après exécution des workflows dans GitHub Actions.

## Environnement matériel

### Android

- Modèle : non disponible dans le sandbox.
- Version OS : non disponible.
- Installation APK : non effectuée.
- Résultat notification : non vérifié sur téléphone réel.

### Windows

- Version Windows : non disponible dans le sandbox.
- Installation MSIX : non effectuée.
- Application fermée : non testée.
- Résultat Scheduled Toast : non vérifié.

## T01 à T05

| Test | État | Comportement observé / blocage |
|---|---|---|
| T01 — créer sur Android, synchroniser vers Windows | **Non vérifié** | Code de push/pull et curseur présent; deux appareils et un serveur accessible sont nécessaires. Aucun appareil disponible. |
| T02 — serveur arrêté, réseau coupé, notification sur les deux appareils | **Non vérifié** | Le rappel est local et le bouton de test programme +2 minutes; aucune notification réelle n’a été observée. Windows nécessite encore la vérification MSIX réelle. |
| T03 — modifier hors ligne, ancienne alerte annulée, nouvelle programmée | **Non vérifié sur appareil** | Le code annule l’identifiant stable puis appelle `zonedSchedule` avec la nouvelle date. Aucun journal Android/Windows réel. |
| T04 — redémarrer Android et restaurer | **Non vérifié** | Le receiver `ScheduledNotificationBootReceiver` du plugin est déclaré pour `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED` et les variantes QuickBoot. Aucun redémarrage réel observé. |
| T05 — installer MSIX, fermer l’application, toast Windows | **Non vérifié** | CI Windows est prête à produire le MSIX; aucune machine Windows n’était disponible pour installation et observation app fermée. |

## Version et comportement notifications

- `flutter_local_notifications`: **23.2.0**.
- `flutter_local_notifications_windows`: **4.1.0**.
- Android utilise `AndroidScheduleMode.inexactAllowWhileIdle`. La permission `SCHEDULE_EXACT_ALARM` est déclarée et son état est affiché; si elle est refusée, l’utilisateur voit le mode inexact.
- Android demande `POST_NOTIFICATIONS` et `SCHEDULE_EXACT_ALARM` au démarrage; le statut de permission, le conseil d’optimisation batterie et le nombre d’alertes planifiées sont visibles dans l’écran.
- Windows utilise explicitement `FlutterLocalNotificationsWindows.zonedSchedule` avec `WindowsInitializationSettings`, `appUserModelId: LunderClub.NETT` et le GUID `2d5eeac5-ef3d-4e4d-9e9d-000000000001`.
- La survie Windows après sortie de l’application, la nécessité éventuelle d’un premier lancement et la réception avec MSIX installé restent **non vérifiées**.

## Reproduction opérateur

1. Sur Android, installer l’APK produit par le workflow, ouvrir l’application une fois, accepter les notifications et vérifier l’état affiché.
2. Appuyer sur l’icône de test; fermer l’application; attendre deux minutes; consigner l’heure prévue, l’heure observée et une capture horodatée.
3. Créer une échéance, synchroniser, couper le réseau et arrêter le serveur; vérifier T02 sur Android puis Windows.
4. Modifier l’échéance hors réseau; vérifier l’annulation de l’ancien rappel et la réception du nouveau.
5. Programmer une échéance, redémarrer Android et vérifier la restauration après `BOOT_COMPLETED`.
6. Sur Windows, installer le MSIX signé de CI, lancer l’application au moins une fois, programmer le test à +2 minutes, fermer l’application et conserver la capture du toast avec heure visible.
7. Remplir les tailles exactes des artefacts téléchargés et les versions des appareils dans ce fichier.

Aucun module inventaire, contrat ou chantier n’a été ajouté dans cette itération.
