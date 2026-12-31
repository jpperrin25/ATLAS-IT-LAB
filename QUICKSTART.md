# ATLAS IT LAB — démarrage autonome

**Jean-Philippe Perrin · Epitech Rennes.** Le ZIP contient le code, les rôles Ansible, les tests et les preuves anonymisées. Il ne contient ni VM, ni clé ni compte Azure, ni sauvegarde personnelle. Aucun accès à mon ordinateur ou à mon compte n'est nécessaire.

## 1. Choisir le parcours

- **Local (recommandé)** : VirtualBox + trois Debian, Ansible, SSH, pare-feu, DNS/HTTP, supervision. Aucun abonnement cloud requis. Une seule topologie active à la fois.
- **Sauvegarde locale** : ajoutez un disque virtuel séparé et un secret Restic à vous (voir [restauration](docs/runbooks/restauration-v2.md)).
- **Hybride facultatif** : votre propre Azure Blob privé et, séparément, votre propre tunnel MCP. Voir les [prérequis Azure](docs/runbooks/restic-azure.md) et [MCP](services/mcp/README.md).

Contrôleur de référence : Ubuntu Linux x86-64, VirtualBox 7, 8 Gio RAM minimum (16 recommandés), 30 Gio d'espace libre. Les tests ont été exécutés sur Ubuntu/Debian ; macOS/Windows/ARM nécessitent une adaptation qui n'a pas été validée. Sur Ubuntu :

```bash
sudo apt update
sudo apt install git make python3 python3-venv openssh-client dnsutils curl shellcheck xorriso
# Installer VirtualBox adapté à votre système via la distribution ou virtualbox.org.
# Depuis le répertoire ATLAS-IT-LAB extrait :
bash scripts/setup-controller.sh
source .venv/bin/activate
# .env est un fichier local créé depuis le modèle ; adapter ses chemins avant de le charger.
set -a; source ./.env; set +a
# Si la clé utilise une passphrase :
eval "$(ssh-agent -s)"
ssh-add "$SSH_KEY"
make check
make plan-gateway
```

Le script installe les versions Python épinglées dans un venv et prépare un dépôt Git local si le ZIP n'en contient pas, sans remote ni commit. Il ne lance aucune VM, ne crée aucun stockage, ne remplace jamais une clé existante. `.env` ne contient que les chemins et options locaux ; les secrets restent dans des fichiers privés hors Git. Ne pas importer de `.env` tiers ni le partager. L'exécution de `make check-strict` requiert aussi Gitleaks.

## 2. Créer une base Debian une seule fois

