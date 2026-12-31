# Bootstrap V2 des nouveaux clones Debian

État de Mission02V2 : automatisation préparée, **aucun déploiement réel autorisé**. Les commandes d'application ci-dessous sont une procédure future à effectuer uniquement après autorisation de déploiement. Ne pas les exécuter pour valider cette mission.

Le bootstrap est exécuté manuellement depuis la console VirtualBox **root du nouveau clone indépendant**, jamais sur Ubuntu, jamais sur une VM Debian d'origine, jamais par SSH. Il installe uniquement `openssh-server`, `python3`, `sudo`, `ca-certificates` si nécessaire ; Ansible reste sur le contrôleur Ubuntu.

## Préparer les informations sans modifier l'invité

Conserver le nom/UUID des VM originales. Dans les informations VirtualBox du **nouveau clone**, relever son UUID matériel (hardware UUID), sa MAC NAT et sa MAC host-only. L'UUID matériel peut différer de l'UUID d'enregistrement de la VM : utiliser la valeur hardware, pas une valeur supposée. La commande de provisionnement V2 doit afficher ces informations ; les vérifier aussi dans `VBoxManage showvminfo`. Lire `cat /sys/class/dmi/id/product_uuid` dans le clone : Debian peut inverser les octets des trois premiers champs SMBIOS. Comparer la valeur au hardware UUID (ou à sa conversion `uuid.UUID(bytes_le=uuid.UUID(hardware_uuid).bytes)` en Python), puis fournir la valeur DMI constatée à `--expected-uuid`.

Copier dans le clone le script et **uniquement la clé publique** du contrôleur (par exemple `~/.ssh/atlas_it_lab.pub` sur Ubuntu), par un support local revu. Ne jamais copier sa clé privée. Comparer l'empreinte publique affichée par `ssh-keygen -lf ~/.ssh/atlas_it_lab.pub -E sha256` sur le contrôleur. Remplacer toutes les valeurs ci-dessous par celles du nouveau clone. Ne pas utiliser de valeurs fictives.

```bash
bash guest-bootstrap.sh --hostname atlas-srv \
  --expected-uuid UUID-MATERIEL-DU-NOUVEAU-CLONE \
  --nat-mac MAC-NAT-12HEX --hostonly-mac MAC-HOSTONLY-12HEX \
  --public-key-file /root/controller.pub \
  --controller-key-fingerprint SHA256:EMPREINTE-CONTROLEUR
```

Sans `--apply`, le script vérifie les paramètres et la clé publique puis affiche le plan ; il ne lit pas la configuration du système et ne modifie aucun fichier. Les MAC sont 12 caractères hexadécimaux sans séparateurs. `atlas-srv` reçoit `192.168.56.10/24`, `atlas-cli` reçoit `192.168.56.20/24`. Le nom d'interface est découvert par MAC, sans supposer `enp0s3`.

## Application future, depuis la console du clone

Après autorisation, ajouter `--apply --confirm ATLAS-IT-LAB` à la commande revue. Une console interactive locale root, Debian, le DMI VirtualBox et l'UUID matériel exact sont obligatoires. Ces contrôles ne prouvent pas à eux seuls qu'une VM est un clone : l'opérateur doit vérifier que l'UUID est celui du **nouveau clone**, distinct des originaux. Ne jamais fournir l'UUID d'une VM originale pour contourner ce contrôle.

La base doit utiliser ifupdown, avec seulement loopback dans `/etc/network/interfaces` et aucun fragment réseau existant. NetworkManager ou systemd-networkd actifs font refuser l'application. Toute configuration préexistante demande une revue et une préparation manuelles depuis la console : le script refuse de l'écraser silencieusement. Les outils et dépôts Debian doivent être accessibles ; une installation de paquet échouée peut laisser des paquets partiellement installés mais précède les changements d'identité.

Le script prépare NAT en DHCP et host-only en statique, sans passerelle ni route par défaut host-only. Il sauvegarde le fichier interfaces initial dans `/etc/atlas-it-lab/interfaces.before`. Il ne redémarre pas automatiquement le réseau : **redémarrer ensuite l'invité depuis sa console** pour appliquer le réseau et l'identité. Conserver l'accès console pendant toute cette opération.

Le compte `atlasadmin` reçoit la clé fournie, un mot de passe verrouillé et une règle sudo complète sans mot de passe validée par `visudo`. Ce privilège est volontaire pour un administrateur dédié à ce laboratoire : les opérations système générales d'Ansible nécessitent root. Ne pas réutiliser cette politique hors du lab. SSH impose les clés publiques et refuse les mots de passe et les connexions root. La configuration sshd est validée avant redémarrage du service.

Le hostname, le machine-id et les clés hôte SSH deviennent propres au clone. Les anciennes clés hôte du clone sont supprimées, sans sauvegarde ; celles des VM originales restent sur les VM originales. Le checkpoint root `/etc/atlas-it-lab/identity.done` empêche une nouvelle génération après un premier succès. Le marqueur final `/etc/atlas-it-lab/managed` contient uniquement `atlas-srv` ou `atlas-cli`. Il n'est écrit qu'après le redémarrage SSH réussi. Une intention enregistrée (hostname, UUID, MAC) refuse une reprise avec une autre cible. Une reprise avec la même intention conserve l'identité et peut remettre la clé administrative attendue.

## Vérifier et reprendre

Lire les empreintes des clés hôte SSH affichées **dans la console du clone**, puis redémarrer. Sur Ubuntu, comparer l'empreinte reçue à la première connexion avec celle de la console et enregistrer seulement ensuite la clé vérifiée dans le fichier `known_hosts` dédié au lab. Ne pas considérer une sortie `ssh-keyscan` comme une preuve d'identité. Une ancienne entrée à la même adresse doit être examinée, pas supprimée automatiquement.

Vérifier depuis la console : hostname, UUID, machine-id distinct de l'original, interfaces/MAC, adresse host-only et route par défaut uniquement NAT. Puis vérifier depuis Ubuntu la connexion à `atlasadmin@192.168.56.10` (ou `.20`) avec la clé dédiée et la politique `known_hosts` prévue. Les contrôles Ansible pourront ensuite être lancés séparément après autorisation.

Si le bootstrap échoue, rester à la console et corriger la cause indiquée avant de relancer la même commande. L'application n'est pas transactionnelle ; des paquets, fichiers réseau ou comptes peuvent déjà avoir changé. Ne pas effacer les checkpoints pour forcer une réinitialisation. La sauvegarde réseau permet une restauration manuelle à la console ; pour revenir complètement en arrière, supprimer uniquement le clone neuf après vérification de son identité, puis le recréer depuis l'original intact.

## Validation hors ligne

`bash -n scripts/bootstrap/guest-bootstrap.sh`, `shellcheck scripts/bootstrap/guest-bootstrap.sh` et `python3 -m unittest discover -s tests/static -p test_bootstrap.py -v` vérifient la syntaxe, les refus et les plans. Les tests utilisent une clé temporaire et bloquent l'application avant tout contrôle système ou modification réelle. Ils ne constituent pas une preuve d'installation réussie dans Debian : ce scénario reste à valider ultérieurement sur un clone jetable après autorisation.
