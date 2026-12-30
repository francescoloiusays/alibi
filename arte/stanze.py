"""Gli ambienti dietro ai volti e le scene grandi: nebbia, controluce, sagome.

Uso: blender -b --python stanze.py -- <nome> <file.png> [larghezza] [campioni]
Nell'immagine: rosso = luce, verde = parte rossa accesa (stufa, brace), blu = vetri (li' il gioco fa piovere).
"""
import math
import os
import sys
import time

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import corpo
import materiali as mat
import vestiti
from scena import luce, prepara

OCCHI = 1.65                    # altezza degli occhi di chi interroga
NERO = dict(grigio=0.02, ruvido=0.8)


def scatola(x, y, z, lx, ly, lz, materiale, giro=0.0):
    """Centro e misure."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z), rotation=(0, giro, 0))
    o = bpy.context.object
    o.scale = (lx, ly, lz)
    o.data.materials.append(materiale)
    return o


def cilindro(da, a, raggio, materiale):
    da, a = Vector(da), Vector(a)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=raggio, depth=(a - da).length, location=(da + a) / 2)
    o = bpy.context.object
    o.rotation_euler = (a - da).to_track_quat("Z", "Y").to_euler()
    o.data.materials.append(materiale)
    return o


def nebbia(densa, centro=(0, 1.5, 1.6), lati=(8, 7, 5), grumi=0.6):
    m = bpy.data.materials.new("nebbia")
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    uscita, volume = n.new("ShaderNodeOutputMaterial"), n.new("ShaderNodeVolumeScatter")
    volume.inputs["Anisotropy"].default_value = 0.25
    rumore, scala = n.new("ShaderNodeTexNoise"), n.new("ShaderNodeMapRange")
    rumore.inputs["Scale"].default_value = 1.6
    rumore.inputs["Detail"].default_value = 3
    scala.inputs["From Min"].default_value, scala.inputs["From Max"].default_value = 0.3, 0.7
    scala.inputs["To Min"].default_value, scala.inputs["To Max"].default_value = densa * (1 - grumi), densa * (1 + grumi)
    posto = n.new("ShaderNodeNewGeometry")
    l.new(posto.outputs["Position"], rumore.inputs["Vector"])
    l.new(rumore.outputs["Fac"], scala.inputs["Value"])
    l.new(scala.outputs["Result"], volume.inputs["Density"])
    l.new(volume.outputs[0], uscita.inputs["Volume"])
    bpy.ops.mesh.primitive_cube_add(size=1, location=centro)
    o = bpy.context.object
    o.scale = lati
    o.data.materials.append(m)
    return o


def cielo(x, y, z, largo, alto, forza):
    """Il chiarore dietro i vetri. Nelle maschere e' blu: li' piove."""
    m = mat.luminoso("cielo", forza, (0, 0, 1, 1))
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0, 0, 0, 1)
    o = scatola(x, y, z, largo, 0.01, alto, m)
    o.visible_shadow = False                          # il sole sta dietro: deve passare
    return o


def parete_con_finestra(y, x, z, largo, alto, muro, telaio, colonne=2, righe=3, arco=False):
    grande = 6.0
    scatola(x - largo / 2 - grande / 2, y, 2, grande, 0.12, 6, muro)
    scatola(x + largo / 2 + grande / 2, y, 2, grande, 0.12, 6, muro)
    scatola(x, y, z + alto / 2 + 1.5, largo, 0.12, 3, muro)
    scatola(x, y, z - alto / 2 - 1.5, largo, 0.12, 3, muro)
    for i in range(colonne + 1):
        scatola(x - largo / 2 + largo * i / colonne, y - 0.02, z, 0.035 if 0 < i < colonne else 0.07, 0.05, alto, telaio)
    for i in range(righe + 1):
        scatola(x, y - 0.02, z - alto / 2 + alto * i / righe, largo, 0.05, 0.03 if 0 < i < righe else 0.07, telaio)
    if arco:
        for i in range(24):
            g = math.pi * i / 23
            raggio = largo / 2 * 1.35
            scatola(x + math.cos(g) * raggio, y - 0.03, z + alto / 2 - largo / 2 + math.sin(g) * raggio, 0.40, 0.09, largo * 0.36, muro, math.pi / 2 - g)


def figura(x, y, alta, stoffa, cappello=True, valigia=0, gonna=False, chino=0.0, suolo=0.0, passo=0.0):
    """Una persona in cappotto vista da lontano: conta solo la sagoma. I pezzi vengono fusi in un corpo unico."""
    k = alta / 1.75
    prima = set(bpy.data.objects)
    profilo = [(0.36 if gonna else 0.44, 0.225 if gonna else 0.215), (0.75, 0.190), (1.02, 0.160), (1.20, 0.182), (1.36, 0.205), (1.44, 0.188), (1.50, 0.110), (1.55, 0.062), (1.62, 0.058)]
    v, f = vestiti.giro(range(len(profilo)), lambda g, i: (profilo[i][1] * math.cos(g) * 1.08, profilo[i][1] * math.sin(g) * 0.66 - chino * max(0, profilo[i][0] - 1.0), profilo[i][0]), 28)
    vestiti.oggetto("cappotto", v, f + [tuple(range(28))], stoffa)
    cy = -chino * 0.7
    palla((0, cy, 1.655), (0.086, 0.100, 0.120), stoffa)
    palla((0, cy + 0.03, 1.44), (0.125, 0.085, 0.105), stoffa)                 # bavero alzato
    for lato in (-1, 1):
        avanti = lato * passo
        tubo([(lato * 0.090, 0, 0.55), (lato * 0.088, avanti * 0.6, 0.28), (lato * 0.085, avanti, 0.05)], (0.075, 0.062, 0.048), stoffa)
        palla((lato * 0.092, avanti - 0.05, 0.04), (0.048, 0.13, 0.042), stoffa)
        piegato = 0.0 if valigia == lato else 0.05
        tubo([(lato * 0.185, 0, 1.40), (lato * 0.242, 0.01, 1.12), (lato * 0.262, -piegato, 0.82)], (0.070, 0.060, 0.050), stoffa)
        palla((lato * 0.264, -piegato, 0.77), (0.036, 0.042, 0.055), stoffa)
    corpo_unico = fondi([o for o in bpy.data.objects if o not in prima], stoffa)
    if cappello:
        falda = [(1.716, 0.02), (1.716, 0.178), (1.722, 0.181), (1.730, 0.114), (1.785, 0.108), (1.832, 0.093), (1.846, 0.080), (1.836, 0.040), (1.828, 0.01)]
        v, f = vestiti.giro(range(len(falda)), lambda g, i: (falda[i][1] * math.cos(g), cy + falda[i][1] * math.sin(g) * 1.18,
                                                               falda[i][0] + (0.022 * math.cos(g) ** 2 - 0.012 if i in (1, 2) else 0) - (0.022 * math.exp(-(math.cos(g) / 0.4) ** 2) if i in (5, 6) else 0)), 40)
        corpo.modificatore(vestiti.oggetto("cappello", v, f, stoffa), "SUBSURF", levels=1, render_levels=2)
    if valigia:
        scatola(valigia * 0.275, 0, 0.50, 0.15, 0.50, 0.36, stoffa)
        smussa = bpy.context.object
        maniglia = scatola(valigia * 0.275, 0, 0.71, 0.025, 0.14, 0.05, stoffa)
        corpo.modificatore(smussa, "BEVEL", width=0.02, segments=3)
    bpy.context.view_layer.update()                    # senza, le misure appena date si perdono
    for o in [o for o in bpy.data.objects if o not in prima]:
        o.matrix_world = Matrix.Translation((x, y, suolo)) @ Matrix.Scale(k, 4) @ o.matrix_world
    return corpo_unico


def palla(centro, raggi, materiale):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=1, location=centro)
    o = bpy.context.object
    o.scale = raggi
    o.data.materials.append(materiale)
    return o


def tubo(punti, raggi, materiale):
    """Un arto: cilindro che segue dei punti e si stringe."""
    vertici, facce, n = [], [], 16
    for p, r in zip(punti, raggi):
        vertici += [(p[0] + r * math.cos(math.tau * i / n), p[1] + r * math.sin(math.tau * i / n), p[2]) for i in range(n)]
    for k in range(len(punti) - 1):
        facce += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    facce += [tuple(range(n)), tuple(range(len(vertici) - n, len(vertici)))]
    return vestiti.oggetto("arto", vertici, facce, materiale)


def fondi(pezzi, materiale):
    bpy.ops.object.select_all(action="DESELECT")
    for o in pezzi:
        o.select_set(True)
    bpy.context.view_layer.objects.active = pezzi[0]
    bpy.ops.object.join()
    o = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    corpo.modificatore(o, "REMESH", mode="VOXEL", voxel_size=0.010, use_smooth_shade=True)
    corpo.modificatore(o, "SMOOTH", factor=0.5, iterations=5)
    corpo.applica(o)
    o.data.materials.clear()
    o.data.materials.append(materiale)
    return o


# ---------------------------------------------------------------- stanze

def interrogatorio():
    """Veneziana dietro le spalle."""
    muro, ferro = mat.semplice("muro", 0.10, 0.9, grana=0.8), mat.semplice("stecche", 0.03, 0.6)
    parete_con_finestra(1.7, 0.06, 1.74, 0.86, 1.0, muro, ferro, 1, 1)
    for i in range(17):
        s = scatola(0.06, 1.62, 1.26 + i * 0.06, 0.84, 0.045, 0.004, ferro)
        s.rotation_euler = (math.radians(38), 0, 0)
    for x in (-0.24, 0.36):
        scatola(x, 1.60, 1.74, 0.006, 0.004, 1.0, ferro)
    cielo(0.05, 2.4, 1.75, 3, 2.4, 0.55)
    luce("fuori", (0.5, 3.4, 3.0), (0, 0.5, 1.4), 260, 0.25)
    nebbia(0.22)


def commissariato():
    """Quaglia: scaffale di pratiche, finestra con la pioggia, stufa accesa."""
    muro, legno = mat.semplice("muro", 0.09, 0.9, grana=0.8), mat.semplice("legno", 0.02, 0.7)
    parete_con_finestra(1.8, 0.24, 1.80, 0.52, 0.86, muro, legno, 2, 3)
    cielo(0.24, 2.5, 1.8, 3, 2.6, 0.42)
    luce("fuori", (0.9, 3.4, 3.1), (-0.25, 0.5, 1.4), 420, 0.3)
    for r in range(5):
        scatola(-0.60, 1.25, 1.02 + r * 0.26, 0.56, 0.26, 0.022, legno)
        for i in range(9):
            if (i * 7 + r * 5) % 9 in (0, 4):
                continue
            alto = 0.13 + 0.07 * math.sin(i * 2.3 + r * 1.7) ** 2
            scatola(-0.85 + i * 0.058, 1.22, 1.032 + r * 0.26 + alto / 2, 0.044, 0.18, alto, legno, 0.12 * math.sin(i * 5.1 + r))
    ghisa, brace = mat.semplice("ghisa", 0.02, 0.4), mat.luminoso("brace", 6.0, (1, 1, 0, 1))
    cilindro((-0.36, 0.62, 0.6), (-0.36, 0.62, 1.56), 0.085, ghisa)
    cilindro((-0.36, 0.62, 1.56), (-0.36, 0.62, 3.4), 0.026, ghisa)
    for i in range(4):
        scatola(-0.36, 0.53, 1.53 - i * 0.021, 0.085, 0.02, 0.0075, brace)
    luce("stufa", (-0.36, 0.48, 1.50), (-0.3, 0.0, 1.45), 0.35, 0.08)
    nebbia(0.16)


def soffitta():
    """Casa di chi restaura: lucernario, cavalletto, quadri appoggiati."""
    muro, legno = mat.semplice("muro", 0.10, 0.9, grana=0.8), mat.semplice("legno", 0.02, 0.7)
    parete_con_finestra(2.0, -0.20, 1.86, 0.92, 1.05, muro, legno, 4, 4)
    cielo(-0.20, 2.7, 1.9, 3.5, 2.8, 0.50)
    luce("fuori", (-1.2, 3.6, 3.3), (0.2, 0.4, 1.3), 260, 0.3)
    x = 0.44
    for da, a in (((x - 0.24, 1.2, 0.5), (x - 0.03, 1.32, 2.25)), ((x + 0.24, 1.2, 0.5), (x + 0.03, 1.32, 2.25)), ((x, 1.75, 0.5), (x, 1.34, 2.2))):
        cilindro(da, a, 0.014, legno)
    scatola(x, 1.22, 1.72, 0.36, 0.03, 0.46, legno, 0.02)
    scatola(x, 1.18, 1.48, 0.40, 0.07, 0.03, legno)
    for i, (px, l, h, g) in enumerate(((-0.62, 0.36, 0.72, 0.10), (-0.46, 0.26, 0.58, -0.06))):
        scatola(px, 1.45 - i * 0.12, 1.02 + h / 2 - 0.05, l, 0.03, h, legno, g)
    cilindro((0.22, 1.0, 0.98), (0.22, 1.0, 1.10), 0.04, legno)
    for i in range(6):
        cilindro((0.22, 1.0, 1.05), (0.22 + 0.06 * math.sin(i * 1.7), 1.0, 1.28 + 0.03 * math.cos(i * 2.1)), 0.004, legno)
    nebbia(0.18)


def lampada():
    """Malaspina: solo un cono di luce, una sedia e un cappello."""
    muro, legno = mat.semplice("muro", 0.16, 0.9, grana=1.2), mat.semplice("legno", 0.015, 0.6)
    scatola(0, 1.9, 2, 12, 0.12, 6, muro)
    x, y = 0.36, 1.05
    for sx in (-0.16, 0.16):
        cilindro((x + sx, y, 0.4), (x + sx * 0.92, y + 0.05, 1.46), 0.016, legno)
    for i in range(3):
        scatola(x, y + 0.03, 1.12 + i * 0.12, 0.31, 0.02, 0.045, legno)
    scatola(x, y - 0.2, 1.0, 0.38, 0.38, 0.03, legno)
    v, f = vestiti.giro(range(6), lambda g, i: (x + 0.16 + [0.17, 0.175, 0.10, 0.095, 0.08, 0.01][i] * math.cos(g), y + 0.02 + [0.17, 0.175, 0.10, 0.095, 0.08, 0.01][i] * math.sin(g),
                                                  1.485 + [0.0, 0.006, 0.012, 0.07, 0.115, 0.118][i]), 32)
    vestiti.oggetto("cappello", v, f, legno)
    l = luce("cono", (-0.05, 0.9, 2.9), (0.0, 1.0, 1.0), 420, 0.04)
    l.data.type = "SPOT"
    l.data.spot_size, l.data.spot_blend, l.data.shadow_soft_size = math.radians(40), 0.15, 0.02
    nebbia(0.30, grumi=0.8)


def cella():
    """Finestrella alta con le sbarre, il fascio di luce, le brande."""
    muro, ferro = mat.semplice("muro", 0.12, 0.95, grana=1.6), mat.semplice("ferro", 0.015, 0.5)
    parete_con_finestra(1.9, -0.28, 2.02, 0.42, 0.36, muro, ferro, 1, 1)
    for i in range(5):
        cilindro((-0.44 + i * 0.08, 1.86, 1.8), (-0.44 + i * 0.08, 1.86, 2.3), 0.012, ferro)
    cielo(-0.28, 2.6, 2.1, 2.2, 1.6, 1.0)
    l = luce("luna", (-1.30, 3.9, 3.75), (0.42, 0.55, 1.15), 5200, 0.10)
    l.data.type = "SPOT"
    l.data.spot_size, l.data.shadow_soft_size = math.radians(40), 0.03
    for x in (0.26, 1.15):
        cilindro((x, 1.3, 0.3), (x, 1.3, 2.25), 0.02, ferro)
    for z in (1.05, 1.68):
        scatola(0.72, 1.45, z, 0.94, 0.5, 0.05, ferro)
        scatola(0.72, 1.43, z + 0.06, 0.88, 0.46, 0.08, ferro)
    nebbia(0.24)


def confronto():
    """Rovere: finestra alta con le tende, attaccapanni, uno in piedi che ascolta."""
    muro, stoffa = mat.semplice("muro", 0.10, 0.9, grana=0.8), mat.semplice("stoffa", 0.02, 0.8)
    parete_con_finestra(2.2, 0.26, 1.75, 0.60, 1.7, muro, stoffa, 2, 4)
    cielo(0.26, 2.9, 1.9, 3.2, 3.2, 0.48)
    luce("fuori", (1.4, 3.8, 3.2), (-0.35, 0.6, 1.4), 520, 0.3)
    for lato, base in ((-1, -0.02), (1, 0.55)):
        v = [(base + lato * (0.02 + 0.22 * i / 20) * (1 + 0.25 * (z < 2)), 2.08 + 0.03 * math.sin(i * 1.9), z) for z in (0.4, 1.4, 2.9) for i in range(21)]
        f = [(r * 21 + i, r * 21 + i + 1, (r + 1) * 21 + i + 1, (r + 1) * 21 + i) for r in range(2) for i in range(20)]
        vestiti.oggetto("tenda", v, f, stoffa)
    figura(-0.33, 1.15, 1.80, stoffa, True)
    nebbia(0.20)


def tribunale():
    """Il giudice: finestrone ad arco e due pareti di fascicoli."""
    muro, legno = mat.semplice("muro", 0.09, 0.9, grana=0.6), mat.semplice("legno", 0.015, 0.7)
    parete_con_finestra(2.6, 0.0, 1.62, 0.92, 1.8, muro, legno, 4, 6, True)
    cielo(0, 3.4, 1.9, 4, 3.6, 0.55)
    luce("fuori", (0.0, 4.6, 3.8), (0, 0.4, 1.3), 900, 0.4)
    for lato in (-1, 1):
        for r in range(8):
            scatola(lato * 0.72, 1.35, 0.70 + r * 0.25, 0.56, 0.30, 0.02, legno)
            for i in range(11):
                alto = 0.13 + 0.08 * math.sin(i * 2.1 + r * 1.3 + lato) ** 2
                scatola(lato * 0.72 - 0.25 + i * 0.05, 1.30, 0.71 + r * 0.25 + alto / 2, 0.04, 0.22, alto, legno, 0.08 * math.sin(i * 4.1 + r))
        scatola(lato * 0.43, 1.33, 1.7, 0.025, 0.34, 3.2, legno)
    nebbia(0.17)


# ---------------------------------------------------------------- scene grandi

def _strada(bagnata=0.10):
    asfalto = mat.semplice("asfalto", 0.03, bagnata, grana=0.5)
    scatola(0, 8, -0.05, 60, 60, 0.1, asfalto)


def _palazzi(materiale, vicini=((-3.6, 6, 3.4), (3.8, 7.5, 3.8), (-4.6, 13, 4.2), (4.9, 15, 4.4))):
    for x, y, largo in vicini:
        scatola(x, y, 6, largo, 5, 14, materiale)


def _lampione(x, y, materiale, alto=3.7, braccio=0.55, watt=900):
    cilindro((x, y, 0), (x, y, alto), 0.045, materiale)
    cilindro((x, y, 0), (x, y, 0.55), 0.08, materiale)
    cilindro((x, y, alto - 0.05), (x + braccio, y, alto + 0.12), 0.025, materiale)
    v, f = vestiti.giro(range(4), lambda g, i: (x + braccio + [0.03, 0.05, 0.20, 0.21][i] * math.cos(g), y + [0.03, 0.05, 0.20, 0.21][i] * math.sin(g), alto + [0.14, 0.08, -0.04, -0.06][i]), 24)
    vestiti.oggetto("piatto", v, f, materiale)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.075, location=(x + braccio, y, alto - 0.05))
    bpy.context.object.data.materials.append(mat.luminoso("lampadina", 14.0))
    l = luce("lampione", (x + braccio, y, alto - 0.15), (x + braccio, y, 0), watt, 0.08)
    l.data.type = "SPOT"
    l.data.spot_size, l.data.spot_blend, l.data.shadow_soft_size = math.radians(98), 0.35, 0.04


def strada():
    """Titolo: un lampione, la nebbia, uno col cappello e la sua ombra."""
    nero = mat.semplice("nero", 0.015, 0.7)
    _strada()
    _palazzi(nero)
    _lampione(-0.95, 5.6, nero, watt=1100)
    figura(0.15, 6.1, 1.80, nero, True)
    luce("fondo", (0.6, 22, 4.5), (0, 0, 1.0), 900, 1.7).data.shape = "DISK"
    nebbia(0.055, (0, 10, 3), (30, 30, 12), 0.7)


def esodo():
    """Prologo: famiglie intere con le valigie, sotto la pioggia."""
    nero = mat.semplice("nero", 0.012, 0.7)
    _strada()
    _palazzi(nero, ((-5.4, 12, 3.0), (5.6, 14, 3.2)))
    gruppo = ((-1.15, 4.6, 1.80, 1, 1, 0), (-0.62, 4.9, 1.64, 0, -1, 1), (-0.20, 4.7, 1.15, 0, 0, 0), (0.55, 5.6, 1.78, 1, 1, 0), (1.02, 5.8, 1.62, 0, 0, 1), (1.36, 5.5, 1.05, 0, 0, 0),
              (-1.7, 7.4, 1.75, 1, -1, 0), (-0.35, 8.2, 1.76, 1, 1, 0), (0.15, 8.4, 1.62, 0, 0, 1), (1.9, 8.0, 1.8, 1, 1, 0), (-0.9, 11, 1.75, 1, 1, 0), (0.7, 11.5, 1.7, 1, -1, 0))
    for x, y, alta, cappello, valigia, gonna in gruppo:
        figura(x, y, alta, nero, bool(cappello), valigia, bool(gonna), 0.12, passo=0.10 * math.sin(x * 9 + y))
    luce("fondo", (0.35, 24, 4.2), (0, 0, 1.2), 2400, 1.9).data.shape = "DISK"
    nebbia(0.060, (0, 10, 3), (30, 32, 12), 0.6)


def corridoio():
    """Arresto: il corridoio delle celle, la luce in fondo tagliata dalle sbarre, uno che ci cammina."""
    muro, ferro = mat.semplice("muro", 0.07, 0.6, grana=1.0), mat.semplice("ferro", 0.012, 0.5)
    scatola(0, 6, -0.05, 6, 18, 0.1, mat.semplice("pavimento", 0.05, 0.18, grana=0.8))
    scatola(0, 6, 3.05, 6, 18, 0.1, muro)
    for lato in (-1, 1):
        scatola(lato * 1.45, 6, 1.5, 0.2, 18, 3.2, muro)
        for i in range(4):
            for k in range(6):
                cilindro((lato * 1.33, 3.2 + i * 2.1 + k * 0.14, 0.1), (lato * 1.33, 3.2 + i * 2.1 + k * 0.14, 2.3), 0.016, ferro)
    for i in range(13):
        cilindro((-1.32 + i * 0.22, 9.4, 0), (-1.32 + i * 0.22, 9.4, 3), 0.022, ferro)
    for z in (1.0, 2.1):
        scatola(0, 9.4, z, 2.8, 0.04, 0.05, ferro)
    figura(0.0, 6.6, 1.76, ferro, False, chino=0.18, passo=0.12)
    cielo(0, 13.5, 1.5, 3, 3.2, 1.2)
    luce("fondo", (0.0, 13.0, 1.9), (0, 0, 0.9), 700, 0.35)
    nebbia(0.085, (0, 6, 1.5), (6, 18, 3.2), 0.5)


def uscita():
    """Liberta': il portone aperto sul mattino, la citta' in nebbia, una valigia in mano."""
    nero, muro = mat.semplice("nero", 0.012, 0.7), mat.semplice("muro", 0.05, 0.8, grana=0.8)
    scatola(0, 6, -0.05, 20, 24, 0.1, mat.semplice("pavimento", 0.05, 0.22, grana=0.8))
    for lato in (-1, 1):
        scatola(lato * 3.9, 6.0, 3, 6, 0.5, 8, muro)
        scatola(lato * 0.98, 5.4, 1.65, 0.10, 0.95, 3.3, nero)
    scatola(0, 6.0, 5.3, 4, 0.5, 4, muro)
    figura(0.05, 6.8, 1.80, nero, True, 0, passo=0.14)
    cielo(0, 26, 6, 40, 26, 0.5)
    luce("mattino", (0.0, 17, 5.0), (0, 0, 0.6), 2600, 1.0)
    nebbia(0.045, (0, 10, 3), (24, 30, 12), 0.5)


def tavolo():
    """La sedia vuota sotto la lampada: per i finali amari e l'elenco dei finali."""
    nero = mat.semplice("nero", 0.02, 0.6)
    scatola(0, 5, -0.05, 14, 16, 0.1, mat.semplice("pavimento", 0.08, 0.35, grana=1.0))
    x, y = 0.0, 5.0
    for sx in (-0.2, 0.2):
        for sy in (-0.2, 0.2):
            cilindro((x + sx, y + sy, 0), (x + sx, y + sy, 0.46 if sy < 0 else 1.0), 0.02, nero)
    scatola(x, y, 0.47, 0.46, 0.46, 0.035, nero)
    for i in range(3):
        scatola(x, y + 0.2, 0.68 + i * 0.13, 0.4, 0.02, 0.05, nero)
    cilindro((x, y, 2.45), (x, y, 6), 0.008, nero)
    v, f = vestiti.giro(range(4), lambda g, i: (x + [0.03, 0.05, 0.24, 0.25][i] * math.cos(g), y + [0.03, 0.05, 0.24, 0.25][i] * math.sin(g), 2.30 + [0.18, 0.12, 0.0, -0.02][i]), 32)
    vestiti.oggetto("piatto", v, f, nero)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=0.06, location=(x, y, 2.31))
    bpy.context.object.data.materials.append(mat.luminoso("lampadina", 12.0))
    l = luce("cono", (x, y, 2.24), (x, y, 0), 800, 0.05)
    l.data.type = "SPOT"
    l.data.spot_size, l.data.spot_blend, l.data.shadow_soft_size = math.radians(74), 0.15, 0.03
    nebbia(0.13, (0, 5, 2), (14, 14, 7), 0.7)


