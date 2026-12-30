#!/usr/bin/env bash
# Uso: tools/audio/build.sh [nomi]   rigenera suoni e musiche, quattro processi alla volta, e li importa.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tools/env.sh
names=${*:-$(grep -A1 '^@sound' tools/audio/make_audio.py | sed -n 's/^def \([a-z_]*\)().*/\1/p')}
export BLENDER
printf '%s\n' $names | xargs -P 4 -n 6 sh -c '"$BLENDER" -b --factory-startup --python-exit-code 1 --python tools/audio/make_audio.py -- "$@" 2>&1 | grep -E "^SUONO|Error|line [0-9]+" || true' _
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
# Le musiche ricominciano da sole.
again=0
for name in surface dungeon boss title ending city ringer arena; do
	file=assets/audio/$name.ogg.import
	if [ -f "$file" ] && grep -q '^loop=false' "$file"; then sed -i '' 's/^loop=false/loop=true/' "$file"; again=1; fi
done
[ $again = 0 ] || "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
