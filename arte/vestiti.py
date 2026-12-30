"""Cappelli, giacche e accessori modellati sulle misure della persona."""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

import corpo


ALTA_CUPOLA = 0.088
MANICA = 0.185


def oggetto(nome, vertici, facce, materiale, liscio=True):
    mesh = bpy.data.meshes.new(nome)
    mesh.from_pydata(vertici, [], facce)
    mesh.update()
    o = bpy.data.objects.new(nome, mesh)
    bpy.context.scene.collection.objects.link(o)
    mesh.materials.append(materiale)
    for p in mesh.polygons:
        p.use_smooth = liscio
    return o


def giro(profilo, forma, passi=72):
    """Superficie chiusa attorno all'asse Z. profilo = [parametro...], forma(angolo, parametro) -> (x, y, z)."""
    vertici, facce = [], []
    for t in profilo:
        for i in range(passi):
            vertici.append(forma(2 * math.pi * i / passi, t))
    for r in range(len(profilo) - 1):
        for i in range(passi):
            j = (i + 1) % passi
            facce.append((r * passi + i, r * passi + j, (r + 1) * passi + j, (r + 1) * passi + i))
    return vertici, facce


def misura_testa(u, altezza):
    """Mezzi assi e centro della testa a una certa altezza."""
    anello = [v.co for v in u["corpo"].data.vertices if abs(v.co.z - altezza) < 0.008 and abs(v.co.x) < 0.12]
    xs, ys = [v.x for v in anello], [v.y for v in anello]
    return {"a": (max(xs) - min(xs)) / 2, "b": (max(ys) - min(ys)) / 2, "x": (max(xs) + min(xs)) / 2, "y": (max(ys) + min(ys)) / 2}


def _inclina(o, u, giri, perno):
    m = Matrix.Translation(perno) @ Matrix.Rotation(math.radians(giri[2]), 4, "Z") @ Matrix.Rotation(math.radians(giri[1]), 4, "Y") \
        @ Matrix.Rotation(math.radians(giri[0]), 4, "X") @ Matrix.Translation(-Vector(perno))
    o.data.transform(m)
    return o


def cappello(u, feltro, nastro, su=0.045, giri=(6, 0, 0), tesa=0.062):
    """Fedora: cupola pizzicata davanti, tesa abbassata sugli occhi."""
    z0 = u["punti"]["occhio_s"].z + su
    m = misura_testa(u, z0)
    a, b = m["a"] + 0.009, m["b"] + 0.009

    def cupola(ang, t):
        c, s = math.cos(ang), math.sin(ang)
        davanti = max(0.0, -s)
        if t <= 1.0:                                   # fianchi
            r = 1.0 - 0.22 * t ** 1.8
            pizzico = 1.0 - 0.26 * t ** 2 * davanti ** 2
            x = a * r * c * pizzico
            fossa = 0.020 * t ** 6 * math.exp(-(x / 0.022) ** 2)
            return (m["x"] + x, m["y"] + b * r * s, z0 + ALTA_CUPOLA * t + 0.014 * t * davanti - fossa)
        r = (2.0 - t) * 0.78                           # sommita' con la piega
        pizzico = 1.0 - 0.26 * davanti ** 2
        x = a * r * c * pizzico
        fossa = 0.020 * math.exp(-(x / 0.022) ** 2) * (1.0 + 0.9 * (2.0 - t) * (t - 1.0) * 4)
        return (m["x"] + x, m["y"] + b * r * s, z0 + ALTA_CUPOLA + 0.014 * davanti * r / 0.78 + 0.010 * (1 - r / 0.78) - fossa)

    def falda(ang, t):
        c, s = math.cos(ang), math.sin(ang)
        z = 0.016 * t * abs(c) ** 2 - 0.016 * t * max(0.0, -s) ** 2 + 0.004 * t * t
        return (m["x"] + (a + tesa * t * 0.93) * c, m["y"] + (b + tesa * t) * s, z0 + z)

    pezzi = []
    v, f = giro([i / 10 for i in range(11)] + [1 + i / 8 for i in range(1, 8)] + [1.96], cupola)
    pezzi.append(oggetto("cupola", v, f + [tuple(range(len(v) - 72, len(v)))], feltro))
    v, f = giro([i / 8 for i in range(9)], falda)
    pezzi.append(oggetto("tesa", v, f, feltro))
    v, f = giro([0.03, 0.34], lambda g, t: tuple(Vector(cupola(g, t)) + Vector((math.cos(g), math.sin(g), 0)) * 0.0025))
    pezzi.append(oggetto("nastro", v, f, nastro))
    for o in pezzi:
        corpo.modificatore(o, "SOLIDIFY", thickness=0.003)
        corpo.modificatore(o, "SUBSURF", levels=2, render_levels=2)
        _inclina(o, u, giri, (m["x"], m["y"], z0))
    return pezzi


