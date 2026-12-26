# Lámina 03 · La hondonada de los carboneiros. Los trineos miran a +Y (en Godot, -Z).
import math
from mathutils import Matrix, Vector, noise
from taller import Pieza, TAU
from comunes import farol, tejado, triskel, muro, escudo

PIEZAS = {}
ALTO_RAMPA = 1.035


def pieza(f):
    PIEZAS[f.__name__] = f
    return f


def saco(p, c, r, h):
    """Saco de arpillera abierto, panzudo, lleno de carbón, con dos lazadas y sus caídas."""
    c = Vector(c)
    s = p.rnd.uniform(0, 50)

    def radio(v, a):
        panza = 0.72 + 0.62 * math.sin(math.pi * min(v * 0.92 + 0.16, 1.0)) ** 0.8 * 0.62
        return r * panza * (1 + 0.05 * math.sin(a * 7 + s) * v + 0.10 * noise.noise(Vector((math.cos(a) * 1.7 + s, math.sin(a) * 1.7, v * 2.2))))

    def f(u, v):
        a = TAU * u
        q = radio(v, a)
        if v < 0.12:
            q *= 0.55 + 0.45 * math.sqrt(v / 0.12)
        return c + Vector((math.cos(a) * q, math.sin(a) * q, h * v + 0.025 * math.sin(a * 5 + s) * v))
    p.superficie(f, 34, 14, 'tela', tono=0.6)
    p.superficie(lambda u, v: c + Vector((math.cos(TAU * u) * radio(0.96, TAU * u) * 0.94 * v, math.sin(TAU * u) * radio(0.96, TAU * u) * 0.94 * v, h * 0.86 + 0.10 * (1 - v))), 26, 4, 'carbon')
    # dobladillo
    p.cuerda([f(i / 16, 1.0) for i in range(16)], 0.034, 'tela', cerrada=True, trenza=False)
    for i in range(24):
        a, q = p.rnd.uniform(0, TAU), p.rnd.random() ** 0.6 * r * 0.72
        p.casco(c + Vector((math.cos(a) * q, math.sin(a) * q, h * 0.94 + (1 - q / r) * 0.17)), p.rnd.uniform(0.075, 0.13))
    return f


def trineo(nombre, sacos, L, W, semilla):
    p = Pieza(nombre, 2048 if sacos > 1 else 1024, semilla)
    # patines: tabla gruesa que se curva en la punta de delante
    for s in (-1, 1):
        x = s * W / 2
        abajo, arriba = [(-L / 2, 0.0)], [(-L / 2, 0.15)]
        n = 9
        for i in range(n + 1):
            t = i / n
            a = t * math.radians(78)
            R = 0.46
            cy = L / 2 - 0.42
            abajo.append((cy + math.sin(a) * R, R - math.cos(a) * R))
            arriba.append((cy + math.sin(a) * (R - 0.15), R - math.cos(a) * (R - 0.15)))
        p.perfil(abajo + arriba[::-1], 0.135, (x, 0, 0), mat='madera', bisel=0.025, tono=0.85)
        p.bola((x, L / 2 - 0.42 + math.sin(math.radians(78)) * 0.385, 0.46 - math.cos(math.radians(78)) * 0.385), 0.098, 'madera', 3, tono=0.95)
        for y in (-L * 0.34, 0.0, L * 0.24):
            p.caja((0.12, 0.14, 0.20), (x, y, 0.23), mat='oscura')
            p.bola((x + s * 0.075, y, 0.10), 0.030, 'hierro', 2, tono=1)
        p.caja((0.13, L * 0.98, 0.095), (x * 0.94, -0.04, 0.37), mat='madera', tono=0.7)
        p.caja((0.11, L * 0.90, 0.08), (x * 0.42, -0.06, 0.37), mat='madera', tono=0.4)
    for y in (-L * 0.38, -L * 0.02, L * 0.30):
        p.caja((W + 0.22, 0.13, 0.10), (0, y, 0.30), mat='oscura')
    p.caja((W + 0.26, 0.11, 0.10), (0, -L * 0.44, 0.43), mat='oscura')
    p.caja((W + 0.26, 0.11, 0.10), (0, L * 0.34, 0.43), mat='oscura')
    r, h = (0.43, 0.66)
    centros = [-0.42, 0.42] if sacos == 2 else [-0.02]
    for y in centros:
        saco(p, (0, y - 0.05, 0.42), r, h)
    # atado: vuelta por la panza y dos aspas que bajan a los largueros
    zb = 0.42 + h * 0.42
    ry = (0.42 if sacos == 2 else 0.0) + r * 1.14
    for dz, k in ((0.0, 1.0), (-0.20, 0.985)):
        q = []
        for i in range(20):
            a = TAU * i / 20
            sx = math.copysign(abs(math.cos(a)) ** 0.8, math.cos(a))
            q.append((sx * r * 1.14 * k, math.sin(a) * ry * k - 0.05, zb + dz))
        if dz == 0.0 or sacos == 1:
            p.cuerda(q, 0.032, cerrada=True)
    for s in (-1, 1):
        for y in centros:
            for t in (-1, 1):
                p.cuerda([(s * r * 0.80, y - 0.05, 0.42 + h * 1.03), (s * r * 1.10, y - 0.05 + t * 0.10, 0.42 + h * 0.66), (s * r * 1.14, y - 0.05 + t * 0.20, 0.42 + h * 0.36), (s * W / 2 * 0.98, y - 0.05 + t * 0.27, 0.36)], 0.030)
            p.bola((s * r * 0.86, y - 0.05, 0.42 + h * 1.0), 0.070, 'cuerda', 2)
    for y in centros:
        p.cuerda([(-r * 0.80, y - 0.05, 0.42 + h * 1.03), (-r * 0.4, y - 0.05, 0.42 + h * 1.20), (r * 0.4, y - 0.05, 0.42 + h * 1.20), (r * 0.80, y - 0.05, 0.42 + h * 1.03)], 0.030)
    return p


