# V3 — Mise en service des trois invités

Ce guide est exécuté manuellement, sur **les seuls clones ATLAS**. Pour un lecteur externe, partir du [QUICKSTART](../../QUICKSTART.md). Les trois VM
originales SysAdmin, leurs snapshots et le template DAY05 restent intacts.
Les scripts du dépôt ne démarrent aucune VM et ne publient aucun port.

## 1. Contrôler les clones et préparer les paquets

Après clonage complet de DAY05-00-DEBIAN-FRESH, vérifier leur indépendance :

```bash
VBoxManage list vms
VBoxManage list runningvms
for vm in ATLAS-GW ATLAS-SRV ATLAS-CLI; do
  VBoxManage showvminfo "$vm" --machinereadable |
    grep -E '^(VMState|hardwareuuid|memory|cpus|nic[1-4]|macaddress[1-4])='
done
VBoxManage list hdds
```

Le disque VDI doit être unique, parent `base`. Régler les ressources des clones
éteints (ne jamais réduire les anciennes VM ou supprimer un état saved) :

```bash
VBoxManage modifyvm ATLAS-GW --memory 512 --cpus 1
VBoxManage modifyvm ATLAS-SRV --memory 1024 --cpus 1
VBoxManage modifyvm ATLAS-CLI --memory 768 --cpus 1
```

Garder le NAT provisoire jusqu'à l'installation Debian minimale des
prérequis. Démarrer **une VM à la fois** en console VirtualBox, après contrôle
de `free -h`. Dans le clone uniquement, comme root :

```bash
apt-get update
apt-get install -y openssh-server python3 sudo ca-certificates ifupdown iproute2
poweroff
```

Si le réseau ne fonctionne pas, vérifier la carte et la route en console.
Ne pas connecter les clones au LAN historique. Ne pas administrer les
clones par SSH avant régénération des identités.

## 2. Réseau final sur le contrôleur

Contrôler `VBoxManage list hostonlyifs`, `VBoxManage list dhcpservers`,
`ip -4 route`, et les VPN/bridges invités existants. Adresses provisoires :
gestion 192.168.56.0/24, serveurs 192.168.77.0/24, clients 192.168.78.0/24.
Créer le réseau host-only seulement s'il est absent :

```bash
VBoxManage hostonlyif create
# Vérifier le nom réellement retourné ; vboxnet0 est attendu.
VBoxManage list hostonlyifs
VBoxManage hostonlyif ipconfig vboxnet0 --ip 192.168.56.1 --netmask 255.255.255.0
```

Le DHCP historique vboxnet0 observé propose .101-.254 ; les IP de gestion
.1, .10, .20, .30 sont hors plage. Ne pas supprimer un DHCP existant sans
analyse de ses usages. S'il existe un conflit, arrêter et revoir le plan.

**Clones arrêtés, vérifiés, paquets déjà installés :**

```bash
VBoxManage modifyvm ATLAS-GW   --nic1 nat --nic2 hostonly --host-only-adapter2 vboxnet0   --nic3 intnet --intnet3 atlas-server-lan   --nic4 intnet --intnet4 atlas-client-lan   --mac-address1 auto --mac-address2 auto --mac-address3 auto --mac-address4 auto   --nic5 none --nic6 none --nic7 none --nic8 none

VBoxManage modifyvm ATLAS-SRV   --nic1 hostonly --host-only-adapter1 vboxnet0   --nic2 intnet --intnet2 atlas-server-lan --mac-address1 auto --mac-address2 auto   --nic3 none --nic4 none --nic5 none --nic6 none --nic7 none --nic8 none

VBoxManage modifyvm ATLAS-CLI   --nic1 hostonly --host-only-adapter1 vboxnet0   --nic2 intnet --intnet2 atlas-client-lan --mac-address1 auto --mac-address2 auto   --nic3 none --nic4 none --nic5 none --nic6 none --nic7 none --nic8 none
```

Contrôler toutes les MAC, l'absence de port forwarding, dossiers partagés et
bridges hérités avant le premier démarrage définitif. GW : NAT, gestion,
serveur, client ; invités SRV/CLI : gestion + un seul LAN, jamais de NAT direct.

## 3. Bootstrap console et clés

Sur Ubuntu créer une clé SSH dédiée (ne pas écraser une clé existante) :

```bash
test -e ~/.ssh/atlas_it_lab || ssh-keygen -t ed25519 -f ~/.ssh/atlas_it_lab -C atlas-lab
ssh-keygen -lf ~/.ssh/atlas_it_lab.pub -E sha256
```

