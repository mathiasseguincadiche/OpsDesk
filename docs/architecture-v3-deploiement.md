# OpsDesk — Architecture V3 : plan public de réalisation

**Conception validée le 25 novembre 2026 ; laboratoire non qualifié.** Remplace le [plan V2 historique](architecture-v2-deploiement.md).

L'ordre des phases 0 à 10 et les contrôles de passage sont tenus dans la [feuille de route technique](../ROADMAP.md), source de vérité pour le séquencement. Le présent plan précise les contrats et épreuves de réalisation, sans dupliquer ce tableau.

## Chaîne de contrôle

Préparer Fedora → Terraform init/validate/plan → revue → apply approuvé → cloud-init minimal et SSH prêt → outputs non sensibles filtrés et inventaire généré hors Git → Ansible (syntaxe, cibles, configuration, vérification) → déploiement et preuves. Les deux outils restent rejouables séparément, sans provisioner local-exec obligatoire. State, plans, clés et inventaire réel privés. Vérifier les clés hôtes SSH par une source de confiance.

## Contrats de passage du service à la livraison

- Phase 4 : déployer le principal en mode production, sans comptes fictifs ni inscription libre. Identifier les trois images initiales, vérifier les secrets et la base cible, appliquer et contrôler les [migrations](migrations.md) avant l'API, puis vérifier le parcours métier, HTTPS et les flux refusés. Une première sauvegarde restaurable précède les interventions risquées.
- Phase 5 : tester, scanner et publier les mêmes artefacts, sans reconstruire après qualification. Associer commit, versions et trois digests ; ne pas promouvoir automatiquement. Voir [ADR-02](adr/ADR-02-ci-ghcr-digests.md).
- Phase 6 : monter la copie d'essai à partir de ces digests et de données fictives distinctes. Vérifier la révision du schéma, les sondes, les limites de ressources, l'isolation réseau, l'usage exclusif du stockage PostgreSQL et la recette HTTPS. Après recette, une promotion manuelle du lot approuvé sur le principal est possible ; conserver un retour arrière compatible avec le schéma.
- Phases 7 à 9 : contrôler la collecte et l'alerte sur les cibles attendues, borner la charge d'essai, puis qualifier la sauvegarde externe et la restauration avant la maintenance. La restauration n'écrase aucun environnement en service, pas même la copie d'essai.
- Contrôler les réalisations et l'autonomie dans le wiki personnel ; ne publier que les résultats techniques réellement vérifiés et assainis.

## Conditions de passage

La recette personnelle de Compose sur le poste (ticket, sondes, journaux et persistance) précède les phases 0 à 10. Le laboratoire local lui-même sert à apprendre : aucune quatrième VM locale n’est prévue. La première VM, srv-admin, est créée manuellement pour comprendre KVM, le réseau et SSH ; avant d’y installer les outils d’administration, inventorier ses ressources puis choisir une reprise Terraform supportée ou une recréation contrôlée de cette même VM, sans doublon ni suppression du réseau partagé. Préférer une recréation à ce stade si la reprise est incertaine. Pour l’exercice de reconstruction, privilégier srv-k3s : plan ciblé relu, données d’essai identifiées, sauvegardes et procédure de reprise vérifiées, arrêt annoncé dans le laboratoire. Ne pas toucher aux autres VM, au réseau partagé ni au principal. Les opérations destructives nécessitent une décision explicite. Sauvegarde restaurable avant tout changement risqué ; distinguer rollback d’image et compatibilité des migrations. Limiter k6 et arrêter si l’hôte ou le principal se dégrade.

Quatre épreuves : configuration idempotente ; reconstruction contrôlée de srv-k3s (ou d’une autre VM existante si justifiée) ; restauration indépendante avec ticket témoin et RPO/RTO ; supervision, notifications et charge isolée. L’autonomie exige un cas inédit et un contrôle séparé.

Un prolongement distinct, Microsoft Azure, est prévu après qualification du socle local ; sa cible temporaire et ses contrôles sont décrits dans la [feuille de route](../ROADMAP.md). Il n'est pas une modification de la topologie V3 et n'a pas été réalisé.

[ADR](adr/README.md) · [Flux](architecture-v3-flux.md) · [État](../STATUS.md)
