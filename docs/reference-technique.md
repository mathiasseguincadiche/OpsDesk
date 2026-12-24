# Référence technique

Ce document rassemble ce qu'il faut savoir pour exploiter, déployer ou faire évoluer OpsDesk : les points d'accès, la configuration, le déploiement avec Docker Compose, le développement local et les tests. Pour comprendre les choix qui ont mené à cette architecture, lire [l'architecture](architecture.md) ; pour l'état d'avancement, [STATUS.md](../STATUS.md).

## Lire les résultats d'exploitation

Une commande doit répondre à une question : sur quelle cible, avec quelle version, pour mesurer quoi ? Une observation positive ne prouve jamais davantage que ce que son contrôle couvre.

| Résultat | Conclusion possible | Ce qui reste à faire |
| --- | --- | --- |
| Les conteneurs sont `healthy` | Leur sonde de santé répond ; celle de l'API vérifie ici la vie du processus | Consulter `/health/ready` pour la dépendance à PostgreSQL |
| `/health/ready` répond `200` | L'API atteint la base à cet instant | Tester un scénario métier pour vérifier création et lecture |
| `/version` annonce la bonne version | Le service répond avec une version déclarée | Relier commit, image et digest effectivement exécutés |
| `/metrics` est accessible dans le réseau prévu | L'API expose ses mesures | Prouver collecte, durée de conservation et alertes séparément |

Il s'agit d'une **grille d'interprétation**, pas de résultats obtenus sur le laboratoire. L'état réellement qualifié est dans [STATUS.md](../STATUS.md).

## Les trois services

| Service | Image | Port | Rôle |
| --- | --- | --- | --- |
| `frontend` | `frontend/Dockerfile` (nginx non-root, UID 101) | 8080 | Sert l'interface React et relaie `/api`, `/health` et `/version` vers l'API |
| `backend` | `backend/Dockerfile` (Python 3.13, UID 10001) | 8000 | API FastAPI : authentification, tickets, statistiques, métriques |
| `db` | `postgres:17-alpine` | 5432 | Stockage des comptes, tickets, commentaires et historique |

Les noms sont ceux des services de `compose.yaml` ; Compose nomme les conteneurs `opsdesk-<service>-1`. Seul le frontend est destiné aux utilisateurs. L'API n'est pas exposée publiquement : nginx bloque `/metrics` sur l’entrée utilisateur. Dans la cible initiale, Prometheus lira le port 8000 ; l'architecture cible prévoit une entrée privée limitée aux métriques, avec contrôle des sources et fermeture du port direct. Aucun Prometheus n’est encore connecté.

## Points d'accès pour l'exploitation

| Point | Rôle |
| --- | --- |
| `GET /health/live` (API) | Sonde de vie : le processus répond, sans interroger la base |
| `GET /health/ready` (API, aussi via le frontend) | Sonde de disponibilité : répond 503 tant que PostgreSQL ne répond pas |
| `GET /healthz` (frontend) | Sonde de vie de nginx |
| `GET /metrics` (API uniquement, bloqué par nginx) | Métriques Prometheus : requêtes HTTP par route et statut, latences (histogramme), tickets par statut et priorité, utilisateurs par rôle, connexions, transitions, `opsdesk_database_up` |
| `GET /version` | Version et révision (`APP_VERSION`, `APP_REVISION`, également en étiquettes OCI de l'image) |
| `GET /api/docs` | Documentation interactive de l'API (OpenAPI) |
| Journaux | JSON sur la sortie standard, une ligne par requête (`request_id`, route, statut, durée), lisibles par `docker compose logs` |

## Comportements à connaître

- **Configuration par variables d'environnement.** Chaque secret accepte aussi la forme `*_FILE` (`DB_PASSWORD_FILE`, `JWT_SECRET_FILE`, `ADMIN_PASSWORD_FILE`), lue depuis un fichier : c'est la forme attendue des secrets de Compose et de Kubernetes.
- **L'API attend la base** au démarrage (30 tentatives espacées de 2 secondes), puis crée le schéma et le premier administrateur. L'opération est rejouable sans effet, et un verrou consultatif PostgreSQL évite les conflits quand plusieurs instances démarrent ensemble.
- **Sessions JWT sans état côté serveur** : plusieurs instances peuvent fonctionner avec le même `JWT_SECRET`. Chaque jeton est lié au hachage courant du mot de passe par HMAC : après un changement de mot de passe, les anciens jetons sont rejetés et l'utilisateur doit se reconnecter. `JWT_SECRET` est obligatoire en production.
- **Le frontend résout l'adresse de l'API à chaque requête**, toutes les 10 secondes au plus (`resolver` de nginx). Il démarre même si l'API n'est pas encore là, et suit sa nouvelle adresse quand elle est recréée. L'adresse vient de `BACKEND_URL` (par défaut `http://backend:8000`).
- **En-têtes de sécurité** : politique de sécurité du contenu (CSP) stricte, `X-Frame-Options`, `nosniff`. Images non-root, ports non privilégiés.

## Variables d'environnement de l'API

| Variable | Défaut | Rôle |
| --- | --- | --- |
| `DATABASE_URL` | — | URL complète de la base (prioritaire sur les `DB_*`) |
| `DB_HOST` / `DB_PORT` / `DB_NAME` / `DB_USER` / `DB_PASSWORD` | `localhost` / `5432` / `opsdesk` / `opsdesk` / — | Connexion à PostgreSQL |
| `JWT_SECRET` | aléatoire en développement | Secret de signature des jetons, 32 caractères au minimum |
| `FORWARDED_ALLOW_IPS` | `127.0.0.1` | Seuls les proxys explicitement désignés peuvent transmettre leurs en-têtes à Uvicorn ; vérifier le frontal avant déploiement. Ne pas utiliser `*` |
| `JWT_EXPIRE_MINUTES` | `720` | Durée d'une session |
| `ADMIN_EMAIL` / `ADMIN_PASSWORD` | `admin@opsdesk.local` / — | Premier administrateur, créé si aucun n'existe |
| `SEED_DEMO_DATA` | `true` | Données fictives uniquement en développement ; **obligatoirement `false` en production (sinon démarrage refusé)** |
| `ALLOW_REGISTRATION` | `true` | Inscription libre en développement ; obligatoirement `false` en production |
| `ENVIRONMENT` | `development` (réglages Python) ; `production` (image API) | `production` exige des secrets distincts, non factices, `SEED_DEMO_DATA=false` et `ALLOW_REGISTRATION=false` |
| `LOG_LEVEL` / `LOG_FORMAT` | `INFO` / `json` | Journaux (`json` ou `text`) |
| `DB_POOL_SIZE` | `5` | Taille du pool de connexions |
| `CORS_ORIGINS` | vide | Origines autorisées si le frontend est servi sur un autre domaine |

Le frontend n'a qu'une variable : `BACKEND_URL`.

## Déployer avec Docker Compose sur un serveur

`compose.yaml` est la pile de référence livrée avec l'application : il construit les images et prouve qu'une version démarre. Le futur serveur utilisera une configuration de production distincte, qui **tire** des images approuvées au lieu de les reconstruire. Cette section décrit les contrats applicatifs généraux ; la configuration des hôtes et des secrets réels est réservée à la documentation personnelle.

**Ce que l'application impose**

- **Noms sur le réseau.** Compose inscrit chaque service dans le DNS de son réseau sous son nom. Le frontend cherche l'API sous le nom `backend` (`BACKEND_URL`), et l'API cherche la base sous `DB_HOST` : garder ces noms de service, ou adapter les deux variables.
- **Ordre de démarrage.** `depends_on` avec `condition: service_healthy` fait attendre l'API jusqu'à ce que la base soit prête, et nginx jusqu'à ce que l'API le soit. Sans cet ordre, l'API réessaie la base pendant environ une minute et nginx suit l'API dès qu'elle apparaît. En production, la base disponible ne suffit pas : l'API refuse un schéma absent ou divergent.
- **Migrations de production.** Avant le démarrage de l'API, confirmer l'identité de la base et les secrets, désactiver les données de démonstration et les inscriptions, contrôler la sauvegarde préalable si la base existe, exécuter l'opération Alembic dédiée avec la même image cible et vérifier la révision. Voir [la procédure de migrations](migrations.md). Ne jamais exécuter en parallèle une migration depuis chaque réplica.
- **HTTPS de production.** Le frontend fourni est HTTP sur 8080 ; construire la terminaison TLS conforme à [ADR-04](adr/ADR-04-reseau-tls.md), conserver les sondes internes et routes métier, les certificats et clés hors Git, vérifier la confiance, les en-têtes de proxy et les protections du navigateur. Tester avec des comptes autorisés, pas les identifiants fictifs de `scripts/smoke.py`.
- **Sondes de santé.** Les deux images portent un `HEALTHCHECK`, que Docker applique. Le redéclarer dans le fichier Compose le rend visible et réglable sans reconstruire l'image. L'API a deux sondes : `/health/live` pour dire si le processus vit, `/health/ready` pour dire s'il peut servir. Une sonde Docker qui viserait `/health/ready` marquerait l'API malade à chaque coupure de la base.
- **Secrets.** Les secrets `DB_PASSWORD`, `JWT_SECRET` et `ADMIN_PASSWORD` acceptent la forme `*_FILE`. Les valeurs peuvent être lues à partir de fichiers montés avec des droits stricts dans le conteneur. Les chemins réels, modes d'injection et droits d'exploitation ne sont pas publiés ; ils devront être testés sur la cible.
- **Sans root dans le conteneur.** L'API (10001) et nginx (101) s'exécutent avec un utilisateur non privilégié. L'image PostgreSQL dérivée conserve l'initialisation amont et le passage à l'utilisateur `postgres` pour le serveur. Les trois écoutent sur des ports supérieurs à 1024. `no-new-privileges` empêche un processus d'y regagner des droits ; il a été vérifié le 18 novembre 2026 sur les trois services.

**Ce que Docker impose au serveur**

- **Le démon tourne en root.** Qui peut parler au socket `/var/run/docker.sock` peut lancer un conteneur qui monte `/` : appartenir au groupe `docker` revient à être root. On administre donc par `sudo`, on ne monte jamais ce socket dans un conteneur, et l'API Docker n'écoute pas sur le réseau. Docker sans root (*rootless*) existe ; il est écarté ici, car il complique le réseau, les ports et la supervision ([registre](architecture.md#décisions-retenues)).
- **Pare-feu.** Docker écrit ses propres règles et crée une zone firewalld `docker`, qui accepte le trafic vers ses réseaux. Un port publié peut donc être joignable même s'il n'est pas ouvert dans la zone du serveur. Limiter explicitement les interfaces d'écoute au strict nécessaire et prouver les accès permis et refusés depuis des points de test autorisés.
- **SELinux.** Le démon n'applique SELinux aux conteneurs que si `"selinux-enabled": true` figure dans `/etc/docker/daemon.json` ; `docker info` doit alors afficher `selinux` dans ses options de sécurité. Un dossier du serveur monté dans un conteneur doit porter le bon contexte : l'option `:Z` le réétiquette pour ce seul conteneur. Un volume nommé n'en a pas besoin.
- **Journaux.** Le pilote par défaut, `json-file`, ne fait tourner ses fichiers que si on le lui demande (`max-size`, `max-file`, dans le fichier Compose ou dans `daemon.json`). Lecture : `docker compose logs backend`. Le pilote `journald` est une autre option : les journaux se lisent alors avec `journalctl CONTAINER_NAME=…`.
- **Démarrage au boot.** systemd démarre le service `docker` s'il est activé (`systemctl enable docker`). Docker relance ensuite les conteneurs dont la politique est `unless-stopped`, sauf ceux arrêtés à la main. Aucune unité systemd propre à OpsDesk n'est nécessaire.
- **Mises à jour.** Aucune mise à jour automatique : on choisit le lot de digests approuvé et vérifie la compatibilité des migrations, puis on orchestre la mise à jour et les contrôles avec Compose. `docker compose pull` et `docker compose up -d` seuls ne constituent pas une procédure complète de mise en service. Compose ne recrée que les services dont la définition ou l'image a changé.

## Lancer les essais locaux

Avec Docker Engine et le plugin Compose, depuis la racine du dépôt. Aucun `.env` nécessaire pour la démonstration locale :

```bash
docker compose up -d --build
```

```bash
docker compose ps
```

Les trois services doivent afficher `healthy`. Pour un test de bout en bout de l'API à travers nginx (il utilise les comptes de démonstration) :

```bash
python3 scripts/smoke.py http://127.0.0.1:8080
```

Résultat attendu : une ligne `OK` par contrôle, puis `ALL GOOD`.

## Développer sans conteneur

API, avec SQLite pour aller vite :

```bash
cd backend && python -m venv .venv && .venv/bin/pip install -r requirements-dev.txt
```

```bash
DATABASE_URL=sqlite:///./dev.db .venv/bin/uvicorn app.main:app --reload --port 8000
```

Interface (le serveur Vite relaie `/api` vers le port 8000) :

```bash
cd frontend && npm ci && npm run dev
```

## Tester

```bash
cd backend && .venv/bin/pytest -q && .venv/bin/ruff check app tests
```

```bash
cd frontend && npm run typecheck && npm run build
```

L'outil Ruff de développement est fixé à **0.17.6** dans
`backend/requirements-dev.txt` : cette version a été observée lors de
la [qualification du socle sur runner Ubuntu](https://github.com/mathiasseguincadiche/OpsDesk/actions/runs/44645263160).
Cela stabilise l'outil de lint mais **ne constitue pas un verrou complet
des dépendances transitive Python**. Le frontend utilise `npm ci` pour
respecter son `package-lock.json`.

Les tests de l'API tournent sur SQLite par défaut, et sur un vrai PostgreSQL si `TEST_DATABASE_URL` est défini (par exemple `postgresql://utilisateur:motdepasse@hôte:5432/base_de_test`). C'est le mode à utiliser en CI : certains défauts n'apparaissent que sur PostgreSQL.

## Organisation du dépôt

```text
backend/       API FastAPI (app/), tests (tests/), Dockerfile
frontend/      Interface React (src/), configuration nginx, Dockerfile
scripts/       smoke.py : test de bout en bout d'un déploiement
compose.yaml   Pile de référence : construit les images et démarre la pile
docs/          Architecture, contrat applicatif, référence et exploitation technique
legacy/        Version 1 (Flask), ses preuves et ses schémas, conservés pour référence
```
