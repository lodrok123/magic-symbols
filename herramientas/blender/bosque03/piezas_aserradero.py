# Lámina 02 · La rampa del aserradero. +Y = adelante (en Godot, -Z); el tirador del carro, detrás (-Y).
import math
from mathutils import Vector
from mathutils import Matrix
from taller import Pieza, TAU
from comunes import farol, tejado, triskel, muro, escudo, monton, hachas

PIEZAS = {}


def pieza(f):
    PIEZAS[f.__name__] = f
    return f


def tablones(p, centro, ancho, largo, capas, grueso, por_capa, semilla_mat='clara'):
    """Pila de tablones recién serrados, a lo largo de Y."""
    c = Vector(centro)
    for k in range(capas):
        w = ancho / por_capa
        for i in range(por_capa):
            p.caja((w * 0.95, largo * p.rnd.uniform(0.95, 1.03), grueso * 0.93),
                   c + Vector((-ancho / 2 + w * (i + 0.5) + p.rnd.uniform(-0.008, 0.008), p.rnd.uniform(-0.03, 0.03), grueso * (k + 0.5))),
                   (0, 0, p.rnd.uniform(-0.8, 0.8)), 'clara', bisel=0.014)


def lazada(p, y, ancho, z0, z1, r=0.026, nudo=True):
    """Cuerda que abraza la pila de lado a lado (plano X-Z) en `y`."""
    h = ancho / 2 + r * 0.7
    e = 0.03
    p.cuerda([(-h, y, z0), (-h, y, z1 - 0.10), (-h + e, y, z1 + r * 0.6), (0, y, z1 + r * 0.9), (h - e, y, z1 + r * 0.6), (h, y, z1 - 0.10), (h, y, z0)], r)
    if nudo:
        for a in (-1, 1):
            p.bola((a * 0.035, y, z1 + r * 1.6), r * 1.7, 'cuerda', 2, achata=(1.2, 1, 0.8))
        p.cuerda([(0.03, y, z1 + r * 1.5), (0.13, y + 0.05, z1 + r * 1.3), (0.20, y + 0.12, z1 + r * 0.6)], r * 0.8)


def carro(nombre, W, L, H, suelo, rueda, semilla, res=1024):
    """Vagoneta de madera con cantoneras de hierro. W ancho, L largo de la caja, H alto de los costados, `suelo` alto del fondo."""
    p = Pieza(nombre, res, semilla)
    g = 0.075
    # chasis: dos largueros y tres travesaños
    for s in (-1, 1):
        p.caja((0.10, L * 1.04, 0.12), (s * W * 0.33, 0, suelo - 0.06), mat='oscura')
    for y in (-L * 0.33, 0, L * 0.33):
        p.caja((W * 0.98, 0.11, 0.09), (0, y, suelo - 0.02), mat='oscura')
    p.caja((W * 0.92, L * 0.96, 0.05), (0, 0, suelo + 0.04), mat='madera')
    # costados, de dos tablas anchas algo abiertas hacia arriba
    n = 2
    h = H / n
    for s in (-1, 1):
        for k in range(n):
            z = suelo + 0.03 + h * (k + 0.5)
            ab = 0.030 * k
            p.caja((g, L, h * 0.965), (s * (W / 2 + ab), 0, z), (0, s * 5, 0), 'madera')
            p.caja((W + ab * 2, g, h * 0.965), (0, s * (L / 2 - g * 0.3 + ab), z), (-s * 5, 0, 0), 'madera')
    zt = suelo + 0.03 + H
    # borde de arriba, grueso
    for s in (-1, 1):
        p.caja((0.125, L + 0.20, 0.075), (s * (W / 2 + 0.045), 0, zt + 0.02), mat='oscura')
        p.caja((W + 0.22, 0.125, 0.075), (0, s * (L / 2 + 0.03), zt + 0.022), mat='oscura')
    # cantoneras y flejes de hierro con clavos
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caja((0.13, 0.13, H + 0.09), (sx * (W / 2 + 0.035), sy * (L / 2 + 0.012), suelo + 0.03 + H * 0.5), (-sy * 4, sx * 4, 0), 'hierro', bisel=0.016)
            for z in (0.18, 0.5, 0.82):
                p.bola((sx * (W / 2 + 0.108), sy * (L / 2 - 0.01), suelo + 0.03 + H * z), 0.021, 'hierro', 2, tono=0.95)
                p.bola((sx * (W / 2 + 0.01), sy * (L / 2 + 0.085), suelo + 0.03 + H * z), 0.021, 'hierro', 2, tono=0.95)
    for sx in (-1, 1):
        hachas(p, (sx * (W / 2 + 0.062), 0, suelo + 0.02 + H * 0.52), H * 0.50, 'x')
    hachas(p, (0, L / 2 + 0.062, suelo + 0.02 + H * 0.52), H * 0.46, 'y')
    # tirador: dos brazos de hierro que salen por detrás y suben, con el agarre de madera
    yb = -L / 2
    zm = zt + 0.20
    for s in (-1, 1):
        x = s * W * 0.36
        p.cuerda([(x, yb + 0.02, suelo + 0.10), (x, yb - 0.10, suelo + 0.16), (x, yb - 0.22, zt - 0.10), (x, yb - 0.30, zm)], 0.036, 'hierro', trenza=False, lados=8)
        p.bola((x, yb - 0.30, zm), 0.058, 'hierro', 2)
    p.tubo((-W * 0.36 - 0.10, yb - 0.30, zm), (W * 0.36 + 0.10, yb - 0.30, zm), 0.048, 'madera', 10, bisel=0.015)
    # ejes y ruedas (cada rueda, su nodo)
    ye = L * 0.31
    xr = W / 2 + 0.10
    for y in (-ye, ye):
        p.tubo((-xr, y, rueda), (xr, y, rueda), 0.045, 'hierro', 10)
        for s in (-1, 1):
            p.caja((0.09, 0.16, max(suelo - rueda, 0.08) + 0.08), (s * W * 0.33, y, (suelo + rueda) / 2 - 0.02), mat='oscura')
    i = 1
    for y in (ye, -ye):
        for s in (-1, 1):
            c = (s * xr, y, rueda)
            p.abre('rueda_%d' % i, c)
            p.rueda_maciza(c, rueda, 0.105, 8)
            i += 1
    p.parte = ''
    return p, zt


