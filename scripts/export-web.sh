#!/bin/bash
# Builds the browser test version into build/web, laid out for a claude.ai artifact page.
#   scripts/export-web.sh [build number shown in the game]
# The page host takes files up to 32 MB and refuses .pck, so the engine is split in two and the game data is
# stored as text; web/index.html puts both back together.
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-$(scripts/install-godot.sh)}"
raw=build/web-raw out=build/web
rm -rf "$raw" "$out"
mkdir -p "$raw" "$out"
if [ $# -gt 0 ]; then
  echo "$1" > game/build.txt
  trap 'rm -f game/build.txt' EXIT
fi
"$godot" --headless --path game --import > /dev/null 2>&1
"$godot" --headless --path game --export-release Web "$PWD/$raw/shellbound.html" > build/export-web.log 2>&1 || { tail -40 build/export-web.log; exit 1; }
if grep -E '^(.\[[0-9;]*m)*(SCRIPT )?ERROR:' build/export-web.log; then exit 1; fi
cp "$raw/shellbound.js" "$raw"/*.worklet.js "$out/"
head -c 20000000 "$raw/shellbound.wasm" > "$out/engine-1.wasm"
tail -c +20000001 "$raw/shellbound.wasm" > "$out/engine-2.wasm"
python3 - "$raw" "$out" <<'P'
import base64, json, os, sys
raw, out = sys.argv[1:]
pack = open(f"{raw}/shellbound.pck", "rb").read()
json.dump({"data": base64.b64encode(pack).decode()}, open(f"{out}/game.json", "w"))
page = open("web/index.html").read()
page = page.replace("/*WASM*/1", str(os.path.getsize(f"{raw}/shellbound.wasm"))).replace("/*PACK*/1", str(len(pack)))
open(f"{out}/index.html", "w").write(page)
P
cp web/poster.jpg "$out/"
ls -la "$out"
