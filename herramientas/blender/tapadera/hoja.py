# Hoja de comparación: recortes de la lámina junto al GLB con cámara equivalente, de lado, de tres cuartos y como se ve en el juego.
#   blender --background --factory-startup --python herramientas/blender/tapadera/hoja.py -- <ruta.glb> <carpeta salida> <hoja.png> [muestras]
import bpy
import math
import os
import sys
import numpy as np
from mathutils import Matrix, Vector

ARG = sys.argv[sys.argv.index("--") + 1:]
GLB, SALIDA, HOJA = ARG[0], ARG[1], ARG[2]
MUESTRAS = int(ARG[3]) if len(ARG) > 3 else 16
AQUI = os.path.dirname(os.path.abspath(__file__))
LAMINA = os.path.join(AQUI, '..', '..', '..', 'docs', 'conceptos', 'tapadera', 'lamina_tapadera_sumiciu.jpeg')
FONDO = np.array([252, 238, 224]) / 255.0


def lee(ruta):
    im = bpy.data.images.load(ruta, check_existing=True)
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    return a.reshape(h, w, 4)[::-1]


def guarda(a, ruta):
    h, w = a.shape[:2]
    im = bpy.data.images.new('s', w, h, alpha=True)
    rgba = np.ones((h, w, 4), np.float32)
    rgba[..., :3] = a[..., :3]
    im.pixels.foreach_set(np.ascontiguousarray(rgba[::-1]).ravel())
    im.filepath_raw, im.file_format = ruta, 'PNG'
    im.save()
    bpy.data.images.remove(im)


def amplia(a, w, h):
    """Escalado bilineal a w x h."""
    H, W = a.shape[:2]
    x = np.clip((np.arange(w) + 0.5) * W / w - 0.5, 0, W - 1)
    y = np.clip((np.arange(h) + 0.5) * H / h - 0.5, 0, H - 1)
    x0, y0 = x.astype(int), y.astype(int)
    x1, y1 = np.minimum(x0 + 1, W - 1), np.minimum(y0 + 1, H - 1)
    fx, fy = (x - x0)[None, :, None], (y - y0)[:, None, None]
    return (a[y0][:, x0] * (1 - fx) * (1 - fy) + a[y0][:, x1] * fx * (1 - fy) + a[y1][:, x0] * (1 - fx) * fy + a[y1][:, x1] * fx * fy)


