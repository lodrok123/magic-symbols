## Quita del castaño de Meshy solo los discos amarillo-dorados de la copa (Pablo, 12/12/2026: «si le quitas los trozos
## amarillos está bien. Sus hojas están bien»). Las hojas, el tronco y los nudos se quedan.
## Uso: blender -b --factory-startup -P castano_sin_erizos.py -- <piezas.blend> <carpeta de vistas>
import bpy, bmesh, sys, os, colorsys
import numpy as np
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
ruta, out = args[0], args[1]
bpy.ops.wm.open_mainfile(filepath=ruta)
o = bpy.data.objects['castano_trasmocho']
img = None
for n in o.data.materials[0].node_tree.nodes:
    if n.type == 'BSDF_PRINCIPLED':
        img = n.inputs['Base Color'].links[0].from_node.image
W, Hh = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(Hh, W, -1)[:, :, :3]
bm = bmesh.new(); bm.from_mesh(o.data)
uv = bm.loops.layers.uv.active
zs = [v.co.z for v in bm.verts]; z0, z1 = min(zs), max(zs)

def clase(f):
    u = sum((l[uv].uv.x for l in f.loops)) / len(f.loops); v = sum((l[uv].uv.y for l in f.loops)) / len(f.loops)
    r, g, b = px[int(v % 1.0 * (Hh - 1)), int(u % 1.0 * (W - 1))]
    h, s, val = colorsys.rgb_to_hsv(float(r), float(g), float(b)); h *= 360
    if 48 <= h <= 85 and s > 0.38 and val > 0.52: return 'hoja'
    if 18 <= h < 48 and s > 0.42 and val > 0.45: return 'disco'
    return 'otro'

visto = set(); borrar = []; n_islas = 0; n_enteras = 0; n_caras = 0
for f0 in list(bm.faces):
    if f0.index in visto: continue
    pila = [f0]; visto.add(f0.index); isla = []
    while pila:
        f = pila.pop(); isla.append(f)
        for e in f.edges:
            for g in e.link_faces:
                if g.index not in visto:
                    visto.add(g.index); pila.append(g)
    n_islas += 1
    cl = [clase(f) for f in isla]
    hoja = cl.count('hoja') / len(cl); disco = cl.count('disco') / len(cl)
    cs = [f.calc_center_median() for f in isla]
    zc = sum(c.z for c in cs) / len(cs); cx = sum(c.x for c in cs) / len(cs); cy = sum(c.y for c in cs) / len(cs)
    alto = (zc - z0) / (z1 - z0)
    lejos = (cx * cx + cy * cy) ** 0.5 > 0.085
    if alto < 0.45: continue
    if disco > 0.5 and hoja < 0.3 and (lejos or alto > 0.8) and len(isla) < 1500:
        borrar += isla; n_enteras += 1               # el disco es una isla suelta
    elif hoja > 0.3 and disco > 0.0:
        trozo = [f for f, k in zip(isla, cl) if k == 'disco']   # disco fundido con una hoja: solo esas caras
        borrar += trozo; n_caras += len(trozo)
antes = len(bm.faces)
bmesh.ops.delete(bm, geom=list(set(borrar)), context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
print('@@ islas %d; discos enteros %d; caras de disco en hojas %d; caras %d -> %d' % (n_islas, n_enteras, n_caras, antes, len(bm.faces)))
co = np.array([v.co[:] for v in bm.verts]); mn, mx = co.min(0), co.max(0)
print('@@ tam %.3f %.3f %.3f' % tuple(mx - mn))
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
for vista, pos in (('frente', Vector((0, -3, 1.0))), ('detras', Vector((0, 3, 1.0))), ('planta', Vector((0, -0.01, 3)))):
    cam.location = c + pos
    cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(out, 'castano_sin_discos_%s.png' % vista)
    bpy.ops.render.render(write_still=True)
