# Contrat de passation applicative — OpsDesk

Ce document dit ce que l'application **exige** et ce qu'elle **garantit**, pour quiconque doit l'héberger, l'exploiter ou la faire évoluer. Il ne choisit pas l'infrastructure : les choix retenus sont dans le [registre des décisions](architecture.md#décisions-retenues), et le détail des réglages dans la [référence technique](reference-technique.md).

Version décrite : **OpsDesk 2.0.0**. Mise à jour documentaire : 23 décembre 2026, par relecture du code de `backend/`, `frontend/`, `compose.yaml` et des contrôles CI. L'état de chaque vérification est tenu dans [STATUS.md](../STATUS.md).

## 1. Présentation

OpsDesk est une application de tickets de support informatique. Des collaborateurs signalent un problème, le support le prend en charge et le résout, l'administration gère les comptes. Elle sert de support à un projet DevOps : son exploitation compte autant que ses fonctions.

## 2. Utilisateurs et scénarios métier

| Rôle | Valeur technique | Scénarios |
| --- | --- | --- |
| Collaborateur | `user` | Créer un ticket, suivre ses propres tickets, commenter, accepter ou refuser une résolution |
| Support | `agent` | Voir tous les tickets, prendre en charge, assigner, changer le statut, commenter |
| Administrateur | `admin` | Tout ce que fait le support, plus créer, modifier et désactiver des comptes, supprimer un ticket |

Scénario de référence : un collaborateur crée un ticket, un agent le prend en charge puis le résout, le collaborateur accepte la résolution et le ticket est clôturé.

## 3. Fonctionnalités disponibles

- Connexion par e-mail et mot de passe ; inscription libre si `ALLOW_REGISTRATION=true` ; changement de mot de passe.
- Tickets : création, liste paginée et filtrée, fiche détaillée, modification, assignation, commentaires, historique des changements.
- Cycle de vie : `open` → `in_progress` → `resolved` → `closed`, avec retours possibles (`resolved` → `in_progress`, `closed` → `open`) ; les sauts interdits sont refusés.
- Tableau de bord : statistiques par statut, priorité et catégorie.
- Gestion des comptes par l'administrateur.
- Interface web en clair et en sombre, utilisable sur mobile.

### Référence de l'API locale fournie

Les routes métier protégées sous `/api` acceptent un jeton Bearer ou la session navigateur par cookie HttpOnly. Pour les écritures authentifiées par cookie, le jeton CSRF lié à la session est obligatoire. La documentation interactive est servie sur `/api/docs`.

