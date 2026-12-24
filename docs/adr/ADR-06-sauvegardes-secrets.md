# ADR-06 — Secrets protégés, sauvegardes externes et restauration

**Statut : validé en conception (Architecture V3).**

## Décision
Les secrets sont gérés hors du code public avec chiffrement et droits restreints. Les données applicatives sont sauvegardées automatiquement, transmises à un point de réception à privilèges réduits et recopiées vers un support externe chiffré indépendant.

## Justification
Le chiffrement, le cloisonnement des identités de transfert et l'indépendance des copies réduisent l'impact d'une panne ou d'une compromission de la machine applicative.

Protéger aussi le state Terraform, les identités de récupération et la CA interne. Une sauvegarde restaurable précède tout changement risqué.

## Vérification prévue
Tester la restauration dans une base vide et séparée, sans écraser la base principale ni celle de la copie d'essai existante ; ne basculer une API qu'après contrôle du ticket témoin et possibilité d'abandon. Vérifier les refus d'opérations non autorisées et mesurer RPO/RTO. Vérifier également l'accès au support Borg indépendant et aux moyens de déchiffrement/récupération, l'intégrité de la sauvegarde du state et la disponibilité de la CA et des configurations requises. Une lecture ou extraction de contrôle n'est pas une preuve de reconstruction complète de l'hôte.

**Périmètre public :** les identités de transfert, commandes forcées, chemins, rétentions exactes, horaires, clés et procédures de reprise restent privés.
