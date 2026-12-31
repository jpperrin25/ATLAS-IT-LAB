#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
strict=false
skip_secrets=false
for arg in "$@"; do
  case "$arg" in
    --strict) strict=true ;;
    --skip-secrets) skip_secrets=true ;;
    *) printf 'Option inconnue : %s\n' "$arg" >&2; exit 2 ;;
  esac
done
missing=0
available() {
  if command -v "$1" >/dev/null 2>&1; then return 0; fi
  printf 'NON EXÉCUTÉ : outil absent : %s\n' "$1"
  missing=$((missing + 1))
  return 1
}
if available python3; then
  python3 - <<'PY'
from pathlib import Path
import yaml
files = sorted(p for p in Path('.').rglob('*')
               if '.git' not in p.parts and p.suffix in ('.yml', '.yaml'))
for path in files:
    with path.open() as stream:
        list(yaml.safe_load_all(stream))
print(f'YAML : {len(files)} fichiers analysés avec PyYAML')
PY
fi
if available yamllint; then yamllint .; fi
while IFS= read -r -d '' script; do
  bash -n "$script"
done < <(find scripts -type f -name '*.sh' -print0)
if available shellcheck; then
  while IFS= read -r -d '' script; do
    shellcheck "$script"
  done < <(find scripts -type f -name '*.sh' -print0)
fi
if available ansible-playbook; then
  (cd ansible && ansible-playbook -i inventory/example.yml playbooks/site.yml --syntax-check)
fi
if available ansible-lint; then
  (cd ansible && ansible-lint --offline playbooks/site.yml)
fi
if ! "$skip_secrets"; then
  if available gitleaks; then gitleaks dir . --redact --no-banner; fi
fi
if git rev-parse --git-dir >/dev/null 2>&1; then
  git diff --check
  git diff --cached --check
fi
if "$strict" && ((missing > 0)); then
  printf 'ÉCHEC strict : %s outil(s) absent(s)\n' "$missing" >&2
  exit 1
fi
printf 'Contrôles disponibles terminés ; %s outil(s) absent(s).\n' "$missing"
