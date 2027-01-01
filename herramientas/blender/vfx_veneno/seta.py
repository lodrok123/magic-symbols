# La seta venenosa (lámina docs/conceptos/chaman_druida/lamina_seta.png), modelada a 1 u de alto: el juego la escala entera.
#   seta_pie, seta_pie_marchito · seta_sombrero, seta_sombrero_quemado, seta_sombrero_marchito (objetos «copa» y «laminas») · seta_mota
# Las medidas del sombrero (PERFIL_*) son las MISMAS que usa SetaVenenoVfx para colocar las motas.
import math
import random
from mathutils import Vector
import comun as c

PERFIL_PIE = [(0.0, 0.0), (0.17, 0.0), (0.225, 0.035), (0.228, 0.095), (0.195, 0.175), (0.162, 0.28), (0.150, 0.41), (0.152, 0.53), (0.170, 0.63), (0.200, 0.685), (0.16, 0.74)]
PERFIL_CUPULA = [(0.515, 0.490), (0.548, 0.520), (0.556, 0.585), (0.535, 0.675), (0.488, 0.775), (0.412, 0.872), (0.305, 0.948), (0.165, 0.992), (0.0, 1.0)]
PERFIL_LABIO = [(0.435, 0.530), (0.458, 0.496), (0.488, 0.482)]
PERFIL_LAMINAS = [(0.15, 0.735), (0.22, 0.718), (0.30, 0.675), (0.375, 0.610), (0.440, 0.527)]
SITIOS_MOTA = [(6.0, 0.91, 0.145), (-66.0, 0.36, 0.092), (42.0, 0.34, 0.105), (14.0, 0.56, 0.034), (-34.0, 0.56, 0.060), (82.0, 0.44, 0.080), (-128.0, 0.70, 0.062), (122.0, 0.72, 0.055), (180.0, 0.45, 0.09)]
CAE_BORDE = 0.15

MORADO = c.hexa('6a2c6e')
MORADO_HONDO = c.hexa('3a1446')
MORADO_CLARO = c.hexa('9a4f8e')
MOTEADO = c.hexa('b98fae')
CREMA = c.hexa('e8d6ac')
CREMA_SOMBRA = c.hexa('a98a68')
TIERRA = c.hexa('4a3022')
LAMINA = c.hexa('c9d457')
LAMINA_HONDA = c.hexa('5e6a22')


def _catmull(p0, p1, p2, p3, t):
    return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t)


def suaviza(perfil, n):
    pts = [Vector(p) for p in perfil]
    r = []
    for k in range(len(pts) - 1):
        for j in range(n):
            q = _catmull(pts[max(k - 1, 0)], pts[k], pts[k + 1], pts[min(k + 2, len(pts) - 1)], j / n)
            q.x = max(q.x, 0.0)
            r.append(q)
    r.append(pts[-1])
    return r


def en_cupula(az_grados, u):
    """(punto, normal) de la copa en Blender: az desde +Z de Godot (= -Y de Blender)."""
    n = len(PERFIL_CUPULA) - 2
    f = min(max(u, 0.0), 0.999) * n + 1.0
    k = min(int(f), len(PERFIL_CUPULA) - 2)
    p = Vector(PERFIL_CUPULA[k]).lerp(Vector(PERFIL_CUPULA[k + 1]), f - k)
    t = (Vector(PERFIL_CUPULA[k + 1]) - Vector(PERFIL_CUPULA[max(k - 1, 0)])).normalized()
    nr = Vector((t.y, -t.x))
    a = math.radians(az_grados)
    d = Vector((math.sin(a), -math.cos(a), 0.0))
    return d * p.x + Vector((0, 0, p.y)), (d * nr.x + Vector((0, 0, nr.y))).normalized()


def _malla_torno(nombre, filas, n, fn):
    """filas = [(radio, altura)]; fn(a, k, radio, z) -> (radio, z). `a` es el ángulo de Blender."""
    verts, caras = [], []
    for k, p in enumerate(filas):
        for i in range(n):
            a = i / n * c.TAU
            r, z = fn(a, k, p.x, p.y)
            verts.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
    for k in range(len(filas) - 1):
        for i in range(n):
            a, b = k * n + i, k * n + (i + 1) % n
            caras.append((a, b, b + n, a + n))
    return c.objeto(nombre, verts, caras)


