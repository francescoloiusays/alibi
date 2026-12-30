#!/bin/bash
# Mette online la versione web: fa i test, esporta e carica build/web sul ramo gh-pages, che GitHub mostra come pagina.
# Il ramo tiene solo l'ultima versione: sono 55 MB e la storia del gioco sta gia' su main.
# Uso: bash tools/pubblica.sh [remoto]
set -euo pipefail
cd "$(dirname "$0")/.."
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
REMOTO=${1:-origin}
WEB=build/web
TEMP=$(mktemp -d)
trap 'rm -rf "$TEMP"' EXIT
fermati() { echo "Non pubblicato: $1" >&2; exit 1; }

git remote get-url "$REMOTO" >/dev/null 2>&1 || fermati "non c'e' il remoto «$REMOTO»"
[ -z "$(git status --porcelain)" ] || fermati "ci sono modifiche senza commit"

echo "Test..."
bash tests/tutti.sh > "$TEMP/test.txt" 2>&1 || { grep -E 'FALLITO|^(FAIL|ERROR)' "$TEMP/test.txt" >&2 || true; fermati "un test non passa"; }

echo "Esportazione..."
mkdir -p "$WEB"
touch "$TEMP/prima"
"$G" --headless --path . --export-release "Web" "$WEB/index.html" > "$TEMP/esporta.txt" 2>&1 || { tail -5 "$TEMP/esporta.txt" >&2; fermati "l'esportazione e' fallita"; }
for f in index.html index.js index.wasm index.pck; do
	[ -s "$WEB/$f" ] && [ "$WEB/$f" -nt "$TEMP/prima" ] || fermati "$f non e' stato riscritto"     # Godot puo' fallire e uscire lo stesso con 0
done
touch "$WEB/.nojekyll"

echo "Caricamento..."
radice=$PWD
in_web() { (cd "$WEB" && GIT_INDEX_FILE="$TEMP/indice" git --git-dir="$radice/.git" --work-tree=. "$@"); }     # un indice a parte: main non si tocca
in_web add -A -f .
versione=$(git commit-tree "$(in_web write-tree)" -m "Versione web di $(git rev-parse --short HEAD)")
git push --quiet --force "$REMOTO" "$versione:refs/heads/gh-pages"
echo "Fatto: fra un minuto o due la pagina e' aggiornata."
