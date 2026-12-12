import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
out, d = args[0], args[1]
HOJAS = {
    'Mossy_Stone_Cottage_Wall': [('casa_muro_recto', -0.51, -0.17), ('casa_muro_puerta', -0.17, 0.18), ('casa_muro_ventana', 0.18, 0.51)],
    'Mossy_Stone_Ruins': [('casa_esquinal', -0.51, -0.33), ('casa_hastial', -0.33, 0.125), ('casa_tejado_tramo', 0.125, 0.51)],
    'Rustic_Woodland_Homestead': [('lenera_pizarra', -0.51, -0.22), ('cancela_madera', -0.22, 0.155), ('castano_trasmocho', 0.155, 0.51)],
    'Moss_Crowned_Village_Relics': [('casa_cumbrera', -0.51, -0.13), ('casa_chimenea', -0.13, 0.14), ('casa_porche', 0.14, 0.51)],
}
bpy.ops.wm.read_factory_settings(use_empty=True)
piezas = []
for hoja, trozos in HOJAS.items():
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(d, 'Meshy_AI_%s_20261211_texture.glb' % hoja))
    base = [o for o in bpy.data.objects if o not in antes and o.type == 'MESH'][0]
    bpy.ops.object.select_all(action='DESELECT')
    base.select_set(True); bpy.context.view_layer.objects.active = base
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for nombre, lo, hi in trozos:
        o = base.copy(); o.data = base.data.copy(); o.name = nombre; o.data.name = nombre
        bpy.context.scene.collection.objects.link(o)
        bm = bmesh.new(); bm.from_mesh(o.data)
        # una isla entera va al trozo donde cae su centro: se borra por caras según el centro de la cara
        fuera = [f for f in bm.faces if not (lo <= f.calc_center_median().x < hi)]
        bmesh.ops.delete(bm, geom=fuera, context='FACES')
        suel = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=suel, context='VERTS')
        co = np.array([v.co[:] for v in bm.verts])
        mn, mx = co.min(0), co.max(0)
        off = Vector(((mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2, mn[2]))
        for v in bm.verts:
            v.co -= off
        tris = sum(len(f.verts) - 2 for f in bm.faces)
        bm.to_mesh(o.data); bm.free()
        co -= np.array(off[:])
        s = mx - mn
        # eje principal en planta y pendiente z sobre y
        xy = co[:, :2] - co[:, :2].mean(0)
        w, v = np.linalg.eigh(np.cov(xy.T))
        eje = v[:, 1]
        pend = np.polyfit(co[:, 1], co[:, 2], 1)[0]
        print('@@ %-20s tam %.3f %.3f %.3f  tris %5d  eje planta (%.2f, %.2f) ratio %.1f  dz/dy %.3f' % (nombre, s[0], s[1], s[2], tris, eje[0], eje[1], (w[1] / max(w[0], 1e-9)) ** 0.5, pend))
        piezas.append(o)
    bpy.data.objects.remove(base)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'piezas.blend'))
# una ficha de cada pieza: frente, lado y planta
sc = bpy.context.scene
sc.render.engine = 'BLENDER_WORKBENCH'
sc.display.shading.light = 'FLAT'; sc.display.shading.color_type = 'TEXTURE'
sc.world = bpy.data.worlds.new('w')
sc.render.resolution_x = 500; sc.render.resolution_y = 500
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'
for o in piezas:
    for p in piezas:
        p.hide_render = p is not o
    bb = [Vector(c) for c in o.bound_box]
    c = sum(bb, Vector()) / 8
    cam.data.ortho_scale = max(o.dimensions) * 1.15
    for vista, pos in (('frente', Vector((0, -3, 0))), ('lado', Vector((3, 0, 0))), ('planta', Vector((0, 0, 3)))):
        cam.location = c + pos
        cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(out, 'p_%s_%s.png' % (o.name, vista))
        bpy.ops.render.render(write_still=True)
