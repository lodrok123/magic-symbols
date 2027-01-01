"""COLOCA una pieza suelta de un kit de oficio (Meshy, malla densa, sin esqueleto) sobre un cuerpo, lista para `encajar_ropa.py`.

    blender -b -P herramientas/rig/colocar_kit.py -- <pieza.glb> <cuerpo_encaje.glb> <salida.glb> <kit.json> <pieza>

Por qué existe: `encajar_ropa.py` coloca por ALTURAS alrededor del eje del cuerpo (una túnica, una capa). Las piezas de un kit por oficio
(1/1/2027, el cantero) vienen cada una en su archivo y varias no van en el eje: una bota va en un pie, un brazal a lo largo del antebrazo.
Este paso reduce la pieza, la lleva a su sitio en el espacio del cuerpo y escribe un .glb; después `encajar_ropa.py` (con `ya_colocada`)
la saca de la piel, le pasa los pesos y la exporta como cualquier otra prenda.

Antes de colocarla suelda las costuras, la reduce a `tris` triángulos y le hace una textura PROPIA de `textura` píxeles (1024): ver
`rehacer_textura`.

`kit.json`: {"<pieza>": {"tris": N, "modo": ..., ...}}. Modos (medidas en metros, en el espacio de Blender del cuerpo: Z arriba, −Y delante):

  "caja"    la caja de la pieza va a una caja del cuerpo: "z": [abajo, arriba]; "ancho" y "fondo" (tamaño en X y en Y; sin ellos, la misma
            escala que en Z); "centro": [x, y]. Con "de": [a, b] la caja se mide solo con la franja de la pieza entre esas alturas (0 = su
            punto más bajo, 1 = el más alto): el cinturón se coloca por su aro y la correa y el martillo van detrás.
            "mangas": {"x0", "x1"}: gira cada manga alrededor del hombro hasta la dirección del brazo del cuerpo (rampa de |x| = x0 a x1).
  "pie"     una bota: la suela al suelo, "alto" hasta donde sube, la caña centrada en el tobillo (hueso Foot) y la puntera hacia delante.
            "ancho" estrecha o ensancha en X y "largo" en Y (1 = proporcional); "puntera": cuánto sobresale de la punta del pie.
            Se hace la del lado +X y se refleja la otra.
  "hueso"   un tubo a lo largo de un hueso: "de" y "a" (nombres de hueso del lado izquierdo, sin prefijo), "tramo": [t0, t1] sobre ese
            segmento (0 = "de"), "radio": escala de la sección respecto al largo (1 = proporcional). La boca ANCHA de la pieza va hacia "a"
            si "ancha_hacia_a" es cierto. Se hace el lado +X y se refleja el otro.

  "cabeza"  una cabeza de recambio (1/1/2027, caras para los vecinos): busto de Meshy con su cara, sus orejas y su pelo. Se corta por donde el
            cuello es más estrecho (se tira el busto), se escala por "escala" (metros por unidad del modelo: sale de la lámina, para que todas las
            cabezas guarden entre sí el tamaño con que están dibujadas), se apoya el corte en el ANILLO del cuello del cuerpo ("anillo": altura,
            1,36 en habitante_varon) y el cuello de la cabeza se va cerrando hasta ese anillo. La textura se lleva a los colores de partida del
            cuerpo (pelo naranja y su tono de piel), que es lo que el juego sabe recolorear: ver `colores_de_partida`.

Blender 5.x, modo fondo.
"""
import json
import math
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector


def importar(ruta: str) -> list:
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=ruta)
    return [o for o in bpy.data.objects if o not in antes]


def reducir(o, tris_objetivo: int) -> None:
    tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if tris <= tris_objetivo:
        return
    m = o.modifiers.new("reducir", 'DECIMATE')
    m.decimate_type = 'COLLAPSE'
    m.ratio = tris_objetivo / float(tris)
    m.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)


PELO_BASE = (1.0, 0.32, 0.145)        # el naranja del pelo de los cuerpos base (lineal), a valor 1
PIEL_BASE = (0.973, 0.509, 0.347)     # su tono de piel (lineal)


def rodeado_de_pelo(pos, es_pelo, validos, n: int = 40, radio: int = 1):
    """Por texel: qué parte de lo que tiene alrededor EN LA CABEZA (no en la textura, que está en mil islas) es pelo. `pos`: la posición de
    cada texel en la caja de la pieza (0..1). Se cuenta en una rejilla de n³ celdas, cada una con sus vecinas a `radio`."""
    idx = np.clip((pos * n).astype(int), 0, n - 1)
    lin = (idx[:, :, 0] * n + idx[:, :, 1]) * n + idx[:, :, 2]
    m = n + 2 * radio

    def rejilla(pesos):
        g = np.bincount(lin[validos], weights=pesos[validos].astype(float), minlength=n ** 3).reshape(n, n, n)
        g = np.pad(g, radio)
        for eje in range(3):
            g = sum(np.roll(g, d, eje) for d in range(-radio, radio + 1))
        return g[radio:m - radio, radio:m - radio, radio:m - radio]
    total = rejilla(np.ones(es_pelo.shape))
    pelo = rejilla(es_pelo)
    parte = pelo / np.maximum(total, 1.0)
    return parte.reshape(-1)[lin]


