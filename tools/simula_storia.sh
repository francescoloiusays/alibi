#!/bin/bash
# Come finisce la storia, per tipo di giocatore che alla fine nega. Un processo ciascuno.
cd "$(dirname "$0")/.." || exit 1
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
for g in "ricorda tutto" "ricorda 8 frasi" "ricorda 4 frasi" "non ricorda" "senza giornale" "a caso" "sempre si" "sempre no"; do
	tools/con_tempo.sh 120 "$G" --headless --path . --script res://tools/simula_storia.gd -- "$g" 2>&1 | grep -vE '^Godot|^$' &
done
wait
