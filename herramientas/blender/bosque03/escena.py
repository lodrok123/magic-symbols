# Monta cada lámina con las piezas y la fotografía, para compararla con el dibujo.
#   blender --background --factory-startup --python escena.py -- <carpeta glb> <salida.jpg> aserradero|calzo|carboneiros|caldera|cocinas|pasarela [jugadora.glb]
import bpy, math, os, sys, random
from mathutils import Vector, Matrix, noise
G, SAL, CUAL = sys.argv[sys.argv.index("--") + 1:][:3]
JUG = sys.argv[-1] if sys.argv[-1].endswith(".glb") else ""
bpy.ops.wm.read_factory_settings(use_empty=True)
esc = bpy.context.scene
pr = bpy.context.preferences.addons['cycles'].preferences
try:
    pr.compute_device_type = 'CUDA'; pr.get_devices()
    for d in pr.devices: d.use = d.type == 'CUDA'
    esc.cycles.device = 'GPU'
except Exception: pass
FAROLES = {'as_farol_poste': [(0, -0.54, 1.62)], 'as_cobertizo': [(-1.9, -1.62, 2.1), (1.9, -1.62, 2.1)], 'as_caseta': [(-1.28, -1.6, 1.6), (1.28, -1.6, 1.6)],
           'as_balanza_marco': [(-2.36, 0.62, 2.0), (2.36, 0.62, 2.0)], 'ca_pilar': [(0, -0.80, 1.55)], 'cb_farol_horca': [(0.86, -0.1, 1.9)], 'cb_caseta': [(-1.78, -1.7, 1.6)]}


def mat(c, r=0.9):
    m = bpy.data.materials.new('m'); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r
    return m


def pon(n, x, y, z=0.0, giro=0.0, esc_=1.0, nodos=None):
    antes = set(bpy.data.objects)
    ruta = n if n.endswith('.glb') else os.path.join(G, n + '.glb')
    if not os.path.exists(ruta):
        print('FALTA', n); return
    bpy.ops.import_scene.gltf(filepath=ruta)
    nue = [o for o in bpy.data.objects if o not in antes]
    e = bpy.data.objects.new('e', None); esc.collection.objects.link(e)
    for o in nue:
        for k, r in (nodos or {}).items():
            if o.name.split('.')[0] == k:
                o.rotation_mode = 'XYZ'; o.rotation_euler = [math.radians(v) for v in r[:3]]
                if len(r) > 3: o.location += Vector(r[3:])
        if o.parent is None: o.parent = e
    if n == JUG:
        bpy.context.view_layer.update()
        zz = [(o.matrix_world @ Vector(q)).z for o in nue if o.type == 'MESH' for q in o.bound_box]; print('JUGADORA alto', max(zz) - min(zz)); esc_ = 1.55 / (max(zz) - min(zz))
    e.location = (x, y, z); e.rotation_euler = (0, 0, math.radians(giro)); e.scale = (esc_,) * 3
    for q in FAROLES.get(n, ()):
        l = bpy.data.lights.new('f', 'POINT'); l.energy = 110; l.color = (1.0, 0.52, 0.18); l.shadow_soft_size = 0.12
        o = bpy.data.objects.new('f', l); o.location = e.matrix_basis @ Vector(q) if False else Vector((x, y, z)) + Matrix.Rotation(math.radians(giro), 3, 'Z') @ Vector(q); esc.collection.objects.link(o)


def caja(tam, pos, m):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos); o = bpy.context.object; o.scale = tam; o.data.materials.append(m); return o


