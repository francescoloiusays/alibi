"""Una persona dai dati di MPFB/MakeHuman (CC0): forma del viso, espressione, posa. Restituisce mesh pronte da vestire.

Il viso guarda verso -Y, le misure sono in metri.
"""
import math
import os

import bpy
from mathutils import Matrix, Vector
from bl_ext.blender_org.mpfb.services.humanservice import HumanService
from bl_ext.blender_org.mpfb.services.locationservice import LocationService
from bl_ext.blender_org.mpfb.services.targetservice import TargetService

PUNTI = {"occhio_s": "joint-l-eye", "occhio_d": "joint-r-eye", "bocca": "joint-mouth", "collo": "joint-neck",
         "testa": "joint-head", "cima": "joint-head-2", "mento": "joint-jaw", "spalla_s": "joint-l-shoulder",
         "spalla_d": "joint-r-shoulder", "petto": "joint-spine-1"}


def crea(persona, arrabbiato=False):
    """persona = {corpo, viso, calmo, furioso, posa}: vedi persone.py"""
    macro = TargetService.get_default_macro_info_dict()
    macro.update(persona["corpo"])
    macro["race"] = {"caucasian": 1.0, "asian": 0.0, "african": 0.0}
    umano = HumanService.create_human(mask_helpers=False, macro_detail_dict=macro)
    espressione = persona.get("furioso", {}) if arrabbiato else persona.get("calmo", {})
    for nome, peso in {**persona.get("viso", {}), **espressione}.items():
        _bersaglio(umano, nome, peso)
    scheletro = HumanService.add_builtin_rig(umano, "default")
    _posa(scheletro, persona.get("posa", {}))
    return _congela(umano, scheletro)


def _bersaglio(umano, nome, peso):
    """Nomi come «nose/nose-hump-incr». «*» sta per i due lati: «eyes/*-eye-bag-incr»."""
    cartella = LocationService.get_mpfb_data("targets")
    lati = [("l", "left"), ("r", "right")] if "*" in nome else [("", "")]
    for corto, lungo in lati:
        for lato in (corto, lungo):
            percorso = os.path.join(cartella, nome.replace("*", lato) + ".target.gz")
            if os.path.exists(percorso):
                TargetService.load_target(umano, percorso, weight=peso)
                break
        else:
            raise FileNotFoundError(f"bersaglio sconosciuto: {nome}")


def _posa(scheletro, posa):
    """posa = {osso: (gradi x, gradi y, gradi z)} attorno agli assi del mondo."""
    bpy.context.view_layer.update()
    for osso, gradi in posa.items():
        p = scheletro.pose.bones[osso]
        giro = Matrix.Rotation(math.radians(gradi[2]), 4, "Z") @ Matrix.Rotation(math.radians(gradi[1]), 4, "Y") \
            @ Matrix.Rotation(math.radians(gradi[0]), 4, "X")
        perno = Matrix.Translation(p.matrix.translation)
        p.matrix = perno @ giro @ perno.inverted() @ p.matrix
        bpy.context.view_layer.update()


def _congela(umano, scheletro):
    grafo = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(umano.evaluated_get(grafo), preserve_all_data_layers=True, depsgraph=grafo)
    nomi = [g.name for g in umano.vertex_groups]
    fermo = bpy.data.objects.new("corpo", mesh)
    bpy.context.scene.collection.objects.link(fermo)
    if mesh.shape_keys:
        fermo.shape_key_clear()
    for n in nomi:
        if n not in fermo.vertex_groups:
            fermo.vertex_groups.new(name=n)
    gruppi = _gruppi(fermo, nomi)
    punti = {k: _centro(mesh, gruppi[v]) for k, v in PUNTI.items()}
    occhi = [_estrai(fermo, gruppi[g], g) for g in ("helper-l-eye", "helper-r-eye")]
    corpo = _estrai(fermo, gruppi["body"], "pelle")
    bpy.data.objects.remove(umano, do_unlink=True)
    bpy.data.objects.remove(scheletro, do_unlink=True)
    gruppi = _gruppi(corpo, nomi)
    esito = {"corpo": corpo, "occhi": occhi, "punti": punti, "labbra": gruppi["lips"], "cuoio": gruppi["scalp"]}
    bpy.data.objects.remove(fermo, do_unlink=True)
    return esito


def _gruppi(oggetto, nomi):
    indici = {g.index: g.name for g in oggetto.vertex_groups}
    gruppi = {n: set() for n in nomi}
    for v in oggetto.data.vertices:
        for g in v.groups:
            if g.weight > 0.3 and g.group in indici:
                gruppi[indici[g.group]].add(v.index)
    return gruppi


def _centro(mesh, indici):
    return sum((mesh.vertices[i].co for i in indici), Vector()) / len(indici)


def _estrai(oggetto, indici, nome):
    """Copia con i soli vertici dati."""
    import bmesh
    nuovo = oggetto.copy()
    nuovo.data = oggetto.data.copy()
    nuovo.name = nome
    bpy.context.scene.collection.objects.link(nuovo)
    bm = bmesh.new()
    bm.from_mesh(nuovo.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in indici], context="VERTS")
    bm.to_mesh(nuovo.data)
    bm.free()
    for p in nuovo.data.polygons:
        p.use_smooth = True
    return nuovo


def taglia(oggetto, tieni):
    """Toglie i vertici per cui tieni(posizione) e' falso."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(oggetto.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not tieni(v.co)], context="VERTS")
    bm.to_mesh(oggetto.data)
    bm.free()


def modificatore(oggetto, tipo, **valori):
    m = oggetto.modifiers.new(tipo, tipo)
    for k, v in valori.items():
        setattr(m, k, v)
    return m


def applica(oggetto):
    """Rende definitivi i modificatori."""
    grafo = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(oggetto.evaluated_get(grafo), depsgraph=grafo)
    oggetto.modifiers.clear()
    oggetto.data = mesh
    return oggetto
