# Recette de la mission 01

1. Vérifier le remote, les branches, le statut et les fichiers ignorés.
2. Vérifier les neuf rôles : common, hostname, users, ssh, dns, nginx,
   firewall, monitoring, backup ; aucune tâche opérationnelle.
3. Lancer `make check` ; distinguer succès et contrôles non disponibles.
4. Exiger `make check-strict` avant publication ; aucune connexion à un hôte.
5. Relire le contenu de chaque fichier candidat, puis `git diff --cached --check`
   et le diff indexé complet ; confirmer l’absence de données privées.
6. Vérifier le programme PDF manquant avant de déclarer la conformité complète.
7. Faire valider le contenu avant tout push. La CI distante n’a pas encore tourné.

## Recette ultérieure, non exécutée

Dans un laboratoire autorisé : DNS, HTTP intranet, accès SSH et filtrage,
alerte de supervision, sauvegarde puis restauration et incident documenté.
Consigner résultats, date, environnement, attendu/observé et preuve anonymisée.

## Extension Mission 02

- Vérifier les profils léger/complet et les budgets dans `architecture/laboratoire.md`.
- Confirmer que le client Ubuntu existant ne figure pas comme cible Ansible.
- Exécuter `make check`, distinguer les cinq tests statiques et les contrôles absents.
- Vérifier que les relevés de `private/mission-02/` sont ignorés et non indexés.
- Constater séparément l’inventaire réel, l’existence d’une archive, son intégrité
  et un essai de restauration ; aucun de ces états ne prouve automatiquement le suivant.
- Aucun démarrage de VM, aucune restauration réelle ni application des règles réseau
  pendant cette recette statique.
