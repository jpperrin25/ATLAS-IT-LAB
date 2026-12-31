#!/usr/bin/env bash
# Read-only network probes; never provisions, deploys or restores.
# Remote expressions must expand on the guest, not on the controller.
# shellcheck disable=SC2016
set -euo pipefail
profile=light
apply=false
confirm=''
while (($#)); do
  case "$1" in
    --profile) [[ $# -ge 2 ]] || exit 64; profile=$2; shift 2 ;;
    --apply) apply=true; shift ;;
    --confirm) [[ $# -ge 2 ]] || exit 64; confirm=$2; shift 2 ;;
    *) printf 'Argument inconnu : %s\n' "$1" >&2; exit 64 ;;
  esac
done
[[ $profile == light || $profile == full || $profile == segmented ]] || { echo 'Profil light, full ou segmented requis.' >&2; exit 64; }
printf 'Recette %s : SSH strict, DNS et HTTP depuis Ubuntu' "$profile"
[[ $profile == light ]] || printf ' et atlas-cli'
[[ $profile != segmented ]] || printf ' via gateway, LAN serveur et LAN client distincts'
printf '.\n'
echo 'Manuel : filtrage depuis réseau interdit, restauration SHA256, idempotence, reconstruction indépendante.'
if ! $apply; then
  echo 'PLAN uniquement. Exécution : --apply --confirm ATLAS-IT-LAB --profile light|full|segmented'
  exit 0
fi
[[ $confirm == ATLAS-IT-LAB ]] || { echo 'Confirmation explicite requise.' >&2; exit 64; }
for command in ssh timeout dig curl; do
  command -v "$command" >/dev/null || { printf 'Outil manquant : %s\n' "$command" >&2; exit 69; }
done
key=${ATLAS_SSH_KEY:-${HOME}/.ssh/atlas_it_lab}
known=${ATLAS_KNOWN_HOSTS_FILE:-${HOME}/.ssh/atlas_it_lab_known_hosts}
[[ -r $key && -s $known ]] || { echo 'Clé et known_hosts vérifiés en console requis.' >&2; exit 66; }
ssh_options=(-i "$key" -o "UserKnownHostsFile=$known" -o GlobalKnownHostsFile=/dev/null -o StrictHostKeyChecking=yes -o BatchMode=yes -o ConnectTimeout=5 -o IdentitiesOnly=yes)
probe_ssh() {
  timeout 15 ssh "${ssh_options[@]}" "atlasadmin@$1" "$2"
}
if [[ $profile == segmented ]]; then
  probe_ssh 192.168.56.30 'test "$(hostname)" = atlas-gw && test "$(sudo -n cat /etc/atlas-it-lab/managed)" = atlas-gw && test "$(/usr/sbin/sysctl -n net.ipv4.ip_forward)" = 1'
  probe_ssh 192.168.56.10 'test "$(hostname)" = atlas-srv && test "$(sudo -n cat /etc/atlas-it-lab/managed)" = atlas-srv && test "$(/usr/sbin/sysctl -n net.ipv4.ip_forward)" = 0'
  probe_ssh 192.168.56.20 'test "$(hostname)" = atlas-cli && test "$(sudo -n cat /etc/atlas-it-lab/managed)" = atlas-cli && test "$(/usr/sbin/sysctl -n net.ipv4.ip_forward)" = 0'
  probe_ssh 192.168.56.20 'ip -4 route get 192.168.77.10 | grep -qw "192.168.78.254"'
  probe_ssh 192.168.56.20 'test "$(dig +time=2 +tries=1 +short @192.168.77.10 intranet.atlas.test A)" = 192.168.77.10'
  probe_ssh 192.168.56.20 'test "$(curl --silent --show-error --output /dev/null --write-out "%{http_code}" --connect-timeout 3 --max-time 8 --noproxy "*" --resolve intranet.atlas.test:80:192.168.77.10 http://intranet.atlas.test/)" = 200'
  probe_ssh 192.168.56.20 'if timeout 3 bash -c "exec 3<>/dev/tcp/192.168.77.10/22"; then exit 1; else exit 0; fi'
  echo 'PASS : SSH sur gestion, routage client via gateway, DNS et HTTP sur LAN ; SSH data refusé.'
  echo 'SKIP : absence exposition WAN, restauration, idempotence et reconstruction : preuves indépendantes requises.'
  echo 'Recette complète NON VALIDÉE ; statut 2 = partielle, pas un succès global.'
  exit 2
fi
probe_ssh 192.168.56.10 'test "$(hostname)" = atlas-srv && test "$(sudo -n cat /etc/atlas-it-lab/managed)" = atlas-srv'
answer=$(timeout 8 dig +time=2 +tries=1 +short @192.168.56.10 intranet.atlas.test A)
[[ $answer == 192.168.56.10 ]] || { echo 'Échec DNS : réponse inattendue.' >&2; exit 1; }
http_code=$(timeout 10 curl --silent --show-error --output /dev/null --write-out '%{http_code}' --connect-timeout 3 --max-time 8 --noproxy '*' --resolve intranet.atlas.test:80:192.168.56.10 http://intranet.atlas.test/)
[[ $http_code == 200 ]] || { echo 'Échec HTTP : statut attendu 200.' >&2; exit 1; }
if [[ $profile == full ]]; then
  probe_ssh 192.168.56.20 'test "$(hostname)" = atlas-cli && test "$(sudo -n cat /etc/atlas-it-lab/managed)" = atlas-cli'
  probe_ssh 192.168.56.20 'command -v dig >/dev/null && command -v curl >/dev/null && test "$(dig +time=2 +tries=1 +short @192.168.56.10 intranet.atlas.test A)" = 192.168.56.10 && test "$(curl --silent --show-error --output /dev/null --write-out "%{http_code}" --connect-timeout 3 --max-time 8 --noproxy "*" --resolve intranet.atlas.test:80:192.168.56.10 http://intranet.atlas.test/)" = 200'
fi
echo 'PASS : sondes positives SSH/DNS/HTTP du profil sélectionné.'
echo 'SKIP : filtrage négatif, aucune vue indépendante sur un réseau interdit.'
echo 'SKIP : restauration, idempotence et reconstruction : preuves manuelles requises.'
echo 'Recette complète NON VALIDÉE ; statut 2 = partielle, pas un succès global.'
exit 2
