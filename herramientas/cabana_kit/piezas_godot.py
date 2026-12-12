## Escribe las piezas de juego (arte/piezas/*.tscn) de la cabaña del guardabosques a partir de lo que exporta montar_cabana.py
## (arte/cabana_guardabosques/godot/*.gltf y disposicion.json). Uso: python herramientas/cabana_kit/piezas_godot.py
## La casa es UNA pieza (`cabana_guardabosques`) hecha de instancias de los módulos: para otra casa, cambia la disposición.
import json, math, os, sys
sys.stdout.reconfigure(encoding='utf-8')
R = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
DG = os.path.join(R, 'arte', 'cabana_guardabosques', 'godot')
d = json.load(open(os.path.join(DG, 'disposicion.json'), encoding='utf-8'))
ORIGEN = 'Meshy (generado por Pablo, 11/12/2026), kit de la cabaña del guardabosques'


def f(v):
    return ('%.4f' % v).rstrip('0').rstrip('.') if abs(v) > 1e-6 else '0'


def xform(x, y, z, giro):
    a = math.radians(giro); c, s = math.cos(a), math.sin(a)
    return 'Transform3D(%s, 0, %s, 0, 1, 0, %s, 0, %s, %s, %s, %s)' % (f(c), f(s), f(-s), f(c), f(x), f(y), f(z))


def caja(x0, x1, y0, y1, z0, z1):
    p = []
    for x in (x0, x1):
        for y in (y0, y1):
            for z in (z0, z1):
                p += [x, y, z]
    return 'PackedVector3Array(%s)' % ', '.join(f(v) for v in p)


def escena(pid, modulos, cajas, meta, extra=''):
    """modulos: [(pieza, x, y, z, giro)] en coordenadas de Godot. cajas: [(x0, x1, y0, y1, z0, z1)]."""
    usados = sorted({m[0] for m in modulos})
    l = ['[gd_scene format=3]', '']
    for i, n in enumerate(usados):
        l.append('[ext_resource type="PackedScene" path="res://arte/cabana_guardabosques/godot/%s.gltf" id="m%d"]' % (n, i))
    l.append('')
    for i, c in enumerate(cajas):
        l += ['[sub_resource type="ConvexPolygonShape3D" id="forma_%d"]' % i, 'points = ' + caja(*c), '']
    l.append(extra)
    l += ['[node name="%s" type="Node3D"]' % pid, 'metadata/id = "%s"' % pid]
    for k, v in meta.items():
        l.append('metadata/%s = %s' % (k, json.dumps(v, ensure_ascii=False) if not isinstance(v, bool) else str(v).lower()))
    l += ['', '[node name="modelo" type="Node3D" parent="."]', '']
    for i, (n, x, y, z, g) in enumerate(modulos):
        l += ['[node name="%s_%02d" parent="modelo" instance=ExtResource("m%d")]' % (n, i, usados.index(n)), 'transform = ' + xform(x, y, z, g), '']
    return l


def cuerpo(l, cajas):
    if not cajas:
        return
    l += ['[node name="cuerpo" type="StaticBody3D" parent="."]', 'collision_layer = 1024', 'collision_mask = 0', '']
    for i in range(len(cajas)):
        l += ['[node name="forma_%d" type="CollisionShape3D" parent="cuerpo"]' % i, 'shape = SubResource("forma_%d")' % i, '']


def guardar(pid, l):
    ruta = os.path.join(R, 'arte', 'piezas', pid + '.tscn')
    open(ruta, 'w', encoding='utf-8', newline='\n').write('\n'.join(l) + '\n')
    print('escrito', ruta)


# --- la casa ---
c = d['casa']
mods = [(n, x, z, -y, g) for n, x, y, z, g, grupo in d['disposicion'] if grupo]
extra = '\n'.join([
    '[sub_resource type="StandardMaterial3D" id="mat_relleno"]', 'albedo_color = Color(0.07, 0.06, 0.05, 1)', '',
    '[sub_resource type="BoxMesh" id="caja_relleno"]', 'size = Vector3(%s, %s, %s)' % (f(d['relleno'][0]), f(d['relleno'][2]), f(d['relleno'][1])),
    'material = SubResource("mat_relleno")', ''])
cajas = [(-c['frente'] / 2 + 0.25, c['frente'] / 2 - 0.25, 0, c['cumbre'], -c['fondo'] / 2 + 0.12, c['fondo'] / 2 - 0.12)]
l = escena('cabana_guardabosques', mods, cajas,
           {'bloquea': True, 'reactivo': False, 'inflamable': False, 'origen': ORIGEN, 'categoria': 'edificio', 'modular': True}, extra)
l += ['[node name="relleno" type="MeshInstance3D" parent="modelo"]', 'transform = ' + xform(0, d['relleno'][2] / 2, 0, 0), 'mesh = SubResource("caja_relleno")', '',
      # la luz del farol del porche y la de la ventana (el concepto: luz cálida al anochecer). Se ajustan aquí.
      '[node name="luz_porche" type="OmniLight3D" parent="."]', 'transform = ' + xform(-c['U'], 1.7, c['yf'] + c['T'] / 2 + 0.9, 0),
      'light_color = Color(1, 0.72, 0.38, 1)', 'light_energy = 2.2', 'omni_range = 5.5', 'omni_attenuation = 1.4', '',
      '[node name="luz_ventana" type="OmniLight3D" parent="."]', 'transform = ' + xform(0, 1.25, c['yf'] + c['T'] / 2 + 0.45, 0),
      'light_color = Color(1, 0.66, 0.3, 1)', 'light_energy = 1.4', 'omni_range = 3.2', 'omni_attenuation = 1.6', '']
cuerpo(l, cajas)
guardar('cabana_guardabosques', l)

# --- las tres piezas sueltas ---
def suelta(pid, categoria, bloquea, reduce=0.1, tronco=None, inflamable=False):
    mn = d['medidas'][pid][:3]; mx = d['medidas'][pid][3:]
    if tronco:      # el castaño: solo choca el tronco, no la copa
        cajas = [(-tronco, tronco, 0, 2.6, -tronco, tronco)]
    else:           # Blender (x, y, z) -> Godot (x, z, -y)
        cajas = [(mn[0] + reduce, mx[0] - reduce, 0, mx[2], -mx[1] + reduce, -mn[1] - reduce)]
    l = escena(pid, [(pid, 0, 0, 0, 0)], cajas if bloquea else [],
               {'bloquea': bloquea, 'reactivo': False, 'inflamable': inflamable, 'origen': ORIGEN, 'categoria': categoria})
    cuerpo(l, cajas if bloquea else [])
    guardar(pid, l)
    print('   %s mide %.2f x %.2f x %.2f u (ancho, fondo, alto)' % (pid, mx[0] - mn[0], mx[1] - mn[1], mx[2] - mn[2]))

suelta('lenera_pizarra', 'atrezo', True)
suelta('cancela_madera', 'atrezo', True, reduce=0.05)
suelta('castano_trasmocho', 'arbol', True, tronco=1.1)
