# Hojas de comparación del cofre raro: cada recorte de las láminas junto al render del GLB con una cámara equivalente.
#   blender --background --factory-startup --python herramientas/blender/cofre_raro/hoja.py -- <ruta.glb> <carpeta salida> [muestras] [vistas,apertura]
# Las vistas rectas son ortográficas al tamaño en píxeles de la lámina; las de tres cuartos se ajustan por mínimos cuadrados a puntos del dibujo.
import bpy
import math
import os
import sys
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.dont_write_bytecode = True
from mathutils import Matrix, Vector
from medidas import *

ARG = sys.argv[sys.argv.index("--") + 1:]
GLB, SALIDA = ARG[0], ARG[1]
MUESTRAS = int(ARG[2]) if len(ARG) > 2 else 32
QUE = ARG[3].split(',') if len(ARG) > 3 else ['vistas', 'apertura']
CONCEPTOS = os.path.join(AQUI, '..', '..', '..', 'docs', 'conceptos', 'cofre_raro')
FONDO = np.array([254, 243, 231]) / 255.0


# ------------------------------------------------------------------------------------------------ puntos del dibujo
def rem(x, z_i):
    """Cabeza del remache delantero i (0 abajo, 1 arriba) de la correa en x."""
    y, z = ((-0.2384, 0.4466), (-0.1714, 0.5065))[z_i]
    return (x, y, z)


CUERPO_PTS = {
    'gema': (0.0, -0.263, 0.287),
    'taco_i': (-TACO_X, -0.219, 0.094), 'taco_d': (TACO_X, -0.219, 0.094),
    'patin_i': (-0.454, -PATIN_Y - 0.047, 0.067), 'patin_d': (0.454, -PATIN_Y - 0.047, 0.067),
}
MARCO_PTS = {
    'm_di': (-MARCO_X, -MARCO_Y, MARCO_Z1), 'm_dd': (MARCO_X, -MARCO_Y, MARCO_Z1),
    'm_td': (MARCO_X, MARCO_Y, MARCO_Z1), 'm_ti': (-MARCO_X, MARCO_Y, MARCO_Z1),
}
CERRADO_PTS = dict(CUERPO_PTS, **{
    'mb_di': (-MARCO_X, -MARCO_Y, MARCO_Z0), 'mb_dd': (MARCO_X, -MARCO_Y, MARCO_Z0),
    'al_di': (-0.5, -0.247, 0.356), 'al_dd': (0.5, -0.247, 0.356), 'al_td': (0.5, 0.247, 0.356),
    'cu_d': (0.431, -0.054, 0.548), 'cu_i': (-0.431, -0.054, 0.548),
    'r_i0': rem(-CORREA_X, 0), 'r_i1': rem(-CORREA_X, 1), 'r_d0': rem(CORREA_X, 0), 'r_d1': rem(CORREA_X, 1),
})
# puntos de la tapa (en cerrado), que giran con ella
TAPA_PTS = {
    't_si': (-0.5, -0.247, 0.356), 't_sd': (0.5, -0.247, 0.356), 't_bi': (-0.5, 0.247, 0.356), 't_bd': (0.5, 0.247, 0.356),
    'bis_i': (-BISAGRA_X, 0.222, 0.352), 'bis_d': (BISAGRA_X, 0.222, 0.352),
}

# (recorte en la lámina, factor del recorte ampliado donde se midieron los puntos, puntos)
ISO = dict(borde=(36, 1622, 20, 1135), lamina='lamina_vistas.webp', rec=(70, 40, 900, 620), k=2, origen=(70, 40), abre=0.0, pts={
    'mb_di': (95, 502), 'mb_dd': (1160, 778), 'al_di': (36, 408), 'al_dd': (1195, 700), 'al_td': (1620, 497),
    'cu_d': (1365, 355), 'cu_i': (290, 94), 'r_i1': (366, 252), 'r_i0': (283, 378), 'r_d1': (1040, 437), 'r_d0': (970, 550),
    'gema': (595, 650), 'taco_i': (318, 808), 'taco_d': (942, 982), 'patin_i': (80, 778), 'patin_d': (1200, 1040)})
