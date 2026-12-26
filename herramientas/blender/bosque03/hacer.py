# Hace las piezas del Bosque 03 y una foto de cada una.
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --factory-startup --python herramientas/blender/bosque03/hacer.py -- <carpeta glb> <carpeta fotos> pieza[,pieza…]
# Sin piezas, las hace todas.
import bpy
import math
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector
import taller
import piezas

arg = sys.argv[sys.argv.index("--") + 1:]
GLB, FOTOS = arg[0], arg[1]
CUALES = arg[2].split(",") if len(arg) > 2 else list(piezas.PIEZAS)


def limpia():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pr = bpy.context.preferences.addons['cycles'].preferences
    for t in ('CUDA',):                     # OptiX no: tarda minutos en compilar el nodo Bevel; sin gráfica, va por procesador
        try:
            pr.compute_device_type = t
            pr.get_devices()
            for d in pr.devices:
                d.use = d.type == t
            if any(d.use for d in pr.devices):
                bpy.context.scene.cycles.device = 'GPU'
                break
        except Exception:
            pass


def foto(nombre, obs):
    esc = bpy.context.scene
    pts = [o.matrix_world @ Vector(c) for o in obs if o.type == 'MESH' for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    c, r = (lo + hi) * 0.5, (hi - lo).length * 0.5
    w = bpy.data.worlds.new('w')
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.16, 0.24, 0.27, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    esc.world = w
    bpy.ops.mesh.primitive_plane_add(size=80, location=(c.x, c.y, lo.z - 0.002))
    s = bpy.context.object
    ms = bpy.data.materials.new('suelo')
    ms.use_nodes = True
    ms.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.05, 0.055, 0.04, 1)
    s.data.materials.append(ms)
    for giro, fuerza, color in (((48, 8, 40), 3.4, (1.0, 0.86, 0.68)), ((60, 0, -130), 1.4, (0.45, 0.8, 0.9))):
        l = bpy.data.lights.new('sol', 'SUN')
        l.energy = fuerza
        l.color = color
        l.angle = 0.12
        o = bpy.data.objects.new('sol', l)
        o.rotation_euler = [math.radians(g) for g in giro]
        esc.collection.objects.link(o)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    esc.collection.objects.link(cam)
    esc.camera = cam
    cam.data.lens = 60
    esc.render.engine = 'CYCLES'
    esc.cycles.samples = 16
    esc.cycles.use_denoising = True
    esc.view_settings.view_transform = 'Standard'
    esc.render.resolution_x = esc.render.resolution_y = 560
    esc.render.image_settings.file_format = 'JPEG'
    # a) como en la lámina, de tres cuartos por detrás y bajo; b) desde la cámara del juego (sur, picada)
    for suf, v in (('a', Vector((-0.75, -1.0, 0.42))), ('b', Vector((0.12, -1.0, 0.58)))):
        cam.location = c + v.normalized() * r * 3.9
        cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
        esc.render.filepath = os.path.join(FOTOS, "%s_%s.jpg" % (nombre, suf))
        bpy.ops.render.render(write_still=True)


os.makedirs(GLB, exist_ok=True)
os.makedirs(FOTOS, exist_ok=True)
for nombre in CUALES:
    t0 = time.time()
    limpia()
    p = piezas.PIEZAS[nombre]()
    t1 = time.time()
    obs = p.termina()
    print('  modelar %.0f s, hornear %.0f s' % (t1 - t0, time.time() - t1), flush=True)
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(GLB, nombre + ".glb"), export_format='GLB', use_selection=True, export_yup=True,
                              export_image_format='JPEG', export_image_quality=92, export_tangents=False)
    tri = sum(len(f.vertices) - 2 for o in obs if o.type == 'MESH' for f in o.data.polygons)
    foto(nombre, obs)
    d = obs[0].dimensions
    print("PIEZA %s: %d tri, %.2f x %.2f x %.2f, %.0f s" % (nombre, tri, d.x, d.y, d.z, time.time() - t0), flush=True)
