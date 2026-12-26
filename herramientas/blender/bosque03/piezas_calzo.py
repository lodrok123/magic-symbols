# Lámina 01 · El calzo. La rampa baja hacia -Y (el sur); el calzo está al sur de la bola, la placa al pie.
import math
from mathutils import Matrix, Vector, noise
from taller import Pieza, TAU
from comunes import farol, muro

PIEZAS = {}
ALTO_RAMPA = 1.035


def pieza(f):
    PIEZAS[f.__name__] = f
    return f


@pieza
def ca_bola():
    """Origen en el centro de la bola: rueda sobre él."""
    p = Pieza('ca_bola', 1024, 101)
    p.musgo = 0.85
    bm_ob = p.bola((0, 0, 0), 0.92, 'piedra', 5, tosco=0.045)
    # picado del cantero
    me = bm_ob.data
    for v in me.vertices:
        d = v.co.normalized()
        v.co -= d * max(0.0, noise.noise(d * 9.0) - 0.18) * 0.07
    return p


def cuna_perfil(w, h):
    return [(-w, 0.0), (w, 0.0), (w * 0.93, h * 0.16), (w * 0.10, h), (-w * 0.10, h), (-w * 0.93, h * 0.16)]


@pieza
def ca_cuna():
    """La cuña atada: al quemar la cuerda (nodo `atadura`) queda suelta."""
    p = Pieza('ca_cuna', 1024, 102)
    w, h, g = 0.50, 0.66, 0.30
    for k in range(3):                      # tres tablones gruesos juntos
        p.perfil(cuna_perfil(w * p.rnd.uniform(0.97, 1.02), h * p.rnd.uniform(0.96, 1.02)), g * 0.97, ((k - 1) * g, 0, 0), mat='madera', bisel=0.035, tono=0.80 + 0.12 * k)
    p.abre('atadura', (0, 0, 0.2))
    X = 0.47
    r = 0.036
    for s in (-1, 1):                       # cruz en cada cara
        p.cuerda([(s * X, -w * 0.86, 0.10), (s * (X + 0.02), 0.0, 0.30), (s * X, w * 0.86, 0.12)], r)
        p.cuerda([(s * X, -w * 0.10, h * 0.88), (s * (X + 0.035), 0.0, 0.30), (s * X, w * 0.30, 0.02)], r)
        p.bola((s * (X + 0.05), 0, 0.30), r * 2.0, 'cuerda', 2, achata=(0.8, 1.1, 1.0))
        p.cuerda([(s * (X + 0.05), 0, 0.29), (s * (X + 0.09), -0.10, 0.20), (s * (X + 0.05), -0.13, 0.06)], r * 0.8)
    p.cuerda([(-X, -w * 0.88, 0.10), (0, -w * 0.98, 0.12), (X, -w * 0.88, 0.10)], r)
    p.cuerda([(-X, w * 0.88, 0.12), (0, w * 0.98, 0.13), (X, w * 0.88, 0.12)], r)
    for t in (-1, 1):                       # aspa sobre las dos caras inclinadas
        for q in (-1, 1):
            p.cuerda([(-q * X, t * (w * 0.93 + 0.02), 0.12), (0, t * (w * 0.55 + 0.045), h * 0.50 + 0.03), (q * X, t * (w * 0.16 + 0.03), h * 0.94)], r)
        p.bola((0, t * (w * 0.55 + 0.07), h * 0.50 + 0.05), r * 2.1, 'cuerda', 2)
    p.cuerda([(-X, -w * 0.10, h * 0.88), (0, -w * 0.13, h * 1.05), (X, -w * 0.10, h * 0.88)], r)
    p.parte = ''
    return p