@pieza
def cb_trineo_dos():
    return trineo('cb_trineo_dos', 2, 2.05, 0.92, 201)


@pieza
def cb_trineo_uno():
    return trineo('cb_trineo_uno', 1, 1.55, 0.88, 202)


@pieza
def cb_freno():
    """El freno: horquilla de madera con pasador de hierro y palanca (nodo `palanca`, gira en X). Echada hacia +Y cierra el paso del patín."""
    p = Pieza('cb_freno', 1024, 203)
    p.musgo = 0.3
    p.caja((0.62, 0.46, 0.16), (0, 0, 0.06), mat='oscura', bisel=0.03)
    for s in (-1, 1):
        p.caja((0.16, 0.34, 0.80), (s * 0.175, 0, 0.46), mat='madera', bisel=0.04)
        p.tubo((s * 0.26, 0, 0.62), (s * 0.31, 0, 0.62), 0.085, 'hierro', 10, tosco=0, bisel=0.02)
    p.caja((0.20, 0.36, 0.26), (0, 0, 0.24), mat='oscura')
    p.abre('palanca', (0, 0, 0.62))
    p.mueve((0, 0, 0.62), (-38, 0, 0))
    p.musgo = 0
    p.caja((0.155, 0.17, 1.55), (0, 0, 0.42), mat='madera', bisel=0.04, tono=0.95)
    p.caja((0.17, 0.20, 0.10), (0, 0, 1.02), mat='hierro', bisel=0.015)
    p.bola((0, 0, 1.21), 0.115, 'madera', 3, tono=0.9)
    p.caja((0.18, 0.24, 0.16), (0, 0, -0.34), mat='hierro', bisel=0.03)
    p.mueve()
    p.parte = ''
    return p


@pieza
def cb_rampa_tablas():
    """Rampa de los trineos: dos casillas de largo por una de ancho, tablas a lo largo y barandillas. Sube hacia +Y."""
    p = Pieza('cb_rampa_tablas', 1024, 204)
    L = math.hypot(4.6, ALTO_RAMPA)
    W = 2.2
    p.mueve((0, 0, 0), (math.degrees(math.atan2(ALTO_RAMPA, 4.6)), 0, 0))
    n = 7
    w = (W - 0.26) / n
    for i in range(n):
        for k in range(2):
            c = L * 0.5 + (0.35 if i % 2 else -0.35)
            y0, y1 = ((0, c), (c, L))[k]
            p.caja((w * 0.95, y1 - y0 - 0.015, 0.11), (-W / 2 + 0.13 + w * (i + 0.5), (y0 + y1) / 2, -0.005), mat='madera', bisel=0.018, tosco=0.6)
    for y in (0.35, L * 0.5, L - 0.35):
        p.caja((W, 0.18, 0.13), (0, y, -0.11), mat='oscura')
    for s in (-1, 1):
        for k in range(2):
            p.caja((0.17, L / 2 * 0.99, 0.30), (s * W / 2, L * (k + 0.5) / 2, 0.07), mat='oscura', bisel=0.035)
        for y in (0.10, L * 0.5, L - 0.10):
            p.caja((0.20, 0.13, 0.33), (s * W / 2, y, 0.07), mat='hierro', bisel=0.016)
    p.mueve()
    p.musgo = 0.6
    for s in (-1, 1):
        for y in (1.6, 2.9, 4.2):
            z = ALTO_RAMPA * y / 4.6
            p.caja((0.19, 0.19, z + 0.12), (s * W / 2, y, z / 2 - 0.10), mat='oscura')
            p.caja((0.11, 0.11, z * 1.25), (s * W / 2, y - z * 0.42, z * 0.45), (-42, 0, 0), 'oscura')
    return p


