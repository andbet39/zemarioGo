#!/usr/bin/env bash
# Uso: tools/play.sh [--vedi] [faro]   gioca da solo la partita intera, dai tasti; con --vedi mostra la finestra e segnala gli scatti.
# Con "faro" gioca solo la missione del faro, da una partita già finita.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
mode=(--headless --fixed-fps 60)
if [ "${1:-}" = "--vedi" ]; then
	mode=(--resolution "${RES:-3024x1890}")
	export LIMIT=${LIMIT:-300}
	shift
fi
"$GODOT" "${mode[@]}" --path . res://tools/run.tscn -- play "$@" | grep -E "vita|FINALE|lungo|Fotogrammi"
