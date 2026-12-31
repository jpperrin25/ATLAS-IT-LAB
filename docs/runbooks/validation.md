# Validation statique

Depuis la racine : `make check`. Aucun paquet n’est installé automatiquement.
Les contrôles Ansible utilisent uniquement `--syntax-check`, jamais une exécution
ni même un déploiement en mode check. L’inventaire contient une adresse fictive.

`make check-strict` échoue si un outil est absent. En CI, le contrôle des secrets
est réalisé dans un job distinct sur l’historique complet avec sortie expurgée.
En local, Gitleaks inspecte les fichiers de travail lorsqu’il est disponible.
Ne pas confondre syntaxe valide, absence de secrets et service fonctionnel.

## Extension Mission 02

`make check` analyse les YAML candidats non ignorés, les cinq contrats statiques
(`tests/static/`), Bash/ShellCheck, puis la syntaxe du playbook historique et
du nouveau playbook avec chacun des profils `light` et `full` si Ansible existe.
Le lint Ansible couvre les deux playbooks. Les tâches des neuf rôles doivent
rester vides pendant cette préparation ; ce garde-fou devra évoluer explicitement
dans une mission autorisant l’implémentation.

Les outils manquants sont signalés ; un succès partiel ne vaut pas validation
Ansible ou absence de secrets. En CI, le job Gitleaks séparé reste obligatoire.
La configuration YAML est alignée sur les exigences de formatage d’Ansible-lint.
Référence : [règle YAML Ansible-lint](https://docs.ansible.com/projects/lint/rules/yaml/).

Commandes à réaliser une fois les outils disponibles, sans déploiement :

```bash
make check-strict
```

Ne pas installer Ansible globalement sur le HP pendant cette mission ; préférer
ultérieurement un environnement isolé et documenter les versions employées.
