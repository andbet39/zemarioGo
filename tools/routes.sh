#!/usr/bin/env bash
# Uso: tools/routes.sh [stanza ...]   percorre le piante di tools/rooms/layouts.json, 4 stanze alla volta
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
[ $# -gt 0 ] || set -- radura bosco passo d1 d2 d3 torre mura cripta faro_scogliera faro_scala faro_lanterna
printf '%s\n' "$@" | xargs -P 4 -I{} "$GODOT" --headless --fixed-fps 60 --path . res://tools/run.tscn -- routes {} 2>&1 | grep -vE '^$|^Godot Engine'
exit "${PIPESTATUS[1]}"