@pieza
def ca_tejadillo():
    """El cobertizo de tablas que guarda la cuerda seca. Abierto por los dos lados (este y oeste) para ver la cuña."""
    p = Pieza('ca_tejadillo', 1024, 103)
    p.musgo = 0.35
    for sx in (-1, 1):
        for sy, h in ((-1, 1.05), (1, 1.42)):
            p.caja((0.15, 0.15, h), (sx * 0.72, sy * 0.60, h / 2), (sy * 7, 0, 0), 'oscura', bisel=0.028)
        p.caja((0.13, 1.50, 0.14), (sx * 0.72, 0, 1.20), (16, 0, 0), 'oscura')
    for sy, z in ((-1, 1.00), (1, 1.36)):
        p.caja((1.62, 0.13, 0.13), (0, sy * 0.52, z), mat='oscura')
    p.mueve((0, 0, 1.36), (16, 0, 0))
    for k in range(5):
        p.caja((1.98 + p.rnd.uniform(-0.05, 0.05), 0.35, 0.085), (0, -0.70 + 0.35 * k, 0.035 * (k % 2)), (-3, 0, p.rnd.uniform(-0.8, 0.8)), 'madera', bisel=0.022)
        for s in (-1, 1):
            p.bola((s * 0.72, -0.70 + 0.35 * k, 0.05 + 0.035 * (k % 2)), 0.032, 'hierro', 2, achata=(1, 1, 0.6), tono=0.9)
    p.mueve()
    return p


@pieza
def ca_rampa_losas():
    """Dos casillas de largo por una de ancho: losas y bordillo de sillares. Sube hacia +Y desde el centro del borde bajo."""
    p = Pieza('ca_rampa_losas', 2048, 104)
    L = math.hypot(4.6, ALTO_RAMPA)
    p.mueve((0, 0, 0), (math.degrees(math.atan2(ALTO_RAMPA, 4.6)), 0, 0))
    p.musgo = 0.30
    W = 2.3
    filas = 6
    d = L / filas
    for i in range(filas):
        corte = p.rnd.uniform(-0.35, 0.35)
        for x0, x1 in ((-0.98, corte), (corte, 0.98)):
            p.bloque((x1 - x0 - 0.02, d - 0.02, 0.26), ((x0 + x1) / 2, d * (i + 0.5), -0.085 + p.rnd.uniform(-0.012, 0.012)), (p.rnd.uniform(-0.8, 0.8), p.rnd.uniform(-0.8, 0.8), 0), tosco=0.35, bisel=0.035)
    p.musgo = 0.85
    for s in (-1, 1):                         # bordillo a lo largo de la cuesta
        y = 0.0
        while y < L - 0.05:
            w = p.rnd.uniform(0.6, 0.95)
            if L - y - w < 0.35:
                w = L - y
            p.bloque((0.32, w * 0.975, 0.66), (s * (W / 2 - 0.05), y + w / 2, -0.16 + p.rnd.uniform(-0.02, 0.02)), (0, 0, 0), tosco=0.5, bisel=0.05)
            y += w
    p.mueve()
    for s in (-1, 1):                         # y su cimiento
        muro(p, (s * (W / 2 - 0.05), 2.0), (s * (W / 2 - 0.05), 4.6), -0.35, 0.42, 0.27, alto=0.38)
    return p


@pieza
def ca_placa():
    """La placa cóncava donde cae la bola (una casilla). La tabla es el nodo `tabla`: baja con el peso."""
    p = Pieza('ca_placa', 1024, 105)
    A = 2.10
    p.musgo = 0.3
    for s in (-1, 1):
        p.caja((A + 0.22, 0.20, 0.24), (0, s * A / 2, 0.02), mat='oscura', bisel=0.04)
        p.caja((0.20, A + 0.22, 0.24), (s * A / 2, 0, 0.02), mat='oscura', bisel=0.04)
        for t in (-1, 1):
            p.caja((0.32, 0.32, 0.26), (s * A / 2, t * A / 2, 0.025), mat='hierro', bisel=0.025)
            p.bola((s * A / 2, t * A / 2, 0.16), 0.050, 'hierro', 2, achata=(1, 1, 0.6), tono=1)
    p.caja((A, A, 0.05), (0, 0, -0.30), mat='surco', bisel=0, tosco=0)
    p.abre('tabla', (0, 0, 0))
    p.musgo = 0.0
    n = 9
    R = 2.6
    med = (A - 0.24) / 2
    a1 = math.asin(med / R)
    for k in range(n):                       # duelas a lo largo de X, en arco
        a = -a1 + 2 * a1 * (k + 0.5) / n
        p.caja((A - 0.24, 2 * a1 * R / n * 0.965, 0.09), (0, math.sin(a) * R, R - math.cos(a) * R - (R - math.cos(a1) * R) + 0.03), (math.degrees(a), 0, 0), 'madera', bisel=0.018)
    for s in (-1, 1):                        # dos flejes de hierro que siguen la curva
        pts = [(s * 0.62, math.sin(a) * (R - 0.055), R - math.cos(a) * (R - 0.055) - (R - math.cos(a1) * R) + 0.035) for a in (-a1 * 0.96, -a1 * 0.5, 0, a1 * 0.5, a1 * 0.96)]
        p.cuerda(pts, 0.028, 'hierro', trenza=False, lados=6)
    p.parte = ''
    return p