@pieza
def as_carro_ligero():
    p, zt = carro('as_carro_ligero', 0.86, 1.22, 0.42, 0.34, 0.235, 11)
    tablones(p, (0, 0.0, zt - 0.10), 0.70, 1.12, 2, 0.105, 3)
    lazada(p, 0.02, 0.72, zt - 0.02, zt + 0.11)
    return p


@pieza
def as_carro_cargado():
    p, zt = carro('as_carro_cargado', 1.06, 1.46, 0.50, 0.30, 0.27, 12, 2048)
    a = 0.13
    z = zt - 0.08
    for k, (w, l) in enumerate(((1.02, 1.50), (0.98, 1.46), (1.00, 1.42))):
        for s in (-1, 1):                         # dos fardos por piso
            tablones(p, (s * w * 0.255, p.rnd.uniform(-0.03, 0.03), z), w * 0.48, l, 2, a, 2)
        z += a * 2 + 0.035
        if k < 2:
            for y in (-0.42, 0.42):               # listones entre pisos
                p.caja((w * 0.98, 0.09, 0.045), (0, y, z - 0.018), mat='oscura')
    for y in (-0.40, 0.42):
        lazada(p, y, 1.02, zt - 0.02, z - 0.02, 0.030)
    p.cuerda([(0, -0.78, zt + 0.02), (0, -0.78, z - 0.12), (0, -0.74, z), (0, 0, z + 0.012), (0, 0.74, z), (0, 0.78, z - 0.12), (0, 0.78, zt + 0.02)], 0.030)
    return p


ALTO_RAMPA = 1.035       # lo que sube una rampa del juego en dos casillas de 2,3


