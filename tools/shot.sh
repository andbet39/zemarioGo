#!/usr/bin/env bash
# Uso: tools/shot.sh scena.tscn uscita.png [x y] [passi] [azioni tenute, separate da virgola]
# Senza x e y (oppure con "-") usa la telecamera della scena.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
out=$2
case "$out" in /*) ;; *) out="$PWD/$out" ;; esac
"$GODOT" --path . --resolution 1280x720 res://tests/shot.tscn -- "$1" "$out" "${3:--}" "${4:--}" "${5:-30}" "${6:-}"
