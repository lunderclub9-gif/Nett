# NETT

Cette itération porte uniquement sur le packaging, la CI et la correction des notifications. Aucun module inventaire, contrat ou chantier n’a été ajouté.

## CI et artefacts

Deux workflows GitHub Actions sont disponibles :

- `.github/workflows/android.yml` : Ubuntu, Java 17, Flutter stable, `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug`, puis artefact obligatoire `nett-android-debug-apk`.
- `.github/workflows/windows.yml` : Windows, Flutter stable, `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build windows`, `dart run msix:create --release`, puis artefacts obligatoires `nett-windows-msix` et `nett-windows-test-certificate`.

Les jobs vérifient que l’artefact existe et n’est pas vide. Un fichier absent fait échouer le job et l’upload utilise `if-no-files-found: error`.

Runs réussis sur le commit `a1f3821dd42fd2171c38b9ddaa2bdd01b1e5a357` : [Android 50696164965](https://github.com/lunderclub9-gif/Nett/actions/runs/50696164965) et [Windows 50696164948](https://github.com/lunderclub9-gif/Nett/actions/runs/50696164948). Les tailles, SHA-256 et chemins locaux sont dans [docs/DEVICE_EVIDENCE.md](docs/DEVICE_EVIDENCE.md).

## Notifications

La dépendance est `flutter_local_notifications: ^23.2.0`, avec `flutter_local_notifications_windows: 4.1.0` résolu automatiquement.

- Android : `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` et `SCHEDULE_EXACT_ALARM` sont déclarées. L’application demande les permissions, affiche leur état, indique le mode inexact si les alarmes exactes sont refusées, affiche une guidance d’optimisation batterie et montre le nombre d’alertes planifiées.
- Android restaure les alarmes via `ScheduledNotificationBootReceiver` après `BOOT_COMPLETED`, mise à jour de l’application et variantes QuickBoot.
- Windows : `FlutterLocalNotificationsWindows.zonedSchedule` est utilisé avec `WindowsInitializationSettings`, un AppUserModelId, un GUID d’activation et une configuration MSIX contenant `identity_name`, `publisher_display_name` et l’activation protocolaire.
- Le bouton « Test notification » programme un rappel à deux minutes. Fermer l’application avant de vérifier le résultat.

La survie d’un toast Windows après sortie de l’application et l’installation MSIX doivent encore être vérifiées sur un vrai poste Windows. Elles ne sont pas déclarées comme passées.

## Preuves

Voir [docs/DEVICE_EVIDENCE.md](docs/DEVICE_EVIDENCE.md) pour les commandes exactes, codes de sortie, artefacts attendus et résultats T01–T05.

## Commandes locales

```bash
cd app
flutter pub get
flutter analyze
flutter test
dart run build_runner build --delete-conflicting-outputs
flutter build apk --debug
flutter build windows
```

Le sandbox local a obtenu `EXIT=0` pour `pub get`, `analyze`, `test` et la génération Drift. `flutter build apk --debug` échoue ici faute d’Android SDK; `flutter build windows` échoue ici car l’hôte est Linux. La CI est l’environnement prévu pour produire les artefacts.

## Reproduction opérateur

Sur un téléphone réel : installer l’APK de CI, ouvrir l’application au moins une fois, accepter les permissions, appuyer sur « Test notification », fermer l’application et attendre deux minutes. Pour T04, programmer puis redémarrer le téléphone avant l’heure prévue.

Sur un PC Windows réel : installer le MSIX de CI, lancer l’application au moins une fois pour enregistrer l’identité MSIX, programmer le test, fermer l’application et vérifier le Scheduled Toast à l’heure prévue. Conserver des captures ou logs avec timestamps et reporter les résultats dans `docs/DEVICE_EVIDENCE.md`.

Le MSIX est signé avec le certificat auto-signé de test par défaut de `msix`. Installer d’abord le certificat public fourni par l’artefact `nett-windows-test-certificate`, dans **Trusted People / Personnes de confiance**, puis le MSIX :

```powershell
Import-Certificate -FilePath .\nett-windows-test-certificate.cer -CertStoreLocation Cert:\CurrentUser\TrustedPeople
Add-AppxPackage .\nett-windows.msix
```

L’installation réelle et la réception du toast restent à vérifier sur un PC Windows ; elles ne sont pas déclarées réussies par la CI seule.
