"""Anteprima fuori dal gioco: le stesse formule dello shader (assets/noir/volto.gdshader), con numpy."""
import sys

import numpy as np
from PIL import Image


def leggi(cartella, nome):
    return np.asarray(Image.open(f"{cartella}/{nome}.png").convert("RGB")).astype(np.float32) / 255.0


def gradino(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def componi(cartella, lampada=0.0, accento=(0.80, 0.04, 0.07), durezza=1.0, occhi=0.85):
    s, c, d, contro = (leggi(cartella, n)[..., 0] for n in ("chiave_s", "chiave_c", "chiave_d", "contro"))
    m = leggi(cartella, "maschere")
    chiave = c * (1 - abs(lampada)) + (s if lampada < 0 else d) * abs(lampada)
    duro = gradino(0.34, 0.46, chiave)
    mezzo = np.clip(chiave, 0, 1) ** 1.6 * 0.34
    lume = np.maximum(duro * (0.55 + 0.45 * gradino(0.42, 0.85, chiave)) * durezza, mezzo)
    lume = np.maximum(lume, gradino(0.42, 0.62, contro) * 0.92 + contro * 0.10)
    lume = np.maximum(lume, m[..., 2] * occhi)
    colore = np.repeat(lume[..., None], 3, 2)
    rosso = np.array(accento) * (0.25 + 1.1 * np.maximum(lume, np.maximum(chiave, contro) ** 0.7))[..., None]
    a = m[..., 1:2]
    colore = colore * (1 - a) + rosso * a
    return Image.fromarray((np.clip(colore, 0, 1) * 255).astype(np.uint8))


if __name__ == "__main__":
    cartella, uscita = sys.argv[1:3]
    giallo = "canarino" in cartella
    pezzi = [componi(cartella, x, (0.86, 0.66, 0.03) if giallo else (0.80, 0.04, 0.07)) for x in (-1, 0, 1)]
    w, h = pezzi[0].size
    foglio = Image.new("RGB", (w * 3 + 16, h), (90, 90, 90))
    for i, p in enumerate(pezzi):
        foglio.paste(p, (i * (w + 8), 0))
    foglio.save(uscita)