@pieza
def as_rampa_tablas():
    p = Pieza('as_rampa_tablas', 2048, 21)
    L = math.hypot(4.6, ALTO_RAMPA)
    W = 4.5
    p.mueve((0, 0, 0), (math.degrees(math.atan2(ALTO_RAMPA, 4.6)), 0, 0))
    p.musgo = 0.25
    n = 17
    d = L / n
    for i in range(n):
        p.caja((W - 0.30 + p.rnd.uniform(-0.05, 0.05), d * 0.955, 0.12), (p.rnd.uniform(-0.02, 0.02), d * (i + 0.5), -0.005 + p.rnd.uniform(-0.008, 0.008)),
               (0, 0, p.rnd.uniform(-0.35, 0.35)), 'madera', bisel=0.024, tosco=0.8)
        for s in (-1, 1):
            p.bola((s * (W / 2 - 0.34), d * (i + 0.5), 0.057), 0.028, 'hierro', 2, achata=(1, 1, 0.6), tono=0.9)
    for s in (-1, 1):                              # largueros, en tres tramos con abrazaderas de hierro
        for k in range(3):
            y = L * (k + 0.5) / 3
            p.caja((0.20, L / 3 * 0.985, 0.26), (s * (W / 2 - 0.02), y, 0.06), mat='oscura', bisel=0.035)
        for k in range(4):
            y = min(max(L * k / 3, 0.10), L - 0.10)
            p.caja((0.23, 0.13, 0.29), (s * (W / 2 - 0.02), y, 0.06), mat='hierro', bisel=0.018)
            p.bola((s * (W / 2 - 0.02), y, 0.21), 0.034, 'hierro', 2, achata=(1, 1, 0.7), tono=0.95)
    p.mueve()
    p.musgo = 0.6
    for s in (-1, 1):                              # pies derechos que asoman por fuera
        for k in (1, 2, 3):
            y = 4.6 * k / 3 - 0.35
            z = ALTO_RAMPA * y / 4.6
            p.caja((0.20, 0.20, z + 0.30), (s * (W / 2 + 0.12), y, (z + 0.30) / 2 - 0.08), mat='oscura', bisel=0.03)
    return p


@pieza
def as_balanza_marco():
    """En medio de los dos platos, en el suelo. Postes en x=±2,36 al norte (y=+1,22); eje de la cruz a 2,20."""
    p = Pieza('as_balanza_marco', 2048, 31)
    X, Y = 2.36, 1.30
    # marco dorado a ras de suelo: dos huecos iguales
    mx, my = 2.215, 1.065
    for s in (-1, 1):
        p.caja((mx * 2 + 0.16, 0.15, 0.10), (0, s * my, 0.03), mat='oro', bisel=0.022, tosco=0.35, tono=0.5)
        for t in (-1, 1):
            p.bola((s * mx, t * my, 0.085), 0.055, 'oro', 2, achata=(1, 1, 0.6), tono=0.8)
    for x in (-mx, 0, mx):
        p.caja((0.15, my * 2 + 0.1, 0.10), (x, 0, 0.035), mat='oro', bisel=0.022, tosco=0.35, tono=0.5)
    # postes sobre piedra, viga y tornapuntas
    p.musgo = 0.7
    for s in (-1, 1):
        p.bloque((0.50, 0.50, 0.34), (s * X, Y, 0.15))
        p.caja((0.26, 0.26, 2.60), (s * X, Y, 1.55), mat='oscura', bisel=0.04)
        p.caja((0.30, 0.30, 0.10), (s * X, Y, 0.44), mat='hierro', bisel=0.015)
        p.caja((0.15, 0.13, 0.95), (s * (X - 0.36), Y, 2.52), (0, s * 45, 0), 'oscura')
        p.caja((0.18, 1.55, 0.20), (s * X, Y, 2.92), mat='oscura', bisel=0.03)
    p.caja((X * 2 + 0.7, 0.26, 0.24), (0, Y, 2.80), mat='oscura', bisel=0.04)
    p.caja((X * 2 + 0.9, 0.18, 0.20), (0, Y, 3.62), mat='oscura', bisel=0.03)
    for s in (-1, 1):
        p.caja((0.16, 0.16, 0.7), (s * X * 0.98, Y, 3.24), mat='oscura')
        for t in (-1, 1):                          # pares del testero
            p.caja((0.13, 1.18, 0.15), (s * (X + 0.32), Y + t * 0.47, 3.30), (-t * 38, 0, 0), 'oscura')
    tejado(p, (-X - 0.45, Y - 0.86, 3.10), (1, 0, 0), (0, 0.86, 0.68), X * 2 + 0.9, 5, musgo=0.95)
    tejado(p, (X + 0.45, Y + 0.86, 3.10), (-1, 0, 0), (0, -0.86, 0.68), X * 2 + 0.9, 5, musgo=0.95)
    p.musgo = 0.8
    for k in range(9):                             # caballete
        w = (X * 2 + 0.94) / 9
        p.caja((w * 0.96, 0.30, 0.09), (-X - 0.47 + w * (k + 0.5), Y, 3.80), (0, 0, p.rnd.uniform(-2, 2)), 'pizarra', bisel=0.02)
    p.musgo = 0.0
    # herraje de la cruz
    p.caja((0.12, 0.12, 0.62), (0, Y - 0.18, 2.50), mat='hierro', bisel=0.015)
    p.anillo((0, Y - 0.20, 2.20), 0.07, 0.13, 0.12, 'hierro', 16, 'Y')
    for s in (-1, 1):
        p.caja((0.07, 0.62, 0.07), (s * X, Y - 0.34, 2.36), mat='hierro', bisel=0.012)
        farol(p, (s * X, Y - 0.60, 2.32), 1.15)
    return p


