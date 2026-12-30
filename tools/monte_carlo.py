#!/usr/bin/env python3
"""Monte Carlo di Alibi: migliaia di partite con giocatori a sorte, poi un rapporto.

Uso: python3 tools/monte_carlo.py [quanto]     quanto = 1 (circa un minuto), 0.1 per una prova veloce, 1.6 per margini piu' stretti
Scrive docs/monte_carlo.txt. Esce con 1 se ha trovato guasti.
"""
import collections
import json
import math
import os
import pathlib
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

GIOCO = pathlib.Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")
INSIEME = 6                 # processi alla volta: due processori restano liberi
TEMPO_MASSIMO = "240"
# modo: (processi, partite per processo)
LAVORI = {"storia": (6, 130), "normale": (6, 130), "facile": (6, 130), "perfetti": (2, 90), "casi": (4, 330), "automi": (3, 28), "scelte": (3, 12)}
SEMI = {"storia": 100_000, "normale": 1_100_000, "facile": 1_300_000, "perfetti": 300_000, "casi": 500_000, "automi": 700_000, "scelte": 900_000}
FINALI = {1: "Lo sguardo (libero)", 2: "Il chiodo (libero)", 3: "Due tazze (libero)", 4: "L'ultimo tram", 5: "Una mano eccellente", 6: "Un'altra sera"}
LIBERI = (1, 2, 3)


def lancia(lavoro):
    modo, seme, quante = lavoro
    comando = ["nice", "-n", "10", "tools/con_tempo.sh", TEMPO_MASSIMO, GODOT, "--headless", "--path", ".", "--script",
               "res://tools/monte_carlo.gd", "--", modo, str(seme), str(quante)]
    esito = subprocess.run(comando, cwd=GIOCO, capture_output=True, text=True)
    righe = (esito.stdout + esito.stderr).splitlines()
    guasti = [r for r in righe if r.startswith("GUASTO") or re.search(r"\b(ERROR|WARNING)\b", r)]
    dati = [json.loads(r[5:]) for r in righe if r.startswith("DATI ")]
    if not dati:
        guasti.append(f"GUASTO {modo} da {seme}: il processo non e' arrivato in fondo\n" + "\n".join(righe[-5:]))
    return modo, dati[0] if dati else {"conti": {}, "tempi": {}}, guasti


def intervallo(quanti, su):
    """Da quanto a quanto puo' essere la percentuale vera, al 95% (Wilson)."""
    p, z = quanti / su, 1.96
    centro = (p + z * z / (2 * su)) / (1 + z * z / su)
    mezzo = z * math.sqrt(p * (1 - p) / su + z * z / (4 * su * su)) / (1 + z * z / su)
    return max(0.0, 100 * (centro - mezzo)), min(100.0, 100 * (centro + mezzo))


def quota(quanti, su):
    if not su:
        return "-"
    da, a = intervallo(quanti, su)
    return f"{100 * quanti / su:3.0f}% (tra {da:.0f} e {a:.0f})"


def gruppo(conti, inizio):
    """{resto del nome: quante volte} per i conti che cominciano cosi'."""
    return {k[len(inizio):]: v for k, v in conti.items() if k.startswith(inizio)}


def tabella_finali(conti):
    per_chi = collections.defaultdict(collections.Counter)
    for chiave, n in gruppo(conti, "finale/").items():
        chi, finale = chiave.rsplit("/", 1)
        per_chi[chi][int(finale)] += n
    return per_chi


def righe_finali(conti):
    per_chi = tabella_finali(conti)
    ordine = sorted(per_chi, key=lambda c: (c == "non ragiona", 99 if c.endswith("tutto") else int("".join(filter(str.isdigit, c)) or 100)))
    for chi in ordine:
        n = per_chi[chi]
        su = sum(n.values())
        yield f"  {chi:<16} {su:>5} partite   libero {quota(sum(n[f] for f in LIBERI), su):<20} " + "  ".join(f"{f}:{100 * n[f] / su:3.0f}%" for f in FINALI)


def righe_domande(conti):
    copione = json.loads((GIOCO / "data/storia.json").read_text())
    chieste = gruppo(conti, "domanda/")
    mai = [d["id"] for d in copione["domande"] if d["id"] not in chieste]
    rare = sorted((n, i) for i, n in chieste.items() if not i.startswith("giudice_"))[:3]
    sciolte = [d["id"] for d in json.loads((GIOCO / "data/domande.json").read_text())]
    mai_sciolte = [i for i in sciolte if i not in gruppo(conti, "caso/")]
    yield f"  Domande della storia: {len(copione['domande']) - len(mai)} su {len(copione['domande'])} uscite almeno una volta" + (f"; mai: {', '.join(mai)}" if mai else "")
    yield "  Le piu' rare: " + ", ".join(f"{i} ({n})" for n, i in rare)
    yield f"  Domande dei casi sciolti: {len(sciolte) - len(mai_sciolte)} su {len(sciolte)}" + (f"; mai: {', '.join(mai_sciolte)}" if mai_sciolte else "")


def varianti_mai_lette(conti):
    lette = set(gruppo(conti, "variante/"))
    tutte = set()

    def cerca(x):
        if isinstance(x, dict):
            if "se" in x and "testo" in x:
                tutte.add(f"{x['se']}/{x['testo'][:40]}")
            for v in x.values():
                cerca(v)
        elif isinstance(x, list):
            for v in x:
                cerca(v)
    cerca(json.loads((GIOCO / "data/storia.json").read_text()))
    return tutte, sorted(tutte - lette)


