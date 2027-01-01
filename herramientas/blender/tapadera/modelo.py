# La tapadera del goblin (lámina «La tapadera del sumiciu», paneles 02 y 03): construye, pinta, hornea un atlas y exporta el GLB.
#   blender --background --factory-startup --python herramientas/blender/tapadera/modelo.py -- <ruta.glb> [muestras] [resolución]
# Se construye en coordenadas de Godot (Y arriba, +Z la cara) y al final se gira a las de Blender; el exportador lo devuelve.
import os
import tempfile
import bpy
import bmesh
import math
import os
import random
import sys
import time

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.path.insert(0, os.path.join(os.path.dirname(AQUI), 'bosque03'))
sys.dont_write_bytecode = True
from mathutils import Matrix, Vector, noise
from mathutils.geometry import delaunay_2d_cdt
import pintura
from medidas import *

ARG = sys.argv[sys.argv.index("--") + 1:]
SALIDA = ARG[0]
MUESTRAS = int(ARG[1]) if len(ARG) > 1 else 24
RES = int(ARG[2]) if len(ARG) > 2 else 2048
ATRIBUTOS = ('hollin', 'brillo', 'hondo', 'filo', 'oscuro', 's', 'sombra', 'oxido', 'golpe', 'cresta')
RND = random.Random(11)
OBS = []
IMAGEN = None
IMAGEN_N = None
V = Vector