ABIERTA = dict(borde=(16, 1090, 36, 1068), lamina='lamina_vistas.webp', rec=(930, 40, 1500, 610), k=2, origen=(930, 40), abre=None, pts={
    'm_di': (32, 602), 'm_dd': (724, 797), 'm_td': (972, 610), 'm_ti': (262, 453), 'gema': (368, 757),
    'taco_i': (188, 855), 'taco_d': (596, 968), 'patin_i': (38, 825), 'patin_d': (746, 1005),
    't_si': (228, 72), 't_sd': (1045, 168), 't_bi': (252, 430), 't_bd': (998, 588), 'bis_i': (383, 452), 'bis_d': (820, 542)})
V01 = dict(borde=(80, 1376, 55, 1052), lamina='lamina_apertura.webp', rec=(30, 40, 490, 400), k=3, origen=(30, 40), abre=0.0, pts={
    'mb_di': (125, 468), 'mb_dd': (997, 697), 'al_di': (82, 385), 'al_dd': (1032, 612), 'al_td': (1374, 438),
    'cu_d': (1182, 315), 'cu_i': (282, 108), 'r_i1': (350, 258), 'r_i0': (292, 335), 'r_d1': (892, 396), 'r_d0': (838, 472),
    'gema': (553, 618), 'taco_i': (338, 790), 'taco_d': (822, 915), 'patin_i': (135, 768), 'patin_d': (1058, 948)})
V04 = dict(borde=(122, 1335, 108, 1342), lamina='lamina_apertura.webp', rec=(40, 480, 500, 930), k=3, origen=(40, 480), abre=None, pts={
    'm_di': (105, 727), 'm_dd': (973, 940), 'm_td': (1278, 718), 'm_ti': (395, 562), 'gema': (530, 940),
    'patin_i': (122, 1072), 'patin_d': (1028, 1247), 't_si': (170, 288), 't_sd': (1250, 290), 'bis_i': (515, 558), 'bis_d': (1060, 648)})
V06 = dict(borde=(97, 1300, 88, 1340), lamina='lamina_apertura.webp', rec=(1040, 480, 1500, 930), k=3, origen=(1040, 480), abre=None, pts={
    'm_di': (90, 740), 'm_dd': (937, 955), 'm_td': (1232, 738), 'm_ti': (372, 580), 'gema': (518, 947),
    'taco_i': (297, 1085), 'taco_d': (775, 1210), 'patin_i': (100, 1075), 'patin_d': (1003, 1242),
    't_si': (264, 138), 't_sd': (1222, 222), 't_bi': (325, 552), 't_bd': (1238, 712), 'bis_i': (490, 565), 'bis_d': (1027, 660)})


# ------------------------------------------------------------------------------------------------ ajuste de cámara
def base_cam(az, el):
    d = np.array([math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)])     # del objeto a la cámara
    r = np.cross(-d, [0, 0, 1.0])
    r /= np.linalg.norm(r)
    u = np.cross(r, -d)
    return d, r, u


def proyecta(par, pts):
    az, el, inv, s, cx, cy = par[:6]                  # s = píxeles por unidad en el objetivo; inv = 1/distancia
    inv = float(np.clip(inv, 0.04, 0.6))
    d, r, u = base_cam(az, el)
    q = pts - np.array([0, 0, 0.3])
    w = 1.0 - (q @ d) * inv
    return np.stack([cx + s * (q @ r) / w, cy - s * (q @ u) / w], 1)


VERTS = {}


def gira(q, grados):
    a = math.radians(-grados)
    y, z = q[:, 1] - BISAGRA[1], q[:, 2] - BISAGRA[2]
    return np.stack([q[:, 0], BISAGRA[1] + y * math.cos(a) - z * math.sin(a), BISAGRA[2] + y * math.sin(a) + z * math.cos(a)], 1)


def recoge():
    """Vértices del modelo en cerrado (y el pestillo en sus dos poses), para ajustar también el contorno."""
    def mundo():
        bpy.context.view_layer.update()
        return {n: np.array([bpy.data.objects[n].matrix_world @ v.co for v in bpy.data.objects[n].data.vertices])
                for n in ('cofre_cuerpo', 'cofre_tapa', 'cofre_pestillo')}
    for pest in ('caido', True, False):
        pose(0.0, pest)
        m = mundo()
        VERTS[('pest', pest)] = m.pop('cofre_pestillo')
        VERTS.update(m)


