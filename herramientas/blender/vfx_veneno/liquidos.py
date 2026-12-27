# La salpicadura (corona_1..4: fases que se relevan), las gotas estiradas y el charco. Radio 1 = el radio del impacto.
import math
import random
from mathutils import Vector
import comun as c

# 5 lenguas finas, desiguales y muy tumbadas: (azimut en grados desde delante, alto, alcance hacia fuera, grosor). Delante no hay ninguna: no tapa a quien está dentro.
LENGUAS = [(66, 0.26, 0.40, 1.00), (128, 0.36, 0.30, 0.80), (190, 0.28, 0.44, 0.70), (252, 0.20, 0.38, 1.00), (303, 0.30, 0.34, 0.72)]
# fase: (radio del labio, alto del labio, largo de las lenguas, cuánto se abren, caída de la punta, agujeros de la membrana, gota suelta)
FASES = {1: (0.44, 0.110, 0.70, 0.70, 0.00, 0.60, 0.0), 2: (0.56, 0.130, 1.00, 1.00, 0.20, 0.30, 0.03),
         3: (0.70, 0.070, 0.82, 1.45, 0.72, 0.00, 0.11), 4: (0.82, 0.030, 0.50, 1.95, 0.94, -0.25, 0.18)}

def _colorea(ob, semilla):
    oc = c.ao(ob, 0.18, 20)
    zs = [v.co.z for v in ob.data.vertices]
    hi = max(zs)
    c.colorea(ob, lambda i, co, n: (min(max(co.z / hi, 0.0), 1.0), oc[i], 0.5 + 0.5 * c.ruido((co.x * 4, co.y * 4, co.z * 4 + semilla)), 1.0))


def corona(fase, semilla=4):
    rng = random.Random(semilla)
    radio, labio, largo, abre, cae, corte, suelta = FASES[fase]
    obs, bolas = [], []
    n = 96
    alturas, hay = [], []
    for i in range(n):
        a = i / n * c.TAU
        sube = 0.0
        for az, h, _, g in LENGUAS:
            d = (a - math.radians(az) + math.pi) % c.TAU - math.pi
            sube = max(sube, math.exp(-(d / 0.20) ** 2) * (0.8 + h))
        frente = c.suave(0.35, 0.95, math.cos(a))                 # la parte de delante, casi rasa
        alturas.append(max(labio * 0.62 * (0.55 + sube + 0.45 * c.ruido((a * 6, semilla, 0))) * (1.0 - 0.6 * frente), 0.012))
        hay.append(c.ruido((math.cos(a) * 3.3, math.sin(a) * 3.3, semilla + 2)) < corte - 0.18 or sube > 0.6)
    # sin membrana ni cordón en el pie (se leían como un segundo disco): solo lenguas y gotas
    for i in range(14):
        a = (i + rng.uniform(0.0, 0.8)) / 14 * c.TAU
        if math.cos(a) > 0.80:
            continue                                              # delante, limpio
        r = radio * rng.uniform(0.95, 1.25)
        z = max((0.05 + 0.22 * rng.random()) * largo * (1.0 - cae), 0.012)
        bolas.append((Vector((math.sin(a) * r, -math.cos(a) * r, z)), rng.uniform(0.014, 0.034)))    # las lenguas: se afinan hasta la punta, sin bola
    for az, h, fuera, g in LENGUAS:
        a = math.radians(az + rng.uniform(-9, 9))
        d = Vector((math.sin(a), -math.cos(a), 0))
        lado = Vector((-d.y, d.x, 0))
        alto = h * largo
        lejos = fuera * abre * 0.95
        p0 = d * radio * 0.98 + Vector((0, 0, 0.012))
        giro = rng.uniform(-0.12, 0.12)
        p1 = p0 + d * lejos * 0.22 + Vector((0, 0, alto * 0.70))
        p2 = p0 + d * lejos * 0.66 + lado * giro + Vector((0, 0, alto * 1.00 * (1.0 - 0.35 * cae)))
        p3 = p0 + d * lejos + lado * giro * 1.7
        p3.z = max(p0.z + alto * (0.72 - cae * 1.05), 0.015)
        pts = c.bezier(p0, p1, p2, p3, 18)
        desde = 0 if fase < 4 else 13                             # al final las lenguas se han soltado del pie
        radios = []
        for k in range(19):
            t = k / 18
            radios.append((0.075 * g * (1.0 - t) ** 2.0 + 0.022 * g * (1.0 - 0.75 * t) + 0.007) * (1.0 if fase < 3 else 0.80))
        obs.append(c.tubo('lengua', pts[desde:], radios[desde:], 10))
        if suelta > 0.0:
            dd = (pts[-1] - pts[-3]).normalized()
            q = pts[-1] + dd * (suelta * 0.6 + rng.uniform(0.02, 0.05))
            q.z = max(q.z, 0.02)
            bolas.append((q, 0.030 * g))
    if bolas:
        obs.append(c.bolas('puntas', bolas, sub=3))
    ob = c.junta('corona_%d' % fase, obs)
    c.funde(ob, 0.0095, alisa=3, tris=8000)
    _colorea(ob, fase)
    return [ob]

