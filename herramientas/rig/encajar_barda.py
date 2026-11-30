# Blender: encaja las tres piezas de barda (de la lámina de Meshy ya separada) sobre el jabalí rigeado y las exporta
# en UN GLB, en el espacio del modelo del jabalí (mismas coordenadas que arte/modelos/jabali.glb).
# uso: blender -b jabali_rig.blend -P encajar_barda.py -- barda_piezas.blend testera,lomera,flanquera salida.glb salida.blend
#   el segundo argumento son los nombres de las piezas en barda_piezas.blend, en ese orden.
import bpy, sys, math
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index('--') + 1:]
RUTA_PIEZAS, NOMBRES, SALIDA_GLB, SALIDA_BLEND = args[0], args[1].split(','), args[2], args[3]
VARIANTE = args[4] if len(args) > 4 else 'madera'
# --- ajustes (unidades del rig: el jabalí mide ~5,6 de largo) ---
TESTERA = dict(y=-1.70, ancho=0.85, sobre=0.30)               # centro en Y, anchura relativa a la cabeza, cuánto asoma sobre el lomo de la cabeza
LOMERA = dict(y=0.25, largo=0.80, ancho=0.95, sobre=0.30)     # largo relativo a la distancia entre trenes de patas; ancho relativo al cuerpo
FLANQUERA = dict(y=0.30, largo=0.60, alto=0.55, hondo=0.40, hunde=0.75, z=0.45)  # z: altura del centro entre barriga (0) y lomo (1)
# giro de la flanquera de la lámina al flanco izquierdo (+X) y si se respeta su grosor (hondo = None)
GIRO_FLANQUERA = {
    'madera': (Matrix.Rotation(math.radians(-90), 3, 'Y') @ Matrix.Rotation(math.radians(90), 3, 'Z')),  # canal en U: lo curvo hacia fuera
    'piedra': Matrix.Rotation(math.radians(90), 3, 'Z'),                                                    # losa plana: su cara (-Y) hacia fuera
}[VARIANTE]
if VARIANTE == 'piedra':
    FLANQUERA.update(hondo=None, hunde=0.60, alto=0.60, aplana=0.5)   # aplana: la losa trae aros de correa que la separan del cuerpo

esc = bpy.context.scene
arm = [o for o in esc.objects if o.type == 'ARMATURE'][0]
jab = [o for o in esc.objects if o.type == 'MESH' and o.parent == arm][0]
with bpy.data.libraries.load(RUTA_PIEZAS) as (src, dst):
    dst.objects = [n for n in src.objects if n in NOMBRES]
piezas = {}
for nombre_rol, ob in zip(('testera', 'lomera', 'flanquera'), [o for n in NOMBRES for o in dst.objects if o.name == n]):
    esc.collection.objects.link(ob)
    ob.name = nombre_rol
    piezas[nombre_rol] = ob

# --- medidas del cuerpo: solo la isla más grande (la piel; sin mechones de la crin) ---
me = jab.data
padre = list(range(len(me.vertices)))
def raiz(i):
    while padre[i] != i:
        padre[i] = padre[padre[i]]; i = padre[i]
    return i
def unir(i, j):
    a, b = raiz(i), raiz(j)
    if a != b:
        padre[a] = b
for e in me.edges:
    unir(*e.vertices)
# Meshy parte los vértices en las costuras de UV: los que comparten posición son el mismo punto
por_pos = {}
for v in me.vertices:
    k = (round(v.co.x, 4), round(v.co.y, 4), round(v.co.z, 4))
    if k in por_pos:
        unir(v.index, por_pos[k])
    else:
        por_pos[k] = v.index
cuenta = {}
for i in range(len(me.vertices)):
    r = raiz(i); cuenta[r] = cuenta.get(r, 0) + 1
grande = max(cuenta, key=cuenta.get)
piel = [me.vertices[i].co.copy() for i in range(len(me.vertices)) if raiz(i) == grande]
todos = [v.co.copy() for v in me.vertices]
print('PIEL', len(piel), 'de', len(todos))
zs = [p.z for p in todos]
suelo = min(zs)
patas_y = (-1.024, 1.479)


def lomo(y, r=0.2):
    """Alto del lomo SIN la crin: lo más alto a un lado de la línea central (35-75 % del medio ancho)."""
    w = ancho_max(y)
    s = [p.z for p in piel if abs(p.y - y) < r and 0.35 * w < abs(p.x) < 0.75 * w]
    return max(s)


def ancho_max(y, r=0.2):
    return max(abs(p.x) for p in piel if abs(p.y - y) < r)


def medio_ancho(y, z, r=0.15):
    s = [abs(p.x) for p in piel if abs(p.y - y) < r and abs(p.z - z) < r]
    return max(s) if s else 0.5