@pieza
def ca_tope():
    """El tronco forrado que para la bola. Atravesado en X; se pone al sur de la placa."""
    p = Pieza('ca_tope', 1024, 106)
    z = 0.42
    p.musgo = 0.3
    for s in (-1, 1):
        p.caja((0.30, 0.50, 0.78), (s * 1.18, 0, 0.33), mat='oscura', bisel=0.05)
        p.caja((0.06, 0.34, 0.34), (s * 1.34, 0, z), mat='hierro', bisel=0.015)
        p.tubo((s * 1.33, 0, z), (s * 1.42, 0, z), 0.085, 'hierro', 8, tosco=0, bisel=0.02)
        p.caja((0.42, 0.14, 0.14), (s * 1.18, 0.30, 0.07), mat='oscura')
    p.musgo = 0.0
    p.tubo((-1.06, 0, z), (1.06, 0, z), 0.25, 'oscura', 14)

    def forro(u, v):
        x = -0.92 + 1.84 * u
        a = TAU * v
        r = 0.305 + 0.016 * math.sin(x * 9 + math.cos(a) * 1.4) + 0.020 * noise.noise(Vector((x * 4, math.cos(a) * 2, math.sin(a) * 2)))
        for c in (-0.62, 0.0, 0.62):
            r -= 0.045 * math.exp(-((x - c) / 0.07) ** 2)
        return Vector((x, math.cos(a) * r, z + math.sin(a) * r))
    p.superficie(forro, 48, 24, 'tela', grosor=0.02)
    for c in (-0.62, 0.0, 0.62):
        for d in (-0.045, 0.045):
            q = [(c + d, math.cos(TAU * i / 12) * 0.305, z + math.sin(TAU * i / 12) * 0.305) for i in range(12)]
            p.cuerda(q, 0.034, cerrada=True)
        p.bola((c, 0.10, z + 0.31), 0.062, 'cuerda', 2, achata=(1.2, 1, 0.8))
    return p


@pieza
def ca_pilar():
    """Pilar de piedra de la reja, con su farol al sur."""
    p = Pieza('ca_pilar', 1024, 107)
    p.musgo = 0.8
    h = 0.46
    for k in range(5):
        w = 0.98 - 0.045 * k
        z = h * (k + 0.5)
        if k % 2:
            p.bloque((w, w * 0.90, h * 0.98), (0, 0, z), (0, 0, p.rnd.uniform(-1.5, 1.5)))
        else:
            c = p.rnd.uniform(-0.12, 0.12)
            p.bloque((w / 2 + c - 0.01, w * 0.90, h * 0.98), (-w / 2 + (w / 2 + c) / 2, 0, z))
            p.bloque((w / 2 - c - 0.01, w * 0.90, h * 0.98), (w / 2 - (w / 2 - c) / 2, 0, z))
    p.bloque((1.02, 0.96, 0.26), (0, 0, h * 5 + 0.11), musgo=1.0)
    p.musgo = 0
    p.caja((0.16, 0.05, 0.20), (0, -0.42, 1.92), mat='hierro', bisel=0.01)
    p.caja((0.06, 0.30, 0.06), (0, -0.56, 1.96), mat='hierro', bisel=0.012)
    farol(p, (0, -0.67, 1.93), 1.3)
    return p


@pieza
def ca_reja():
    """Reja de barrotes con puntas, ancho de una casilla. Todo el nodo sube."""
    p = Pieza('ca_reja', 1024, 108)
    W, H = 1.90, 1.95
    for k in range(8):
        x = -W / 2 + 0.10 + (W - 0.20) * k / 7
        p.tubo((x, 0, -0.02), (x, 0, H), 0.036, 'hierro', 8, tosco=0.2)
        p.tubo((x, 0, H - 0.02), (x, 0, H + 0.17), 0.055, 'hierro', 8, r2=0.004, tosco=0, tono=0.9)
    for z in (0.16, 1.05, H - 0.16):
        p.caja((W, 0.085, 0.10), (0, 0, z), mat='hierro', bisel=0.018)
        for k in range(8):
            p.bola((-W / 2 + 0.10 + (W - 0.20) * k / 7, -0.05, z), 0.030, 'hierro', 2, tono=1.0)
    for s in (-1, 1):
        p.caja((0.10, 0.12, H + 0.02), (s * W / 2, 0, H / 2), mat='oscura', bisel=0.02)
    return p