def _ang(a, b):
    return (a - b + math.pi) % c.TAU - math.pi


def _arrugas(a, r, z):
    """0..1: hondura de la arruga radial en este punto (13 pliegues desiguales que serpentean)."""
    torc = a + 0.10 * math.sin(a * 3 + 1.3) + 0.08 * math.sin(r * 14 + a * 4) + 0.20 * c.ruido((r * 6, a * 2, z * 6))
    x = torc * 17.0 / c.TAU
    ident = math.floor(x + 0.5) % 17
    az = (math.sin(ident * 12.9898 + 4.1) * 43758.5453) % 1.0
    ancho = 0.16 + 0.22 * az
    s = max(1.0 - abs(x - math.floor(x + 0.5)) / ancho, 0.0)
    nace = c.suave(0.06 + 0.12 * az, 0.30 + 0.12 * az, r)
    return s * s * nace * (0.45 + 0.75 * az)


# ------------------------------------------------------------------ sombrero ------------------------------------------------------------------
def _copa(estado):
    filas = suaviza(PERFIL_LABIO + PERFIL_CUPULA, 7)
    n = 150
    crater = []
    for az, u, r in SITIOS_MOTA:
        p, nn = en_cupula(az, u)
        crater.append((p, r))
    hondo = []          # arruga por vértice, para pintar
    delante = -math.pi / 2          # -Y

    def fn(a, k, r, z):
        borde = c.suave(0.70, 0.49, z)          # 1 en el borde, 0 arriba
        ar = _arrugas(a, r, z)
        hondo.append(ar)
        onda = 0.045 * math.sin(a * 5 + 0.7) + 0.028 * math.sin(a * 9 + 2.0) + 0.04 * c.ruido((math.cos(a) * 2.5, math.sin(a) * 2.5, 3.0))
        r2 = r * (1.0 + onda * borde)
        z2 = z + borde * (0.022 * math.sin(a * 7 + 1.0) + 0.018 * math.sin(a * 4 + 3.0))
        esc = 1.0 - 0.050 * ar * min(r / 0.2, 1.0)
        r2 *= esc
        z2 = 0.60 + (z2 - 0.60) * (esc if z2 > 0.6 else 1.0)
        # lomos blandos de cuero
        k_r = 1.0 + 0.030 * c.ruido((math.cos(a) * r * 7, math.sin(a) * r * 7, z * 7))
        r2 *= k_r
        if estado == 'marchito':
            dl = c.suave(0.35, 0.97, math.cos(_ang(a, delante)))
            fuera = c.suave(0.20, 0.53, r)
            ola = 0.55 * math.sin(a * 7 + 0.6) + 0.45 * math.sin(a * 4 + 2.1)
            pl = _arrugas(a + 0.2, r, z + 0.3)
            r2 *= 1.0 - 0.13 * ar * min(r / 0.2, 1.0) - 0.07 * pl * fuera
            z2 -= fuera * CAE_BORDE * (1.0 - dl) + 0.055 * ar * min(r / 0.2, 1.0)
            z2 += fuera * fuera * (0.055 * ola + 0.10 * dl)
        if estado == 'quemado':
            g = c.ruido((math.cos(a) * r * 9, math.sin(a) * r * 9, z * 9 + 5))
            r2 *= 1.0 + 0.11 * g
            z2 += 0.035 * g - 0.02 * borde * abs(math.sin(a * 11))
        return r2, z2
    ob = _malla_torno('copa', filas, n, fn)
    me = ob.data
    # cráteres: la carne sube en un labio alrededor de cada verruga y se hunde debajo
    me.update()
    nn = [v.normal.copy() for v in me.vertices]
    labio = [0.0] * len(me.vertices)
    for i, v in enumerate(me.vertices):
        for p, r in crater:
            d = (v.co - p).length / r
            if d < 1.8:
                sube = math.exp(-((d - 1.18) / 0.20) ** 2)
                v.co += nn[i] * (0.20 * r * sube - 0.16 * r * c.suave(1.05, 0.55, d))
                labio[i] = max(labio[i], sube)
    # roturas: un borde con mellas en V (el canto se lleva hasta el límite: sale dentado limpio, no en escalera)
    def limite(a):
        if estado == 'marchito':
            lim = 0.585 + 0.012 * c.ruido((a * 9, 1, 1))
            for centro, hond, ancho in ((-0.95, 0.12, 0.26), (-2.75, 0.09, 0.20), (1.2, 0.10, 0.22), (2.55, 0.06, 0.14)):
                lim -= hond * max(1.0 - abs(_ang(a, centro)) / ancho, 0.0)
            return lim
        lim = 0.555 + 0.035 * c.ruido((a * 7, 7, 1)) + 0.02 * c.ruido((a * 17, 9, 1))
        for centro, hond, ancho in ((-1.2, 0.20, 0.46), (-2.6, 0.13, 0.28), (0.3, 0.15, 0.34), (2.0, 0.11, 0.3), (-0.3, 0.07, 0.16)):
            lim -= hond * max(1.0 - abs(_ang(a, centro)) / ancho, 0.0)
        return lim

    if estado != 'sano':
        import bmesh
        fuera = []
        for v in me.vertices:
            a = math.atan2(v.co.y, v.co.x)
            rr = math.hypot(v.co.x, v.co.y)
            lim = limite(a)
            fuera.append(rr > lim)
            if rr > lim:
                v.co.x *= lim / rr
                v.co.y *= lim / rr
                v.co.z += (rr - lim) * 0.9
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        sobran = [f for f in bm.faces if all(fuera[v.index] for v in f.verts)]
        bmesh.ops.delete(bm, geom=sobran, context='FACES')
        bm.to_mesh(me)
        bm.free()
        me.update()
    oc = c.ao(ob, 0.10)
    az_h = hondo if len(hondo) == len(me.vertices) else [_arrugas(math.atan2(v.co.y, v.co.x), math.hypot(v.co.x, v.co.y), v.co.z) for v in me.vertices]

    def color(i, co, nor):
        r = math.hypot(co.x, co.y)
        a = math.atan2(co.y, co.x)
        ar = az_h[i]
        manchas = c.ruido((co.x * 5.0, co.y * 5.0, co.z * 5.0))
        col = c.mezcla(MORADO, MORADO_CLARO, c.suave(0.05, 0.55, manchas) * 0.55)
        col = c.mezcla(col, MORADO_HONDO, c.suave(0.0, -0.45, manchas) * 0.6)
        col = c.mezcla(col, MORADO_HONDO, ar * 1.1)
        veta = c.ruido((a * 14.0, r * 3.0, 2.0))
        col = c.mezcla(col, MORADO_HONDO, c.suave(0.18, 0.45, veta) * 0.35)
        col = c.mezcla(col, MORADO_CLARO, c.suave(0.56, 0.50, co.z) * 0.8)          # borde grueso, más claro
        pecas = c.ruido((co.x * 34.0, co.y * 34.0, co.z * 34.0))
        col = c.mezcla(col, MOTEADO, c.suave(0.50, 0.68, pecas) * 0.55)
        col = c.mezcla(col, MORADO_CLARO * 1.12, labio[i] * 0.8)
        for p, rr in crater:
            d = (co - p).length / rr
            col = c.mezcla(col, MORADO_HONDO * 0.55, c.suave(1.08, 0.82, d))
        o = oc[i]
        if estado == 'marchito':
            pardo = c.hexa('7a5a3c') * (0.85 + 0.3 * manchas)
            pardo = c.mezcla(pardo, c.hexa('3c2a1c'), ar * 1.2)
            pardo = c.mezcla(pardo, c.hexa('9a7c56'), c.suave(0.57, 0.50, co.z) * 0.6 + labio[i] * 0.5)
            col = c.mezcla(pardo, c.hexa('2a1c14'), c.suave(0.4, 0.62, c.ruido((co.x * 11, co.y * 11, co.z * 11))) * 0.6)
        if estado == 'quemado':
            col = c.mezcla(c.hexa('1a1012'), c.hexa('4a2a24'), c.suave(-0.2, 0.55, manchas) * 0.8 + labio[i] * 0.4)
            col = c.mezcla(col, c.hexa('080505'), ar * 1.2)
        return (col.x, col.y, col.z, o)
    c.colorea(ob, color)
    c.uvs(ob, lambda i: (math.atan2(me.vertices[i].co.y, me.vertices[i].co.x) / c.TAU + 0.5, me.vertices[i].co.z))
    return ob


