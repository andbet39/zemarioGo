#!/usr/bin/env bash
# Uso: tools/web.sh [--prova | --wifi | --vercel]   esporta il gioco in build/web; --prova lo apre a questo computer, --wifi anche alla rete di casa;
# --vercel lo copia in web/, la cartella che va su GitHub e che Vercel pubblica.
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/env.sh
"$GODOT" --headless --path . res://tools/run.tscn -- webfiles 2>&1 | grep "File per il web"
mkdir -p build/web && touch build/.gdignore
# torch.gd non esiste più: lo nomina solo la memoria dell'editor in .godot, nessun file del gioco lo usa.
"$GODOT" --headless --path . --export-release Web build/web/index.html 2>&1 | grep -E "ERROR|Parse" | grep -vE "Dummy|resources still|torch.gd" || true
# I dati di questa verifica stanno in una casa provvisoria: la partita vera di chi lavora non si tocca.
export CHECK_HOME=$(mktemp -d)
trap 'rm -rf "$CHECK_HOME"' EXIT
# Apre ogni stanza e schermata dal pacchetto appena fatto: se manca un pezzo si vede qui, non nel browser.
missing=$(ls rooms/*.tscn arena/arena.tscn ui/title.tscn ui/prologue.tscn ui/ending.tscn ui/dawn.tscn ui/sunrise.tscn ui/another_night.tscn ui/realm_map.tscn | grep -vE "test_room|_prova" | xargs -P 4 -I{} sh -c \
	'cd build && HOME="$CHECK_HOME" "$GODOT" --headless --main-pack web/index.pck --quit-after 90 "res://{}" 2>&1 | grep -E "ERROR|invalid UID" | grep -vE "leaked|still in use|never freed" | sed "s|^|{}: |"' | sort | uniq -c | head -20)
if [ -n "$missing" ]; then
	echo "MANCA QUALCOSA:"; echo "$missing"; exit 1
fi
cp fonts/eb_garamond/OFL.txt build/web/EBGaramond-OFL.txt  # la licenza viaggia con il carattere
rm -rf "$CHECK_HOME"  # exec, qui sotto, salterebbe la pulizia
du -sh build/web
case "${1:-}" in
	--prova) exec python3 tools/serve.py ;;
	--vercel)
		mkdir -p web
		rsync -a --delete --exclude .gdignore build/web/ web/
		touch web/.gdignore  # Godot non deve importarla
		echo "Pronta in web/: ora commit e push" ;;
	--wifi)
		echo "Dal telefono: http://$(ipconfig getifaddr en0):8060"
		exec python3 tools/serve.py --wifi ;;
esac
