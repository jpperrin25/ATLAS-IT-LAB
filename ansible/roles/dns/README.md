# Rôle dns — contrat préparatoire

DNS local avec dnsmasq pour atlas.test.

Variables par défaut : `dns_package, dns_listen_address, dns_domain, dns_allowed_cidr, dns_records` (voir `defaults/main.yml`).
Les variables communes sont chargées par `playbooks/lab.yml` ; les budgets
sont propres aux inventaires `light` et `full`.

Précautions : Contrôler le port 53, les interfaces et le résolveur système avant implémentation.

Recette future et retour arrière : Tester UDP et TCP avec un résolveur explicite, puis confirmer le refus hors laboratoire ; revenir au DNS NAT si nécessaire.

Les tâches et handlers restent vides. Aucun paquet installé, aucun service
configuré : ces variables expriment des intentions, sans effet opérationnel.
