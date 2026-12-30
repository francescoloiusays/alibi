#!/bin/zsh
# Rende tutti i volti, due alla volta. Uso: rendi_tutti.sh <cartella> [larghezza] [campioni] [nomi...]
cd "${0:h}"
cartella=$1; largo=${2:-1024}; campioni=${3:-28}; shift $(( $# < 3 ? $# : 3 ))
nomi=("$@")
(( $#nomi )) || nomi=(ispettore quaglia valsecchi malaspina canarino rovere giudice)
coda() {
  for v in "$@"; do
    /Applications/Blender.app/Contents/MacOS/Blender -b --python scena.py -- ${v%:*} ${v#*:} "$cartella/${v%:*}_${v#*:}" $largo $campioni > "$cartella/${v/:/_}.txt" 2>&1
    grep -E "FATTO|Error" "$cartella/${v/:/_}.txt" || echo "NON RIUSCITO $v"
  done
}
coda ${^nomi}:calmo & coda ${^nomi}:furioso & wait