@pieza
def cb_plataforma():
    """Un lado de la pesada (una casilla): tablas con marco y cantoneras de hierro. Baja con el peso."""
    p = Pieza('cb_plataforma', 1024, 205)
    A = 2.16
    for k in range(7):
        w = (A - 0.30) / 7
        p.caja((A - 0.30, w * 0.955, 0.13), (0, -A / 2 + 0.15 + w * (k + 0.5), -0.03), mat='madera', bisel=0.02, tosco=0.6)
    for s in (-1, 1):
        p.caja((A, 0.17, 0.26), (0, s * (A / 2 - 0.085), -0.05), mat='oscura', bisel=0.03)
        p.caja((0.17, A, 0.26), (s * (A / 2 - 0.085), 0, -0.05), mat='oscura', bisel=0.03)
        p.caja((A - 0.36, 0.055, 0.03), (0, s * (A / 2 - 0.20), 0.045), mat='hierro', bisel=0.008)
        p.caja((0.055, A - 0.36, 0.03), (s * (A / 2 - 0.20), 0, 0.045), mat='hierro', bisel=0.008)
        for t in (-1, 1):
            p.caja((0.42, 0.13, 0.285), (s * (A / 2 - 0.20), t * (A / 2 - 0.055), -0.05), mat='hierro', bisel=0.015)
            p.caja((0.13, 0.42, 0.285), (s * (A / 2 - 0.055), t * (A / 2 - 0.20), -0.05), mat='hierro', bisel=0.015)
            for dx, dy in ((0.055, 0.055), (0.32, 0.055), (0.055, 0.32)):
                p.bola((s * (A / 2 - dx), t * (A / 2 - dy), 0.10), 0.036, 'hierro', 2, achata=(1, 1, 0.6), tono=1)
    return p


