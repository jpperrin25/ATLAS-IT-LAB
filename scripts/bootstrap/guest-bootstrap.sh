#!/usr/bin/env bash
# Run only from the root console of the newly cloned Debian VirtualBox guest.
set -euo pipefail
fail() { printf 'REFUS: %s\n' "$*" >&2; exit 1; }
usage() {
  cat <<'HELP'
Usage: guest-bootstrap.sh --hostname atlas-srv|atlas-cli|atlas-gw --expected-uuid UUID
  --hostonly-mac 12HEX --public-key-file PATH
  V2: --nat-mac 12HEX
  V3: --segmented --server-mac 12HEX and/or --client-mac 12HEX ; gateway also --nat-mac
  [--controller-key-fingerprint SHA256:...] [--admin atlasadmin]
  [--apply --confirm ATLAS-IT-LAB]
Default: print a nonmutating plan. Apply only at the new guest's local root console.
UUID is the NEW clone DMI product_uuid verified against VirtualBox hardware UUID.
HELP
}
apply=false; segmented=false; confirm=''; target=''; uuid=''; nat=''; hostonly=''; server=''; client=''; key=''; fingerprint=''; admin=atlasadmin
while (($#)); do
  case "$1" in
    --help|-h) usage; exit 0;;
    --apply) apply=true; shift; continue;;
    --segmented) segmented=true; shift; continue;;
    --hostname|--expected-uuid|--nat-mac|--hostonly-mac|--server-mac|--client-mac|--public-key-file|--controller-key-fingerprint|--admin|--confirm)
      (($# >= 2)) || fail "Valeur manquante: $1"
      case "$1" in
        --hostname) target=$2;; --expected-uuid) uuid=${2,,};;
        --nat-mac) nat=${2,,};; --hostonly-mac) hostonly=${2,,};;
        --server-mac) server=${2,,};; --client-mac) client=${2,,};;
        --public-key-file) key=$2;; --controller-key-fingerprint) fingerprint=$2;;
        --admin) admin=$2;; --confirm) confirm=$2;;
      esac; shift 2;;
    *) fail "Option inconnue: $1";;
  esac
done
[[ $target == atlas-srv || $target == atlas-cli || ( $target == atlas-gw && $segmented == true ) ]] || fail 'Hostname non compatible avec la topologie'
[[ $admin == atlasadmin ]] || fail 'Le compte administratif doit être atlasadmin'
[[ $uuid =~ ^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$ && $uuid != 00000000-0000-0000-0000-000000000000 ]] || fail 'UUID réel du nouveau clone requis'
[[ $hostonly =~ ^[0-9a-f]{12}$ ]] || fail 'MAC gestion requise'
if $segmented; then
  case "$target" in
    atlas-gw) [[ -n $nat && -n $server && -n $client ]] || fail 'Gateway : quatre MAC distinctes requises';;
    atlas-srv) [[ -z $nat && -n $server && -z $client ]] || fail 'Serveur V3 : gestion et LAN serveur uniquement';;
    atlas-cli) [[ -z $nat && -z $server && -n $client ]] || fail 'Client V3 : gestion et LAN client uniquement';;
  esac
else
  [[ -n $nat && -z $server && -z $client ]] || fail 'V2 : NAT et gestion uniquement'
fi
declare -A macs=()
for mac in "$hostonly" "$nat" "$server" "$client"; do
  [[ -n $mac ]] || continue
  [[ $mac =~ ^[0-9a-f]{12}$ && ! ${macs[$mac]+exists} ]] || fail 'MAC invalide ou dupliquée'
  macs[$mac]=1
done
[[ -f $key && ! -L $key && -s $key ]] || fail 'Fichier local de clé publique requis'
# Accept a single plain public key, never private material or authorized_keys options.
[[ $(awk 'END {print NR}' "$key") -eq 1 ]] || fail 'Une seule clé publique requise'
read -r keytype keydata _keycomment < "$key" || [[ -n ${keydata:-} ]]
[[ $keytype == ssh-ed25519 || $keytype == ssh-rsa || $keytype == ecdsa-sha2-* ]] || fail 'Type de clé publique non accepté'
actual_fp=$(ssh-keygen -lf "$key" -E sha256) || fail 'Clé publique invalide'
actual_fp=$(awk '{print $2}' <<< "$actual_fp")
[[ -z $fingerprint || $fingerprint == "$actual_fp" ]] || fail 'Empreinte de clé contrôleur différente'
case "$target" in atlas-srv) address=192.168.56.10;; atlas-cli) address=192.168.56.20;; atlas-gw) address=192.168.56.30;; esac
printf 'PLAN %s UUID=%s HOSTONLY=%s %s/24 admin=%s key=%s\n' "$target" "$uuid" "$hostonly" "$address" "$admin" "$actual_fp"
[[ -z $nat ]] || printf 'NAT=%s DHCP\n' "$nat"
if $segmented; then
  case "$target" in
    atlas-gw) printf 'LAN-SRV=%s 192.168.77.254/24 LAN-CLI=%s 192.168.78.254/24\n' "$server" "$client";;
    atlas-srv) printf 'LAN-SRV=%s 192.168.77.10/24 route=192.168.77.254\n' "$server";;
    atlas-cli) printf 'LAN-CLI=%s 192.168.78.20/24 route=192.168.78.254\n' "$client";;
  esac
