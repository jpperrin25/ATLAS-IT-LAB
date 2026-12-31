# Sauvegarde et restauration V2

Aucune sauvegarde, restauration ni somme de données restaurées n’a été vérifiée
ici. La recette réseau n’exécute aucune restauration ni modification de production.

1. Choisir un support externe avec assez d’espace. Contrôler son montage réel,
   sa source et sa destination avec `findmnt` ; ne jamais accepter silencieusement
   un répertoire du disque système si le support est absent. Configurer Restic
   selon les variables du rôle backup et un fichier de mot de passe root 0600,
   hors dépôt. Ne pas afficher le mot de passe ou le publier dans une preuve.
2. Créer sur une VM de recette un petit fichier témoin non sensible inclus dans
   les sources sauvegardées. Calculer son SHA256 avant sauvegarde et enregistrer
   cette empreinte hors du jeu restauré. Sauvegarder configuration et témoin,
   noter l’identifiant exact du snapshot Restic et le résultat de `restic check`.
3. Choisir un répertoire neuf et isolé de restauration, sans lien vers `/etc` ni
   service actif. Restaurer explicitement l’identifiant choisi dans ce répertoire
   avec les mêmes paramètres de dépôt et fichier de mot de passe. Ne pas utiliser
   `/` comme cible, ni remplacer les fichiers actifs pendant cet essai.
4. Calculer le SHA256 du témoin restauré et le comparer à l’empreinte initiale.
   Vérifier aussi arborescence, contenu, propriétaires et droits des configurations.
   Une archive lisible ou un statut de tâche réussi ne suffit pas à valider une
   restauration. Consigner identifiant, date, commandes expurgées et comparaisons.
5. La remise en service est une action distincte : isoler une VM reconstruite,
   restaurer les fichiers choisis, valider syntaxe Nginx/DNS/nftables avant
   activation, puis exécuter DNS, HTTP et SSH. Prévoir console et retour arrière.
   Une restauration de données n’installe pas automatiquement les paquets.

Ne jamais exécuter `forget --prune`, supprimer un snapshot, retirer un disque ou
remplacer la production dans cette procédure. La politique de rétention doit
être approuvée séparément après une restauration probante. Les snapshots
VirtualBox ne protègent pas d’une perte de l’hôte ; consulter aussi le runbook
historique d’archivage pour les cinq anciennes VM et tous leurs disques parents.

## Exemple manuel sur l’invité de recette

Après autorisation séparée, en session root sur la VM isolée, adapter les chemins
au montage réellement vérifié. Les variables Ansible correspondantes sont
`atlas_backup_mount`, `atlas_backup_repository` et `atlas_backup_password_file`.
Ce bloc est un exemple futur, non exécuté ; ne pas le copier sans vérifier le
support et l’absence de dépôt préexistant à initialiser.

```sh
export RESTIC_REPOSITORY=/mnt/atlas-backup/restic
export RESTIC_PASSWORD_FILE=/etc/atlas-it-lab/restic-password
mountpoint -q /mnt/atlas-backup
findmnt --target /mnt/atlas-backup
# Initialisation unique seulement pour un dépôt neuf choisi : restic init
printf 'atlas-restoration-fixture-v2\n' > /var/www/atlas-intranet/restore-fixture.txt
sha256sum /var/www/atlas-intranet/restore-fixture.txt > /root/atlas-fixture.sha256
/usr/local/sbin/atlas-backup
restic snapshots --tag atlas-it-lab
restic check
# Remplacer par l’identifiant exact sélectionné, jamais « latest » sans contrôle.
RESTORE_SNAPSHOT=IDENTIFIANT_A_REMPLACER
RESTORE_TARGET=$(mktemp -d /var/tmp/atlas-restore.XXXXXXXX)
restic restore "$RESTORE_SNAPSHOT" --target "$RESTORE_TARGET"
expected=$(cut -d ' ' -f 1 /root/atlas-fixture.sha256)
actual=$(sha256sum "$RESTORE_TARGET/var/www/atlas-intranet/restore-fixture.txt" | cut -d ' ' -f 1)
test "$expected" = "$actual"
printf 'SHA256 témoin validé dans %s\n' "$RESTORE_TARGET"
```

Exécuter chaque étape avec arrêt immédiat sur erreur (`set -eu` dans un script),
conserver la cible pour inspection, puis relire les preuves. Le fichier témoin
est public sur cette VM de recette : ne jamais y mettre de données sensibles.

## Démarrage autonome — option sauvegarde locale (V3)

À réaliser seulement après la réussite du parcours local `QUICKSTART.md`.
Ajouter au serveur ATLAS un **nouveau VDI vide** dédié (2 Gio minimum pour ce
lab) dans VirtualBox. Laisser les disques système existants intacts. Le mode
`writethrough` évite qu'un retour de snapshot système affecte ce dépôt. À la
console root du serveur, identifier sans ambiguïté le nouveau disque avec
`lsblk -o NAME,SIZE,TYPE,FSTYPE,UUID,MOUNTPOINTS`, vérifier qu'il est vide et
non monté, puis le partitionner/formater en ext4 manuellement. Ne jamais
réutiliser une commande mkfs avec un nom de périphérique supposé. Monter par
son UUID sous `/mnt/atlas-backup` et rendre le montage persistant dans `fstab`.
Vérifier le montage avec `findmnt` et `mountpoint`, et vérifier que ce système
de fichiers est distinct de celui de `/var/www/atlas-intranet`.

À la console root du même serveur, créer un secret dédié et initialiser
**uniquement un dépôt neuf** (si un dépôt existe, ne pas réinitialiser) :

```bash
apt-get install -y restic
mountpoint -q /mnt/atlas-backup || exit 1
install -d -m 0700 /etc/atlas-it-lab
# Ne pas écraser un secret existant. Saisir une passphrase propre au lecteur.
test ! -e /etc/atlas-it-lab/restic-password || exit 1
(umask 077; read -rsp 'Mot de passe Restic : ' password; printf '\n'; \
  test -n "$password" && printf '%s\n' "$password" > /etc/atlas-it-lab/restic-password)
export RESTIC_REPOSITORY=/mnt/atlas-backup/restic
export RESTIC_PASSWORD_FILE=/etc/atlas-it-lab/restic-password
test -s "$RESTIC_PASSWORD_FILE" && test ! -e "$RESTIC_REPOSITORY" && restic init
```

Sur le contrôleur, reprendre le venv et sa configuration `.env`, puis :

```bash
make deploy PROFILE=segmented CONFIRM=ATLAS-IT-LAB BACKUP=yes \
  ARGS='--limit atlas-srv -e atlas_backup_mount=/mnt/atlas-backup -e atlas_backup_repository=/mnt/atlas-backup/restic'
```

Revenir en SSH au serveur dédié, exécuter `sudo /usr/local/sbin/atlas-backup`,
contrôler le snapshot et effectuer la restauration isolée ci-dessus. La
passphrase doit être conservée dans un emplacement sécurisé indépendant du
dépôt. L'option Azure demeure séparée : aucun SAS ni mot de passe n'est fourni
par l'archive source.
