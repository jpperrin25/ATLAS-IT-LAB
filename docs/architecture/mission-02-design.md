# Mission 02 — Choix techniques

La demande utilisateur fixe le périmètre : architecture et préparation, sans
VM nouvelle ni déploiement. Livraison MVP visée le 3 janvier 2027.

Approche retenue : prolonger le socle existant sur une branche feature,
conserver les neuf rôles historiques et l’ancien inventaire, ajouter deux
inventaires explicites et six contrats de rôles avec variables sans tâche.
La configuration Ansible par défaut reste fictive pour éviter une cible réelle
implicite. Un playbook de préparation distinct charge les variables communes.

Le mode léger utilise une seule VM Debian et l’Ubuntu existant comme client
manuel ; le mode complet ajoute une VM cliente Debian. Avec la mémoire
actuellement disponible, ne démarrer aucun profil avant optimisation manuelle.
Les seuils proposés et les ressources sont des budgets à mesurer en mission 03.

Les anciennes VM restent intactes. L’audit brut demeure dans `private/`, ignoré
par Git. Une copie complète à froid avec ses dépendances et un essai de
restauration sont requis avant toute demande de suppression par VM.
