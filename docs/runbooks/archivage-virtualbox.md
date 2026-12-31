# Anciennes VM — archivage et restauration

## État et inventaire à conserver

Aucune VM n’est supprimée ou modifiée. Les cinq VM sont non actives ; l’une
est dans l’état `saved`, ce qui diffère d’un arrêt complet. Ne pas exécuter
`discardstate` et ne pas reprendre cette VM sans accord. Son état mémoire
et les états mémoire des snapshots doivent être préservés.

Pour chaque UUID relevé dans `VBoxManage list vms`, exécuter manuellement :

```bash
VBoxManage showvminfo "UUID_A_REMPLACER" --machinereadable
VBoxManage snapshot "UUID_A_REMPLACER" list --details
VBoxManage showmediuminfo disk "UUID_DISQUE_A_REMPLACER"
```

Relever fichier `.vbox`, répertoire de snapshots, fichiers `.sav`, logs utiles,
disque courant et chaque parent jusqu’à la base. Contrôler aussi les disques
partagés, attachés hors dossier, supports amovibles, dossiers partagés et liens
symboliques. Un UUID parent présent dans la liste n’est pas une preuve d’intégrité
des blocs ni de restaurabilité. Chaque fichier partagé entre plusieurs VM doit
être préservé tant qu’une VM ou un snapshot en dépend.

## Préparer une archive complète sans toucher à la source

1. Choisir un stockage externe fiable, hors dépôt, avec espace suffisant et
   droits privés. Refaire `df -h` sur cette destination. Le volume estimé des
   dossiers actuels est 20,61 Gio alloués ; prévoir au moins 30 Gio disponibles
   pour les dossiers VM seuls, ajouter les supports optiques externes à conserver,
   davantage si les fichiers creux sont matérialisés, et encore
   une copie de travail pour l’essai de restauration. Recalculer avant copie.
2. Utiliser l’inventaire privé préparé dans `private/mission-02/`, puis le compléter
   pour les dépendances externes. Le fichier `archive-plan.json` indique ce qui
   a été repéré et ce qui reste à vérifier. Aucun de ces fichiers ne va dans Git.
3. Vérifier qu’aucune VM ne tourne et que les sources ne changent pas pendant
   la copie. Ne pas arrêter arbitrairement une VM. Préserver la VM `saved`
   telle quelle, y compris `.sav`, `.vbox`, snapshots et disques parents.
4. Copier les cinq dossiers complets et toutes les dépendances externes dans
   une destination neuve, sans `--delete`, en préservant la structure et les
   fichiers creux. Les commandes ci-dessous sont un gabarit à adapter, pas un
   script automatique. Ne jamais prendre la source comme destination.

```bash
# Remplacer les chemins ; le parent doit exister sur le stockage externe.
(
set -euo pipefail
umask 077
SOURCE_DIR='/chemin/absolu/VM-source'
EXTERNAL_MOUNT='/media/disque-externe'
ARCHIVE_PARENT='/media/disque-externe/atlas-archive'
test -d "$SOURCE_DIR"
mountpoint --quiet "$EXTERNAL_MOUNT"
test -d "$ARCHIVE_PARENT"
SOURCE_DIR=$(realpath -- "$SOURCE_DIR")
EXTERNAL_MOUNT=$(realpath -- "$EXTERNAL_MOUNT")
ARCHIVE_PARENT=$(realpath -- "$ARCHIVE_PARENT")
case "$ARCHIVE_PARENT/" in
  "$EXTERNAL_MOUNT/"*) ;;
  *) echo 'Destination hors montage externe : refus' >&2; exit 1 ;;
esac
case "$ARCHIVE_PARENT/" in
  "$SOURCE_DIR/"*) echo 'Destination dans la source : refus' >&2; exit 1 ;;
esac
case "$SOURCE_DIR/" in
  "$ARCHIVE_PARENT/"*) echo 'Source dans la destination : refus' >&2; exit 1 ;;
esac
ARCHIVE_DIR=$(mktemp -d -- "$ARCHIVE_PARENT/vm-copy.XXXXXXXX")
mkdir -- "$ARCHIVE_DIR/payload"
rsync --archive --hard-links --sparse -- "$SOURCE_DIR/" "$ARCHIVE_DIR/payload/"
# Sortie vide + code 0 : aucune différence de contenu/métadonnées détectée.
rsync --archive --hard-links --checksum --dry-run --itemize-changes \
  -- "$SOURCE_DIR/" "$ARCHIVE_DIR/payload/"
# Manifeste de l’archive, sans nom de fichier privé affiché publiquement.
(cd "$ARCHIVE_DIR/payload" && find . -type f -print0 \
  | sort -z | xargs -0 -r sha256sum > "$ARCHIVE_DIR/SHA256SUMS")
(cd "$ARCHIVE_DIR/payload" && sha256sum --check ../SHA256SUMS)
)
```

Répéter pour chaque dépendance située hors dossier ; faire correspondre les
chemins dans une table de restauration. Conserver les liens et sauvegarder
séparément leurs cibles. Le registre global VirtualBox peut être copié comme
référence privée, mais ne doit pas être restauré aveuglément par-dessus celui
de l’hôte. Vérifier le manifeste après démontage/remontage du disque externe.
Un export OVA seul ne garantit pas la conservation de l’arbre de snapshots et
des états mémoire : il ne suffit pas pour l’archivage complet demandé.

## Vérifier la restauration avant toute suppression

Sur un autre hôte compatible, ou sous un compte dédié avec son propre registre
VirtualBox, copier l’archive vers un répertoire de travail distinct. Ne jamais
modifier l’unique archive. Ajuster les chemins absolus sur cette copie seulement.
Déconnecter toutes les cartes réseau et les dossiers partagés avant le test ;
les VM peuvent contenir d’anciens accès à des systèmes extérieurs.
Le rétablissement d’un snapshot peut réactiver sa configuration réseau et ses
partages. Isoler aussi le poste de restauration des réseaux externes/VPN et
des dossiers sensibles pendant tout le test, y compris chaque restauration de
snapshot. Si un état `saved` empêche de modifier les paramètres, utiliser un
poste de test déconnecté et dépourvu de ces partages ; ne pas supprimer l’état
sauvegardé pour contourner cette limite.
Enregistrer la copie du `.vbox`, inspecter les médias et la totalité des snapshots,
puis démarrer seulement avec accord et mémoire disponible. Vérifier les fichiers
attendus dans l’invité, tester un snapshot représentatif et documenter le résultat.
La reprise d’un état sauvegardé peut dépendre de la version VirtualBox et du CPU :
une impossibilité de reprise doit être résolue sans supprimer l’état original.

La suppression reste interdite tant que manquent : copie complète, contrôle des
sommes, dépendances validées, essai de restauration réussi, vérification qu’aucune
autre VM n’utilise les disques, et autorisation explicite portant sur la VM exacte.
Aucune commande de suppression n’est fournie ni exécutée pendant cette mission.

Référence : [manuel Oracle VirtualBox 7.2](https://docs.oracle.com/en/virtualization/virtualbox/7.2/user/vboxmanage.html).
