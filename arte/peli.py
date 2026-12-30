"""Capelli, baffi e sopracciglia: ciocche pettinate sopra la pelle."""
import math
import random

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def pettina(u, nome, materiale, dove, direzione, quanti, lungo, spessore=0.00012, stacco=0.004, passi=9, caos=0.12, alza=0.35, seme=1,
            zona=None, base=None):
    """dove(punto) -> 0..1 quanta probabilita' di avere peli; direzione(punto) -> Vector verso cui pettinarli."""
    caso = random.Random(seme)
    mesh = (base or u["corpo"]).data
    mesh.calc_loop_triangles()
    pelle = BVHTree.FromPolygons([v.co for v in mesh.vertices], [p.vertices for p in mesh.polygons])
    triangoli = []
    pesi = []
    for t in mesh.loop_triangles:
        if zona is not None and not all(i in zona for i in t.vertices):
            continue
        a, b, c = (mesh.vertices[i].co for i in t.vertices)
        centro = (a + b + c) / 3
        p = dove(centro)
        if p > 0:
            triangoli.append((a, b, c, t.normal.copy(), p))
            pesi.append(t.area * p)
    if not triangoli:
        raise ValueError(f"{nome}: nessuna radice")
    ciocche = []
    for a, b, c, n, _ in caso.choices(triangoli, pesi, k=quanti):
        r1, r2 = math.sqrt(caso.random()), caso.random()
        p = a * (1 - r1) + b * r1 * (1 - r2) + c * r1 * r2
        if dove(p) < caso.random() * 0.98:
            continue
        ciocche.append(_ciocca(caso, pelle, p, n, direzione, lungo(p) if callable(lungo) else lungo, stacco, passi, caos, alza))
    return _curve(nome, ciocche, passi + 1, spessore, materiale)


def _ciocca(caso, pelle, radice, normale, direzione, lungo, stacco, passi, caos, alza):
    lungo *= caso.uniform(0.75, 1.1)
    storta = Vector((caso.gauss(0, caos), caso.gauss(0, caos), caso.gauss(0, caos)))
    quota = stacco * caso.uniform(0.25, 1.25)
    p, punti = radice.copy(), [radice.copy()]
    for i in range(passi):
        t = (i + 1) / passi
        d = (direzione(p) + storta + normale * alza * (1 - t)).normalized()
        p = p + d * (lungo / passi)
        vicino, n, _, dist = pelle.find_nearest(p)
        voluta = quota * min(1.0, t * 2.5)
        if vicino is not None and (p - vicino).dot(n) < voluta:
            p = vicino + n * voluta
        punti.append(p.copy())
    return punti


def _curve(nome, ciocche, lunghezza, spessore, materiale):
    dati = bpy.data.hair_curves.new(nome)
    dati.add_curves([lunghezza] * len(ciocche))
    dati.position_data.foreach_set("vector", [x for c in ciocche for p in c for x in p])
    raggi = dati.attributes.get("radius") or dati.attributes.new("radius", "FLOAT", "POINT")
    raggi.data.foreach_set("value", [spessore * (1.0 - 0.75 * i / (lunghezza - 1)) for _ in ciocche for i in range(lunghezza)])
    dati.materials.append(materiale)
    o = bpy.data.objects.new(nome, dati)
    bpy.context.scene.collection.objects.link(o)
    return o


def _bocca(u):
    """Centro e bordo superiore delle labbra."""
    labbra = [u["corpo"].data.vertices[i].co for i in u["labbra"]]
    return sum(labbra, Vector()) / len(labbra), max(v.z for v in labbra)


def sopracciglia(u, materiale, folte=1.0, lungo=0.011):
    pezzi = []
    for occhio, lato in ((u["punti"]["occhio_s"], 1), (u["punti"]["occhio_d"], -1)):
        def dove(p, c=occhio, l=lato):
            t = (l * (p.x - c.x) + 0.020) / 0.048
            if not 0 <= t <= 1 or p.y > c.y + 0.03:
                return 0
            arco = c.z + 0.0185 + 0.006 * math.sin(math.pi * min(1, t * 0.8 + 0.1)) - 0.004 * t * t
            alto = 0.0048 * folte * (1 - 0.65 * t)
            return max(0.0, 1 - ((p.z - arco) / alto) ** 2)
        pezzi.append(pettina(u, "sopracciglio", materiale, dove, lambda p, l=lato: Vector((l, 0, 0.18)), int(900 * folte), lungo, 0.00016,
                             0.0022, 5, 0.22, 0.3, 7 + lato))
    return pezzi


