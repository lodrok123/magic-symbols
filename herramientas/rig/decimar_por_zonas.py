"""DECIMAR POR ZONAS un cuerpo base de Meshy de muchos polígonos (2/12/2026, Pablo: «voy a generar el modelo con muchos polígonos y al decimar decimamos
las partes que no se ven» porque llevarán ropa encima). Deja la malla en ~OBJETIVO triángulos guardando la densidad donde se ve siempre (cara, pelo, manos) y
gastando muy poca donde la tapa la ropa (tronco, cadera, piernas, brazos). ANTES del rig: a Mixamo se sube la malla ya decimada.

  blender -b --factory-startup -P herramientas/rig/decimar_por_zonas.py -- <entrada.glb> <carpeta_salida> <nombre> [<triángulos objetivo> [<zonas.json>]]

Salida en <carpeta_salida>: <nombre>.glb (para Godot), <nombre>.fbx (para Mixamo, con la textura embebida), y capturas antes/después de la cara y del
cuerpo (<nombre>_*.png). Imprime los triángulos por zona antes y después.

Las zonas se sacan de la POSICIÓN (el modelo viene en pose A, de pie, mirando a −Y en Blender): alturas como fracción del alto total (0 = suelo, 1 = coronilla)
y distancia lateral como fracción del alto. Están medidas para `jugadora_intermedia` (4,6 cabezas); para otro cuerpo, revisar ZONAS con la captura *_zonas.png.
`<zonas.json>` (2/1/2027, mouras generadas VESTIDAS): cambia para ese modelo las constantes de abajo ({"H_INGLE": 0.4, ..., "PRESUPUESTO": {...}}). Un
personaje con su ropa puesta no es un cuerpo que se vaya a tapar: la falda, las mangas y las botas se ven siempre y piden triángulos.
"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector

OBJETIVO = 28000            # triángulos (jugadora_base tiene 25.636)
FACTOR_PESO = 6.0           # con 6, Decimate agota la zona marcada antes de tocar el resto (Decimate > Vertex Group > Factor)

# TRIÁNGULOS POR ZONA (se reescalan para sumar el objetivo). CAMBIAR AQUÍ el reparto.
PRESUPUESTO = {
    "cara": 7000,           # se ve siempre y es donde Meshy hace facetas
    "pelo_orejas": 6500,    # se ve sin capucha; los rizos piden malla
    "manos": 5000,          # se ven siempre y los dedos doblan (2.500 por mano)
    "cuello": 500,          # se ve con casi todo
    "pies": 1600,           # los tapa la bota, pero la base va descalza y algún atuendo puede enseñarlos
    "antebrazos": 1200,     # los tapa la camisa de manga larga; una de manga corta no
    "brazos": 1200,         # hombro y brazo: bajo camisa y capa
    "piernas": 3000,        # bajo pantalón y botas; las rodillas doblan
    "tronco": 2000,         # bajo el top y el pantalón corto de la base: no se ve con ninguna ropa
}
ZONAS = list(PRESUPUESTO.keys())

# Fronteras (fracción del alto total, 0 = suelo). Medidas sobre el perfil del modelo (anchura por altura).
H_CUELLO_ARRIBA = 0.775     # por encima: cabeza
H_CUELLO_ABAJO = 0.735      # por debajo: hombros y tronco
H_HOMBRO = 0.73
H_INGLE = 0.40              # borde del pantalón corto de la base, a medio muslo
H_TOBILLO = 0.055
X_BRAZO = 0.10              # |x| a partir del cual, por debajo del hombro, es brazo y no tronco (la axila)
X_CODO = 0.155              # |x| del codo
X_MUNECA = 0.19             # |x| de la muñeca
Y_CARA = 0.0                # la cara es lo que queda por delante de este plano (fracción del alto, − = delante)
X_MANO_BAJA = 0.125         # |x| a partir del cual, por debajo de la ingle, lo que hay es la mano que cuelga (con falda ancha: 9, no la hay)
H_CARA_ARRIBA = 0.90        # por encima es flequillo y coronilla


def zonas_de(co, z0, alto):
    """Índice de zona de cada punto (N×3, mundo de Blender: Z arriba, −Y delante)."""
    h = (co[:, 2] - z0) / alto
    x = np.abs(co[:, 0]) / alto
    y = co[:, 1] / alto
    z = np.full(len(co), ZONAS.index("tronco"))
    z[h < H_INGLE] = ZONAS.index("piernas")
    z[h < H_TOBILLO] = ZONAS.index("pies")
    brazo = (x > X_BRAZO) & (h < H_HOMBRO) & (h > H_INGLE)
    # con las piernas juntas, por debajo de la cadera lo que queda lejos del eje es la mano
    brazo |= (x > X_MANO_BAJA) & (h <= H_INGLE) & (h > 0.30)
    z[brazo] = ZONAS.index("brazos")
    z[brazo & (x > X_CODO)] = ZONAS.index("antebrazos")
    z[brazo & (x > X_MUNECA)] = ZONAS.index("manos")
    z[(h >= H_CUELLO_ABAJO) & (h < H_CUELLO_ARRIBA)] = ZONAS.index("cuello")
    cabeza = h >= H_CUELLO_ARRIBA
    z[cabeza] = ZONAS.index("pelo_orejas")
    z[cabeza & (y < Y_CARA) & (h < H_CARA_ARRIBA) & (x < 0.075)] = ZONAS.index("cara")
    return z


def coords(o):
    m = o.data
    n = len(m.vertices)
    co = np.empty(n * 3)
    m.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    mw = np.array(o.matrix_world)
    return co @ mw[:3, :3].T + mw[:3, 3]


def tris_por_zona(o, z0, alto):
    m = o.data
    m.calc_loop_triangles()
    co = coords(o)
    nt = len(m.loop_triangles)
    idx = np.empty(nt * 3, dtype=np.int64)
    m.loop_triangles.foreach_get("vertices", idx)
    cen = co[idx.reshape(nt, 3)].mean(axis=1)
    z = zonas_de(cen, z0, alto)
    return {ZONAS[i]: int((z == i).sum()) for i in range(len(ZONAS))}, nt


def camara(nombre, pos, mira, tam):
    cd = bpy.data.cameras.new(nombre)
    cd.type = "ORTHO"
    cd.ortho_scale = tam
    c = bpy.data.objects.new(nombre, cd)
    bpy.context.scene.collection.objects.link(c)
    c.location = pos
    d = Vector(mira) - Vector(pos)
    c.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return c


def foto(ruta, cam, modo, plano):
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.color_type = modo            # TEXTURE | VERTEX | SINGLE
    sh.show_cavity = modo == "SINGLE"
    sh.cavity_type = "BOTH"
    sh.single_color = (0.8, 0.8, 0.8)
    for o in sc.objects:
        if o.type == "MESH":
            for p in o.data.polygons:
                p.use_smooth = not plano
    sc.render.resolution_x = 900
    sc.render.resolution_y = 900
    sc.render.film_transparent = False
    sc.render.filepath = ruta
    bpy.ops.render.render(write_still=True)


def pintar_zonas(o, z):
    """Color por vértice con la zona (para la captura *_zonas.png)."""
    colores = np.array([[1, 0.2, 0.2, 1], [1, 0.6, 0.1, 1], [1, 0.9, 0.2, 1], [0.4, 0.9, 0.3, 1], [0.2, 0.8, 0.8, 1],
                        [0.3, 0.5, 1, 1], [0.5, 0.3, 0.9, 1], [0.6, 0.6, 0.6, 1], [0.25, 0.25, 0.25, 1]])
    m = o.data
    att = m.color_attributes.new("zonas", "FLOAT_COLOR", "POINT")
    att.data.foreach_set("color", colores[z].reshape(-1))
    m.color_attributes.active_color = att


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    entrada, carpeta, nombre = a[0], a[1], a[2]
    objetivo = int(a[3]) if len(a) > 3 else OBJETIVO
    if len(a) > 4:
        import json
        propias = json.load(open(a[4], encoding="utf-8"))
        PRESUPUESTO.update(propias.pop("PRESUPUESTO", {}))
        globals().update({k: v for k, v in propias.items() if not k.startswith("_")})
    os.makedirs(carpeta, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=entrada, merge_vertices=True)
    mallas = [x for x in bpy.data.objects if x.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for x in mallas:
        x.select_set(True)
    bpy.context.view_layer.objects.active = mallas[0]
    if len(mallas) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    co = coords(o)
    z0 = float(co[:, 2].min())
    alto = float(co[:, 2].max() - z0)
    cx = float((co[:, 0].min() + co[:, 0].max()) * 0.5)
    antes, nt0 = tris_por_zona(o, z0, alto)

    # cámaras: cara (de frente, −Y) y cuerpo entero
    h_cara = z0 + alto * 0.84
    cam_cara = camara("cam_cara", (cx, -5.0, h_cara), (cx, 0.0, h_cara), alto * 0.24)
    cam_cara34 = camara("cam_cara34", (cx - 3.0, -4.0, h_cara), (cx, 0.0, h_cara), alto * 0.24)
    cam_cuerpo = camara("cam_cuerpo", (cx, -5.0, z0 + alto * 0.5), (cx, 0.0, z0 + alto * 0.5), alto * 1.08)
    cam_mano = camara("cam_mano", (cx + alto * 0.23, -5.0, z0 + alto * 0.5), (cx + alto * 0.23, 0.0, z0 + alto * 0.5), alto * 0.16)
    base = os.path.join(carpeta, nombre)
    foto(base + "_antes_cara.png", cam_cara, "TEXTURE", False)
    foto(base + "_antes_cara_malla.png", cam_cara, "SINGLE", True)

    z = zonas_de(co, z0, alto)
    pintar_zonas(o, z)
    foto(base + "_zonas.png", cam_cuerpo, "VERTEX", False)
    o.data.color_attributes.remove(o.data.color_attributes["zonas"])

    # UNA PASADA POR ZONA, de la que menos se guarda a la que más. En cada pasada el grupo de vértices vale 1 en la zona y 0 fuera: con el factor alto, Decimate
    # gasta ahí todos los colapsos antes de tocar el resto (comprobado: peso alto = se decima antes), así que la proporción de la pasada se calcula para quitar
    # justo lo que le sobra a esa zona. Dentro de la zona manda la forma (el error cuádrico de siempre).
    escala = objetivo / float(sum(PRESUPUESTO.values()))
    for n in sorted(ZONAS, key=lambda k: PRESUPUESTO[k] / float(max(antes[k], 1))):
        ahora, total = tris_por_zona(o, z0, alto)
        sobra = ahora[n] - int(PRESUPUESTO[n] * escala)
        if sobra <= 0:
            continue
        zv = zonas_de(coords(o), z0, alto)
        vg = o.vertex_groups.new(name="decimar")
        vg.add(np.nonzero(zv == ZONAS.index(n))[0].tolist(), 1.0, "REPLACE")
        mod = o.modifiers.new("decimar", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = (total - sobra) / float(total)
        mod.vertex_group = "decimar"
        mod.vertex_group_factor = FACTOR_PESO
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=mod.name)
        o.vertex_groups.remove(o.vertex_groups["decimar"])

    despues, nt1 = tris_por_zona(o, z0, alto)
    print("ZONA            antes  ->  despues   (% del total despues)")
    for n in ZONAS:
        print("ZONA %-12s %7d -> %6d   (%4.1f %%)" % (n, antes[n], despues[n], 100.0 * despues[n] / max(nt1, 1)))
    print("ZONA TOTAL       %7d -> %6d   vertices %d" % (nt0, nt1, len(o.data.vertices)))

    foto(base + "_despues_cara.png", cam_cara, "TEXTURE", False)
    foto(base + "_despues_cara_malla.png", cam_cara, "SINGLE", True)
    foto(base + "_despues_cara34.png", cam_cara34, "TEXTURE", False)
    foto(base + "_despues_cuerpo.png", cam_cuerpo, "TEXTURE", False)
    foto(base + "_despues_cuerpo_malla.png", cam_cuerpo, "SINGLE", True)
    foto(base + "_despues_mano_malla.png", cam_mano, "SINGLE", True)
    for p in o.data.polygons:
        p.use_smooth = True

    o.name = nombre
    o.data.name = nombre
    for c in [x for x in bpy.data.objects if x.type == "CAMERA"]:
        bpy.data.objects.remove(c)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=base + ".glb", export_format="GLB", use_selection=True, export_apply=True)
    bpy.ops.export_scene.fbx(filepath=base + ".fbx", use_selection=True, path_mode="COPY", embed_textures=True, add_leaf_bones=False,
                             mesh_smooth_type="FACE")
    print("ZONA hecho:", base + ".glb", base + ".fbx")


main()
