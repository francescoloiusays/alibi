#!/bin/bash
# Lancia un comando e lo ferma davvero dopo N secondi (Godot con finestra ignora SIGALRM).
# uso: tools/con_tempo.sh SECONDI comando argomenti...
# La guardia non tiene aperta l'uscita (altrimenti chi legge con una pipe aspetta fino allo scadere).
secondi=$1; shift
"$@" &
pid=$!
( sleep "$secondi"; kill -9 "$pid" 2>/dev/null ) >/dev/null 2>&1 </dev/null &
guardia=$!
wait "$pid"; esito=$?
pkill -P "$guardia" 2>/dev/null
kill "$guardia" 2>/dev/null
exit $esito