Télécharger une [ISO officielle Debian 13](https://www.debian.org/distrib/) et vérifier son intégrité. Dans VirtualBox, créer `ATLAS-DEBIAN-BASE` (Debian 64 bits, 1 CPU, 1024 Mio, VDI dynamique 8–12 Gio) ; NAT temporaire, aucune redirection de port. Installer un système minimal sans bureau. En console root :

```bash
apt-get update
apt-get install -y openssh-server python3 sudo ca-certificates ifupdown iproute2
poweroff
```

Vérifier que la base est éteinte. Les commandes suivantes créent trois **clones complets**, sans toucher à d'autres VM. Si un nom existe déjà, arrêter et choisir un espace de lab distinct ; ne pas supprimer une VM existante.

```bash
VBoxManage snapshot ATLAS-DEBIAN-BASE take ATLAS-DEBIAN-FRESH
for vm in ATLAS-GW ATLAS-SRV ATLAS-CLI; do
  VBoxManage clonevm ATLAS-DEBIAN-BASE --snapshot ATLAS-DEBIAN-FRESH \
    --mode machine --name "$vm" --register || break
done
VBoxManage list vms
```

Suivre ensuite les étapes 1–3 de [bootstrap V3](docs/runbooks/bootstrap-v3.md) : réglage CPU/RAM, réseau host-only et deux LAN séparés, bootstrap par UUID/MAC. Vérifier que les sous-réseaux proposés ne chevauchent pas ceux de votre VPN, Wi-Fi ou autre lab ; en cas de conflit, ne pas appliquer sans adapter l'ensemble des inventaires et règles. La section réseau contient les trois commandes `VBoxManage modifyvm` complètes. Ne pas exécuter la phase de déploiement avant la prochaine étape.

## 3. Transférer uniquement le bootstrap et votre clé publique

Sur le contrôleur, créer un petit ISO non secret, puis l'attacher au lecteur CD de chaque clone (VirtualBox → Stockage). Il n'inclut jamais la clé privée.

```bash
mkdir -p private/bootstrap-media
xorriso -as mkisofs -r -J -o private/bootstrap-media/bootstrap.iso \
  -graft-points guest-bootstrap.sh=scripts/bootstrap/guest-bootstrap.sh controller.pub="$KEY"
```

Sur le contrôleur, générer les commandes exactes à partir des VM configurées (lecture seule) :

```bash
python3 scripts/virtualbox/bootstrap-commands.py
```

Démarrer les invités un à un. En console root du clone, monter `/dev/sr0` dans `/mnt`, lire `/sys/class/dmi/id/product_uuid`, et effectuer la commande correspondante générée, après comparaison **de l’UUID exact et des MAC de cette VM** avec le [guide V3](docs/runbooks/bootstrap-v3.md) ; utiliser `/mnt/guest-bootstrap.sh` et `/mnt/controller.pub`. Sauvegarder et revoir la configuration DHCP ifupdown existante avant l'application (le script refuse d'écraser une configuration ambiguë). Ajouter `--apply --confirm ATLAS-IT-LAB` après avoir relu le plan. Redémarrer. Relever l'empreinte `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` à la console ; sur le contrôleur, comparer `ssh-keyscan -t ed25519 IP | ssh-keygen -lf -` à cette empreinte avant d'inscrire la nouvelle clé dans votre fichier `KNOWN_HOSTS` (jamais `StrictHostKeyChecking=no`). Déployer la gateway d'abord. Si le résolveur de paquets est inaccessible, contrôler la route et le DNS de sortie à travers la gateway avant la suite.

## 4. Déployer, rejouer, observer

```bash
# Depuis le dossier du projet ; les clés sont celles du lecteur.
make deploy CONFIRM=ATLAS-IT-LAB ARGS="--limit atlas-gw"
make deploy CONFIRM=ATLAS-IT-LAB ARGS="--limit atlas-srv"
make deploy CONFIRM=ATLAS-IT-LAB ARGS="--limit atlas-cli"
# Rejouer les trois mêmes commandes : changed=0, failed=0 attendus.
make test ARGS="--apply --confirm ATLAS-IT-LAB"
```

La recette réseau se termine volontairement avec le code 2 et `PASS` si SSH gestion, routage, DNS, HTTP et blocage SSH data passent ; elle ne prétend pas valider les sauvegardes ni l'exposition externe. Voir [preuves](docs/evidence/2026-12-31-recette-v3.md) et [démo 8 minutes](docs/runbooks/demonstration-v3.md). Pour disposer d'un deuxième lab FRESH, prendre un snapshot pré-Ansible de chaque clone et créer un clone complet indépendant avec identités machine/SSH neuves, puis arrêter le lab normal avant toute activation du lab FRESH. Les six VM locales de l'auteur ne sont pas dans l'archive et ne sont pas requises : trois suffisent à la reconstruction.

## 5. Secrets optionnels et exploitation

- Restic local : disque dédié, fichier de mot de passe root 0600 hors dépôt et fichiers sauvegardés ; activer `BACKUP=yes` seulement après montage vérifié. Voir [restauration](docs/runbooks/restauration-v2.md).
- Azure : compte/conteneur privé à vous, RBAC limité, SAS temporaire dans un fichier root 0600, mot de passe Restic distinct. Ne pas acheter ni créer de ressources simplement pour la démo locale.
- MCP : tunnel et clé runtime dédiés à votre espace ChatGPT, droits strictement limités, fichier 0600 ; aucun port entrant public.

Pour aller plus loin : [architecture](docs/architecture/gateway-v3.md), [Gitflow](docs/gitflow.md) et [distribution](docs/runbooks/distribution.md). La reconstruction complète sur une machine tierce n'a pas encore été exécutée ; les preuves locales sont distinctes.