def _punto_laminas(u):
    f = suaviza(PERFIL_LAMINAS, 6)
    x = u * (len(f) - 1)
    k = min(int(x), len(f) - 2)
    return f[k].lerp(f[k + 1], x - k)


def _laminas(estado):
    """Láminas de verdad: hojas finas que cuelgan del techo del sombrero, del pie al borde (largas y cortas alternas)."""
    rng = random.Random(9)
    verts, caras, cols = [], [], []

    def anade(p, col, sombra=1.0):
        verts.append(p)
        cols.append((col.x, col.y, col.z, sombra))
        return len(verts) - 1

    base = c.hexa('c9d457')
    honda = c.hexa('46521a')
    if estado == 'marchito':
        base, honda = c.hexa('5a3e28'), c.hexa('160d08')
    if estado == 'quemado':
        base, honda = c.hexa('6a2410'), c.hexa('150806')
    delante = -math.pi / 2

    def deforma(p, a):
        # el borde del sombrero ondula: las láminas van por dentro de él (si no, asoman en triángulos lima al hincharse)
        r0 = math.hypot(p.x, p.y)
        f = c.suave(0.20, 0.44, r0)
        onda = 0.045 * math.sin(a * 5 + 0.7) + 0.028 * math.sin(a * 9 + 2.0) + 0.04 * c.ruido((math.cos(a) * 2.5, math.sin(a) * 2.5, 3.0))
        enc = (1.0 + min(onda, 0.0) * f) * (1.0 - 0.075 * f)
        p.x *= enc
        p.y *= enc
        p.z += f * (max(0.022 * math.sin(a * 7 + 1.0) + 0.018 * math.sin(a * 4 + 3.0), 0.0) + 0.016)
        if estado != 'marchito':
            return p
        r = math.hypot(p.x, p.y)
        dl = c.suave(0.35, 0.97, math.cos(_ang(a, delante)))
        fuera = c.suave(0.20, 0.53, r)
        ola = 0.55 * math.sin(a * 7 + 0.6) + 0.45 * math.sin(a * 4 + 2.1)
        p.z += -fuera * CAE_BORDE * (1.0 - dl) + fuera * fuera * (0.055 * ola + 0.10 * dl)
        return p
    # el techo (entre láminas, en sombra)
    n = 96
    filas = suaviza(PERFIL_LAMINAS, 4)
    ini = len(verts)
    for k, q in enumerate(filas):
        for i in range(n):
            a = i / n * c.TAU
            anade(deforma(Vector((math.cos(a) * q.x, math.sin(a) * q.x, q.y + 0.004)), a), honda, 0.8 - 0.3 * (k / len(filas)))
    for k in range(len(filas) - 1):
        for i in range(n):
            a0, b0 = ini + k * n + i, ini + k * n + (i + 1) % n
            caras.append((a0, a0 + n, b0 + n, b0))
    total = 66
    pasos = 12
    for j in range(total):
        a = j / total * c.TAU + rng.uniform(-0.025, 0.025)
        corta = j % 2 == 1
        u0 = 0.52 + rng.uniform(-0.08, 0.08) if corta else 0.0
        hond = rng.uniform(0.045, 0.072) * (0.7 if corta else 1.0)
        tono = rng.uniform(0.85, 1.12)
        ini = len(verts)
        for i in range(pasos + 1):
            t = i / pasos
            u = u0 + (1.0 - u0) * t
            q = _punto_laminas(u)
            panza = math.sin(math.pi * min(max(t * 0.9 + 0.05, 0.0), 1.0)) ** 0.7
            aa = a + 0.018 * math.sin(t * 7.0 + j)
            d = Vector((math.cos(aa), math.sin(aa), 0.0))
            lado = Vector((-math.sin(aa), math.cos(aa), 0.0))
            arriba = d * q.x + Vector((0, 0, q.y + 0.006))
            abajo = d * q.x + Vector((0, 0, q.y - hond * panza))
            g = 0.0075
            anade(deforma(arriba + lado * g, aa), honda * tono, 0.75)
            anade(deforma(abajo + lado * g * 0.35, aa), base * tono, 1.0)
            anade(deforma(abajo - lado * g * 0.35, aa), base * tono, 1.0)
            anade(deforma(arriba - lado * g, aa), honda * tono, 0.75)
        for i in range(pasos):
            p = ini + i * 4
            for s in range(3):
                caras.append((p + s, p + s + 1, p + s + 5, p + s + 4))
    ob = c.objeto('laminas', verts, caras, liso=False)
    c.normales_fuera(ob)
    c.colorea(ob, lambda i, co, nn: cols[i])
    c.uvs(ob, lambda i: (math.atan2(verts[i].y, verts[i].x) / c.TAU + 0.5, math.hypot(verts[i].x, verts[i].y)))
    return ob


