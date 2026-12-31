# Mission 02 — Rapport du 31 décembre 2026

## État réel du dépôt

Le rapport Mission 01 a été relu. Point de départ : `23053c3`
(`chore: initialize ATLAS IT LAB scaffold`), `main` et `develop` identiques,
89 fichiers suivis, arbre de travail propre. Le remote `origin` reste
`https://github.com/jpperrin25/ATLAS-IT-LAB.git` ; aucun nouveau contrôle de
visibilité distante n’est revendiqué ici (public constaté en Mission 01).

Travail préparé sur `feature/mission-02-architecture`, créée depuis `develop`.
Ce rapport décrit les fichiers avant le commit local de livraison ; le hash
final est consultable avec `git log -1 --oneline`. Aucune fusion dans `main`
ou `develop`, aucun push, aucune modification de paramètre GitHub.
Les fichiers historiques sont conservés ; les adaptations sont limitées aux
fichiers listés plus bas. Les relevés privés et caches restent ignorés.

## Audit réel du HP et optimisation

Le modèle HP ProBook 440 G6, l’i7-8565U (4 cœurs / 8 threads), VT-x,
Ubuntu 24.04 et VirtualBox 7.2.22 ont été observés. Au relevé mémoire :
7,6 Gio au total, environ 1,9 Gio disponibles et 1,6 Gio de swap utilisée ;
environ 115 Gio disponibles sur le volume du projet.

L’accès initial limité ne montrait qu’une vue partielle des processus, refusait
Docker et ne permettait pas l’inventaire VirtualBox. Un second audit autorisé,
en lecture seule dans l’environnement du HP, a permis l’inventaire réel.
Le message initial sur `/dev/vboxdrv` n’établit donc pas une panne du HP :
aucun diagnostic ou réparation du pilote n’a été réalisé.

Les processus dominants en RAM étaient ChatGPT (processus principal environ
1,17 Gio RSS) et Firefox/contenus web (plusieurs centaines de Mio chacun).
Le CPU de `ps` est une moyenne depuis le lancement ; aucune mesure de charge
durable n’a été faite. Aucun processus tué ni application fermée.
Un conteneur worker actif a été observé, marqué `unhealthy`, environ 25 Mio
et 0,06 % CPU au relevé Docker. Aucun arrêt ni diagnostic applicatif entrepris.
Aucun changement sur Prospect Engine, ORPHEUS AI ou Azure.

Le mode léger exige 3072 Mio de mémoire disponible avant démarrage ; le complet,
4096 Mio. Ces seuils sont des budgets proposés, non éprouvés. À l’état relevé,
il faut libérer de la mémoire manuellement avant de lancer une VM.

## Inventaire VirtualBox et sauvegardes

| VM existante | État observé | Snapshots | Dossier alloué (Gio, arrondi) |
| --- | --- | --- | --- |
| Debian-Bootcamp-Sysadmin | poweroff | 2 | 3,18 |
| vm-gateway | poweroff | 6 | 3,04 |
| vm-client | saved | 1 | 6,40 |
| vm-server | poweroff | 5 | 5,93 |
| DAY05-ANSIBLE-SERVER | poweroff | 1 | 2,07 |

Aucune VM en cours d’exécution ; aucun host-only retourné. Le contrôle complémentaire
des routes, adresses IPv4 et sous-réseaux Docker n’a trouvé aucun chevauchement
avec `192.168.56.0/24`. Un enregistrement DHCP VirtualBox activé existe toutefois
pour `HostInterfaceNetworking-vboxnet0`, serveur `.100`, plage `.101–.254`, `/24`.
Les adresses statiques prévues sont hors plage DHCP ; l’enregistrement existant
et l’absence d’interface retournée restent à réconcilier avant toute création.
Recontrôler au moment de la mission 03, notamment si un VPN est connecté.
20 disques enregistrés : 5 bases et 15 différentiels ; tous les parents référencés
figurent dans l’inventaire, et les fichiers de disques ont pu être mesurés.
Total alloué des disques : environ 18,99 Gio ; dossiers complets : 20,61 Gio,
y compris 6 fichiers `.sav`. Les capacités virtuelles ne sont pas l’occupation réelle.

