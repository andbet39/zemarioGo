#!/usr/bin/env bash
# Uso: tools/act.sh res://rooms/x.tscn uscita.png x,y azioni istanti   es. ... 37,0 move_right+sword 4,8,12,20
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
"$GODOT" --path . --resolution 1280x720 res://tools/run.tscn -- act "$@"
