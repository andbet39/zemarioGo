#!/usr/bin/env bash
# Uso: tools/published.sh   aggiunge a tests/fixtures/published.json i nomi nuovi. Da lanciare quando si pubblica.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
"$GODOT" --headless --path . res://tools/run.tscn -- published 2>&1 | grep -E "Nomi|ERROR"
