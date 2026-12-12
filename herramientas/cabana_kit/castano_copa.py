## Copa del castaño con cuerpo (Pablo, 12/12/2026: «Mejora la copa»). El castaño de Meshy trae una sola capa de hojas, plana como un
## paraguas y pequeña para el tronco que tiene. Aquí: 1) las hojas pasan a un material aparte (`castano_hojas`), para que el juego pueda
## mecerlas y darles el verde del bosque sin tocar el tronco; 2) esa misma capa se repite cuatro veces, girada y a escala UNIFORME,
## formando una copa en cúpula. No se inventan hojas ni se deforma nada: son las suyas.
## Uso: blender -b --factory-startup -P castano_copa.py -- <piezas.blend> <carpeta de vistas>      (después de castano_sin_erizos.py)
import bpy, bmesh, sys, os, colorsys, math
import numpy as np
from mathutils import Vector, Matrix
args = sys.argv[sys.argv.index('--') + 1:]
ruta, out = args[0], args[1]
bpy.ops.wm.open_mainfile(filepath=ruta)
o = bpy.data.objects['castano_trasmocho']
if len(o.data.materials) > 1:
    print('@@ la copa ya estaba hecha; no se repite'); sys.exit(0)
mat = o.data.materials[0]
img = None
for n in mat.node_tree.nodes:
    if n.type == 'BSDF_PRINCIPLED':
        img = n.inputs['Base Color'].links[0].from_node.image
W, Hh = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(Hh, W, -1)[:, :, :3]
hojas = mat.copy(); hojas.name = 'castano_hojas'
o.data.materials.append(hojas)
bm = bmesh.new(); bm.from_mesh(o.data)
uv = bm.loops.layers.uv.active
zs = [v.co.z for v in bm.verts]; z0, z1 = min(zs), max(zs)

def es_hoja(f):
    u = sum((l[uv].uv.x for l in f.loops)) / len(f.loops); v = sum((l[uv].uv.y for l in f.loops)) / len(f.loops)
    r, g, b = px[int(v % 1.0 * (Hh - 1)), int(u % 1.0 * (W - 1))]
    h, s, val = colorsys.rgb_to_hsv(float(r), float(g), float(b)); h *= 360
    return 44 <= h <= 95 and s > 0.30 and val > 0.40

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
    if (zc - z0) / (z1 - z0) < 0.45: continue           # el musgo del pie también es verde: no es copa
    if frac > 0.6:
        caras += isla                                    # isla de hojas entera
    elif frac > 0.05:
        caras += [f for f, k in zip(isla, cl) if k and (f.calc_center_median().z - z0) / (z1 - z0) > 0.5]
caras = list(set(caras))
for f in caras: f.material_index = 1
vs = list({v for f in caras for v in f.verts})
co = np.array([v.co[:] for v in vs])
cx, cy = co[:, 0].mean(), co[:, 1].mean(); zlo, zhi = co[:, 2].min(), co[:, 2].max()
R = float(np.percentile(np.hypot(co[:, 0] - cx, co[:, 1] - cy), 95))
print('@@ caras de hoja %d de %d; copa: centro %.3f %.3f, z %.3f..%.3f, radio %.3f' % (len(caras), len(bm.faces), cx, cy, zlo, zhi, R))
centro = Vector((cx, cy, (zlo + zhi) / 2))
# [giro en grados, escala uniforme, subida (× radio), desplazamiento lateral (× radio)]
CAPAS = [(58, 0.94, 0.26, 0.05), (131, 0.74, 0.50, -0.04), (207, 1.10, -0.10, 0.03), (289, 0.50, 0.72, 0.0)]
for giro, esc, sube, lado in CAPAS:
    res = bmesh.ops.duplicate(bm, geom=caras)
    nv = [g for g in res['geom'] if isinstance(g, bmesh.types.BMVert)]
    M = (Matrix.Translation(centro + Vector((lado * R, -lado * R, sube * R))) @ Matrix.Rotation(math.radians(giro), 4, 'Z')
         @ Matrix.Scale(esc, 4) @ Matrix.Translation(-centro))
    bmesh.ops.transform(bm, matrix=M, verts=nv)
co = np.array([v.co[:] for v in bm.verts]); mn, mx = co.min(0), co.max(0)
print('@@ caras %d; tam %.3f %.3f %.3f' % (len(bm.faces), *(mx - mn)))
bm.to_mesh(o.data); bm.free(); o.data.update()
bpy.ops.wm.save_as_mainfile(filepath=ruta)
sc = bpy.context.scene
sc.render.engine = 'BLENDER_WORKBENCH'
sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'TEXTURE'
sc.world = bpy.data.worlds.new('w'); sc.world.color = (0.1, 0.1, 0.12)
sc.render.resolution_x = 800; sc.render.resolution_y = 800
for p in bpy.data.objects: p.hide_render = p is not o
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(mx - mn) * 1.15
c = Vector((0, 0, (mx[2] - mn[2]) / 2))
for vista, pos in (('frente', Vector((0, -3, 1.0))), ('juego', Vector((0, -2.2, 2.2))), ('planta', Vector((0, -0.01, 3)))):
    cam.location = c + pos
    cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(out, 'castano_copa_%s.png' % vista)
    bpy.ops.render.render(write_still=True)
