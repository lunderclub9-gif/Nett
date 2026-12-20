# Tests d’acceptation NETT

Les tests réels Android/Windows ne sont pas déclarés passés sans appareils et journaux correspondants.

| ID | Résultat | Preuve / blocage |
|---|---|---|
| T01 | Non passé | Le client possède push/pull, curseur et versions; impossible de tester Android vers Windows sans Android SDK, Windows et deux instances. |
| T02 | Non passé | La planification Android est codée mais aucune exécution hors ligne sur appareil réel n’a été observée. Windows est bloqué par l’absence de backend toast planifié. |
| T03 | Partiel, automatisé localement | L’édition locale recalcule le rappel et annule l’ancien ID avant de planifier le nouveau; l’arrivée/non-arrivée réelle des notifications reste non vérifiée. |
| T04 | Non passé | Permission/receiver de boot déclarés Android, mais aucun redémarrage d’appareil réel n’a été exécuté. |
| T05 | Non passé | `flutter build windows` échoue sur Linux; MSIX et ScheduledToastNotification natifs restent à intégrer sur Windows. |
| T06 | Non vérifié | La liste d’échéances manquées après arrêt doit être testée sur Android. |
| T07 | Réussi côté API | Mouvement de réception + réservation : physique 30, réservé 20, disponible 10. |
| T08 | Partiel côté API | L’issue conserve les mouvements; libération atomique de réservation à compléter dans le workflow métier. |
| T09 | Réussi côté API | `operation_id` empêche les effets dupliqués; test automatisé. |
| T10 | Partiel | Le serveur conserve les mouvements et expose `needs_reconciliation` si le total devient négatif; test multi-appareils non réalisé. |
| T11 | Réussi côté API | Identifiant stable par document et rappel; exécution locale de notification non réalisée. |
| T12 | Non vérifié | Versionnage de records disponible; renouvellement documentaire hors tranche. |
| T13 | Non vérifié | Les permissions Android sont demandées; refus réel et guidance à vérifier sur appareil. |
| T14 | Non vérifié | Backup/restore hors tranche. |

## Vérifications locales supplémentaires

- `flutter analyze` : réussi, aucun problème.
- `flutter test` : réussi, test widget + test Drift transaction/outbox.
- `dart run build_runner build --delete-conflicting-outputs` : réussi, code Drift généré.
- `flutter build apk --debug` : échec explicite, Android SDK absent.
- `flutter build windows` : échec explicite, hôte Linux.
