"""Vestizione, luci e passate di ogni personaggio. Uso: blender -b --python scena.py -- <nome> <calmo|furioso> <cartella> [larghezza] [campioni]"""
import json
import math
import os
import sys
import time

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import corpo
import materiali as mat
import peli
import vestiti
from persone import PERSONE

FORMATO = (720, 660)          # come il riquadro del volto nel gioco
LARGA = 0.54                  # metri inquadrati in orizzontale


def prepara(larghezza, campioni):
    bpy.ops.wm.read_homefile(use_empty=True)
    s = bpy.context.scene
    p = bpy.context.preferences.addons["cycles"].preferences
    p.compute_device_type = "METAL"
    p.get_devices()
    for d in p.devices:
        d.use = d.type == "METAL"
    s.render.engine = "CYCLES"
    s.cycles.device = "GPU"
    s.cycles.samples = campioni
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 3
    s.cycles.adaptive_threshold = 0.04
    s.render.resolution_x = larghezza
    s.render.resolution_y = round(larghezza * FORMATO[1] / FORMATO[0])
    s.view_settings.view_transform = "Standard"
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGB"
    s.world = bpy.data.worlds.new("buio")
    s.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.0
    return s


def luce(nome, posto, verso, watt, lato):
    d = bpy.data.lights.new(nome, "AREA")
    d.energy, d.size = watt, lato
    o = bpy.data.objects.new(nome, d)
    o.location = posto
    o.rotation_euler = (Vector(verso) - Vector(posto)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)
    return o


def camera(s, mira, larga):
    d = bpy.data.cameras.new("camera")
    o = bpy.data.objects.new("camera", d)
    lontano = 2.2
    o.location = (0, mira[1] - lontano, mira[2] - 0.05)
    o.rotation_euler = (Vector(mira) - o.location).to_track_quat("-Z", "Y").to_euler()
    d.lens = d.sensor_width * lontano / larga
    s.collection.objects.link(o)
    s.camera = o


def _collo(u):
    return u["punti"]["collo"].z - 0.055


def _camicia():
    return mat.semplice("camicia", 0.75, 0.7, grana=0.2)


def vesti_ispettore(u):
    vestiti.completo(u, mat.giacca(0.012, 0.75, _collo(u)), _camicia(), mat.semplice("cravatta", 0.10, 0.45, mat.ACCENTO, grana=0.2))
    vestiti.cappello(u, mat.semplice("feltro", 0.02, 0.8, grana=0.4), mat.semplice("nastro", 0.01, 0.45))
    nero = mat.peli("peli", 0.02)
    peli.sopracciglia(u, nero, 1.2)
    peli.baffi(u, nero, "punte")


def vesti_quaglia(u):
    panno, metallo = mat.semplice("panno", 0.014, 0.8, grana=0.5), mat.semplice("metallo", 0.8, 0.25, metallo=1.0)
    vestiti.divisa(u, panno, metallo)
    vestiti.berretto(u, panno, mat.semplice("lucido", 0.01, 0.12), metallo)
    grigio = mat.peli("peli", 0.12)
    peli.sopracciglia(u, grigio, 1.3)
    peli.baffi(u, grigio, "folti")
    peli.corti(u, grigio)


def vesti_valsecchi(u):
    vestiti.completo(u, mat.semplice("panno", 0.012, 0.75, grana=0.5), None, None, spalle=0.010)
    perla = mat.semplice("perla", 0.8, 0.15)
    vestiti.perle(u, perla, _collo(u) + 0.012)
    vestiti.orecchini(u, perla)
    scuro = mat.peli("peli", 0.03)
    peli.sopracciglia(u, scuro, 0.6, 0.008)
    peli.crocchia(u, scuro)


def vesti_malaspina(u):
    vestiti.completo(u, mat.giacca(0.012, 0.75, _collo(u)), _camicia(), mat.semplice("cravatta", 0.012, 0.4, grana=0.2), spalle=0.020)
    nero = mat.peli("peli", 0.015)
    peli.sopracciglia(u, nero, 1.7, 0.013)
    peli.baffi(u, nero, "punte")
    peli.indietro(u, nero)


def vesti_canarino(u):
    vestiti.camicia_aperta(u, mat.semplice("tela", 0.40, 0.7, mat.ACCENTO, grana=0.35), _collo(u))
    scuro = mat.peli("peli", 0.03)
    peli.sopracciglia(u, scuro, 0.9)
    peli.ciuffo(u, scuro)


def vesti_rovere(u):
    vestiti.cappotto(u, mat.giacca(0.045, 0.75, _collo(u), grana=0.9), _camicia(), mat.semplice("cravatta", 0.015, 0.35, grana=0.2),
                     mat.semplice("sciarpa", 0.85, 0.6, grana=0.7))
    bianco = mat.peli("peli", 0.22)
    peli.sopracciglia(u, bianco, 1.0)
    peli.baffi(u, mat.peli("baffi", 0.25), "sottili")
    peli.indietro(u, bianco, 0.014)


