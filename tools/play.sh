#!/usr/bin/env bash
# Uso: tools/play.sh [--vedi]   gioca da solo la partita intera, dai tasti; con --vedi mostra la finestra e segnala gli scatti.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
mode=(--headless --fixed-fps 60)
[ "${1:-}" = "--vedi" ] && mode=(--resolution "${RES:-3024x1890}")
"$GODOT" "${mode[@]}" --path . res://tools/run.tscn -- play | grep -E "vita|FINALE|lungo|Fotogrammi"
