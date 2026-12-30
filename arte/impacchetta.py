"""Mette le passate dei volti e delle stanze nelle immagini che usa il gioco. Uso: impacchetta.py <volti> <stanze> <gioco>

<gioco> e' la cartella del progetto: le immagini vanno in assets/noir, la posizione degli occhi in data/occhi.json.
Chi non c'e' in <volti> o in <stanze> resta com'era.

volto_a: rosso/verde/blu = luce da sinistra, dal centro, da destra; trasparenza = sagoma
volto_b: rosso = controluce, verde = colore d'accento, blu = occhi
stanza:  rosso = luce, verde = rosso acceso, blu = vetri
"""
import json
import pathlib
import sys

import numpy as np
from PIL import Image

LIVELLI = 80                     # meno sfumature = file leggeri; i bordi li taglia lo shader


def leggi(file):
    return np.asarray(Image.open(file).convert("RGB")).astype(np.float32) / 255.0


def pochi(x):
    return (np.round(np.clip(x, 0, 1) * (LIVELLI - 1)) / (LIVELLI - 1) * 255).astype(np.uint8)


def volto(cartella, uscita):
    p = {n: leggi(cartella / f"{n}.png")[..., 0] for n in ("chiave_s", "chiave_c", "chiave_d", "contro")}
    m = leggi(cartella / "maschere.png")
    sagoma = pochi(m[..., 0])
    a = np.dstack([pochi(p["chiave_s"]), pochi(p["chiave_c"]), pochi(p["chiave_d"]), sagoma])
    b = np.dstack([pochi(p["contro"]), pochi(m[..., 1]), pochi(m[..., 2])])
    Image.fromarray(a).save(uscita / f"volto_{cartella.name}_a.png", optimize=True)
    Image.fromarray(b).save(uscita / f"volto_{cartella.name}_b.png", optimize=True)
    return json.loads((cartella / "occhi.json").read_text())


def stanza(luce, uscita):
    nome = luce.name.removesuffix("_luce.png")
    m = leggi(luce.with_name(f"{nome}_maschere.png"))
    l = leggi(luce)[..., 0]
    pieno = m[..., 0]
    tutto = np.dstack([(l * 255).astype(np.uint8), pochi(m[..., 1]), pochi(m[..., 2] * (1 - pieno))])
    Image.fromarray(tutto).save(uscita / f"scena_{nome}.png", optimize=True)


def main():
    volti, stanze, gioco = (pathlib.Path(x) for x in sys.argv[1:4])
    uscita, file_occhi = gioco / "assets/noir", gioco / "data/occhi.json"
    if not uscita.is_dir():
        sys.exit(f"{gioco} non sembra il gioco: manca assets/noir")
    occhi = {c.name: volto(c, uscita) for c in sorted(volti.iterdir()) if c.is_dir()}
    if occhi:
        prima = json.loads(file_occhi.read_text()) if file_occhi.exists() else {}
        file_occhi.write_text(json.dumps(prima | occhi, indent="\t", sort_keys=True) + "\n")
    for luce in sorted(stanze.glob("*_luce.png")):
        stanza(luce, uscita)
    print(len(occhi), "volti,", len(list(uscita.glob("scena_*.png"))), "scene,", round(sum(f.stat().st_size for f in uscita.iterdir()) / 1e6, 1), "MB")


if __name__ == "__main__":
    main()
