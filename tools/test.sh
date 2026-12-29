#!/usr/bin/env bash
# Uso: tools/test.sh [filtro]   esegue i file tests/test_*.gd che contengono il filtro.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
log=$(mktemp)
trap 'rm -f "$log"' EXIT
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --fixed-fps 60 --path . res://tests/run.tscn -- "${1:-}" 2>&1 | tee "$log" | grep -v -e '^$' -e '^Godot Engine'
rc=${PIPESTATUS[0]}
if grep -qE 'SCRIPT ERROR|Parse Error|^ERROR' "$log"; then
	echo "FALLITO: errori nell'output"
	exit 1
fi
exit "$rc"
