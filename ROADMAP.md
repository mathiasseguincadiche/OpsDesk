# Feuille de route technique — OpsDesk Architecture V3

**Conception validée le 25 novembre 2026 ; séquencement clarifié le 23 décembre 2026 ; infrastructure non réalisée et non vérifiée.** Application V2 inchangée ; preuves dans [STATUS](STATUS.md).

| Phase | Livraison attendue | Contrôle de passage |
| --- | --- | --- |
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

Chaque phase d’infrastructure est prévue, non vérifiée. Le parcours utilise exclusivement Fedora et les trois VM prévues. srv-admin sert aux fondamentaux avant sa prise en charge par Terraform ; ne pas la dupliquer ni supprimer le réseau partagé. Pour la reconstruction, privilégier srv-k3s après contrôle des dépendances, du plan et des sauvegardes. Une sauvegarde initiale et un test de restauration précèdent toute modification risquée, sans attendre la phase 9. La première installation de la phase 4 peut construire localement les images et consigner leurs identifiants ; elle n'attend pas le registre. À partir de la phase 5, les trois images qualifiées sont publiées par digest ; les versions suivantes sont testées sur K3s avant promotion manuelle depuis Fedora. Ne pas promouvoir en phase 5 avant la recette de la phase 6. Les phases 0 à 10 constituent l’ordre de réalisation de référence ; les exercices Notion suivent leurs dépendances (08 avant 07, 09 après 07, 11 avant 10). La CI actuelle qualifie le socle, sans publication ni déploiement. Aucun runner permanent lié au dépôt public sur Fedora. Les exercices, installations, corrigés et preuves personnelles restent dans Notion. Les solutions sont construites progressivement par l’apprenant.

[Plan V3](docs/architecture-v3-deploiement.md) · [ADR](docs/adr/README.md) · [Flux](docs/architecture-v3-flux.md) · [État](STATUS.md)
