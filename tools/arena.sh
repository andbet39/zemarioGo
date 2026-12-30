#!/usr/bin/env bash
# Uso: tools/arena.sh [riflessi=0.4] [partite=10] [fase=2] [entrata] [vince] [perde] [foto=<cartella> [ogni=0.5] [per=20]]
# Un bot gioca l'arena e stampa i conti. Con foto= apre la finestra e salva un'immagine ogni tanto; WEB=1 usa il disegno del browser.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
mode=(--headless --fixed-fps 60)
[[ "$*" == *foto=* ]] && mode=(--resolution 1280x720 --fixed-fps 60)
[[ -n "${WEB:-}" ]] && mode+=(--rendering-method gl_compatibility)
"$GODOT" "${mode[@]}" --path . res://tools/run.tscn -- arena "$@" 2>&1 | grep -E "^(vinta|persa|riflessi)|ERROR|WARNING: .*arena|\.gd:|\.gdshader|^ *at:" | head -${RIGHE:-60}
