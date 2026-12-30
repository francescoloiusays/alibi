#!/usr/bin/env python3
"""Sei scimmie sul gioco vero, ognuna con i suoi salvataggi in una cartella provvisoria.

Uso: python3 tools/scimmia.py [mosse] [primo seme]     circa un minuto con le mosse predefinite
Esce con 1 se hanno trovato guasti.
"""
import collections
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

GIOCO = pathlib.Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
SCIMMIE = 6
FOTOGRAMMI = "30"           # tempo finto: il gioco corre senza aspettare l'orologio


def lancia(seme, mosse):
    with tempfile.TemporaryDirectory(prefix="alibi_scimmia_") as casa:
        ambiente = os.environ | {"HOME": casa, "XDG_DATA_HOME": casa, "XDG_CONFIG_HOME": casa}
        comando = ["nice", "-n", "10", "tools/con_tempo.sh", "240", GODOT, "--headless", "--fixed-fps", FOTOGRAMMI, "--path", ".",
                   "--script", "res://tools/scimmia.gd", "--", str(seme), str(mosse)]
        esito = subprocess.run(comando, cwd=GIOCO, capture_output=True, text=True, env=ambiente)
    righe = (esito.stdout + esito.stderr).splitlines()
    guasti = [r for r in righe if r.startswith("GUASTO")]
    for i, r in enumerate(righe):
        if re.search(r"\b(ERROR|WARNING)\b", r):
            guasti.append(" ".join(x.strip() for x in righe[i:i + 5]))
    fatto = [json.loads(r[6:]) for r in righe if r.startswith("FATTO ")]
    if not fatto:
        guasti.append(f"GUASTO scimmia {seme}: il gioco si e' chiuso da solo\n" + "\n".join(righe[-8:]))
    return seme, fatto[0] if fatto else {"conti": {}, "nodi": [], "orfani": 0}, guasti


def main():
    mosse = int(sys.argv[1]) if len(sys.argv) > 1 else 6000
    primo = int(sys.argv[2]) if len(sys.argv) > 2 else 1
    conti, guasti = collections.Counter(), collections.Counter()
    with ThreadPoolExecutor(SCIMMIE) as gruppo:
        for seme, dati, suoi in gruppo.map(lambda s: lancia(s, mosse), range(primo, primo + SCIMMIE)):
            conti.update(dati["conti"])
            for g in suoi:
                guasti[re.sub(r"scimmia \d+, mossa \d+: ", "", g)[:420]] += 1
            nodi = dati["nodi"]
            print(f"scimmia {seme}: nodi al titolo da {nodi[0]} a {nodi[-1]} (massimo {max(nodi)}, {len(nodi)} visite), orfani {dati['orfani']:.0f}" if nodi else f"scimmia {seme}: mai tornata al titolo")
    print("mosse:", ", ".join(f"{k[6:]} {v}" for k, v in sorted(conti.items()) if k.startswith("mossa/")))
    print("schermate:", ", ".join(f"{k[10:]} {v}" for k, v in sorted(conti.items()) if k.startswith("schermata/")))
    print(f"GUASTI: {sum(guasti.values())}")
    for g, n in guasti.most_common(25):
        print(f"  {n}x {g}")
    sys.exit(1 if guasti else 0)


if __name__ == "__main__":
    main()