def berretto(u, panno, lucido, metallo, su=0.052, giri=(4, 0, 0)):
    """Berretto da brigadiere, con visiera e fregio."""
    z0 = u["punti"]["occhio_s"].z + su
    m = misura_testa(u, z0)
    a, b = m["a"] + 0.008, m["b"] + 0.008

    def sagoma(ang, t):
        c, s = math.cos(ang), math.sin(ang)
        davanti = max(0.0, -s)
        tappe = [(0, 1.0, 0.0), (1, 1.01, 0.042), (1.15, 1.04, 0.045), (2, 1.24, 0.066), (2.3, 1.26, 0.073), (3, 0.95, 0.086), (4, 0.02, 0.090)]
        for (t0, r0, h0), (t1, r1, h1) in zip(tappe, tappe[1:]):
            if t <= t1:
                k = (t - t0) / (t1 - t0)
                r, h = r0 + (r1 - r0) * k, h0 + (h1 - h0) * k
                break
        return (m["x"] + a * r * c, m["y"] + b * r * s, z0 + h * (1 + 0.14 * davanti ** 2 * (t > 1)))

    def visiera(ang, t):
        g = math.pi * (1.14 + 0.72 * ang / (2 * math.pi))
        c, s = math.cos(g), math.sin(g)
        fuori = 0.052 * t * max(0.0, -s) ** 0.8
        return (m["x"] + (a + 0.003 + fuori * 0.55) * c, m["y"] + (b + 0.003 + fuori) * s, z0 + 0.008 - 0.036 * t * max(0.0, -s) ** 0.7 - 0.006 * t * t)

    pezzi = []
    v, f = giro([0, .5, 1, 1.15, 1.5, 2, 2.3, 2.6, 3, 3.5, 4], sagoma)
    pezzi.append(oggetto("berretto", v, f, panno))
    v, f = giro([i / 6 for i in range(7)], visiera, 60)
    f = [q for q in f if abs(q[0] % 60 - q[1] % 60) <= 1]
    pezzi.append(oggetto("visiera", v, f, lucido))
    v, f = giro([0.95, 1.12], lambda g, t: tuple(Vector(sagoma(g, 1)) + Vector((math.cos(g), math.sin(g), 0)) * 0.002 + Vector((0, 0, (t - 1) * 0.05))))
    pezzi.append(oggetto("filetto", v, f, metallo))
    for o in pezzi:
        corpo.modificatore(o, "SOLIDIFY", thickness=0.0025)
        corpo.modificatore(o, "SUBSURF", levels=2, render_levels=2)
        _inclina(o, u, giri, (m["x"], m["y"], z0))
    pezzi.append(_inclina(fregio(m, b, z0, metallo), u, giri, (m["x"], m["y"], z0)))
    return pezzi


