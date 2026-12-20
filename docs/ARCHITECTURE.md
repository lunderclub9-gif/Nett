# Architecture NETT

Le client doit toujours lire SQLite/Drift localement. Chaque écriture métier et sa ligne d’outbox sont validées dans la même transaction. Les UUID identifient les enregistrements; `operation_id` empêche les effets dupliqués. La synchronisation pousse les opérations puis tire les versions depuis un curseur serveur.

Les mouvements de stock sont append-only : aucun solde ne doit être saisi directement. Un transfert crée une sortie et une entrée. Une réservation ne diminue pas le physique; issue et libération de réservation devront être une seule transaction côté client et serveur.

Les alertes locales ont une clé stable issue de l’UUID du record et du type de rappel. Toute modification, complétion ou suppression annule le planning précédent et recalcule le nouveau. Les appareils éteints affichent les échéances manquées sans envoyer de rafale.