@pieza
def as_balanza_cruz():
    """Romana dorada; eje de giro en el origen. La pesa es el nodo `pesa` y corre a lo largo de X."""
    p = Pieza('as_balanza_cruz', 1024, 32)
    p.caja((2.96, 0.09, 0.19), (0, 0, 0), mat='oro', bisel=0.018, tosco=0.25, tono=0.45)
    p.caja((2.98, 0.12, 0.035), (0, 0, 0.095), mat='oro', bisel=0.01, tosco=0.2, tono=0.9)
    p.caja((2.98, 0.12, 0.035), (0, 0, -0.095), mat='oro', bisel=0.01, tosco=0.2, tono=0.9)
    for i in range(-10, 11):
        g = i % 5 == 0
        p.caja((0.026, 0.02, 0.13 if g else 0.075), (i * 0.13, -0.048, 0.0 if g else 0.025), mat='surco', bisel=0.0, tosco=0.0)
    for s in (-1, 1):
        p.caja((0.24, 0.13, 0.30), (s * 1.44, 0, 0), mat='oro', bisel=0.03, tosco=0.3, tono=0.7)
        p.tubo((s * 1.44, -0.085, 0), (s * 1.44, 0.085, 0), 0.065, 'surco', 12, tosco=0)
        p.anillo((s * 1.44, -0.068, 0), 0.06, 0.095, 0.03, 'oro', 16, 'Y')
        p.anillo((s * 1.15, 0, -0.17), 0.045, 0.085, 0.05, 'oro', 14, 'Y')
    p.abre('pesa', (0, 0, 0))
    p.caja((0.34, 0.25, 0.40), (0, 0, 0.02), mat='oro', bisel=0.05, tosco=0.3, tono=0.75)
    p.caja((0.22, 0.17, 0.07), (0, 0, 0.245), mat='oro', bisel=0.02, tosco=0.3, tono=0.95)
    for x in (-1, 1):
        for z in (-1, 1):
            p.bola((x * 0.115, -0.125, 0.02 + z * 0.14), 0.024, 'oro', 2, tono=1.0)
    p.parte = ''
    return p


@pieza
def as_balanza_fiel():
    p = Pieza('as_balanza_fiel', 512, 33)
    p.perfil([(-0.075, 0.0), (0.075, 0.0), (0.045, 1.30), (0.17, 1.30), (0.0, 1.78), (-0.17, 1.30), (-0.045, 1.30)], 0.09, giro=(0, 0, 90), mat='oro', bisel=0.022, tono=0.7)
    p.anillo((0, 0, 1.22), 0.05, 0.10, 0.12, 'oro', 14, 'Z')
    p.bola((0, 0, 0), 0.15, 'oro', 3, tono=0.8)
    p.anillo((0, 0, 0.16), 0.06, 0.13, 0.07, 'oro', 14, 'Z')
    return p


@pieza
def as_balanza_plato():
    p = Pieza('as_balanza_plato', 1024, 34)
    A = 1.95
    for k in range(6):
        w = (A - 0.16) / 6
        p.caja((A - 0.16, w * 0.95, 0.12), (0, -A / 2 + 0.08 + w * (k + 0.5), -0.06), mat='madera', bisel=0.02, tosco=0.6)
    for s in (-1, 1):
        p.caja((A + 0.05, 0.12, 0.17), (0, s * A / 2, -0.065), mat='oro', bisel=0.025, tosco=0.3, tono=0.55)
        p.caja((0.12, A + 0.05, 0.17), (s * A / 2, 0, -0.065), mat='oro', bisel=0.025, tosco=0.3, tono=0.55)
        for t in (-1, 1):
            p.caja((0.24, 0.24, 0.20), (s * A / 2, t * A / 2, -0.06), mat='oro', bisel=0.035, tosco=0.3, tono=0.8)
            p.bola((s * A / 2, t * A / 2, 0.045), 0.05, 'oro', 2, achata=(1, 1, 0.6), tono=1.0)
    p.caja((0.55, 0.55, 0.62), (0, 0, -0.42), mat='oscura')
    p.caja((0.62, 0.62, 0.10), (0, 0, -0.17), mat='hierro', bisel=0.015)
    return p