@pieza
def cb_tope_dial():
    """Entre las dos plataformas: tope forrado de cuerda y, encima, el dial de latón. La aguja (nodo `aguja`) gira en Y."""
    p = Pieza('cb_tope_dial', 1024, 206)
    p.caja((0.44, 1.30, 0.16), (0, -0.10, 0.06), mat='hierro', bisel=0.025)
    for y in (-0.62, 0.42):
        for s in (-1, 1):
            p.bola((s * 0.13, y, 0.155), 0.045, 'hierro', 2, achata=(1, 1, 0.7), tono=1)
    p.caja((0.24, 1.02, 0.62), (0, -0.10, 0.44), mat='oscura', bisel=0.04)
    for k in range(9):                       # vueltas de cuerda sobre el tope
        y = -0.52 + 0.098 * k
        q = [(-0.17, y, 0.20), (-0.175, y, 0.50), (-0.13, y, 0.76), (0, y, 0.815), (0.13, y, 0.76), (0.175, y, 0.50), (0.17, y, 0.20), (0, y, 0.14)]
        p.cuerda(q, 0.054, cerrada=True, lados=10)
    p.caja((0.22, 0.22, 1.70), (0, 0.46, 0.90), mat='oscura', bisel=0.035)
    p.caja((0.30, 0.30, 0.09), (0, 0.46, 1.50), mat='hierro', bisel=0.015)
    # dial: media luna con cerco, marcas y muelle de pivote. Mira al sur, un poco hacia arriba.
    c = Vector((0, 0.34, 1.76))
    p.mueve(c, (-14, 0, 0))
    R = 0.60
    borde = [(math.cos(math.pi * i / 22) * R, math.sin(math.pi * i / 22) * R) for i in range(23)]
    p.perfil(borde + [(-R, -0.13), (R, -0.13)], 0.10, (0, 0.03, 0), (0, 0, -90), 'oscura', bisel=0.02)
    dentro = [(y * 0.93, z * 0.93) for y, z in borde]
    p.perfil(dentro + [(-R * 0.93, -0.08), (R * 0.93, -0.08)], 0.05, (0, -0.030, 0), (0, 0, -90), 'corte', bisel=0.01, tono=0.75)
    p.cuerda([(y * 0.97, -0.055, z * 0.97) for y, z in borde], 0.036, 'oro', trenza=False)
    p.cuerda([(-R * 0.97, -0.055, 0), (-R * 0.97, -0.055, -0.105), (R * 0.97, -0.055, -0.105), (R * 0.97, -0.055, 0)], 0.036, 'oro', trenza=False)
    for i in range(1, 12):
        a = math.pi * i / 12
        L = 0.15 if i % 3 == 0 else 0.085
        q = R * 0.84 - L / 2
        p.caja((0.024 if i % 3 else 0.036, 0.02, L), (math.cos(a) * q, -0.060, math.sin(a) * q), (0, 90 - math.degrees(a), 0), 'surco', bisel=0, tosco=0)
    p.abre('aguja', c + Vector((0, -0.09, 0)))
    p.perfil([(-0.045, -0.07), (0.045, -0.07), (0.030, 0.30), (0.075, 0.30), (0, 0.47), (-0.075, 0.30), (-0.030, 0.30)], 0.03, (0, -0.095, 0), (0, 0, -90), 'rojo', bisel=0.006, tono=0.8)
    p.tubo((0, -0.075, 0), (0, -0.14, 0), 0.078, 'oro', 14, tosco=0, bisel=0.018, tono=0.9)
    p.mueve()
    p.parte = ''
    return p


def carbonera(nombre, rota, semilla):
    p = Pieza(nombre, 1024, semilla)
    p.musgo = 0.35
    R, H = 1.85, 1.35
    s = 3.7

    def boca(a):                              # la rota está abierta al sur
        if not rota:
            return 0.0
        d = abs((a + math.pi / 2 + math.pi) % TAU - math.pi)
        return max(0.0, 1.0 - d / 0.62)

    def f(u, v):
        a = TAU * u
        t = v * math.pi / 2
        q = R * math.cos(t) ** 0.72 * (1 + 0.06 * noise.noise(Vector((math.cos(a) * 2 + s, math.sin(a) * 2, v * 3))))
        z = H * math.sin(t) ** 1.05
        d = Vector((math.cos(a), math.sin(a), 0.6)) * 0.07 * noise.noise(Vector((math.cos(a) * q * 3.4, math.sin(a) * q * 3.4, z * 3.4 + s)))
        b = boca(a)
        if b > 0 and v < 0.74:
            k = min(1.0, b * 2.4) * (0.85 + 0.35 * noise.noise(Vector((a * 5, v * 6, 2))))
            q *= 1 - 0.62 * k * (1 - v / 0.74) ** 0.4
        return Vector((math.cos(a) * q, math.sin(a) * q, z - 0.05)) + d
    p.superficie(f, 84, 24, 'tierra', tono=0.18)
    for i in range(13):                       # estacas al pie
        a = TAU * i / 13 + 0.2
        if boca(a) > 0:
            continue
        d = Vector((math.cos(a), math.sin(a), 0))
        p.tubo(d * (R + 0.16) - Vector((0, 0, 0.1)), d * (R - 0.22) + Vector((0, 0, 0.72)), 0.050, 'madera', 8, tapa='corte')
    if not rota:
        p.anillo((0, 0, H - 0.03), 0.13, 0.30, 0.16, 'tierra', 18, 'Z')
        p.tubo((0, 0, H - 0.02), (0, 0, H + 0.03), 0.14, 'surco', 14, tosco=0)
    else:
        for i in range(7):                    # maderos quemados que asoman por la boca
            x = -0.85 + 1.7 * i / 6
            p.tubo((x * 1.05, -R * 0.62 + abs(x) * 0.10, -0.05), (x * 0.45, -0.25, H * 0.88), 0.075, 'carbon', 8, musgo=0)
        for _ in range(46):                   # terrones del derrumbe, por el borde de la boca
            a = p.rnd.uniform(-0.15, math.pi + 0.15)
            k = p.rnd.uniform(0.92, 1.22)
            z = max(0.0, math.sin(a)) * H * 0.80 * k
            p.casco((math.cos(a) * 1.02 * k, -R * (0.90 - 0.42 * z / H) + p.rnd.uniform(-0.08, 0.10), z + 0.04), p.rnd.uniform(0.10, 0.23), 'tierra', (1.2, 1, 0.75))
        for x, g in ((-0.62, 24), (0.10, -8), (0.66, -30)):      # estacas tumbadas
            p.tubo((x, -R * 0.98, 0.10), (x + math.sin(math.radians(g)) * 1.1, -R * 0.42, H * 0.92), 0.06, 'oscura', 8, tapa='corte')
        for _ in range(95):
            t = p.rnd.random() ** 0.7
            a = p.rnd.uniform(0, TAU)
            q = Vector((math.cos(a) * 0.85 * t, -R * 0.80 + math.sin(a) * 0.62 * t, 0.46 * (1 - t) + 0.05))
            p.casco(q, p.rnd.uniform(0.08, 0.155))
    return p


