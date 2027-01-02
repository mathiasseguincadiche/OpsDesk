# OpsDesk

**Projet InfraOps pour apprendre à provisionner, déployer et exploiter une application de tickets IT.**

**[Voir le parcours](#le-projet-en-30-secondes)** · **[Comprendre l’architecture](#architecture)** · **[Essayer l’application](#démarrage-rapide)** · **[Vérifier l’avancement](STATUS.md)** · **[Consulter la documentation](#documentation)**

## Ma réalisation personnelle

**Objectif :** construire et exploiter moi-même l'infrastructure de ce service. **État au 2 janvier 2027 : en préparation, aucune preuve personnelle à ce jour.** L'application et sa CI de qualification sont fournies : leurs résultats ne sont pas les miens.

| Jalon | Contenu | Preuves |
| --- | --- | --- |
| 1 · Construire | Linux, Terraform, Ansible, Docker Compose en HTTPS | À venir |
| 2 · Livrer | CI/CD, images par digest, copie d'essai K3s | À venir |
| 3 · Exploiter | Supervision, sauvegarde et restauration, maintenance, incidents | À venir |

L'architecture active est la **V3**. Les documents V2 et le dossier `legacy/` (V1) sont des archives.

## Le projet en 30 secondes

OpsDesk fournit un service de tickets composé d’un frontend React/nginx, d’une API FastAPI et d’une base PostgreSQL. Il sert de support à un parcours d’ingénierie DevOps qui va du provisionnement Linux à la restauration des données.

| En place | À réaliser |
| --- | --- |
| Pile applicative conteneurisée et qualifiée sur runner Ubuntu. La validation du 22 novembre 2026 couvre les tests, la compilation et le parcours HTTP. | Recette personnelle sur le poste, laboratoire Fedora/Rocky, déploiement automatisé, livraison des images, supervision et reprise ; puis transposition ciblée sur Microsoft Azure. |

[![Parcours InfraOps OpsDesk V3 en six étapes](docs/images/opsdesk-presentation-v3.svg)](docs/presentation-projet-infraops-v3.md)

[Lire la présentation des six étapes](docs/presentation-projet-infraops-v3.md) · [Suivre la feuille de route](ROADMAP.md)

### Le défi d'infrastructure

Rendre le service reproductible, observable et restaurable. Chaque jalon associe un besoin, un choix technique et un contrôle à réaliser.

[Voir les cinq preuves attendues du laboratoire](ROADMAP.md#jalon-de-démonstration-infraops) · [Consulter les résultats vérifiés](STATUS.md)

## Mon rôle dans ce projet

OpsDesk est mon projet personnel de professionnalisation en ingénierie DevOps, spécialisé dans l’automatisation des infrastructures. Après quatre années en exploitation informatique, je souhaite mettre en pratique le provisionnement, la configuration, la livraison et l’exploitation d’un service. Je définis les objectifs et pilote le projet. Le socle applicatif, développé avec l’aide d’outils d’IA, sert de support ; la conception de la cible est validée et je construirai, qualifierai et documenterai personnellement son infrastructure. Les résultats effectivement obtenus seront distingués de ce qui reste à réaliser. [Provenance des travaux](docs/provenance.md) · [Preuves et limites](STATUS.md)

## Architecture

L’architecture d’infrastructure V3, validée en conception le 25 novembre 2026, est corrigée le 26 novembre : pilotage Fedora, administration srv-admin et supervision Kubernetes. Fedora pilote Terraform et Ansible : trois VM Rocky seront provisionnées, amorcées par cloud-init puis configurées par SSH. `srv-app` héberge le service Compose, `srv-admin` l’administration, le diagnostic et les tests k6 ; `srv-k3s` la copie d’essai et la supervision Kubernetes. L’application reste en version 2. Fedora et ces trois VM constituent l’intégralité du **laboratoire local** d’apprentissage. Après sa qualification personnelle, une transposition ciblée et temporaire sur Microsoft Azure est prévue ; elle ne change pas cette architecture locale.

<a href="docs/diagrams/architecture-globale-v3.svg"><img alt="Vue globale OpsDesk V3 avec l’hôte Fedora, trois VM Rocky, l’entrée HTTPS, les services internes, la supervision et les sauvegardes hors VM" src="docs/diagrams/architecture-globale-v3.svg"></a>

[Ouvrir le schéma](docs/diagrams/architecture-globale-v3.svg) · [Sept ADR](docs/adr/README.md) · [Principes des flux](docs/architecture-v3-flux.md) · [Plan de déploiement](docs/architecture-v3-deploiement.md)

### Pourquoi ces choix

- **Docker Compose** décrit la pile du service principal. Nginx expose HTTPS sur le port 443 et relaie `/api` vers FastAPI. L’API et PostgreSQL communiquent sur le réseau interne.
- **K3s** héberge la supervision et sert aux essais sur une copie isolée, où l’on peut tester de nouvelles versions et la charge, en bornant les ressources et en vérifiant l’absence d’impact sur le service principal.
- **Prometheus et Grafana sous K3s, et Borg** couvrent la supervision et la sauvegarde hors VM. La validation sur le laboratoire reste à réaliser.

[Architecture et choix techniques](docs/architecture.md) · [Contrat applicatif](docs/contrat-applicatif.md)

## Aperçu de l'application

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/apercu-sombre.png">
  <img alt="Tableau de bord d'OpsDesk : tickets actifs, activité des 14 derniers jours, répartition par statut et tickets à traiter en priorité" src="docs/images/apercu-clair.png">
</picture>

<sub>Tableau de bord de la version 2.0.0 en local, capturé le 18 novembre 2026 avec des données fictives.</sub>

## Ce que fait l'application

Le collaborateur ouvre et suit ses tickets. Le support les prend en charge et les résout. L’administrateur gère aussi les comptes. Les tickets passent d’ouvert à en cours, à résolu, puis à clôturé, avec réouverture possible. L’interface propose un suivi des échanges, un historique, des filtres et un tableau de bord.

## Démarrage rapide

Installez Git et Docker avec le plugin Compose, puis lancez ces commandes.

```bash
git clone https://github.com/mathiasseguincadiche/OpsDesk.git
cd OpsDesk
docker compose up -d --build
```

Ouvrez [http://localhost:8080](http://localhost:8080) et choisissez un compte de démonstration. Un clone neuf démarre avec les réglages par défaut. La pile locale utilise des données fictives et n’expose ses ports que sur votre poste. Exécutez `docker compose down` pour l’arrêter en conservant les tickets.

La première recette personnelle sur le poste (parcours ticket, sondes, journaux et persistance après redémarrage) précède la construction du laboratoire. Le succès du runner ne remplace pas cette vérification.

[Guide de démarrage](docs/demarrage.md) · [Déploiement sur serveur](docs/reference-technique.md#déployer-avec-docker-compose-sur-un-serveur)

## Ce que montre ce projet

| Périmètre | État et preuves |
| --- | --- |
| Conteneurisation du socle | Images multi-étapes, exécution non-root et sondes dans les [Dockerfiles backend](backend/Dockerfile) et [frontend](frontend/Dockerfile) ainsi que dans [Compose](compose.yaml). |
| Qualification applicative | 30 tests SQLite, 30 tests PostgreSQL, build frontend et contrôle HTTP Compose sur runner. [CI applicative](docs/ci-applicative.md) |
| Exploitation applicative | Sondes, métriques Prometheus et journaux JSON. La reprise des conteneurs et la persistance ont été testées sur runner. [Points d’accès](docs/reference-technique.md#points-daccès-pour-lexploitation) · [Preuves](docs/preuves.md) |
| Infrastructure personnelle | Provisionnement Terraform/Ansible, livraison GHCR par digest, exploitation Rocky, K3s, supervision et restauration à réaliser et à prouver sur le laboratoire. [État daté](STATUS.md) |
| Microsoft Azure | Prolongement prévu après qualification locale : IaC, configuration, livraison d’un lot qualifié, contrôle et nettoyage sur une cible temporaire isolée. Aucun déploiement Azure réalisé. [Feuille de route](ROADMAP.md) |

## Documentation

| Pour… | Lire |
| --- | --- |
| Explorer toutes les références | [Index de la documentation](docs/README.md) |
| Exploiter, configurer et restaurer | [Référence technique](docs/reference-technique.md) · [Exploitation](docs/exploitation-day2.md) · [Reprise](docs/reprise.md) |
| Examiner la sécurité et les résultats | [Sécurité](docs/securite.md) · [Preuves](docs/preuves.md) |
| Consulter la version 1 | [Archives de la V1](legacy/) |

Ce dépôt est le portfolio technique : architecture, décisions, code, documentation de reprise et preuves publiables. Le wiki Notion privé est le référentiel d’apprentissage, de compréhension et de transmission (cours, exercices, essais, corrigés, notes et preuves brutes) ; la table d’adressage complète et la matrice de flux détaillée y restent réservées.

## Contribuer ou reprendre le projet

Consultez le [guide de contribution](CONTRIBUTING.md), la [politique de sécurité](SECURITY.md) et le [journal des changements](CHANGELOG.md). Pour proposer une correction, ouvrez une pull request depuis une branche dédiée et joignez les contrôles exécutés. Pour signaler un problème, indiquez la version et les étapes de reproduction, sans secret ni donnée personnelle.

## Licence et provenance

Code sous licence [MIT](LICENSE). Les composants tiers conservent leurs propres licences. [Provenance et attribution](docs/provenance.md)
