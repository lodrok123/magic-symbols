# Blender: rigea el CANOURO JEFE de Meshy (un solo modelo, SIN DECIMAR: ~730 000 vértices) con el esqueleto «Wolf» y los
# clips del canouro (arte/modelos/canouro.glb). Sale de rigar_jabali.py; lo que cambia:
#   · no separa modelos (Meshy da uno solo) y lo ENDEREZA: viene girado en diagonal, se alinea su eje largo con Y (cabeza a -Y);
#   · orejas largas (LARGO_OREJA × la altura);
#   · los pesos se calculan con numpy (el bucle por vértice del jabalí no acaba con una malla así de densa): mismos criterios
#     (4 huesos más cercanos, 1/d⁴, un lado no agarra huesos del otro, orejas solo en la oreja) y suavizado por celdas.
# uso: blender -b -P rigar_canouro_jefe.py -- meshy.glb canouro.glb salida.glb salida.blend
import bpy, bmesh, sys, math
import numpy as np

LARGO_OREJA = 0.2
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
RUTA_JABALI, RUTA_LOBO, SALIDA_GLB, SALIDA_BLEND = args[:4]

NO_DEFORMAN = ('Body', 'PoleTarget', 'IK', 'FF')
PATAS = ('FrontShoulder', 'FrontUpperLeg', 'FrontLowerLeg', 'BackShoulder', 'BackLeg', 'BackUpperLeg',
         'BackLowerLeg', 'IKFrontLeg', 'IKBackLeg', 'FF.', 'FFB.', 'PoleTarget')

bpy.ops.wm.read_factory_settings(use_empty=True)

# ---------- 1. lobo ----------
bpy.ops.import_scene.gltf(filepath=RUTA_LOBO)
arm = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE'][0]
mallas_lobo = sorted([o for o in bpy.context.scene.objects if o.type == 'MESH'], key=lambda o: -len(o.data.vertices))
malla_lobo = mallas_lobo[0]
for sobra in mallas_lobo[1:]:
    bpy.data.objects.remove(sobra, do_unlink=True)      # canouro.glb trae además una icosfera suelta
vs_lobo = [malla_lobo.matrix_world @ v.co for v in malla_lobo.data.vertices]

# ---------- 2. jabalí ----------
antes = set(bpy.context.scene.objects)
bpy.ops.import_scene.gltf(filepath=RUTA_JABALI)
jab = [o for o in bpy.context.scene.objects if o not in antes and o.type == 'MESH'][0]
for o in bpy.context.scene.objects:
    o.select_set(False)
bpy.context.view_layer.objects.active = jab
jab.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = jab.data
# enderezar: el eje largo del cuerpo (componente principal en planta) pasa a ser Y; lo que hoy cae hacia +Y (la cola) sigue en +Y
co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
xy = co[:, :2] - co[:, :2].mean(0)
val, vec = np.linalg.eigh(np.cov(xy.T))
eje = vec[:, int(np.argmax(val))]
if eje[1] < 0:
    eje = -eje
giro = math.atan2(eje[0], eje[1])
print('GIRO_GRADOS', round(math.degrees(giro), 2))
jab.rotation_mode = 'XYZ'                 # el importador de glTF deja los objetos en cuaternión y el euler no haría nada
jab.rotation_euler = (0.0, 0.0, giro)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = jab.data
# quitar la curva en S: el modelo viene con el lomo y la cola culebreando en planta. Se mide la línea central (mediana de X de la mitad
# alta de cada corte en Y, suavizada) y se resta: cada corte queda centrado en X = 0 y las patas viajan con su trozo de cuerpo.
co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
NC = 40
ya, yb = co[:, 1].min(), co[:, 1].max()
corte_de = np.minimum(((co[:, 1] - ya) / (yb - ya) * NC).astype(int), NC - 1)
zmed = co[:, 2].min() + 0.45 * (co[:, 2].max() - co[:, 2].min())
centros = np.full(NC, np.nan)
for i in range(NC):
    sel = (corte_de == i) & (co[:, 2] > zmed)
    if sel.sum() > 20:
        centros[i] = np.median(co[sel, 0])
buenos = np.flatnonzero(~np.isnan(centros))
centros = np.interp(np.arange(NC), buenos, centros[buenos])
centros = np.convolve(np.pad(centros, 2, mode='edge'), np.ones(5) / 5, mode='valid')
print('CURVA_S', [round(float(c), 3) for c in centros])
co[:, 0] -= np.interp(co[:, 1], ya + (np.arange(NC) + 0.5) * (yb - ya) / NC, centros)
me.vertices.foreach_set('co', co.reshape(-1))
me.update()
jab.name = 'CanouroJefe'; me.name = 'CanouroJefe'