def fregio(m, b, z0, metallo):
    """Una fiamma stilizzata su un disco."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=20, v_segments=10, radius=0.0085)
    for i in range(7):
        g = math.pi * (0.18 + 0.64 * i / 6)
        alto = 0.026 if i == 3 else 0.019
        bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.0032, radius2=0.0004, depth=alto,
                              matrix=Matrix.Translation((math.cos(g) * 0.011, 0, 0.006 + math.sin(g) * 0.014)) @ Matrix.Rotation(math.pi / 2 - g, 4, "Y"))
    mesh = bpy.data.meshes.new("fregio")
    bm.to_mesh(mesh)
    bm.free()
    mesh.transform(Matrix.Translation((m["x"], m["y"] - b * 1.16, z0 + 0.056)) @ Matrix.Rotation(math.radians(-24), 4, "X") @ Matrix.Diagonal((1.0, 0.4, 1.0, 1.0)))
    mesh.materials.append(metallo)
    o = bpy.data.objects.new("fregio", mesh)
    bpy.context.scene.collection.objects.link(o)
    return o


def giacca(u, stoffa, spessore=0.018, spalle=0.0, alto=0.012):
    """Un guscio liscio attorno al busto: la base di giacche, cappotti e toghe."""
    collo = u["punti"]["collo"]
    o = u["corpo"].copy()
    o.data = u["corpo"].data.copy()
    o.modifiers.clear()
    o.name = "giacca"
    bpy.context.scene.collection.objects.link(o)
    corpo.taglia(o, lambda p: 1.0 < p.z < collo.z - alto - 0.35 * max(0.0, 0.07 - abs(p.x)) * (p.y < collo.y))
    o.data.materials.clear()
    o.data.materials.append(stoffa)
    corpo.modificatore(o, "DISPLACE", strength=spessore, mid_level=0.0)
    corpo.modificatore(o, "SMOOTH", factor=0.6, iterations=14)
    corpo.modificatore(o, "SUBSURF", levels=2, render_levels=2)
    corpo.applica(o)
    if spalle:
        zs = u["punti"]["spalla_s"].z
        for v in o.data.vertices:
            k = min(1.0, abs(v.co.x) / 0.2) ** 2 * max(0.0, 1.0 - abs(v.co.z - zs - 0.05) / 0.12)
            v.co.z += spalle * k
            v.co.x += math.copysign(spalle * 0.8 * k, v.co.x)
    for v in o.data.vertices:
        if abs(v.co.x) > MANICA:
            v.co.x = math.copysign(MANICA + (abs(v.co.x) - MANICA) * 0.42, v.co.x)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def rilievo(o):
    grafo = bpy.context.evaluated_depsgraph_get()
    return BVHTree.FromObject(o, grafo)


def foglio(nome, contorno, superfici, collo_y, distanza, materiale, spessore=0.004, z0=0.0, specchio=False, bordo=0.0):
    """Una sagoma piatta (x, z) appoggiata sul davanti di una superficie: risvolti, cravatte, colletti."""
    pezzi = []
    for lato in ((1, -1) if specchio else (1,)):
        bm = bmesh.new()
        bm.faces.new([bm.verts.new((x * lato, 0, z0 + z)) for x, z in contorno])
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        for _ in range(4):
            bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > 0.008], cuts=1, use_grid_fill=True)
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
        for v in bm.verts:
            colpi = [b.ray_cast(Vector((v.co.x, -2.0, v.co.z)), Vector((0, 1, 0)))[0] for b in superfici]
            davanti = [c.y for c in colpi if c is not None and c.y < collo_y]
            if davanti:
                v.co.y = min(davanti)
        ys = [v.co.y for v in bm.verts if v.co.y != 0.0]
        for v in bm.verts:
            v.co.y = (v.co.y if v.co.y != 0.0 else max(ys)) - distanza - bordo * abs(v.co.x)
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if not v.is_boundary], factor=0.5, use_axis_y=True)
        mesh = bpy.data.meshes.new(nome)
        bm.to_mesh(mesh)
        bm.free()
        mesh.materials.append(materiale)
        o = bpy.data.objects.new(nome, mesh)
        bpy.context.scene.collection.objects.link(o)
        for p in mesh.polygons:
            p.use_smooth = True
        corpo.modificatore(o, "SOLIDIFY", thickness=spessore, offset=1)
        corpo.modificatore(o, "BEVEL", width=spessore * 0.4, segments=2, limit_method="ANGLE")
        pezzi.append(o)
    return pezzi


RISVOLTO = [(0.052, 0.035), (0.084, 0.012), (0.112, -0.030), (0.092, -0.040), (0.128, -0.052), (0.098, -0.120), (0.046, -0.205),
            (0.004, -0.262), (0.004, -0.235), (0.030, -0.120), (0.042, -0.040)]
COLLETTO = [(0.002, 0.004), (0.030, 0.026), (0.052, 0.030), (0.066, -0.020), (0.044, -0.052)]
STELLETTA = [(0.050 + (0.0085 if k % 2 == 0 else 0.0036) * math.sin(math.pi * k / 5), -0.010 + (0.0085 if k % 2 == 0 else 0.0036) * math.cos(math.pi * k / 5))
             for k in range(10)]
NODO = [(-0.019, 0.006), (0.019, 0.006), (0.012, -0.034), (-0.012, -0.034)]
CRAVATTA = [(-0.011, -0.030), (0.011, -0.030), (0.034, -0.250), (0.0, -0.285), (-0.034, -0.250)]


def completo(u, stoffa, camicia, cravatta, spalle=0.012):
    """Giacca con risvolti, camicia, colletto e cravatta. La camicia e' la stessa superficie, colorata dentro la V."""
    guscio = giacca(u, stoffa, spalle=spalle)
    z0 = u["punti"]["collo"].z - 0.055
    if camicia is None:                                # scollo a V sulla pelle
        pezzi = foglio("risvolto", RISVOLTO, [rilievo(guscio)], u["punti"]["collo"].y, 0.007, stoffa, 0.004, z0, True, 0.02)
        corpo.taglia(guscio, lambda p: p.y > u["punti"]["collo"].y or abs(p.x) > 0.058 * (p.z - z0 + 0.25) / 0.25)
        return [guscio] + pezzi
    fascia = fascia_collo(u, camicia, z0 + 0.006, 0.044, 0.004)
    sotto, y = [rilievo(guscio), rilievo(fascia)], u["punti"]["collo"].y
    pezzi = [guscio, fascia]
    pezzi += foglio("risvolto", RISVOLTO, sotto, y, 0.007, stoffa, 0.004, z0, True, 0.02)
    if cravatta:
        pezzi += foglio("cravatta", CRAVATTA, sotto, y, 0.006, cravatta, 0.005, z0)
        pezzi += foglio("nodo", NODO, sotto, y, 0.012, cravatta, 0.010, z0)
    pezzi += foglio("colletto", COLLETTO, sotto, y, 0.006, camicia, 0.003, z0, True)
    return pezzi