@pieza
def cb_carbonera():
    return carbonera('cb_carbonera', False, 207)


@pieza
def cb_carbonera_rota():
    return carbonera('cb_carbonera_rota', True, 208)


@pieza
def cb_caseta():
    """Caseta de la pesada: piñón al sur con escudo, dintel de tres triskeles y hueco de 1,9 x 1,95 para la reja de dos hojas."""
    p = Pieza('cb_caseta', 2048, 209)
    X, YS, YN, H = 2.10, -1.05, 1.20, 2.45
    zc = 4.25
    p.musgo = 0.55
    for s in (-1, 1):
        muro(p, (s * X, YS), (s * 1.32, YS), 0, H, 0.44, alto=0.42)
        muro(p, (s * X, YS + 0.2), (s * X, YN), 0, H, 0.38, alto=0.42)
        for k in range(3):                    # jambas grandes
            p.bloque((0.46 + 0.08 * (k % 2), 0.60, 0.64), (s * 1.17, YS - 0.05, 0.33 + 0.65 * k), tosco=0.5)
    muro(p, (-X, YN), (X, YN), 0, H, 0.38, alto=0.42)
    p.bloque((3.10, 0.62, 0.62), (0, YS - 0.06, 2.27), tosco=0.45, musgo=0.35)
    for x in (-1.08, 0, 1.08):
        triskel(p, (x, YS - 0.375, 2.27), 0.215)
    p.bloque((2.4, 0.55, 0.16), (0, YS - 0.42, 0.04), tosco=0.5)
    vx = X + 0.62
    pend = (zc - H - 0.12) / vx
    for k in range(5):                        # piñón de piedra
        z = 2.62 + 0.30 * k
        w = 2 * (zc - 0.10 - z - 0.15) / pend
        if w > 0.4:
            muro(p, (-w / 2, YS + 0.03), (w / 2, YS + 0.03), z, z + 0.30, 0.36, alto=0.30)
            muro(p, (-w / 2, YN), (w / 2, YN), z, z + 0.30, 0.34, alto=0.30)
    ang = math.degrees(math.atan(pend))
    for s in (-1, 1):
        o = (s * vx, (YS - 0.42) if s > 0 else (YN + 0.36), zc - pend * vx + 0.05)
        tejado(p, o, (0, s, 0), (-s * vx, 0, pend * vx), YN - YS + 0.78, 7, musgo=0.95)
        for y in (YS - 0.32, YN + 0.26):
            p.caja((math.hypot(vx, pend * vx), 0.15, 0.22), (s * vx / 2, y, zc - pend * vx / 2 - 0.11), (0, s * ang, 0), 'oscura', bisel=0.03)
        for t in (0.42, 0.80):
            p.caja((0.18, 0.50, 0.18), (s * vx * t, YS - 0.22, zc - pend * vx * t - 0.28), mat='oscura', bisel=0.03)
    p.musgo = 0.8
    for k in range(6):
        w = (YN - YS + 0.82) / 6
        p.caja((0.32, w * 0.96, 0.10), (0, YS - 0.44 + w * (k + 0.5), zc + 0.10), mat='pizarra', bisel=0.02)
    p.musgo = 0
    p.caja((0.20, 0.30, 0.30), (0, YS - 0.40, zc - 0.05), mat='oscura', bisel=0.03)
    escudo(p, (0, YS - 0.30, 3.22), 0.50)
    p.caja((0.07, 0.42, 0.07), (-1.78, YS - 0.38, 2.02), mat='hierro', bisel=0.012)
    farol(p, (-1.78, YS - 0.54, 1.99), 1.3)
    return p


