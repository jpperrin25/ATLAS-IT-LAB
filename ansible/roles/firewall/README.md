# Rôle firewall — contrat préparatoire

Filtrage nftables préparatoire, entrées restreintes au laboratoire.

Variables par défaut : `firewall_backend, firewall_input_policy, firewall_forward_policy, firewall_allowed_sources, firewall_tcp_ports, firewall_udp_ports, firewall_ipv6_input_policy` (voir `defaults/main.yml`).
Les variables communes sont chargées par `playbooks/lab.yml` ; les budgets
sont propres aux inventaires `light` et `full`.

Précautions : Prévoir loopback, connexions établies, ICMP nécessaire et sortie NAT ; traiter IPv6.

Recette future et retour arrière : Contrôler la syntaxe hors application, disposer de la console et du retour arrière avant activation ; ne pas verrouiller SSH.

Les tâches et handlers restent vides. Aucun paquet installé, aucun service
configuré : ces variables expriment des intentions, sans effet opérationnel.