| Méthode et route | Rôle minimal | Effet |
| --- | --- | --- |
| `POST /api/auth/login` | aucun | Renvoie un jeton et le compte |
| `POST /api/auth/register` | aucun | Crée un compte `user` (si l'inscription est ouverte) |
| `POST /api/auth/browser/login` ; `POST /api/auth/browser/register` | aucun | Session par cookies ; inscription seulement si ouverte |
| `POST /api/auth/browser/logout` | aucun | Efface les cookies de session |
| `GET /api/auth/me` ; `PUT /api/auth/me/password` | connecté | Profil ; changement de mot de passe |
| `GET /api/auth/config` | aucun | Réglages publics (inscription ouverte ou non) |
| `GET /api/tickets` ; `POST /api/tickets` | connecté | Liste (ses tickets pour un `user`, tous pour le support) ; création |
| `GET`, `PATCH /api/tickets/{id}` | connecté | Fiche ; modification (l'assignation est réservée au support) |
| `POST /api/tickets/{id}/status` | connecté | Changement de statut, selon le cycle de vie et le rôle |
| `POST /api/tickets/{id}/comments` | connecté | Ajout d'un commentaire |
| `DELETE /api/tickets/{id}` | `admin` | Suppression |
| `GET /api/stats` | connecté | Statistiques du tableau de bord |
| `GET /api/users/agents` | `agent` | Liste des membres du support |
| `GET`, `POST /api/users` ; `PATCH /api/users/{id}` | `admin` | Gestion des comptes |

Codes d'erreur : `401` sans jeton valide, `403` rôle insuffisant ou ticket non modifiable, `404` absent ou non visible, `409` transition interdite ou adresse déjà utilisée, `422` données invalides, `503` base indisponible. Les erreurs sont en JSON, avec un champ `detail` en français.

## 4. Architecture interne

Trois composants, chacun dans son conteneur ([schéma](diagrams/architecture-globale.png)) :

- **`frontend`** : nginx non-root qui sert l'interface React et relaie `/api`, `/health` et `/version` vers l'API. Il résout le nom de l'API dynamiquement (cache de 10 secondes) et bloque `/metrics`.
- **`backend`** : FastAPI. Authentification, règles métier, accès à la base, sondes, métriques, journaux. Aucun état en mémoire entre deux requêtes.
- **`db`** : PostgreSQL. Seule source de vérité des données.

## 5. Langages et frameworks

API en Python 3.13 avec FastAPI, SQLAlchemy 2 et psycopg 3. Interface en TypeScript avec React 19, React Router, Tailwind CSS 4 et Recharts, construite par Vite.

## 6. Dépendances

| Partie | Sources de vérité des dépendances |
| --- | --- |
| API | [requirements.txt](../backend/requirements.txt) : FastAPI, Uvicorn, SQLAlchemy, psycopg, Pydantic, PyJWT, prometheus-client, Alembic |
| Interface | [package.json](../frontend/package.json) et [package-lock.json](../frontend/package-lock.json) : React, React Router, Recharts, Tailwind CSS, TypeScript, Vite |

Consulter les fichiers de la révision qualifiée pour les numéros exacts ; ne pas recopier une liste de versions qui dériverait au fil de Dependabot.

## 7. Versions compatibles

| Élément | Version de référence | Remarque |
| --- | --- | --- |
| Python (image de l'API) | 3.13 | `python:3.13-alpine` |
| Node (construction de l'interface) | 22 | Seulement à la construction |
| nginx (image de l'interface) | 1.29 | `nginxinc/nginx-unprivileged:1.29-alpine` |
| PostgreSQL | 17 | Testé sur PostgreSQL 17 ; SQLite seulement pour le développement et les tests |
| Moteur de conteneurs | Docker Engine avec le plugin Compose ; Docker 29.8 et Compose 5.5.1 utilisés pour les essais du 17 et du 18 novembre 2026 | Images au format OCI, donc utilisables aussi par K3s (containerd) |

## 8. Démarrage en développement

Pile complète, en conteneurs, depuis la racine du dépôt. Aucun `.env` nécessaire pour la démonstration locale :

```bash
docker compose up -d --build
```

Sans conteneur, API sur SQLite et interface avec Vite : voir la section [Développer sans conteneur](reference-technique.md#développer-sans-conteneur) de la référence technique.

## 9. Ports et protocoles

| Composant | Port | Protocole | Exposition attendue |
| --- | --- | --- | --- |
| `frontend` | 8080 | HTTP | Seule porte destinée aux utilisateurs |
| `backend` | 8000 | HTTP | Pile locale : boucle locale uniquement ; cible serveur initiale : supervision autorisée, puis restriction aux métriques à mettre en œuvre |
| `db` | 5432 | PostgreSQL | Jamais publié |

Les conteneurs fournis écoutent sur des ports non privilégiés. HTTPS est obligatoire sur la cible serveur ; la configuration TLS de production reste à réaliser selon [ADR-04](adr/ADR-04-reseau-tls.md).

## 10. Paramètres de configuration

Toute la configuration passe par des variables d'environnement ; aucun fichier de configuration n'est lu au démarrage. `DB_PASSWORD`, `JWT_SECRET` et `ADMIN_PASSWORD` acceptent aussi une forme `*_FILE` qui lit leur valeur dans un fichier : c'est la forme attendue des secrets de Compose et de Kubernetes.

## 11. Variables d'environnement

| Variable | Défaut | Rôle |
| --- | --- | --- |
| `DATABASE_URL` | — | URL complète de la base, prioritaire sur `DB_*` |
| `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` (`_FILE`) | `localhost`, `5432`, `opsdesk`, `opsdesk`, — | Connexion à PostgreSQL |
| `DB_POOL_SIZE` | `5` | Connexions gardées ouvertes |
| `JWT_SECRET` (`_FILE`) | aléatoire en développement | Signature des jetons, 32 caractères au moins ; obligatoire en production |
| `JWT_EXPIRE_MINUTES` | `720` | Durée d'une session |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` (`_FILE`) | `admin@opsdesk.local`, — | Premier administrateur, créé s'il n'en existe aucun |
| `ALLOW_REGISTRATION` | `true` | Inscription libre en développement ; doit être `false` en production |
| `SEED_DEMO_DATA` | `true` | Données fictives si la base est vide ; **doit être `false` en production, sinon démarrage refusé** |
| `ENVIRONMENT` | `development` dans les réglages Python ; `production` dans l'image API | `production` exige JWT (32 caractères au moins), admin et DB (sauf `DATABASE_URL` explicite), distincts et non factices ; `ALLOW_REGISTRATION=false`, `SEED_DEMO_DATA=false` |
| `LOG_LEVEL`, `LOG_FORMAT` | `INFO`, `json` | Journaux |
| `CORS_ORIGINS` | vide | Origines autorisées si l'interface est servie ailleurs |
| `APP_VERSION`, `APP_REVISION` | `2.0.0`, `dev` | Identité affichée par `/version` et les sondes |
| `BACKEND_URL` (interface) | `http://backend:8000` | Adresse de l'API vue depuis nginx |

## 12. Besoins de stockage

Un seul stockage persistant : le dossier de données de PostgreSQL. L'API et l'interface n'écrivent rien qui doive survivre. Les images mesurées le 18 novembre 2026 pèsent 309 Mo (API), 83 Mo (interface) et 424 Mo (`postgres:17-alpine`). Le volume de la base est de quelques mégaoctets avec les données de démonstration ; sa croissance réelle n'a pas été mesurée.

## 13. Base de données

PostgreSQL 17, une base, cinq tables applicatives et la table de suivi Alembic :

| Table | Contenu |
| --- | --- |
| `users` | Comptes : e-mail unique, nom, empreinte du mot de passe, rôle, actif ou non, dates |
| `tickets` | Titre (3 à 120 caractères), description, statut, priorité (`low` à `critical`), catégorie, demandeur, agent assigné, dates |
| `comments` | Commentaires d'un ticket, supprimés avec lui |
| `ticket_events` | Historique d'un ticket : création, changements de statut, assignations |
| `login_throttle` | Compteur partagé des tentatives de connexion, sans conserver l'adresse en clair |
| `alembic_version` | Révision du schéma lors des migrations |

Les dates renvoyées par l'API sont exprimées en UTC (ISO 8601, suffixe `Z`), quel que soit le fuseau de la base ; l'interface les affiche dans le fuseau du navigateur.

## 14. Migrations

Alembic versionne le schéma ; les deux révisions initiales sont livrées dans l'image API. Le mode développement crée les tables manquantes, mais en production l'API refuse de démarrer tant que la révision attendue est absente ou divergente. Appliquer et vérifier les migrations dans une opération dédiée, avec l'image de la version cible, sur une base identifiée et protégée. Ne pas exécuter une migration automatiquement dans chaque réplica. Consulter [Migrations versionnées](migrations.md) pour le cas d'une base vierge ou préexistante et la procédure de retour arrière.

## 15. Données persistantes et démonstration

Au premier démarrage sur une base dont le schéma est prêt, l'API crée le premier administrateur, puis, si `SEED_DEMO_DATA=true`, cinq comptes de démonstration (deux agents, trois collaborateurs, mot de passe commun défini dans `backend/app/bootstrap.py`) et des tickets fictifs. L'opération est rejouable sans effet ; un verrou consultatif PostgreSQL évite les conflits quand plusieurs instances démarrent ensemble. En service réel, définir explicitement `SEED_DEMO_DATA=false` : en mode `production`, toute autre configuration est refusée au démarrage.

## 16. Endpoints de santé

| Route | Réponse | Usage |
| --- | --- | --- |
| `GET /health/live` | `200` `{"status":"alive",…}`, sans interroger la base | Sonde de vie |
| `GET /health/ready` | `200` `{"status":"ready","database":"up",…}`, ou `503` `"database":"down"` | Sonde de disponibilité |
| `GET /version` | Nom, version, révision, environnement | Identifier ce qui tourne |
| `GET /healthz` (nginx) | `200` `ok` | Sonde de vie de l'interface |
| `GET /metrics` (API seulement) | Format Prometheus | Supervision |

## 17. Journaux applicatifs

Une ligne JSON par événement sur la sortie standard, avec l'heure, le niveau et un identifiant de requête (`request_id`, renvoyé aussi dans l'en-tête `x-request-id`). Les mots de passe et les jetons ne sont jamais journalisés. Docker les garde par conteneur (`docker compose logs`) ; leur rotation se règle dans Compose ou dans la configuration du démon.

## 18. Tests unitaires

Les tests de l'API sont dans `backend/tests/` : authentification, rôles et visibilité, cycle de vie, commentaires, statistiques, sondes. Ils tournent sur SQLite par défaut et sur PostgreSQL si `TEST_DATABASE_URL` est défini. Dernier contrôle : 30 tests SQLite et 30 PostgreSQL 17 réussis sur runner le 22 novembre 2026 ([CI applicative](https://github.com/mathiasseguincadiche/OpsDesk/actions/runs/45005031412)).

## 19. Tests fonctionnels

`scripts/smoke.py` rejoue un parcours complet à travers nginx (sondes, page d'accueil et en-tête CSP, `/metrics` bloqué, refus sans jeton, connexion d'un agent et d'une collaboratrice, création d'un ticket, prise en charge, commentaire, résolution puis clôture par la demandeuse, statistiques) et se termine par `ALL GOOD`. Dernier contrôle consigné : réussi sur la pile locale le 18 novembre 2026. La recette automatisée Chromium vérifie aussi la vraie interface, les cookies, le CSRF, les tickets et la déconnexion sur runner. Voir [CI applicative](ci-applicative.md) ; l'appareil physique et la cible Rocky restent non qualifiés.

## 20. Commandes de vérification

```bash
cd backend && .venv/bin/pytest -q && .venv/bin/ruff check app tests
```

```bash
cd frontend && npm run typecheck && npm run build
```

```bash
python3 scripts/smoke.py http://127.0.0.1:8080
```

```bash
curl -i http://127.0.0.1:8080/health/ready
```

Résultats attendus : tous les tests réussis, aucune erreur de typage ni de construction, `ALL GOOD`, puis `200` avec `"database":"up"`.

## 21. Ressources recommandées

Non mesurées sous charge. Dimensionnement prévu pour la machine qui porte le service : 2 vCPU et 4 Go de mémoire (`srv-app`), avec les données PostgreSQL conservées dans le volume Docker nommé `db-data` sur le disque de la VM. Aucun disque supplémentaire n'est imposé par la cible V3 ; la capacité initiale est définie dans le référentiel du laboratoire et reste à confirmer lors de la qualification. L'API tourne en un seul processus par conteneur ; on augmente la capacité en ajoutant des instances. La mesure sous charge est prévue avec k6, sur la copie d'essai.

## 22. Contraintes de sécurité

- Images non-root (UID 10001 pour l'API, 101 pour nginx) et ports non privilégiés.
- En-têtes envoyés par nginx : politique de sécurité du contenu stricte, `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, `Referrer-Policy`.
- `/metrics` bloqué par nginx ; la base jamais publiée.
- Secrets fournis à l'exécution, jamais dans les images ni dans le dépôt.
- Données fictives uniquement ; le service ne doit pas être exposé sur Internet en l'état.

## 23. Sessions et authentification

Connexion par e-mail et mot de passe. Les mots de passe sont stockés sous forme d'empreinte PBKDF2-SHA256 (390 000 itérations par défaut, sel aléatoire). La session est un jeton JWT signé en HS256 avec `JWT_SECRET`, valable 12 heures par défaut, sans état côté serveur : plusieurs instances de l'API peuvent tourner si elles partagent le même secret. Changer `JWT_SECRET` invalide toutes les sessions en cours ; changer le mot de passe invalide les anciens jetons du compte via une empreinte HMAC. Pas de renouvellement automatique du jeton, pas d'authentification à deux facteurs. Un compte désactivé ne peut plus se connecter.

## 24. Compatibilité des versions

L'API et l'interface sont livrées ensemble, sous le même numéro de version, et doivent être déployées ensemble. L'interface ne dépend que des routes décrites au point 3.

## 25. Contraintes de mise à jour

L'API attend la base au démarrage (30 tentatives espacées de 2 secondes), mais en production la disponibilité PostgreSQL ne suffit pas : la migration attendue doit être appliquée et vérifiée avant le démarrage de l'API. La recréation du conteneur de l’API interrompt brièvement les requêtes : environ 2 secondes dans l’essai local du 18 novembre 2026, sans garantie pour un autre scénario. Lors d’une API indisponible, nginx peut répondre `502` (connexion impossible) ou `504` (délai dépassé). Le délai de connexion au backend est limité à 3 secondes ; le délai de lecture reste à 30 secondes. L’interface suit la nouvelle adresse de l’API sans redémarrage. Le réglage a été qualifié le 19 novembre sur un runner jetable : API arrêtée, `504` en 3,003651 s, puis retour à la disponibilité ([preuve](../STATUS.md)).

## 26. Conditions de rollback

Ne revenir au lot d'images précédent qu'après vérification de sa compatibilité avec la révision de la base et des données écrites depuis la mise à jour. Une migration incompatible peut imposer une restauration isolée de la sauvegarde validée, ce qui implique une décision explicite sur les écritures perdues. Voir [Migrations](migrations.md) et [Reprise](reprise.md).

## 27. Conditions de sauvegarde et restauration

La base constitue l'état persistant applicatif ; les secrets et la configuration nécessaires à la reprise doivent aussi être protégés séparément. Méthode attendue : `pg_dump` au format custom, cohérent sans arrêt du service, puis `pg_restore` dans une base vide, avec `--no-owner` si les rôles diffèrent. Le `pg_restore` doit être d'une version au moins égale au `pg_dump`. Les secrets (`DB_PASSWORD`, `JWT_SECRET`, `ADMIN_PASSWORD`) se conservent à part : sans le même `JWT_SECRET`, les sessions sont simplement à rouvrir ; sans le mot de passe de la base, la restauration se fait avec un nouveau. La méthode a été démontrée le 18 novembre 2026 puis sur une base OpsDesk fictive sur runner le 22 novembre. La sauvegarde hors VM et la restauration de l'infrastructure personnelle restent à prouver ; voir [Reprise](reprise.md).

## 28. Dépendances externes

Aucune à l'exécution : ni service tiers, ni appel sortant, ni police ou script chargé depuis Internet. À la construction seulement : les registres d'images, PyPI et npm.

## 29. Limites connues

- Migrations et restauration qualifiées sur des bases jetables ; reprise et migration de données réelles non vérifiées.
- Pas de renouvellement de jeton ni d'authentification à deux facteurs.
- Pas de pièces jointes aux tickets, pas de notification par e-mail.
- Recette Chromium automatisée disponible ; appareils physiques et HTTPS serveur non vérifiés.
- Une seule instance de base : point unique de défaillance.
- Non mesurée sous charge.

## 30. Critères de réception applicative

L'application est reçue sur une cible quand, sur cette cible et avec une date :

1. les trois conteneurs sont sains ;
2. `/health/ready` répond `200` avec `"database":"up"`, à travers nginx ;
3. le parcours métier est vérifié avec des comptes et tickets de test autorisés ; `scripts/smoke.py` se termine par `ALL GOOD` uniquement sur la pile de démonstration, car il utilise les comptes fictifs ;
4. un ticket témoin créé est relu après redémarrage des trois conteneurs ;
5. `/version` affiche la version attendue ;
6. `/metrics` n'est pas joignable par le frontal utilisateur ; seul le consommateur de supervision autorisé peut collecter les métriques ;
7. aucun secret n'apparaît dans les images, le dépôt ou les journaux dans le périmètre inspecté ;
8. pour la cible serveur : mode production, migration vérifiée, certificat HTTPS valide sans contournement, session Secure/CSRF, flux autorisés et refusés ; comparer commit, digests et version effectivement déployée.

État au 19 novembre 2026 : sur la pile de référence exécutée sur runner jetable, critères 1 à 6 vérifiés (ticket n°18 relu après recréation des conteneurs). Les scans V26 sont historiques ; les scans ultérieurs bloquent HIGH/CRITICAL sur les trois images retenues ([#51 clôturée dans ce périmètre](https://github.com/mathiasseguincadiche/OpsDesk/issues/51)). La qualification de sécurité de l'infrastructure et des flux réels reste à effectuer. Aucune cible d’infrastructure n’a encore été reçue. Voir [STATUS.md](../STATUS.md).