def gota(estirada=True):
    """Gota de 1 u de largo sobre +Z (la cabeza gorda hacia +Z)."""
    n = 14
    pts = [Vector((0, 0, -0.5 + i / n)) for i in range(n + 1)]
    radios = []
    for i in range(n + 1):
        t = i / n
        if estirada:
            r = 0.035 + 0.25 * math.sin(math.pi * min(max((t - 0.42) / 0.58, 0.0), 1.0) * 0.96 + 0.02) + 0.05 * (1 - t) * t
        else:
            r = 0.02 + 0.42 * math.sin(math.pi * min(max(t * 0.9 + 0.07, 0.0), 1.0)) * (0.55 + 0.45 * t)
        if i in (0, n):
            r *= 0.35
        radios.append(r)
    ob = c.tubo('gota', pts, radios, 16)
    c.funde(ob, 0.028, alisa=2, tris=700)
    _colorea_gota(ob)
    return [ob]


def _colorea_gota(ob):
    c.colorea(ob, lambda i, co, n: (min(max(co.z + 0.5, 0.0), 1.0), 1.0, 0.5, 1.0))


def charco(semilla=12):
    """Charco plano de contorno irregular, con brazos desiguales, borde en relieve fino y salpicaduras sueltas. Radio ≈ 1.
    COLOR.r = del centro (0) al borde (1) de cada mancha: con eso el shader pinta el interior y el canto."""
    rng = random.Random(semilla)
    verts, caras, cols = [], [], []

    def mancha(centro, borde, n, m, alto):
        ini = len(verts)
        verts.append(centro + Vector((0, 0, alto * 0.45)))
        cols.append((0.0, 1.0, 0.5, 1.0))
        bordes = [borde(i / n * c.TAU) for i in range(n)]
        for k in range(1, m + 1):
            tt = 1.0 - (1.0 - k / m) ** 2.0                       # más anillos cerca del borde
            for i in range(n):
                a = i / n * c.TAU
                r = bordes[i] * tt
                z = 0.0 if k == m else alto * (0.35 + 0.65 * math.exp(-((tt - 0.92) / 0.045) ** 2))
                p = centro + Vector((math.sin(a) * r, -math.cos(a) * r, z))
                verts.append(p)
                cols.append((tt, 1.0, 0.5 + 0.5 * c.ruido((p.x * 4, p.y * 4, 1)), 1.0))
        for i in range(n):
            caras.append((ini, ini + 1 + i, ini + 1 + (i + 1) % n))
        for k in range(m - 1):
            for i in range(n):
                a, b = ini + 1 + k * n + i, ini + 1 + k * n + (i + 1) % n
                caras.append((a, a + n, b + n, b))

    # LÓBULOS REDONDOS que nacen ANCHOS Y SUAVES del cuerpo (bultos sobre el radio, sin cortes ni cuellos): charco, nunca estrella ni asa. (azimut, cuánto asoma, semiancho)
    lobulos = ((0.55, 0.34, 0.66), (1.50, 0.16, 0.44), (2.20, 0.25, 0.52), (3.10, 0.14, 0.58), (3.95, 0.11, 0.40), (4.55, 0.29, 0.60), (5.55, 0.15, 0.48))

    def crudo(a):
        x, y = math.cos(a), math.sin(a)
        bulto = 0.0
        for az, asoma, ancho in lobulos:
            d = (a - az + math.pi) % c.TAU - math.pi
            if abs(d) < ancho:
                bulto = max(bulto, asoma * (1.0 - (d / ancho) ** 2) ** 0.8)
        return 0.70 + 0.05 * c.ruido((x * 2.3, y * 2.3, semilla)) + bulto

    def borde(a):
        return sum(crudo(a + k * 0.035) for k in (-2, -1, 0, 1, 2)) / 5.0      # redondea los valles
    mancha(Vector((0, 0, 0)), borde, 220, 22, 0.030)
    # salpicaduras sueltas: unas siguen a un brazo, otras van a su aire; todas distintas
    for az, dist, rr in ((0.50, 1.16, 0.085), (0.66, 1.30, 0.038), (1.86, 1.20, 0.055), (2.55, 0.98, 0.070), (3.55, 1.02, 0.040),
                         (4.12, 1.18, 0.090), (4.55, 1.30, 0.030), (5.70, 1.02, 0.060), (1.20, 0.98, 0.032)):
        cen = Vector((math.sin(az) * dist, -math.cos(az) * dist, 0.0))
        g = rng.uniform(0, 6.0)
        mancha(cen, lambda a, rr=rr, g=g: rr * (1.0 + 0.28 * math.sin(2 * a + g) + 0.12 * math.sin(3 * a + 2 * g)), 24, 6, 0.014)
    ob = c.objeto('charco', verts, caras)
    c.normales_fuera(ob)
    if ob.data.polygons[0].normal.z < 0:
        ob.data.flip_normals()
    c.colorea(ob, lambda i, co, nn: cols[i])
    return [ob]

PIEZAS = {
    'corona_1': (lambda: corona(1), True),
    'corona_2': (lambda: corona(2), True),
    'corona_3': (lambda: corona(3), True),
    'corona_4': (lambda: corona(4), True),
    'gota_b': (lambda: gota(False), True),
    'charco': (charco, True),
}