def estadisticas(vs, nombre):
    """Medidas anatómicas de un cuadrúpedo que mira a -Y con Z arriba."""
    zs = [v.z for v in vs]; ys = [v.y for v in vs]; xs = [v.x for v in vs]
    suelo, techo = min(zs), max(zs)
    y0, y1 = min(ys), max(ys)
    cx = (min(xs) + max(xs)) / 2
    largo = y1 - y0
    alto = techo - suelo
    # barriga: lo más bajo de la columna central a media longitud del cuerpo
    ymed = (y0 + y1) / 2
    # (distinto del jabalí: con una cola larga la media longitud cae sobre las patas traseras, así que se mira la línea central
    #  de debajo del cuerpo, que solo pasa entre las patas, en la mitad central del largo, y se toma la mediana)
    NB = 24
    bajo_central = [None] * NB
    for v in vs:
        if abs(v.x - cx) < 0.03 * largo:
            i = min(int((v.y - y0) / largo * NB), NB - 1)
            if bajo_central[i] is None or v.z < bajo_central[i]:
                bajo_central[i] = v.z
    medios = sorted(z for z in bajo_central[NB // 4:3 * NB // 4] if z is not None)
    barriga = medios[len(medios) // 2]
    # patas: lo que está por debajo del 30 % de la altura de la barriga (los pies; más arriba entraría la punta de una cola caída)
    bajos = [v for v in vs if v.z < suelo + 0.3 * (barriga - suelo)]
    ymb = sorted(v.y for v in bajos)[len(bajos) // 2]
    print('PIES', nombre, 'barriga', round(barriga, 3), 'suelo', round(suelo, 3), 'n', len(bajos), 'ymb', round(ymb, 3), 'cx', round(cx, 3),
          'x', round(min(v.x for v in bajos), 3), round(max(v.x for v in bajos), 3), 'y', round(min(v.y for v in bajos), 3), round(max(v.y for v in bajos), 3),
          'central', [None if z is None else round(z, 2) for z in bajo_central])
    patas = {}
    for lado, sx in (('L', 1), ('R', -1)):
        for tren, sy in (('del', -1), ('tra', 1)):
            g = [v for v in bajos if (v.x - cx) * sx > 0 and (v.y - ymb) * sy > 0]
            gx = sorted(v.x for v in g); gy = sorted(v.y for v in g)
            patas[(tren, lado)] = Vector((gx[len(gx) // 2], gy[len(gy) // 2], suelo))
    # cortes en Y del cuerpo (lo que queda por encima de la barriga)
    N = 48
    cortes = []
    for i in range(N):
        a = y0 + largo * i / N; b = y0 + largo * (i + 1) / N
        s = [v for v in vs if a <= v.y < b and v.z > barriga]
        if len(s) < 4:
            cortes.append(None); continue
        zmn = min(v.z for v in s); zmx = max(v.z for v in s)
        xmn = min(v.x for v in s); xmx = max(v.x for v in s)
        cortes.append(((a + b) / 2, (zmn + zmx) / 2, max((zmx - zmn) / 2, 1e-4), max((xmx - xmn) / 2, 1e-4), zmx))
    # rellenar huecos
    for i in range(N):
        if cortes[i] is None:
            j = next((k for k in range(i, N) if cortes[k]), None)
            k = next((k for k in range(i, -1, -1) if cortes[k]), None)
            src = cortes[j] if j is not None else cortes[k]
            cortes[i] = ((y0 + largo * (i + 0.5) / N),) + src[1:]
    # suavizar
    lis = []
    for i in range(N):
        vec = [cortes[k] for k in range(max(0, i - 1), min(N, i + 2))]
        lis.append(tuple([cortes[i][0]] + [sum(c[t] for c in vec) / len(vec) for t in range(1, 5)]))
    anchos = [c[3] for c in lis]
    amax = max(anchos)
    ydel = (patas[('del', 'L')].y + patas[('del', 'R')].y) / 2
    ytra = (patas[('tra', 'L')].y + patas[('tra', 'R')].y) / 2
    # fin de la grupa (base de la cola): el primer corte detrás de las patas traseras en el que ya no hay pata (lo más bajo del corte
    # está por encima de media barriga). El criterio del jabalí («el primer corte ancho desde atrás») falla con una cola de plumas tan
    # ancha como el cuerpo y con la cola caída del canouro: los ocho huesos de la cola acababan apretados en la punta.
    bajo = [None] * N
    for v in vs:
        i = min(int((v.y - y0) / largo * N), N - 1)
        if bajo[i] is None or v.z < bajo[i]:
            bajo[i] = v.z
    limite = suelo + 0.6 * (barriga - suelo)
    grupa = next((y0 + largo * (i + 0.5) / N for i in range(N) if y0 + largo * i / N > ytra and bajo[i] is not None and bajo[i] > limite), ytra + 0.1 * largo)
    lomo = max(c[4] for c in lis if ydel <= c[0] <= ytra)
    st = dict(suelo=suelo, techo=techo, y0=y0, y1=y1, cx=cx, barriga=barriga, patas=patas, cortes=lis,
              grupa=grupa, ydel=ydel, ytra=ytra, lomo=lomo, alto=alto, largo=largo)
    print('MEDIDAS', nombre, {k: (round(v, 3) if isinstance(v, float) else v) for k, v in st.items() if k not in ('cortes', 'patas')})
    for k, p in patas.items():
        print('  pata', nombre, k, tuple(round(c, 3) for c in p))
    return st


st_lobo = estadisticas(vs_lobo, 'lobo')
st0 = estadisticas([v.co.copy() for v in me.vertices], 'jabali_meshy')
# escalar el jabalí a la talla del lobo (distancia entre trenes de patas) y centrarlo: x=0, suelo z=0, mitad de patas en y del lobo
k = (st_lobo['ytra'] - st_lobo['ydel']) / (st0['ytra'] - st0['ydel'])
ymed_l = (st_lobo['ytra'] + st_lobo['ydel']) / 2
ymed_j = (st0['ytra'] + st0['ydel']) / 2
for v in me.vertices:
    v.co = Vector(((v.co.x - st0['cx']) * k, (v.co.y - ymed_j) * k + ymed_l, (v.co.z - st0['suelo']) * k))
me.update()
print('ESCALA_JABALI', round(k, 4))
st_jab = estadisticas([v.co.copy() for v in me.vertices], 'jabali')


def interp(x, xs, ys):
    """Lineal a trozos con extrapolación por los extremos."""
    if x <= xs[0]:
        i = 0
    elif x >= xs[-1]:
        i = len(xs) - 2
    else:
        i = next(j for j in range(len(xs) - 1) if xs[j] <= x <= xs[j + 1])
    t = (x - xs[i]) / (xs[i + 1] - xs[i])
    return ys[i] + t * (ys[i + 1] - ys[i])


def corte_en(st, y):
    c = st['cortes']
    ys = [q[0] for q in c]
    return tuple(interp(min(max(y, ys[0]), ys[-1]), ys, [q[t] for q in c]) for t in range(1, 5))


KY_L = [st_lobo['y0'], st_lobo['ydel'], st_lobo['ytra'], st_lobo['grupa'], st_lobo['y1']]
KY_J = [st_jab['y0'], st_jab['ydel'], st_jab['ytra'], st_jab['grupa'], st_jab['y1']]


def suave(st, y, radio=5):
    """Centro y grosor del corte promediados en ±radio cortes (la crin no hace zigzag)."""
    c = st['cortes']; n = len(c)
    i = min(max(int((y - st['y0']) / st['largo'] * n), 0), n - 1)
    vec = c[max(0, i - radio):min(n, i + radio + 1)]
    return sum(q[1] for q in vec) / len(vec), sum(q[2] for q in vec) / len(vec), sum(q[3] for q in vec) / len(vec)


def z_afin(z):
    """Tronco: barriga→barriga, lomo→lomo, la misma para todo el cuerpo (columna recta como la del lobo)."""
    return st_jab['barriga'] + (z - st_lobo['barriga']) * (st_jab['lomo'] - st_jab['barriga']) / (st_lobo['lomo'] - st_lobo['barriga'])


def rampa(y, a, b):
    return min(max((y - a) / (b - a), 0.0), 1.0)


def mapa_cuerpo(p):
    y = interp(p.y, KY_L, KY_J)
    z = z_afin(p.z)
    # cuello y cabeza (delante de las patas) y cola (detrás de la grupa): seguir el centro real de la malla
    peso = max(rampa(-p.y, -st_lobo['ydel'], -st_lobo['ydel'] + 0.6),   # hacia la cabeza
               rampa(p.y, st_lobo['grupa'] - 0.2, st_lobo['grupa'] + 0.3))  # hacia la cola
    if peso > 0:
        cz_l, gz_l, _ = suave(st_lobo, p.y)
        cz_j, gz_j, _ = suave(st_jab, y)
        z_real = cz_j + (p.z - cz_l) * gz_j / gz_l
        z = z * (1 - peso) + z_real * peso
    # la cola: el canouro la lleva caída y este recta hacia atrás, así que no se copia su altura; el hueso va por el centro de la
    # cola de la malla (con la fórmula de arriba los últimos huesos acababan bajo el suelo)
    cola = rampa(p.y, st_lobo['grupa'], st_lobo['grupa'] + 0.08)
    if cola > 0:
        z = z * (1 - cola) + suave(st_jab, y, 2)[0] * cola
    _, _, ax_l = suave(st_lobo, p.y)
    _, _, ax_j = suave(st_jab, y)
    x = p.x * ax_j / ax_l
    return Vector((x, y, z))


def mapa_pata(p, tren, lado):
    pl = st_lobo['patas'][(tren, lado)]; pj = st_jab['patas'][(tren, lado)]
    sy = (st_jab['ytra'] - st_jab['ydel']) / (st_lobo['ytra'] - st_lobo['ydel'])
    sx = suave(st_jab, pj.y)[2] / suave(st_lobo, pl.y)[2]   # anchura del cuerpo, no separación de patas
    lomo_l = corte_en(st_lobo, pl.y)[3]; lomo_j = corte_en(st_jab, pj.y)[3]
    kz_l = [st_lobo['suelo'], st_lobo['barriga'], lomo_l]
    kz_j = [st_jab['suelo'], st_jab['barriga'], lomo_j]
    return Vector((pj.x + (p.x - pl.x) * sx, pj.y + (p.y - pl.y) * sy, interp(p.z, kz_l, kz_j)))


def mapa(nombre, p):
    if any(nombre.startswith(q) or q in nombre for q in PATAS):
        lado = 'L' if nombre.endswith('.L') else 'R'
        tren = 'tra' if 'Back' in nombre or nombre.startswith('FFB') else 'del'
        return mapa_pata(p, tren, lado)
    q = mapa_cuerpo(p)
    if not (nombre.endswith('.L') or nombre.endswith('.R')):
        q.x = 0.0          # la columna, por el centro (el esqueleto del canouro la trae 3 cm ladeada y la malla ya está centrada)
    return q


# El modelo viene en ZANCADA (cada pata a una altura distinta del paso). El esqueleto se monta en postura NEUTRA (las dos patas de
# cada tren a la misma Y) y, más abajo, los pesos se calculan con los huesos de cada pata inclinados hacia donde está de verdad la
# pata y la malla se lleva a la postura neutra (`DESPOSAR`). Así los clips mueven unas patas que parten de donde deben.
patas_reales = dict(st_jab['patas'])
st_jab['patas'] = {(tren, lado): Vector((p.x, st_jab['ydel'] if tren == 'del' else st_jab['ytra'], p.z)) for (tren, lado), p in patas_reales.items()}

# ---------- 3. ajustar huesos ----------
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
ebs = arm.data.edit_bones
datos = {}
mw = arm.matrix_world
mwi = mw.inverted()
for eb in ebs:
    datos[eb.name] = (mw @ eb.head, mw @ eb.tail, eb.z_axis.copy())
for eb in ebs:
    eb.use_connect = False
for eb in ebs:
    h, t, z = datos[eb.name]
    nh = mapa(eb.name, h); nt = mapa(eb.name, t)
    if (nt - nh).length < 1e-4:
        nt = nh + (t - h).normalized() * 0.01
    eb.head = mwi @ nh
    eb.tail = mwi @ nt
    eb.align_roll(z)
# orejas: la cadena del lobo, con su misma dirección, puesta desde la base hasta la punta de la oreja del jabalí.
# Punta = el vértice más alto de cada lado de la cabeza fuera de la crin (|x| > 30 % del medio ancho).
vj = [v.co for v in me.vertices]
cab_y1 = st_jab['ydel']   # todo lo que está delante de las patas delanteras (este lleva la cabeza baja y poco adelantada)
orejas = {}
for lado, sx in (('L', 1), ('R', -1)):
    medio = suave(st_jab, st_jab['ydel'] - 0.15)[2]
    cand = [v for v in vj if v.y < cab_y1 and v.x * sx > 0.3 * medio]
    punta = max(cand, key=lambda v: v.z)
    h1 = datos['Ear1.' + lado][0]; t4 = datos['Ear4.' + lado][1]
    largo_l = (t4 - h1).length
    largo_j = LARGO_OREJA * st_jab['alto']
    base = punta - (t4 - h1).normalized() * largo_j
    orejas[lado] = (base, punta)
    print('OREJA', lado, 'base', tuple(round(c, 2) for c in base), 'punta', tuple(round(c, 2) for c in punta))
    for n in range(1, 5):
        eb = ebs['Ear%d.%s' % (n, lado)]
        h, t, z = datos[eb.name]
        fh = (h - h1).length / largo_l; ft = (t - h1).length / largo_l
        eb.head = mwi @ (base + (punta - base) * fh)
        eb.tail = mwi @ (base + (punta - base) * ft)
        eb.align_roll(z)
for eb in ebs:
    h0, t0, _ = datos[eb.name]
    print('AJUSTE %-16s %s -> %s  largo %.3f -> %.3f' % (eb.name, tuple(round(c, 2) for c in h0), tuple(round(c, 2) for c in (mw @ eb.head)), (t0 - h0).length, eb.length))
bpy.ops.object.mode_set(mode='OBJECT')
for b in arm.data.bones:
    b.use_deform = not any(b.name.startswith(q) for q in NO_DEFORMAN)

# ---------- 4. pesos ----------
bpy.data.objects.remove(malla_lobo, do_unlink=True)
if arm.animation_data:
    arm.animation_data.action = None
for pb in arm.pose.bones:
    pb.location = (0, 0, 0); pb.rotation_quaternion = (1, 0, 0, 0); pb.scale = (1, 1, 1)
bpy.ops.object.select_all(action='DESELECT')
jab.select_set(True); arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type='ARMATURE_NAME')
# Pesos propios (el calor de Blender falla con las piezas sueltas de Meshy), con numpy.
deform = [b for b in arm.data.bones if b.use_deform]
segs = [(b.name, arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local) for b in deform]
MARGEN_X = 0.06 * st_jab['largo'] / 5.5


def dist_seg(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


def permitido(nombre, p):
    if nombre.endswith('.L') and p.x < -MARGEN_X:
        return False
    if nombre.endswith('.R') and p.x > MARGEN_X:
        return False
    if nombre.startswith('Ear'):
        base, punta = orejas[nombre[-1]]
        if p.z < base.z - 0.05 or dist_seg(p, base, punta) > 0.55 * (punta - base).length:
            return False
    return True


verts = jab.data.vertices
n = len(verts)
P = np.empty(n * 3); verts.foreach_get('co', P); P = P.reshape(-1, 3)


def dist_seg_np(a, b):
    a = np.array(a); b = np.array(b); ab = b - a
    t = np.clip(((P - a) @ ab) / max(float(ab @ ab), 1e-9), 0.0, 1.0)
    return np.linalg.norm(P - (a + t[:, None] * ab), axis=1)


# Zancada de cada pata: cuánto está el pie por delante o por detrás (dy) de la postura neutra y a qué altura cuelga la pata (h).
# Posada = neutra + dy × (1 − z/h) en Y (una inclinación recta del hombro o la cadera al pie).
ZANCADA = {}
for (tren, lado), real in patas_reales.items():
    pivote = arm.matrix_world @ arm.data.bones[('FrontUpperLeg.' if tren == 'del' else 'BackLeg.') + lado].head_local
    cadena = [q + lado for q in (('FrontUpperLeg.', 'FrontLowerLeg.') if tren == 'del' else ('BackLeg.', 'BackUpperLeg.', 'BackLowerLeg.'))]
    ZANCADA[(tren, lado)] = (real.y - st_jab['patas'][(tren, lado)].y, pivote.z, cadena)
    print('ZANCADA', tren, lado, 'dy', round(ZANCADA[(tren, lado)][0], 3), 'h', round(pivote.z, 3))


def inclinado(nom, p):
    for dy, h, cadena in ZANCADA.values():
        if nom in cadena:
            return Vector((p.x, p.y + dy * min(max(1.0 - p.z / h, 0.0), 1.0), p.z))
    return p


prohibido = np.zeros((n, len(segs)), dtype=bool)
W = np.zeros((n, len(segs)), dtype=np.float32)
for k, (nom, a, b) in enumerate(segs):
    a = inclinado(nom, a); b = inclinado(nom, b)
    if nom.endswith('.L'):
        prohibido[:, k] |= P[:, 0] < -MARGEN_X
    if nom.endswith('.R'):
        prohibido[:, k] |= P[:, 0] > MARGEN_X
    if nom.startswith('Ear'):
        base, punta = orejas[nom[-1]]
        prohibido[:, k] |= (P[:, 2] < base.z - 0.05) | (dist_seg_np(base, punta) > 0.55 * (punta - base).length)
    d = np.maximum(dist_seg_np(a, b), 1e-3)
    W[:, k] = 1.0 / d ** 4
W[prohibido] = 0.0


def los_cuatro(W):
    corte = -np.partition(-W, 3, axis=1)[:, 3:4]
    W = np.where(W >= corte, W, 0.0)
    return W / np.maximum(W.sum(1, keepdims=True), 1e-20)


W = los_cuatro(W)
# suavizado: cada vértice se mezcla con la media de su celda (lado RADIO), en rejillas desplazadas: las piezas sueltas de Meshy
# (mechones, plumas) acaban con los pesos de lo que tienen al lado aunque no compartan arista
RADIO = 0.012 * st_jab['largo']
for paso in range(6):
    clave = np.floor(P / RADIO + (paso % 3) / 3.0).astype(np.int64)
    clave -= clave.min(0)
    plano = (clave[:, 0] * (clave[:, 1].max() + 1) + clave[:, 1]) * (clave[:, 2].max() + 1) + clave[:, 2]
    _, inv = np.unique(plano, return_inverse=True)
    orden = np.argsort(inv, kind='stable')
    ini = np.r_[0, np.flatnonzero(np.diff(inv[orden])) + 1]
    media = np.add.reduceat(W[orden], ini, axis=0) / np.diff(np.r_[ini, n])[:, None]
    W = 0.4 * W + 0.6 * media[inv]
    W[prohibido] = 0.0
    W /= np.maximum(W.sum(1, keepdims=True), 1e-20)
W = los_cuatro(W)
# DESPOSAR: cada vértice deshace la inclinación de su pata en la medida en que pesa de esa pata
nombres = [s[0] for s in segs]
for (tren, lado), (dy, h, cadena) in ZANCADA.items():
    s = W[:, [nombres.index(c) for c in cadena]].sum(1)
    P[:, 1] -= s * dy * np.clip(1.0 - P[:, 2] / h, 0.0, 1.0)
verts.foreach_set('co', P.reshape(-1))
jab.data.update()
bpy.ops.object.select_all(action='DESELECT')
jab.select_set(True); bpy.context.view_layer.objects.active = jab
bpy.ops.mesh.customdata_custom_splitnormals_clear()      # las normales de Meshy eran las de la zancada: que las recalcule
jab.data.polygons.foreach_set('use_smooth', [True] * len(jab.data.polygons))
jab.data.update()
for k, (nom, a, b) in enumerate(segs):
    vg = jab.vertex_groups[nom]
    col = W[:, k]
    for i in np.flatnonzero(col > 0.002):
        vg.add([int(i)], float(col[i]), 'REPLACE')
print('PESOS_PUESTOS', n)
# limitar a 4 influencias y normalizar
bpy.ops.object.select_all(action='DESELECT')
jab.select_set(True); bpy.context.view_layer.objects.active = jab
bpy.ops.object.mode_set(mode='WEIGHT_PAINT')
bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode='BONE_DEFORM', lock_active=False)
bpy.ops.object.mode_set(mode='OBJECT')
usados = {}
for v in jab.data.vertices:
    for g in v.groups:
        if g.weight > 0.01:
            n = jab.vertex_groups[g.group].name
            usados[n] = usados.get(n, 0) + 1
print('HUESOS_CON_PESO', len(usados), sorted(usados.items()))

# ---------- 5. guardar y exportar ----------
bpy.ops.wm.save_as_mainfile(filepath=SALIDA_BLEND)
for o in bpy.context.scene.objects:
    o.select_set(o in (arm, jab))
bpy.ops.export_scene.gltf(filepath=SALIDA_GLB, export_format='GLB', use_selection=True,
                          export_animations=True, export_animation_mode='ACTIONS', export_skins=True,
                          export_yup=True, export_image_format='JPEG', export_jpeg_quality=90)
print('EXPORTADO', SALIDA_GLB)
