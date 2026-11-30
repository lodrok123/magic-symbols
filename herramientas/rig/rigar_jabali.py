# Blender: rigea el jabalí de Meshy con el esqueleto «Wolf» del loberno (emberheart.glb) y sus clips.
# 1) separa el jabalí de frente (el de X mínima) del GLB de Meshy;
# 2) lo escala a la talla del lobo y lo apoya en el suelo;
# 3) ajusta cada hueso del lobo a la anatomía del jabalí (cuerpo por cortes en Y, patas por columna de pata),
#    conservando la dirección y el giro (roll) de cada hueso para que los clips signifiquen lo mismo;
# 4) pesos automáticos (calor) solo con los huesos que deforman;
# 5) exporta GLB con malla + esqueleto + todos los clips.
# uso: blender -b -P rigar_jabali.py -- jabali_meshy.glb emberheart.glb salida.glb salida.blend
import bpy, bmesh, sys, math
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
malla_lobo = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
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
xs = sorted(v.co.x for v in me.vertices)
corte = next(b for a, b in zip(xs, xs[1:]) if b - a > 0.01)
bm = bmesh.new(); bm.from_mesh(me)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x >= corte], context='VERTS')
bm.to_mesh(me); bm.free(); me.update()
jab.name = 'Jabali'; me.name = 'Jabali'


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
    centro = [v for v in vs if abs(v.x - cx) < 0.08 * largo and abs(v.y - ymed) < 0.12 * largo]
    barriga = min(v.z for v in centro)
    # patas: lo que está por debajo del 60 % de la altura de la barriga
    bajos = [v for v in vs if v.z < suelo + 0.6 * (barriga - suelo)]
    ymb = sorted(v.y for v in bajos)[len(bajos) // 2]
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
    # fin de la grupa (base de la cola): desde atrás, el primer corte ancho
    grupa = next(c[0] for c in reversed(lis) if c[3] > 0.5 * amax)
    ydel = (patas[('del', 'L')].y + patas[('del', 'R')].y) / 2
    ytra = (patas[('tra', 'L')].y + patas[('tra', 'R')].y) / 2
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
    return mapa_cuerpo(p)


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
cab_y1 = st_jab['ydel'] - 0.2   # todo lo que está delante de las patas delanteras
orejas = {}
for lado, sx in (('L', 1), ('R', -1)):
    medio = suave(st_jab, st_jab['ydel'] - 0.6)[2]
    cand = [v for v in vj if v.y < cab_y1 and v.x * sx > 0.3 * medio]
    punta = max(cand, key=lambda v: v.z)
    h1 = datos['Ear1.' + lado][0]; t4 = datos['Ear4.' + lado][1]
    largo_l = (t4 - h1).length
    largo_j = 0.11 * st_jab['alto']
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
# Pesos propios (el calor de Blender falla con las piezas sueltas de Meshy), como el loberno (diario 54):
# cada vértice toma los 4 huesos más cercanos (distancia al segmento), peso ∝ 1/d⁴; un lado no agarra
# huesos del otro; las orejas solo agarran lo que está por encima de su base; 2 pasadas de suavizado.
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
pesos = []
for v in verts:
    p = v.co
    ds = [(dist_seg(p, a, b), n) for n, a, b in segs if permitido(n, p)]
    ds.sort()
    w = {n: 1.0 / max(d, 1e-3) ** 4 for d, n in ds[:4]}
    s = sum(w.values())
    pesos.append({n: x / s for n, x in w.items()})
vecinos = [set() for _ in verts]
for e in jab.data.edges:
    a, b = e.vertices
    vecinos[a].add(b); vecinos[b].add(a)
# las piezas sueltas de Meshy (mechones, placas de pelo) también se suavizan con lo que tienen al lado,
# aunque no compartan arista: si no, se separan del cuerpo al moverse y se ven huecos blancos
from mathutils.kdtree import KDTree
arbol = KDTree(len(verts))
for v in verts:
    arbol.insert(v.co, v.index)
arbol.balance()
RADIO = 0.012 * st_jab['largo']
for v in verts:
    for _, j, _ in arbol.find_range(v.co, RADIO):
        if j != v.index:
            vecinos[v.index].add(j)
for _ in range(4):
    nuevos = []
    for i, v in enumerate(verts):
        acc = dict(pesos[i])
        for j in vecinos[i]:
            for n, x in pesos[j].items():
                if permitido(n, v.co):
                    acc[n] = acc.get(n, 0.0) + x
        top = sorted(acc.items(), key=lambda kv: -kv[1])[:4]
        s = sum(x for _, x in top)
        nuevos.append({n: x / s for n, x in top})
    pesos = nuevos
for i, w in enumerate(pesos):
    for n, x in w.items():
        jab.vertex_groups[n].add([i], x, 'REPLACE')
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