STANZE = {f.__name__: f for f in (interrogatorio, commissariato, soffitta, lampada, cella, confronto, tribunale)}
SCENE = {f.__name__: f for f in (strada, esodo, corridoio, uscita, tavolo)}
INQUADRA = {"strada": (0.0, 1.70, 5.3), "esodo": (0.0, 1.15, 5.2), "corridoio": (0.0, 1.35, 5.2), "uscita": (0.0, 1.5, 6.4), "tavolo": (0.0, 1.35, 4.4)}

ALTE = {"strada": 1.78}              # altezza rispetto alla larghezza
ABBASSA = {"strada": 0.02}


def inquadra(s, nome):
    d = bpy.data.cameras.new("camera")
    o = bpy.data.objects.new("camera", d)
    s.collection.objects.link(o)
    s.camera = o
    if nome in STANZE:                              # stesso punto di vista dei volti, piu' largo
        o.location, mira = (0, -2.2, OCCHI - 0.085), (0, 0, OCCHI - 0.035)
        d.lens = d.sensor_width * 2.2 / (0.54 * 1000 / 720)
        s.render.resolution_y = round(s.render.resolution_x * 900 / 1000)
    else:
        x, z, largo = INQUADRA[nome]
        o.location, mira = (x, -1.5, z), (x, 5, z + 0.12)
        d.sensor_fit = "HORIZONTAL"
        d.lens = d.sensor_width * 7.0 / (largo * 0.75)
        s.render.resolution_y = round(s.render.resolution_x * ALTE.get(nome, 1.0))
        d.shift_y = ABBASSA.get(nome, 0.0)
    o.rotation_euler = (Vector(mira) - o.location).to_track_quat("-Z", "Y").to_euler()


def main():
    inizio = time.time()
    a = sys.argv[sys.argv.index("--") + 1:]
    nome, file = a[0], a[1]
    s = prepara(int(a[2]) if len(a) > 2 else 1280, int(a[3]) if len(a) > 3 else 160)
    s.cycles.adaptive_threshold = 0.02
    s.cycles.volume_bounces = 1
    inquadra(s, nome)
    (STANZE | SCENE)[nome]()
    base = os.path.splitext(file)[0]
    s.render.filepath = base + "_luce.png"
    bpy.ops.render.render(write_still=True)
    for o in list(bpy.data.objects):
        if o.data and getattr(o.data, "materials", None) and any(m and m.name.startswith("nebbia") for m in o.data.materials):
            bpy.data.objects.remove(o)
    mat.passa_alle_maschere()
    s.cycles.samples = 16
    s.cycles.use_denoising = False
    s.view_settings.view_transform = "Raw"
    s.render.filepath = base + "_maschere.png"
    bpy.ops.render.render(write_still=True)
    print("FATTO", nome, round(time.time() - inizio, 1))


if __name__ == "__main__":
    main()
