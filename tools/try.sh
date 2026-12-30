#!/usr/bin/env bash
# Uso: tools/try.sh <stanza> [livello] [progressi...]   es. tools/try.sh citta_piazza 0 citta/rossa
# Apre la stanza per giocarla; i salvataggi non si toccano. WHO=mago per giocarla con Ambrosius.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
export LIMIT=${LIMIT:-100000}
"$GODOT" --path . res://tools/run.tscn -- try "$@"
