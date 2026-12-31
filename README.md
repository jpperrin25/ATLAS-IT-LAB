# ATLAS IT LAB

Laboratoire personnel simulant une infrastructure de PME infogérée.
Auteur : Jean-Philippe Perrin — Pré-MSc Informatique, Epitech Rennes.
MVP visé : dimanche 3 janvier 2027.

## État

Missions 01–02 : référentiel, architecture et contrats de rôles uniquement. Aucun service installé,
aucune VM créée, aucun déploiement réalisé. Le programme PDF annoncé est
indisponible : la conformité à ce document reste à vérifier.

## Organisation

- `ansible/` : inventaire historique fictif, profils léger/complet et neuf rôles sans tâche.
- `infrastructure/virtualbox/` : préparation des futures VM.
- `services/intranet/` : futur service de démonstration.
- `scripts/` : bootstrap, diagnostics et sauvegarde.
- `tests/integration/` : future recette sur laboratoire isolé.
- `docs/` : architecture, décisions, incidents, procédures et recette.
- `evidence/` : preuves publiques relues et anonymisées uniquement.

## Validation locale

`make check` exécute les contrôles statiques disponibles et signale les outils
absents. `make check-strict` exige tous les outils de la CI.
Aucune cible ne lance de VM ou de playbook sur un hôte.
Dépendances : Bash, Python 3, PyYAML, Make, Git ; contrôles complets :
yamllint, ansible-core, ansible-lint, ShellCheck et Gitleaks.

Consulter [la recette](docs/recette.md), [l’architecture](docs/architecture.md)
et [les règles de contribution](CONTRIBUTING.md) avant toute évolution.

## Mission 02

[Architecture et budgets](docs/architecture/laboratoire.md) : mode léger avec
ATLAS-SRV et Ubuntu existant comme client manuel ; mode complet avec ATLAS-CLI
Debian minimal. Aucun profil démarré. Les seuils de RAM proposés doivent être
atteints avant la mission suivante.

[Audit et optimisation du HP](docs/runbooks/optimisation-hp.md),
[archivage VirtualBox](docs/runbooks/archivage-virtualbox.md) et
[inventaires préparés](ansible/inventories/README.md).
Les relevés bruts sont privés et ignorés. Aucune archive de VM ni restauration
n’a été réalisée pendant cette mission.