TIE, HIE, NEG = mat((0.060, 0.040, 0.026), 0.75), mat((0.030, 0.060, 0.022)), mat((0.012, 0.03, 0.026))
bpy.ops.mesh.primitive_grid_add(x_subdivisions=160, y_subdivisions=160, size=60, location=(0, 0, 0))
o = bpy.context.object
for v in o.data.vertices: v.co.z += noise.noise(v.co * 0.7) * 0.05 - 0.03
o.data.materials.append(TIE)
cam_p, mira, lente = (0, -14.5, 7.6), (0, 3.2, 1.3), 30
if CUAL == 'aserradero':
    caja((13, 7, 1.03), (6.2, 8.1, 0.515), TIE)
    for i in range(5): pon('ca_sillares' if i % 3 else 'as_sillar_triskel', 3.4 + 2.3 * i, 4.7, 0.05 if i % 3 else 0.12)
    pon('as_rampa_tablas', 0, 0); pon('as_cobertizo', -5.6, 3.6); pon('as_noria', -9.6, 3.0, 0, 0); pon('as_caseta', -9.4, 8.2, 1.0)
    pon('as_balanza_marco', 5.4, 6.6, 1.035)
    pon('as_balanza_plato', 4.25, 6.6, 1.035 + 0.56); pon('as_balanza_plato', 6.55, 6.6, 1.035 + 0.06)
    pon('as_balanza_cruz', 5.4, 7.62, 3.235, 0, 1, None); pon('as_balanza_fiel', 5.4, 7.58, 1.335)
    pon('as_carro_ligero', 6.55, 6.6, 1.10, -90); pon('as_carro_ligero', -1.6, -2.6, 0, -90)
    pon('as_barro', 4.9, -1.4, 0, -78); pon('as_carro_cargado', 4.9, -1.4, -0.06, -78)
    pon('as_tocon', 8.9, -1.6, 0, 20); pon('as_farol_poste', 2.9, 5.2, 1.03)
    if JUG: pon(JUG, -3.1, -2.6, 0, 90)
elif CUAL == 'calzo':
    caja((4, 2.6, 1.0), (-7.6, 1.6, 0.52), HIE)          # la rampa cae hacia el este, de costado a la cámara
    pon('ca_rampa_losas', -1.0, 1.6, 0.05, 90); pon('ca_bola', -5.6, 1.6, 2.0); pon('ca_cuna', -4.0, 1.6, 0.78, 90); pon('ca_tejadillo', -3.95, 1.6, 0.70, 90)
    pon('ca_placa', 0.3, 1.6, 0.12, 90); pon('ca_tope', 1.75, 1.6, 0.02, 90)
    pon('ca_pilar', 1.9, 5.2); pon('ca_pilar', 4.8, 5.2); pon('ca_reja', 3.35, 5.2); pon('ca_grua', 6.1, 5.6)
    for i, x in enumerate((-8, -5.6, -1.0)): pon('ca_sillares', x, 7.6, 0.0, i * 9 - 8)
    pon('as_tocon', 7.4, -1.0, 0, 40)
    if JUG: pon(JUG, -5.4, -1.6, 0, 120)
elif CUAL in ('caldera', 'cocinas', 'pasarela'):          # Gondemunde: sala de 7x7 casillas; muros de bulto, solo para comparar
    MUR, SUE = mat((0.20, 0.18, 0.15)), mat((0.13, 0.115, 0.09))
    bpy.data.objects.remove(o)
    U = 2.3; H = 1.7
    def cel(cx, cy): return ((cx - 4) * U, (8 - cy) * U)          # casilla (columna, fila) de la plantilla
    for cx in range(1, 8):
        for cy in range(1, 9):
            if (cy == 8 and cx != 4) or (CUAL == 'pasarela' and cy in (3, 4, 5)): continue
            x, y = cel(cx, cy); caja((U * 0.99, U * 0.99, 0.3), (x, y, -0.15), SUE)
    for lado in (-1, 1):
        caja((0.7, U * 8, H), (lado * U * 3.85, U * 4, H / 2), MUR)
        caja((U * 3.3, 0.7, 1.0), (lado * U * 2.2, 0.75, 0.5), MUR)
        caja((U * 3.2, 0.7, H), (lado * U * 2.2, U * 7.85, H / 2), MUR)
    if CUAL == 'caldera':
        x, y = cel(2, 3); pon('go_caldera', x, y); pon('go_cano', x, y)
        x, y = cel(4, 3); pon('go_rueda_soporte', x, y); pon('go_rueda', x, y, 1.30)
        for i in range(7): pon('go_cadena', x + 1.45 + i, y, 1.30)
    elif CUAL == 'cocinas':
        import random as R
        R.seed(4)
        for cx in range(1, 8):
            for cy in (3, 4, 5):
                x, y = cel(cx, cy); pon('go_brasas_' + R.choice('ab'), x, y, 0, R.choice((0, 90, 180, 270)))
                l = bpy.data.lights.new('b', 'POINT'); l.energy = 26; l.color = (1, 0.25, 0.05); l.shadow_soft_size = 0.6; q = bpy.data.objects.new('b', l); q.location = (x, y, 0.7); esc.collection.objects.link(q)
        x, y = cel(1, 2); pon('go_perol', x + 0.1, y + 0.1); pon('go_perol', x - 0.2, y + 1.4, 0, 40, 0.75)
        x, y = cel(7, 2); pon('go_horno_roto', x + 0.75, y + 0.2, 0, -90)
        pon('go_cajon_lena', x + 0.2, cel(7, 6)[1], 0, 80); pon('go_colgador_peroles', x + 0.78, cel(7, 4)[1], 0, -90); pon('go_colgador_peroles', cel(1, 5)[0] - 0.78, cel(1, 5)[1], 0, 90)
    else:
        for cy in (3, 4, 5): pon('go_tabla_pasarela', *cel(4, cy))
        x, y = cel(4, 2); pon('go_raices_seca', x, y - U / 2)
        for lado in (-1, 1): caja((0.6, 0.6, 2.6), (lado * 1.3, U * 7.55, 1.3), MUR)
        caja((3.4, 0.6, 0.5), (0, U * 7.55, 2.75), MUR)
    if JUG: pon(JUG, 0, 1.9, 0, 180)
    cam_p, mira = (0, -9.5, 13.5), (0, 8.2, 0)