@pieza
def cb_reja_hoja():
    """Una hoja de la reja (0,95 x 1,9), bisagra en el origen; la otra es la misma girada media vuelta."""
    p = Pieza('cb_reja_hoja', 512, 210)
    W, H = 0.94, 1.90
    for k in range(5):
        x = 0.05 + (W - 0.10) * k / 4
        p.tubo((x, 0, 0.03), (x, 0, H), 0.034 if 0 < k < 4 else 0.046, 'hierro', 8, tosco=0.2)
    for z in (0.10, 0.66, 1.24, H - 0.06):
        p.caja((W, 0.075, 0.085), (W / 2, 0, z), mat='hierro', bisel=0.015)
    for z in (0.35, H - 0.35):
        p.tubo((0.0, 0, z - 0.09), (0.0, 0, z + 0.09), 0.062, 'hierro', 8, tosco=0, bisel=0.012, tono=0.9)
    return p


@pieza
def cb_contrapeso():
    """Bastidor lateral con la piedra colgada de una barra (nodo `peso`, sube y baja)."""
    p = Pieza('cb_contrapeso', 1024, 211)
    p.musgo = 0.4
    for s in (-1, 1):
        p.bloque((0.42, 0.46, 0.24), (s * 0.58, 0, 0.06))
        p.caja((0.22, 0.24, 3.60), (s * 0.58, 0, 1.85), mat='oscura', bisel=0.035)
        for z in (0.55, 3.45):
            p.caja((0.26, 0.28, 0.10), (s * 0.58, 0, z), mat='hierro', bisel=0.015)
    p.caja((1.62, 0.26, 0.24), (0, 0, 3.42), mat='oscura', bisel=0.04)
    p.caja((1.30, 0.18, 0.16), (0, 0, 0.42), mat='oscura')
    p.tubo((0, -0.19, 3.40), (0, 0.19, 3.40), 0.13, 'hierro', 14, tosco=0, bisel=0.02)
    p.abre('peso', (0, 0, 3.30))
    p.tubo((0, 0, 1.60), (0, 0, 3.32), 0.035, 'hierro', 8, tosco=0)
    p.anillo((0, 0, 1.62), 0.05, 0.10, 0.06, 'hierro', 14, 'Y')
    p.bloque((0.70, 0.52, 0.92), (0, 0, 1.08), tosco=0.5, musgo=0.4)
    p.caja((0.76, 0.12, 0.07), (0, 0, 1.40), mat='hierro', bisel=0.01)
    p.parte = ''
    return p


