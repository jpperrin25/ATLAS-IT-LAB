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
if available python3 && python3 -c 'import yaml' >/dev/null 2>&1; then
  python3 - <<'PY'
from pathlib import Path
import subprocess
import yaml
paths = subprocess.check_output([
    'git', 'ls-files', '--cached', '--others', '--exclude-standard', '-z'
]).decode().split('\0')
files = sorted({Path(p) for p in paths if p and Path(p).suffix in ('.yml', '.yaml')})
for path in files:
    with path.open() as stream:
        list(yaml.safe_load_all(stream))
print(f'YAML : {len(files)} fichiers analysés avec PyYAML')
PY
  python3 -m unittest discover -s tests/static -v
  python3 -m unittest discover -s services/mcp -p test_server.py -v
elif command -v python3 >/dev/null 2>&1; then
  printf 'NON EXÉCUTÉ : module Python absent : PyYAML\n'
  missing=$((missing + 1))
fi
if available yamllint; then
  while IFS= read -r -d '' file; do
    case "$file" in
      *.yml|*.yaml) yamllint "$file" ;;
    esac
  done < <(git ls-files --cached --others --exclude-standard -z)
fi
while IFS= read -r -d '' script; do
  bash -n "$script"
done < <(find scripts tests/integration -type f -name '*.sh' -print0)
if available shellcheck; then
  while IFS= read -r -d '' script; do
    shellcheck "$script"
  done < <(find scripts tests/integration -type f -name '*.sh' -print0)
fi
if available ansible-playbook; then
  (cd ansible && ansible-playbook -i inventory/example.yml playbooks/site.yml --syntax-check)
  for profile in light full segmented; do
    (cd ansible && ansible-playbook -i "inventories/$profile/hosts.yml" \
      playbooks/lab.yml --syntax-check)
  done
fi
if available ansible-lint; then
  (cd ansible && ansible-lint --offline playbooks/site.yml playbooks/lab.yml)
fi
if ! "$skip_secrets"; then
  if available gitleaks; then
    candidates=$(mktemp -d)
    trap 'rm -rf -- "$candidates"' EXIT
    python3 - "$candidates" <<'PYSCAN'
from pathlib import Path
import shutil
import subprocess
import sys
dest = Path(sys.argv[1])
paths = subprocess.check_output(["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z"]).split(b"\0")
for name in set(paths) - {b""}:
    src = Path(name.decode())
    if src.is_symlink() or not src.is_file():
        raise SystemExit(f"Unexpected candidate type: {src}")
    target = dest / src
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, target)
PYSCAN
    gitleaks dir "$candidates" --redact --no-banner
  fi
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
