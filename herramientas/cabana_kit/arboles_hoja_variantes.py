## Más árboles de hoja grande (Pablo, 12/12/2026: «genera un par de árboles más del mismo trazo»).
## Meshy no se puede llamar desde aquí (sin clave de API: lo genera Pablo desde láminas), así que estos salen de los que ya hay:
## el tronco y las hojas de `arbol_redondo` y `arbol_viejo`, con la capa de hojas repetida, girada y a escala UNIFORME para dar otra
## silueta de copa. Misma receta que la copa del castaño (castano_copa.py). No se inventan hojas ni se deforma nada.
## Uso: blender -b --factory-startup -P herramientas/cabana_kit/arboles_hoja_variantes.py -- <raíz del repo> <carpeta de vistas>
import bpy, bmesh, sys, os, colorsys, math
import numpy as np
from mathutils import Vector, Matrix
args = sys.argv[sys.argv.index('--') + 1:]
raiz, out = args[0], args[1]
os.makedirs(out, exist_ok=True)
DESTINO = os.path.join(raiz, 'arte', 'cabana_guardabosques', 'godot')

## nombre: (modelo de origen, capas [giro °, escala uniforme, subida × radio, desplazamiento × radio, rumbo del desplazamiento °])
## El último valor: True = el árbol entero en espejo (el tronco se inclina al otro lado: se lee como otro árbol).
VARIANTES = {
    # copa alta, en tres pisos que se estrechan
    'arbol_hoja_alto': ('arbol_redondo', [(72, 0.86, 0.42, 0.06, 40), (158, 0.68, 0.80, 0.05, 200), (251, 0.46, 1.12, 0.0, 0)], False),
    # copa baja y tendida, en espejo
    'arbol_hoja_ancho': ('arbol_redondo', [(118, 0.92, 0.16, 0.26, 30), (236, 0.78, 0.40, 0.20, 210)], True),
    # el árbol viejo (tronco hueco y roto) con la copa cerrada: las copias van casi centradas para no dejar hojas en el aire
    'arbol_viejo_frondoso': ('arbol_viejo', [(110, 0.95, 0.10, 0.08, 20), (222, 0.80, 0.30, 0.06, 190), (318, 0.60, 0.55, 0.0, 0)], False),
}


