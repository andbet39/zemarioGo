#!/usr/bin/env bash
# Uso: tools/arena.sh [riflessi=0.4] [partite=10] [martello | colonne] [foto=<cartella>]
# Un bot gioca l'arena e stampa i conti: chi esce dai segni deve vincere quasi senza danni. Con foto= apre la finestra e salva un'immagine per segno.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
mode=(--headless --fixed-fps 60)
[[ "$*" == *foto=* ]] && mode=(--resolution 1280x720)
"$GODOT" "${mode[@]}" --path . res://tools/run.tscn -- arena "$@" 2>&1 | grep -E "^(vinta|persa|riflessi)|SCRIPT ERROR|\.gd:"
