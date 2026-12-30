"""Materiali in scala di grigi. Ognuno sa anche com'e' fatto nella passata delle maschere.

maschera: rosso = c'e' qualcosa, verde = colore d'accento, blu = occhi.
"""
import bpy

PIENO, ACCENTO, OCCHI = (1, 0, 0, 1), (1, 1, 0, 1), (1, 0, 1, 1)


def _base(nome, grigio, ruvido, maschera):
    m = bpy.data.materials.new(nome)
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (grigio, grigio, grigio, 1)
    b.inputs["Roughness"].default_value = ruvido
    m["maschera"] = maschera
    return m, m.node_tree, b


def _grana(albero, b, scala, forza, distanza=0.001, stira=(1, 1, 1), dettagli=8.0):
    n = albero.nodes
    posto, allunga = n.new("ShaderNodeNewGeometry"), n.new("ShaderNodeVectorMath")
    allunga.operation = "MULTIPLY"
    allunga.inputs[1].default_value = stira
    rumore, bozza = n.new("ShaderNodeTexNoise"), n.new("ShaderNodeBump")
    rumore.inputs["Scale"].default_value = scala
    rumore.inputs["Detail"].default_value = dettagli
    bozza.inputs["Strength"].default_value = forza
    bozza.inputs["Distance"].default_value = distanza
    prima = b.inputs["Normal"].links[0].from_socket if b.inputs["Normal"].links else None
    albero.links.new(posto.outputs["Position"], allunga.inputs[0])
    albero.links.new(allunga.outputs[0], rumore.inputs["Vector"])
    albero.links.new(rumore.outputs["Fac"], bozza.inputs["Height"])
    if prima:
        albero.links.new(prima, bozza.inputs["Normal"])
    albero.links.new(bozza.outputs["Normal"], b.inputs["Normal"])


def pelle(grigio=0.42, segnata=0.5):
    m, a, b = _base("pelle", grigio, 0.42, PIENO)
    _grana(a, b, 28, 0.35 * segnata, 0.006, (1.0, 1.0, 2.2), 3.0)
    _grana(a, b, 420, 0.75 * segnata, 0.0011)
    return m


def semplice(nome, grigio, ruvido=0.6, maschera=PIENO, metallo=0.0, grana=0.0):
    m, a, b = _base(nome, grigio, ruvido, maschera)
    b.inputs["Metallic"].default_value = metallo
    if grana:
        _grana(a, b, 700, grana, 0.0012)
        _grana(a, b, 16, grana * 0.8, 0.012, (1.6, 1.0, 0.45), 3.0)
    return m


def luminoso(nome, forza, maschera=PIENO):
    """Bianco comunque sia la luce: lenti contro luce, brace."""
    m, a, b = _base(nome, 0.9, 0.2, maschera)
    b.inputs["Emission Color"].default_value = (1, 1, 1, 1)
    b.inputs["Emission Strength"].default_value = forza
    return m


def giacca(grigio, camicia, z0, mezza=0.050, fondo=-0.245, grana=0.5, maschera_stoffa=PIENO, maschera_camicia=PIENO):
    """Stoffa fuori, camicia dentro la V aperta sul petto."""
    m, a, b = _base("giacca", grigio, 0.75, maschera_stoffa)
    m["maschera_v"] = maschera_camicia
    n, l = a.nodes, a.links
    posto, assi = n.new("ShaderNodeNewGeometry"), n.new("ShaderNodeSeparateXYZ")
    l.new(posto.outputs["Position"], assi.inputs[0])

    def conto(op, x, y=None):
        c = n.new("ShaderNodeMath")
        c.operation = op
        for i, v in enumerate((x, y)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                c.inputs[i].default_value = v
            else:
                l.new(v, c.inputs[i])
        return c.outputs[0]
    largo = conto("MULTIPLY", conto("SUBTRACT", assi.outputs["Z"], z0 + fondo), mezza / -fondo)
    dentro = conto("MULTIPLY", conto("LESS_THAN", conto("ABSOLUTE", assi.outputs["X"]), largo), conto("LESS_THAN", assi.outputs["Y"], 0.0))
    misto = n.new("ShaderNodeMix")
    misto.data_type = "RGBA"
    misto.name = "V"
    l.new(dentro, misto.inputs["Factor"])
    misto.inputs["A"].default_value = (grigio,) * 3 + (1,)
    misto.inputs["B"].default_value = (camicia,) * 3 + (1,)
    l.new(misto.outputs["Result"], b.inputs["Base Color"])
    _grana(a, b, 700, grana, 0.0012)
    _grana(a, b, 16, grana * 0.8, 0.012, (1.6, 1.0, 0.45), 3.0)
    return m


def peli(nome, grigio, maschera=PIENO):
    m, a, b = _base(nome, grigio, 0.35, maschera)
    return m


def passa_alle_maschere():
    """Ogni materiale diventa una tinta piatta con il suo codice."""
    for m in bpy.data.materials:
        if "maschera" not in m:
            continue
        a = m.node_tree
        uscita = next(x for x in a.nodes if x.type == "OUTPUT_MATERIAL")
        tinta = a.nodes.new("ShaderNodeEmission")
        tinta.inputs["Color"].default_value = tuple(m["maschera"])
        if "V" in a.nodes:
            misto = a.nodes["V"]
            misto.inputs["A"].default_value = tuple(m["maschera"])
            misto.inputs["B"].default_value = tuple(m["maschera_v"])
            a.links.new(misto.outputs["Result"], tinta.inputs["Color"])
        a.links.new(tinta.outputs[0], uscita.inputs["Surface"])
