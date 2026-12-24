# Documentation technique d'OpsDesk

Le présent dossier documente le **produit** : son contrat, son architecture, sa mise en route, son exploitation, sa sécurité et les preuves associées. Cette documentation professionnelle forme le portfolio technique. Le [wiki Notion OpsDesk](https://app.notion.com/p/3fc65721fa1881ad8325c8c4619c7223) est le référentiel privé d'apprentissage, de compréhension et de transmission : cours, exercices, corrigés, évaluations, notes et preuves brutes. Il ne constitue pas la documentation publique du dépôt.

## Comprendre le produit

- [Contrat applicatif](contrat-applicatif.md) — besoins métier, utilisateurs, API, stockage et critères de réception.
- [Architecture applicative](architecture.md) — composants, architecture antérieure et fonctionnement du produit.
- [Présentation du projet InfraOps — six étapes V3](presentation-projet-infraops-v3.md) — synthèse publique des objectifs de construction, livraison et exploitation.
- [Architecture V3 : sept ADR](adr/README.md) — décisions validées de la nouvelle cible Fedora/KVM/Rocky.
- [Architecture V3 : principes des flux](architecture-v3-flux.md) — échanges entre les services, accès prévus et refus attendus.
- [Architecture V3 : déploiement 0 à 10](architecture-v3-deploiement.md) — prérequis, étapes et quatre épreuves de validation.
- [Schémas techniques](diagrams/README.md) — présentation, flux, frontières et sources Draw.io.
- [Provenance](provenance.md) — origine du socle, contributions et limites.

## Installer et exploiter

- [Démarrage local](demarrage.md) — prérequis, commandes de lancement, vérifications et arrêt.
- [Migrations PostgreSQL](migrations.md) — versionner et qualifier le schéma avant exploitation.
- [Référence technique](reference-technique.md) — variables, ports, sondes, métriques et tests.
- [Exploitation courante](exploitation-day2.md) — contrôles, maintenance et diagnostic.
- [Reprise](reprise.md) — sauvegarde, diagnostic et restauration des tickets.
- [Sécurité](securite.md) — protections existantes, risques et exigences de déploiement.

## Qualifier et faire évoluer

- [CI applicative](ci-applicative.md) — tests API, build frontend et smoke sur runners jetables.
- [État réel](../STATUS.md) — avancement, contrôles effectués et limites.
- [Preuves techniques](preuves.md) — comment interpréter les rapports et reproduire les contrôles.
- [Feuille de route technique](../ROADMAP.md) — recette personnelle locale, jalons d'infrastructure et prolongement Microsoft Azure prévu.
- [Journal des changements](../CHANGELOG.md) — historique des évolutions.
- [Contribuer](../CONTRIBUTING.md) — changements, tests, sécurité et pull requests.
- [Politique de sécurité](../SECURITY.md) — signalement et périmètre d'utilisation.

Les [sources historiques v1](../legacy/) restent accessibles avec leurs preuves. Aucun résultat v1 ne valide automatiquement la version actuelle ou le laboratoire futur.
