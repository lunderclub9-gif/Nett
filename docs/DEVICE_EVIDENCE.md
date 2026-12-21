# NETT — DEVICE_EVIDENCE

## Résultat de la phase

Cette phase est limitée au packaging, à la vérification CI, aux notifications et aux preuves T01–T05. Aucun module stock, contrat ou chantier n’a été ajouté.

Les workflows GitHub Actions ont réussi sur le commit exact `a1f3821dd42fd2171c38b9ddaa2bdd01b1e5a357` :

- [Run Android 50696164965](https://github.com/lunderclub9-gif/Nett/actions/runs/50696164965) — **success**, terminé le 21/12/2026 à 00:46:26 CET.
- [Run Windows 50696164948](https://github.com/lunderclub9-gif/Nett/actions/runs/50696164948) — **success**, terminé le 21/12/2026 à 00:48:31 CET.

Le premier échec Windows (`50691744266`) était limité à l’invite interactive d’installation du certificat test. La correction finale est `install_certificate: false`, avec export CI du certificat public ; le run Windows ci-dessus a ensuite réussi.

## Commandes et codes de sortie

### Vérifications locales dans le sandbox

Environnement : Ubuntu 24.04.5 LTS arm64, sandbox Linux, 20/12/2026.

```text
flutter pub get                                      EXIT=0
flutter analyze                                      EXIT=0 — No issues found!
flutter test                                         EXIT=0 — 00:16 +2: All tests passed!
dart run build_runner build --delete-conflicting-outputs
                                                       EXIT=0 — 14 outputs écrits
flutter build apk --debug                            EXIT=1 — No Android SDK found
flutter build windows                                EXIT=1 — only supported on Windows hosts
```

Les builds de plateforme ont été exécutés avec succès dans GitHub Actions, sur les runners appropriés :

- Android : `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug`, vérification non-vide et upload APK — **toutes étapes réussies**.
- Windows : `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build windows --release`, `dart run msix:create --release`, export du certificat, contrôles non-vides et uploads — **toutes étapes réussies**.

## Artefacts livrés

Les fichiers ont été téléchargés depuis les artefacts des runs réussis et vérifiés localement. Le SHA construit est le même pour les deux plateformes : `a1f3821dd42fd2171c38b9ddaa2bdd01b1e5a357`.

| Livrable | Nom de l’artefact CI | Fichier | Taille | SHA-256 |
|---|---|---|---:|---|
| APK Android debug | `nett-android-debug-apk` | `app-debug.apk` | 163548694 octets | `db915c2af12525e3600fa35f9d0c33d52d4c51dafd86ce62de66dd93ef05cf3d` |
| Package Windows | `nett-windows-msix` | `nett-windows.msix` | 14687827 octets | `a19928bcb56eef474af04a4a8c8087405ab1ab325d3d96d86a6f312a4df2450f` |
| Certificat public de signature | `nett-windows-test-certificate` | `nett-windows-test-certificate.cer` | 837 octets | `09a6debb2902a90874a841d06e874a34a83d356c5b61b9e978428b21718f073f` |

Copies locales des livrables :

- [`app-debug.apk`](/home/ubuntu/work/nett/artifacts/android-50696164965/nett-android-debug-apk/app-debug.apk)
- [`nett-windows.msix`](/home/ubuntu/work/nett/artifacts/windows-50696164948/msix/build/windows/x64/runner/Release/nett-windows.msix)
- [`nett-windows-test-certificate.cer`](/home/ubuntu/work/nett/artifacts/windows-50696164948/certificate/nett-windows-test-certificate.cer)

Le MSIX est signé avec le certificat auto-signé de test par défaut de `msix` (`test_certificate.pfx`, mot de passe de génération interne `1234`). Le fichier livré est uniquement le certificat public `.cer` ; aucune clé privée n’est distribuée.

## Installation opérateur

### Android

L’APK est un **debug APK** et doit être sideloadé sur un téléphone Android compatible :

```bash
adb install -r app-debug.apk
```

Ou ouvrir le fichier depuis le gestionnaire de fichiers après avoir autorisé l’installation depuis cette source. L’application demande et affiche l’état de `POST_NOTIFICATIONS` et de `SCHEDULE_EXACT_ALARM`; `RECEIVE_BOOT_COMPLETED` est déclaré pour restaurer les planifications. Sur Android 13+, accepter les notifications. Sur Android 12+, vérifier dans les réglages système l’accès aux alarmes exactes ; si cet accès est refusé, l’application utilise le mode inexact et l’indique dans l’interface. Désactiver, si nécessaire, la restriction d’optimisation batterie pour permettre les rappels.

### Windows / MSIX

Sur un PC Windows réel, dans PowerShell depuis le dossier contenant les deux fichiers :

```powershell
Import-Certificate `
  -FilePath .\nett-windows-test-certificate.cer `
  -CertStoreLocation Cert:\CurrentUser\TrustedPeople

Add-AppxPackage .\nett-windows.msix
```

L’installation du certificat dans **Trusted People / Personnes de confiance** doit précéder l’installation du MSIX. Le certificat est auto-signé et sert uniquement à cette vérification ; Windows peut afficher un avertissement attendu pour un certificat de test. Lancer l’application au moins une fois avant de programmer un toast, puis utiliser l’action « Test notification » (+2 minutes), fermer l’application et conserver une capture horodatée du toast.

## État des appareils et limites de preuve

Aucun téléphone Android réel ni PC Windows réel n’était disponible dans cet environnement. Par conséquent, aucune installation, notification, sortie d’application, redémarrage, logcat, Event Viewer ou vidéo horodatée n’est revendiquée comme exécutée.

- Android : modèle et version OS **non disponibles** ; installation de l’APK **non exécutée**.
- Windows : version Windows **non disponible** ; installation du MSIX **non exécutée**.
- Les timestamps de création et d’apparition d’une notification réelle sont donc **non disponibles**.
- La CI prouve la compilation, le packaging, la signature et l’existence des fichiers ; elle ne prouve pas la réception native des notifications sur appareil.

## T01–T05

| Test | État final | Preuve disponible | Blocage précis / action requise |
|---|---|---|---|
| T01 — créer sur Android, synchroniser vers Windows | **Non vérifié** | CI Android/Windows réussie ; code de synchronisation présent. | Deux appareils réels, un Android et un Windows avec le MSIX installé, ainsi qu’un serveur accessible sont nécessaires. Créer sur Android, synchroniser, puis relever l’heure et une capture sur Windows. |
| T02 — serveur arrêté, réseau coupé, alertes sur les deux appareils | **Non vérifié** | La planification locale et le bouton de test sont présents ; aucun événement natif observé. | Exécuter sur les deux appareils après arrêt du serveur et coupure réseau ; conserver les heures de création/apparition et les captures. |
| T03 — édition hors ligne, ancienne alerte annulée, nouvelle programmée | **Non vérifié sur appareil** | Le code utilise un identifiant stable, annule l’ancien rappel et programme le nouveau ; aucune notification réelle n’a été observée. | Modifier un rappel hors ligne sur Android puis vérifier qu’il n’y a qu’une nouvelle alerte à la nouvelle heure, avec logcat/capture horodatée. |
| T04 — redémarrage Android et restauration | **Non vérifié** | Le receiver `ScheduledNotificationBootReceiver` est déclaré pour `BOOT_COMPLETED`, `MY_PACKAGE_REPLACED` et variantes QuickBoot. | Programmer un rappel, redémarrer un téléphone Android réel et joindre logcat/capture montrant la restauration puis l’alerte. |
| T05 — installer MSIX, fermer l’application, Scheduled Toast | **Non vérifié** | MSIX signé et certificat public exporté avec succès en CI. | Installer le certificat dans Trusted People puis le MSIX sur Windows, lancer une fois, programmer +2 minutes, fermer l’application et fournir Event Viewer ou vidéo/capture horodatée. La survie après fermeture et la réception native restent non prouvées. |

## Version notifications et références

- `flutter_local_notifications`: `23.2.0`.
- `flutter_local_notifications_windows`: `4.1.0` résolu.
- `msix`: `3.18.0` résolu ; configuration avec identité `lunderclub.nett`, activation protocolaire `nett`, alias `nett` et signature activée.
- Android : `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, mode `AndroidScheduleMode.inexactAllowWhileIdle` lorsque l’alarme exacte n’est pas accordée.
- Windows : appel explicite à `FlutterLocalNotificationsWindows.zonedSchedule` avec identité MSIX configurée.
- Références techniques : [flutter_local_notifications sur pub.dev](https://pub.dev/packages/flutter_local_notifications), [msix sur pub.dev](https://pub.dev/packages/msix), [documentation GitHub Actions artifacts](https://docs.github.com/en/actions/using-workflows/storing-workflow-data-as-artifacts).

## Prochaine action exacte

Validation humaine de cette phase sur un téléphone Android réel et un PC Windows réel : installer les trois livrables ci-dessus, exécuter T01–T05, joindre les preuves horodatées, puis seulement décider de la phase suivante. Aucun module métier ne doit commencer avant cette validation explicite.