@pieza
def as_farol_poste():
    p = Pieza('as_farol_poste', 1024, 35)
    p.musgo = 0.8
    p.bloque((0.46, 0.46, 0.30), (0, 0, 0.10))
    p.caja((0.21, 0.21, 2.05), (0, 0, 1.18), mat='oscura', bisel=0.035)
    p.caja((0.30, 0.30, 0.12), (0, 0, 2.22), mat='oscura', bisel=0.03)
    p.caja((0.20, 0.20, 0.12), (0, 0, 2.32), mat='oscura', bisel=0.04)
    p.musgo = 0.0
    p.caja((0.25, 0.25, 0.09), (0, 0, 1.62), mat='hierro', bisel=0.012)
    p.caja((0.08, 0.66, 0.08), (0, -0.30, 1.98), mat='hierro', bisel=0.015)
    p.cuerda([(0, -0.08, 1.64), (0, -0.28, 1.72), (0, -0.40, 1.95)], 0.028, 'hierro', trenza=False)
    farol(p, (0, -0.54, 1.94), 1.25)
    return p


@pieza
def as_cobertizo():
    """El cobertizo de la sierra: 5,4 de ancho, abierto al sur, con el piñón y el escudo a la vista. La sierra es el nodo `sierra` (sube y baja)."""
    p = Pieza('as_cobertizo', 2048, 41)
    X, YS, YN, H = 2.45, -1.35, 1.35, 2.35
    zc = 4.35                                           # cumbrera
    pend = (zc - H - 0.10) / (X + 0.55)
    p.musgo = 0.6
    muro(p, (-X, YN), (X, YN), 0, H, 0.34, alto=0.42)
    for s in (-1, 1):
        muro(p, (s * X, YN - 0.1), (s * X, 0.35), 0, 1.25, 0.32, alto=0.42)
        p.bloque((0.62, 0.62, 0.50), (s * X, YS, 0.20))
        p.bloque((0.54, 0.54, 0.46), (s * X, YS, 0.66))
        p.bloque((0.50, 0.50, 0.40), (s * X, YS, 1.08))
        p.caja((0.30, 0.30, 1.05), (s * X, YS, 1.72), mat='oscura', bisel=0.045)
        p.bloque((0.92, 0.42, 0.50), (s * (X - 0.05), YS - 0.05, H + 0.02), tosco=0.5, musgo=0.35)
        triskel(p, (s * (X - 0.05), YS - 0.262, H + 0.02), 0.20)
        p.caja((0.24, 0.24, H), (s * 0.95, YS + 0.15, H / 2), mat='oscura', bisel=0.035)
        p.caja((0.16, 0.14, 0.80), (s * 1.24, YS + 0.12, H - 0.28), (0, s * 45, 0), 'oscura')
        p.caja((0.16, 0.14, 0.80), (s * 0.66, YS + 0.12, H - 0.28), (0, -s * 45, 0), 'oscura')
    p.musgo = 0.3
    p.caja((X * 2 + 0.9, 0.30, 0.28), (0, YS + 0.02, H + 0.38), mat='oscura', bisel=0.045)
    # piñón de tablas de pie, con pares, péndolas y escudo
    n = 13
    for i in range(n):
        x = -X + (i + 0.5) * X * 2 / n
        z1 = zc - 0.18 - abs(x) * pend
        z0 = H + 0.46
        if z1 - z0 > 0.10:
            p.caja((X * 2 / n * 0.95, 0.09, z1 - z0), (x, YS + 0.12, (z0 + z1) / 2), mat='madera')
    ang = math.degrees(math.atan(pend))
    Lp = math.hypot(X + 0.62, pend * (X + 0.62))
    for s in (-1, 1):
        for y in (YS - 0.32, YS + 0.05, YN + 0.25):
            p.caja((Lp, 0.17, 0.24), (s * (X + 0.62) / 2, y, zc - pend * (X + 0.62) / 2 - 0.12), (0, s * ang, 0), 'oscura', bisel=0.035)
        p.caja((0.16, 0.16, 0.95), (s * 1.15, YS - 0.06, H + 0.86), mat='oscura')
        for t in (0.35, 0.78):                          # cabezas de correa que asoman
            p.caja((0.20, 0.62, 0.20), (s * (X + 0.3) * t, YS - 0.42, zc - pend * (X + 0.3) * t - 0.30), mat='oscura', bisel=0.035)
    p.caja((0.24, YN - YS + 1.05, 0.26), (0, 0, zc - 0.10), mat='oscura', bisel=0.04)
    escudo(p, (0, YS - 0.18, 3.36), 0.60)
    # tejado de pizarra
    vx = X + 0.66
    for s in (-1, 1):
        o = (s * vx, (YS - 0.45) if s > 0 else (YN + 0.45), zc - pend * vx + 0.06)
        tejado(p, o, (0, s, 0), (-s * vx, 0, pend * vx), YN - YS + 0.9, 9, musgo=0.85)
    p.musgo = 0.7
    for k in range(7):
        w = (YN - YS + 0.95) / 7
        p.caja((0.32, w * 0.96, 0.10), (0, YS - 0.47 + w * (k + 0.5), zc + 0.12), mat='pizarra', bisel=0.02)
    p.musgo = 0.0
    # el banco de la sierra
    for x in (-0.42, 0.42):
        p.caja((0.13, 0.16, 1.95), (x, -0.40, 1.0), mat='oscura')
    p.caja((1.10, 0.18, 0.16), (0, -0.40, 1.95), mat='oscura')
    p.caja((1.25, 1.35, 0.12), (0, -0.10, 0.62), mat='madera')
    for x in (-0.5, 0.5):
        for y in (-0.65, 0.45):
            p.caja((0.13, 0.13, 0.60), (x, y, 0.30), mat='oscura')
    p.tubo((-0.02, 0.0, 0.84), (-0.02, 1.0, 0.84), 0.17, 'oscura', 12, tapa='corte')
    farol(p, (-X + 0.55, YS - 0.12, 2.42), 1.2)
    farol(p, (X - 0.55, YS - 0.12, 2.42), 1.2)
    # tablones y virutas
    p.m = Matrix.Translation((1.62, 0.15, 0.0))
    for y in (-0.55, 0.55):
        p.caja((1.15, 0.13, 0.13), (0, y, 0.07), mat='oscura')
    tablones(p, (0, 0, 0.14), 1.05, 1.7, 5, 0.13, 4)
    for y in (-0.42, 0.45):
        lazada(p, y, 1.05, 0.14, 0.80)
    p.m = Matrix.Identity(4)
    monton(p, (-0.95, -1.75, 0), 0.62, 0.26, 'virutas', 150)
    p.abre('sierra', (0, -0.42, 1.25))
    dientes = [(-0.21, -0.62), (-0.21, 0.62), (0.13, 0.62)]
    for i in range(16):
        z = 0.62 - 1.24 * (i + 0.5) / 16
        dientes += [(0.225, z + 0.02), (0.13, z - 0.036)]
    p.perfil(dientes, 0.035, (0, -0.42, 1.25), (0, 0, -90), 'nitido', bisel=0.0)
    p.caja((0.80, 0.12, 0.12), (0, -0.42, 1.86), mat='hierro', bisel=0.015)
    p.parte = ''
    return p


