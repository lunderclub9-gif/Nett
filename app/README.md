# Application Flutter NETT

Interface française `fr-DZ`, LTR, conçue pour Android et Windows. La couche de persistance locale devra être générée avec Drift (`dart run build_runner build`) et branchée à l’outbox/synchronisation de l’API. Les alertes Android doivent être reliées à AlarmManager avec restauration au redémarrage; Windows nécessite un paquet MSIX avec identité installée.

Le SDK Flutter n’est pas installé dans l’environnement de développement actuel : compilation APK/MSIX non vérifiée ici.
