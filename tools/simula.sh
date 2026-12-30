#!/bin/bash
# Percentuale di casi superati, livelli 1-6, per tipo di giocatore. Un processo ciascuno.
cd "$(dirname "$0")/.." || exit 1
G=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
for g in "ricorda tutto" "ricorda 5 frasi" "ricorda 3 frasi" "solo fascicolo" "a caso" "sempre si" "sempre no" "generi"; do
	tools/con_tempo.sh 170 "$G" --headless --path . --script res://tools/simula.gd -- "$g" 2>&1 | grep -vE '^Godot|^$' &
done
wait