def sombrero(estado):
    return [_copa(estado), _laminas(estado)]


# ------------------------------------------------------------------ pie ------------------------------------------------------------------
def pie(marchito=False):
    rng = random.Random(5)
    filas = suaviza(PERFIL_PIE, 6)
    n = 72

    def fn(a, k, r, z):
        fibra = 0.5 * math.sin(a * 13 + 3.0 * c.ruido((a * 2, z * 3, 0))) + 0.5 * math.sin(a * 23 + z * 9)
        bulto = c.ruido((math.cos(a) * 3, math.sin(a) * 3, z * 5))
        raiz = c.suave(0.17, 0.0, z)
        dedos = max(math.sin(a * 6 + 1.0), 0.0) ** 2
        r2 = r * (1.0 + 0.035 * fibra + 0.08 * bulto + 0.34 * raiz * dedos)
        return r2, z + 0.008 * bulto
    obs = [_malla_torno('pie', filas, n, fn)]
    # raicillas que se meten en el suelo
    for i in range(7):
        a = i / 7 * c.TAU + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        lado = Vector((-d.y, d.x, 0))
        largo = rng.uniform(0.32, 0.46)
        pts = c.bezier(d * 0.17 + Vector((0, 0, 0.075)), d * 0.26 + Vector((0, 0, 0.055)),
                       d * (largo * 0.8) + lado * rng.uniform(-0.08, 0.08) + Vector((0, 0, 0.030)), d * largo + lado * rng.uniform(-0.1, 0.1) + Vector((0, 0, -0.004)), 9)
        obs.append(c.tubo('raiz', pts, [0.038 * (1.0 - k / 9.5) + 0.004 for k in range(10)], 7))
    # terrones
    terrones = []
    for i in range(26):
        a = rng.uniform(0, c.TAU)
        r = rng.uniform(0.19, 0.34)
        s = rng.uniform(0.012, 0.038)
        terrones.append((Vector((math.cos(a) * r, math.sin(a) * r, s * 0.35)), s))
    tierra = c.bolas('tierra', terrones, sub=1)
    for v in tierra.data.vertices:
        v.co += Vector((c.ruido(v.co, 40), c.ruido(v.co + Vector((3, 0, 0)), 40), c.ruido(v.co + Vector((0, 3, 0)), 40))) * 0.012
    for p in tierra.data.polygons:
        p.use_smooth = False
    # el velo: un anillo de gasa rasgada bajo el sombrero
    nv = 96
    verts, caras = [], []
    for k in range(6):
        t = k / 5
        for i in range(nv):
            a = i / nv * c.TAU
            jiron = 0.5 + 0.5 * math.sin(a * 11 + 2.0 * math.sin(a * 3))
            largo = 0.05 + 0.075 * jiron ** 2 + 0.02 * c.ruido((a * 7, 4, 1))
            r = 0.158 + 0.075 * t ** 0.8 + 0.012 * math.sin(a * 17) * t
            z = 0.585 - largo * t * t - 0.012 * t + 0.008 * math.sin(a * 9) * t
            verts.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
    for k in range(5):
        for i in range(nv):
            a, b = k * nv + i, k * nv + (i + 1) % nv
            caras.append((a, a + nv, b + nv, b))
    velo = c.objeto('velo', verts, caras)
    n_pie = sum(len(o.data.vertices) for o in obs)
    n_tierra = len(tierra.data.vertices)
    ob = c.junta('pie', obs + [tierra, velo])
    oc = c.ao(ob, 0.10)

    def color(i, co, nor):
        a = math.atan2(co.y, co.x)
        z = co.z
        es_tierra = n_pie <= i < n_pie + n_tierra
        es_velo = i >= n_pie + n_tierra
        veta = c.ruido((a * 11.0, z * 2.5, 0.0))
        col = c.mezcla(CREMA, CREMA_SOMBRA, c.suave(0.05, 0.45, veta) * 0.75 + c.suave(-0.1, -0.5, veta) * 0.2)
        col = c.mezcla(col, c.hexa('fbf0d0'), c.suave(0.2, 0.5, c.ruido((a * 23.0, z * 4.0, 7.0))) * 0.5)
        col = c.mezcla(col, c.hexa('9a8a4a'), c.suave(0.52, 0.66, z) * 0.45)
        col = c.mezcla(col, c.hexa('8a6440'), c.suave(0.22, 0.02, z + 0.06 * c.ruido((co.x * 20, co.y * 20, z * 20))))
        col = c.mezcla(col, TIERRA, c.suave(0.30, 0.55, c.ruido((co.x * 26, co.y * 26, z * 26))) * c.suave(0.28, 0.06, z))
        if es_tierra:
            col = c.mezcla(TIERRA * 0.7, TIERRA * 1.35, c.ruido((co.x * 30, co.y * 30, z * 30)) + 0.5)
        if es_velo:
            col = c.mezcla(c.hexa('d9c99a'), c.hexa('a8905e'), c.suave(0.56, 0.48, z) + c.suave(0.1, 0.5, veta) * 0.4)
        o = oc[i] * (1.0 if es_velo else 1.0 - 0.45 * c.suave(0.52, 0.70, z))
        if marchito:
            col = c.mezcla(c.hexa('8a6c46'), c.hexa('46301e'), c.suave(-0.1, 0.45, veta) + c.suave(0.2, 0.0, z) * 0.6)
            if es_tierra:
                col = TIERRA * 0.8
        return (col.x, col.y, col.z, o)
    c.colorea(ob, color)
    c.uvs(ob, lambda i: (math.atan2(ob.data.vertices[i].co.y, ob.data.vertices[i].co.x) / c.TAU + 0.5, ob.data.vertices[i].co.z))
    if marchito:
        for i, v in enumerate(ob.data.vertices):
            if i < n_pie or i >= n_pie + n_tierra:
                z = v.co.z
                a = math.atan2(v.co.y, v.co.x)
                canal = max(math.sin(a * 9 + 2 * c.ruido((a, z * 7, 0))), 0.0)
                k = 1.0 - 0.14 * canal * c.suave(0.05, 0.3, z)
                v.co.x *= k
                v.co.y *= k
                v.co.x += 0.055 * c.suave(0.15, 0.75, z) ** 2
    return [ob]


