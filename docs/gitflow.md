# Gitflow ATLAS IT LAB

Le dépôt local est la référence unique. Le dossier Pré-MSc contient un lien vers
ce checkout ; ne pas créer un deuxième dépôt. Remote : jpperrin25/ATLAS-IT-LAB.
Aucune VM, clé, preuve brute, cache, ZIP de disques ou configuration locale privée
ne doit être suivie.

| Branche | Rôle |
|---|---|
| main | Versions validées et présentables, stable |
| develop | Intégration de la prochaine version |
| feature/mission-02-architecture | Point de contrôle historique du premier audit |
| feature/mission-02-v2-iac | Provisioning, bootstrap, Ansible, gateway V3, tests et docs |
| feature/mission-03-recipe | À créer quand les clones seront opérationnels |
| release/v1.0.0 | À créer uniquement après recette complète de develop |
| fix/* / hotfix/* | Correction ciblée ; hotfix depuis main |

Ne pas créer de branche vide de principe. Commit conventionnel et test strict à
chaque jalon. Le travail de cette mission reste sur la branche feature existante.

```bash
git status --short --branch
git log --oneline --graph --all -12
make check-strict
# Publication initiale uniquement après validation :
git push -u origin main
git push -u origin develop
git push -u origin feature/mission-02-v2-iac
```

Ouvrir ensuite une PR feature → develop et contrôler CI. Pas de fusion directe
en main. Au prochain jalon, préparer la branche mission-03 depuis develop
après intégration, documenter diagnostic/réparation réelle et anonymiser les
preuves. Une release v1.0.0 et son ZIP source seront publiés seulement lorsque
la recette réelle aura été validée. Le code peut être partagé en version de
travail clairement identifiée ; aucune prétention de production éprouvée.
