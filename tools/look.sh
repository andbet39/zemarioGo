#!/usr/bin/env bash
# Uso: tools/look.sh res://rooms/x.tscn prefisso x,y [x,y ...]   immagini prefisso1.png, prefisso2.png ...
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
"$GODOT" --path . --resolution 1280x720 res://tools/run.tscn -- look "$@"