fi
if ! $apply; then printf 'Aucune modification. Application explicite à la console root du clone uniquement.\n'; exit 0; fi
[[ $confirm == ATLAS-IT-LAB ]] || fail '--confirm ATLAS-IT-LAB requis'
[[ $EUID -eq 0 && -t 0 && -z ${SSH_CONNECTION:-} && -z ${SSH_TTY:-} ]] || fail 'Console locale interactive root requise (pas SSH)'
[[ $(cat /sys/class/dmi/id/product_name) == VirtualBox ]] || fail 'Invité VirtualBox requis'
[[ $(tr '[:upper:]' '[:lower:]' < /sys/class/dmi/id/product_uuid) == "$uuid" ]] || fail 'UUID invité différent du nouveau clone attendu'
# shellcheck disable=SC1091
. /etc/os-release
[[ $ID == debian ]] || fail 'Debian requis'
for service in NetworkManager systemd-networkd; do
  if systemctl is-active --quiet "$service"; then fail "$service actif: gestion réseau ambiguë"; fi
done
command -v ifup >/dev/null || fail 'ifupdown doit déjà être installé'
resolve_nic() {
  local wanted=$1 path mac found=''
  for path in /sys/class/net/*; do
    mac=$(tr -d ':' < "$path/address"); mac=${mac,,}
    if [[ $mac == "$wanted" ]]; then
      [[ -z $found ]] || fail "MAC ambiguë: $wanted"
      found=${path##*/}
    fi
  done
  [[ -n $found && $found != lo && $found =~ ^[a-zA-Z0-9_.-]+$ ]] || fail "Interface introuvable: $wanted"
  printf '%s' "$found"
}
host_nic=$(resolve_nic "$hostonly")
nat_nic=''; srv_nic=''; cli_nic=''
[[ -z $nat ]] || nat_nic=$(resolve_nic "$nat")
[[ -z $server ]] || srv_nic=$(resolve_nic "$server")
[[ -z $client ]] || cli_nic=$(resolve_nic "$client")
intent="$target $uuid $nat $hostonly"
if $segmented; then intent="$intent $server $client segmented"; fi
state=/etc/atlas-it-lab
[[ ! -L $state ]] || fail 'Répertoire état symbolique refusé'
if [[ -e $state/intent ]]; then
  [[ $(cat "$state/intent") == "$intent" ]] || fail 'Intention différente du bootstrap précédent'
fi
if [[ -e $state/managed ]]; then
  [[ ! -L $state/managed && $(stat -c %u "$state/managed") == 0 ]] || fail 'Marqueur non détenu par root ou symbolique'
  [[ $(cat "$state/managed") == "$target" ]] || fail 'Marqueur existant pour un autre hostname'
fi
# Refuse to silently replace another network configuration.
if [[ ! -e $state/managed && ! -e $state/network-prepared ]]; then
  if [[ -f /etc/network/interfaces ]] && grep -Ev '^[[:space:]]*(#.*)?$|^[[:space:]]*(auto|allow-hotplug)[[:space:]]+lo[[:space:]]*$|^[[:space:]]*iface[[:space:]]+lo[[:space:]]+inet[[:space:]]+loopback[[:space:]]*$|^[[:space:]]*source(-directory)?[[:space:]]+/etc/network/interfaces.d/[^[:space:]]*[[:space:]]*$' /etc/network/interfaces | grep -q .; then
    fail 'Configuration réseau existante: revenir à une base ifupdown minimale à la console'
  fi
  if find /etc/network/interfaces.d -type f ! -name '.keep' -print -quit 2>/dev/null | grep -q .; then fail 'Fragments réseau existants: revue manuelle nécessaire'; fi
fi
# All platform/network/key checks above precede package or identity changes.
missing=()
for package in openssh-server python3 sudo ca-certificates; do
  dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -qx 'install ok installed' || missing+=("$package")
