# ADR-04 — Réseau privé, HTTPS et isolation des services

**Statut : validé en conception (Architecture V3).**

## Décision
Les machines du laboratoire appartiennent à un réseau privé. Les accès utilisateur au service cible passent par HTTPS ; les interfaces de données et d'administration ne sont pas exposées directement. Les accès de supervision sont limités aux consommateurs attendus. La configuration nginx fournie écoute HTTP sur 8080 : elle ne termine pas TLS. Pour le principal, la cible prévoit nginx comme frontal HTTPS sur le port serveur 443 ; définir et tester la configuration de production (écoute interne non privilégiée, montage en lecture seule du certificat et de la clé avec droits adaptés, ou frontal TLS distinct si justifié). Pour la copie K3s, l'Ingress termine TLS. Préserver la sonde interne et le blocage de `/metrics` au frontal utilisateur. La configuration exacte reste à construire ; la pile de démonstration demeure HTTP local.

## Justification
La séparation des frontières réseau réduit la surface d'exposition. TLS protège le trafic utilisateur tandis que les contrôles réseau limitent les mouvements latéraux.

## Vérification prévue
Tests d'accès positifs et négatifs, vérification de la chaîne de confiance et du nom du certificat (sans désactiver la validation), du routage, des résolutions internes et des règles de filtrage. Vérifier les en-têtes transférés par les seuls proxys contrôlés, le schéma HTTPS vu par le service, la session Secure/HttpOnly, le CSRF et la déconnexion ; aucun accès direct non autorisé à l'API ni à PostgreSQL. Vérifier les sondes depuis leurs consommateurs attendus.

**Périmètre public :** adressage, plans de ports, origines autorisées, noms DNS et règles détaillées figurent uniquement dans la documentation personnelle.
