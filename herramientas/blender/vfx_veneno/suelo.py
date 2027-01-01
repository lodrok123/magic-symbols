# La mancha del suelo de la nube (borde a trazo; el radio 1 es el radio REAL que hace daño) y los anillos del aviso «a trazo».
# Todo tumbado en el plano XY de Blender (XZ en Godot).
import math
import random
from mathutils import Vector
import comun as c


def mancha_nube(semilla=27):
    """Relleno casi transparente y borde a TRAZO: una línea fina, interrumpida, de ondas irregulares y alguna punta suelta; sin radios hacia dentro.
    COLOR: R = 0, G = 1 en el trazo, B = azar, A = opacidad. Nada pasa de radio 1 (el radio REAL que hace daño)."""
    rng = random.Random(semilla)

    def linea(a):
        return 0.962 + 0.020 * c.ruido((math.cos(a) * 4.5, math.sin(a) * 4.5, 1)) + 0.008 * math.sin(a * 17 + 2.0 * math.sin(a * 3))
    n, m = 200, 14
    verts, caras, cols = [Vector((0, 0, 0))], [], [(0.0, 0.0, 0.5, 0.05)]
    for k in range(1, m + 1):
        t = k / m
        tt = 1.0 - (1.0 - t) ** 1.6
        for i in range(n):
            a = i / n * c.TAU
            r = linea(a) * tt
            p = Vector((math.cos(a) * r, math.sin(a) * r, 0.0))
            grumo = 0.5 + 0.5 * c.ruido((p.x * 4.5, p.y * 4.5, 3))
            alfa = 0.04 + 0.05 * grumo * c.suave(0.2, 0.7, tt) + 0.17 * c.suave(0.72, 1.0, tt)
            verts.append(p)
            cols.append((0.0, 0.0, grumo, alfa if k < m else 0.0))
    for i in range(n):
        caras.append((0, 1 + i, 1 + (i + 1) % n))
    for k in range(m - 1):
        for i in range(n):
            a, b = 1 + k * n + i, 1 + k * n + (i + 1) % n
            caras.append((a, a + n, b + n, b))

    def cinta(puntos, ancho):
        ini = len(verts)
        q = len(puntos) - 1
        for i, p in enumerate(puntos):
            u = i / q
            tg = (puntos[min(i + 1, q)] - puntos[max(i - 1, 0)]).normalized()
            lado = Vector((-tg.y, tg.x, 0.0))
            w = ancho * math.sin(math.pi * (0.05 + 0.90 * u)) ** 0.6 * (1.0 + 0.45 * math.sin(u * 8.0 + ancho * 900))
            for v in (-1.0, 0.0, 1.0):
                x = p + lado * v * max(w, 0.0015)
                if x.length > 1.0:
                    x = x * (1.0 / x.length)
                verts.append(Vector((x.x, x.y, 0.003)))
                cols.append((0.0, 1.0, 0.5, 0.92 if v == 0.0 else 0.25))
        for i in range(q):
            for k in range(2):
                a = ini + i * 3 + k
                caras.append((a, a + 1, a + 4, a + 3))
    a = 0.3
    while a < 0.3 + c.TAU - 0.2:
        largo = rng.uniform(0.30, 0.78)
        largo = min(largo, 0.3 + c.TAU - a - 0.08)
        pts = []
        for i in range(25):
            aa = a + largo * i / 24
            r = linea(aa)
            pts.append(Vector((math.cos(aa) * r, math.sin(aa) * r, 0.0)))
        cinta(pts, rng.uniform(0.012, 0.018))
        if rng.random() < 0.45:                                   # una punta suelta que se escapa del arranque, hacia dentro y corta
            pts = []
            for i in range(9):
                u = i / 8
                aa = a + 0.02 + 0.13 * u
                r = linea(aa) - 0.010 - 0.050 * u * u
                pts.append(Vector((math.cos(aa) * r, math.sin(aa) * r, 0.0)))
            cinta(pts, 0.009)
        a += largo + rng.uniform(0.07, 0.16)
    ob = c.objeto('mancha', verts, caras)
    c.colorea(ob, lambda i, co, nn: cols[i])
    return [ob]