done
if ((${#missing[@]})); then
  if $segmented; then fail "Préinstaller les paquets en console avant connexion aux LAN segmentés : ${missing[*]}"; fi
  apt-get update; DEBIAN_FRONTEND=noninteractive apt-get install -y "${missing[@]}"
fi
command -v visudo >/dev/null; command -v sshd >/dev/null
install -d -m 0700 "$state"
printf '%s\n' "$intent" > "$state/intent"
if [[ ! -e $state/network-prepared ]]; then
  cp -a /etc/network/interfaces "$state/interfaces.before"
  {
    printf '%s\n' 'auto lo' 'iface lo inet loopback' '' "auto $host_nic" "iface $host_nic inet static" "    address $address/24"
    if [[ -n $nat_nic ]]; then printf '%s\n' '' "auto $nat_nic" "iface $nat_nic inet dhcp"; fi
    if $segmented; then
      case "$target" in
        atlas-gw)
          printf '%s\n' '' "auto $srv_nic" "iface $srv_nic inet static" '    address 192.168.77.254/24' '' "auto $cli_nic" "iface $cli_nic inet static" '    address 192.168.78.254/24';;
        atlas-srv)
          printf '%s\n' '' "auto $srv_nic" "iface $srv_nic inet static" '    address 192.168.77.10/24' '    gateway 192.168.77.254';;
        atlas-cli)
          printf '%s\n' '' "auto $cli_nic" "iface $cli_nic inet static" '    address 192.168.78.20/24' '    gateway 192.168.78.254';;
      esac
    fi
  } > /etc/network/interfaces
  touch "$state/network-prepared"
fi
if ! id "$admin" >/dev/null 2>&1; then useradd --create-home --shell /bin/bash "$admin"; fi
[[ $(id -u "$admin") -ne 0 ]] || fail 'Compte admin ne doit pas être UID 0'
usermod --lock "$admin"
admin_home=$(getent passwd "$admin" | cut -d: -f6)
[[ $admin_home == /home/atlasadmin && ! -L $admin_home && ! -L $admin_home/.ssh && ! -L $admin_home/.ssh/authorized_keys ]] || fail 'Home admin inattendu'
install -d -o "$admin" -g "$(id -gn "$admin")" -m 0700 "$admin_home/.ssh"
printf '%s %s\n' "$keytype" "$keydata" > "$state/authorized_keys.new"
install -o "$admin" -g "$(id -gn "$admin")" -m 0600 "$state/authorized_keys.new" "$admin_home/.ssh/authorized_keys"
rm "$state/authorized_keys.new"
printf '%s ALL=(ALL:ALL) NOPASSWD: ALL\n' "$admin" > "$state/sudoers.new"
chmod 0440 "$state/sudoers.new"; visudo -cf "$state/sudoers.new"
install -o root -g root -m 0440 "$state/sudoers.new" /etc/sudoers.d/atlasadmin
rm "$state/sudoers.new"
printf '%s\n' "$target" > /etc/hostname
hostname "$target"
if grep -q '^127\.0\.1\.1[[:space:]]' /etc/hosts; then
  sed -i "s/^127\.0\.1\.1[[:space:]].*/127.0.1.1 $target/" /etc/hosts
else printf '127.0.1.1 %s\n' "$target" >> /etc/hosts; fi
# Put the lab's key-only policy first: sshd uses the first obtained value.
install -d -m 0755 /etc/ssh/sshd_config.d
cat > /etc/ssh/sshd_config.d/00-atlas-bootstrap.conf <<'SSH'
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
AuthenticationMethods publickey
SSH
if ! head -n 1 /etc/ssh/sshd_config | grep -qx 'Include /etc/ssh/sshd_config.d/00-atlas-bootstrap.conf'; then
  cp -a /etc/ssh/sshd_config "$state/sshd_config.before"
  { printf '%s\n' 'Include /etc/ssh/sshd_config.d/00-atlas-bootstrap.conf'; cat "$state/sshd_config.before"; } > /etc/ssh/sshd_config
fi
install -d -m 0755 /run/sshd
sshd -t
sshd -T -C "user=$admin,host=$target,addr=192.168.56.1" | grep -x 'pubkeyauthentication yes' >/dev/null || fail 'sshd refuse les clés publiques'
if [[ ! -e $state/identity.done ]]; then
  # Separate checkpoint makes retries retain the new identity even after service failure.
  rm -f /etc/machine-id /var/lib/dbus/machine-id
  systemd-machine-id-setup
  install -d /var/lib/dbus
  ln -s /etc/machine-id /var/lib/dbus/machine-id
  rm -f /etc/ssh/ssh_host_*_key /etc/ssh/ssh_host_*_key.pub
  ssh-keygen -A
  touch "$state/identity.done"
fi
sshd -t
systemctl enable ssh
systemctl restart ssh
printf '%s\n' "$target" > "$state/managed"
chown root:root "$state/managed"
chmod 0600 "$state/managed"
printf 'Bootstrap préparé. Empreintes hôte à vérifier depuis la console :\n'
for pub in /etc/ssh/ssh_host_*_key.pub; do ssh-keygen -lf "$pub" -E sha256; done
printf 'Redémarrer cet invité depuis sa console pour appliquer réseau et identité. Puis vérifier la clé hôte avant toute connexion.\n'