def liso(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def mete(bm, parte, mat, attrs=None, suave=40.0):
    """Cierra un sólido: atributos (dict nombre -> función(co) o número) y lo apunta a su malla final."""
    bm.normal_update()
    for e in bm.edges:
        e.smooth = len(e.link_faces) != 2 or e.calc_face_angle(0.0) < math.radians(suave)
    for f in bm.faces:
        f.smooth = True
    attrs = attrs or {}
    me = bpy.data.meshes.new('s')
    cos = [v.co.copy() for v in bm.verts]
    bm.to_mesh(me)
    bm.free()
    a = me.attributes.new('lp', 'FLOAT_VECTOR', 'POINT')
    desf = V((RND.uniform(-9, 9), RND.uniform(-9, 9), RND.uniform(-9, 9))) if mat not in ('cobre', 'cerco', 'cobre_d', 'madera', 'saco') else V((0, 0, 0))
    for i, c in enumerate(cos):
        a.data[i].vector = c + desf
    for n in ATRIBUTOS:
        d = me.attributes.new(n, 'FLOAT', 'POINT')
        f = attrs.get(n, 0.0)
        for i, c in enumerate(cos):
            d.data[i].value = f(c) if callable(f) else f
    ob = bpy.data.objects.new('s', me)
    me.materials.append(pintura.material(mat, IMAGEN))
    ob['parte'] = parte
    bpy.context.scene.collection.objects.link(ob)
    OBS.append(ob)
    return ob


# ------------------------------------------------------------------------------------------------ disco
def dang(a, b):
    return (a - b + 180.0) % 360.0 - 180.0


def abolla_en(th):
    """(corrimiento radial, hundimiento) del rulo en el ángulo th, con los quiebros apenas redondeados."""
    def en(a_):
        for tramo in MORDISCOS:
            for (a, pa, ha), (b, pb, hb) in zip(tramo, tramo[1:]):
                t = a_ % 360.0
                for q in (t, t - 360.0):
                    if min(a, b) <= q <= max(a, b):
                        k = (q - a) / (b - a)
                        return pa + (pb - pa) * k, ha + (hb - ha) * k
        return 0.0, 0.0
    v = [en(th - 1.6), en(th), en(th), en(th + 1.6)]
    meneo = noise.noise(V((math.cos(math.radians(th)) * 7, math.sin(math.radians(th)) * 7, 2.0))) * 0.0045
    return 1.25 * sum(q[0] for q in v) / 4 + meneo, 1.9 * sum(q[1] for q in v) / 4


def muesca_en(th):
    return sum(h * max(0.0, 1.0 - abs(dang(th, a)) / s) for a, s, h in MUESCAS)


# ---------------- golpes de martillo: cuencos cóncavos irregulares y solapados; gana el más hondo, así quedan aristas entre uno y otro
def _siembra():
    r_ = random.Random(29)
    sal, paso, fila, y = [], 0.031, 0, -RY
    while y <= RY:
        x = -RX + (paso / 2 if fila % 2 else 0.0)
        while x <= RX:
            sal.append((x + r_.uniform(-0.009, 0.009), y + r_.uniform(-0.009, 0.009), r_.uniform(0.019, 0.028), r_.uniform(0.0022, 0.0042)))
            x += paso
        y += paso * 0.87
        fila += 1
    return sal


GOLPES = _siembra()


def fuerza_golpe(x, y):
    """Dónde pega el martillo: flojo junto al cerco y en el reborde, y nada bajo lo que va remachado encima."""
    r = rho(x, y)
    k = 1.0
    cerco_ = abs(math.hypot(x - 0.001, (y - 0.001) / 0.985) - CERCO_R)
    k *= 0.20 + 0.80 * liso(0.006, 0.028, cerco_)
    k *= 1.0 - 0.45 * liso(0.66, 0.74, r)
    k *= 1.0 - 0.35 * liso(0.84, 0.90, r)
    k *= 1.0 - liso(0.972, 0.995, r)
    for cx, cy in REMACHES:
        k *= liso(0.015, 0.031, math.hypot(x - cx, y - cy))
    for cx, cy in ASA_PIES:
        k *= liso(0.028, 0.044, math.hypot(x - cx, y - cy))
    k *= 1.0 - liso(-0.012, 0.002, dentro_poli(x, y, CHAPA))
    return k


def martillo(x, y):
    """(z que baja, fondo del golpe 0..1, arista entre golpes 0..1)."""
    k = fuerza_golpe(x, y)
    if k <= 0.0:
        return 0.0, 0.0, 0.0
    wx = x + noise.noise(V((x * 45, y * 45, 3.0))) * 0.0045
    wy = y + noise.noise(V((x * 45, y * 45, 11.0))) * 0.0045
    a = b = 0.0
    for cx, cy, rad, h in GOLPES:
        dx, dy = wx - cx, wy - cy
        if abs(dx) < rad and abs(dy) < rad:
            q = (dx * dx + dy * dy) / (rad * rad)
            if q < 1.0:
                v = -h * (1.0 - q)
                if v < a:
                    a, b = v, a
                elif v < b:
                    b = v
    fondo = min(1.0, -a / 0.0036)
    arista = max(0.0, 1.0 - (b - a) / 0.00065) if a < 0.0 else 1.0
    return a * k, fondo * k, arista * k


def punto_disco(th, r, z, es_fuera=True):
    """Punto del perfil (radio normalizado r, altura z) en el ángulo th: labio mordido, silueta limpia y un martillado muy leve."""
    corre, hunde = abolla_en(th)
    if es_fuera:
        peso = liso(0.755, 0.835, r) * (1.0 - liso(0.870, 0.990, r))     # se corre el rulo entero, con su canal
        z -= hunde * math.exp(-((r - 0.905) / 0.052) ** 2)
    else:
        peso = 0.35 * liso(0.76, 0.855, r) * (1.0 - liso(0.875, 0.975, r))
        z += 0.0
    r2 = r + corre * peso
    r2 -= muesca_en(th) * liso(0.90, 1.0, r)
    t = math.radians(th)
    x, y = math.cos(t) * r2 * RX, math.sin(t) * r2 * RY
    z += noise.noise(V((x * 38, y * 38, 1.7))) * 0.0009 + noise.noise(V((x * 90, y * 90, 4.0))) * 0.0004
    if es_fuera:
        z += martillo(x, y)[0]
    return V((x, y, z))


def hondo_en(x, y):
    """(hundimiento en z, oscuridad 0-1, labio claro 0-1) de las abolladuras."""
    dz = osc = labio = 0.0
    for (cx, cy), rad, h in ABOLLADURAS:
        d = math.hypot(x - cx, y - cy) / rad
        d *= 1.0 + noise.noise(V((x * 90, y * 90, 9.0))) * 0.28
        if d < 2.0:
            dz += h * max(0.0, 1.0 - d * d) ** 1.0
            osc = max(osc, (1.0 - liso(0.50, 1.12, d)) * (0.70 + 0.30 * liso(-0.5, 0.7, (y - cy) / rad)))
            abajo = liso(-0.3, 0.8, -((y - cy) - (x - cx) * 0.3) / rad)
            labio = max(labio, math.exp(-((d - 1.08) / 0.2) ** 2) * (0.25 + 0.75 * abajo))
    return dz, osc, labio


def dentro_poli(x, y, poli):
    """Distancia con signo al contorno (positiva dentro)."""
    d, dentro = 9.0, False
    n = len(poli)
    for i in range(n):
        ax, ay = poli[i]
        bx, by = poli[(i + 1) % n]
        ex, ey = bx - ax, by - ay
        t = max(0.0, min(1.0, ((x - ax) * ex + (y - ay) * ey) / (ex * ex + ey * ey + 1e-12)))
        d = min(d, math.hypot(x - ax - ex * t, y - ay - ey * t))
        if (ay > y) != (by > y) and x < ax + (y - ay) / (by - ay) * ex:
            dentro = not dentro
    return d if dentro else -d


def a_hollin(c):
    return max(0.0, min(1.0, 0.5 + dentro_poli(c.x, c.y, HOLLIN) / 0.042)) if c.y < 0.06 else 0.0


def a_brillo(c):
    """Dónde se juntan las escamas doradas: arriba de la cúpula, y cada vez más sueltas hacia abajo."""
    def g(px, rx, ry):
        x, y = p2(*px)
        return math.exp(-(((c.x - x) / rx) ** 2 + ((c.y - y) / ry) ** 2))
    v = max(1.0 * g((735, 300), 0.062, 0.052), 0.50 * g((715, 340), 0.110, 0.085), 0.24 * g((560, 735), 0.065, 0.045), 0.18 * g((600, 170), 0.11, 0.035))
    for (cx, cy), rad, f in BRILLOS_CANTO:
        v = max(v, 0.6 * f * math.exp(-(((c.x - cx) / rad) ** 2 + ((c.y - cy) / rad) ** 2)))
    return v


def dist_linea(x, y, linea):
    d = 9.0
    for (ax, ay), (bx, by) in zip(linea, linea[1:]):
        ex, ey = bx - ax, by - ay
        t = max(0.0, min(1.0, ((x - ax) * ex + (y - ay) * ey) / (ex * ex + ey * ey + 1e-12)))
        d = min(d, math.hypot(x - ax - ex * t, y - ay - ey * t))
    return d


def a_sombra(c):
    """Sombra de contacto pintada bajo lo que va pegado al disco (gira con la pieza)."""
    x, y = c.x, c.y
    v = 0.0
    for rx, ry in REMACHES:
        v = max(v, 1.0 - liso(0.013, 0.025, math.hypot(x - rx, y + 0.0035 - ry)))
    linea = [a for a, _ in ASA]
    v = max(v, (1.0 - liso(0.016, 0.040, dist_linea(x, y + 0.012, linea))) * 0.95)
    for px, py in ASA_PIES:
        v = max(v, 1.0 - liso(0.025, 0.040, math.hypot(x - px, y + 0.005 - py)))
    d = dentro_poli(x - 0.003, y - 0.005, CHAPA)
    v = max(v, 1.0 - liso(0.0, 0.017, -d))
    v = max(v, (1.0 - liso(0.045, 0.085, math.hypot(x - KNOT.x - 0.008, y - KNOT.y + 0.012))) * 0.9)
    for poli, f in ((COLA_CORTA, 0.75), (COLA_LARGA, 0.6)):
        q = [p2(u, w) for u, w in poli]
        v = max(v, (1.0 - liso(0.0, 0.018, -dentro_poli(x - 0.008, y + 0.006, q))) * f)
    return min(1.0, v)


def a_sombra_dentro(c):
    x, y = c.x, c.y
    v = 0.0
    xa, ya = pc(ARPILLERA[0], ARPILLERA[1])
    xb, yb = pc(ARPILLERA[2], ARPILLERA[3])
    d = math.hypot(max(xb - x, 0.0, x - xa), max(yb - y, 0.0, y - ya))
    v = max(v, 1.0 - liso(0.0, 0.028, d))
    v = max(v, 1.0 - liso(0.022, 0.050, math.hypot(x - MANGO_X, max(abs(y) - MANGO_L / 2, 0.0))))
    for vc in (377, 840):
        yc = (625.0 - vc) / 340.0 * MANGO_L / 2
        v = max(v, 1.0 - liso(0.022, 0.045, math.hypot(max(abs(x - MANGO_X) - 0.05, 0.0), y - yc)))
    v = max(v, 1.0 - liso(0.0, 0.022, -dentro_poli(x, y, CHAPA_D)))
    return min(1.0, v)


def muestrea(perfil, pasos):
    """Densifica el perfil: `pasos` puntos repartidos por longitud."""
    largos = [math.hypot((b[0] - a[0]) * RX, b[1] - a[1]) for a, b in zip(perfil, perfil[1:])]
    tot = sum(largos)
    sal = []
    for (a, b), L in zip(zip(perfil, perfil[1:]), largos):
        k = max(1, int(round(pasos * L / tot)))
        for i in range(k):
            sal.append((a[0] + (b[0] - a[0]) * i / k, a[1] + (b[1] - a[1]) * i / k))
    sal.append(perfil[-1])
    return sal


def disco():
    N = 360
    fuera = muestrea(PERFIL_F, 112)
    corte = next(i for i, (r, _) in enumerate(PERFIL_D) if r <= 0.8626)
    canto_d = muestrea(PERFIL_D[:corte + 1], 14)
    suelo = muestrea(PERFIL_D[corte:], 22)
    for tramo, mat, es_fuera in ((fuera, 'cobre', True), (canto_d, 'cobre', False), (suelo, 'cobre_d', False)):
        bm = bmesh.new()
        capa = bm.faces.layers.float.new('arista')
        anillos, datos = [], {}
        for r, z in tramo:
            if r < 1e-6:
                v = bm.verts.new((0, 0, z))
                datos[v] = (0.0, r, 0.0)
                anillos.append([v])
                continue
            an = []
            for i in range(N):
                p = punto_disco(360.0 * i / N, r, z, es_fuera)
                hz, osc, labio = hondo_en(p.x, p.y)
                if es_fuera:
                    if hz > 0.0:                                   # hoyo: nunca atraviesa la cara de dentro
                        dentro_ = max(-0.020, z_dentro(p.x, p.y) - hz * 0.9)
                        p.z = max(p.z - hz, min(p.z, dentro_ + 0.0030))
                else:
                    p.z = max(-0.020, p.z - hz * 0.9)
                    osc = labio = 0.0
                v = bm.verts.new(p)
                datos[v] = (osc, r, labio)
                an.append(v)
            anillos.append(an)
        cos = {tuple(round(k, 6) for k in v.co): d for v, d in datos.items()}
        for k, (a, b) in enumerate(zip(anillos, anillos[1:])):
            r0, r1 = tramo[k][0], tramo[k + 1][0]
            lo, hi = min(r0, r1), max(r0, r1)
            for i in range(N):
                j = (i + 1) % N
                cara = [a[0 if len(a) == 1 else i], b[0 if len(b) == 1 else i], b[0 if len(b) == 1 else j], a[0 if len(a) == 1 else j]]
                unica = []
                for v in cara:
                    if v not in unica:
                        unica.append(v)
                if len(unica) < 3:
                    continue
                f = bm.faces.new(unica)
                t = math.tau * (i + 0.5) / N
                n = noise.noise(V((math.cos(t) * 11, math.sin(t) * 11, 5.0)))
                if mat == 'cobre':
                    if es_fuera and lo >= 0.851 and hi <= 0.884:
                        f[capa] = max(0.62, min(1.0, 0.92 + n * 0.9))              # luz del labio: toda la vuelta, irregular
                    elif es_fuera and lo >= 0.9865:
                        f[capa] = 0.28 + 0.3 * noise.noise(V((math.cos(t) * 3, math.sin(t) * 3, 9.0)))   # canto de fuera, suave
                    elif not es_fuera and lo >= 0.862 and hi <= 0.8825:
                        f[capa] = max(0.35, min(0.9, 0.7 + n * 0.8))               # arista del labio, por dentro
                    elif not es_fuera and lo >= 0.982 and hi <= 0.996:
                        f[capa] = 0.25 + 0.25 * noise.noise(V((math.cos(t) * 3, math.sin(t) * 3, 3.0)))
        dat = lambda c, cos=cos: cos[tuple(round(k, 6) for k in c)]

        def filo(c, dat=dat, es_fuera=es_fuera):
            _, r, labio = dat(c)
            cresta = 0.10 * math.exp(-((r - 0.925) / 0.022) ** 2) if es_fuera and r > 0.86 else 0.0
            if es_fuera and r > 0.84:
                th = math.degrees(math.atan2(c.y / RY, c.x / RX))
                quiebro = min(1.0, abs(abolla_en(th + 2.5)[0] - abolla_en(th - 2.5)[0]) / 0.022)
                cresta = max(cresta, 0.14 * quiebro * math.exp(-((r - 0.875) / 0.022) ** 2))
            return max(labio * 0.60, cresta)

        def oscuro(c, es=es_fuera, m=mat, dat=dat):
            osc, r, labio = dat(c)
            if m == 'cobre_d':
                return min(1.0, liso(0.45, 0.85, r) * 0.75)
            if not es:
                return max(0.28 + 0.25 * liso(0.93, 0.99, r), 0.9 * liso(0.858, 0.864, r) * (1 - liso(0.866, 0.872, r))) if r > 0.858 else 0.0
            # cúpula clara arriba y más honda hacia el escalón; escalón en sombra; banda del reborde viva
            v = 0.20 * liso(0.25, 0.80, r) * (0.55 + 0.45 * liso(0.10, -0.16, c.y))
            v = max(v, 0.10 * liso(0.06, -0.20, c.y))
            cerca = max(math.exp(-(math.hypot(c.x - ax, c.y - ay) / (rad * 1.35)) ** 4) for (ax, ay), rad, _ in ABOLLADURAS[:2])
            v = max(v, 0.58 * liso(0.735, 0.79, r) * (1 - liso(0.805, 0.858, r)) * (1 - 0.65 * cerca))
            sube = liso(0.832, 0.868, r)
            v = v * (1 - sube) + (0.05 + 0.55 * liso(0.945, 0.99, r) + 0.22 * liso(0.05, -0.22, c.y)) * sube
            if r > 0.84:                                   # el rulo, un tono más hondo; la faceta hundida, en sombra
                hunde = abolla_en(math.degrees(math.atan2(c.y / RY, c.x / RX)))[1]
                v = max(v, 0.16, 0.55 * min(1.0, hunde / 0.009) * math.exp(-((r - 0.925) / 0.040) ** 2))
            return min(1.0, v)

        attrs = {'filo': filo, 'oscuro': oscuro, 'hondo': lambda c, dat=dat: dat(c)[0]}
        if es_fuera:
            attrs['hollin'] = a_hollin
            attrs['brillo'] = a_brillo
            attrs['golpe'] = lambda c: martillo(c.x, c.y)[1]
            attrs['cresta'] = lambda c: martillo(c.x, c.y)[2]
            attrs['sombra'] = lambda c, dat=dat: a_sombra(c) if dat(c)[1] < 0.99 else 0.0
        elif mat == 'cobre_d':
            attrs['sombra'] = a_sombra_dentro
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        signo = 1.0 if es_fuera else -1.0
        muestra = [f for f in bm.faces if 0.25 < rho(f.calc_center_median().x, f.calc_center_median().y) < 0.6]
        if not muestra:
            muestra = [f for f in bm.faces if abs(f.normal.z) > 0.9]
        if muestra and sum(f.normal.z for f in muestra) * signo < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        mete(bm, 'metal_tapa', mat, attrs, suave=24.0 if es_fuera else 42.0)


def barrido(puntos, seccion, parte, mat, attrs=None, lados_up=None, cerrado=False, tapas=True, escala=None, suave=40.0, aristas=None):
    """Barre `seccion` [(a, b)] a lo largo de `puntos`; a va según `lado` (= tangente x arriba) y b según `arriba`."""
    ps = [V(p) for p in puntos]
    n = len(ps)
    bm = bmesh.new()
    capa = bm.faces.layers.float.new('arista')
    anillos = []
    info = {}
    for i, p in enumerate(ps):
        o = ps[(i - 1) % n] if (cerrado or i > 0) else p
        q = ps[(i + 1) % n] if (cerrado or i < n - 1) else p
        t = (q - o).normalized()
        up = V(lados_up(i, p) if callable(lados_up) else (lados_up or (0, 0, 1)))
        lado = t.cross(up).normalized()
        arr = lado.cross(t).normalized()
        e = escala(i / max(1, n - 1)) if escala else (1.0, 1.0)
        an = []
        for k, (a, b) in enumerate(seccion):
            v = bm.verts.new(p + lado * a * e[0] + arr * b * e[1])
            info[v] = (i / max(1, n - 1), k)
            an.append(v)
        anillos.append(an)
    m = len(seccion)
    pares = list(zip(anillos, anillos[1:])) + ([(anillos[-1], anillos[0])] if cerrado else [])
    for a, b in pares:
        for k in range(m):
            f = bm.faces.new((a[k], a[(k + 1) % m], b[(k + 1) % m], b[k]))
            if aristas:
                f[capa] = aristas.get(k, 0.0)
    if not cerrado and tapas:
        bm.faces.new(tuple(reversed(anillos[0])))
        bm.faces.new(tuple(anillos[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    tabla = {tuple(round(k, 6) for k in v.co): x for v, x in info.items()}
    at = {}
    for nom, f in (attrs or {}).items():
        at[nom] = (lambda c, f=f: f(*tabla[tuple(round(k, 6) for k in c)], c)) if callable(f) else f
    return mete(bm, parte, mat, at, suave)


def redondeada(w, h, r, k=3):
    """Sección rectangular de w x h con las esquinas redondeadas."""
    sal = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(k + 1):
            a = math.radians(a0 + 90 * i / k)
            sal.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return sal


def seccion(w, h, r, lomo=0.001):
    """Sección de pletina (a = ancho, b = grosor). 0-1 costado +a, 2 canto +a, 3-5 cara, 6 canto -a, 7-8 costado -a, 9-10 espalda."""
    return [(w / 2, -h / 2 + r), (w / 2, h / 2 - r), (w / 2 - r, h / 2), (w / 2 - 2.2 * r, h / 2 + lomo * 0.6), (0.0, h / 2 + lomo),
            (-w / 2 + 2.2 * r, h / 2 + lomo * 0.6), (-w / 2 + r, h / 2), (-w / 2, h / 2 - r), (-w / 2, -h / 2 + r), (-w / 2 + r, -h / 2), (w / 2 - r, -h / 2)]


def catmull(ps, paso=0.006):
    ps = [V(p) for p in ps]
    sal = []
    n = len(ps)
    for i in range(n - 1):
        p0, p1, p2_, p3 = ps[max(i - 1, 0)], ps[i], ps[i + 1], ps[min(i + 2, n - 1)]
        k = max(2, int((p2_ - p1).length / paso))
        for j in range(k):
            t = j / k
            sal.append(0.5 * ((2 * p1) + (p2_ - p0) * t + (2 * p0 - 5 * p1 + 4 * p2_ - p3) * t * t + (3 * p1 - p0 - 3 * p2_ + p3) * t ** 3))
    sal.append(ps[-1])
    return sal


def revol(centro, eje, perfil, parte, mat, lados=20, attrs=None, suave=50.0, escala=(1, 1)):
    """Sólido de revolución: perfil [(radio, altura sobre el eje)]."""
    eje = V(eje).normalized()
    u = V((0, 1, 0)) - eje * eje.y
    u = u.normalized() if u.length > 0.1 else eje.orthogonal().normalized()
    w = eje.cross(u)
    c = V(centro)
    bm = bmesh.new()
    an = []
    for r, h in perfil:
        an.append([bm.verts.new(c + eje * h + (u * math.cos(math.tau * i / lados) * escala[0] + w * math.sin(math.tau * i / lados) * escala[1]) * r)
                   for i in range(lados)])
    for a, b in zip(an, an[1:]):
        for i in range(lados):
            bm.faces.new((a[i], a[(i + 1) % lados], b[(i + 1) % lados], b[i]))
    bm.faces.new(tuple(reversed(an[0])))
    bm.faces.new(tuple(an[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    at = {}
    for nom, f in (attrs or {}).items():
        at[nom] = (lambda co, f=f: f((co - c).dot(eje), (co - c) - eje * (co - c).dot(eje))) if callable(f) else f
    return mete(bm, parte, mat, at, suave)


def remache(centro, normal, r, parte, mat='remache'):
    """Cabeza abombada con su arandela; brillo arriba (hacia +Y de la pieza, sin dirección de luz fuerte)."""
    n = V(normal).normalized()
    perfil = [(r * 1.22, -0.007), (r * 1.22, 0.0012), (r, 0.0022), (r * 0.94, r * 0.38), (r * 0.72, r * 0.68), (r * 0.40, r * 0.84), (r * 0.05, r * 0.9)]
    brillo = lambda h, q: 0.30 * max(0.0, 1.0 - math.hypot(q.x + r * 0.22, q.y - r * 0.32) / (r * 0.62)) * liso(r * 0.3, r * 0.7, h)
    osc = lambda h, q: 1.0 - liso(0.0015, r * 0.42, h)
    revol(centro, n, perfil, parte, mat, 18, {'brillo': brillo, 'oscuro': osc, 'filo': lambda h, q: math.exp(-((h - r * 0.36) / (r * 0.12)) ** 2) * 0.35})


def normal_de(f, x, y, e=0.006):
    return V((-(f(x + e, y) - f(x - e, y)) / (2 * e), -(f(x, y + e) - f(x, y - e)) / (2 * e), 1.0)).normalized()


def cerco():
    N = 220
    pts = []
    for i in range(N):
        t = math.tau * i / N
        x, y = math.cos(t) * CERCO_R + 0.001, math.sin(t) * CERCO_R * 0.985 + 0.001
        pts.append((x, y, z_fuera(x, y) + 0.0006 + noise.noise(V((x * 38, y * 38, 1.7))) * 0.0014))
    sec = [(-0.0062, -0.001), (-0.0042, 0.0038), (0.0, 0.0054), (0.0042, 0.0038), (0.0062, -0.001)]
    barrido(pts, sec, 'metal_tapa', 'cerco',
            {'filo': lambda s, k, c: (0.4 if k == 2 else 0.0), 'oscuro': lambda s, k, c: (1.0 if k in (0, 4) else 0.0),
             'brillo': lambda s, k, c: a_brillo(c) * 0.8, 'hollin': lambda s, k, c: a_hollin(c)}, cerrado=True, lados_up=lambda i, p: normal_de(z_fuera, p.x, p.y))


def remaches_fuera():
    for x, y in REMACHES:
        remache((x, y, z_fuera(x, y) + 0.002), normal_de(z_fuera, x, y), 0.0128, 'metal_hierro')


# ------------------------------------------------------------------------------------------------ chapa
def placa(contorno, zf, grosor, parte, mat, hacia=1.0, paso=0.008, attrs=None, bisel=0.0035, clavos=()):
    """Chapa recortada según `contorno` [(x, y)] que sigue la superficie zf(x, y); `hacia` = +1 mira a +Z, -1 a -Z.
    La cara va metida hacia dentro y la une al canto una tira de bisel (la arista clara). El óxido, en el borde y junto a `clavos`."""
    borde = []
    n = len(contorno)
    for i in range(n):
        a, b = V((*contorno[i], 0)), V((*contorno[(i + 1) % n], 0))
        k = max(1, int((b - a).length / paso))
        for j in range(k):
            q = a.lerp(b, j / k)
            q.x += noise.noise(q * 90) * 0.0006
            q.y += noise.noise(q * 90 + V((5, 0, 0))) * 0.0006
            borde.append(q.to_2d())
    for q in borde:                                  # nada fuera del contorno del disco
        k = rho(q.x, q.y)
        if k > 0.999:
            q.x, q.y = q.x * 0.999 / k, q.y * 0.999 / k
    nb = len(borde)
    area = sum(borde[i].x * borde[(i + 1) % nb].y - borde[(i + 1) % nb].x * borde[i].y for i in range(nb))
    if area < 0:
        borde.reverse()
    dentro_ = []
    for i, q in enumerate(borde):
        t = (borde[(i + 1) % nb] - borde[i - 1]).normalized()
        dentro_.append(V((q.x - t.y * bisel, q.y + t.x * bisel)))
    pts = list(dentro_)
    xs, ys = [q.x for q in borde], [q.y for q in borde]
    y, fila = min(ys) + paso / 2, 0
    while y < max(ys):
        x = min(xs) + (paso / 2 if fila % 2 else paso)
        while x < max(xs):
            if dentro_poli(x, y, contorno) > bisel + paso * 0.5:
                pts.append(V((x, y)))
            x += paso
        y += paso * 0.87
        fila += 1
    vs2, _, caras, _, _, _ = delaunay_2d_cdt(pts, [(i, (i + 1) % nb) for i in range(nb)], [list(range(nb))], 1, 1e-7)
    bm = bmesh.new()
    capa = bm.faces.layers.float.new('arista')
    cara_ = [bm.verts.new((q.x, q.y, zf(q.x, q.y) + hacia * grosor)) for q in vs2]
    canto = [bm.verts.new((q.x, q.y, zf(q.x, q.y) + hacia * (grosor - bisel * 0.9))) for q in borde]
    fondo = [bm.verts.new((q.x, q.y, min(zf(q.x, q.y) - 0.003, z_fuera(q.x, q.y) - 0.002) if hacia > 0 else zf(q.x, q.y) + 0.003)) for q in borde]

    def ponga(vs, arista=0.0):
        u = []
        for v in vs:
            if v not in u:
                u.append(v)
        if len(u) > 2 and bm.faces.get(u) is None:
            f = bm.faces.new(u)
            f[capa] = arista

    for c in caras:
        ponga([cara_[i] for i in c])
    interior = []
    for q in dentro_:
        interior.append(cara_[min(range(len(vs2)), key=lambda k: (vs2[k] - q).length_squared)])
    for i in range(nb):
        j = (i + 1) % nb
        ponga([canto[i], canto[j], interior[j], interior[i]], 1.0 if rho((borde[i].x + borde[j].x) / 2, (borde[i].y + borde[j].y) / 2) < 0.93 else 0.0)
        ponga([fondo[i], fondo[j], canto[j], canto[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def oxido(c):
        d = dentro_poli(c.x, c.y, contorno)
        v = (1.0 - liso(0.002, 0.016, d)) * 0.8
        for cx, cy in clavos:
            v = max(v, 1.0 - liso(0.013, 0.026, math.hypot(c.x - cx, c.y - cy)))
        return v

    at = dict(attrs or {})
    at.setdefault('oxido', oxido)
    at.setdefault('sombra', lambda c: max([1.0 - liso(0.014, 0.022, math.hypot(c.x - cx, c.y - cy + 0.003)) for cx, cy in clavos] or [0.0]))
    return mete(bm, parte, mat, at, suave=30.0)


def z_chapa(x, y):
    r = rho(x, y)
    if r < 0.70:
        return z_fuera(x, y)
    return interp([(0.70, interp(PERFIL_F, 0.70)), (0.765, 0.040), (0.845, 0.044), (0.90, 0.0480), (0.945, 0.0440), (0.975, 0.031),
                   (1.0, 0.007), (1.03, -0.006), (1.1, -0.01)], r)

def chapa():
    placa(CHAPA, z_chapa, 0.0085, 'metal_hierro', 'hierro', 1.0, 0.0065, clavos=CHAPA_REMACHES)
    for x, y in CHAPA_REMACHES:
        remache((x, y, z_chapa(x, y) + 0.0085), normal_de(z_chapa, x, y, 0.012), 0.0128, 'metal_hierro')
    # la doblez sobre el canto
    def tramo(cont):
        angs = []
        for i, p in enumerate(cont):
            q = cont[(i + 1) % len(cont)]
            for k in range(60):
                x, y = p[0] + (q[0] - p[0]) * k / 60, p[1] + (q[1] - p[1]) * k / 60
                if rho(x, y) > 0.975:
                    angs.append(math.degrees(math.atan2(y / RY, x / RX)))
        return min(angs), max(angs)
    (la, ha), (lb, hb) = tramo(CHAPA), tramo(CHAPA_D)
    a0, a1 = min(ha, hb) - 2.5, max(la, lb) + 2.5
    print('PIEZA doblez de la chapa: angulos %.1f a %.1f (cara %.1f..%.1f, dentro %.1f..%.1f)' % (a0, a1, la, ha, lb, hb))
    pts = []
    for i in range(44):
        th = a0 + (a1 - a0) * i / 43
        r = 1.0 - muesca_en(th)
        pts.append((math.cos(math.radians(th)) * r * RX, math.sin(math.radians(th)) * r * RY, -0.004))
    # sección en (radial, z): una U que abraza el canto
    sec = [(-0.012, 0.022), (-0.004, 0.019), (0.0022, 0.008), (0.0028, -0.006), (-0.0015, -0.018), (-0.012, -0.0215),
           (-0.012, -0.0165), (-0.003, -0.0135), (0.0015, -0.005), (0.001, 0.006), (-0.004, 0.0135), (-0.012, 0.017)]
    radial = lambda i, p: (0, 0, 1)
    # con arriba = +Z, `lado` = tangente x Z = radial hacia fuera o dentro según el sentido: se comprueba con el signo
    t = V(pts[1]) - V(pts[0])
    signo = 1.0 if t.normalized().cross(V((0, 0, 1))).dot(V((pts[0][0], pts[0][1], 0))) > 0 else -1.0
    barrido(pts, [(a * signo, b) for a, b in sec], 'metal_hierro', 'hierro',
            {'oscuro': lambda s, k, c: 0.8 if k >= 6 else 0.0, 'oxido': lambda s, k, c: 0.35}, lados_up=radial)
    # la cara de dentro
    zd = lambda x, y: interp([(0.0, 0.04), (0.74, 0.008), (0.80, -0.006), (0.86, -0.0150), (0.90, -0.0195), (0.975, -0.020), (1.0, -0.012), (1.1, -0.01)], rho(x, y))
    placa(CHAPA_D, zd, 0.0075, 'int_metal', 'hierro', -1.0, 0.0065, clavos=CHAPA_D_REMACHES)
    for x, y in CHAPA_D_REMACHES:
        remache((x, y, zd(x, y) - 0.0075), (0, 0, -1), 0.0125, 'int_metal')


# ------------------------------------------------------------------------------------------------ asa de latón
def redondea(pts, radio=0.012, paso=0.004):
    """Polilínea con las esquinas redondeadas: los tramos siguen rectos."""
    ps = [V(p) for p in pts]
    sal = [ps[0]]
    for i in range(1, len(ps) - 1):
        a, b, c = ps[i - 1], ps[i], ps[i + 1]
        ra = min(radio, (b - a).length * 0.5)
        rc = min(radio, (c - b).length * 0.5)
        p0, p2_ = b + (a - b).normalized() * ra, b + (c - b).normalized() * rc
        for j in range(7):
            t = j / 6
            sal.append(p0 * (1 - t) ** 2 + b * 2 * t * (1 - t) + p2_ * t * t)
    sal.append(ps[-1])
    densa = []
    for a, b in zip(sal, sal[1:]):
        if (b - a).length < 1e-5:
            continue
        k = max(1, int((b - a).length / paso))
        densa += [a.lerp(b, j / k) for j in range(k)]
    densa.append(sal[-1])
    return densa


def asa():
    pts = redondea([(x, y, z_fuera(x, y) + 0.0105 + lift) for (x, y), lift in ASA], 0.020)
    w, t_, bi = ASA_ANCHO, 0.016, 0.0044
    # 0 costado, 1 bisel, 2 cara, 3 bisel, 4 costado, 5 espalda
    sec = [(w / 2, -t_ / 2), (w / 2, t_ / 2 - bi), (w / 2 - bi, t_ / 2), (-w / 2 + bi, t_ / 2), (-w / 2, t_ / 2 - bi), (-w / 2, -t_ / 2)]

    def arriba(i, p):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = V((0, 0, 1)) - t * t.z
        return u.normalized()

    # `a` positivo cae hacia abajo: el bisel de arriba (k=3) va claro y el costado de abajo, oscuro
    barrido(pts, sec, 'metal_asa', 'laton',
            {'brillo': lambda s, k, c: 0.22 * math.exp(-((s - 0.46) / 0.16) ** 2) if k in (2, 3) else 0.0,
             'oscuro': lambda s, k, c: 0.95 if k in (0, 5) else 0.6 if k == 1 else 0.30 * liso(0.14, 0.45, abs(s - 0.5))},
            lados_up=arriba, suave=25.0, aristas={3: 1.0, 1: 0.25})
    for (x, y) in ASA_PIES:
        z = z_fuera(x, y)
        nz = normal_de(z_fuera, x, y)
        # oreja redonda: canto en bisel claro y cara plana
        revol((x, y, z + 0.001), nz, [(0.0252, -0.007), (0.0252, 0.0094), (0.0210, 0.0134), (0.010, 0.0136)], 'metal_asa', 'laton', 32,
              {'filo': lambda h, q: 0.45 if (q.length > 0.0205 and h > 0.0125 and q.y > -0.004) else 0.0,
               'oscuro': lambda h, q: max(1.0 - liso(0.001, 0.008, h), 0.22)}, suave=25.0)
        remache((x, y, z + 0.0143), nz, 0.0128, 'metal_asa', 'laton')


# ------------------------------------------------------------------------------------------------ trapo
KNOT = V((*KNOT_XY, 0.046))


def cola(contorno_px, z0, n_pliegues, fase, hondo=0.015):
    """Una cola ancha de tela: silueta del panel 02 con picos en el bajo y pliegues grandes que nacen del nudo y se abren."""
    contorno = [p2(u, v) for u, v in contorno_px]
    paso = 0.0060
    borde = []
    n = len(contorno)
    for i in range(n):
        a, b = V(contorno[i]), V(contorno[(i + 1) % n])
        k = max(1, int((b - a).length / paso))
        borde += [a.lerp(b, j / k) for j in range(k)]
    pts = list(borde)
    xs, ys = [q.x for q in borde], [q.y for q in borde]
    y, fila = min(ys) + paso / 2, 0
    while y < max(ys):
        x = min(xs) + (paso / 2 if fila % 2 else paso)
        while x < max(xs):
            if dentro_poli(x, y, contorno) > paso * 0.55:
                pts.append(V((x, y)))
            x += paso
        y += paso * 0.87
        fila += 1
    nb = len(borde)
    vs2, _, caras, _, _, _ = delaunay_2d_cdt(pts, [(i, (i + 1) % nb) for i in range(nb)], [list(range(nb))], 1, 1e-7)
    k2 = V((KNOT.x + 0.012, KNOT.y + 0.018))          # el abanico nace algo por encima del nudo
    angs = [math.atan2(q.y - k2.y, q.x - k2.x) % math.tau for q in borde if (q - k2).length > 0.07]
    a0, a1 = min(angs), max(angs)
    largo = max((q - V((KNOT.x, KNOT.y))).length for q in borde) - 0.035

    def ola_de(q):
        d = q - k2
        r = d.length
        u = ((math.atan2(d.y, d.x) % math.tau) - a0) / (a1 - a0)
        # crestas anchas y valles estrechos, como tela recogida
        c = math.cos(u * n_pliegues * math.tau + fase)
        return r, math.copysign(abs(c) ** 0.6, c)

    def punto(q, capa):
        r, ola = ola_de(q)
        t = liso(0.035, 0.11, r)
        z = z0 + ola * hondo * t - liso(0.08, 0.35, r) * 0.010
        z = z * t + (KNOT.z - 0.004) * (1 - t)
        if rho(q.x, q.y) < 1.05:
            z = max(z, z_fuera(q.x, q.y) + 0.009 + ola * 0.005 * t)
        return V((q.x, q.y, z + (0.003 if capa == 0 else -0.003)))

    bm = bmesh.new()
    capa_ = bm.faces.layers.float.new('arista')
    a_ = [bm.verts.new(punto(q, 0)) for q in vs2]
    b_ = [bm.verts.new(punto(q, 1)) for q in vs2]
    aristas = {}
    for c in caras:
        c = list(c)
        for i in range(len(c)):
            aristas[(c[i], c[(i + 1) % len(c)])] = True
        bm.faces.new([a_[i] for i in c])
        bm.faces.new([b_[i] for i in c[::-1]])
    for (a, b) in aristas:
        if (b, a) not in aristas:
            f = bm.faces.new([a_[b], a_[a], b_[a], b_[b]])
            f[capa_] = 0.6
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def s(c):
        return max(0.0, min(1.0, (math.hypot(c.x - KNOT.x, c.y - KNOT.y) - 0.035) / largo))

    def osc(c):
        r, ola = ola_de(V((c.x, c.y)))
        return max(liso(0.15, -0.9, ola) * liso(0.03, 0.09, r), 1.0 - liso(0.030, 0.085, math.hypot(c.x - KNOT.x, c.y - KNOT.y)))

    mete(bm, 'int_trapo', 'trapo',
         {'s': s, 'oscuro': osc, 'filo': lambda c: liso(0.55, 1.0, ola_de(V((c.x, c.y)))[1]) * liso(0.05, 0.11, ola_de(V((c.x, c.y)))[0])},
         suave=55.0)


def trapo():
    cola(COLA_LARGA, 0.010, 2.5, 0.3, 0.013)
    cola(COLA_CORTA, 0.040, 3.0, 2.6, 0.015)
    # el nudo: un corazón carnoso y dos vueltas gruesas de tela
    c = KNOT
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=4, radius=1.0)
    for v in bm.verts:
        d = v.co.normalized()
        q = 1.0 + noise.noise(d * 1.8) * 0.10 + math.sin((d.x * 0.8 + d.y * 0.55) * 9) * 0.07
        v.co = c + Matrix.Rotation(math.radians(30), 3, 'Z') @ V((d.x * 0.048 * q, d.y * 0.038 * q, d.z * 0.036 * q))
    mete(bm, 'int_trapo', 'trapo', {'oscuro': lambda co: max(0.0, -math.sin((co - c).dot(V((0.8, 0.55, 0))) * 190)) * 0.6,
                                    'filo': lambda co: max(0.0, math.sin((co - c).dot(V((0.8, 0.55, 0))) * 190)) * liso(0.0, 0.03, co.z - c.z) * 0.6}, 60.0)

    def vuelta(centro, eje, radio, grueso, chato):
        eje = V(eje).normalized()
        u = eje.orthogonal().normalized()
        w = eje.cross(u)
        pts = [centro + (u * math.cos(math.tau * i / 40) * radio[0] + w * math.sin(math.tau * i / 40) * radio[1]) for i in range(40)]
        sec = [(math.cos(math.tau * k / 14) * grueso * (1.0 + 0.10 * math.cos(math.tau * k / 14 * 3)), math.sin(math.tau * k / 14) * grueso * chato) for k in range(14)]
        barrido(pts, sec, 'int_trapo', 'trapo',
                {'oscuro': lambda s, k, co: 0.9 if k in (7, 8, 9, 10) else 0.45 if k in (0, 6) else 0.0, 'filo': lambda s, k, co: 0.75 if k in (3, 4) else 0.0},
                lados_up=lambda i, p: (p - centro).normalized(), cerrado=True, suave=60.0)

    vuelta(c + V((0.006, 0.000, 0.002)), (0.80, 0.60, 0.05), (0.032, 0.035), 0.0195, 0.80)
    vuelta(c + V((-0.016, -0.018, 0.0)), (0.50, 0.86, 0.0), (0.026, 0.030), 0.0155, 0.80)
    # la atadura: la tela que da la vuelta al reborde, del nudo hacia arriba
    a0, a1, N, M = 135.0, 105.0, 34, 40
    bm = bmesh.new()
    filas, info = [], {}
    base = [(0.840, 0.022), (0.853, 0.048), (0.885, 0.058), (0.93, 0.057), (0.975, 0.045), (1.010, 0.022), (1.028, -0.004), (1.012, -0.022),
            (0.975, -0.030), (0.92, -0.030), (0.87, -0.028), (0.845, -0.012)]
    for i in range(N + 1):
        t = i / N
        th = a0 + (a1 - a0) * t
        fila = []
        for k in range(M):
            f = k / M * len(base)
            j = int(f)
            p0, p1 = base[j % len(base)], base[(j + 1) % len(base)]
            r = p0[0] + (p1[0] - p0[0]) * (f - j)
            z = p0[1] + (p1[1] - p0[1]) * (f - j)
            ola = math.sin(k / M * math.tau * 4 + t * 4.0)
            r = 0.94 + 0.035 * liso(0.4, 1.0, t) + (r - 0.94) * (1.0 - 0.80 * liso(0.45, 1.0, t)) + ola * 0.008 * (1 - t)
            z = z * (1.0 - 0.3 * liso(0.6, 1.0, t)) + ola * 0.0022
            th2 = th + math.sin(k / M * math.tau) * 2.0 * (1 - t)
            v = bm.verts.new((math.cos(math.radians(th2)) * r * RX, math.sin(math.radians(th2)) * r * RY, z))
            info[tuple(round(q, 6) for q in v.co)] = (ola, t)
            fila.append(v)
        filas.append(fila)
    for a, b in zip(filas, filas[1:]):
        for k in range(M):
            bm.faces.new((a[k], a[(k + 1) % M], b[(k + 1) % M], b[k]))
    bm.faces.new(filas[0][::-1])
    bm.faces.new(filas[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    dat = lambda co: info.get(tuple(round(q, 6) for q in co), (0.0, 0.0))
    mete(bm, 'int_trapo', 'trapo', {'oscuro': lambda co: max(liso(0.1, -0.9, dat(co)[0]), 1.0 - liso(0.0, 0.25, dat(co)[1])), 'filo': lambda co: liso(0.5, 1.0, dat(co)[0])}, 60.0)


# ------------------------------------------------------------------------------------------------ interior: arpillera y correa
def arpillera():
    x0, y1 = pc(ARPILLERA[0], ARPILLERA[1])      # dibujo: izquierda (= +X) y arriba
    x0b, y0 = pc(ARPILLERA[2], ARPILLERA[3])
    xa, xb = x0b, x0
    nx, ny = 22, 30

    def f(i, j, capa):
        a, b = i / nx, j / ny
        x = xa + (xb - xa) * a + noise.noise(V((a * 3, b * 9, 1))) * 0.005
        y = y0 + (y1 - y0) * b + noise.noise(V((a * 9, b * 3, 4))) * 0.005
        borde = min(a, 1 - a, b, 1 - b)
        # esquinas redondeadas
        ex, ey, rr = abs(x - (xa + xb) / 2), abs(y - (y0 + y1) / 2), 0.022
        qx, qy = ex - ((xb - xa) / 2 - rr), ey - ((y1 - y0) / 2 - rr)
        if qx > 0 and qy > 0 and math.hypot(qx, qy) > rr:
            k = rr / math.hypot(qx, qy)
            x = (xa + xb) / 2 + math.copysign((xb - xa) / 2 - rr + qx * k, x - (xa + xb) / 2)
            y = (y0 + y1) / 2 + math.copysign((y1 - y0) / 2 - rr + qy * k, y - (y0 + y1) / 2)
        hinchado = liso(0.0, 0.14, borde)
        zs = z_dentro(x, y) - 0.001
        if capa == 0:
            z = zs - 0.004 - 0.020 * hinchado + noise.noise(V((x * 45, y * 45, 2))) * 0.003
        else:
            z = zs + 0.002
        return V((x, y, z))

    bm = bmesh.new()
    capas = [[[bm.verts.new(f(i, j, c)) for j in range(ny + 1)] for i in range(nx + 1)] for c in (0, 1)]
    for c in (0, 1):
        for i in range(nx):
            for j in range(ny):
                q = (capas[c][i][j], capas[c][i + 1][j], capas[c][i + 1][j + 1], capas[c][i][j + 1])
                bm.faces.new(q)
    for i in range(nx):
        for j in (0, ny):
            bm.faces.new((capas[0][i][j], capas[0][i + 1][j], capas[1][i + 1][j], capas[1][i][j]))
    for j in range(ny):
        for i in (0, nx):
            bm.faces.new((capas[0][i][j], capas[0][i][j + 1], capas[1][i][j + 1], capas[1][i][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mete(bm, 'int_seco', 'saco', {'filo': lambda c: (1 - liso(0.004, 0.016, min(c.x - xa, xb - c.x, c.y - y0, y1 - c.y))) * 0.7}, 55.0)
    # flecos: hilos sueltos alrededor
    def hilo(base, dire):
        base, dire = V(base), V(dire).normalized()
        largo = RND.uniform(0.007, 0.016)
        lat = V((-dire.y, dire.x, 0))
        fin = base + dire * largo + lat * RND.uniform(-0.006, 0.006)
        med = base.lerp(fin, 0.5) + lat * RND.uniform(-0.003, 0.003)
        barrido([base - dire * 0.004, med, fin], [(0.0023, 0), (0, 0.0016), (-0.0023, 0), (0, -0.0016)], 'int_seco', 'saco',
                {'filo': lambda s, k, c: 0.6 * s}, escala=lambda s: (1.0 - 0.75 * s, 1.0 - 0.6 * s))

    for lado in range(4):
        L = (xb - xa) if lado < 2 else (y1 - y0)
        n = int(L / 0.0052)
        for i in range(n + 1):
            t = i / n
            if lado < 2:
                x, y, d = xa + (xb - xa) * t, (y0 if lado == 0 else y1), (RND.uniform(-0.4, 0.4), -1 if lado == 0 else 1, 0)
            else:
                x, y, d = (xa if lado == 2 else xb), y0 + (y1 - y0) * t, (-1 if lado == 2 else 1, RND.uniform(-0.4, 0.4), 0)
            if min(t, 1 - t) * L < 0.012:
                continue
            hilo((x, y, z_dentro(x, y) - RND.uniform(0.006, 0.012)), d)


def cinta(pts, ancho, grosor, parte='int_seco', mat='cuero', arriba=None, escala=None, pespunte=True):
    """Correa: barrido rectangular con filo claro en los cantos y una línea de pespunte."""
    sec = [(-ancho / 2 + 0.003, grosor / 2), (-ancho / 2 + 0.009, grosor / 2), (-ancho / 2 + 0.0115, grosor / 2), (0.0, grosor / 2 + 0.0008),
           (ancho / 2 - 0.0115, grosor / 2), (ancho / 2 - 0.009, grosor / 2), (ancho / 2 - 0.003, grosor / 2), (ancho / 2, grosor / 2 - 0.003),
           (ancho / 2, -grosor / 2 + 0.003), (ancho / 2 - 0.003, -grosor / 2), (-ancho / 2 + 0.003, -grosor / 2), (-ancho / 2, -grosor / 2 + 0.003),
           (-ancho / 2, grosor / 2 - 0.003)]
    return barrido(pts, sec, parte, mat,
                   {'filo': lambda s, k, c: 0.75 if k in (0, 6, 7, 12) else 0.0,
                    'oscuro': lambda s, k, c: 0.55 if (pespunte and k in (1, 5)) else 0.0}, lados_up=arriba, escala=escala, suave=50.0)


# 28/12/2026 · A LA MEDIDA DEL ANTEBRAZO VENDADO de `goblin_tapadero`, el único que la lleva. Medido en el juego con sus posturas puestas
# (herramientas/medir_brazo_tapadera.gd), en el espacio de la pieza: (x, centro y, centro z, radio máximo de la venda). La muñeca en x < 0, el codo en x ≈ 0,13.
BRAZO_MEDIDO = [(-0.04, 0.072, -0.102, 0.072), (0.0, 0.058, -0.098, 0.068), (0.03, 0.054, -0.098, 0.072), (0.05, 0.053, -0.099, 0.074),
                (0.07, 0.050, -0.103, 0.076), (0.09, 0.045, -0.106, 0.076), (0.11, 0.044, -0.107, 0.074)]
HOLGURA, CUERO = 0.003, 0.0085          # aire entre la venda y la banda, y grueso del cuero


def brazo(x):
    """(centro y, centro z, radio de dentro de la banda, radio de fuera) a la altura x."""
    cy, cz, r = (interp([(t[0], t[k]) for t in BRAZO_MEDIDO], x) for k in (1, 2, 3))
    return cy, cz, r + HOLGURA, r + HOLGURA + CUERO


def en_banda(x, a, mas=0.0):
    """Punto sobre la cara de fuera de la banda; a = ángulo desde el lado del disco (90 = arriba, 180 = el dorso, contra el pecho)."""
    cy, cz, _, r = brazo(x)
    return V((x, cy + math.sin(math.radians(a)) * (r + mas), cz + math.cos(math.radians(a)) * (r + mas)))


def dorso(x, y, mas=0.0):
    """z de la cara de fuera de la banda por el dorso, a la altura (x, y)."""
    cy, cz, _, r = brazo(x)
    return cz - math.sqrt(max((r + mas) ** 2 - (y - cy) ** 2, 0.0004))


def correa():
    xt, yt = pc(428, 300)
    xb, yb = pc(377, 918)
    # los dos tirantes: del ancla de la chapa a la banda, tangentes a ella (no cruzan el brazo)
    for xa, ya, s in ((xt, yt, 1.0), (xb, yb, -1.0)):
        pts = [(xa, ya + 0.008 * s, z_dentro(xa, ya) - 0.008), (xa + 0.003, ya - 0.012 * s, z_dentro(xa, ya) - 0.024),
               tuple(en_banda(0.066, 52 * s, 0.016)), tuple(en_banda(0.066, 84 * s, 0.001)), tuple(en_banda(0.066, 110 * s, -0.003))]
        P = catmull(pts, 0.007)

        def arr(i, p, P=P):
            t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
            u = t.cross(V((1, 0, 0)))
            cy, cz, _, _ = brazo(p.x)
            if u.dot(V((0, p.y - cy, p.z - cz))) < 0:
                u = -u
            return u.normalized()

        cinta(P, 0.056, 0.0090, arriba=arr)
    # anclas de hierro
    for (x, y), rem in ((pc(410, 298), pc(405, 297)), (pc(377, 919), pc(371, 917))):
        w, h = 0.063, 0.046
        cont = [(x - w / 2 + 0.005, y - h / 2), (x + w / 2 - 0.005, y - h / 2), (x + w / 2, y - h / 2 + 0.005), (x + w / 2, y + h / 2 - 0.005),
                (x + w / 2 - 0.005, y + h / 2), (x - w / 2 + 0.005, y + h / 2), (x - w / 2, y + h / 2 - 0.005), (x - w / 2, y - h / 2 + 0.005)]
        zc = z_dentro(x, y) - 0.0135
        placa(cont, lambda px, py, zc=zc: zc, 0.0075, 'int_metal', 'hierro', -1.0, 0.0065)
        # la cogida hasta el fondo
        revol((x, y, zc), (0, 0, 1), [(0.019, -0.001), (0.019, z_dentro(x, y) - zc + 0.004)], 'int_metal', 'hierro', 10, {'oscuro': 0.6})
        remache((rem[0], rem[1], zc - 0.0075), (0, 0, -1), 0.0135, 'int_metal')
    # la banda: un manguito CERRADO alrededor de la venda, por fuera de ella
    x0, x1 = -0.025, 0.097
    NX, NA = 20, 48
    bm = bmesh.new()
    info = {}
    capas = []
    for capa in (0, 1):                                  # 0 = la cara de fuera, 1 = la de dentro
        g = []
        for i in range(NX + 1):
            a = i / NX
            x = x0 + (x1 - x0) * a
            borde = min(a, 1 - a) * (x1 - x0)
            cy, cz, rin, rout = brazo(x)
            fila = []
            for j in range(NA):
                ang = math.tau * j / NA
                rr = (rout - 0.0030 * max(0.0, 1.0 - borde / 0.008) + noise.noise(V((x * 30, j * 0.4, 3))) * 0.0008) if capa == 0 else rin
                v = bm.verts.new((x, cy + rr * math.sin(ang), cz + rr * math.cos(ang)))
                info[tuple(round(q, 6) for q in v.co)] = (borde, capa, math.cos(ang))
                fila.append(v)
            g.append(fila)
        capas.append(g)
        for i in range(NX):
            for j in range(NA):
                k = (j + 1) % NA
                bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][k], g[i][k]))
    A, B = capas
    for i in (0, NX):
        for j in range(NA):
            k = (j + 1) % NA
            bm.faces.new((A[i][j], A[i][k], B[i][k], B[i][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    dat = lambda c: info[tuple(round(q, 6) for q in c)]
    mete(bm, 'int_seco', 'cuero', {'filo': lambda c: (1 - liso(0.002, 0.007, dat(c)[0])) * 0.85 if dat(c)[1] == 0 else 0.0,
                                   'oscuro': lambda c: 0.7 if dat(c)[1] == 1 else max(math.exp(-((dat(c)[0] - 0.0105) / 0.0022) ** 2) * 0.6,
                                                                                     0.45 * liso(0.2, 1.0, dat(c)[2]) * liso(0.003, 0.008, dat(c)[0]))}, 55.0)
    # agujeros
    for x, ang in ((0.072, 140), (0.012, 214), (0.070, 228), (0.020, 62)):
        base = en_banda(x, ang)
        n = V((0, base.y - brazo(x)[0], base.z - brazo(x)[1])).normalized()
        revol(tuple(base), n, [(0.0068, -0.004), (0.0068, 0.0009), (0.0052, 0.0014)], 'int_seco', 'negro', 14)
    # la lengüeta, que pasa por la hebilla y sigue la curva de la banda hasta caer en punta
    xh = 0.046
    yh = brazo(xh)[0]
    Q = catmull([tuple(en_banda(xh + (0.001 if a < 120 else 0.0), a, 0.011 if a < 85 else 0.0055)) for a in (212, 190, 166, 142, 118, 96, 76, 62)], 0.005)

    def radial(i, p):
        cy, cz, _, _ = brazo(p.x)
        return V((0, p.y - cy, p.z - cz)).normalized()

    cinta(Q, 0.048, 0.0075, arriba=radial, mat='cuero2', escala=lambda s: (1.0 if s < 0.80 else max(0.12, 1.0 - (s - 0.80) / 0.2 * 0.88), 1.0))
    for a in (108, 134):
        base = en_banda(xh, a, 0.0095)
        n = V((0, base.y - yh, base.z - brazo(xh)[1])).normalized()
        revol(tuple(base), n, [(0.0058, -0.004), (0.0058, 0.0006), (0.0045, 0.0012)], 'int_seco', 'negro', 14)
    # la hebilla de latón
    w, h = 0.080, 0.078
    marco = []
    for cx, cy, a0 in ((w / 2 - 0.014, h / 2 - 0.014, 0), (-w / 2 + 0.014, h / 2 - 0.014, 90), (-w / 2 + 0.014, -h / 2 + 0.014, 180), (w / 2 - 0.014, -h / 2 + 0.014, 270)):
        for i in range(7):
            a = math.radians(a0 + 15 * i)
            px, py = xh + cx + math.cos(a) * 0.009, yh + cy + math.sin(a) * 0.009
            marco.append(V((px, py, 0.0)))
    densa = []
    for i, p in enumerate(marco):
        q = marco[(i + 1) % len(marco)]
        k = max(1, int((q - p).length / 0.008))
        densa += [p.lerp(q, j / k) for j in range(k)]
    for p in densa:
        p.z = dorso(p.x, p.y, 0.0058)                    # apoyada encima: sigue la curva de la banda
    sec = seccion(0.0160, 0.0120, 0.0040, 0.0016)
    barrido(densa, sec, 'int_metal', 'laton',
            {'filo': lambda s, k, c: 0.8 if k == 6 else 0.0, 'oscuro': lambda s, k, c: 0.8 if k in (0, 8, 9, 10) else 0.0,
             'brillo': lambda s, k, c: 0.6 if k in (2, 3, 4) else 0.3 if k == 5 else 0.0}, lados_up=(0, 0, -1), cerrado=True)
    for p0, p1 in (((0.0, h / 2 - 0.002), (0.0, h / 2 - 0.028)), ((w / 2 - 0.002, 0.004), (w / 2 - 0.028, 0.004)), ((0.0, -h / 2 + 0.026), (0.0, -h / 2 + 0.002))):
        ax, ay, bx, by = xh + p0[0], yh + p0[1], xh + p1[0], yh + p1[1]
        tres = [V((ax + (bx - ax) * t, ay + (by - ay) * t, dorso(ax + (bx - ax) * t, ay + (by - ay) * t, 0.0125))) for t in (0.0, 0.5, 1.0)]
        sec = [(math.cos(math.tau * k / 8) * 0.0046, math.sin(math.tau * k / 8) * 0.0042) for k in range(8)]
        barrido(tres, sec, 'int_metal', 'laton', {'brillo': 0.5, 'filo': lambda s, k, c: 0.7 if k in (5, 6) else 0.0},
                lados_up=(0, 0, -1), escala=lambda s: (0.95, 0.95) if s < 0.9 else (0.7, 0.7))


# ------------------------------------------------------------------------------------------------ interior: mango
# 28/12/2026 · El mango pasa POR DENTRO DEL PUÑO cerrado de `goblin_tapadero` (túnel medido con medir_brazo_tapadera.gd), algo inclinado como los dedos.
PUNO_X, PUNO_Y, PUNO_Z = -0.105, 0.040, -0.092
PUNO_TX, PUNO_TZ = 0.22, -0.35          # u que se corre en x y en z por cada u que sube


def eje_mango(y):
    return PUNO_X + PUNO_TX * (y - PUNO_Y), PUNO_Z + PUNO_TZ * (y - PUNO_Y)


def mango():
    y0, y1 = PUNO_Y - 0.150, PUNO_Y + 0.150
    N = 20
    anillos = [(y0, 0.45), (y0 + 0.004, 0.78), (y0 + 0.012, 0.96), (y0 + 0.028, 1.02)]
    anillos += [(y0 + 0.028 + (y1 - 0.022 - y0 - 0.028) * i / 12, 1.0) for i in range(1, 13)]
    bm = bmesh.new()
    filas = []
    for k, (y, r) in enumerate(anillos):
        x, z = eje_mango(y)
        filas.append([bm.verts.new((x + math.cos(math.tau * i / N) * MANGO_R * r * (1 + noise.noise(V((i * 0.9, y * 25, 0))) * 0.09), y,
                                    z + math.sin(math.tau * i / N) * MANGO_R * r * (1 + noise.noise(V((i * 0.9, y * 25, 5))) * 0.09))) for i in range(N)])
    # la punta astillada: el último anillo sube y baja
    puntas = [bm.verts.new((v.co.x, y1 - 0.010 + (0.016, 0.004, 0.009, -0.002, 0.013, 0.010, 0.000, 0.006, -0.004, 0.015, 0.012, -0.001, 0.005, 0.008, -0.003, 0.002, 0.010, -0.004, 0.003, 0.007)[i] + RND.uniform(-0.002, 0.002), v.co.z))
              for i, v in enumerate(filas[-1])]
    filas.append(puntas)
    for a, b in zip(filas, filas[1:]):
        for i in range(N):
            bm.faces.new((a[i], a[(i + 1) % N], b[(i + 1) % N], b[i]))
    bm.faces.new(filas[0][::-1])
    centro = bm.verts.new((eje_mango(y1 - 0.022)[0], y1 - 0.022, eje_mango(y1 - 0.022)[1]))
    for i in range(N):
        bm.faces.new((filas[-1][i], filas[-1][(i + 1) % N], centro))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mete(bm, 'int_seco', 'madera', {'oscuro': lambda c: 1.0 - liso(y0 + 0.066, y0 + 0.106, c.y), 'filo': lambda c: liso(y1 - 0.012, y1 + 0.004, c.y)}, 35.0)
    # vendas de cuero en diagonal
    def venda(yc, sube, ancho, radio, mat, fase):
        M = 40
        pts = []
        for i in range(M):
            a = math.tau * i / M
            y = yc + math.cos(a + fase) * sube
            x, z = eje_mango(y)
            pts.append(V((x + math.cos(a) * radio, y, z + math.sin(a) * radio)))
        sec = [(-ancho / 2, -0.002), (-ancho / 2 + 0.002, 0.0028), (0.0, 0.0038), (ancho / 2 - 0.002, 0.0028), (ancho / 2, -0.002)]
        barrido(pts, sec, 'int_seco', mat, {'filo': lambda s, k, c: 0.22 if k == 3 else 0.0, 'oscuro': lambda s, k, c: 0.9 if k in (0, 4) else 0.35 if k == 1 else 0.08},
                lados_up=lambda i, p: V((p.x - eje_mango(p.y)[0], 0, p.z - eje_mango(p.y)[1])).normalized(), cerrado=True)

    for i, yc in enumerate((0.060, 0.034, 0.008, -0.018, -0.043)):
        venda(yc + PUNO_Y, 0.011 if i != 2 else 0.013, 0.0265, MANGO_R + 0.0034 + (i % 2) * 0.0008, 'cuero2', 0.25 + i * 0.07)
    venda(PUNO_Y - 0.006, -0.020, 0.014, MANGO_R + 0.0026, 'cuero2', 0.2)
    venda(PUNO_Y + 0.042, -0.018, 0.014, MANGO_R + 0.0024, 'cuero2', 0.2)
    # abrazaderas
    K = K3

    def pletina(u0, u1, yc, alto, z_de):
        a, _ = pm(u1, 0)
        b, _ = pm(u0, 0)
        n = 60
        pts = [V((a + (b - a) * i / n, yc, z_de(a + (b - a) * i / n))) for i in range(n + 1)]
        sec = seccion(alto, 0.0085, 0.0032, 0.0006)
        barrido(pts, sec, 'int_metal', 'hierro',
                {'filo': lambda s, k, c: 0.6 if k in (2, 6) else 0.0,
                 'oscuro': lambda s, k, c: 0.8 if k in (0, 8, 9, 10) else 0.22}, lados_up=(0, 0, -1),
                escala=lambda s: (1.0 - 0.40 * max(0.0, 1.0 - min(s, 1 - s) / 0.09), 1.0))
        for xx in (a + 0.012, b - 0.012):
            zz = z_de(xx)
            revol((xx, yc, zz), (0, 0, 1), [(0.011, 0.002), (0.011, max(z_dentro(xx, yc) - zz + 0.004, 0.006))], 'int_metal', 'hierro', 10, {'oscuro': 0.7})
        return a, b, yc

    # por encima y por debajo de la mano (los dedos van de y -0,03 a 0,11)
    xm, zm = eje_mango(0.140)
    a, b, yc = pletina(727, 972, 0.140, 0.043, lambda xx: zm + 0.026)
    remache((b - 0.026, yc, zm + 0.0215), (0, 0, -1), 0.0128, 'int_metal')
    remache((a + 0.014, yc, zm + 0.0215), (0, 0, -1), 0.0105, 'int_metal')

    xm, zm = eje_mango(-0.072)

    def z_baja(xx):
        d = abs(xx - xm)
        if d < 0.026:
            return zm - math.sqrt(max(0.0285 ** 2 - d * d, 0.0))
        return max(zm + 0.015, zm - 0.012 + (d - 0.026) * 4.0) if d < 0.034 else zm + 0.015

    a, b, yc = pletina(727, 976, -0.072, 0.044, z_baja)
    zc = zm - 0.0285
    cont = [(xm - 0.030, yc - 0.0225), (xm + 0.030, yc - 0.0225), (xm + 0.032, yc + 0.0225), (xm - 0.032, yc + 0.0225)]
    placa(cont, lambda px, py: z_baja(px) - 0.0022, 0.0045, 'int_metal', 'hierro', -1.0, 0.006, bisel=0.002)
    remache((xm, yc, zc - 0.0067), (0, 0, -1), 0.0122, 'int_metal')
    remache((b - 0.022, yc, zm + 0.0105), (0, 0, -1), 0.0128, 'int_metal')
    remache((a + 0.018, yc, zm + 0.0105), (0, 0, -1), 0.0118, 'int_metal')


# ------------------------------------------------------------------------------------------------ acabado
def gpu():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pr = bpy.context.preferences.addons['cycles'].preferences
    try:
        pr.compute_device_type = 'CUDA'
        pr.get_devices()
        for d in pr.devices:
            d.use = d.type == 'CUDA'
        if any(d.use for d in pr.devices):
            bpy.context.scene.cycles.device = 'GPU'
    except Exception as e:
        print('sin CUDA:', e)


def une(obs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


PARTES = ['metal_tapa', 'metal_hierro', 'metal_asa', 'int_metal', 'int_seco', 'int_trapo']
# cuánto se agranda en el atlas cada parte (lo que se mira de cerca, más)
ATLAS = {'metal_tapa': 1.0, 'metal_hierro': 1.25, 'metal_asa': 1.4, 'int_metal': 0.9, 'int_seco': 0.85, 'int_trapo': 1.0}


def termina():
    esc = bpy.context.scene
    for ob in OBS:
        a = ob.data.attributes.new('parte', 'INT', 'FACE')
        for d in a.data:
            d.value = PARTES.index(ob['parte'])
    ob = une(OBS)
    ob.data.transform(Matrix.Rotation(math.pi / 2, 4, 'X'))            # de Godot (Y arriba) a Blender (Z arriba)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.0, area_weight=0.0, scale_to_bounds=False)
    bpy.ops.uv.average_islands_scale()
    bm = bmesh.from_edit_mesh(ob.data)
    uv = bm.loops.layers.uv.active
    capa = bm.faces.layers.int['parte']
    for f in bm.faces:
        k = ATLAS[PARTES[f[capa]]]
        for l in f.loops:
            l[uv].uv *= k
    bmesh.update_edit_mesh(ob.data)
    bpy.ops.uv.pack_islands(margin_method='ADD', margin=1.5 / RES, rotate=True, shape_method='AABB')
    bpy.ops.object.mode_set(mode='OBJECT')
    esc.render.engine = 'CYCLES'
    esc.cycles.samples = MUESTRAS
    esc.cycles.use_denoising = False
    esc.render.bake.margin = max(4, RES // 256)
    t0 = time.time()
    bpy.ops.object.bake(type='EMIT')
    print('PIEZA horno %.0f s' % (time.time() - t0), flush=True)
    # segunda hornada: el mapa de normales (tangente) con el detalle fino, sobre el mismo UV
    for m in bpy.data.materials:
        if m.name.startswith('p_'):
            pintura.a_relieve(m, IMAGEN_N)
    esc.cycles.samples = max(8, MUESTRAS // 2)
    bpy.ops.object.bake(type='NORMAL', normal_space='TANGENT')
    print('PIEZA horno normales %.0f s' % (time.time() - t0), flush=True)
    fin = bpy.data.materials.new('tapadera')
    fin.use_nodes = True
    bs = next(n for n in fin.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    im = fin.node_tree.nodes.new('ShaderNodeTexImage')
    im.image = IMAGEN
    fin.node_tree.links.new(im.outputs[0], bs.inputs['Base Color'])
    tn = fin.node_tree.nodes.new('ShaderNodeTexImage')
    tn.image = IMAGEN_N
    nm = fin.node_tree.nodes.new('ShaderNodeNormalMap')
    fin.node_tree.links.new(tn.outputs[0], nm.inputs['Color'])
    fin.node_tree.links.new(nm.outputs[0], bs.inputs['Normal'])
    bs.inputs['Roughness'].default_value = 0.45
    bs.inputs['Metallic'].default_value = 0.0
    bs.inputs['Specular IOR Level'].default_value = 0.5
    ob.data.materials.clear()
    ob.data.materials.append(fin)
    for p in ob.data.polygons:
        p.material_index = 0
    # el color va en JPEG dentro del GLB (una imagen recién horneada se empaqueta en PNG y pesa cuatro veces más)
    IMAGEN.filepath_raw = os.path.join(tempfile.gettempdir(), 'tapadera_atlas.jpg')
    IMAGEN.save(quality=93)
    IMAGEN.pack()
    IMAGEN_N.pack()
    hechos = []
    for k, nom in enumerate(PARTES):
        me = ob.data.copy()
        bm = bmesh.new()
        bm.from_mesh(me)
        capa = bm.faces.layers.int['parte']
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[capa] != k], context='FACES')
        bm.to_mesh(me)
        bm.free()
        me.name = nom
        # el rojo del trapo = cuánto se mueve (0 en el nudo, 1 en las puntas)
        if nom == 'int_trapo':
            s = [d.value for d in me.attributes['s'].data]
        for a in ('lp', 'parte') + ATRIBUTOS:
            if a in me.attributes:
                me.attributes.remove(me.attributes[a])
        if nom == 'int_trapo':
            col = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
            for i, d in enumerate(col.data):
                d.color = (s[i], 0.0, 0.0, 1.0)
            me.color_attributes.active_color = col
        o = bpy.data.objects.new(nom, me)
        esc.collection.objects.link(o)
        hechos.append(o)
    bpy.data.objects.remove(ob)
    return hechos


def main():
    global IMAGEN, IMAGEN_N
    t0 = time.time()
    gpu()
    IMAGEN = bpy.data.images.new('tapadera_atlas', RES, RES)
    IMAGEN.file_format = 'JPEG'
    IMAGEN_N = bpy.data.images.new('tapadera_normal', RES, RES)
    IMAGEN_N.colorspace_settings.name = 'Non-Color'
    IMAGEN_N.file_format = 'PNG'
    disco()
    cerco()
    remaches_fuera()
    chapa()
    asa()
    trapo()
    arpillera()
    correa()
    mango()
    hechos = termina()
    bpy.ops.object.select_all(action='DESELECT')
    for o in hechos:
        o.select_set(True)
    os.makedirs(os.path.dirname(SALIDA), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=SALIDA, export_format='GLB', use_selection=True, export_yup=True, export_image_format='AUTO',
                              export_image_quality=93, export_tangents=False, export_animations=False, export_vertex_color='ACTIVE')
    pts = [V((v.co.x, v.co.z, -v.co.y)) for o in hechos for v in o.data.vertices]
    caja = [(min(q[i] for q in pts), max(q[i] for q in pts)) for i in range(3)]
    tri = {o.name: sum(len(f.vertices) - 2 for f in o.data.polygons) for o in hechos}
    print('PIEZA tapadera: %d tri %s' % (sum(tri.values()), tri))
    rojo = [d.color[0] for d in next(o for o in hechos if o.name == 'int_trapo').data.color_attributes['Col'].data]
    print('PIEZA trapo: rojo %.2f..%.2f' % (min(rojo), max(rojo)))
    print('PIEZA caja Godot x %.4f..%.4f y %.4f..%.4f z %.4f..%.4f | atlas %d | %.0f s' % (*caja[0], *caja[1], *caja[2], RES, time.time() - t0))
    # contrato
    disco_o = hechos[0]
    dp = [V((v.co.x, v.co.z, -v.co.y)) for v in disco_o.data.vertices]
    print('PIEZA radio disco max %.4f (x %.4f y %.4f)' % (max(math.hypot(p.x, p.y) for p in dp), max(abs(p.x) for p in dp), max(abs(p.y) for p in dp)))
    print('PIEZA disco, z minimo en la franja del brazo (|y|<0.06): %.4f' % min(p.z for p in dp if abs(p.y) < 0.06))
    peor = {}
    mango_r = 9.0
    for o in hechos:
        for v in o.data.vertices:
            x, y, z = v.co.x, v.co.z, -v.co.y
            d = math.hypot(y, z - EJE_Z)
            if x > MANGO_X + 0.035 and d < peor.get(o.name, 9.0):
                peor[o.name] = d
    print('PIEZA hueco del brazo: distancia minima al eje (x > -0.085) por malla %s' % {k: round(v, 4) for k, v in peor.items()})


main()