def baffi(u, materiale, tipo="punte"):
    centro, su = _bocca(u)
    largo, alto, lungo, quanti = {"punte": (0.030, 0.012, 0.026, 3600), "folti": (0.034, 0.017, 0.024, 5200), "sottili": (0.027, 0.0045, 0.010, 1100)}[tipo]
    base = su + (0.0035 if tipo == "sottili" else 0.001)

    def dove(p):
        x = abs(p.x - centro.x)
        if x > largo or p.y > centro.y + 0.03:
            return 0
        giu = base - 0.35 * max(0, x - 0.016)
        return 1.0 if giu <= p.z <= giu + alto * (1 - 0.5 * (x / largo) ** 2) and (tipo != "sottili" or x > 0.0022) else 0

    def verso(p):
        l = math.copysign(1, p.x - centro.x)
        return Vector((l * (0.6 + min(1, abs(p.x - centro.x) / 0.02)), 0, -0.75 if tipo == "folti" else -0.42))
    return [pettina(u, "baffi", materiale, dove, verso, quanti, lungo, 0.00016, 0.0055 if tipo != "sottili" else 0.002, 6, 0.14, 0.6, 3)]


def _cranio(u):
    """Il centro della testa, da cui decidere davanti, dietro, sopra e lati."""
    o = (u["punti"]["occhio_s"] + u["punti"]["occhio_d"]) / 2
    return Vector((o.x, o.y + 0.085, o.z + 0.035))


def indietro(u, materiale, attaccatura=0.0, quanti=26000):
    """Capelli impomatati, tirati all'indietro."""
    c = _cranio(u)

    def dove(p):
        fronte = c.z + 0.030 + attaccatura - 0.35 * max(0.0, abs(p.x) - 0.045)
        return 1.0 if p.y > c.y - 0.02 or p.z > fronte else 0.0
    return [pettina(u, "capelli", materiale, dove, lambda p: Vector(((p.x - c.x) * 2.5, 1.0, 0.10 if p.y < c.y else -0.75)), quanti, 0.055,
                    0.00017, 0.0045, 11, 0.06, 0.40, 5, u["cuoio"])]


def ciuffo(u, materiale, quanti=20000):
    """Corti e spettinati, con un ciuffo che scende."""
    c = _cranio(u)

    def dove(p):
        return 1.0 if p.y > c.y - 0.01 or p.z > c.z + 0.026 else 0.0

    def verso(p):
        return Vector(((p.x - c.x) * 6 + 0.55, -0.55 if p.y < c.y + 0.03 else 0.5, 0.45 if p.z > c.z + 0.05 else -0.8))
    return [pettina(u, "capelli", materiale, dove, verso, quanti, 0.042, 0.00018, 0.014, 9, 0.42, 1.0, 5, u["cuoio"])]


def corti(u, materiale, quanti=9000):
    """Solo ai lati e dietro: sopra c'e' il berretto."""
    c = _cranio(u)
    return [pettina(u, "capelli", materiale, lambda p: 1.0 if p.z < c.z + 0.03 else 0.0, lambda p: Vector((0, 0.8, -0.8)), quanti, 0.012,
                    0.00017, 0.003, 5, 0.2, 0.5, 5, u["cuoio"])]


def corona(u, materiale, quanti=15000):
    """Calvo sopra, ciuffi bianchi e ricci sopra le orecchie."""
    c = _cranio(u)

    def dove(p):
        return 1.0 if p.z < c.z + 0.012 and abs(p.x - c.x) > 0.045 or p.z < c.z - 0.01 else 0.0
    return [pettina(u, "capelli", materiale, dove, lambda p: Vector((math.copysign(1.0, p.x - c.x), 0.35, 0.15)), quanti, 0.040,
                    0.00020, 0.016, 10, 0.75, 1.3, 5, u["cuoio"])]


def crocchia(u, materiale, quanti=30000):
    """Tirati verso la nuca in alto, raccolti in uno chignon."""
    c = _cranio(u)
    nodo = Vector((c.x, c.y + 0.088, c.z + 0.086))

    def dove(p):
        return 1.0 if p.y > c.y - 0.02 or p.z > c.z + 0.020 - 0.30 * max(0.0, abs(p.x) - 0.045) else 0.0
    pezzi = [pettina(u, "capelli", materiale, dove, lambda p: (nodo - p).normalized(), quanti, 0.055, 0.00016, 0.006, 11, 0.05, 0.40, 5, u["cuoio"])]
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=0.036, location=nodo)
    palla = bpy.context.object
    palla.scale = (1.15, 0.9, 0.86)
    palla.data.materials.append(materiale)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    pezzi.append(pettina(u, "chignon", materiale, lambda p: 1.0, lambda p: Vector((-(p.z - nodo.z), 0.15, p.x - nodo.x)).normalized(), 9000, 0.055,
                         0.00016, 0.006, 12, 0.10, 0.2, 6, None, palla))
    return pezzi + [palla]
