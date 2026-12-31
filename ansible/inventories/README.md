# Inventaires Mission 02

- `light/hosts.yml` : ATLAS-SRV uniquement. Ubuntu existant est le client manuel,
  jamais une cible Ansible ; aucune adresse nouvelle ne lui est attribuée ici.
- `full/hosts.yml` : ATLAS-SRV et ATLAS-CLI ; le playbook préparatoire cible
  seulement le serveur. Le client est réservé aux futures recettes.
- Les variables de profil sont dans `group_vars/all.yml` ; les paramètres
  réseau communs dans `ansible/vars/lab.yml` et les contrats dans chaque rôle.

Aucun utilisateur personnel, mot de passe ou clé dans les inventaires.
Le compte SSH sera choisi localement et fourni hors dépôt lors d’une mission
ultérieure. Ne pas utiliser la valeur du compte de l’inventaire historique.
`ansible/inventory/example.yml` et `ansible.cfg` restent inchangés : ancienne
base fictive, conservée pour la compatibilité Mission 01.

Syntaxe uniquement, depuis `ansible/` :

```bash
ansible-playbook -i inventories/light/hosts.yml playbooks/lab.yml --syntax-check
ansible-playbook -i inventories/full/hosts.yml playbooks/lab.yml --syntax-check
```

Ces commandes ne configurent aucun hôte. Aucun `ping` ni exécution de playbook
n’est demandé pendant cette mission.
