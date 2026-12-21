# Tests d’acceptation NETT

Les tests réels Android/Windows ne sont pas déclarés passés sans appareils et journaux correspondants.

| ID | Résultat | Preuve / blocage |
|---|---|---|
| T01 | Non vérifié | Le packaging CI est réussi, mais la création Android et la synchronisation vers Windows exigent deux appareils réels et un serveur accessible. |
| T02 | Non vérifié | La planification locale est présente, mais aucune exécution hors ligne ni notification réelle sur les deux appareils n’a été observée. |
| T03 | Non vérifié sur appareil | L’édition locale annule l’ancien ID et programme le nouveau; l’arrivée réelle et l’absence de doublon restent à vérifier. |
| T04 | Non vérifié | Permission/receiver de boot déclarés Android, mais aucun redémarrage d’appareil réel n’a été exécuté. |
| T05 | Non vérifié | MSIX signé et certificat public produits en CI; installation Trusted People, fermeture de l’application et Scheduled Toast restent à vérifier sur Windows. |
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
