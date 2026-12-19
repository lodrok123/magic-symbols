## Torre de vigilancia del puesto del guardabosques (19/12/2026, Pablo: «sobre esa vamos a crear una torre de vigilancia propia del puesto»).
## Se monta con los MISMOS módulos de Meshy que la cabaña (arte/cabana_guardabosques/godot/*.gltf, ya a escala de juego): planta cuadrada
## de un módulo por lado, plantas de muro de piedra apiladas, la de arriba con ventana a los cuatro lados (la de vigilar), y el tejado
## de pizarra de la casa (hastiales, faldones y cumbrera) recortado a un módulo de largo. Nada se deforma: solo giros y traslaciones.
## Uso: python herramientas/cabana_kit/torre_godot.py [plantas]      (por defecto 3) → arte/piezas/torre_guardabosques.tscn
import json, math, os, sys
sys.stdout.reconfigure(encoding='utf-8')
R = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
DG = os.path.join(R, 'arte', 'cabana_guardabosques', 'godot')
d = json.load(open(os.path.join(DG, 'disposicion.json'), encoding='utf-8'))
M = d['medidas']
c = d['casa']

PLANTAS = int(sys.argv[1]) if len(sys.argv) > 1 else 3      # plantas de muro (la de abajo con puerta, la de arriba con ventanas)
PASO = 2.09                                                  # alto de cada planta (los muros miden 2,09-2,10: se tocan sin rendija)
PORCHE = True                                                # el porche de madera de la casa sobre la puerta
MIRADOR = True                                               # la planta de arriba abierta (pilares + baranda); False = muros con ventana
BARANDA = 0.85                                               # escala uniforme de la cancela que hace de baranda (1 = 1,70 u de alto)

U, T = c['U'], c['T']
dd = U / 2 + T / 2                       # centro de los cuatro muros (igual que el fondo de la casa: la casa tiene un módulo de fondo)
fondo = 2 * dd + T                       # ancho exterior = fondo exterior de la casa (por eso valen sus hastiales tal cual)

# --- en coordenadas de Blender (z arriba), como montar_cabana.py; al escribir se pasa a Godot (x, z, -y)
mods = []
def pon(n, x, y, z, giro=0.0, s=1.0):
    mods.append((n, x, y, z, giro, s))

for k in range(PLANTAS):
    z = k * PASO
    for sx in (-1, 1):
        for sy in (-1, 1):
            pon('casa_esquinal', sx * dd, sy * dd, z, 0 if sy < 0 else 180)
    if MIRADOR and k == PLANTAS - 1:
        # la vigía: abierta, con los esquinales de pilares y la cancela de baranda entre ellos (escala uniforme BARANDA)
        for x, y, g in ((0, -dd, 0), (0, dd, 180), (dd, 0, 90), (-dd, 0, -90)):
            pon('cancela_madera', x, y, z, g, BARANDA)
        continue
    frente = 'casa_muro_puerta' if k == 0 else 'casa_muro_ventana'
    pon(frente, 0, -dd, z, 0)
    pon('casa_muro_recto', 0, dd, z, 180)
    pon('casa_muro_recto', dd, 0, z, 90)
    pon('casa_muro_recto', -dd, 0, z, -90)

z_muro = (PLANTAS - 1) * PASO + c['alto_muro']            # arriba del todo de los muros
z_hastial = z_muro - 0.06
pon('casa_hastial', dd, 0, z_hastial, 90)
pon('casa_hastial', -dd, 0, z_hastial, -90)
alto_hastial = M['casa_hastial'][5]
z_cumbre = z_hastial + alto_hastial + 0.12
largo = 2 * (dd + T / 2) + 0.5
wp = M['casa_tejado_tramo'][3] - M['casa_tejado_tramo'][0]
n = math.ceil(largo / (wp * 0.70))
for i in range(n):
    x = -largo / 2 + wp / 2 + i * (largo - wp) / (n - 1)
    pon('casa_tejado_tramo', x, 0.05, z_cumbre, 0)
    pon('casa_tejado_tramo', x, -0.05, z_cumbre, 180)
lc = M['casa_cumbrera'][3] - M['casa_cumbrera'][0]
hc = M['casa_cumbrera'][5]
nc = math.ceil(largo / lc)
for i in range(nc):
    x = -largo / 2 + lc / 2 + i * (largo - lc) / max(nc - 1, 1)
    pon('casa_cumbrera', x, 0, z_cumbre - hc * 0.55, 0)
if PORCHE:
    fondo_porche = M['casa_porche'][4] - M['casa_porche'][1]
    pon('casa_porche', 0, -dd - T / 2 - fondo_porche / 2 + 0.25, 0, 0)

# --- a Godot, con las mismas ayudas que la casa (piezas_godot.py)


