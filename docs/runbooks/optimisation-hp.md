# Audit et optimisation du HP

## Audit manuel, lecture seule

À lancer dans un terminal du HP avec le compte qui possède les VM. Ne pas
utiliser `sudo VBoxManage`, qui pourrait consulter un autre registre de VM.
Conserver les sorties brutes hors Git : chemins, noms de VM et identifiants
peuvent être privés. Ne pas diffuser la sortie complète de `docker inspect`.

```bash
free -h
swapon --show
ps -eo pid,comm,%mem,rss,%cpu --sort=-rss | head -20
ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -20
vmstat 1 5
df -h .
docker ps --format '{{.Names}}	{{.Image}}	{{.Status}}'
docker stats --no-stream --format '{{.Name}}	{{.CPUPerc}}	{{.MemUsage}}'
VBoxManage --version
VBoxManage list vms
VBoxManage list runningvms
VBoxManage list hostonlyifs
VBoxManage list dhcpservers
VBoxManage list hdds
ip -4 route show table all
ip -4 address show
```

Le pourcentage CPU de `ps` est une moyenne depuis le lancement ; `vmstat`
complète l’observation sur quelques secondes. Un processus d’audit très court
ne constitue pas un diagnostic de charge durable.

## Actions proposées, non exécutées

Sauvegarder le travail ouvert, fermer les onglets et fenêtres non nécessaires
via leur interface, puis refaire `free -h` et `vmstat 1 5`. Ne pas utiliser
`kill`, `drop_caches`, `swapoff` ni `docker stop` pour atteindre un chiffre.
Ne modifier ni Prospect Engine, ni ORPHEUS AI, ni Azure.
Un conteneur `unhealthy` nécessite un diagnostic séparé autorisé ; aucun arrêt,
redémarrage ou changement n’entre dans cette mission.
Les anciennes VM non actives ne consomment pas la RAM réservée à leurs invités.
Leur archivage libérerait du stockage après une éventuelle suppression autorisée,
pas la RAM actuellement occupée par les applications de l’hôte.

Seuils proposés : 3072 Mio disponibles avant le mode léger, 4096 Mio avant le
mode complet. Si ces seuils ne sont pas atteints, différer le démarrage.
Relever CPU, RAM et swap après démarrage dans une mission ultérieure ; revenir
au profil léger si le complet ne laisse pas assez de marge.

## Préparation réseau manuelle

Avant toute création : contrôler routes VPN/Docker, DHCP existant et configuration
VirtualBox de chaque VM. La création et la configuration du réseau seront faites
seulement en mission 03, après validation du plan d’adressage. Ne pas réutiliser
aveuglément un nom `vboxnet0`. Aucun réseau n’a été créé dans cette mission.
