# Rôle common — contrat préparatoire

Socle Debian minimal : outils de diagnostic, fuseau horaire, sans GUI.

Variables par défaut : `common_packages, common_timezone` (voir `defaults/main.yml`).
Les variables communes sont chargées par `playbooks/lab.yml` ; les budgets
sont propres aux inventaires `light` et `full`.

Précautions : Vérifier la distribution, les ressources et la politique de mises à jour.

Recette future et retour arrière : Contrôler les paquets et l’heure ; documenter les paquets ajoutés pour le retour arrière.

Les tâches et handlers restent vides. Aucun paquet installé, aucun service
configuré : ces variables expriment des intentions, sans effet opérationnel.
