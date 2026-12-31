# Rôle backup — contrat préparatoire

Sauvegarde des configurations et recette de restauration ; distincte de l’archive des anciennes VM.

Variables par défaut : `backup_sources, backup_staging_directory, backup_retention_days, backup_file_mode, backup_external_destination` (voir `defaults/main.yml`).
Les variables communes sont chargées par `playbooks/lab.yml` ; les budgets
sont propres aux inventaires `light` et `full`.

Précautions : La destination externe reste à fournir hors dépôt. Le staging local seul ne protège pas de la perte de la VM.

Recette future et retour arrière : Vérifier les sources, droits et sommes de contrôle ; restaurer sur une copie de test avant toute purge. Aucune purge automatique préparée ici.

Les tâches et handlers restent vides. Aucun paquet installé, aucun service
configuré : ces variables expriment des intentions, sans effet opérationnel.
