#!/usr/bin/env python3
"""Sintetizza i suoni del prototipo in assets/suoni. Uso: python3 tools/genera_suoni.py"""
import math
import random
import struct
import wave
from pathlib import Path

FREQ = 22050
USCITA = Path(__file__).resolve().parent.parent / "assets" / "suoni"


def scrivi(nome, campioni):
    picco = max(abs(c) for c in campioni) or 1.0
    dati = b"".join(struct.pack("<h", int(c / picco * 0.85 * 32767)) for c in campioni)
    with wave.open(str(USCITA / f"{nome}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(FREQ)
        f.writeframes(dati)


def genera(durata, funzione):
    n = int(durata * FREQ)
    coda = int(0.01 * FREQ)  # sfuma la fine: niente schiocchi
    return [funzione(i / FREQ) * min(1.0, (n - i) / coda) for i in range(n)]


def somma(*tracce):
    n = max(map(len, tracce))
    return [sum(t[i] for t in tracce if i < len(t)) for i in range(n)]


def seno(f, t):
    return math.sin(2 * math.pi * f * t)


def rumore_filtrato(durata, taglio, seme):
    """Rumore con un passa-basso a un polo; taglio tra 0 (cupo) e 1 (aperto)."""
    caso = random.Random(seme)
    y, esito = 0.0, []
    for _ in range(int(durata * FREQ)):
        y += taglio * (caso.uniform(-1, 1) - y)
        esito.append(y)
    return esito


def inviluppo(campioni, discesa, attacco=0.001):
    return [c * min(1.0, i / FREQ / attacco) * math.exp(-i / FREQ / discesa) for i, c in enumerate(campioni)]


def contrabbasso(f=55.0, durata=1.1):
    """Corda pizzicata Karplus-Strong, con un po' di cassa."""
    periodo = int(FREQ / f)
    caso = random.Random(7)
    corda = [caso.uniform(-1, 1) for _ in range(periodo)]
    for _ in range(6):
        corda = [(corda[i] + corda[i - 1]) / 2 for i in range(periodo)]
    esito = []
    for i in range(int(durata * FREQ)):
        k = i % periodo
        esito.append(corda[k])
        corda[k] = 0.4985 * (corda[k] + corda[(k + 1) % periodo])
    cassa = genera(durata, lambda t: 0.25 * seno(f, t) * math.exp(-t / 0.35))
    return inviluppo(somma(esito, cassa), 0.55, 0.003)


def main():
    USCITA.mkdir(parents=True, exist_ok=True)
    scrivi("tasto", inviluppo(rumore_filtrato(0.05, 0.6, 1), 0.007))
    scrivi("tic", inviluppo(genera(0.05, lambda t: seno(1900, t) + 0.5 * seno(3100, t)), 0.006))
    scrivi("carta", inviluppo(rumore_filtrato(0.2, 0.35, 2), 0.06, 0.03))
    scrivi("basso", contrabbasso())
    tonfo = genera(0.5, lambda t: seno(95 * math.exp(-t * 6) + 38, t) * math.exp(-t / 0.13))
    scrivi("segno", somma(tonfo, inviluppo(rumore_filtrato(0.2, 0.25, 3), 0.03)))
    scrivi("prova", somma(inviluppo(rumore_filtrato(0.25, 0.5, 4), 0.045),
                          genera(0.3, lambda t: 0.6 * seno(120, t) * math.exp(-t / 0.06))))
    accordo = [220.0, 277.18, 329.63, 440.0]
    scrivi("salvo", genera(1.8, lambda t: sum(
        seno(f, t) * math.exp(-max(0.0, t - k * 0.09) / 0.6) * (t > k * 0.09) for k, f in enumerate(accordo))))
    scrivi("scoperto", genera(1.8, lambda t: (
        seno(73.4, t) + 0.8 * seno(77.8, t) + 0.5 * seno(110, t)) * min(1, t / 0.02) * math.exp(-t / 0.7)))


if __name__ == "__main__":
    main()