else:
    for s in (-1, 1):
        caja((5, 3.6, 1.0), (s * 9.35, 1.6, 0.5), HIE)
        pon('cb_rampa_tablas', s * 2.35, 1.6, 0.06, -s * 90)
        pon('cb_plataforma', s * 1.18, 1.6, 0.16)
        pon('cb_farol_horca', s * 8.6, 2.5, 1.0, 0 if s < 0 else 180)
        pon('cb_freno', s * 7.5, 0.75, 1.0, s * 90)
        pon('as_tocon', s * 6.2, -2.6, 0, 30 * s)
    pon('cb_trineo_dos', -7.7, 1.6, 1.05, -90); pon('cb_trineo_uno', 7.6, 1.6, 1.05, 90)
    pon('cb_tope_dial', 0, 1.6, 0.12); pon('cb_caseta', 0.4, 8.4); pon('cb_contrapeso', 3.4, 8.0)
    pon('cb_reja_hoja', -0.54, 7.55); pon('cb_reja_hoja', 1.34, 7.55, 0, 180)
    pon('cb_carbonera', -5.0, 9.4); pon('cb_carbonera_rota', 7.2, 8.2); pon('cb_lenera', -9.2, 8.4)
    pon('cb_cesto', -3.4, 6.4); pon('cb_cesto', -2.7, 6.2); pon('cb_cesto', 5.0, 6.4); pon('cb_rastrillo', -2.0, 7.0); pon('cb_rastrillo', 8.9, 6.3, 0, 180)
    if JUG: pon(JUG, 0, -2.6, 0, 180)
    cam_p, mira = (0, -14.0, 7.4), (0, 3.6, 0.9)
w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0.035, 0.15, 0.17, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.9; esc.world = w
for r, f, c in (((42, -14, 30), 2.0, (0.72, 0.88, 0.92)), ((50, 0, 160), 0.8, (0.35, 0.75, 0.8))):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = f; l.color = c; l.angle = 0.2; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(a) for a in r]; esc.collection.objects.link(o)
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); esc.collection.objects.link(c); esc.camera = c; c.data.lens = lente
c.location = cam_p; c.rotation_euler = (Vector(mira) - Vector(cam_p)).to_track_quat('-Z', 'Y').to_euler()
esc.render.engine = 'CYCLES'; esc.cycles.samples = 48; esc.cycles.use_denoising = True; esc.view_settings.view_transform = 'Standard'; esc.view_settings.exposure = 0.35
esc.render.resolution_x, esc.render.resolution_y = 1500, 720; esc.render.image_settings.file_format = 'JPEG'; esc.render.filepath = SAL
bpy.ops.render.render(write_still=True)