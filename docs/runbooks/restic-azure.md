# Sauvegarde hors site — Restic et Azure Blob

## Architecture et contrôle d’accès

Le disque VDI local contient le dépôt de sauvegarde chiffré. Une **copie Restic**
d'un snapshot vérifié vers un conteneur Blob dédié constitue la copie hors site.
L'environnement cloud est isolé des autres projets et ne contient que les données
de démonstration du lab. StorageV2 Standard LRS, TLS 1.2+, HTTPS, accès anonyme et
Shared Key désactivés, pare-feu `Deny` par défaut, seule l'IP de sortie autorisée.
Suppression réversible des blobs/conteneurs pendant sept jours.

L'accès utilisateur Microsoft Entra au stockage est limité au compte ATLAS.
Le SAS de délégation utilisateur est limité au conteneur, à HTTPS, à l'IP de
sortie et à 24 h. Le droit `delete` est nécessaire à Restic pour libérer ses
fichiers de verrouillage ; aucune purge de sauvegarde n'est exécutée. Le mot de
passe Restic du dépôt distant est distinct ; les secrets de récupération sont
conservés en mode 0600 hors dépôt et hors arborescences sauvegardées.

Le service local quotidien reste indépendant. La copie Azure est une opération
manuelle bornée et vérifiée : **pas de réplication automatique permanente**
ni de secret Azure publié. Renouveler le SAS avant une démonstration ultérieure
ou mettre en place une identité de workload dédiée avec revue de sécurité.

## Binaire Restic

Le paquet Debian 0.18.0 utilisé pour le dépôt local est compilé sans backend
Azure (`invalid backend`). Pour la copie hors site, installer en parallèle le
binaire officiel de la même version, vérifier son empreinte sur les
[assets de la release](https://github.com/restic/restic/releases/tag/v0.18.0),
puis vérifier que `restic options` contient les options Azure. Ne pas remplacer
le binaire géré par APT pour le service local.

## Opérations

Se connecter au serveur avec l'accès local établi. Vérifier le montage externe,
le conteneur neuf ou l'identité du dépôt existant et la validité du SAS. Les
fichiers SAS et mot de passe ci-dessous sont provisionnés hors Git par un
canal sécurisé ; ne jamais les afficher. `init` ne s'exécute qu'à la création.

```bash
# Console root du serveur de lab uniquement.
export AZURE_ACCOUNT_NAME=COMPTE_ATLAS
export AZURE_ACCOUNT_SAS="$(cat /root/.config/atlas-restic/azure.sas)"
export RESTIC_REPOSITORY=azure:atlas-restic:/lab
export RESTIC_PASSWORD_FILE=/root/.config/atlas-restic/cloud-password
mountpoint -q /mnt/atlas-backup
/usr/local/bin/restic-azure init --from-repo /mnt/atlas-backup/restic \
  --from-password-file /etc/atlas-it-lab/restic-password --copy-chunker-params
# Utiliser un identifiant local exactement vérifié.
/usr/local/bin/restic-azure copy --from-repo /mnt/atlas-backup/restic \
  --from-password-file /etc/atlas-it-lab/restic-password SNAPSHOT_LOCAL
/usr/local/bin/restic-azure snapshots --tag atlas-it-lab
/usr/local/bin/restic-azure check --read-data
# Restaurer avec l'identifiant distant constaté et une cible neuve.
```

Documentation : [Restic backend Azure](https://restic.readthedocs.io/en/v0.18.0/030_preparing_a_new_repo.html),
[Restic copy](https://restic.readthedocs.io/en/v0.18.1/045_working_with_repos.html),
[SAS Entra à portée limitée](https://learn.microsoft.com/en-us/azure/storage/common/storage-sas-overview).

## Résultat du 31/12/2026

- Compte et conteneur Azure privés dédiés, Shared Key et accès anonyme désactivés.
- Règle IP Cloud Shell temporaire supprimée ; une seule IP de sortie autorisée.
- Binaire officiel 0.18.0 vérifié SHA256 ; backend Azure présent.
- Snapshot local `e9a3fa9b` copié dans le dépôt Azure chiffré `e468a272d8` :
  snapshot distant `fcab46b3`, 32,461 Kio de données, 2 packs.
- `restic check --read-data` : aucune erreur ; restauration du fichier témoin
  depuis **Azure** dans une cible isolée, SHA256 identique à l'original :
  `8002685292d74f90562f948008c414af52a6c5e5ee4d067ebaa4944db4390c3e`.
- SAS de démonstration expirant le 1er janvier 2027 ; aucun jeton ni secret dans
  le dépôt Git, aucune permission nouvelle sur l'autre infrastructure cloud.
