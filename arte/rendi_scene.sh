#!/bin/zsh
# Rende le stanze e le scene grandi, una alla volta. Uso: rendi_scene.sh <cartella> [larghezza] [campioni] [nomi...]
cd "${0:h}"
cartella=$1; largo=${2:-1280}; campioni=${3:-96}; shift $(( $# < 3 ? $# : 3 ))
nomi=("$@")
(( $#nomi )) || nomi=(interrogatorio commissariato soffitta lampada cella confronto tribunale strada esodo corridoio uscita tavolo)
for n in $nomi; do
  /Applications/Blender.app/Contents/MacOS/Blender -b --python stanze.py -- $n "$cartella/$n.png" $largo $campioni > "$cartella/$n.txt" 2>&1
  grep -E "FATTO|Error" "$cartella/$n.txt" | head -3 || echo "NON RIUSCITO $n"
done
