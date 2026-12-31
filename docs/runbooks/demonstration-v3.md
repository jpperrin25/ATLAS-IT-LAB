# Démonstration V3 — 8 minutes

**Objectif :** montrer comment une infrastructure de PME peut être mise en service,
sécurisée et maintenue de manière reproductible. Il s'agit d'un lab personnel,
pas de l'environnement interne de l'entreprise.

## 1 — Architecture (1 min)

Présenter la gateway, le LAN serveur, le LAN client et le réseau de gestion.
Le contrôleur Ubuntu utilise Ansible et SSH par clé. Les clients n'atteignent
le DNS et le HTTP du serveur qu'en passant par la gateway. Les rôles sont
versionnés ; le serveur n'est pas administré par le LAN de données.

## 2 — Démonstration sur le lab fonctionnel (3 min)

Démarrer les trois VM normales, et uniquement celles-ci, si la RAM le permet.
`ATLAS-GW-FRESH`, `ATLAS-SRV-FRESH` et `ATLAS-CLI-FRESH` doivent être éteintes.

```bash
source .venv/bin/activate
make test PROFILE=segmented ARGS="--apply --confirm ATLAS-IT-LAB"
```

La recette réseau s'achève volontairement avec le code 2 après les assertions
réussies et indique les limites de ses tests. Lire la preuve `PASS`.
Sur le client via SSH, exécuter `/usr/local/sbin/atlas-client`, puis montrer le
contenu HTTP via `curl --resolve intranet.atlas.test:80:192.168.77.10
http://intranet.atlas.test/` et la requête `dig @192.168.77.10 intranet.atlas.test`.
Montrer `changed=0` sur un second passage (lancer pendant l'explication) :

```bash
make deploy PROFILE=segmented CONFIRM=ATLAS-IT-LAB ARGS="--limit atlas-gw"
```

## 3 — Exploitation et restauration (2 min)

Les [preuves datées](../evidence/2026-12-31-recette-v3.md) résument trois incidents
déjà testés. Pour la démo, arrêter et redémarrer Nginx uniquement dans le lab,
avec un retour arrière temporisé. La sonde client doit distinguer HTTP et DNS.
Montrer `restic snapshots`, `restic check` et la comparaison d'empreinte du témoin
restauré. Ne jamais afficher le mot de passe Restic et ne jamais restaurer sur `/`.

## 4 — Repartir d'un bootstrap vierge (2 min ou séquence séparée)

Éteindre les trois VM normales. Ne jamais démarrer simultanément les deux labs
car les IP pédagogiques sont identiques. Démarrer `ATLAS-GW-FRESH` puis
`ATLAS-SRV-FRESH` puis `ATLAS-CLI-FRESH` (snapshots `00-BOOTSTRAP-SSH`). La clé de confiance distincte
`~/.ssh/atlas_it_lab_fresh_known_hosts` doit avoir été vérifiée par un canal de confiance avant déploiement. Pour une nouvelle Debian, utiliser la console.
Si ces VM ne sont pas disponibles chez le lecteur, reconstruire avec le guide
[bootstrap V3](bootstrap-v3.md) et établir ses propres clés.

```bash
source .venv/bin/activate
make deploy PROFILE=segmented CONFIRM=ATLAS-IT-LAB \
  KNOWN_HOSTS="$HOME/.ssh/atlas_it_lab_fresh_known_hosts" ARGS="--limit atlas-gw"
make deploy PROFILE=segmented CONFIRM=ATLAS-IT-LAB \
  KNOWN_HOSTS="$HOME/.ssh/atlas_it_lab_fresh_known_hosts" ARGS="--limit atlas-srv"
make deploy PROFILE=segmented CONFIRM=ATLAS-IT-LAB \
  KNOWN_HOSTS="$HOME/.ssh/atlas_it_lab_fresh_known_hosts" ARGS="--limit atlas-cli"
# Rejouer chaque commande, puis tester le flux client → gateway → serveur.
make test PROFILE=segmented KNOWN_HOSTS="$HOME/.ssh/atlas_it_lab_fresh_known_hosts" \
  ARGS="--apply --confirm ATLAS-IT-LAB"
```

Les trois FRESH ont été reconstruites ensemble et ont confirmé l’idempotence (`changed=0` pour les trois). Après la démonstration, éteindre les trois clones, restaurer uniquement leurs snapshots de bootstrap si une nouvelle démonstration est prévue, puis redémarrer le lab normal. En cas d'ARP obsolète
après le changement de lab, attendre le renouvellement des voisins et retester
SSH ; ne jamais désactiver la vérification d'empreintes pour gagner du temps.

## 5 — Extension hybride (facultative)

Présenter la preuve de copie Restic sur Azure et la restauration vérifiée par SHA256. Ne pas montrer de secret ; renouveler le SAS de 24 h avant un test live. Le plugin privé ATLAS renvoie seulement l’état des VM, leur identité SSH publique et les preuves historiques ; un test des trois appels a réussi via ChatGPT. Le HP doit rester allumé et le runtime prêt.

**À expliquer :** différence entre image Docker et playbook Ansible,
idempotence, principe du moindre privilège, routage/NAT, supervision active,
RPO/RTO, différence entre snapshot local et sauvegarde hors site.
