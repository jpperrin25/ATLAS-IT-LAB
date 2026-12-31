# Mission 02 — Plan d’exécution

Objectif : préparer les deux profils et l’exploitation sur le HP sans déploiement.
Spécification : demande Mission 02 et `architecture/mission-02-design.md`.
Technique : Debian minimal, VirtualBox, YAML/Ansible et Bash.

1. Relire la mission 01, relever le point de départ Git et auditer le HP en lecture seule.
2. Préparer l’architecture, les budgets, l’archivage et les commandes manuelles.
3. Ajouter `ansible/inventories/{light,full}`, variables communes et six contrats de rôles.
4. Adapter la validation statique aux deux profils et vérifier les invariants de sécurité.
5. Relire les fichiers candidats, produire un rapport exact et conserver le travail local.

Contraintes : pas de suppression, aucun arrêt de conteneur, aucun changement
Prospect Engine / ORPHEUS AI / Azure, aucun secret ni donnée personnelle ajoutée
au suivi, pas de push ni de VM créée, aucun déploiement.

Points de vérification : client Ubuntu hors Ansible en mode léger ; réseau
sans passerelle host-only ; NAT sans redirection ; absence de tâches actives ;
fichiers privés ignorés ; état sauvegardé préservé ; contrôles absents explicites.
