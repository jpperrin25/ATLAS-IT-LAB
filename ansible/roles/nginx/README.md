# Rôle nginx — contrat préparatoire

HTTP intranet léger, lié à la seule adresse host-only.

Variables par défaut : `nginx_listen_address, nginx_listen_port, nginx_server_name, nginx_document_root, nginx_worker_processes` (voir `defaults/main.yml`).
Les variables communes sont chargées par `playbooks/lab.yml` ; les budgets
sont propres aux inventaires `light` et `full`.

Précautions : Prévoir une page statique sans données privées ; aucune écoute sur NAT.

Recette future et retour arrière : Vérifier la configuration Nginx puis HTTP depuis le client ; conserver la configuration précédente.

Les tâches et handlers restent vides. Aucun paquet installé, aucun service
configuré : ces variables expriment des intentions, sans effet opérationnel.
