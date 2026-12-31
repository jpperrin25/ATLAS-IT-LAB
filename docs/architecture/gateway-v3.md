# V3 — Réseau segmenté avec gateway

Décision de reprise du 31/12 : conserver les trois machines SysAdmin d'origine
(client, serveur et gateway) et préparer un laboratoire Ansible distinct, sur
lequel le contrôleur Ubuntu reste extérieur aux invités. Ni restauration ni
clonage ni modification des VM de l'école par ce chantier code.

## Topologie cible

```mermaid
flowchart LR
  H[Ubuntu / Ansible .56.1] --- M[Host-only 192.168.56.0/24]
  M --- G[ATLAS-GW .56.30]
  M --- S[ATLAS-SRV .56.10]
  M --- C[ATLAS-CLI .56.20]
  G --> N[NAT VirtualBox]
  G --- A[atlas-server-lan .77.0/24]
  G --- B[atlas-client-lan .78.0/24]
  A --- S
  B --- C
```

Le réseau d'administration (.1 contrôleur, .30 gateway, .10 serveur, .20 client) sert uniquement au SSH depuis Ubuntu (filtrage à
la source et à l'interface). Les deux LAN internes sont sans NAT direct ;
le client accède au DNS et à l'intranet du serveur *via* le routeur.
La gateway porte le NAT sortant limité, le routage IPv4 et un filtrage
forward par défaut drop. Autoriser les connexions établies, client→serveur
DNS/HTTP et les mises à jour explicitement autorisées. Aucun port entrant
public, bridge, transfert via interface de gestion, ni routage IPv6.
Pas de services d'administration exposés sur WAN. Les règles et routes
doivent être vérifiées sur les nouvelles VM avant application.
L’adressage présenté est celui vérifié sur le lab local ; le contrôler avant toute reconstruction ailleurs.

## Sources et préservation

| Machine originale | Snapshot observé | Utilisation |
| --- | --- | --- |
| vm-server | DAY03-BASE-DEBIAN13 | Référence Debian serveur (DHCP/SSH déjà configurés) |
| vm-client (saved) | DAY02-EX00-EX06-VALIDES | Référence XFCE ; ne pas écraser état sauvegardé |
| vm-gateway | 01 - Debian Gateway - Installation propre ; DAY04-VALIDE | Référence installation vierge et réseau validé |
| DAY05-ANSIBLE-SERVER | DAY05-00-DEBIAN-FRESH | Modèle privilégié pour les nouveaux clones indépendants |

Vérification en console obligatoire : le nom d'un snapshot ne prouve pas sa
minimalité. Préserver la source ; trois nouveaux invités ont été clonés de la base fraîche validée, et trois clones FRESH distincts gateway/serveur/client servent à la démonstration (six VM au total, jamais actives simultanément) ; les VM historiques sont préservées. Si un clone de snapshot
historique est utilisé, auditer les services et identités préexistants.
Ne jamais démarrer simultanément une copie non régénérée sur le réseau
d'origine.

## État de validation et étapes suivantes

`make plan-gateway` présente le manifeste versionné
[infrastructure/virtualbox/segmented.yml](../../infrastructure/virtualbox/segmented.yml).
Il ne crée ni ne reconfigure les machines. Les profils V2 light/full restent
fonctionnels comme première recette indépendante ; ne pas exécuter leur
bootstrap ou leur playbook sur la topologie V3, qui exige une configuration
réseau dédiée (en particulier pas de NAT sur serveur/client).

Le bootstrap V3, l'inventaire segmented et les rôles Ansible sont maintenant préparés. Le provisioning V3 reste manuel (guide [bootstrap V3](../runbooks/bootstrap-v3.md)). Les validations réalisées incluent interfaces/MAC, routes par défaut via GW,
SSH sur gestion seulement, flux DNS/HTTP client→serveur, blocage SSH data,
absence de redirection NAT déclarée et restauration après incident. Une vue WAN
externe reste à valider. Le déploiement réel de la gateway, des services et des trois VM a été vérifié le 31/12 ; voir [preuves V3](../evidence/2026-12-31-recette-v3.md). Le failover et la haute disponibilité ne sont pas implémentés. Budget proposé : 2304 Mio de RAM invités et ≥5376 Mio de
RAM disponible avant leur lancement simultané. Le HP ne disposait que
d'environ 1,8 Gio le 31/12 : exécuter les validations séquentiellement.

## Extension hybride validée

La sauvegarde Restic chiffrée est copiée vers un compte Azure Blob privé dédié et a été restaurée. Un observateur MCP local expose trois outils sans argument au workspace ChatGPT privé via tunnel sortant. Aucun port de service n’est publié sur Internet ; aucune VM cloud ni VPN n’a été déployé. Voir [recette V3](../evidence/2026-12-31-recette-v3.md), [Restic Azure](../runbooks/restic-azure.md) et [MCP](../../services/mcp/README.md).
