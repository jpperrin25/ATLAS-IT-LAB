#!/usr/bin/env bash
# Initialisation locale uniquement. Aucun sudo, accès VM ou cloud automatique.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if [[ ${1:-} == --help ]]; then
  echo 'Usage: bash scripts/setup-controller.sh  # crée le venv et un .env sans secrets ; demande une clé SSH si absente'
  exit 0
fi
[[ $# == 0 ]] || exit 64
for cmd in python3 git make ssh-keygen VBoxManage dig curl shellcheck; do
  command -v "$cmd" >/dev/null || { echo "Prérequis absent : $cmd (voir QUICKSTART.md)" >&2; exit 69; }
done
# Les validateurs reposent sur git ls-files : initialiser uniquement le ZIP extrait.
if [[ ! -e .git ]]; then
  git init --quiet --initial-branch=main
fi
[[ -e .env ]] || (umask 077; cp .env.example .env)
if [[ ! -d .venv ]]; then python3 -m venv .venv; fi
.venv/bin/python -m pip install 'ansible-core==2.18.6' 'ansible-lint==25.1.3' 'yamllint==1.35.1'
install -d -m 0700 "$HOME/.ssh"
key=${SSH_KEY:-$HOME/.ssh/atlas_it_lab}
if [[ ! -e "$key" && ! -e "$key.pub" ]]; then
  echo 'Créer une clé dédiée, de préférence avec passphrase (utiliser ssh-agent).'
  ssh-keygen -t ed25519 -f "$key" -C atlas-lab
fi
[[ -r "$key" && -r "$key.pub" ]] || { echo 'Paire SSH incomplète ; vérifier manuellement, sans écraser.' >&2; exit 66; }
echo 'Contrôleur prêt pour le bootstrap manuel. Aucune VM modifiée.'
echo 'Lire QUICKSTART.md ; activer .venv, charger .env puis vérifier les empreintes des trois invités en console.'