@pieza
def as_noria():
    """La noria (nodo `rueda`, eje X) con su canal de madera. El agua la pone el juego. Mira al sur de lado: la rueda gira en el plano Y-Z."""
    p = Pieza('as_noria', 2048, 51)
    R, A, zc = 1.45, 0.85, 1.30
    p.musgo = 0.8
    for s in (-1, 1):
        p.bloque((0.42, 0.75, 0.70), (s * (A / 2 + 0.42), 0, 0.20))
        p.caja((0.24, 0.30, 0.95), (s * (A / 2 + 0.42), 0, 0.90), mat='oscura', bisel=0.04)
        p.caja((0.30, 0.42, 0.16), (s * (A / 2 + 0.42), 0, zc + 0.12), mat='hierro', bisel=0.02)
    # canal por arriba, de atrás hacia delante
    zt = zc + R + 0.42
    p.caja((A * 0.82, 2.7, 0.09), (0, 1.35, zt - 0.17), (3, 0, 0), 'oscura')
    for s in (-1, 1):
        p.caja((0.10, 2.7, 0.34), (s * A * 0.44, 1.35, zt - 0.02), (3, 0, 0), 'madera')
    for y in (0.25, 1.35, 2.45):
        p.caja((A + 0.22, 0.13, 0.13), (0, y, zt - 0.28), mat='oscura')
        p.caja((0.07, 0.15, 0.44), (-A * 0.5, y, zt - 0.03), mat='hierro', bisel=0.01)
        p.caja((0.07, 0.15, 0.44), (A * 0.5, y, zt - 0.03), mat='hierro', bisel=0.01)
    for s in (-1, 1):
        for y in (1.65, 2.45):
            p.caja((0.18, 0.18, zt - 0.3), (s * A * 0.42, y, (zt - 0.3) / 2), mat='oscura')
    p.abre('rueda', (0, 0, zc))
    p.musgo = 0.35
    c = Vector((0, 0, zc))
    N = 12
    for s in (-1, 1):
        x = s * A / 2
        for r0, r1 in ((R * 0.80, R),):
            for i in range(N):                      # la llanta, a tramos rectos
                a = TAU * (i + 0.5) / N
                largo = 2 * R * 0.92 * math.tan(math.pi / N) * 1.05
                p.caja((0.10, largo, R * 0.20), c + Vector((x, -math.sin(a) * R * 0.89, math.cos(a) * R * 0.89)), (math.degrees(a), 0, 0), 'madera')
        for i in range(N // 2):
            a = TAU * i / (N // 2)
            p.caja((0.09, 0.13, R * 0.82), c + Vector((x, -math.sin(a) * R * 0.43, math.cos(a) * R * 0.43)), (math.degrees(a), 0, 0), 'oscura')
        for i in range(N):
            a = TAU * i / N
            p.bola(c + Vector((x + s * 0.055, -math.sin(a) * R * 0.90, math.cos(a) * R * 0.90)), 0.035, 'hierro', 2)
        p.anillo(c + Vector((x, 0, 0)), 0.10, 0.26, 0.16, 'hierro', 18)
    for i in range(N):                              # palas
        a = TAU * i / N
        p.caja((A - 0.06, 0.07, R * 0.36), c + Vector((0, -math.sin(a) * R * 0.84, math.cos(a) * R * 0.84)), (math.degrees(a) + 14, 0, 0), 'oscura')
    p.tubo((-A / 2 - 0.55, 0, zc), (A / 2 + 0.55, 0, zc), 0.115, 'oscura', 12)
    p.parte = ''
    return p


@pieza
def as_tocon():
    p = Pieza('as_tocon', 1024, 61)
    p.musgo = 0.6
    R, H = 0.62, 0.95

    def lado(u, v):
        a = TAU * u
        from mathutils import noise
        q = 1 + 0.10 * math.cos(a * 5 + 1) + 0.05 * math.cos(a * 11) + noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, v * 2))) * 0.10
        r = R * q * (1.0 + 0.95 * (1 - v) ** 3.2 * (0.55 + 0.45 * math.cos(a * 5 + 1)))
        return Vector((math.cos(a) * r, math.sin(a) * r, -0.08 + (H + 0.08) * v + 0.05 * math.sin(a * 3) * v))
    p.superficie(lado, 60, 12, 'madera')
    p.superficie(lambda u, v: Vector((*(lado(u, 1).xy * v), H - 0.03 + 0.05 * math.sin(TAU * u * 3) * v + 0.015 * math.cos(v * 34))), 60, 14, 'corte', musgo=0)
    for a, z, r in ((-1.9, 0.62, 0.20), (-1.45, 0.40, 0.25), (-1.05, 0.66, 0.16), (-2.3, 0.33, 0.15)):
        d = Vector((math.cos(a), math.sin(a), 0))
        q = d * R * 1.10 + Vector((0, 0, z))
        p.tubo(q - d * 0.12 - Vector((0, 0, 0.10)), q + d * 0.05, r * 0.25, 'pie', 8, musgo=0)
        p.superficie(lambda u, v, q=q, d=d, r=r: q + d * 0.06 + Vector((math.cos(TAU * u) * r * math.sin(v * 1.75), math.sin(TAU * u) * r * math.sin(v * 1.75), r * 0.62 * math.cos(v * 1.75))), 18, 7, 'seta', musgo=0)
    return p