def barriga(y, r=0.2):
    s = [p.z for p in piel if abs(p.y - y) < r and abs(p.x) < 0.3]
    return min(s)


def caja(ob):
    vs = [ob.matrix_world @ v.co for v in ob.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return mn, mx


def colocar(ob, rot, escala, ancla_obj, ancla_dst):
    """Gira (rot), escala (Vector) en el espacio girado y lleva el punto `ancla_obj(mn, mx)` de su caja a `ancla_dst`."""
    # centrar la malla en su caja y aplicar
    mn, mx = caja(ob)
    c = (mn + mx) / 2
    ob.matrix_world = Matrix.Translation(-c) @ ob.matrix_world
    bpy.context.view_layer.update()
    ob.matrix_world = Matrix.Diagonal(escala.to_4d()) @ rot.to_4x4() @ ob.matrix_world
    bpy.context.view_layer.update()
    mn, mx = caja(ob)
    ob.matrix_world = Matrix.Translation(ancla_dst - ancla_obj(mn, mx)) @ ob.matrix_world
    bpy.context.view_layer.update()


def tam_girado(ob, rot):
    vs = [rot @ (ob.matrix_world @ v.co) for v in ob.data.vertices]
    return Vector((max(v.x for v in vs) - min(v.x for v in vs), max(v.y for v in vs) - min(v.y for v in vs), max(v.z for v in vs) - min(v.z for v in vs)))


# testera: la cara con tachuelas y cuerda (-X en la lámina) mira al frente (-Y); el hueco, a la nuca
R = Matrix.Rotation(math.radians(90), 3, 'Z')
t = tam_girado(piezas['testera'], R)
y = TESTERA['y']; zl = lomo(y)
ancho = 2 * ancho_max(y) * TESTERA['ancho']
s = ancho / t.x
colocar(piezas['testera'], R, Vector((s, s, s)), lambda mn, mx: Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mx.z)), Vector((0, y, zl + TESTERA['sobre'])))
print('TESTERA y %.2f lomo %.2f ancho %.2f escala %.3f' % (y, zl, ancho, s))

# lomera: el arco ya cruza el cuerpo (X); se estira a lo largo y a lo ancho
R = Matrix.Identity(3)
t = tam_girado(piezas['lomera'], R)
y = LOMERA['y']; zl = lomo(y)
ancho = 2 * ancho_max(y) * LOMERA['ancho']
largo = (patas_y[1] - patas_y[0]) * LOMERA['largo']
sx = ancho / t.x; sy = largo / t.y
colocar(piezas['lomera'], R, Vector((sx, sy, sx)), lambda mn, mx: Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mx.z)), Vector((0, y, zl + LOMERA['sobre'])))
print('LOMERA y %.2f lomo %.2f ancho %.2f largo %.2f' % (y, zl, ancho, largo))

# flanquera izquierda (+X): el canal de la lámina (eje X, abierto arriba) pasa a eje Y, con lo curvo hacia fuera (+X)
R = GIRO_FLANQUERA
t = tam_girado(piezas['flanquera'], R)
y = FLANQUERA['y']; zl = lomo(y); zb = barriga(y)
zc = zb + FLANQUERA['z'] * (zl - zb)
largo = (patas_y[1] - patas_y[0]) * FLANQUERA['largo']
alto = (zl - zb) * FLANQUERA['alto']
sy = largo / t.y; sz = alto / t.z
sx = sz * FLANQUERA['hondo'] if FLANQUERA['hondo'] else (sy + sz) / 2 * FLANQUERA.get('aplana', 1.0)
hondo = t.x * sx
xa = medio_ancho(y, zc)
colocar(piezas['flanquera'], R, Vector((sx, sy, sz)), lambda mn, mx: Vector((mn.x, (mn.y + mx.y) / 2, (mn.z + mx.z) / 2)), Vector((xa - hondo * FLANQUERA['hunde'], y, zc)))
print('FLANQUERA y %.2f z %.2f medio_ancho %.2f largo %.2f alto %.2f hondo %.2f' % (y, zc, xa, largo, alto, hondo))

for ob in piezas.values():
    bpy.context.view_layer.objects.active = ob
    for o in esc.objects:
        o.select_set(o is ob)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.data.name = ob.name
bpy.ops.wm.save_as_mainfile(filepath=SALIDA_BLEND)
for o in esc.objects:
    o.select_set(o in piezas.values())
bpy.ops.export_scene.gltf(filepath=SALIDA_GLB, export_format='GLB', use_selection=True, export_animations=False,
                          export_skins=False, export_yup=True, export_image_format='JPEG', export_jpeg_quality=90)
print('EXPORTADO', SALIDA_GLB)
