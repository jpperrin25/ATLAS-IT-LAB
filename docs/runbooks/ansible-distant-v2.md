# Ansible distant V2

Procédure future ; aucune connexion ou application réelle réalisée ici.
Le contrôleur Ubuntu reste distinct des deux Debian gérés. En light, Ubuntu
sert aussi de poste de recette ; en full, atlas-cli fournit un client indépendant.

## Bootstrap et confiance

Depuis la console VirtualBox de la nouvelle VM, comparer l’UUID exact à celui du
plan approuvé, puis identifier chaque interface par sa MAC, jamais par un nom
supposé. Configurer NAT sur la carte 1, host-only statique `.10/24` (serveur) ou
`.20/24` (client) sur la carte 2, sans passerelle host-only. Régénérer machine-id
et clés hôte clonées, définir un hostname distinct, créer `atlasadmin`, installer
sa clé publique et préparer les privilèges nécessaires à Ansible. La clé privée
reste sur Ubuntu, hors dépôt : `~/.ssh/atlas_it_lab`, mode 0600.

Vérifier en console la marque root `/etc/atlas-it-lab/managed`, texte exact
`atlas-srv` ou `atlas-cli`, et les empreintes des clés SSH. Comparer hors bande
chaque clé publique ajoutée à `~/.ssh/atlas_it_lab_known_hosts` à son empreinte
console avant de l’approuver. Un résultat ssh-keyscan seul ne prouve pas l’identité.
Après restauration ou changement de clé, refaire cette vérification ; ne jamais
contourner une alerte en désactivant StrictHostKeyChecking.

## Application future

Inspecter l’inventaire sélectionné : uniquement `.10`, et `.20` en full, utilisateur
atlasadmin. Examiner les variables locales et protéger les fichiers secrets.
Depuis Ubuntu, avec Ansible installé dans un environnement isolé :

```sh
ansible-playbook -i ansible/inventories/light/hosts.yml ansible/playbooks/site.yml --syntax-check
ansible-playbook -i ansible/inventories/light/hosts.yml ansible/playbooks/site.yml --check --diff -e atlas_deploy_confirm=ATLAS-IT-LAB
# Seulement après autorisation de déploiement :
ansible-playbook -i ansible/inventories/light/hosts.yml ansible/playbooks/site.yml -e atlas_deploy_confirm=ATLAS-IT-LAB
```

Le mode check contacte les invités et peut être incomplet : son succès ne prouve
pas l’application, les services ni le retour arrière du pare-feu. Le jeton, les
IP, Debian, la marque et l’utilisateur protègent le ciblage ; vérifier leur rejet
sur une cible incorrecte sans jamais la configurer. Les clés SSH connues doivent
être présentes avant même les tests. Les sorties diff peuvent révéler des données
sensibles ; ne publier que des preuves relues et anonymisées.

Garder la console ouverte avant nftables et vérifier le mécanisme de retour
arrière prévu par le rôle. Tester une nouvelle session SSH avant de considérer
le filtrage validé. Après le premier déploiement réussi, lancer exactement la
même commande une seconde fois : attendre `changed=0` et `failed=0` sur chaque
hôte. Expliquer toute exception au lieu de déclarer l’idempotence. Exécuter ensuite
la recette réseau. Un déploiement et une recette réussis restent à réaliser.

La sauvegarde ne peut fonctionner qu’après choix et montage effectif du support
externe, configuration du dépôt et création d’un fichier de mot de passe root
0600 hors dépôt. Une chaîne de chemin existante ne prouve pas un montage externe.
Ne pas activer de purge automatique pour faire passer une recette.
