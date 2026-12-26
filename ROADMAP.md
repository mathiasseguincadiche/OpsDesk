# Feuille de route technique — OpsDesk Architecture V3

**Conception validée le 25 novembre 2026 ; séquencement clarifié le 23 décembre 2026 ; infrastructure non réalisée et non vérifiée.** Application V2 inchangée ; preuves dans [STATUS](STATUS.md).

| Phase | Livraison attendue | Contrôle de passage |
| --- | --- | --- |
| Prérequis — recette sur le poste | Démarrer le socle Compose de démonstration et comprendre ses flux, sans VM | Version identifiée, sondes, ticket fictif, journaux, persistance après arrêt/redémarrage sans suppression de volume ; preuve personnelle |
| 0 — Fedora | Préparer KVM/libvirt, Git, outils et stockage | Versions, accès libvirt, capacité |
| 1 — Fondamentaux | Première installation manuelle de srv-admin, réseau, SSH | Diagnostic, inventaire et compréhension des ressources |
| 2 — Provisionnement | Terraform : reprise ou recréation contrôlée de srv-admin avant les services, puis srv-app et srv-k3s ; cloud-init, outputs filtrés | Plan relu, apply, absence de dérive, SSH |
| 3 — Configuration | Ansible depuis Fedora, durcissement et rôles | Refus/accès, SELinux, second passage changed=0 |
| 4 — Service | Compose serveur HTTPS, migrations contrôlées, persistance ; installation initiale avec images identifiées | Révision du schéma, parcours métier, TLS, isolation API/DB, première sauvegarde restaurable |
| 5 — Livraison | CI, GHCR privé, images qualifiées par digest | Identité des trois artefacts testés, scannés et publiés ; aucune mise en service automatique |
| 6 — Copie d’essai Kubernetes | K3s, copie d’essai avec données distinctes, première promotion contrôlée | Migration dédiée, sondes, stockage, limites de ressources, accès autorisés/refusés, TLS, rollback compatible |
| 7 — Observabilité | Prometheus/Grafana sous K3s après disponibilité de la copie d’essai | Collecte restreinte, deux e-mails reçus, indépendance du service principal vérifiée |
| 8 — Performance | k6 borné depuis srv-admin vers srv-k3s | p95, débit, erreurs, ressources, arrêt |
| 9 — Exploitation | Borg et restauration, puis maintenance et retour arrière | Restauration dans une base neuve isolée, RPO/RTO et contrôles après maintenance |
| 10 — Autonomie | Reconstruction contrôlée d’une VM existante et incident inédit | Preuves datées, justification et contrôle séparé |

Chaque phase d’infrastructure est prévue, non vérifiée. Les phases 0 à 10 utilisent exclusivement Fedora et les trois VM prévues, après la recette personnelle locale. srv-admin sert aux fondamentaux avant sa prise en charge par Terraform ; ne pas la dupliquer ni supprimer le réseau partagé. Pour la reconstruction, privilégier srv-k3s après contrôle des dépendances, du plan et des sauvegardes. Une sauvegarde initiale et un test de restauration précèdent toute modification risquée, sans attendre la phase 9. La première installation de la phase 4 peut construire localement les images et consigner leurs identifiants ; elle n'attend pas le registre. À partir de la phase 5, les trois images qualifiées sont publiées par digest ; les versions suivantes sont testées sur K3s avant promotion manuelle depuis Fedora. Ne pas promouvoir en phase 5 avant la recette de la phase 6. Les phases 0 à 10 constituent l’ordre de réalisation de référence ; les exercices Notion suivent leurs dépendances (08 avant 07, 09 après 07, 11 avant 10). La CI actuelle qualifie le socle, sans publication ni déploiement. Aucun runner permanent lié au dépôt public sur Fedora. Les cours, exercices, corrigés, procédures détaillées d'apprentissage et preuves brutes restent dans Notion, référentiel pédagogique de compréhension et de transmission. Le dépôt présente le code personnel réellement validé, les décisions et les preuves expurgées publiables. Les solutions sont construites progressivement par l’apprenant.