Transférer uniquement le script `scripts/bootstrap/guest-bootstrap.sh` et la
clé **publique** dans le clone via une méthode locale de confiance. Jamais
la clé privée. Relever les MAC et l'UUID matériel VirtualBox, puis lire
`cat /sys/class/dmi/id/product_uuid` en console du nouveau clone. Debian peut
présenter les trois premiers champs de l'UUID SMBIOS en ordre d'octets inversé :
sur le contrôleur, vérifier cette correspondance avec
`python3 -c 'import uuid,sys; print(uuid.UUID(bytes_le=uuid.UUID(sys.argv[1]).bytes))' UUID_HARDWARE`.
Utiliser la valeur DMI effectivement lue et rapprochée du clone (jamais celle
d'un original). Remplacer les valeurs ci-dessous ; lancer d'abord sans
`--apply` pour relire le plan.

```bash
# Console root, ATLAS-GW seulement
bash guest-bootstrap.sh --segmented --hostname atlas-gw   --expected-uuid UUID_GW --nat-mac MAC_WAN --hostonly-mac MAC_GESTION   --server-mac MAC_SERVEUR --client-mac MAC_CLIENT --public-key-file controller.pub

# Console ATLAS-SRV seulement
bash guest-bootstrap.sh --segmented --hostname atlas-srv   --expected-uuid UUID_SRV --hostonly-mac MAC_GESTION --server-mac MAC_SERVEUR   --public-key-file controller.pub

# Console ATLAS-CLI seulement
bash guest-bootstrap.sh --segmented --hostname atlas-cli   --expected-uuid UUID_CLI --hostonly-mac MAC_GESTION --client-mac MAC_CLIENT   --public-key-file controller.pub
```

Le script exige une base ifupdown minimale, et refuse toute configuration
existante ambiguë. Si Debian a déjà une configuration DHCP, la sauvegarder
et la mettre en accord manuellement depuis la console avant l'application.
Ajouter `--apply --confirm ATLAS-IT-LAB` à la commande exacte du clone
uniquement après contrôle, puis redémarrer. Vérifier `ip -br addr`, routes,
hostname, machine-id et empreintes des clés SSH depuis la console.
Le DHCP WAN de la gateway fournit la sortie Internet ; SRV/CLI auront
une route unique via leur gateway respective. Configurer un résolveur de
mise à jour fiable accessible à travers la gateway, contrôlé en console
(les DNS locaux du lab sont indépendants).

Sur Ubuntu, enregistrer les clés hôte uniquement après comparaison hors bande
avec les empreintes des consoles. Le fichier dédié est
`~/.ssh/atlas_it_lab_known_hosts`, pas le fichier des autres projets.
Ne jamais contourner le contrôle d'identité SSH.

## 4. Déploiement progressif et preuves

Depuis le dépôt avec le venv actif :

```bash
make check-strict
make plan PROFILE=segmented
# Établir le routage de GW avant l'installation des paquets sur SRV/CLI.
make deploy PROFILE=segmented CONFIRM=ATLAS-IT-LAB ARGS="--limit atlas-gw"
# Après validation de la route et de la sortie WAN des invités :
make deploy PROFILE=segmented CONFIRM=ATLAS-IT-LAB ARGS="--limit atlas-srv"
make deploy PROFILE=segmented CONFIRM=ATLAS-IT-LAB ARGS="--limit atlas-cli"
make test PROFILE=segmented
make test PROFILE=segmented ARGS="--apply --confirm ATLAS-IT-LAB"
```

Le dernier contrôle nécessite les trois hôtes actifs ; la RAM du HP peut
empêcher ce scénario simultané. Les tests partiels retournent 2 volontairement.
Ne pas présenter une recette partielle comme complète. Refaire le déploiement
de chaque cible deux fois pour mesurer l'idempotence. La sauvegarde Restic
est hors du déploiement de base : préparer le montage externe et le secret
avant BACKUP=yes. Garder les consoles ouvertes avant pare-feu, vérifier la
reconnexion SSH, l'absence de forwarding public et l'isolement par des preuves
indépendantes. Ne pas lancer ces playbooks contre les VM historiques.

## 5. Deux topologies de démonstration

Les trois VM fonctionnelles ATLAS-GW/SRV/CLI ont été conservées. Les trois VM
ATLAS-GW-FRESH/SRV-FRESH/CLI-FRESH ont chacune un disque indépendant et un
snapshot `00-BOOTSTRAP-SSH` sans rôle Ansible. Le client FRESH a été créé depuis
le checkpoint client pré-Ansible, sans recopier la VM fonctionnelle finale.
Les identités systemd et SSH ont été renouvelées dans le clone seul, sur
le réseau de gestion isolé, câble LAN débranché et source éteinte ; UUID/MAC
contrôlés, nouvelle clé ED25519 enregistrée via la session source authentifiée,
reconnexion stricte vérifiée. Le snapshot a été pris après redémarrage, sans ISO
de bootstrap attachée. Cette procédure ne se substitue pas au bootstrap console
pour les nouveaux lecteurs qui installent Debian eux-mêmes.

Les IP des deux topologies sont identiques. Ne jamais faire tourner les deux
ensembles au même moment. Utiliser un fichier de confiance dédié aux FRESH.
Les VM normales et les snapshots historiques ne sont pas modifiés pendant
les tests FRESH.