Les disques enregistrés sont sous les cinq dossiers de VM inventoriés. Aucun lien
symbolique ni dossier partagé n’a été repéré dans les configurations inspectées.
Trois références optiques pointent vers un même support externe existant,
environ 0,74 Gio alloué. Ces constats ne remplacent pas la vérification exhaustive
sur le support d’archive, notamment de toutes les références historiques.

**Aucune sauvegarde complète réalisée, aucune somme de contrôle d’archive
vérifiée, aucune restauration testée, aucune suppression effectuée ou autorisée.**
Un inventaire et un plan d’archivage privés ont été créés dans `private/mission-02/`,
exclus de Git, avec droits de répertoire restreints. Ils ne constituent pas une
sauvegarde des VM. La destination externe n’est pas choisie ; réserver l’espace
pour dossiers, support optique et copie de restauration avant toute copie.
Le relevé réseau détaillé est également conservé dans ce répertoire privé.
Les procédures manuelles couvrent configuration, snapshots, parents et états
mémoire ; la VM `saved` reste intacte.

## Arborescence utile obtenue

```text
.github/workflows/static.yml
ansible/
  ansible.cfg                       # défaut historique fictif conservé
  inventory/example.yml             # Mission 01 conservée
  inventories/
    light/{hosts.yml,group_vars/all.yml}
    full/{hosts.yml,group_vars/all.yml}
  vars/lab.yml
  playbooks/{site.yml,lab.yml}
  roles/{common,hostname,users,ssh,dns,nginx,firewall,monitoring,backup}/
docs/
  architecture/{laboratoire.md,mission-02-design.md}
  runbooks/{optimisation-hp.md,archivage-virtualbox.md,validation.md}
  incidents/TEMPLATE.md
  mission-02-plan.md
  mission-02-rapport.md
scripts/{bootstrap,diagnostics,backup}/
tests/{static,integration}/
evidence/README.md
infrastructure/virtualbox/README.md
services/intranet/README.md
private/mission-02/                  # ignoré, jamais à publier
```

Les six rôles demandés possèdent un contrat de variables et une recette future.
Les neuf rôles conservent leurs listes de tâches et handlers vides. Les budgets
ne configurent pas VirtualBox. Le playbook préparatoire cible le serveur seulement ;
ATLAS-CLI est une future machine de recette et Ubuntu est le client manuel du
profil léger, absent des cibles Ansible. Réseau, DNS, HTTP et pare-feu non appliqués.

## Validations réellement exécutées

| Contrôle | Résultat |
| --- | --- |
| Lecture YAML PyYAML | 46 fichiers analysés avec succès |
| Contrats statiques Python | 5 tests réussis, aucune connexion à un hôte |
| Garde-fou IP inventaire/variables | dérive volontaire détectée, fichier original rétabli, suite verte |
| Bash `bash -n` et ShellCheck | script de validation et exemples du runbook archivage valides |
| `git diff --check` | aucun défaut d’espacement détecté |
| Exclusions Git | relevés privés, états mémoire, disques, config VM et inventaire local ignorés |
| Recherche limitée de motifs sensibles | aucun résultat ; ce contrôle n’est pas Gitleaks |
| `make check` | succès des contrôles disponibles, 4 outils absents signalés |
| `make check-strict` | échec explicite : yamllint, ansible-playbook, ansible-lint, Gitleaks absents |
| CI GitHub | non exécutée, aucun push |

Les tests ont d’abord montré les contrats de rôles absents, puis réussi après
leur préparation. Une revue a conduit à sécuriser les commandes d’archivage
(destination neuve, montage externe, arrêt sur erreur, manifeste hors copie),
l’isolation des restaurations de snapshots et le lien entre IP d’inventaire et
variables. Les commandes d’archivage n’ont été vérifiées qu’en syntaxe/lint.

