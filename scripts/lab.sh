#!/usr/bin/env bash
# Provisioning explicite ; aucun eval ni fichier de configuration shell chargé.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
command_name=${1:-plan}
if (($#)); then shift; fi
profile=light
apply=false
confirm=''
source_vm=DAY05-ANSIBLE-SERVER
source_snapshot=DAY05-00-DEBIAN-FRESH
storage=${HOME}/VirtualBox\ VMs/ATLAS-IT-LAB
hostonly=vboxnet0
create_network=false
template_verified=false
snapshot_name=ATLAS-BASELINE
vbox_bin=${VBOXMANAGE:-VBoxManage}
usage() {
  cat <<'HELP'
lab.sh doctor|plan|provision|start|stop|snapshot|status [options]
  --profile light|full         serveur seul ou serveur+client
  --template-vm NAME --template-snapshot NAME
  --storage ABSOLUTE_PATH --hostonly-if vboxnetN
  --snapshot-name NAME        nouveau snapshot de référence
  --create-network            création explicite si aucun conflit/DHCP hérité
  --template-verified         minimalité vérifiée par opérateur, pas par ce script
  --apply --confirm ATLAS-IT-LAB   mutations explicites, sinon PLAN
Aucun reset, poweroff, restore, unregister ou delete n'est proposé.
HELP
}
die() { printf 'REFUS : %s\n' "$*" >&2; exit 1; }
while (($#)); do
  case "$1" in
    --profile|--template-vm|--template-snapshot|--storage|--hostonly-if|--snapshot-name|--confirm)
      (($# >= 2)) || die "Valeur manquante pour $1"
      case "$1" in
        --profile) profile=$2 ;; --template-vm) source_vm=$2 ;;
        --template-snapshot) source_snapshot=$2 ;; --storage) storage=$2 ;;
        --hostonly-if) hostonly=$2 ;; --snapshot-name) snapshot_name=$2 ;;
        --confirm) confirm=$2 ;;
      esac
      shift 2 ;;
    --apply) apply=true; shift ;;
    --create-network) create_network=true; shift ;;
    --template-verified) template_verified=true; shift ;;
    --dry-run|--plan) apply=false; shift ;;
    --help|-h) usage; exit 0 ;;
    *) die "Option inconnue : $1" ;;
  esac