def colores_de_partida(px, guia=None, cana: bool = False):
    """La textura de una cabeza, a los colores de partida de los cuerpos. El juego cambia el color de pelo y de piel de cada vecino midiendo el texel
    (MaterialPersonaje3D, RECOLOR): pelo = muy saturado y a media luz, piel = poco saturada y clara. Una cabeza de Meshy trae su propio castaño y su
    propio moreno, con sombras pintadas: ni se recolorearía ni casaría con el cuello del cuerpo. Aquí cada texel se clasifica (pelo / piel / blanco /
    línea oscura) y el pelo y la piel toman el color base, conservando parte de su claroscuro (mechones, arrugas, pecas). Lo blanco o gris (ojos,
    canas) y las líneas oscuras (pestañas, pupila) se quedan como están. `px`: alto × ancho × 4, lineal.
    `guia`: {"sombra": oclusión (1 = al aire), "normal": hacia dónde mira cada texel, "alto": 0 en el corte del cuello y 1 en la coronilla}. El
    cuerpo se dibuja con luz PLANA (Pj3D, modo de luz 0): sin sombra pintada, una cara esculpida se queda en un óvalo liso con ojos, sin nariz
    ni boca. Con la guía, la piel lleva pintada su sombra (luz de arriba y de frente + pliegues), y se desvanece hacia el cuello para que el
    borde tenga exactamente el color del cuello del cuerpo.
    `cana` ("cana": true en el kit): el pelo es gris claro, más claro que la piel, y la regla de arriba lo tomaría por piel y a la piel por
    pelo. Aquí se separan por saturación: lo menos saturado es pelo (se deja gris, sin el tinte cálido, para que el shader no lo tiña como
    piel) y el resto piel. Una cabeza cana no cambia de color de pelo con el vecino."""
    rgb = px[:, :, :3]
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    sat = np.where(mx > 1e-4, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    lleno = mx > 0.004
    blanco = lleno & (sat < 0.25)
    cand = lleno & (sat >= 0.25) & (mx > 0.012)
    if cand.sum() < 100:
        return px, "sin color que clasificar"
    # Dos grupos por luz y saturación: el oscuro y saturado es el pelo; el claro, la piel.
    f = np.stack([np.log(mx[cand]), sat[cand] * 1.5], axis=1)
    orden = np.argsort(f[:, 0])
    c = np.array([f[orden[: len(orden) // 4]].mean(axis=0), f[orden[-(len(orden) // 4):]].mean(axis=0)])
    for _ in range(12):
        d = ((f[:, None, :] - c[None, :, :]) ** 2).sum(axis=2)
        g = d.argmin(axis=1)
        for i in (0, 1):
            if (g == i).any():
                c[i] = f[g == i].mean(axis=0)
    separados = math.exp(c[1, 0]) / math.exp(c[0, 0]) > 1.7
    pelo = np.zeros(mx.shape, dtype=bool)
    piel = np.zeros(mx.shape, dtype=bool)
    if separados:
        pelo[cand] = g == 0
        piel[cand] = g == 1
    else:
        piel[cand] = True      # solo hay un color con tono: la piel (una cabeza cana)
    gris = np.zeros(mx.shape, dtype=bool)
    if cana:
        base = lleno & (mx > 0.05)
        x = sat[base]
        c0, c1 = float(np.percentile(x, 20)), float(np.percentile(x, 80))
        for _ in range(12):
            bajo = np.abs(x - c0) < np.abs(x - c1)
            c0, c1 = float(x[bajo].mean()), float(x[~bajo].mean())
        gris = base & (sat < (c0 + c1) * 0.5)
        pelo[:] = False
        piel = base & ~gris
        if guia is not None and piel.any() and gris.any():
            # La nuca en sombra viene pintada de castaño oscuro: lo oscuro que mira hacia atrás es pelo, y se pone del gris del resto.
            nuca = piel & (mx < 0.72 * float(np.median(mx[piel]))) & (guia["normal"][:, :, 1] > 0.15) & (guia["pos"][:, :, 1] > 0.55)
            piel &= ~nuca
            px = px.copy()
            px[nuca, :3] = float(np.median(mx[gris])) * 0.8
            rgb = px[:, :, :3]
            mx = rgb.max(axis=2)
            gris |= nuca
    if guia is not None and "pos" in guia:
        # Un mechón claro tiene el color de la piel (más aún en una cabeza morena) y un pliegue oscuro de la nuca no parece cana: lo que
        # salió piel pero está rodeado de pelo en la cabeza, es pelo. Sin esto, al teñir el pelo de negro quedaban mechas de color carne.
        # Donde en una cabeza con pelo solo hay pelo (la coronilla, lo que mira hacia arriba, detrás de las orejas por encima de la nuca)
        # basta con un tercio de pelo alrededor; en el resto hacen falta dos tercios, o se comería la frente y las cejas a bloques.
        p, nz = guia["pos"], guia["normal"][:, :, 2]
        zona = (p[:, :, 2] > 0.88) | ((p[:, :, 2] > 0.72) & (nz > 0.45)) | ((p[:, :, 1] > 0.62) & (p[:, :, 2] > 0.38))
        cuanto = rodeado_de_pelo(p, pelo | gris, lleno)
        vuelta = piel & ((cuanto > 0.66) | (zona & (cuanto > 0.30)))
        # Un mechón ancho se come desde sus bordes, en varias pasadas; solo detrás y lejos de las orejas o en la coronilla, donde no hay
        # cara que estropear (en la frente, las pasadas se comían la línea del pelo a bloques).
        atras = ((p[:, :, 1] > 0.62) & (p[:, :, 2] > 0.38) & (np.abs(p[:, :, 0] - 0.5) < 0.36)) | (p[:, :, 2] > 0.92)
        for _ in range(3):
            vuelta |= piel & atras & (rodeado_de_pelo(p, pelo | gris | vuelta, lleno) > 0.25)
        piel &= ~vuelta
        if cana:
            px = px.copy()
            px[vuelta, :3] = float(np.median(mx[gris])) * 0.85
            rgb = px[:, :, :3]
            mx = rgb.max(axis=2)
            gris |= vuelta
        else:
            pelo |= vuelta
    # El iris es tan oscuro y saturado como el pelo: lo que toca el blanco del ojo no se cuenta como pelo.
    ojo = blanco & (mx > 0.45)
    cerca = ojo.copy()
    for _ in range(max(2, mx.shape[0] // 90)):
        cerca = cerca | np.roll(cerca, 1, 0) | np.roll(cerca, -1, 0) | np.roll(cerca, 1, 1) | np.roll(cerca, -1, 1)
    pelo &= ~cerca
    res = px.copy()
    nota = "piel %d %%" % round(100.0 * piel.sum() / max(1, lleno.sum()))
    if gris.any():
        res[gris, :3] = mx[gris][:, None] * np.array((1.0, 0.95, 0.90))[None, :]
        nota += ", canas %d %%" % round(100.0 * gris.sum() / max(1, lleno.sum()))
    if pelo.any():
        med = float(np.median(mx[pelo]))
        linea = pelo & (mx < med * 0.25)
        pelo &= ~linea
        k = np.clip(mx[pelo] / med, 0.8, 1.5) * 0.52      # el pelo de los cuerpos base ronda 0,50 de luz; el shader lo da por pelo desde 0,40
        res[pelo, :3] = np.array(PELO_BASE)[None, :] * k[:, None]
        nota += ", pelo %d %%" % round(100.0 * pelo.sum() / max(1, lleno.sum()))
    if piel.any():
        # Lo mucho más oscuro que la piel (pupila, pestañas, la línea de la boca) no es piel: se queda como está.
        piel &= mx > 0.5 * float(np.median(mx[piel]))
        med = float(np.median(mx[piel]))
        # El color de cada texel respecto al de su piel (labios más rosas, mejillas, pecas) se conserva sobre el tono base.
        media = np.median(rgb[piel], axis=0)
        col = np.array(PIEL_BASE)[None, :] * np.clip(rgb[piel] / media[None, :], 0.4, 1.3) ** 0.8
        if guia is not None:
            n = guia["normal"][piel]
            s = n[:, 1] * -0.45 + n[:, 2] * 0.89      # luz de frente (−Y) y de arriba
            t = np.clip((s + 0.15) / 0.55, 0.0, 1.0)
            luz = 1.0 - 0.20 * (1.0 - t * t * (3.0 - 2.0 * t))
            oc = 1.0 - 0.30 * np.clip((0.90 - guia["sombra"][piel]) / 0.5, 0.0, 1.0)
            col = col * (luz * oc)[:, None]
            w = np.clip((guia["alto"][piel] - 0.08) / 0.14, 0.0, 1.0)
            col = np.array(PIEL_BASE)[None, :] * (1.0 - w)[:, None] + col * w[:, None]
        # Por debajo de 0,7 de luz el shader deja de tenerla por piel y no la tiñe: las sombras se quedan por encima.
        tope = col.max(axis=1)
        col = col * np.clip(np.maximum(1.0, 0.70 / np.maximum(tope, 1e-4)), None, 3.0)[:, None]
        res[piel, :3] = np.clip(col, 0.0, 1.0)
    return res, nota


def rehacer_textura(o, lado: int, temporal: str, ajuste=None) -> None:
    """Una textura PROPIA para la pieza. Un lote de Meshy trae todas las piezas en un atlas común, en miles de islas pegadas unas a otras: al reducirlo
    y filtrarlo, cada costura coge el color de la isla vecina (rayas claras sobre el cuero) y cada pieza carga con la textura de las demás. Aquí se
    despliega la pieza de nuevo y se hornean en ese despliegue el color y el relieve del atlas."""
    me = o.data
    vieja = me.uv_layers.active.name
    nueva = me.uv_layers.new(name="kit")
    me.uv_layers.active = nueva
    nueva.active_render = True
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.004)
    bpy.ops.object.mode_set(mode='OBJECT')
    esc = bpy.context.scene
    esc.render.engine = 'CYCLES'
    esc.cycles.device = 'CPU'
    esc.cycles.samples = 1
    mat = me.materials[0]
    nt = mat.node_tree
    uv = nt.nodes.new('ShaderNodeUVMap')
    uv.uv_map = vieja
    color = None
    for n in [x for x in nt.nodes if x.type == 'TEX_IMAGE']:
        nt.links.new(uv.outputs['UV'], n.inputs['Vector'])
        if any(l.to_socket.name == 'Base Color' for l in n.outputs['Color'].links):
            color = n
    salida = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
    bsdf = salida.inputs['Surface'].links[0].from_node
    hechas = {}
    guia = None
    if ajuste is not None:
        # Oclusión de corto alcance (un 6 % del alto de la pieza): los pliegues de la cara, no la sombra general del pelo.
        img = bpy.data.images.new("kit_sombra", lado, lado, alpha=False)
        img.colorspace_settings.name = 'Non-Color'
        destino = nt.nodes.new('ShaderNodeTexImage')
        destino.image = img
        for n in nt.nodes:
            n.select = False
        destino.select = True
        nt.nodes.active = destino
        if esc.world is None:
            esc.world = bpy.data.worlds.new("mundo")
        esc.world.light_settings.distance = 0.06 * max(o.dimensions)
        esc.cycles.samples = 48
        bpy.ops.object.bake(type='AO', margin=8, use_clear=True)
        esc.cycles.samples = 1
        guia = {"sombra": np.array(img.pixels[:], dtype=np.float32).reshape(lado, lado, 4)[:, :, 0]}
        # Hacia dónde mira y a qué altura está cada texel: la geometría, horneada como emisión.
        geo = nt.nodes.new('ShaderNodeNewGeometry')
        emite = nt.nodes.new('ShaderNodeEmission')
        nt.links.new(emite.outputs['Emission'], salida.inputs['Surface'])
        suma = nt.nodes.new('ShaderNodeVectorMath')
        suma.operation = 'MULTIPLY_ADD'
        z0 = min(v.co.z for v in me.vertices)
        z1 = max(v.co.z for v in me.vertices)
        mn = [min(v.co[i] for v in me.vertices) for i in range(3)]
        tam = [max(max(v.co[i] for v in me.vertices) - mn[i], 1e-6) for i in range(3)]
        for nombre, toma, mul, mas in (("normal", 'Normal', (0.5, 0.5, 0.5), (0.5, 0.5, 0.5)),
                                       ("pos", 'Position', tuple(1.0 / t for t in tam), tuple(-mn[i] / tam[i] for i in range(3)))):
            nt.links.new(geo.outputs[toma], suma.inputs[0])
            suma.inputs[1].default_value = mul
            suma.inputs[2].default_value = mas
            nt.links.new(suma.outputs['Vector'], emite.inputs['Color'])
            bpy.ops.object.bake(type='EMIT', margin=8, use_clear=True)
            a = np.array(img.pixels[:], dtype=np.float32).reshape(lado, lado, 4)
            guia[nombre] = a[:, :, :3] * 2.0 - 1.0 if nombre == "normal" else a[:, :, :3].copy()
        guia["alto"] = guia["pos"][:, :, 2]
        nt.links.new(bsdf.outputs[0], salida.inputs['Surface'])
        for nodo in (geo, emite, suma, destino):
            nt.nodes.remove(nodo)
        bpy.data.images.remove(img)
    for tipo in ("color", "normal"):
        img = bpy.data.images.new("kit_" + tipo, lado, lado, alpha=False)
        img.colorspace_settings.name = 'sRGB' if tipo == "color" else 'Non-Color'
        destino = nt.nodes.new('ShaderNodeTexImage')
        destino.image = img
        for n in nt.nodes:
            n.select = False
        destino.select = True
        nt.nodes.active = destino
        if tipo == "color":
            # Como emisión: el paso de color difuso sale negro donde Meshy pone metal (hebillas, tachuelas).
            emite = nt.nodes.new('ShaderNodeEmission')
            nt.links.new(color.outputs['Color'], emite.inputs['Color'])
            nt.links.new(emite.outputs['Emission'], salida.inputs['Surface'])
            bpy.ops.object.bake(type='EMIT', margin=8, use_clear=True)
            nt.links.new(bsdf.outputs[0], salida.inputs['Surface'])
            nt.nodes.remove(emite)
        else:
            bpy.ops.object.bake(type='NORMAL', margin=8, use_clear=True)
        if tipo == "color" and ajuste is not None:
            # Una imagen de 8 bits guarda sus píxeles en sRGB: a lineal para medir como mide el shader del juego, y de vuelta.
            px = np.array(img.pixels[:], dtype=np.float32).reshape(lado, lado, 4)
            c = px[:, :, :3]
            px[:, :, :3] = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
            px, nota = ajuste(px, guia)
            c = np.clip(px[:, :, :3], 0.0, 1.0)
            px[:, :, :3] = np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1.0 / 2.4) - 0.055)
            img.pixels = px.reshape(-1).tolist()
            print("COLORES de partida: " + nota)
        img.filepath_raw = "%s_%s.png" % (temporal, tipo)
        img.file_format = 'PNG'
        img.save()
        nt.nodes.remove(destino)
        hechas[tipo] = img
    m2 = bpy.data.materials.new("kit")
    m2.use_nodes = True
    n2 = m2.node_tree
    b2 = next(n for n in n2.nodes if n.type == 'BSDF_PRINCIPLED')
    b2.inputs['Metallic'].default_value = 0.0
    b2.inputs['Roughness'].default_value = 0.85
    tc = n2.nodes.new('ShaderNodeTexImage')
    tc.image = hechas["color"]
    n2.links.new(tc.outputs['Color'], b2.inputs['Base Color'])
    tn = n2.nodes.new('ShaderNodeTexImage')
    tn.image = hechas["normal"]
    mapa = n2.nodes.new('ShaderNodeNormalMap')
    n2.links.new(tn.outputs['Color'], mapa.inputs['Color'])
    n2.links.new(mapa.outputs['Normal'], b2.inputs['Normal'])
    me.materials.clear()
    me.materials.append(m2)
    me.uv_layers.remove(me.uv_layers[vieja])
    print("TEXTURA propia de %d px" % lado)


def caja(puntos: list) -> tuple:
    mn = Vector((min(p.x for p in puntos), min(p.y for p in puntos), min(p.z for p in puntos)))
    mx = Vector((max(p.x for p in puntos), max(p.y for p in puntos), max(p.z for p in puntos)))
    return mn, mx


def suave(t: float) -> float:
    t = min(1.0, max(0.0, t))
    return t * t * (3.0 - 2.0 * t)


def articulaciones(objs: list) -> dict:
    """Posición en el mundo de cada hueso (sin el prefijo mixamorig_). El lado izquierdo del personaje es +X."""
    arm = next(o for o in objs if o.type == 'ARMATURE')
    return {b.name.replace("mixamorig_", "").replace("mixamorig:", ""): arm.matrix_world @ b.head_local for b in arm.data.bones}


def reflejar(o) -> None:
    """Añade a la malla su copia reflejada en X (la pieza del otro lado), con las caras dadas la vuelta."""
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.duplicate()
    copia = bpy.context.view_layer.objects.active
    for v in copia.data.vertices:
        v.co.x = -v.co.x
    copia.data.flip_normals()
    copia.data.update()
    bpy.ops.object.select_all(action='DESELECT')
    copia.select_set(True)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()


def modo_caja(o, c: dict, art: dict) -> None:
    pts = [v.co.copy() for v in o.data.vertices]
    mn, mx = caja(pts)
    alto = mx.z - mn.z
    if "de" in c:
        a, b = mn.z + alto * float(c["de"][0]), mn.z + alto * float(c["de"][1])
        franja = [p for p in pts if a <= p.z <= b]
        mn, mx = caja(franja)
    ez = (float(c["z"][1]) - float(c["z"][0])) / (mx.z - mn.z)
    ex = float(c["ancho"]) / (mx.x - mn.x) if "ancho" in c else ez
    ey = float(c["fondo"]) / (mx.y - mn.y) if "fondo" in c else ex
    cen = (mn + mx) * 0.5
    dest = Vector((float(c.get("centro", [0, 0])[0]), float(c.get("centro", [0, 0])[1]), (float(c["z"][0]) + float(c["z"][1])) * 0.5))
    for v in o.data.vertices:
        v.co = Vector(((v.co.x - cen.x) * ex, (v.co.y - cen.y) * ey, (v.co.z - cen.z) * ez)) + dest
    print("CAJA escalas x %.3f y %.3f z %.3f" % (ex, ey, ez))
    mangas = c.get("mangas")
    if mangas is not None:
        x0, x1 = float(mangas["x0"]), float(mangas["x1"])
        for lado, nombre in ((1.0, "Left"), (-1.0, "Right")):
            hombro, codo = art[nombre + "Arm"], art[nombre + "ForeArm"]
            xs = [v.co.x * lado for v in o.data.vertices]
            tope = max(xs)
            boca = [v.co for v in o.data.vertices if v.co.x * lado > tope - 0.03]
            cb = sum(boca, Vector()) / len(boca)
            # Ángulo en el plano X/Z (de frente) de la manga y del brazo; y cuánto hay que moverla en Y para centrarla en el brazo.
            ang_manga = math.atan2(cb.z - hombro.z, (cb.x - hombro.x) * lado)
            ang_brazo = math.atan2(codo.z - hombro.z, (codo.x - hombro.x) * lado)
            giro = ang_brazo - ang_manga
            dy = (hombro.y + codo.y) * 0.5 - cb.y
            for v in o.data.vertices:
                t = suave((v.co.x * lado - x0) / (x1 - x0))
                if t <= 0.0:
                    continue
                r = Vector(((v.co.x - hombro.x) * lado, v.co.z - hombro.z))
                g = giro * t
                rx, rz = r.x * math.cos(g) - r.y * math.sin(g), r.x * math.sin(g) + r.y * math.cos(g)
                v.co = Vector((hombro.x + rx * lado, v.co.y + dy * t, hombro.z + rz))
            print("MANGA %s: girada %.1f grados, %.3f en Y" % (nombre, math.degrees(giro), dy))


def eje_principal(pts: list) -> Vector:
    """La dirección en la que más se alarga una nube de puntos (el eje de un tubo, la línea talón-puntera de una suela)."""
    m = np.array([[p.x, p.y, p.z] for p in pts])
    _, vec = np.linalg.eigh(np.cov((m - m.mean(axis=0)).T))
    return Vector(vec[:, -1].tolist()).normalized()


def modo_pie(o, c: dict, art: dict) -> None:
    pts = [v.co.copy() for v in o.data.vertices]
    mn, mx = caja(pts)
    # Las botas de una lámina vienen giradas hacia fuera: la suela se endereza hasta que la puntera mira adelante (−Y). La puntera es el
    # extremo de la suela más lejos de la caña.
    suela = [Vector((p.x, p.y, 0.0)) for p in pts if p.z < mn.z + (mx.z - mn.z) * 0.2]
    boca0 = [p for p in pts if p.z > mx.z - (mx.z - mn.z) * 0.12]
    cana = sum(boca0, Vector()) / len(boca0)
    d = eje_principal(suela)
    centro_suela = sum(suela, Vector()) / len(suela)
    if d.dot(centro_suela - Vector((cana.x, cana.y, 0.0))) < 0.0:
        d = -d
    giro = Matrix.Rotation(math.atan2(d.x, -d.y) * -1.0, 4, 'Z') if False else Matrix.Rotation(-(math.atan2(d.y, d.x) + math.pi * 0.5), 4, 'Z')
    for v in o.data.vertices:
        v.co = giro @ (v.co - cana) + cana
    print("PIE enderezado %.1f grados" % math.degrees(-(math.atan2(d.y, d.x) + math.pi * 0.5)))
    pts = [v.co.copy() for v in o.data.vertices]
    mn, mx = caja(pts)
    e = float(c["alto"]) / (mx.z - mn.z)
    ex = e * float(c.get("ancho", 1.0))
    # La caña: el centro de la boca de arriba va sobre el tobillo.
    boca = [p for p in pts if p.z > mx.z - (mx.z - mn.z) * 0.12]
    cb = sum(boca, Vector()) / len(boca)
    tobillo = art["LeftFoot"]
    # En Y manda la puntera: la de la bota queda `puntera` por delante de la del pie (hueso Toe_End). La caña cae donde caiga y se mira.
    y_punta = art["LeftToe_End"].y - float(c.get("puntera", 0.03))
    for v in o.data.vertices:
        v.co = Vector(((v.co.x - cb.x) * ex + tobillo.x + float(c.get("dx", 0.0)), (v.co.y - mn.y) * e * float(c.get("largo", 1.0)) + y_punta,
                       (v.co.z - mn.z) * e + float(c.get("suelo", 0.0))))
    print("PIE escala %.3f (x %.3f); la caña queda en y %.3f y el tobillo está en %.3f" % (e, ex, (cb.y - mn.y) * e + y_punta, tobillo.y))
    reflejar(o)


def modo_hueso(o, c: dict, art: dict) -> None:
    a, b = art["Left" + c["de"]], art["Left" + c["a"]]
    t0, t1 = float(c["tramo"][0]), float(c["tramo"][1])
    p0, p1 = a.lerp(b, t0), a.lerp(b, t1)
    # El tubo de una lámina viene inclinado (dibujado en perspectiva): primero se pone de pie sobre su eje.
    pts = [v.co.copy() for v in o.data.vertices]
    d = eje_principal(pts)
    if d.z < 0.0:
        d = -d
    derecho = d.rotation_difference(Vector((0.0, 0.0, 1.0))).to_matrix()
    medio = sum(pts, Vector()) / len(pts)
    for v in o.data.vertices:
        v.co = derecho @ (v.co - medio)
    pts = [v.co.copy() for v in o.data.vertices]
    mn, mx = caja(pts)
    alto = mx.z - mn.z
    # ¿Qué boca es la ancha? Se mira el radio medio del 15 % de arriba y del de abajo.
    cen = (mn + mx) * 0.5

    def radio(lo: float, hi: float) -> float:
        f = [p for p in pts if lo <= (p.z - mn.z) / alto <= hi]
        return sum(math.hypot(p.x - cen.x, p.y - cen.y) for p in f) / len(f)
    ancha_arriba = radio(0.85, 1.0) > radio(0.0, 0.15)
    hacia_a = bool(c.get("ancha_hacia_a", True))
    # El pie de la pieza (z = 0) va a `origen` y su cima a `fin`.
    arriba_en_a = ancha_arriba == hacia_a
    origen, fin = (p0, p1) if arriba_en_a else (p1, p0)
    eje = (fin - origen).normalized()
    largo = (fin - origen).length
    e = largo / alto
    er = e * float(c.get("radio", 1.0))
    # Base: Z de la pieza -> eje; el −Y de la pieza (su frente) se queda lo más hacia delante y hacia fuera que deja el eje.
    frente = Vector((0.35, -1.0, 0.0)).normalized()
    y_loc = -(frente - eje * frente.dot(eje)).normalized()
    x_loc = y_loc.cross(eje).normalized()
    m = Matrix((x_loc, y_loc, eje)).transposed()
    for v in o.data.vertices:
        l = Vector(((v.co.x - cen.x) * er, (v.co.y - cen.y) * er, (v.co.z - mn.z) * e))
        v.co = origen + m @ l
    print("HUESO largo %.3f escala %.3f radial %.3f ancha arriba %s" % (largo, e, er, ancha_arriba))
    reflejar(o)


def cortar_cuello(o, c: dict) -> None:
    """Quita el busto: corta por la sección más estrecha de la mitad de abajo (el cuello). Deja apuntada la altura del corte."""
    import bmesh
    m = np.array([[v.co.x, v.co.y, v.co.z] for v in o.data.vertices])
    z0, z1 = m[:, 2].min(), m[:, 2].max()
    alto = z1 - z0
    anchos = {}
    for i in range(6, 50):
        a, b = z0 + alto * i / 100.0, z0 + alto * (i + 1) / 100.0
        f = m[(m[:, 2] >= a) & (m[:, 2] < b)]
        if len(f) >= 6:
            anchos[i] = f[:, 0].max() - f[:, 0].min()
    if not anchos:      # una malla de muy pocas caras: sin cortes que medir, a un quinto de la altura salvo que el kit diga otra cosa
        anchos[20] = 0.0
    i_min = min(anchos, key=anchos.get)
    mejor = anchos[i_min]
    # Del punto más estrecho hacia abajo mientras siga siendo cuello (hasta un 12 % más ancho): se conserva el cuello entero, hasta donde
    # empiezan los hombros. Una cara afilada es tan estrecha bajo la barbilla como el cuello: cortar en el mínimo la dejaba sin cuello.
    i = i_min
    while i - 1 in anchos and anchos[i - 1] <= mejor * 1.12:
        i -= 1
    z_corte = z0 + alto * (i + 0.5) / 100.0 + alto * float(c.get("corte", 0.0))
    if "corte_en" in c:
        # A mano (fracción de la altura del modelo): un cuello que acaba en redondo, sin hombros, es más estrecho en la punta que en el cuello.
        z_corte = z0 + alto * float(c["corte_en"])
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector((0.0, 0.0, z_corte)), plane_no=Vector((0.0, 0.0, 1.0)),
                           clear_inner=True)
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()
    o["corte_z"] = z_corte
    print("CUELLO cortado a %.3f de la altura (ancho %.3f)" % ((z_corte - z0) / alto, mejor))


def modo_cabeza(o, c: dict, art: dict, cuerpo_pts) -> None:
    z_anillo = float(c.get("anillo", 1.36))
    f = cuerpo_pts[np.abs(cuerpo_pts[:, 2] - z_anillo) < 0.008]
    ax, ay = (f[:, 0].min() + f[:, 0].max()) * 0.5, (f[:, 1].min() + f[:, 1].max()) * 0.5
    wb, db = f[:, 0].max() - f[:, 0].min(), f[:, 1].max() - f[:, 1].min()
    z_c = float(o["corte_z"])
    m = np.array([[v.co.x, v.co.y, v.co.z] for v in o.data.vertices])
    # "escala" (m por unidad, de la lámina) o "alto_cabeza" (m del corte del cuello a la coronilla, para una cabeza sin lámina con que medirla).
    e = float(c["escala"]) if "escala" in c else float(c["alto_cabeza"]) / (m[:, 2].max() - z_c)
    alto = m[:, 2].max() - z_c
    borde = m[m[:, 2] < z_c + alto * 0.025]
    cx, cy = (borde[:, 0].min() + borde[:, 0].max()) * 0.5, (borde[:, 1].min() + borde[:, 1].max()) * 0.5
    wh, dh = (borde[:, 0].max() - borde[:, 0].min()) * e, (borde[:, 1].max() - borde[:, 1].min()) * e
    solape, banda, holgura = float(c.get("solape", 0.012)), float(c.get("banda", 0.05)), float(c.get("holgura", 1.05))
    fx0, fy0 = wb * holgura / wh, db * holgura / dh
    for v in o.data.vertices:
        p = Vector(((v.co.x - cx) * e, (v.co.y - cy) * e + float(c.get("dy", 0.0)), (v.co.z - z_c) * e - solape))
        t = suave((p.z + solape) / banda)
        p.x *= fx0 + (1.0 - fx0) * t
        p.y = (p.y - float(c.get("dy", 0.0)) * (1.0 - t)) * (fy0 + (1.0 - fy0) * t) if t < 1.0 else p.y
        v.co = Vector((ax + p.x, ay + p.y, z_anillo + p.z))
    print("CABEZA escala %.4f; cuello de %.3f x %.3f al anillo del cuerpo %.3f x %.3f (centro %.3f, %.3f)" % (e, wh, dh, wb, db, ax, ay))


def main() -> None:
    a = sys.argv[sys.argv.index("--") + 1:]
    ruta_pieza, ruta_cuerpo, salida, ruta_kit, nombre = a[0], a[1], a[2], a[3], a[4]
    with open(ruta_kit) as f:
        c = json.load(f)[nombre]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cuerpo = importar(ruta_cuerpo)
    art = articulaciones(cuerpo)
    malla_cuerpo = max((x for x in cuerpo if x.type == 'MESH'), key=lambda x: len(x.data.vertices))
    cuerpo_pts = np.array([list(malla_cuerpo.matrix_world @ v.co) for v in malla_cuerpo.data.vertices])
    for o in cuerpo:
        bpy.data.objects.remove(o)
    objs = importar(ruta_pieza)
    o = max((x for x in objs if x.type == 'MESH'), key=lambda x: len(x.data.vertices))
    for x in objs:
        if x is not o:
            bpy.data.objects.remove(x)
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    o.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # Meshy parte los vértices en cada costura de UV: soldados, la malla se reduce sin abrirse y se puede desplegar de nuevo en islas grandes.
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.00002)
    bpy.ops.object.mode_set(mode='OBJECT')
    if c["modo"] == "cabeza":
        cortar_cuello(o, c)
        # Sombreado suave: la sombra pintada de la cara sale de las normales, y una malla de pocas caras la dejaría a facetas.
        for cara in o.data.polygons:
            cara.use_smooth = True
    reducir(o, int(c["tris"]) // (2 if c["modo"] in ("pie", "hueso") else 1))
    rehacer_textura(o, int(c.get("textura", 1024)), salida[:-4],
                    (lambda px, guia: colores_de_partida(px, guia, bool(c.get("cana", False)))) if c["modo"] == "cabeza" else None)
    if c["modo"] == "cabeza":
        modo_cabeza(o, c, art, cuerpo_pts)
    else:
        {"caja": modo_caja, "pie": modo_pie, "hueso": modo_hueso}[c["modo"]](o, c, art)
    o.data.update()
    mn, mx = caja([v.co for v in o.data.vertices])
    print("COLOCADA %s: %d triángulos, caja %s .. %s" % (nombre, len(o.data.polygons), [round(v, 3) for v in mn], [round(v, 3) for v in mx]))
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=salida, export_format='GLB', use_selection=True, export_apply=True)


main()
