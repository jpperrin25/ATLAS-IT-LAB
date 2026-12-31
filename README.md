# ATLAS IT LAB

Laboratoire personnel simulant une infrastructure de PME infogérée.
**Auteur : Jean-Philippe Perrin** — Pré-MSc Informatique, Epitech Rennes.

Administration Linux, réseaux, automatisation Ansible, sécurité défensive,
supervision, sauvegarde et récupération. MVP visé : dimanche 3 janvier 2027.

## État actuel

La branche Mission 02 V2 contient les scripts de provisioning, le bootstrap,
dix rôles Ansible, un intranet et une recette. La validation statique stricte
est passée. Les trois nouveaux clones indépendants ont été créés manuellement ;
les playbooks n'ont pas encore été appliqués. La V3 dispose d'un inventaire
segmenté et d'un bootstrap console ; le provisioning matériel V3 reste manuel.

## Démarrer

Prérequis de contrôle : Linux, Bash, Make, Git, VirtualBox, Python 3 + PyYAML.
Pour Ansible distant, installer les outils isolés sur l'hôte (pas dans Debian) :

```bash
sudo apt install python3-venv shellcheck
python3 -m venv .venv
source .venv/bin/activate
pip install ansible-core==2.18.6 ansible-lint==25.1.3 yamllint==1.35.1
make check
```

Gitleaks, disponible notamment via la CI, est requis pour `make check-strict`.

```bash
make doctor
make plan PROFILE=light
make plan-gateway
make provision PROFILE=full        # simulation ; aucune VM créée
make bootstrap                     # instructions console
make test PROFILE=full             # simulation des sondes
```

Les commandes mutantes exigent une confirmation explicite, des clones dédiés
et des clés vérifiées. Respecter les [runbooks](docs/runbooks/provisioning-v2.md)
avant d'activer une action. Déploiement de base : `make deploy
CONFIRM=ATLAS-IT-LAB` après bootstrap ; sauvegarde exclue par défaut tant que
le support externe et le secret ne sont pas configurés. La recette complète
nécessite de vrais essais de filtrage, restauration et idempotence.

## Architecture et documentation

- [V2 : profils léger/complet](docs/architecture/v2.md)
- [V3 : gateway et segments isolés](docs/architecture/gateway-v3.md)
- [Ansible distant](docs/runbooks/ansible-distant-v2.md)
- [Bootstrap V2](docs/runbooks/bootstrap-v2.md)
- [Mise en service V3](docs/runbooks/bootstrap-v3.md)
- [Recette](docs/matrice-tests-v2.md)
- [Restauration](docs/runbooks/restauration-v2.md)
- [Contribution](CONTRIBUTING.md) et [Gitflow](docs/gitflow.md)

## Reproduction et distribution

Le dépôt contient les sources nécessaires, pas d'images de VM ni de données
personnelles. Pour reconstruire le lab, utiliser une Debian minimale officielle
et les scripts et procédures de ce dépôt ; les snapshots Epitech sont des
références locales facultatives. Ne jamais partager les machines historiques,
leurs disques, clés, captures privées ou sauvegardes. Une release GitHub
pourra fournir une archive ZIP du **code** et la documentation ; les preuves
publiques seront relues et anonymisées. Voir [distribution](docs/runbooks/distribution.md).
