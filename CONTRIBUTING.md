# Contribuer

`main` représente les versions validées ; `develop` rassemble les travaux du
prochain MVP. Partir de `develop` pour `feature/*`, `fix/*` et `docs/*`.
Préparer `release/*` depuis `develop`, puis intégrer dans `main` et `develop`.
Les `hotfix/*` partent de `main` et reviennent dans les deux branches.
Ne pas créer de branches vides pour chaque préfixe.

Commits : Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`, `ci:`).
Exemple : `chore: initialize ATLAS IT LAB scaffold`.

Avant une PR : `make check-strict`, inspection du diff et des fichiers ignorés,
contrôle des secrets et mise à jour de la recette. Utiliser le modèle de PR.
Les protections et validations GitHub sont à décider séparément ; aucune
protection n’est supposée active. Aucun push sans validation explicite.

Ne jamais commiter d’identifiants, inventaire réel, clé, document privé,
sauvegarde ou preuve brute. `.gitignore` ne protège pas un fichier déjà suivi.
Une détection de secrets ne garantit pas leur absence : relire chaque fichier.
