# Journal des changements

## [1.0.0] — 2026-12-31

Première version pédagogique démontrable. Les mentions d’absence de déploiement ci-dessous sont les états historiques des étapes initiales.

### Ajouts
- Structure du laboratoire, neuf rôles Ansible sans tâche opérationnelle.
- Documentation française, Gitflow et contrôles statiques.

Aucune infrastructure déployée. Aucune version publiée.

### Mission 02 — préparation locale
- Deux profils de laboratoire, budgets de ressources et architecture réseau.
- Contrats de six rôles et inventaires explicites sans utilisateur personnel.
- Procédures d’audit du HP, archivage complet et restauration VirtualBox.
- Contrôles statiques des invariants et validation de chaque inventaire.

Aucune VM créée, aucun déploiement, aucune sauvegarde complète exécutée.

### Mission 02 V2/V3 — reprise locale
- Provisioning V2 plan par défaut, bootstrap console V2/V3, dix rôles Ansible.
- Profil segmenté : gateway, LAN serveur, LAN client, NAT unique et SSH de gestion.
- Recette unifiée, validations statiques et scan Gitleaks des fichiers publiables.
- Trois clones indépendants créés par l'opérateur ; aucune activation des services.

### 31/12/2026 — validation opérationnelle V3
- Trois déploiements Debian segmentés, SSH par clé, 0 changement en répétition.
- Correction du contrôle de bootstrap, du restart Nginx et des sondes de contenu.
- Recette client → gateway → serveur ; SSH data refusé.
- Restic chiffré, intégrité, restauration SHA256 et trois incidents validés.
- Deux clones de démonstration vierges, confiance SSH séparée.
- Preuves anonymisées et runbook de démonstration.

- Copie Restic Azure Blob privée et restauration indépendante contrôlée.
- Recette complète des deux clones FRESH puis restauration de leur bootstrap.
- MCP observateur privé testé localement et via ChatGPT, trois outils sans argument.
- Recette de sécurité SSH, nftables, absence de redirection NAT, intégrité des sauvegardes après reboot.
