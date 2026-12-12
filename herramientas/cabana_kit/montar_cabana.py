import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix
args = sys.argv[sys.argv.index('--') + 1:]
out = args[0]
PITCH = math.radians(float(args[1])) if len(args) > 1 else math.radians(33)
bpy.ops.wm.open_mainfile(filepath=os.path.join(out, 'piezas.blend'))
D = bpy.data.objects

def cos(o):
    return np.array([v.co[:] for v in o.data.vertices])

def recentrar(o, modo='base'):
    c = cos(o); mn, mx = c.min(0), c.max(0)
    if modo == 'base':
        off = Vector(((mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2, mn[2]))
    else:  # 'cumbre': x centro, y máx, z máx
        off = Vector(((mn[0] + mx[0]) / 2, mx[1], mx[2]))
    o.data.transform(Matrix.Translation(-off))

def alinear(o, largo_en):
    """Gira la malla en planta al rectángulo de área mínima; el lado largo queda en `largo_en` ('x' o 'y')."""
    c = cos(o)[:, :2]
    mejor = None
    for g in np.arange(0, 90, 0.5):
        a = math.radians(g); R = np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])
        r = c @ R.T; s = r.max(0) - r.min(0)
        if mejor is None or s[0] * s[1] < mejor[0]:
            mejor = (s[0] * s[1], g, s)
    g, s = mejor[1], mejor[2]
    if (s[0] >= s[1]) != (largo_en == 'x'):
        g += 90
    o.data.transform(Matrix.Rotation(math.radians(g), 4, 'Z'))
    recentrar(o)
    return g

for n, eje in (('casa_tejado_tramo', 'y'), ('casa_cumbrera', 'x'), ('casa_chimenea', 'x'), ('casa_esquinal', 'x')):
    g = alinear(D[n], eje)
    c = cos(D[n]); s = c.max(0) - c.min(0)
    print('@@ alineado %s giro %.1f tam %.3f %.3f %.3f' % (n, g, s[0], s[1], s[2]))

# tejado: que suba hacia +Y, a la pendiente pedida, origen en la cumbre
t = D['casa_tejado_tramo']
c = cos(t); m = np.polyfit(c[:, 1], c[:, 2], 1)[0]
if m < 0:
    t.data.transform(Matrix.Rotation(math.pi, 4, 'Z')); c = cos(t); m = np.polyfit(c[:, 1], c[:, 2], 1)[0]
# pendiente de la cara de arriba: ajuste solo con los vértices altos de cada franja
phi = math.atan(m)
t.data.transform(Matrix.Rotation(PITCH - phi, 4, 'X'))
c = cos(t)
L_h = c[:, 1].max() - c[:, 1].min()       # largo en horizontal
W_t = c[:, 0].max() - c[:, 0].min()
recentrar(t, 'cumbre')
print('@@ tejado pendiente original %.1f, largo horizontal %.3f, ancho %.3f' % (math.degrees(phi), L_h, W_t))

col = bpy.context.scene.collection
casa = []
DISPOSICION = []          # lo que se lleva a Godot: [pieza, x, y, z (Blender, z arriba), giro en grados, ¿es de la casa?]
ESCALAS = {}              # escala uniforme de cada pieza (se hornea en la malla al exportar)
def pon(nombre, loc, rz=0.0, s=1.0, grupo=True):
    DISPOSICION.append([nombre, loc[0], loc[1], loc[2], rz, grupo]); ESCALAS[nombre] = s
    o = D[nombre].copy(); col.objects.link(o)
    o.rotation_mode = 'XYZ'
    o.location = loc; o.rotation_euler = (0, 0, math.radians(rz)); o.scale = (s, s, s)
    if grupo: casa.append(o)
    return o

U = 2.3
sw = U / 0.291
T = 0.104 * sw; H = 0.265 * sw
yf = U / 2 + T / 2            # centro de los muros de frente y fondo
xl = 1.5 * U + T / 2          # centro de los muros laterales
pon('casa_muro_puerta', (-U, -yf, 0), 0, sw)
pon('casa_muro_ventana', (0, -yf, 0), 0, sw)
pon('casa_muro_recto', (U, -yf, 0), 0, sw)
for i in (-1, 0, 1):
    pon('casa_muro_recto', (i * U, yf, 0), 180, sw)
