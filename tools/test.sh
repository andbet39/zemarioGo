#!/usr/bin/env bash
# Uso: tools/test.sh [filtro]   esegue i file tests/test_*.gd che contengono il filtro.
# Ogni file gira in un processo suo, al massimo 8 insieme, i più lunghi per primi.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
"$GODOT" --headless --path . --import >/dev/null 2>&1

files=$(ls tests | grep '^test_.*\.gd$' | grep -v '^test_case\.gd$' | grep -F -- "${1:-}")
if [ -z "$files" ]; then
	echo "FALLITO: nessun test contiene \"${1:-}\""
	exit 1
fi
export logs
{ echo "$files" | grep -E 'routes|stars'; echo "$files" | grep -vE 'routes|stars'; } | xargs -P 8 -I{} sh -c \
	'"$GODOT" --headless --fixed-fps 60 --path . res://tests/run.tscn -- "{}" >"$logs/{}.log" 2>&1; echo $? >"$logs/{}.rc"'

ok=0; fail=0; broken=0
for file in $files; do
	log="$logs/$file.log"
	# Il disegnatore finto di Godot senza finestra lascia sempre qualche shader alla chiusura: non è nostro.
	sed -i '' "/RID allocations of type '.*Dummy/d" "$log"
	grep -v -e '^$' -e '^Godot Engine' -e '^[0-9]* ok, [0-9]* fail$' "$log"
	total=$(grep -E '^[0-9]+ ok, [0-9]+ fail$' "$log" | tail -n 1)
	if [ -z "$total" ] || grep -qE 'SCRIPT ERROR|Parse Error|^ERROR' "$log"; then
		echo "FALLITO: errori in $file"
		broken=1
	fi
	[ "$(cat "$logs/$file.rc")" = 0 ] || broken=1
	set -- ${total:-0 ok, 0 fail}
	ok=$((ok + $1)); fail=$((fail + $3))
done
echo "$ok ok, $fail fail"
exit "$broken"