@pieza
def ca_grua():
    """La grúa del contrapeso: poste en el origen, brazo hacia +X. Nodos: `polea` (gira en Y) y `peso` (baja; su cuerda sale del juego hasta la polea)."""
    p = Pieza('ca_grua', 1024, 109)
    p.musgo = 0.6
    p.bloque((0.62, 0.62, 0.40), (0, 0, 0.12))
    p.musgo = 0.25
    H = 3.35
    p.caja((0.26, 0.26, H), (0, 0, H / 2), mat='oscura', bisel=0.04)
    p.caja((3.15, 0.28, 0.28), (0.72, 0, H + 0.02), (0, -4, 0), 'madera', bisel=0.045)
    p.caja((0.18, 0.18, 1.35), (0.46, 0, H - 0.56), (0, 45, 0), 'oscura', bisel=0.03)
    p.musgo = 0
    p.caja((0.36, 0.34, 0.36), (0, 0, H - 0.02), mat='hierro', bisel=0.025)
    p.tubo((0, -0.22, H), (0, 0.22, H), 0.07, 'hierro', 8, tosco=0, bisel=0.015)
    xp, zp = 2.02, H + 0.10
    for s in (-1, 1):
        p.caja((0.34, 0.05, 0.62), (xp, s * 0.19, zp - 0.10), mat='hierro', bisel=0.012)
    p.tubo((xp, -0.26, zp - 0.24), (xp, 0.26, zp - 0.24), 0.045, 'hierro', 8, tosco=0)
    p.abre('polea', (xp, -0.30, zp - 0.24))
    c = Vector((xp, -0.30, zp - 0.24))
    p.anillo(c, 0.25, 0.33, 0.10, 'hierro', 24, 'Y')
    p.anillo(c, 0.045, 0.10, 0.13, 'hierro', 14, 'Y')
    for i in range(6):
        a = TAU * i / 6
        p.caja((0.05, 0.05, 0.24), c + Vector((math.sin(a) * 0.17, 0, math.cos(a) * 0.17)), (0, math.degrees(a), 0), 'hierro', bisel=0.01)
    xr = xp + 0.30
    p.parte = ''
    p.cuerda([(xp - 0.28, -0.30, zp - 0.10), (0.2, -0.24, H + 0.22), (-0.86, -0.18, H + 0.02)], 0.034)
    p.abre('peso', (xr, -0.30, zp - 0.30))
    p.cuerda([(xr, -0.30, zp - 0.24), (xr, -0.30, 1.72)], 0.036)
    p.bola((xr, -0.30, 1.70), 0.085, 'cuerda', 2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.cuerda([(xr, -0.30, 1.70), (xr + sx * 0.17, -0.30 + sy * 0.17, 1.52), (xr + sx * 0.30, -0.30 + sy * 0.30, 1.36), (xr + sx * 0.32, -0.30 + sy * 0.32, 1.02)], 0.030)
    p.bloque((0.62, 0.62, 0.58), (xr, -0.30, 1.05), musgo=0.6, tosco=0.6)
    p.parte = ''
    return p


@pieza
def ca_sillares():
    """Resto de muro con musgo para el fondo (2,3 de ancho)."""
    p = Pieza('ca_sillares', 1024, 110)
    p.musgo = 1.0
    muro(p, (-1.15, 0), (1.15, 0), -0.1, 0.80, 0.70, alto=0.45)
    muro(p, (-0.95, 0.05), (0.45, 0.05), 0.80, 1.25, 0.62, alto=0.45)
    p.bloque((0.62, 0.55, 0.42), (0.95, -0.62, 0.14), (8, -6, 24))
    p.bloque((0.40, 0.38, 0.30), (0.30, -0.72, 0.10), (-5, 9, -31))
    return p
