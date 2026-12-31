# Laboratoire — architecture proposée

## Profils et ressources

Le HP ProBook 440 G6 dispose de 4 cœurs / 8 threads, VT-x, 7,6 Gio de RAM
et environ 115 Gio libres sur le volume audité. Ubuntu 24.04 est l’hôte observé.
Ces valeurs ne constituent pas une réservation de ressources.

| Profil | Serveur Debian minimal | Client | RAM VM totale | Seuil MemAvailable avant démarrage |
| --- | --- | --- | --- | --- |
| Léger | 1 vCPU, 1024 Mio, disque dynamique 16 Gio | Ubuntu existant, manuel | 1024 Mio | 3072 Mio |
| Complet | Identique | Debian minimal, 1 vCPU, 512 Mio, disque dynamique 8 Gio | 1536 Mio | 4096 Mio |

Aucune interface graphique dans les VM. Les seuils sont des choix conservateurs
incluant de la marge pour VirtualBox et l’hôte ; pas une garantie de stabilité.
À environ 1,9 Gio disponibles, aucun profil n’est prêt à démarrer.
Fermer manuellement les applications inutilisées après sauvegarde de leur travail,
puis mesurer à nouveau. Ne tuer aucun processus ni arrêter de conteneur automatiquement.
Le disque dynamique peut atteindre sa capacité maximale ; garder au moins 20 Gio
libres supplémentaires après allocation maximale du laboratoire et des archives.
Les snapshots et sauvegardes augmentent ce besoin ; une copie locale seule ne
constitue pas une sauvegarde indépendante du disque du HP.

## Réseau prévu, non créé

| Élément | Adresse prévue | Fonction |
| --- | --- | --- |
| Réseau host-only | 192.168.56.0/24 | Administration et tests privés |
| Hôte Ubuntu | 192.168.56.1/24 | Interface host-only à créer après contrôle |
| ATLAS-SRV | 192.168.56.10/24 | SSH, DNS, HTTP intranet |
| ATLAS-CLI | 192.168.56.20/24 | Tests, mode complet uniquement |

Chaque VM aura une carte NAT pour les mises à jour et une carte host-only.
La route par défaut passe par NAT ; aucune passerelle sur la carte host-only.
Vérifier routes, VPN, Docker et DHCP avant de réserver ce sous-réseau.
Aucun réseau host-only n’a été retourné par l’audit ; cela ne prouve pas
l’absence de conflit avec une route VPN ou un autre environnement.
Les noms Linux des interfaces seront relevés dans les invités, pas présumés.

Le contrôle complémentaire n’a trouvé aucun chevauchement avec les routes,
adresses IPv4 et sous-réseaux Docker observés. En revanche, un enregistrement
DHCP VirtualBox activé existe pour `HostInterfaceNetworking-vboxnet0` : serveur
`192.168.56.100`, plage `192.168.56.101–192.168.56.254`, masque `/24`.
Les IP statiques prévues `.1`, `.10` et `.20` sont hors de cette plage.
L’absence d’interface host-only retournée et la présence de cet enregistrement
doivent être réconciliées avant création ; ne pas créer un doublon ni modifier
ce serveur sans avoir identifié son usage. Aucun DHCP n’a été modifié.

Aucune carte bridge, aucun transfert de port NAT, aucun port publié sur Internet.
Le NAT autorise des connexions sortantes : ce n’est pas un réseau sans Internet.
Ne pas activer de routage, proxy ou partage de connexion sur l’hôte.
Le futur pare-feu autorisera SSH (22/TCP), HTTP (80/TCP) et DNS (53/TCP et UDP)
uniquement sur le réseau de laboratoire ; rien sur la carte NAT en entrée.
IPv6 devra être traité explicitement lors de l’implémentation du pare-feu.
Ces règles sont prévues, pas appliquées.

## Services prévus

DNS léger avec dnsmasq, zone `atlas.test` réservée aux tests ; Nginx pour
`intranet.atlas.test`, supervision locale légère (systemd/journal et contrôles
simples, sans pile Prometheus/Grafana pour le MVP), sauvegarde de configuration
avec restauration vérifiée. Le DNS servira le laboratoire seulement et ne devra
pas devenir un résolveur ouvert. Les invités utiliseront le DNS NAT avant que
le DNS interne soit prêt ; le client le testera d’abord avec un résolveur explicite.

Les six rôles sont des contrats avec variables par défaut ; leurs tâches restent
vides. Les anciens rôles hostname/users/ssh et le playbook historique sont conservés.
Aucune installation ou modification de configuration n’est effectuée ici.

Référence : [manuel Oracle VirtualBox 7.2](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/vboxmanage.html).