def escena():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    esc = bpy.context.scene
    pr = bpy.context.preferences.addons['cycles'].preferences
    try:
        pr.compute_device_type = 'CUDA'
        pr.get_devices()
        for d in pr.devices:
            d.use = d.type == 'CUDA'
        esc.cycles.device = 'GPU'
    except Exception as e:
        print('sin CUDA:', e)
    bpy.ops.import_scene.gltf(filepath=GLB)
    # el color de vértice del trapo es cuánto se mueve, no color: fuera de los materiales (en el juego, igual)
    for o in bpy.data.objects:
        if o.type == 'MESH':
            while o.data.color_attributes:
                o.data.color_attributes.remove(o.data.color_attributes[0])
    for m in bpy.data.materials:
        if m.use_nodes:
            b = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
            tx = next((n for n in m.node_tree.nodes if n.type == 'TEX_IMAGE'), None)
            if b and tx:
                m.node_tree.links.new(tx.outputs['Color'], b.inputs['Base Color'])
    w = bpy.data.worlds.new('w')
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (1.0, 0.95, 0.92, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = 0.78
    esc.world = w
    l = bpy.data.lights.new('sol', 'SUN')
    l.energy, l.color, l.angle = 1.0, (1.0, 0.95, 0.88), 1.2
    o = bpy.data.objects.new('sol', l)
    esc.collection.objects.link(o)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    esc.collection.objects.link(cam)
    esc.camera = cam
    esc.render.engine = 'CYCLES'
    esc.cycles.samples = MUESTRAS
    esc.cycles.use_denoising = True
    esc.render.film_transparent = True
    esc.render.use_persistent_data = True
    esc.view_settings.view_transform = 'Standard'
    esc.render.image_settings.file_format = 'PNG'
    esc.render.image_settings.color_mode = 'RGBA'
    return esc, cam


def render(esc, cam, az, el, px_u, w, h, centro_px, nombre, fondo=FONDO, ref=(0, 0, 0)):
    """Ortográfica. az 0 = de frente (la cara), 180 = por detrás; el = desde arriba. `ref` (Blender) cae en `centro_px`."""
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    r = (-d).cross(Vector((0, 0, 1))).normalized()
    u = r.cross(-d)
    cam.data.type = 'ORTHO'
    cam.data.sensor_fit = 'HORIZONTAL'
    cam.data.ortho_scale = w / px_u
    cam.location = Vector(ref) + d * 6
    cam.rotation_euler = Matrix((r, u, d)).transposed().to_euler()
    m = max(w, h)
    cam.data.shift_x = (w / 2 - centro_px[0]) / m
    cam.data.shift_y = (centro_px[1] - h / 2) / m
    hacia = cam.rotation_euler.to_matrix() @ Vector((-0.30, 0.60, 0.74))
    bpy.data.objects['sol'].rotation_euler = (-hacia).to_track_quat('-Z', 'Y').to_euler()
    esc.render.resolution_x, esc.render.resolution_y = w, h
    ruta = os.path.join(SALIDA, 'r_%s.png' % nombre)
    esc.render.filepath = ruta
    bpy.ops.render.render(write_still=True)
    im = lee(ruta)
    al = im[..., 3:4]
    out = im[..., :3] * al + fondo * (1 - al)
    img = bpy.data.images.get('r_%s.png' % nombre)
    if img:
        bpy.data.images.remove(img)
    return out.astype(np.float32)


def junta(partes, sep=10):
    h = max(p.shape[0] for p in partes)
    out = []
    for p in partes:
        q = np.ones((h, p.shape[1], 3), np.float32) * FONDO
        q[:p.shape[0]] = p
        out += [q, np.ones((h, sep, 3), np.float32) * 0.25]
    return np.concatenate(out[:-1], 1)


def apila(filas):
    W = max(f.shape[1] for f in filas)
    out = []
    for f in filas:
        q = np.ones((f.shape[0], W, 3), np.float32) * FONDO
        q[:, :f.shape[1]] = f
        out += [q, np.ones((10, W, 3), np.float32) * 0.25]
    return np.concatenate(out[:-1], 0)


def main():
    os.makedirs(SALIDA, exist_ok=True)
    esc, cam = escena()
    lam = lee(LAMINA)[..., :3]
    rec = lambda x, y, w, h: amplia(lam[y:y + h, x:x + w], w * 2, h * 2)
    # panel 02: centro del disco en la lámina (866, 425,5) y ~1005 px por unidad
    a02 = rec(530, 125, 620, 610)
    r02 = render(esc, cam, -4, 0, 2095, 1240, 1220, (672, 601), 'p02')
    a03 = rec(1160, 125, 610, 610)
    r03 = render(esc, cam, 180, 0, 2050, 1220, 1220, (572, 619), 'p03')
    a01 = rec(20, 125, 500, 610)
    r01 = render(esc, cam, -33, 2, 2010, 1000, 1220, (500, 610), 'p01')
    lado = render(esc, cam, 90, 0, 1500, 600, 900, (260, 450), 'lado')
    arriba = render(esc, cam, 0, 89.9, 1500, 1100, 640, (550, 250), 'planta')
    # como en el juego: unos 60 px de alto, desde arriba a 55 grados, sobre un verde apagado
    verde = np.array([112, 126, 98]) / 255.0
    mini = render(esc, cam, 0, 55, 122, 80, 68, (42, 35), 'mini', verde)
    mini2 = render(esc, cam, -30, 55, 122, 80, 68, (42, 35), 'mini2', verde)
    mini3 = render(esc, cam, 180, 30, 122, 80, 68, (38, 34), 'mini3', verde)
    grande = junta([np.repeat(np.repeat(m, 6, 0), 6, 1) for m in (mini, mini2, mini3)])
    reales = junta([mini, mini2, mini3])
    f1 = junta([a02, r02])
    f2 = junta([a03, r03])
    f3 = junta([a01, r01, lado])
    f4 = junta([grande, reales, arriba])
    x14 = lambda a: amplia(a, int(a.shape[1] * 1.5), int(a.shape[0] * 1.5))
    zoom = junta([x14(a02[0:620, 600:1240]), x14(r02[0:620, 600:1240]), x14(a01[600:1220, 0:560]), x14(r01[600:1220, 0:560])])
    guarda(zoom, os.path.join(SALIDA, 'reborde.png'))
    hoja = apila([f1, f2, zoom, f3, f4])
    guarda(hoja, HOJA)
    guarda(f1, os.path.join(SALIDA, 'par_02.png'))
    guarda(f2, os.path.join(SALIDA, 'par_03.png'))
    guarda(apila([f3, f4]), os.path.join(SALIDA, 'otras.png'))
    print('HOJAS en', HOJA)


main()
