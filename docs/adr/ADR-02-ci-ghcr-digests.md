# ADR-02 — Livraison traçable par images référencées par digest

**Statut : validé en conception (Architecture V3).** Le déploiement complet reste à réaliser.

## Décision
La future chaîne CI construit une seule fois les trois images d'une version, les teste en tant qu'artefacts conteneurisés, les scanne et publie ces mêmes artefacts dans un registre privé. Enregistrer le lien entre commit, identifiants locaux, référence du registre et digests de manifeste publiés ; vérifier les références effectivement consommées dans chaque environnement. Une image reconstruite doit être qualifiée à nouveau. Le digest identifie un contenu ; il ne constitue pas une signature cryptographique.

## Justification
Les digests apportent une meilleure traçabilité des mises en service et facilitent le retour arrière contrôlé.

## Sécurité
Les consommateurs utilisent des permissions minimales, les identifiants ne sont jamais commis et aucune connexion entrante depuis la CI n'est requise dans le laboratoire privé.

La CI publique ne pilote pas directement Fedora. Après l'installation initiale avec images locales identifiées, la livraison publie un lot cohérent de trois digests ; le déploiement et la promotion manuels restent pilotés depuis Fedora après validation de la copie d’essai. Conserver le lot précédent et vérifier sa compatibilité avec les migrations. Avant d'activer la publication, protéger main par pull request et contrôles requis réellement remontés pour toutes les PR concernées (les filtres de chemins actuels ne doivent pas bloquer les PR sans job) ; ne pas exiger une approbation impossible dans un dépôt mono-mainteneur. Réserver les droits de publication aux jobs de confiance, épingler les actions de publication à des révisions revues, verrouiller les dépendances et préserver les secrets hors Git. La CI actuelle ne publie rien et ne prouve pas encore cette chaîne de bout en bout.

## Vérification prévue
Contrôler l'identité des images, les preuves CI, l'installation d'une version précise et le retour arrière.

**Périmètre public :** la distribution des identifiants et les procédures d'accès au registre restent personnelles.