pon('casa_muro_recto', (xl, 0, 0), 90, sw)
pon('casa_muro_recto', (-xl, 0, 0), -90, sw)
for sx in (-1, 1):
    for sy in (-1, 1):
        pon('casa_esquinal', (sx * xl, sy * yf, 0), 0 if sy < 0 else 180, sw)
fondo = 2 * yf + T                                    # fondo exterior
sg = fondo / 0.418
pon('casa_hastial', (xl, 0, H - 0.06), 90, sg)
pon('casa_hastial', (-xl, 0, H - 0.06), -90, sg)
z_apice = H - 0.06 + 0.160 * sg
alero = 0.45
st = (fondo / 2 + alero) / L_h
z_cumbre = z_apice + 0.12
largo = 2 * (xl + T / 2) + 0.5
wp = W_t * st
n = math.ceil(largo / (wp * 0.70))        # los tramos vienen más estrechos por arriba: se solapan
for i in range(n):
    x = -largo / 2 + wp / 2 + i * (largo - wp) / (n - 1)
    pon('casa_tejado_tramo', (x, 0.05, z_cumbre), 0, st)
    pon('casa_tejado_tramo', (x, -0.05, z_cumbre), 180, st)
cu = cos(D['casa_cumbrera']); lc = cu[:, 0].max() - cu[:, 0].min(); ac = cu[:, 1].max() - cu[:, 1].min(); hc = cu[:, 2].max()
sc_ = 1.0 / ac
nc = math.ceil(largo / (lc * sc_))
for i in range(nc):
    x = -largo / 2 + lc * sc_ / 2 + i * (largo - lc * sc_) / max(nc - 1, 1)
    pon('casa_cumbrera', (x, 0, z_cumbre - hc * sc_ * 0.55), 0, sc_)
pon('casa_chimenea', (2.7, 0.75, z_cumbre - 0.75 * math.tan(PITCH) - 0.55), 0, 6.0)
sp = 8.0
pon('casa_porche', (-U, -yf - T / 2 - 0.256 * sp / 2 + 0.25, 0), 0, sp)
print('@@ casa: frente %.2f u, fondo %.2f u, muro %.2f alto %.2f grueso, cumbre a %.2f, %d tramos por faldón de %.2f, %d cumbreras' % (2 * (xl + T / 2), fondo, H, T, z_cumbre, n, wp, nc))
# relleno oscuro por dentro: tapa la rendija entre módulos (los cantos vienen redondeados)
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, (H - 0.1) / 2))
rell = bpy.context.object; rell.name = 'casa_relleno'
rell.scale = (3 * U + T * 0.9, U + T * 0.9, H - 0.1)
mo = bpy.data.materials.new('relleno'); mo.diffuse_color = (0.10, 0.09, 0.08, 1); rell.data.materials.append(mo)
# el resto, al lado
pon('lenera_pizarra', (xl + T / 2 + 0.209 * 8.8 / 2 + 0.05, -0.3, 0), 90, 8.8, False)
pon('cancela_madera', (-7.5, -3.0, 0), 0, 7.0, False)
pon('castano_trasmocho', (9.5, 2.5, 0), 0, 20.0, False)
# --- a Godot: cada pieza en su .gltf, a escala de juego, con las texturas de su hoja compartidas; y la disposición en JSON
if len(args) > 2:
    import json
    dg = args[2]; os.makedirs(dg, exist_ok=True)
    medidas = {}
    # las imágenes de las cuatro hojas se llaman igual (Image_0…): nombre propio por hoja para que no se pisen al exportar
    HOJA = {'casa_muro': 'muros', 'casa_esquinal': 'ruinas', 'casa_hastial': 'ruinas', 'casa_tejado': 'ruinas',
            'casa_cumbrera': 'remates', 'casa_chimenea': 'remates', 'casa_porche': 'remates'}
    for nombre in ESCALAS:
        hoja = next((v for k, v in HOJA.items() if nombre.startswith(k)), 'entorno')
        for mat in D[nombre].data.materials:
            for nd in mat.node_tree.nodes:
                if nd.type == 'TEX_IMAGE' and nd.image and not nd.image.name.startswith('cg_'):
                    nd.image.name = 'cg_%s_%s' % (hoja, nd.image.name.split('.')[0].replace('Image_', ''))
    for nombre, esc in ESCALAS.items():
        dup = D[nombre].copy(); dup.data = D[nombre].data.copy(); col.objects.link(dup)
        dup.data.transform(Matrix.Scale(esc, 4)); dup.data.update()
        c = cos(dup); medidas[nombre] = [float(v) for v in list(c.min(0)) + list(c.max(0))]
        bpy.ops.object.select_all(action='DESELECT'); dup.select_set(True); bpy.context.view_layer.objects.active = dup
        bpy.ops.export_scene.gltf(filepath=os.path.join(dg, nombre + '.gltf'), use_selection=True, export_format='GLTF_SEPARATE', export_yup=True, export_apply=True)
        bpy.data.objects.remove(dup)
        print('@@ exportado', nombre, 'escala %.2f' % esc)
    json.dump({'disposicion': DISPOSICION, 'medidas': medidas, 'relleno': [3 * U + T * 0.9, U + T * 0.9, H - 0.1],
               'casa': {'frente': 2 * (xl + T / 2), 'fondo': fondo, 'alto_muro': H, 'cumbre': z_cumbre, 'U': U, 'T': T, 'yf': yf}},
              open(os.path.join(dg, 'disposicion.json'), 'w', encoding='utf-8'), indent=1)