def righe_inizi(conti):
    per_volto = collections.defaultdict(collections.Counter)
    for chiave, n in gruppo(conti, "inizio/").items():
        volto, prime = chiave.split("/", 1)
        if prime:
            per_volto[volto][prime] += n
    for volto, c in per_volto.items():
        su = sum(c.values())
        uguali = sum(n * (n - 1) for n in c.values()) / (su * (su - 1)) if su > 1 else 0
        yield f"  {volto:<11} {len(c):>4} aperture diverse su {su}; due partite cominciano uguali nel {100 * uguali:.1f}% dei casi"


def righe_tempi(tempi):
    for nome in sorted(tempi):
        t = sorted(tempi[nome])
        fette = [t[int(len(t) * q)] / 60 for q in (0.05, 0.5, 0.95)]
        yield f"  {'capitolo ' + nome if nome.isdigit() else 'un caso sciolto':<16} di solito {fette[1]:.1f} min (da {fette[0]:.1f} a {fette[2]:.1f})"


def righe_livelli(conti, nomi):
    for chi in nomi:
        riga, piu_poche = f"  {chi:<16}", 10**9
        for livello in range(1, 7):
            n = gruppo(conti, f"livello/{livello}/{chi}/")
            su = sum(n.values())
            piu_poche = min(piu_poche, su)
            riga += f" {100 * n.get('salvo', 0) / max(su, 1):4.0f}%"
        yield riga + f"   ±{98 / math.sqrt(piu_poche):.0f}" if piu_poche else riga


def righe_scelte(conti):
    for capitolo in (1, 2, 3):
        n = gruppo(conti, f"scelta/{capitolo}/")
        su = sum(n.values())
        yield f"  capitolo {capitolo}: " + "   ".join(f"{k} {quota(n.get(k, 0), su)}" for k in ("libera", "giusto sì", "giusto no"))


def rapporto(conti, tempi, guasti, partite):
    tutto = collections.Counter()
    for c in conti.values():
        tutto.update(c)
    varianti, mai = varianti_mai_lette(tutto)
    memorie = [f"ricorda {m}" for m in (0, 2, 4, 6, 8, 12)] + ["ricorda tutto", "non ragiona"]
    schemi = sorted({k.split("/")[1] for k in gruppo(conti["automi"], "").keys() if k.startswith("finale/")})
    yield f"Monte Carlo di Alibi: {partite} partite, {sum(gruppo(tutto, 'domanda/').values()) + sum(gruppo(tutto, 'caso/').values())} risposte ricontrollate"
    yield f"\nGUASTI: {len(guasti)}"
    yield from (f"  {g[:300]}" for g in guasti[:20])
    yield "\nSTORIA, come finisce (al giudice risponde a sorte se ammettere o negare)"
    for nome, modo in (("DIFFICILE, il copione com'e' scritto", "storia"), ("NORMALE, senza contare il tempo in piu'", "normale"), ("FACILE, senza contare che si puo' rileggere", "facile")):
        yield f" {nome}"
        yield from righe_finali(conti[modo])
    yield " Chi non sbaglia mai"
    yield from righe_finali(conti["perfetti"])
    yield "\nSTORIA, chi non legge le domande e segue uno schema"
    yield from righe_finali(conti["automi"])
    yield "\nCASI SCIOLTI, vinti ai livelli 1-6 (in fondo il margine massimo, in punti)"
    yield from righe_livelli(conti["casi"], memorie)
    yield from righe_livelli(conti["automi"], schemi)
    yield "\nQUANTO CONTA OGNI RISPOSTA (12 seguiti immaginati per il «sì» e 12 per il «no»)"
    yield from righe_scelte(conti["scelte"])
    yield "\nVARIETA'"
    yield from righe_domande(tutto)
    yield f"  Varianti di testo lette: {len(varianti) - len(mai)} su {len(varianti)}" + (f"; mai: {mai}" if mai else "")
    yield from righe_inizi(conti["storia"] + conti["normale"] + conti["facile"] + conti["casi"])
    yield "\nDURATA stimata (3,5 parole al secondo e 1,5 secondi per decidere)"
    yield from righe_tempi(tempi)


def main():
    quanto = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
    lavori = [(modo, SEMI[modo] + i * 10_000, max(1, round(n * quanto))) for modo, (processi, n) in LAVORI.items() for i in range(processi)]
    conti, tempi, guasti = {m: collections.Counter() for m in LAVORI}, collections.defaultdict(list), []
    with ThreadPoolExecutor(INSIEME) as gruppo_di_lavoro:
        for modo, dati, suoi in gruppo_di_lavoro.map(lancia, lavori):
            conti[modo].update(dati["conti"])
            guasti += suoi
            if modo in ("storia", "casi"):
                for nome, valori in dati["tempi"].items():
                    tempi[nome] += valori
    partite = sum(n * (14 if modo == "automi" else 1) for modo, _, n in lavori)
    testo = "\n".join(rapporto(conti, tempi, guasti, partite)) + "\n"
    if quanto >= 1:
        (GIOCO / "docs/monte_carlo.txt").write_text(testo)
    print(testo)
    sys.exit(1 if guasti else 0)


if __name__ == "__main__":
    main()
