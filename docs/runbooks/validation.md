# Validation statique

Depuis la racine : `make check`. Aucun paquet n’est installé automatiquement.
Les contrôles Ansible utilisent uniquement `--syntax-check`, jamais une exécution
ni même un déploiement en mode check. L’inventaire contient une adresse fictive.

`make check-strict` échoue si un outil est absent. En CI, le contrôle des secrets
est réalisé dans un job distinct sur l’historique complet avec sortie expurgée.
En local, Gitleaks inspecte les fichiers de travail lorsqu’il est disponible.
Ne pas confondre syntaxe valide, absence de secrets et service fonctionnel.
