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


def rehacer_textura(o, lado: int, temporal: str) -> None:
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


def main() -> None:
    a = sys.argv[sys.argv.index("--") + 1:]
    ruta_pieza, ruta_cuerpo, salida, ruta_kit, nombre = a[0], a[1], a[2], a[3], a[4]
    with open(ruta_kit) as f:
        c = json.load(f)[nombre]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cuerpo = importar(ruta_cuerpo)
    art = articulaciones(cuerpo)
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
    reducir(o, int(c["tris"]) // (2 if c["modo"] in ("pie", "hueso") else 1))
    rehacer_textura(o, int(c.get("textura", 1024)), salida[:-4])
    {"caja": modo_caja, "pie": modo_pie, "hueso": modo_hueso}[c["modo"]](o, c, art)
    o.data.update()
    mn, mx = caja([v.co for v in o.data.vertices])
    print("COLOCADA %s: %d triángulos, caja %s .. %s" % (nombre, len(o.data.polygons), [round(v, 3) for v in mn], [round(v, 3) for v in mx]))
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=salida, export_format='GLB', use_selection=True, export_apply=True)


main()
