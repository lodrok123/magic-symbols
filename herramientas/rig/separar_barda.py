# Blender: separa la lámina de barda en piezas (huecos en X y en Z) y renderiza cada una desde 6 ejes.
# uso: blender -b -P separar_barda.py -- lamina.glb carpeta salida.blend
import bpy, bmesh, sys, os
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
entrada, carpeta, salida = args[:3]
HUECO = float(args[3]) if len(args) > 3 else 0.01
CORTES_X = [float(c) for c in args[4].split(',')] if len(args) > 4 else None   # cortes en X a mano
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entrada)
obj = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
bpy.context.view_layer.objects.active = obj; obj.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def cortes(vals, hueco):
    vals = sorted(vals)
    return [(a + b) / 2 for a, b in zip(vals, vals[1:]) if b - a > hueco]


cx = CORTES_X or cortes([v.co.x for v in obj.data.vertices], HUECO)
cz = cortes([v.co.z for v in obj.data.vertices], 0.01)
print('CORTES X', [round(c, 3) for c in cx], 'Z', [round(c, 3) for c in cz])


def celda(p):
    i = sum(1 for c in cx if p.x > c); j = sum(1 for c in cz if p.z > c)
    return i, j


# separar por islas y asignar cada isla a su celda por el centro
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
grupos = {}
for o in list(bpy.context.scene.objects):
    if o.type != 'MESH':
        continue
    c = sum((v.co for v in o.data.vertices), Vector()) / len(o.data.vertices)
    grupos.setdefault(celda(c), []).append(o)
piezas = {}
for k, os_ in sorted(grupos.items()):
    bpy.ops.object.select_all(action='DESELECT')
    for o in os_:
        o.select_set(True)
    bpy.context.view_layer.objects.active = os_[0]
    if len(os_) > 1:
        bpy.ops.object.join()
    p = bpy.context.view_layer.objects.active
    p.name = 'pieza_x%d_z%d' % k
    mn = Vector((1e9,) * 3); mx = -mn
    for v in p.data.vertices:
        mn = Vector(map(min, mn, v.co)); mx = Vector(map(max, mx, v.co))
    print('PIEZA', p.name, 'verts', len(p.data.vertices), 'tam', tuple(round(c, 3) for c in (mx - mn)), 'centro', tuple(round(c, 3) for c in (mn + mx) / 2))
    piezas[p.name] = (p, mn, mx)
bpy.ops.wm.save_as_mainfile(filepath=salida)

esc = bpy.context.scene
esc.render.engine = 'BLENDER_WORKBENCH'
esc.display.shading.light = 'STUDIO'; esc.display.shading.color_type = 'TEXTURE'
esc.render.resolution_x = 260; esc.render.resolution_y = 260
cam_d = bpy.data.cameras.new('c'); cam_d.type = 'ORTHO'
cam = bpy.data.objects.new('c', cam_d); esc.collection.objects.link(cam); esc.camera = cam
DIRS = {'1_desde_mY': (0, -1, 0), '2_desde_pY': (0, 1, 0), '3_desde_mX': (-1, 0, 0), '4_desde_pX': (1, 0, 0), '5_desde_arriba': (0, -0.01, 1), '6_desde_abajo': (0, -0.01, -1)}
for n, (p, mn, mx) in piezas.items():
    for o in esc.objects:
        if o.type == 'MESH':
            o.hide_render = o is not p
    centro = (mn + mx) / 2
    cam_d.ortho_scale = max(mx - mn) * 1.3
    for dn, d in DIRS.items():
        d = Vector(d).normalized()
        cam.location = centro + d * 5
        cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        esc.render.filepath = os.path.join(carpeta, f'{n}_{dn}.png')
        bpy.ops.render.render(write_still=True)