# ------------------------------------------------------------------ mota (verruga) ------------------------------------------------------------------
def mota():
    """Verruga de radio 1: cúpula algo achatada (se modela así, no se aplasta en el juego), granulada, con su punto de luz pintado."""
    rng = random.Random(17)
    lista = [(Vector((0, 0, -0.25)), 0.86), (Vector((0, 0, -0.02)), 0.74)]
    for i in range(7):
        a = rng.uniform(0, c.TAU)
        e = rng.uniform(0.3, 1.1)
        d = Vector((math.cos(a) * math.sin(e), math.sin(a) * math.sin(e), math.cos(e) * 0.75))
        lista.append((d * 0.66 + Vector((0, 0, -0.08)), rng.uniform(0.14, 0.24)))
    ob = c.bolas('mota', lista)
    c.funde(ob, 0.07, alisa=2, tris=1100)
    for v in ob.data.vertices:
        if v.co.z < -0.35:
            v.co.z = -0.35 + (v.co.z + 0.35) * 0.3

    def color(i, co, nor):
        alt = c.suave(-0.4, 0.75, co.z)
        col = c.mezcla(c.hexa('5f8a0c'), c.hexa('c4ee1c'), alt)
        col = c.mezcla(col, c.hexa('eaff6a'), c.suave(0.45, 0.8, co.z))
        col = c.mezcla(col, c.hexa('7da812'), c.suave(0.15, 0.55, c.ruido((co.x * 3.5, co.y * 3.5, co.z * 3.5))) * 0.55)
        brillo = (co - Vector((-0.28, -0.34, 0.62))).length
        col = c.mezcla(col, c.hexa('f8ffc8'), c.suave(0.34, 0.14, brillo))
        return (col.x, col.y, col.z, 1.0)
    c.colorea(ob, color)
    return [ob]


PIEZAS = {
    'seta_pie': (lambda: pie(False), False),
    'seta_pie_marchito': (lambda: pie(True), False),
    'seta_sombrero': (lambda: sombrero('sano'), False),
    'seta_sombrero_quemado': (lambda: sombrero('quemado'), False),
    'seta_sombrero_marchito': (lambda: sombrero('marchito'), False),
    'seta_mota': (mota, False),
}
