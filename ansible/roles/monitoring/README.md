# Rôle monitoring — contrat préparatoire

Contrôles légers : HTTP, état des services, disque, RAM et journaux.

Variables par défaut : `monitoring_backend, monitoring_interval_seconds, monitoring_http_url, monitoring_disk_warning_percent, monitoring_memory_warning_percent` (voir `defaults/main.yml`).
Les variables communes sont chargées par `playbooks/lab.yml` ; les budgets
sont propres aux inventaires `light` et `full`.

Précautions : Aucun agent exposé ni pile de métriques lourde pour le MVP.

Recette future et retour arrière : Déclencher ultérieurement une panne contrôlée et vérifier l’alerte locale ; retirer les unités ajoutées pour revenir en arrière.

Les tâches et handlers restent vides. Aucun paquet installé, aucun service
configuré : ces variables expriment des intentions, sans effet opérationnel.