@pieza
def as_tablones():
    p = Pieza('as_tablones', 1024, 62)
    for y in (-0.6, 0.6):
        p.caja((1.35, 0.15, 0.15), (0, y, 0.075), mat='oscura')
    tablones(p, (0, 0, 0.15), 1.25, 1.9, 4, 0.14, 5)
    tablones(p, (-0.12, 0.03, 0.72), 0.98, 1.75, 2, 0.14, 4)
    lazada(p, -0.45, 1.25, 0.15, 0.74, nudo=False)
    lazada(p, 0.45, 1.25, 0.15, 0.74, nudo=False)
    return p


@pieza
def as_virutas():
    p = Pieza('as_virutas', 512, 63)
    monton(p, (0, 0, 0), 0.72, 0.30, 'virutas', 210)
    return p


@pieza
def as_barro():
    """El barrizal del carro cargado, con el centro donde el carro: dos roderas que vienen de atrás (-Y) y barro apilado en las ruedas."""
    p = Pieza('as_barro', 1024, 64)
    from mathutils import noise

    def suelo(u, v):
        x, y = (u - 0.5) * 2.7, -2.1 + v * 3.3
        z = noise.noise(Vector((x * 2.3, y * 2.3, 4))) * 0.05 + noise.noise(Vector((x * 6, y * 6, 1))) * 0.03 + 0.02
        for s in (-1, 1):
            d = abs(x - s * 0.63)
            z += 0.13 * math.exp(-((d - 0.17) / 0.085) ** 2) * (0.7 + 0.6 * noise.noise(Vector((y * 4, s * 3.0, x * 3))))
            z -= 0.10 * math.exp(-(d / 0.10) ** 2)
            for t in (-1, 1):
                z += 0.12 * math.exp(-(((x - s * 0.63) / 0.24) ** 2 + ((y - t * 0.45 - 0.22) / 0.20) ** 2))
        b = min(1.0, min(1 - abs(u - 0.5) * 2, 1 - abs(v - 0.5) * 2) * 5 + noise.noise(Vector((x * 1.7, y * 1.7, 9))) * 0.4)
        return Vector((x, y, z * max(b, 0) - 0.10 * (1 - max(b, 0))))
    p.superficie(suelo, 60, 72, 'barro')
    for _ in range(38):
        s = p.rnd.choice((-1, 1))
        p.casco((s * 0.63 + p.rnd.gauss(0, 0.17), p.rnd.uniform(-1.7, 0.9), 0.05), p.rnd.uniform(0.03, 0.085), 'barro', (1, 1, 0.7))
    return p