def cargar(nombre):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(raiz, 'arte', 'meshy', 'piezas', nombre + '.glb'))
    mallas = [o for o in bpy.data.objects if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in mallas: o.select_set(True)
    bpy.context.view_layer.objects.active = mallas[0]
    if len(mallas) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for otro in list(bpy.data.objects):
        if otro is not o: bpy.data.objects.remove(otro)
    return o


def separar_hojas(o):
    mat = o.data.materials[0]
    img = None
    for n in mat.node_tree.nodes:
        if n.type == 'BSDF_PRINCIPLED' and n.inputs['Base Color'].links:
            img = n.inputs['Base Color'].links[0].from_node.image
    W, Hh = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(Hh, W, -1)[:, :, :3]
    hojas = mat.copy(); hojas.name = o.name + '_hojas'
    o.data.materials.append(hojas)
    bm = bmesh.new(); bm.from_mesh(o.data)
    uv = bm.loops.layers.uv.active
    zs = [v.co.z for v in bm.verts]; z0, z1 = min(zs), max(zs)

    def es_hoja(f):
        u = sum((l[uv].uv.x for l in f.loops)) / len(f.loops); v = sum((l[uv].uv.y for l in f.loops)) / len(f.loops)
        r, g, b = px[int(v % 1.0 * (Hh - 1)), int(u % 1.0 * (W - 1))]
        h, s, val = colorsys.rgb_to_hsv(float(r), float(g), float(b)); h *= 360
        return 48 <= h <= 150 and s > 0.25 and val > 0.25

    visto = set(); caras = []
    for f0 in list(bm.faces):
        if f0.index in visto: continue
        pila = [f0]; visto.add(f0.index); isla = []
        while pila:
            f = pila.pop(); isla.append(f)
            for e in f.edges:
                for g in e.link_faces:
                    if g.index not in visto:
                        visto.add(g.index); pila.append(g)
        cl = [es_hoja(f) for f in isla]
        frac = sum(cl) / len(cl)
        zc = sum(f.calc_center_median().z for f in isla) / len(isla)
        if (zc - z0) / (z1 - z0) < 0.38: continue            # el musgo del pie también es verde: no es copa
        if frac > 0.6:
            caras += isla
        elif frac > 0.05:
            caras += [f for f, k in zip(isla, cl) if k and (f.calc_center_median().z - z0) / (z1 - z0) > 0.42]
    caras = list(set(caras))
    for f in caras: f.material_index = 1
    return bm, caras


def vistas(o, nombre):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.world = bpy.data.worlds.new('w'); sc.world.color = (0.55, 0.6, 0.62)
    sc.render.resolution_x = 700; sc.render.resolution_y = 700
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(o.dimensions) * 1.4
    c = Vector((0, 0, o.dimensions.z / 2))
    o.data.materials[0].diffuse_color = (0.45, 0.25, 0.12, 1)
    if len(o.data.materials) > 1: o.data.materials[1].diffuse_color = (0.35, 0.6, 0.15, 1)
    for vista, pos, modo in (('frente', Vector((0, -3, 0.6)), 'TEXTURE'), ('juego', Vector((0, -2.2, 2.2)), 'TEXTURE'), ('partes', Vector((0, -3, 0.6)), 'MATERIAL')):
        sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = modo
        cam.location = c + pos
        cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(out, '%s_%s.png' % (nombre, vista))
        bpy.ops.render.render(write_still=True)


def al_suelo(o):
    co = np.array([v.co[:] for v in o.data.vertices]); mn, mx = co.min(0), co.max(0)
    return mn, mx


for nombre, (origen, capas, espejo) in VARIANTES.items():
    o = cargar(origen)
    bm, caras = separar_hojas(o)
    vs = list({v for f in caras for v in f.verts})
    co = np.array([v.co[:] for v in vs])
    cx, cy = co[:, 0].mean(), co[:, 1].mean(); zlo, zhi = co[:, 2].min(), co[:, 2].max()
    R = float(np.percentile(np.hypot(co[:, 0] - cx, co[:, 1] - cy), 95))
    print('@@ %s desde %s: caras de hoja %d de %d; copa z %.3f..%.3f, radio %.3f' % (nombre, origen, len(caras), len(bm.faces), zlo, zhi, R))
    # vista del original, con las partes marcadas, para comprobar el reparto tronco / hoja
    bm.to_mesh(o.data); o.data.update()
    vistas(o, origen + '_original')
    centro = Vector((cx, cy, (zlo + zhi) / 2))
    for giro, esc, sube, lado, rumbo in capas:
        res = bmesh.ops.duplicate(bm, geom=caras)
        nv = [g for g in res['geom'] if isinstance(g, bmesh.types.BMVert)]
        d = Vector((math.cos(math.radians(rumbo)), math.sin(math.radians(rumbo)), 0)) * lado * R
        M = (Matrix.Translation(centro + d + Vector((0, 0, sube * R))) @ Matrix.Rotation(math.radians(giro), 4, 'Z')
             @ Matrix.Scale(esc, 4) @ Matrix.Translation(-centro))
        bmesh.ops.transform(bm, matrix=M, verts=nv)
    if espejo:
        bmesh.ops.transform(bm, matrix=Matrix.Scale(-1, 4, Vector((1, 0, 0))), verts=bm.verts[:])
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    bm.to_mesh(o.data); bm.free(); o.data.update()
    o.name = nombre; o.data.name = nombre
    mn, mx = al_suelo(o)
    print('@@ %s: caras %d; tam %.3f %.3f %.3f' % (nombre, len(o.data.polygons), *(mx - mn)))
    vistas(o, nombre)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=os.path.join(DESTINO, nombre + '.glb'), use_selection=True, export_yup=True)
print('@@ HECHO')
