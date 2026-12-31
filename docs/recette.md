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
