#!/bin/bash
# Проверка перед коммитом: синтаксис bash и компиляция встроенных Python-модулей.
set -euo pipefail
cd "$(dirname "$0")/.."
bash -n helper.sh
python3 -c 'import sys; sys.exit(sys.version_info < (3, 11))' || { echo "Нужен Python 3.11+"; exit 1; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
awk -v d="$tmp" '
  /^cat > \/opt\/helper\/[a-z]+\.py <</ { match($0, /\/opt\/helper\/[a-z]+\.py/); f = d "/" substr($0, RSTART + 12, RLENGTH - 12); next }
  /^(DOCTOR|AGENT|HELPER|EXT|KB|PROXY)_EOF$/ { f = ""; next }
  f { print > f }' helper.sh
n=0
for f in "$tmp"/*.py; do python3 -m py_compile "$f"; n=$((n + 1)); done
[ "$n" -eq 6 ] || { echo "Ожидалось 6 модулей, найдено $n"; exit 1; }
if command -v shellcheck >/dev/null; then shellcheck --severity=error helper.sh; fi
echo "OK: bash, $n модулей Python"