def ajusta(v, abre_fijo=None):
    nombres = list(v['pts'])
    ox, oy = v['origen']
    rx, ry = v['rec'][:2]
    obj = np.array([[ox + v['pts'][n][0] / v['k'] - rx, oy + v['pts'][n][1] / v['k'] - ry] for n in nombres])
    libre = v['abre'] is None and abre_fijo is None

    def puntos(th):
        out = []
        for n in nombres:
            if n in TAPA_PTS:
                out.append(gira_tapa(TAPA_PTS[n], th))
            else:
                out.append(CERRADO_PTS.get(n) or MARCO_PTS[n])
        return np.array(out, float)

    bx = v['borde']
    meta = np.array([ox + bx[0] / v['k'] - rx, ox + bx[1] / v['k'] - rx, oy + bx[2] / v['k'] - ry, oy + bx[3] / v['k'] - ry])

    def contorno(par, th):
        pest = 'caido' if th > 60.0 else th > 1.0
        q = np.concatenate([VERTS['cofre_cuerpo'], gira(VERTS['cofre_tapa'], th), gira(VERTS[('pest', pest)], th)])
        s = proyecta(par, q)
        return np.array([s[:, 0].min(), s[:, 0].max(), s[:, 1].min(), s[:, 1].max()])

    def res(par):
        th = par[6] if libre else (abre_fijo if abre_fijo is not None else v['abre'])
        e = (proyecta(par, puntos(th)) - obj).ravel()
        e = np.where(np.abs(e) > 8, np.sign(e) * np.sqrt(np.maximum(16 * np.abs(e) - 64, 0)), e)     # que un punto mal tomado no mande
        return np.concatenate([e, (contorno(par, th) - meta) * 1.6, [(par[2] - 0.22) * 90.0]])                                   # la perspectiva de la lámina es suave

    w, h = v['rec'][2] - rx, v['rec'][3] - ry
    par = np.array([0.5, 0.5, 0.22, w * 0.75, w / 2, h / 2] + ([80.0] if libre else []), float)
    lam = 1.0
    for _ in range(120):
        e = res(par)
        J = np.zeros((len(e), len(par)))
        for i in range(len(par)):
            h_ = 1e-5 * max(1.0, abs(par[i]))
            q = par.copy()
            q[i] += h_
            J[:, i] = (res(q) - e) / h_
        A = J.T @ J
        paso = np.linalg.solve(A + lam * np.diag(np.diag(A) + 1e-9), -J.T @ e)
        if np.sum(res(par + paso) ** 2) < np.sum(e ** 2):
            par, lam = par + paso, lam * 0.5
        else:
            lam *= 4.0
    th = par[6] if libre else (abre_fijo if abre_fijo is not None else v['abre'])
    dif = proyecta(par, puntos(th)) - obj
    print('   ' + ' '.join('%s(%+.0f,%+.0f)' % (n, d[0], d[1]) for n, d in zip(nombres, dif)))
    err = np.linalg.norm(proyecta(par, puntos(th)) - obj, axis=1)
    print('AJUSTE %s: az %.1f el %.1f dist %.2f px/u %.0f tapa %.1f | error medio %.1f px, peor %s %.1f'
          % (v['lamina'][7:-5], math.degrees(par[0]), math.degrees(par[1]), 1 / par[2], par[3], th, err.mean(), nombres[int(err.argmax())], err.max()), flush=True)
    return par, th


# ------------------------------------------------------------------------------------------------ escena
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
    for o in bpy.data.objects:
        o.animation_data_clear()
    w = bpy.data.worlds.new('w')
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (1.0, 0.96, 0.93, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = 0.84
    esc.world = w
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, -0.001))
    bpy.context.object.is_shadow_catcher = True
    l = bpy.data.lights.new('sol', 'SUN')
    l.energy, l.color, l.angle = 1.9, (1.0, 0.94, 0.85), 1.4
    o = bpy.data.objects.new('sol', l)
    o.rotation_euler = Vector((0.35, 0.55, -0.75)).to_track_quat('-Z', 'Y').to_euler()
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


def pose(abre, pest):
    t, p = bpy.data.objects['cofre_tapa'], bpy.data.objects['cofre_pestillo']
    t.rotation_mode = p.rotation_mode = 'XYZ'
    t.rotation_euler = (math.radians(-abre), 0, 0)
    a = PEST_CAIDO if pest == 'caido' else PEST_ARRIBA if pest else PEST_CERRADO
    p.location = Vector(a['pos']) - t.location
    p.rotation_euler = (math.radians(a['giro']), 0, 0)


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