def fascia_collo(u, materiale, z, alta, largo, svaso=0.0, apri=0.0):
    """Il giro del colletto attorno al collo."""
    collo = u["punti"]["collo"]
    anello = [v.co for v in u["corpo"].data.vertices if abs(v.co.z - collo.z - 0.012) < 0.012 and abs(v.co.x) < 0.075 and v.co.y > collo.y - 0.075]
    a = max(abs(v.x) for v in anello) + largo
    y1, y2 = min(v.y for v in anello) - largo, max(v.y for v in anello) + largo
    yc, b = (y1 + y2) / 2, (y2 - y1) / 2

    def forma(g, t):
        c, s = math.cos(g), math.sin(g)
        return (collo.x + (a + svaso * t) * c, yc + (b + svaso * t) * s, z + alta * t * (1 - apri * max(0, -s)) + 0.018 * s * (1 - t * 0.3) + 0.012)
    v, f = giro([i / 5 for i in range(6)], forma)
    o = oggetto("fascia", v, f, materiale)
    corpo.modificatore(o, "SOLIDIFY", thickness=0.003)
    corpo.modificatore(o, "SUBSURF", levels=1, render_levels=2)
    return o


def occhiali(u, montatura, lente, raggio=0.024):
    """Tondi e spessi: contro luce le lenti diventano due dischi bianchi."""
    pezzi = []
    s, d = u["punti"]["occhio_s"], u["punti"]["occhio_d"]
    y = min(v.co.y for v in u["corpo"].data.vertices if abs(v.co.z - s.z) < 0.01 and 0.02 < abs(v.co.x) < 0.045) - 0.014
    asse = (s - d).normalized()
    for c in (s, d):
        centro = Vector((c.x + asse.x * 0.002 * (1 if c is s else -1), y, c.z - 0.002))
        bpy.ops.mesh.primitive_torus_add(major_radius=raggio, minor_radius=0.0021, major_segments=64, minor_segments=12, location=centro, rotation=(math.pi / 2, 0, 0))
        t = bpy.context.object
        t.data.materials.append(montatura)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=raggio * 0.98, location=centro)
        l = bpy.context.object
        l.scale = (1, 0.12, 1)
        l.data.materials.append(lente)
        pezzi += [t, l]
    for a, b in ((s, d),):
        pezzi.append(asta(Vector((b.x + raggio * 0.93, y - 0.002, b.z + 0.006)), Vector((a.x - raggio * 0.93, y - 0.002, a.z + 0.006)), 0.0019, montatura, 0.004))
    for c, lato in ((s, 1), (d, -1)):
        pezzi.append(asta(Vector((c.x + lato * raggio, y, c.z + 0.004)), Vector((c.x + lato * 0.046, y + 0.10, c.z + 0.004)), 0.0016, montatura))
    for o in pezzi:
        for p in o.data.polygons:
            p.use_smooth = True
    return pezzi