for o in list(D):
    if o.name in ('casa_muro_recto', 'casa_muro_puerta', 'casa_muro_ventana', 'casa_esquinal', 'casa_hastial', 'casa_tejado_tramo', 'casa_cumbrera', 'casa_chimenea', 'casa_porche', 'lenera_pizarra', 'cancela_madera', 'castano_trasmocho'):
        o.hide_render = True; o.hide_viewport = True
# jugadora de referencia (1 u) y suelo
bpy.ops.mesh.primitive_cylinder_add(radius=0.2, depth=1.0, location=(-0.6, -4.2, 0.5))
ref = bpy.context.object
mr = bpy.data.materials.new('ref'); mr.diffuse_color = (0.9, 0.15, 0.1, 1); ref.data.materials.append(mr)
bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
su = bpy.context.object
ms = bpy.data.materials.new('suelo'); ms.diffuse_color = (0.33, 0.42, 0.2, 1); su.data.materials.append(ms)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out, 'cabana_montada.blend'))

sc = bpy.context.scene
sc.render.engine = 'BLENDER_WORKBENCH'
sh = sc.display.shading
sh.light = 'STUDIO'; sh.color_type = 'TEXTURE'; sh.show_shadows = True; sh.shadow_intensity = 0.35; sh.show_cavity = True
sc.world = bpy.data.worlds.new('w'); sc.world.color = (0.55, 0.65, 0.7)
sc.render.resolution_x = 1600; sc.render.resolution_y = 900
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); col.objects.link(cam); sc.camera = cam
cam.data.lens = 50
VISTAS = {
    'juego': ((0, -16, 16), (0, 0, 1.2)),
    'frente': ((-3, -13, 3.5), (0, 0, 1.8)),
    'esquina': ((11, -10, 6), (0.5, 0, 1.5)),
    'detras': ((-9, 12, 7), (0, 0, 1.5)),
    'conjunto': ((2, -24, 14), (1, 0, 1.5)),
    'junta': ((1.15, -6, 1.6), (1.15, -1.9, 1.2)),
}
for nombre, (pos, mira) in VISTAS.items():
    cam.location = pos
    cam.rotation_euler = (Vector(mira) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(out, 'casa_%s.png' % nombre)
    bpy.ops.render.render(write_still=True)