def render(esc, w, h, nombre):
    esc.render.resolution_x, esc.render.resolution_y = w, h
    ruta = os.path.join(SALIDA, 'r_%s.png' % nombre)
    esc.render.filepath = ruta
    bpy.ops.render.render(write_still=True)
    a = lee(ruta)
    al = a[..., 3:4]
    sombra = (a[..., :3].max(axis=2, keepdims=True) < 0.02) & (al < 0.97)
    al = np.where(sombra, al * 0.6, al)
    return a[..., :3] * al + FONDO * (1 - al)


def luz_de(cam):
    """El sol sigue a la cámara (arriba, delante y algo a la izquierda), como en el dibujo."""
    m = cam.rotation_euler.to_matrix()
    hacia = m @ Vector((-0.40, 0.62, 0.68))
    bpy.data.objects['sol'].rotation_euler = (-hacia).to_track_quat('-Z', 'Y').to_euler()


def cam_persp(cam, par, w, h):
    az, el, inv, s, cx, cy = par[:6]
    d, r, u = base_cam(az, el)
    dist = 1.0 / float(np.clip(inv, 0.04, 0.6))
    obj = Vector((0, 0, 0.3))
    cam.data.type = 'PERSP'
    cam.data.sensor_fit = 'HORIZONTAL'
    cam.data.sensor_width = 36
    cam.data.lens = s * dist * 36 / w
    cam.location = obj + Vector(d) * dist
    cam.rotation_euler = Matrix((r, u, d)).transposed().to_euler()
    luz_de(cam)
    m = max(w, h)
    cam.data.shift_x = (w / 2 - cx) / m
    cam.data.shift_y = (cy - h / 2) / m


def cam_orto(cam, desde, arriba, ref, px, py, escala, w, h):
    d = Vector(desde).normalized()
    r = (-d).cross(Vector(arriba)).normalized()
    u = r.cross(-d)
    cam.data.type = 'ORTHO'
    cam.data.sensor_fit = 'HORIZONTAL'
    cam.data.ortho_scale = w / escala
    cam.location = Vector(ref) + d * 8
    cam.rotation_euler = Matrix((r, u, d)).transposed().to_euler()
    luz_de(cam)
    m = max(w, h)
    cam.data.shift_x = (w / 2 - px) / m
    cam.data.shift_y = (py - h / 2) / m


def recorte(v):
    x0, y0, x1, y1 = v['rec']
    return lee(os.path.join(CONCEPTOS, v['lamina']))[y0:y1, x0:x1, :3]


def pareja(a, b):
    sep = np.full((a.shape[0], 8, 3), 0.25, np.float32)
    return np.concatenate([a, sep, b], 1)


def apila(filas):
    W = max(f.shape[1] for f in filas)
    out = []
    for f in filas:
        rel = np.ones((f.shape[0], W - f.shape[1], 3), np.float32) * FONDO
        out.append(np.concatenate([f, rel], 1))
        out.append(np.full((8, W, 3), 0.25, np.float32))
    return np.concatenate(out[:-1], 0)


def detalle(esc, cam, base, par, dxy, th, pest, rect, k, nombre):
    """Ampliación ×k de una zona de la lámina (`rect`, en sus píxeles) junto a la misma zona del render."""
    x0, y0, x1, y1 = base['rec']
    w, h = x1 - x0, y1 - y0
    pose(th, pest)
    cam_persp(cam, par, w, h)
    rx0, ry0 = rect[0] - x0 - dxy[0], rect[1] - y0 - dxy[1]
    rx1, ry1 = rect[2] - x0 - dxy[0], rect[3] - y0 - dxy[1]
    r = esc.render
    r.use_border = r.use_crop_to_border = True
    r.border_min_x, r.border_max_x = rx0 / w, rx1 / w
    r.border_min_y, r.border_max_y = 1 - ry1 / h, 1 - ry0 / h
    b = render(esc, w * k, h * k, nombre)
    r.use_border = r.use_crop_to_border = False
    a = recorte(dict(lamina=base['lamina'], rec=rect)).repeat(k, 0).repeat(k, 1)
    alto = min(a.shape[0], b.shape[0])
    f = pareja(a[:alto], b[:alto])
    guarda(f, os.path.join(SALIDA, 'det_%s.png' % nombre))
    return f