def asta(da, a, raggio, materiale, arco=0.0):
    curva = bpy.data.curves.new("asta", "CURVE")
    curva.dimensions = "3D"
    curva.bevel_depth = raggio
    s = curva.splines.new("BEZIER")
    s.bezier_points.add(2)
    for p, c in zip(s.bezier_points, (da, (da + a) / 2 + Vector((0, 0, arco)), a)):
        p.co = c
        p.handle_left_type = p.handle_right_type = "AUTO"
    o = bpy.data.objects.new("asta", curva)
    bpy.context.scene.collection.objects.link(o)
    curva.materials.append(materiale)
    mesh = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    m = bpy.data.objects.new("asta", mesh)
    bpy.context.scene.collection.objects.link(m)
    bpy.data.objects.remove(o)
    return m


def bottoni(u, superficie, xz, raggio, materiale):
    pezzi = []
    for x, z in xz:
        colpo = superficie.ray_cast(Vector((x, -2.0, z)), Vector((0, 1, 0)))[0]
        if colpo is None:
            continue
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=raggio, location=colpo)
        o = bpy.context.object
        o.scale = (1, 0.55, 1)
        o.data.materials.append(materiale)
        for p in o.data.polygons:
            p.use_smooth = True
        pezzi.append(o)
    return pezzi


def divisa(u, panno, metallo):
    """Giubba chiusa fino al collo, bottoni e spalline."""
    guscio = giacca(u, panno, spalle=0.014)
    z0 = u["punti"]["collo"].z - 0.055
    fascia = fascia_collo(u, panno, z0 + 0.004, 0.036, 0.010)
    sotto, y = [rilievo(guscio), rilievo(fascia)], u["punti"]["collo"].y
    pezzi = [guscio, fascia]
    pezzi += foglio("bavero", [(0.003, 0.012), (0.040, 0.030), (0.074, 0.016), (0.080, -0.042), (0.040, -0.046)], sotto, y, 0.007, panno, 0.004, z0, True, 0.02)
    pezzi += foglio("abbottonatura", [(-0.026, -0.02), (0.004, -0.02), (0.004, -0.30), (-0.026, -0.30)], sotto, y, 0.004, panno, 0.003, z0)
    pezzi += bottoni(u, sotto[0], [(-0.011, z0 - 0.062 - 0.052 * i) for i in range(5)], 0.0085, metallo)
    pezzi += foglio("stelletta", STELLETTA, sotto, y, 0.014, metallo, 0.002, z0, True, 0.02)
    for lato in (1, -1):
        alto = [sotto[0].ray_cast(Vector((lato * x, u["punti"]["spalla_s"].y - 0.01, 3.0)), Vector((0, 0, -1)))[0] for x in (0.085, 0.175)]
        if None not in alto:
            pezzi.append(spallina(alto[0], alto[1], panno, metallo))
            pezzi += [_palla(alto[0].lerp(alto[1], k) + Vector((0, -0.012, 0.012)), 0.0055, metallo) for k in (0.15, 0.55, 0.75)]
    return pezzi


def _palla(centro, raggio, materiale):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=raggio, location=centro)
    o = bpy.context.object
    o.data.materials.append(materiale)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def spallina(da, a, panno, metallo):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(da + a) / 2 + Vector((0, 0, 0.006)))
    o = bpy.context.object
    o.scale = ((a - da).length, 0.046, 0.006)
    o.rotation_euler = (a - da).to_track_quat("X", "Z").to_euler()
    o.data.materials.append(panno)
    corpo.modificatore(o, "BEVEL", width=0.002, segments=2)
    return o


def cappotto(u, lana, camicia, cravatta, sciarpa):
    """Cappotto a risvolti larghi con la sciarpa che scende."""
    pezzi = completo(u, lana, camicia, cravatta, spalle=0.018)
    z0 = u["punti"]["collo"].z - 0.055
    fascia = fascia_collo(u, sciarpa, z0 + 0.000, 0.050, 0.020, svaso=0.012)
    sotto, y = [rilievo(o) for o in pezzi[:4]] + [rilievo(fascia)], u["punti"]["collo"].y
    pezzi.append(fascia)
    strisce = [(0.030, 0.030), (0.078, 0.030), (0.094, -0.06), (0.086, -0.32), (0.036, -0.32), (0.040, -0.08)]
    pezzi += foglio("sciarpa", strisce, sotto, y, 0.012, sciarpa, 0.007, z0, True)
    return pezzi