@pieza
def cb_cesto():
    p = Pieza('cb_cesto', 512, 212)
    n = 16
    H = 0.56

    def r(z):
        return 0.27 + 0.10 * (z / H) ** 0.8
    p.superficie(lambda u, v: Vector((math.cos(TAU * u) * r(H * v) * 0.95, math.sin(TAU * u) * r(H * v) * 0.95, H * v)), 24, 5, 'tela', grosor=0.012, tono=0.1)
    for f in range(9):                        # mimbres que pasan por fuera y por dentro
        z = 0.03 + H * f / 9
        q = []
        for i in range(n * 2):
            a = TAU * i / (n * 2)
            k = r(z) + (0.020 if (i // 2 + f) % 2 else -0.012)
            q.append((math.cos(a) * k, math.sin(a) * k, z))
        p.cuerda(q, 0.027, 'cuerda', cerrada=True, trenza=False, lados=6)
    p.cuerda([(math.cos(TAU * i / 14) * r(H) * 1.03, math.sin(TAU * i / 14) * r(H) * 1.03, H) for i in range(14)], 0.042, cerrada=True)
    for s in (-1, 1):
        p.cuerda([(s * r(H), -0.11, H), (s * (r(H) + 0.05), -0.08, H + 0.14), (s * (r(H) + 0.05), 0.08, H + 0.14), (s * r(H), 0.11, H)], 0.026)
    p.superficie(lambda u, v: Vector((math.cos(TAU * u) * r(H) * 0.92 * v, math.sin(TAU * u) * r(H) * 0.92 * v, H * 0.80 + 0.05 * (1 - v))), 16, 3, 'carbon')
    for _ in range(12):
        a, q = p.rnd.uniform(0, TAU), p.rnd.random() ** 0.5 * 0.24
        p.casco((math.cos(a) * q, math.sin(a) * q, H * 0.86 + (0.24 - q) * 0.4), p.rnd.uniform(0.06, 0.095))
    return p


@pieza
def cb_rastrillo():
    """Horca clavada en la tierra, algo tumbada."""
    p = Pieza('cb_rastrillo', 512, 213)
    p.mueve((0, 0, 0), (0, 13, 0))
    p.tubo((0, 0, -0.05), (0, 0, 1.42), 0.036, 'madera', 8)
    p.caja((0.36, 0.07, 0.08), (0, 0, 1.42), mat='hierro', bisel=0.012)
    for x in (-0.15, 0, 0.15):
        p.cuerda([(x, 0, 1.42), (x * 1.15, -0.02, 1.60), (x * 1.05, 0.03, 1.84)], 0.022, 'hierro', trenza=False, lados=6)
    p.mueve()
    return p


@pieza
def cb_lenera():
    """Leñera techada: 2,6 de ancho, abierta al sur, con los troncos apilados."""
    p = Pieza('cb_lenera', 2048, 214)
    X, YS, YN = 1.18, -0.62, 0.62
    p.musgo = 0.4
    for s in (-1, 1):
        p.caja((0.19, 0.19, 1.95), (s * X, YS, 0.98), mat='oscura', bisel=0.03)
        p.caja((0.19, 0.19, 2.35), (s * X, YN, 1.18), mat='oscura', bisel=0.03)
        p.caja((0.13, 0.12, 0.62), (s * (X - 0.24), YS, 1.72), (0, s * 45, 0), 'oscura')
        p.caja((0.15, 1.75, 0.17), (s * X, 0, 2.20), (17, 0, 0), 'oscura')
    p.caja((X * 2 + 0.55, 0.19, 0.19), (0, YS, 1.98), mat='oscura', bisel=0.03)
    p.caja((X * 2 + 0.55, 0.19, 0.19), (0, YN, 2.38), mat='oscura', bisel=0.03)
    muro(p, (-X, YN), (X, YN), 0, 1.25, 0.26, alto=0.40)
    tejado(p, (-X - 0.42, YS - 0.50, 1.98), (1, 0, 0), (0, 2.20, 0.68), X * 2 + 0.84, 6, musgo=0.95)
    p.musgo = 0
    for y in (-0.3, 0.3):
        p.caja((X * 2 - 0.2, 0.13, 0.12), (0, y, 0.06), mat='oscura')
    r = 0.135
    for f in range(6):
        n = 8 - (f > 3) * (f - 3)
        for i in range(n):
            x = -0.92 + 0.262 * i + (0.131 if f % 2 else 0) + p.rnd.uniform(-0.015, 0.015)
            if x > 1.0:
                continue
            z = 0.12 + r + f * r * 1.74
            q = r * p.rnd.uniform(0.82, 1.02)
            p.tubo((x, YS + 0.10 + p.rnd.uniform(-0.06, 0.04), z), (x, YN - 0.18, z), q, 'oscura', 9, tapa='corte', tono=p.rnd.uniform(0.3, 1.0))
    return p


@pieza
def cb_farol_horca():
    """Poste con brazo y farol grande, como en los dos altos de la lámina."""
    p = Pieza('cb_farol_horca', 1024, 215)
    p.musgo = 0.5
    p.caja((0.23, 0.23, 2.75), (0, 0, 1.33), mat='oscura', bisel=0.04)
    p.caja((1.30, 0.17, 0.18), (0.46, 0, 2.52), mat='oscura', bisel=0.03)
    p.caja((0.14, 0.13, 0.78), (0.32, 0, 2.22), (0, 45, 0), 'oscura')
    p.caja((0.29, 0.29, 0.10), (0, 0, 2.52), mat='hierro', bisel=0.015)
    p.musgo = 0
    p.anillo((0.86, 0, 2.38), 0.035, 0.065, 0.03, 'hierro', 12, 'Y')
    farol(p, (0.86, 0, 2.33), 1.6)
    return p