## Jalon de démonstration InfraOps

**Prévu, à vérifier sur le poste et les VM.** Le jalon professionnel OpsDesk v1.0 désigne un ensemble de preuves personnelles. Les versions de l’application et de l’architecture gardent leur propre numérotation. Les résultats datés restent dans [STATUS.md](STATUS.md).

| Question | Preuve à produire |
| --- | --- |
| Les données survivent-elles à un redémarrage ? | Ticket fictif créé et relu via l’API après redémarrage local avec volumes conservés. |
| Peut-on reconstruire une machine ? | Plan Terraform relu, reconstruction contrôlée d’une VM, état Ansible au second passage et contrôle indépendant du service. Justifier tout changement inattendu. |
| Quelle version peut-on rétablir ? | Relier le commit, les contrôles Trivy et les trois digests à la copie testée, à la promotion autorisée et à un retour arrière compatible avec le schéma. |
| Une panne est-elle détectée et comprise ? | Du signal à la notification reçue, puis diagnostic d’un incident inédit, hypothèse écartée et vérification du rétablissement. |
| Que récupère-t-on réellement ? | Restaurer une archive Borg chiffrée hors VM dans une base isolée. Comparer les données et mesurer le délai et la perte observés. |

### Dépendances et limites

Le service principal fonctionne sous Compose. La copie K3s reste nécessaire à la qualification avant promotion et le cluster héberge la supervision. Cette dépendance évite de maintenir deux chaînes de validation. Si le cluster est indisponible, suspendre les promotions et vérifier directement le principal depuis Fedora. Une absence d’alerte ne prouve alors rien sur son état.

Le test k6 reste prévu en phase 8 pour caractériser la copie. Il ne remplace aucun contrôle de reprise. Le prolongement Azure et la publication de mesures de performance ne conditionnent pas cette démonstration. Ne revendiquer que les capacités effectivement vérifiées.

Pour chaque choix important, documenter au moment de l’essai la contrainte, l’alternative envisagée, le motif de la décision, la mesure obtenue et la limite qui ferait revoir ce choix. Lier une preuve expurgée et reproductible. Distinguer une hypothèse de conception d’un résultat observé.

## Prolongement — Microsoft Azure (prévu, non vérifié)

Après les 13 exercices et les cinq évaluations du laboratoire local, transposer OpsDesk sur **un seul fournisseur, Microsoft Azure**, avec une cible Linux temporaire isolée et un périmètre volontairement minimal. Prévoir un groupe de ressources dédié, réseau virtuel/sous-réseau et filtrage, une VM Linux et son stockage, accès d’administration contrôlé depuis Fedora. Région, taille, système, accès et coûts sont à justifier au lancement ; aucune ressource facturable avant accord explicite. Ce prolongement ne modifie ni les trois VM locales, ni les six étapes de la présentation V3 ; il n'est pas un préalable à la candidature.

| Jalon | Contrôles de passage |
| --- | --- |
| Concevoir et provisionner | Plafond de dépense et durée acceptés, budget/alertes, droits minimaux, plan AzureRM revu et état séparé/protégé, cible isolée, accès vérifiés, second plan contrôlé |
| Configurer et livrer | Rôles Ansible adaptés et rejoués, même lot de trois digests qualifiés, migrations dédiées, accès au service non public, ticket fictif et persistance, restauration distincte |
| Clôturer et capitaliser | Destruction ciblée après confirmation, inventaire de ressources résiduelles et coût final, preuves expurgées et explication des différences local/Cloud |

Une alerte de budget ne constitue pas un plafond bloquant ; les ressources résiduelles peuvent rester facturables. Aucune souscription, coût, réalisation Azure ou réussite n'est affirmé. Ne pas exposer l'application à Internet. Les consignes détaillées sont réservées au wiki pédagogique ; seules les réalisations vérifiées rejoignent le portfolio.

[Plan V3](docs/architecture-v3-deploiement.md) · [ADR](docs/adr/README.md) · [Flux](docs/architecture-v3-flux.md) · [État](STATUS.md)