def toga(u, nero, bianco, cordone):
    """Toga a pieghe con la pettorina bianca."""
    guscio = giacca(u, nero, spessore=0.032, spalle=0.012)
    for v in guscio.data.vertices:
        v.co.y += 0.0055 * math.sin(v.co.x * 190) * min(1.0, max(0.0, (u["punti"]["collo"].z - v.co.z - 0.05) / 0.08))
    z0 = u["punti"]["collo"].z - 0.055
    fascia = fascia_collo(u, bianco, z0 + 0.004, 0.044, 0.008)
    sotto, y = [rilievo(guscio), rilievo(fascia)], u["punti"]["collo"].y
    pezzi = [guscio, fascia]
    pezzi += foglio("bordo", [(0.022, 0.028), (0.070, 0.030), (0.100, -0.02), (0.086, -0.32), (0.044, -0.32), (0.046, -0.06)], sotto, y, 0.008, nero, 0.006, z0, True)
    for i, (largo, giu) in enumerate(((0.040, -0.135), (0.034, -0.095), (0.027, -0.055))):
        onde = [(largo * math.cos(math.pi * k / 10) * (0.72 + 0.28 * (k % 2)), giu + 0.012 * math.sin(math.pi * k / 10) * (k % 2) - 0.008) for k in range(11)]
        pezzi += foglio("pettorina", [(0.014, 0.012)] + onde + [(-0.014, 0.012)], sotto, y, 0.010 + 0.006 * i, bianco, 0.003, z0)
    pezzi += foglio("cordone", [(0.108, 0.03), (0.116, 0.03), (0.108, -0.30), (0.100, -0.30)], sotto, y, 0.008, cordone, 0.006, z0, True)
    return pezzi


def camicia_aperta(u, tela, z0):
    """Camicia senza giacca, col collo aperto."""
    guscio = giacca(u, tela, spessore=0.010, spalle=0.0, alto=0.016)
    sotto, y = [rilievo(guscio), rilievo(u["corpo"])], u["punti"]["collo"].y
    pezzi = [guscio]
    pezzi += foglio("colletto", [(0.050, 0.040), (0.074, 0.020), (0.096, -0.050), (0.040, -0.085), (0.010, -0.125), (0.008, -0.100), (0.030, -0.045)], sotto, y, 0.006, tela, 0.004, z0, True, 0.03)
    pezzi += foglio("abbottonatura", [(-0.014, -0.115), (0.014, -0.115), (0.014, -0.32), (-0.014, -0.32)], sotto, y, 0.003, tela, 0.003, z0)
    return pezzi


def perle(u, materiale, z, larga=0.052, scende=0.040, quante=25, raggio=0.0042):
    """Filo di perle appoggiato sul petto."""
    sotto = [rilievo(o) for o in bpy.context.scene.collection.objects if o.type == "MESH" and o.name.startswith(("pelle", "giacca"))]
    pezzi = []
    for i in range(quante):
        a = -1 + 2 * i / (quante - 1)
        x, q = larga * a, z + 0.02 - scende * (1 - a * a)
        colpi = [c for c in (b.ray_cast(Vector((x, -2.0, q)), Vector((0, 1, 0)))[0] for b in sotto) if c is not None]
        if colpi:
            pezzi.append(_palla(min(colpi, key=lambda c: c.y) + Vector((0, -raggio * 0.6, 0)), raggio, materiale))
    return pezzi


def orecchini(u, materiale):
    pezzi = []
    for lato in (1, -1):
        c = u["punti"]["occhio_s" if lato == 1 else "occhio_d"]
        lobo = [v.co for v in u["corpo"].data.vertices if lato * v.co.x > 0.055 and c.z - 0.055 < v.co.z < c.z - 0.030]
        if lobo:
            p = min(lobo, key=lambda v: v.z)
            pezzi.append(_palla(p + Vector((lato * 0.002, -0.006, -0.004)), 0.0052, materiale))
    return pezzi