@pieza
def as_sillar_triskel():
    p = Pieza('as_sillar_triskel', 512, 65)
    p.musgo = 0.55
    p.bloque((1.25, 0.42, 0.86), (0, 0, 0.42), tosco=0.5)
    triskel(p, (0, -0.215, 0.43), 0.32)
    return p


@pieza
def as_caseta():
    """La caseta de piedra: hueco de reja en medio (1,5 x 1,9), dintel con triskel, dos faroles y tejado de pizarra. Fondo al norte."""
    p = Pieza('as_caseta', 2048, 71)
    X, YS, YN, H = 1.75, -0.95, 1.05, 2.75
    p.musgo = 0.65
    for s in (-1, 1):
        muro(p, (s * X, YS), (s * 0.80, YS), 0, H, 0.42, alto=0.46)
        muro(p, (s * X, YS + 0.2), (s * X, YN), 0, H, 0.38, alto=0.46)
    muro(p, (-X, YN), (X, YN), 0, H, 0.38, alto=0.46)
    muro(p, (-0.80, YS), (0.80, YS), 2.46, H + 0.25, 0.40, alto=0.5)
    p.bloque((2.15, 0.52, 0.58), (0, YS - 0.05, 2.18), tosco=0.5, musgo=0.4)
    triskel(p, (0, YS - 0.318, 2.18), 0.23)
    p.caja((X * 2 + 0.5, 0.24, 0.22), (0, YS - 0.10, H + 0.16), mat='oscura', bisel=0.04)
    zc = 4.15
    fondo = (YN - YS) / 2
    ym = (YN + YS) / 2
    al = fondo + 0.52
    for s in (-1, 1):
        tejado(p, (-s * (X + 0.42), ym - s * al, H + 0.16), (s, 0, 0), (0, s * al, zc - H - 0.16), X * 2 + 0.84, 7, musgo=0.95)
        for y in range(4):
            p.bloque((0.36, (fondo * 2 - 0.1) * (1 - (y + 0.5) / 4.4), 0.33), (s * X, ym, H + 0.12 + 0.30 * y + 0.15))
        for t in (-1, 1):
            L = math.hypot(al, zc - H - 0.16)
            p.caja((0.15, L, 0.20), (s * (X + 0.36), ym + t * al / 2, (zc + H + 0.16) / 2 - 0.10), (-t * math.degrees(math.atan2(zc - H - 0.16, al)), 0, 0), 'oscura', bisel=0.03)
    p.musgo = 0.8
    for k in range(8):
        w = (X * 2 + 0.88) / 8
        p.caja((w * 0.96, 0.32, 0.10), (-X - 0.44 + w * (k + 0.5), ym, zc + 0.07), mat='pizarra', bisel=0.02)
    p.musgo = 0.0
    for s in (-1, 1):
        p.caja((0.07, 0.42, 0.07), (s * 1.28, YS - 0.40, 1.98), mat='hierro', bisel=0.012)
        farol(p, (s * 1.28, YS - 0.55, 1.95), 1.2)
    return p