# ATLAS IT LAB

Laboratoire personnel simulant une infrastructure de PME infogérée.
**Auteur : Jean-Philippe Perrin** — Pré-MSc Informatique, Epitech Rennes.

Administration Linux, réseaux, automatisation Ansible, sécurité défensive,
supervision, sauvegarde et récupération. MVP visé : dimanche 3 janvier 2027.

## État actuel

**Version 1.0.1 — MVP hybride V3 et reconstruction FRESH intégrale vérifiés le 31/12/2026** sur six VM Debian 13 (trois opérationnelles, trois FRESH) : gateway
segmentée, SSH par clé, Nginx, DNS, supervision, Restic sur disque virtuel
séparé et trois incidents simulés/résolus. Les trois rôles ont été déployés et
rejoués sans changement. Les trois clones FRESH, gateway, serveur et client, ont été déployés ensemble depuis leur bootstrap minimal, rejoués sans changement puis remis à leurs snapshots de départ. Le flux client→gateway→serveur est vérifié sur ces trois clones ; les topologies normale et FRESH ne tournent jamais simultanément. Le provisionnement matériel reste manuel. La copie chiffrée hors site Azure a été restaurée et vérifiée ; le MCP privé en lecture seule a répondu via ChatGPT (3/3 outils).
La reconstruction complète chez un tiers reste une validation distincte.

Voir la [recette opérationnelle datée](docs/evidence/2026-12-31-recette-v3.md)
et le [parcours de démonstration](docs/runbooks/demonstration-v3.md).

## Démarrer

**Vous recevez le ZIP ?** Suivez le [guide autonome QUICKSTART](QUICKSTART.md). Il utilise vos propres clés et une configuration locale ; Azure et MCP sont facultatifs.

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

## Architecture hybride

Contrôleur Ubuntu + trois VM Debian 13 (gateway, serveur, client), réseaux de données distincts derrière nftables et réseau de gestion SSH séparé. Le stockage chiffré hors site est indépendant du lab ; le serveur MCP local communique par un tunnel sortant privé, sans port entrant WAN. Aucun serveur Azure permanent, VPN site-à-site ou haute disponibilité n’est mis en service à ce stade.

## Architecture et documentation

- [V2 : profils léger/complet](docs/architecture/v2.md)
- [V3 : gateway et segments isolés](docs/architecture/gateway-v3.md)
- [Ansible distant](docs/runbooks/ansible-distant-v2.md)
- [Bootstrap V2](docs/runbooks/bootstrap-v2.md)
- [Mise en service V3](docs/runbooks/bootstrap-v3.md)
- [Recette — résultats V3](docs/evidence/2026-12-31-recette-v3.md) et [matrice V2](docs/matrice-tests-v2.md)
- [Restauration locale](docs/runbooks/restauration-v2.md) et [sauvegarde hors site Azure](docs/runbooks/restic-azure.md)
- [MCP observateur privé](services/mcp/README.md) (protocole local et tunnel privé testés)
- [Contribution](CONTRIBUTING.md) et [Gitflow](docs/gitflow.md)

## Reproduction et distribution

Le dépôt contient les sources nécessaires, pas d'images de VM ni de données
personnelles. Pour reconstruire le lab, utiliser une Debian minimale officielle
et les scripts et procédures de ce dépôt ; les snapshots Epitech sont des
références locales facultatives. Ne jamais partager les machines historiques,
leurs disques, clés, captures privées ou sauvegardes. Les releases GitHub fournissent une archive ZIP du **code** et de la documentation ; les preuves publiques sont relues et anonymisées. Voir [distribution](docs/runbooks/distribution.md).
