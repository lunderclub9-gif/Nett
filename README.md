# NETT

NETT est l’outil interne de planification, documents, stock et chantiers pour une entreprise de sols résine/époxy. L’interface cible Android et Windows, exclusivement en français, avec une architecture offline-first.

## État de cette livraison

Cette première implémentation fournit :

- une base Flutter fr-DZ/LTR avec identité Graphite, Concrete et Safety Orange, navigation mobile à cinq entrées et tableau de bord ;
- une API FastAPI avec enregistrement de données, push/pull de synchronisation par curseur, opérations idempotentes, conflits conservés, échéances à identifiant stable, mouvements et réservations de stock ;
- des tests automatisables pour l’idempotence de synchronisation, le stock, les réservations et les alertes ;
- Docker Compose pour PostgreSQL et le service API ;
- une documentation honnête des éléments nécessitant un poste Android/Windows réel.

## Structure

- `app/` : client Flutter Android/Windows ;
- `server/` : API FastAPI et tests ;
- `docker-compose.yml` : PostgreSQL + API ;
- `docs/TESTS.md` : matrice des tests T01 à T14.

## Serveur local

```bash
cd server
python -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
uvicorn app:app --reload --port 8000
```

Sans Docker, le serveur utilise SQLite dans `server/nett.db` pour les tests locaux. En production, il doit utiliser PostgreSQL via le paramètre `DATABASE_URL`, HTTPS et un stockage privé pour les pièces jointes; cette connexion PostgreSQL et la migration complète restent à finaliser avant production.

Avec Docker :

```bash
docker compose up --build
```

Ne pas utiliser le mot de passe de l’exemple en production. Copier `.env.example` vers `.env` et fournir des secrets hors dépôt.

## Client Flutter

Sur une machine avec Flutter 3.x :

```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter run -d windows
flutter build apk --release
flutter build windows --release
```

La base Drift, l’outbox transactionnelle, le stockage sécurisé des identifiants, l’intégration AlarmManager/WorkManager et le packaging MSIX doivent être branchés avant la livraison de production. Le SDK Flutter n’est pas installé dans l’environnement où cette base a été générée, donc APK, MSIX et tests de notifications ne sont pas prétendus réussis.

## Sauvegarde et appairage

La synchronisation n’est pas une sauvegarde. La version de production doit proposer un export chiffré/restaurable incluant données, documents et photos, avec la date de dernière sauvegarde réussie. L’appairage doit utiliser un compte propriétaire, HTTPS et un jeton stocké dans le coffre sécurisé de l’appareil.

## Limites connues

- Le serveur est fonctionnel pour le socle API mais le branchement PostgreSQL réel et les migrations ne sont pas encore câblés dans cette base.
- Le client Flutter présente le shell d’interface; les écrans détaillés, Drift, outbox et synchronisation restent à compléter.
- Les notifications Android/Windows, la restauration après redémarrage, les photos/pièces jointes et le backup/restore réel nécessitent des environnements de test dédiés.
- Aucun APK ou MSIX n’est livré depuis cet environnement sans Flutter et Windows installés.
