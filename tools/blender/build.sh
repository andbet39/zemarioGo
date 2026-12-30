#!/usr/bin/env bash
# Uso: tools/blender/build.sh            rigenera tutti i pezzi di make_crypt.py, make_world.py, make_faro.py, make_city.py, make_raiders.py e make_realm.py e li importa
#      tools/blender/build.sh tower gate solo quelli
set -euo pipefail
cd "$(dirname "$0")/../.."
source tools/env.sh
run() {
	"$BLENDER" -b --factory-startup --python-exit-code 1 --python "tools/blender/$1" -- "${@:2}" 2>&1 \
		| grep -E "^PEZZO|Error|error:|line [0-9]+, in|^    " || true
}
export -f run; export BLENDER
# I pezzi sono Piece("nome") o new("nome"); i predoni, le funzioni segnate con @piece.
pieces() {
	{
		grep -oE '(Piece|new)\("[a-z_]+"' "tools/blender/$1" | cut -d'"' -f2
		grep -A 1 '^@piece' "tools/blender/$1" | sed -nE 's/^def ([a-z_]+)\(.*/\1/p'
	} | sort -u
}
for script in make_crypt.py make_world.py make_faro.py make_city.py make_raiders.py make_realm.py; do
	for piece in $(pieces "$script"); do
		if [ $# -eq 0 ] || [[ " $* " == *" $piece "* ]]; then echo "$script $piece"; fi
	done
done | xargs -P 4 -L 6 bash -c 'for ((i=1;i<$#;i+=2)); do j=$((i+1)); run "${!i}" "${!j}"; done' _

# I pezzi nuovi vanno importati due volte: la prima crea il file .import, dove si indica lo script dei materiali.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
stale=$(grep -L 'import_script/path="res://world/crypt/crypt_import.gd"' assets/crypt/*.import assets/world/*.import assets/city/*.import || true)
if [ -n "$stale" ]; then
	sed -i '' -e 's#import_script/path=""#import_script/path="res://world/crypt/crypt_import.gd"#' \
		-e 's#meshes/generate_lods=true#meshes/generate_lods=false#' -e 's#meshes/ensure_tangents=true#meshes/ensure_tangents=false#' $stale
	"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
fi
# I predoni prendono il materiale da RaiderVisual: niente script, solo la rete com'è.
stale=$(grep -lE 'meshes/(generate_lods|ensure_tangents)=true' assets/raiders/*.import || true)
if [ -n "$stale" ]; then
	sed -i '' -E 's#meshes/(generate_lods|ensure_tangents)=true#meshes/\1=false#' $stale
	"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
fi