def f(v):
    return ('%.4f' % v).rstrip('0').rstrip('.') if abs(v) > 1e-6 else '0'


def xform(x, y, z, giro, e=1.0):
    a = math.radians(giro); co, s = math.cos(a) * e, math.sin(a) * e
    return 'Transform3D(%s, 0, %s, 0, %s, 0, %s, 0, %s, %s, %s, %s)' % (f(co), f(s), f(e), f(-s), f(co), f(x), f(y), f(z))


def caja(x0, x1, y0, y1, z0, z1):
    p = []
    for x in (x0, x1):
        for y in (y0, y1):
            for z in (z0, z1):
                p += [x, y, z]
    return 'PackedVector3Array(%s)' % ', '.join(f(v) for v in p)


pid = 'torre_guardabosques'
g_mods = [(nm, x, z, -y, g, s) for nm, x, y, z, g, s in mods]
usados = sorted({m[0] for m in g_mods})
media = fondo / 2 - 0.12
cajas = [(-media, media, 0, z_cumbre, -media, media)]
interior = U + T * 0.9
alto_relleno = ((PLANTAS - 1) * PASO + 0.02) if MIRADOR else (z_muro - 0.1)    # con mirador, su tapa es el suelo de la vigía
luz_vigia = (0, (PLANTAS - 1) * PASO + 1.5, 0) if MIRADOR else (0, z_muro - PASO + 1.25, dd + T / 2 + 0.45)
l = ['[gd_scene format=3]', '']
for i, nm in enumerate(usados):
    l.append('[ext_resource type="PackedScene" path="res://arte/cabana_guardabosques/godot/%s.gltf" id="m%d"]' % (nm, i))
l += ['', '[sub_resource type="ConvexPolygonShape3D" id="forma_0"]', 'points = ' + caja(*cajas[0]), '',
      '[sub_resource type="StandardMaterial3D" id="mat_relleno"]', 'albedo_color = Color(0.07, 0.06, 0.05, 1)', '',
      '[sub_resource type="BoxMesh" id="caja_relleno"]', 'size = Vector3(%s, %s, %s)' % (f(interior), f(alto_relleno), f(interior)),
      'material = SubResource("mat_relleno")', '',
      '[node name="%s" type="Node3D"]' % pid, 'metadata/id = "%s"' % pid]
meta = {'bloquea': True, 'reactivo': False, 'inflamable': False, 'categoria': 'edificio', 'modular': True,
        'origen': 'Meshy (generado por Pablo, 11/12/2026), kit de la cabaña del guardabosques; torre montada el 19/12/2026'}
for k, v in meta.items():
    l.append('metadata/%s = %s' % (k, json.dumps(v, ensure_ascii=False) if not isinstance(v, bool) else str(v).lower()))
l += ['', '[node name="modelo" type="Node3D" parent="."]', '']
for i, (nm, x, y, z, g, s) in enumerate(g_mods):
    l += ['[node name="%s_%02d" parent="modelo" instance=ExtResource("m%d")]' % (nm, i, usados.index(nm)), 'transform = ' + xform(x, y, z, g, s), '']
l += ['[node name="relleno" type="MeshInstance3D" parent="modelo"]', 'transform = ' + xform(0, alto_relleno / 2, 0, 0), 'mesh = SubResource("caja_relleno")', '',
      # luz cálida en la ventana de la vigía (la de delante) y en el farol del porche, como en la casa
      '[node name="luz_vigia" type="OmniLight3D" parent="."]', 'transform = ' + xform(*luz_vigia, 0),
      'light_color = Color(1, 0.66, 0.3, 1)', 'light_energy = 1.4', 'omni_range = 3.2', 'omni_attenuation = 1.6', '',
      '[node name="luz_porche" type="OmniLight3D" parent="."]', 'transform = ' + xform(0, 1.7, dd + T / 2 + 0.9, 0),
      'light_color = Color(1, 0.72, 0.38, 1)', 'light_energy = 1.8', 'omni_range = 4.5', 'omni_attenuation = 1.4', '',
      '[node name="cuerpo" type="StaticBody3D" parent="."]', 'collision_layer = 1024', 'collision_mask = 0', '',
      '[node name="forma_0" type="CollisionShape3D" parent="cuerpo"]', 'shape = SubResource("forma_0")', '']
ruta = os.path.join(R, 'arte', 'piezas', pid + '.tscn')
open(ruta, 'w', encoding='utf-8', newline='\n').write('\n'.join(l) + '\n')
print('escrito', ruta)
print('torre: %d plantas, planta de %.2f x %.2f u, muros hasta %.2f u, cumbre a %.2f u (la casa: %.2f u), %d módulos'
      % (PLANTAS, fondo, fondo, z_muro, z_cumbre, c['cumbre'], len(mods)))
