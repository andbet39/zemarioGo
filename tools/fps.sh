#!/usr/bin/env bash
# Uso: tools/fps.sh res://rooms/x.tscn x,y [x,y ...] [acqua]   misura alla risoluzione dello schermo Retina
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
"$GODOT" --path . --resolution "${RES:-3024x1890}" res://tools/run.tscn -- fps "$@" | grep fps