def vesti_giudice(u):
    vestiti.toga(u, mat.semplice("toga", 0.012, 0.8, grana=0.4), mat.semplice("pettorina", 0.8, 0.7, grana=0.2), mat.semplice("cordone", 0.6, 0.35))
    bianco = mat.peli("peli", 0.8)
    peli.sopracciglia(u, bianco, 1.6, 0.014)
    peli.corona(u, bianco)
    vestiti.occhiali(u, mat.semplice("montatura", 0.02, 0.2), mat.luminoso("lente", 0.0, mat.OCCHI))


VESTI = {n: globals()["vesti_" + n] for n in PERSONE}


def monta(nome, stato):
    u = corpo.crea(PERSONE[nome], stato == "furioso")
    for o, m in [(u["corpo"], mat.pelle(*PERSONE[nome]["pelle"]))] + [(o, mat.semplice("occhi", 0.8, 0.15, mat.OCCHI)) for o in u["occhi"]]:
        o.data.materials.clear()
        o.data.materials.append(m)
        corpo.modificatore(o, "SUBSURF", levels=2, render_levels=2)
    if nome == "valsecchi":
        rossetto(u)
    VESTI[nome](u)
    collo = u["punti"]["collo"]                        # sotto i vestiti il corpo non serve: sbucherebbe dalle maniche
    corpo.taglia(u["corpo"], lambda p: p.z > collo.z - 0.02 or (abs(p.x) < 0.11 and p.y < collo.y))
    return u


def rossetto(u):
    mesh = u["corpo"].data
    mesh.materials.append(mat.semplice("labbra", 0.16, 0.25, mat.ACCENTO))
    for p in mesh.polygons:
        if all(i in u["labbra"] for i in p.vertices):
            p.material_index = 1


def sbarre(t):
    """La grata della cella, tra la luce e chi ci sta sotto: si vede solo la sua ombra."""
    nero = mat.semplice("ferro", 0.02, 0.5)
    for i in range(9):
        o = vestiti.asta(Vector((-0.40 + i * 0.10, -0.42, t - 0.2)), Vector((-0.40 + i * 0.10, -0.42, t + 0.75)), 0.011, nero)
        o.visible_camera = False


def scrivi_occhi(s, u, cartella):
    """Dove cadono gli occhi nell'immagine, da 0 a 1: il gioco ci disegna le pupille."""
    bpy.context.view_layer.update()
    dati = {}
    for nome in ("occhio_s", "occhio_d"):
        c = u["punti"][nome] + Vector((0, -0.012, 0))
        p = world_to_camera_view(s, s.camera, c)
        dati[nome] = [round(p.x, 5), round(1 - p.y, 5)]
    with open(os.path.join(cartella, "occhi.json"), "w") as f:
        json.dump(dati, f)


def passate(s, u, nome_persona, cartella):
    t = u["punti"]["occhio_s"].z
    viso = (0, -0.1, t - 0.02)
    davanti, alto, oscilla = PERSONE[nome_persona]["luce"]
    watt = 15 * (davanti ** 2 + alto ** 2) / 0.8
    luci = {
        "chiave_c": [luce("c", (0.0, -0.1 - davanti, t + alto), viso, watt, 0.03)],
        "chiave_s": [luce("s", (-oscilla, -0.1 - davanti * 0.85, t + alto), viso, watt * 1.15, 0.03)],
        "chiave_d": [luce("d", (oscilla, -0.1 - davanti * 0.85, t + alto), viso, watt * 1.15, 0.03)],
        "contro": [luce("r1", (0.52, 0.95, t + 0.40), viso, 26, 0.08), luce("r2", (-0.55, 0.98, t + 0.20), viso, 15, 0.08)],
    }
    if nome_persona == "canarino":
        sbarre(t)
    camera(s, (0, 0, t - 0.035), LARGA)
    scrivi_occhi(s, u, cartella)
    for nome in luci:
        for altra, gruppo in luci.items():
            for l in gruppo:
                l.hide_render = altra != nome
        s.render.filepath = os.path.join(cartella, nome + ".png")
        bpy.ops.render.render(write_still=True)
    mat.passa_alle_maschere()
    s.cycles.samples = 16
    s.cycles.use_denoising = False
    s.view_settings.view_transform = "Raw"
    s.render.filepath = os.path.join(cartella, "maschere.png")
    bpy.ops.render.render(write_still=True)


def main():
    inizio = time.time()
    argomenti = sys.argv[sys.argv.index("--") + 1:]
    nome, stato, cartella = argomenti[:3]
    s = prepara(int(argomenti[3]) if len(argomenti) > 3 else 1024, int(argomenti[4]) if len(argomenti) > 4 else 96)
    os.makedirs(cartella, exist_ok=True)
    passate(s, monta(nome, stato), nome, cartella)
    print("FATTO", nome, stato, round(time.time() - inizio, 1))


if __name__ == "__main__":
    main()
