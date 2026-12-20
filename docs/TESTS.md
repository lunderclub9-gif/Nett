# Tests d’acceptation NETT

| ID | Résultat dans cet environnement | Preuve / limite |
|---|---|---|
| T01 | Non vérifié | Nécessite deux clients réels Android + Windows et synchronisation complète. |
| T02 | Non vérifié | Nécessite AlarmManager/notifications locales sur appareil. |
| T03 | Partiel | L’API fournit des identifiants d’alertes stables; annulation/replanification locale à brancher dans Flutter. |
| T04 | Non vérifié | Nécessite redémarrage Android et receiver de boot. |
| T05 | Non vérifié | Nécessite Windows installé avec identité MSIX et app fermée. |
| T06 | Non vérifié | Le client doit journaliser les échéances manquées au lancement. |
| T07 | Réussi côté API | Mouvement de réception + réservation : physique 30, réservé 20, disponible 10. |
| T08 | Partiel côté API | L’issue conserve les mouvements; la libération atomique de réservation doit être finalisée dans le client. |
| T09 | Réussi côté API | Opération unique dédupliquée par `operation_id`; test automatisé. |
| T10 | Partiel | Le serveur conserve les mouvements et expose `needs_reconciliation` si le total devient négatif; conflit multi-appareils à compléter. |
| T11 | Réussi côté API | Identifiant stable par document et rappel; pas de répétition à chaque ouverture côté client à finaliser. |
| T12 | Non vérifié | Versionnage de records disponible; workflow de renouvellement documentaire à implémenter dans Flutter. |
| T13 | Non vérifié | Nécessite refus réel de permission sur Android/Windows et écran de guidance. |
| T14 | Non vérifié | Nécessite export chiffré, documents/photos et test de restauration. |

Les tests non vérifiés ne doivent pas être présentés comme passés.