La CI existante est adaptée aux nouveaux contrôles et deux profils ; le job
secrets sur historique complet est conservé. Aucun paquet installé pendant cette
mission. Le succès local partiel ne démontre ni la validité Ansible complète,
ni l’absence de secrets, ni le fonctionnement des services.

## Commandes et tâches manuelles restantes

- Relever de nouveau la mémoire et la charge, sauvegarder le travail ouvert,
  fermer manuellement les applications inutiles selon `runbooks/optimisation-hp.md`.
- Contrôler les routes, adresses et DHCP (`ip -4 route show table all`,
  `ip -4 address show`, `VBoxManage list dhcpservers`) avant création du réseau.
- Choisir une destination externe, compléter le plan privé, suivre
  `runbooks/archivage-virtualbox.md` pour la copie, les sommes et l’essai isolé.
- Rendre disponibles les validateurs manquants dans un environnement isolé,
  puis exécuter `make check-strict` ; aucune exécution réelle de playbook.
- Relire les fichiers avant publication et obtenir la validation utilisateur.
  Le PDF du programme, déjà absent en Mission 01, n’a pas été fourni depuis.

## Proposition Mission 03

Après validation de l’architecture et des ressources : commencer par le mode léger.
Vérifier l’adressage, préparer host-only/NAT sans redirection, créer uniquement
ATLAS-SRV Debian minimal et confirmer les ressources observées avant de poursuivre.
Installer les outils Ansible dans un environnement isolé, créer un compte technique
et une clé hors dépôt, implémenter progressivement common puis Nginx et DNS.
Prévoir une console et un retour arrière avant activation du pare-feu. Effectuer
ensuite la recette HTTP/DNS/SSH, une sauvegarde et une restauration de configuration,
puis une panne contrôlée avec preuve anonymisée. N’ajouter ATLAS-CLI que si les
ressources mesurées le permettent. L’archivage des anciennes VM reste une action
séparée, sans suppression implicite.

## Fichiers créés ou modifiés

22 fichiers modifiés et 14 fichiers créés, hors relevés privés ignorés.

Modifiés :

- `.github/workflows/static.yml`
- `.gitignore`
- `.yamllint.yml`
- `CHANGELOG.md`
- `README.md`
- `ansible/roles/backup/README.md`
- `ansible/roles/backup/defaults/main.yml`
- `ansible/roles/common/README.md`
- `ansible/roles/common/defaults/main.yml`
- `ansible/roles/dns/README.md`
- `ansible/roles/dns/defaults/main.yml`
- `ansible/roles/firewall/README.md`
- `ansible/roles/firewall/defaults/main.yml`
- `ansible/roles/monitoring/README.md`
- `ansible/roles/monitoring/defaults/main.yml`
- `ansible/roles/nginx/README.md`
- `ansible/roles/nginx/defaults/main.yml`
- `docs/architecture.md`
- `docs/recette.md`
- `docs/runbooks/validation.md`
- `infrastructure/virtualbox/README.md`
- `scripts/diagnostics/validate.sh`

Créés :

- `ansible/inventories/README.md`
- `ansible/inventories/full/group_vars/all.yml`
- `ansible/inventories/full/hosts.yml`
- `ansible/inventories/light/group_vars/all.yml`
- `ansible/inventories/light/hosts.yml`
- `ansible/playbooks/lab.yml`
- `ansible/vars/lab.yml`
- `docs/architecture/laboratoire.md`
- `docs/architecture/mission-02-design.md`
- `docs/mission-02-plan.md`
- `docs/mission-02-rapport.md`
- `docs/runbooks/archivage-virtualbox.md`
- `docs/runbooks/optimisation-hp.md`
- `tests/static/test_lab_contract.py`