def main():
    os.makedirs(SALIDA, exist_ok=True)
    esc, cam = escena()
    recoge()
    if 'vistas' in QUE:
        filas = []
        for nom, v, pest in (('tres_cuartos', ISO, False), ('abierta', ABIERTA, 'caido')):
            par, th = ajusta(v)
            x0, y0, x1, y1 = v['rec']
            pose(ANGULO_ABIERTA if nom == 'abierta' else th, pest)
            cam_persp(cam, par, x1 - x0, y1 - y0)
            f = pareja(recorte(v), render(esc, x1 - x0, y1 - y0, nom))
            guarda(f, os.path.join(SALIDA, 'par_%s.png' % nom))
            filas.append(f)
        pose(0.0, False)
        rectas = [
            # nombre, recorte, hacia la cámara, arriba, punto de referencia, su píxel en la lámina, píxeles por unidad
            ('frontal', (50, 650, 540, 960), (0, -1, 0), (0, 0, 1), (0, 0, 0), (295.7, 946.3), 461.0),
            ('lateral', (580, 650, 870, 960), (1, 0, 0), (0, 0, 1), (0, 0, 0), (724.0, 946.6), 474.0),
            ('superior', (940, 650, 1460, 950), (0, -math.sin(math.radians(10)), math.cos(math.radians(10))), (0, 1, 0), (0, 0, 0.573), (1200.4, 783.6), 494.0),
        ]
        cortas = []
        for nom, rec, desde, arriba, ref, (px, py), s in rectas:
            x0, y0, x1, y1 = rec
            for o in bpy.data.objects:
                if o.is_shadow_catcher:
                    o.hide_render = nom == 'superior'
            cam_orto(cam, desde, arriba, ref, px - x0, py - y0, s, x1 - x0, y1 - y0)
            f = pareja(recorte(dict(lamina='lamina_vistas.webp', rec=rec)), render(esc, x1 - x0, y1 - y0, nom))
            guarda(f, os.path.join(SALIDA, 'par_%s.png' % nom))
            cortas.append(f)
        for o in bpy.data.objects:
            if o.is_shadow_catcher:
                o.hide_render = False
        guarda(apila(filas + cortas), os.path.join(SALIDA, 'hoja_vistas.png'))
    if 'apertura' in QUE:
        c01, _ = ajusta(V01)
        c06, th06 = ajusta(V06)
        # nombre, cámara, desplazamiento del recorte respecto al de su cámara, ángulo de la tapa, pestillo levantado
        vin = [('01', V01, c01, (0, 0), 0.0, False), ('02', V01, c01, (501, 0), 0.0, True), ('03', V01, c01, (1001, -4), 8.0, True),
               ('04', V06, c06, (-993, -1), 28.0, True), ('05', V06, c06, (-520, 3), ANGULO_ABIERTA, 'caido'), ('06', V06, c06, (0, 0), ANGULO_ABIERTA, 'caido')]
        filas = []
        for nom, base, par, (dx, dy), th, pest in vin:
            x0, y0, x1, y1 = base['rec']
            v = dict(lamina='lamina_apertura.webp', rec=(x0 + dx, y0 + dy, x1 + dx, y1 + dy))
            pose(th, pest)
            cam_persp(cam, par, x1 - x0, y1 - y0)
            f = pareja(recorte(v), render(esc, x1 - x0, y1 - y0, nom))
            guarda(f, os.path.join(SALIDA, 'par_%s.png' % nom))
            filas.append(f)
        dobles = []
        for i in range(0, 6, 2):
            a, b = filas[i], filas[i + 1]
            h = max(a.shape[0], b.shape[0])
            a, b = (np.concatenate([q, np.ones((h - q.shape[0], q.shape[1], 3), np.float32) * FONDO], 0) for q in (a, b))
            dobles.append(np.concatenate([a, np.full((h, 24, 3), 0.1, np.float32), b], 1))
        guarda(apila(dobles), os.path.join(SALIDA, 'hoja_apertura.png'))
    if 'detalles' in QUE:
        iso, _ = ajusta(ISO)
        c01, _ = ajusta(V01)
        c06, _ = ajusta(V06)
        det = [detalle(esc, cam, V01, c01, (0, 0), 0.0, False, (170, 165, 270, 285), 6, 'cierre01'),
               detalle(esc, cam, V01, c01, (501, 0), 0.0, True, (660, 150, 760, 270), 6, 'cierre02'),
               detalle(esc, cam, V06, c06, (-520, 3), ANGULO_ABIERTA, 'caido', (720, 480, 850, 570), 6, 'cierre05'),
               detalle(esc, cam, ISO, iso, (0, 0), 0.0, False, (150, 150, 270, 270), 6, 'remache')]
        guarda(apila(det), os.path.join(SALIDA, 'detalles.png'))
    print('HOJAS en', SALIDA)


main()