done
case "$command_name" in doctor|plan|provision|start|stop|snapshot|status) ;; *) usage; exit 2 ;; esac
case "$profile" in light|full) ;; *) die 'Profil inconnu' ;; esac
[[ "$source_vm" != ATLAS-SRV && "$source_vm" != ATLAS-CLI ]] || die 'Source confondue avec une cible'
[[ "$hostonly" =~ ^vboxnet[0-9]+$ ]] || die 'Nom host-only invalide'
[[ "$storage" == /* && "$storage" != / ]] || die 'Stockage absolu dédié requis'
[[ "$snapshot_name" =~ ^[A-Za-z0-9._-]+$ ]] || die 'Nom de snapshot invalide'
if "$apply"; then [[ "$confirm" == ATLAS-IT-LAB ]] || die 'Confirmation ATLAS-IT-LAB requise'; fi
vms=(ATLAS-SRV)
memories=(1024)
if [[ "$profile" == full ]]; then vms+=(ATLAS-CLI); memories+=(768); fi
vbox() { timeout 30s "$vbox_bin" "$@"; }
# Parse strictement les valeurs de VBoxManage sans exécuter son texte.
value() {
  python3 -c 'import sys,json
key=sys.argv[1]
for line in sys.stdin:
 if line.startswith(key+"="):
  raw=line.strip().split("=",1)[1]
  try: print(json.loads(raw) if raw.startswith("\"") else raw)
  except ValueError: raise SystemExit("Valeur VirtualBox invalide")
  break' "$1"
}
exists() { grep -Fq -- "\"$1\" {" <<< "$registered"; }
info() { vbox showvminfo "$1" --machinereadable; }
owned() {
  [[ "$(vbox getextradata "$1" ATLAS/Managed)" == 'Value: v2' ]] || die "VM non gérée : $1"
}
resources() {
  local available required
  available=$(free -m | awk '/^Mem:/ {print $NF}')
  required=3072
  [[ "$profile" == light ]] || required=4096
  [[ "$available" =~ ^[0-9]+$ ]] || die 'Mesure RAM indisponible'
  ((available >= required)) || die "RAM disponible ${available} Mio < seuil ${required} Mio"
}
plan() {
  printf 'PLAN — %s, profil %s ; aucune mutation\n' "$command_name" "$profile"
  printf 'Source privilégiée : %s / snapshot %s (minimalité à confirmer)\n' "$source_vm" "$source_snapshot"
  printf 'Réseau : %s .1/24 ; NAT sans redirection ; IP .10/.20 au bootstrap\n' "$hostonly"
  for i in "${!vms[@]}"; do
    printf '%s : clone complet indépendant, 1 vCPU, %s Mio, MAC et UUID neufs\n' "${vms[$i]}" "${memories[$i]}"
  done
  printf 'Stockage : %s\n' "$storage"
  printf 'provision ne démarre pas les VM ; start séparé. Aucun ancien disque modifié.\n'
}
if [[ "$command_name" == plan ]]; then plan; exit 0; fi
case "$command_name" in
  provision|start|stop|snapshot) if ! "$apply"; then plan; exit 0; fi ;;
esac
command -v "$vbox_bin" >/dev/null || die 'VBoxManage absent'
command -v python3 >/dev/null || die 'Python contrôleur absent'
registered=$(vbox list vms) || die 'Registre VirtualBox inaccessible'
if [[ "$command_name" == doctor ]]; then
  free -h
  df -h "$repo"
  vbox --version
  printf '%s\n' "$registered"
  vbox list runningvms
  vbox list hostonlyifs
  vbox list dhcpservers
  if exists "$source_vm"; then vbox snapshot "$source_vm" list --machinereadable; fi
  resources
  [[ -c /dev/vboxdrv ]] || die 'Pilote vboxdrv inaccessible dans cet environnement'
  exit 0
fi
if [[ "$command_name" == status ]]; then
  for vm in "${vms[@]}"; do
    if exists "$vm"; then
      owned "$vm"
      data=$(info "$vm")
      printf '%s état=%s hardwareUUID=%s MAC-NAT=%s MAC-hostonly=%s\n' "$vm" \
        "$(value VMState <<< "$data")" "$(value hardwareuuid <<< "$data")" \
        "$(value macaddress1 <<< "$data")" "$(value macaddress2 <<< "$data")"
    else printf '%s : absente\n' "$vm"; fi
  done
  exit 0
fi
# Toute collision est vérifiée avant la première mutation, pour toutes les cibles.
for vm in "${vms[@]}"; do
  if exists "$vm"; then owned "$vm"; fi
done
if [[ "$command_name" == provision ]]; then
  "$template_verified" || die 'Minimalité du template non confirmée : --template-verified'
  exists "$source_vm" || die 'Source absente ; aucune alternative choisie automatiquement'
  source_info=$(info "$source_vm")
  [[ "$(value VMState <<< "$source_info")" == poweroff ]] || die 'Source non éteinte'
  snapshots=$(vbox snapshot "$source_vm" list --machinereadable)
  python3 -c 'import sys,json
names=[]
for line in sys.stdin:
 if line.split("=",1)[0].startswith("SnapshotName"):
  names.append(json.loads(line.strip().split("=",1)[1]))
sys.exit(0 if sys.argv[1] in names else 1)' "$source_snapshot" <<< "$snapshots" || die 'Snapshot source absent'
  snapshot_info=$(vbox snapshot "$source_vm" showvminfo "$source_snapshot")
  grep -Eq '^State: +powered off' <<< "$snapshot_info" || die 'Snapshot avec état mémoire : contrôle manuel requis'
  resources
  parent=$storage
  while [[ ! -d "$parent" ]]; do parent=$(dirname "$parent"); done
  free_disk=$(df -Pm "$parent" | awk 'NR==2 {print $4}')
  if ! [[ "$free_disk" =~ ^[0-9]+$ ]] || ((free_disk < 51200)); then die 'Au moins 50 Gio libres requis avant clonage'; fi
  source_config=$(value CfgFile <<< "$source_info")
  [[ -n "$source_config" ]] || die 'Chemin source indéterminé'
  storage_real=$(realpath -m -- "$storage")
  source_dir=$(realpath -m -- "$(dirname "$source_config")")
  case "$storage_real/" in "$source_dir/"*) die 'Stockage dans le dossier source' ;; esac
  # Une VM déjà gérée est validée sans la reconfigurer.
  for i in "${!vms[@]}"; do
    vm=${vms[$i]}
    if exists "$vm"; then
      data=$(info "$vm")
      [[ "$(value memory <<< "$data")" == "${memories[$i]}" && "$(value cpus <<< "$data")" == 1 \
        && "$(value nic1 <<< "$data")" == nat && "$(value nic2 <<< "$data")" == hostonly \
        && "$(value hostonlyadapter2 <<< "$data")" == "$hostonly" ]] || die "Configuration existante différente : $vm"
    else [[ ! -e "$storage/$vm" ]] || die "Dossier cible préexistant : $vm"; fi
  done
  interfaces=$(vbox list hostonlyifs)
  network_state=$(python3 -c 'import sys,ipaddress
wanted=sys.argv[1]; text=sys.stdin.read(); matched=False
for block in text.strip().split("\n\n"):
 d=dict(line.split(":",1) for line in block.splitlines() if ":" in line)
 d={k.strip():v.strip() for k,v in d.items()}
 if d.get("Name")==wanted:
  if d.get("IPAddress")!="192.168.56.1" or d.get("NetworkMask")!="255.255.255.0":sys.exit("Interface existante incohérente")
  matched=True
 elif d.get("IPAddress") and d.get("NetworkMask"):
  net=ipaddress.ip_network(d["IPAddress"]+"/"+d["NetworkMask"],strict=False)
  if net.overlaps(ipaddress.ip_network("192.168.56.0/24")):sys.exit("Autre host-only en conflit")
print("exists" if matched else "absent")' "$hostonly" <<< "$interfaces") || die 'Conflit host-only'
  dhcp=$(vbox list dhcpservers)
  # Contrôler DHCP et routes avant toute création de réseau.
  python3 "$repo/scripts/virtualbox/check-network.py" "$network_state" "$hostonly" <<< "$dhcp"
  if [[ "$network_state" == absent ]]; then
    "$create_network" || die 'Réseau absent : --create-network requis après contrôle'
    created=$(vbox hostonlyif create)
    [[ "$created" == *"'$hostonly'"* ]] || die "Interface créée différente ; inspecter manuellement, sans suppression : $created"
    vbox hostonlyif ipconfig "$hostonly" --ip 192.168.56.1 --netmask 255.255.255.0
  fi
  mkdir -p -- "$storage"
  for i in "${!vms[@]}"; do
    vm=${vms[$i]}
    if exists "$vm"; then printf '%s déjà gérée et configuration validée, inchangée\n' "$vm"; continue; fi
    # Sans option link : copie complète aplatie de l’état du snapshot choisi.
    vbox clonevm "$source_vm" --snapshot "$source_snapshot" --mode machine \
      --name "$vm" --basefolder "$storage" --register
    vbox setextradata "$vm" ATLAS/Managed v2
    new_uuid=$(python3 -c 'import uuid;print(uuid.uuid4())')
    vbox modifyvm "$vm" --cpus 1 --memory "${memories[$i]}" --hardware-uuid "$new_uuid" \
      --nic1 nat --nic2 hostonly --host-only-adapter2 "$hostonly" \
      --cable-connected1 on --cable-connected2 on --mac-address1 auto --mac-address2 auto \
      --nic3 none --nic4 none --nic5 none --nic6 none --nic7 none --nic8 none \
      --clipboard-mode disabled --drag-and-drop disabled --audio-enabled off --vrde off
    # Retirer exclusivement sur le nouveau clone les redirections/partages hérités.
    data=$(info "$vm")
    while IFS= read -r rule; do
      [[ -z "$rule" ]] || vbox modifyvm "$vm" "--nat-pf1=delete=$rule"
    done < <(python3 -c 'import sys,json
for s in sys.stdin:
 if s.startswith("Forwarding("):print(json.loads(s.split("=",1)[1]).split(",",1)[0])' <<< "$data")
    while IFS= read -r folder; do
      [[ -z "$folder" ]] || vbox sharedfolder remove "$vm" --name "$folder"
    done < <(python3 -c 'import sys,json
for s in sys.stdin:
 if s.startswith("SharedFolderNameMachineMapping"):print(json.loads(s.split("=",1)[1]))' <<< "$data")
    printf '%s créé, non démarré ; UUID bootstrap attendu : %s\n' "$vm" "$new_uuid"
  done
  printf 'Clones créés sans démarrage. Contrôler status, médias et MAC avant start.\n'
  exit 0
fi
for vm in "${vms[@]}"; do exists "$vm" || die "VM absente : $vm"; done
if [[ "$command_name" == start ]]; then resources; fi
# Vérifier tous les états avant de muter la première cible.
for vm in "${vms[@]}"; do
  data=$(info "$vm")
  state=$(value VMState <<< "$data")
  case "$command_name:$state" in
    start:poweroff|start:running|stop:running|stop:poweroff|snapshot:poweroff) ;;
    *) die "État non autorisé pour $command_name : $vm $state" ;;
  esac
  if [[ "$command_name" == snapshot ]]; then
    snaps=$(vbox snapshot "$vm" list --machinereadable)
    if grep -Fq -- "=\"$snapshot_name\"" <<< "$snaps"; then die "Snapshot préexistant : $vm"; fi
  fi
done
for vm in "${vms[@]}"; do
  data=$(info "$vm")
  state=$(value VMState <<< "$data")
  case "$command_name" in
    start) [[ "$state" == running ]] || vbox startvm "$vm" --type headless ;;
    stop)
      if [[ "$state" == running ]]; then
        vbox controlvm "$vm" acpipowerbutton
        printf '%s : arrêt ACPI demandé, vérifier status ; aucun arrêt forcé\n' "$vm"
      fi ;;
    snapshot) vbox snapshot "$vm" take "$snapshot_name" --description 'ATLAS référence explicite' ;;
  esac
done