def _trazo(nombre, radio, a0, a1, ancho, rng, gotas=True):
    n = 56
    verts, caras, cols = [], [], []
    fase = rng.uniform(0, 6)
    for i in range(n + 1):
        u = i / n
        a = a0 + (a1 - a0) * u
        # grosor vivo: más cargado cerca del arranque, afinado en los extremos
        w = ancho * (math.sin(math.pi * min(max(u * 0.94 + 0.03, 0.0), 1.0)) ** 0.55) * (1.0 + 0.38 * math.sin(u * 9.0 + fase) + 0.20 * math.sin(u * 23.0 + fase * 2))
        w = max(w, 0.002)
        r = radio + 0.008 * math.sin(u * 13.0 + fase)
        for k, v in enumerate((-1.0, -0.35, 0.35, 1.0)):
            rr = r + v * w
            verts.append(Vector((math.cos(a) * rr, math.sin(a) * rr, 0.0)))
            cols.append((1.0 if abs(v) < 0.5 else 0.0, u, 0.0, 1.0))
    for i in range(n):
        for k in range(3):
            p = i * 4 + k
            caras.append((p, p + 1, p + 5, p + 4))

    def disco(cx, cy, rr):
        ini = len(verts)
        verts.append(Vector((cx, cy, 0)))
        cols.append((1.0, 0.5, 0.0, 1.0))
        for i in range(12):
            a = i / 12 * c.TAU
            verts.append(Vector((cx + math.cos(a) * rr, cy + math.sin(a) * rr, 0)))
            cols.append((0.0, 0.5, 0.0, 1.0))
        for i in range(12):
            caras.append((ini, ini + 1 + i, ini + 1 + (i + 1) % 12))
    if gotas:
        a = a1 + math.copysign(0.09, a1 - a0)
        disco(math.cos(a) * radio, math.sin(a) * radio, ancho * 0.75)
        if rng.random() < 0.6:
            a = a0 + (a1 - a0) * rng.uniform(0.25, 0.75)
            disco(math.cos(a) * (radio - ancho * 3.2), math.sin(a) * (radio - ancho * 3.2), ancho * 0.55)
    return verts, caras, cols


def anillos():
    """Tres anillos (anillo_0 fuera … anillo_2 dentro) en tres trazos cada uno, y el punto del centro. Radio 1 = el radio real del aviso."""
    rng = random.Random(6)
    obs = []
    for k, (radio, ancho) in enumerate(((0.975, 0.027), (0.70, 0.022), (0.41, 0.019))):
        verts, caras, cols = [], [], []
        for t in range(3):
            a0 = t * c.TAU / 3 + k * 0.7 + rng.uniform(-0.08, 0.08)
            a1 = a0 + c.TAU / 3 * rng.uniform(0.78, 0.88)
            v, f, col = _trazo('t', radio, a0, a1, ancho * (0.9 if k else 1.0), rng, True)
            base = len(verts)
            verts += v
            cols += col
            caras += [tuple(i + base for i in cara) for cara in f]
        ob = c.objeto('anillo_%d' % k, verts, caras)
        c.colorea(ob, lambda i, co, nn, cols=cols: cols[i])
        obs.append(ob)
    n = 32
    verts = [Vector((0, 0, 0))]
    for i in range(n):
        a = i / n * c.TAU
        r = 0.065 + 0.030 * max(math.cos(a * 4 + 0.5), 0.0) ** 5
        verts.append(Vector((math.cos(a) * r, math.sin(a) * r, 0)))
    ob = c.objeto('centro', verts, [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)])
    c.colorea(ob, lambda i, co, nn: (1.0 if i == 0 else 0.3, 0.5, 0.0, 1.0))
    obs.append(ob)
    return obs


PIEZAS = {
    'mancha_nube': (mancha_nube, True),
    'anillos_aviso': (anillos, True),
}
