# Láminas de Gondemunde (25/12/2026): la cámara de la caldera, las cocinas y la pasarela de raíces.
import math
from mathutils import Matrix, Vector, noise
from taller import Pieza, TAU
from comunes import muro

PIEZAS = {}


def pieza(f):
    PIEZAS[f.__name__] = f
    return f


def perol(p, c, r, h, musgo=0.5, grosor=0.05, boca=0.86):
    """Vasija de cobre panzuda con labio. `c` = centro del culo. Devuelve el radio de la boca."""
    c = Vector(c)

    def f(u, v):
        a = TAU * u
        t = v * math.pi * 0.80
        q = r * (0.42 + 0.58 * math.sin(min(t + 0.30, math.pi / 2))) if v < 0.5 else r * (boca + (1 - boca) * math.cos((v - 0.5) * math.pi))
        if v < 0.10:
            q *= v / 0.10
        z = h * (1 - math.cos(min(v * 1.0, 1.0) * math.pi / 2) ** 1.0) if v < 0.5 else h * (0.293 + 0.707 * (v - 0.5) * 2)
        k = 1 + 0.012 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, z * 4)))      # abollado del martillo
        return c + Vector((math.cos(a) * q * k, math.sin(a) * q * k, z))
    p.superficie(f, 44, 20, 'cobre', grosor=grosor, tono=0.55, musgo=musgo)
    rb = r * boca
    p.anillo(c + Vector((0, 0, h)), rb - grosor * 1.2, rb + grosor * 1.5, grosor * 2.2, 'cobre', 40, 'Z')
    return rb


def asa(p, c, r, g=0.035, mat='oro'):
    """Argolla colgada: c = centro, plano Y-Z."""
    p.anillo(c, r - g, r + g, g * 2, mat, 22, 'X')


@pieza
def go_caldera():
    """Caldera de cobre sobre su horno de piedra. Boca del horno al sur. `agua` = disco que se enseña al llenarse."""
    p = Pieza('go_caldera', 2048, 301)
    p.musgo = 0.35
    # horno: anillo de sillares con arco al sur
    X = 0.98
    for s in (-1, 1):
        muro(p, (s * 0.76, -0.86), (s * 0.76, 0.86), 0, 0.86, 0.46, alto=0.43)
        p.bloque((0.40, 0.42, 0.44), (s * 0.70, -0.92, 0.22))
    muro(p, (-0.8, 0.78), (0.8, 0.78), 0, 0.86, 0.42, alto=0.43)
    for i in range(7):                       # dovelas
        a = math.radians(14 + 152 * i / 6)
        p.bloque((0.22, 0.44, 0.235), (math.cos(a) * 0.60, -0.92, 0.36 + math.sin(a) * 0.42), (0, 90 - math.degrees(a), 0), tosco=0.5, cortes=1)
    p.bloque((2.02, 1.98, 0.20), (0, 0, 0.92), tosco=0.5, bisel=0.05)
    p.caja((1.1, 1.3, 0.04), (0, -0.05, 0.02), mat='negra', bisel=0)
    for i in range(5):                       # leña apagada
        p.tubo((-0.30 + 0.15 * i, -0.88, 0.12 + 0.07 * (i % 2)), (-0.22 + 0.11 * i, 0.2, 0.12 + 0.07 * (i % 2)), 0.065, 'oscura', 8, tapa='corte')
    p.musgo = 0.55
    rb = perol(p, (0, 0, 1.00), 1.02, 1.02)
    p.anillo((0, 0, 1.42), 1.015, 1.075, 0.09, 'cobre', 44, 'Z')
    for i in range(16):
        a = TAU * i / 16
        p.bola((math.cos(a) * 1.075, math.sin(a) * 1.075, 1.42), 0.032, 'oro', 2, tono=0.8)
    # argolla al oeste y toma del caño al este
    p.caja((0.10, 0.26, 0.24), (-1.05, 0, 1.68), mat='oro', bisel=0.03)
    asa(p, (-1.17, 0, 1.50), 0.19)
    p.tubo((0.86, 0, 1.62), (1.20, 0, 1.62), 0.17, 'cobre', 18, tosco=0)
    p.anillo((1.16, 0, 1.62), 0.10, 0.235, 0.09, 'oro', 22, 'X')
    p.abre('agua', (0, 0, 1.86))
    p.superficie(lambda u, v: Vector((math.cos(TAU * u) * rb * 0.97 * v, math.sin(TAU * u) * rb * 0.97 * v, 1.86)), 36, 3, 'agua')
    p.parte = ''
    p.anclas = {'fuego_ancla': (0, -0.55, 0.20), 'vapor_ancla': (0, 0, 2.05)}
    return p


@pieza
def go_cano():
    """Caño de cobre: origen en el centro de la caldera (suelo); acaba en una tobera en x=3,72, z=1,30, junto a la rueda (que va a 4,6)."""
    p = Pieza('go_cano', 1024, 302)
    p.musgo = 0.5
    r = 0.115
    p.cuerda([(1.18, 0, 1.62), (1.36, 0, 1.66), (1.58, 0, 1.98), (1.90, 0, 2.05), (2.30, 0, 2.05), (2.62, 0, 1.96), (2.78, 0, 1.68), (2.88, 0, 1.42), (3.12, 0, 1.30), (3.60, 0, 1.30)], r, 'cobre', trenza=False, lados=16)
    for c, eje in (((2.10, 0, 2.05), 'X'), ((3.28, 0, 1.30), 'X')):
        p.anillo(c, r * 0.8, r * 1.75, 0.09, 'oro', 20, eje)
    p.tubo((3.55, 0, 1.30), (3.72, 0, 1.30), r * 1.1, 'oro', 18, r2=r * 1.75, tosco=0, tono=0.7)
    p.tubo((3.70, 0, 1.30), (3.725, 0, 1.30), r * 1.35, 'surco', 16, tosco=0)
    p.musgo = 0.2
    p.caja((0.12, 0.12, 1.12), (3.28, 0, 0.56), mat='verdin', bisel=0.02)
    p.bloque((0.36, 0.36, 0.18), (3.28, 0, 0.06))
    return p


@pieza
def go_rueda_soporte():
    """Dos pilares con cojinete de bronce verde; el eje de la rueda va a z=1,30."""
    p = Pieza('go_rueda_soporte', 1024, 303)
    p.musgo = 0.35
    p.bloque((1.95, 1.25, 0.16), (0, 0, 0.05), tosco=0.5)
    for s in (-1, 1):
        p.bloque((0.46, 0.78, 0.40), (s * 0.66, 0, 0.32))
        p.bloque((0.42, 0.66, 0.38), (s * 0.66, 0, 0.71))
        p.caja((0.40, 0.52, 0.10), (s * 0.66, 0, 0.94), mat='verdin', bisel=0.025)
        p.tubo((s * 0.48, 0, 1.30), (s * 0.90, 0, 1.30), 0.29, 'verdin', 20, tosco=0, bisel=0.04, tono=0.7)
        p.caja((0.30, 0.50, 0.34), (s * 0.66, 0, 1.12), mat='verdin', bisel=0.03)
        for x in (0.50, 0.88):
            p.anillo((s * x, 0, 1.30), 0.13, 0.32, 0.055, 'oro', 22, 'X')
        for y in (-0.20, 0.20):
            p.bola((s * 0.66, y, 1.00), 0.045, 'oro', 2)
    return p


@pieza
def go_rueda():
    """Rueda de latón con palas. Origen en el eje; gira en X."""
    p = Pieza('go_rueda', 1024, 304)
    R, A = 1.12, 0.46
    for s in (-1, 1):
        p.anillo((s * A / 2, 0, 0), R * 0.80, R, 0.08, 'oro', 40)
        p.anillo((s * A / 2, 0, 0), R * 0.955, R * 1.02, 0.12, 'oro', 40)
        for i in range(8):
            a = TAU * i / 8
            p.caja((0.07, 0.10, R * 0.72), Vector((s * A / 2, -math.sin(a) * R * 0.46, math.cos(a) * R * 0.46)), (math.degrees(a), 0, 0), 'oro', tosco=0.3, tono=0.35)
        p.anillo((s * A / 2, 0, 0), 0.08, 0.24, 0.12, 'verdin', 20)
    for i in range(16):
        a = TAU * (i + 0.5) / 16
        p.caja((A, 0.055, R * 0.26), Vector((0, -math.sin(a) * R * 0.88, math.cos(a) * R * 0.88)), (math.degrees(a) + 8, 0, 0), 'oro', tosco=0.3)
    p.tubo((-0.98, 0, 0), (0.98, 0, 0), 0.10, 'hierro', 14, tosco=0, bisel=0.02)
    return p


@pieza
def go_cadena():
    """Un tramo de 1 u a lo largo de X, centrado; se encadena consigo mismo."""
    p = Pieza('go_cadena', 512, 305)
    n = 6
    paso = 1.0 / n
    for i in range(n):
        x = -0.5 + paso * (i + 0.5)
        L, W = paso * 0.74, 0.062
        pts = []
        for k in range(14):
            a = TAU * k / 14
            u = math.copysign(abs(math.cos(a)) ** 0.7, math.cos(a)) * L
            w = math.sin(a) * W
            pts.append((x + u, w, 0) if i % 2 else (x + u, 0, w))
        p.cuerda(pts, 0.024, 'oro', cerrada=True, trenza=False, lados=7)
    return p


@pieza
def go_raices_seca():
    """Masa de raíces secas: 3 x 2 casillas (6,9 x 4,6), origen en el centro del borde sur; llena la puerta y se abre en garras por el suelo."""
    p = Pieza('go_raices_seca', 2048, 306)
    p.musgo = 0.12
    rnd = p.rnd

    def lecho(u, v):                         # bulto oscuro detrás: sin él se ve la puerta entre las raíces
        a = math.pi * (0.02 + 0.96 * u)
        k = v
        x = math.cos(a) * (1.05 + 0.75 * (1 - k))
        z = 2.45 * k * (0.75 + 0.25 * math.sin(a))
        y = 4.35 - (0.35 + 1.25 * (1 - k) ** 1.4) * math.sin(a)
        n = noise.noise(Vector((x * 1.7, y * 1.7, z * 1.7)))
        return Vector((x, y + n * 0.16, z))
    p.superficie(lecho, 36, 16, 'oscura', grosor=0.04, tono=0.15)
    for i in range(24):                      # raíces madre: bajan de la puerta, hacen codo y se clavan en el suelo
        t = (i + 0.5) / 24
        x0 = (t - 0.5) * 2.0 + rnd.uniform(-0.12, 0.12)
        z0 = 2.55 - abs(t - 0.5) * 0.9 + rnd.uniform(-0.5, 0.1)
        a = math.radians(180 + 180 * min(0.97, max(0.03, t + rnd.uniform(-0.12, 0.12))))
        L = rnd.uniform(1.9, 3.1)
        x1, y1 = math.cos(a) * L, max(0.25, 3.55 + math.sin(a) * L * 1.1)
        g = rnd.uniform(0.13, 0.235)
        m = 0.42
        pts = [(x0 * 0.8, 4.35, z0), (x0 + rnd.uniform(-0.35, 0.35), 3.85, z0 * 0.72 + 0.1), (x0 + (x1 - x0) * m * 0.6 + rnd.uniform(-0.25, 0.25), 3.85 + (y1 - 3.85) * m * 0.6, 0.95 + rnd.uniform(-0.25, 0.25)),
               (x0 + (x1 - x0) * 0.66, 3.85 + (y1 - 3.85) * 0.66, 0.26 + rnd.uniform(0, 0.16)), (x1, y1, 0.06), (x1 + math.cos(a) * 0.35 + rnd.uniform(-0.2, 0.2), y1 + math.sin(a) * 0.35, -0.08)]
        p.cuerda(pts, g, 'raiz', trenza=False, lados=10, r_fin=g * 0.22)
        for _ in range(2):                   # cada una echa dos dedos
            b = a + rnd.uniform(-0.8, 0.8)
            q = Vector((x0 + (x1 - x0) * 0.66, 3.85 + (y1 - 3.85) * 0.66, 0.20))
            l2 = rnd.uniform(0.7, 1.25)
            p.cuerda([q, q + Vector((math.cos(b) * l2 * 0.5, math.sin(b) * l2 * 0.5, 0.05)), q + Vector((math.cos(b) * l2 + rnd.uniform(-0.15, 0.15), math.sin(b) * l2, -0.22))], g * 0.55, 'raiz', trenza=False, lados=7, r_fin=0.02)
    for i in range(15):                      # las que cuelgan por delante: caen torcidas, cada una a su aire
        x = rnd.uniform(-0.95, 0.95)
        z = rnd.uniform(1.5, 2.6)
        dx = rnd.choice((-1, 1)) * rnd.uniform(0.35, 1.5)
        g = rnd.uniform(0.09, 0.21)
        f = rnd.uniform(-0.12, 0.10)
        x1 = max(-1.7, min(1.7, x + dx))
        p.cuerda([(x, 4.3, z), (x + dx * 0.12, 3.72 + f, z * 0.86), (x + dx * 0.45 + rnd.uniform(-0.15, 0.15), 3.40 + f, z * 0.60), (x + dx * 0.72 + rnd.uniform(-0.15, 0.15), 3.08 + f, z * 0.32), (x1, 2.6 + f, 0.10), (x1 + dx * 0.25, 2.1 + f, -0.06)], g, 'raiz', trenza=False, lados=9, r_fin=g * 0.35)
    for s, z, g, c in ((1, 1.05, 0.20, 0.55), (-1, 1.55, 0.17, 0.75), (1, 2.05, 0.15, 0.35), (-1, 0.60, 0.19, 0.30), (1, 0.38, 0.13, 0.20)):      # pocas, gordas y a distinta pendiente: atan la maraña
        y = 2.72 + z * 0.42
        p.cuerda([(-s * 1.45, y + 0.55, z + c), (-s * 0.75, y + 0.05, z + c * 0.45 + 0.08), (0.1 * s, y - 0.12, z), (s * 0.80, y + 0.05, max(0.12, z - c * 0.55)), (s * 1.75, y - 0.10, 0.08 if z < 1.2 else z - c)], g, 'raiz', trenza=False, lados=9, r_fin=g * 0.40)
    return p

@pieza
def go_tabla_pasarela():
    """Una casilla de pasarela: 2,3 de largo (Y) por 1,5 de ancho, a ras de la tabla."""
    p = Pieza('go_tabla_pasarela', 1024, 307)
    n = 7
    for i in range(n):
        d = 2.3 / n
        p.caja((1.5 * p.rnd.uniform(0.95, 1.03), d * 0.90, 0.10), (p.rnd.uniform(-0.025, 0.025), -1.15 + d * (i + 0.5), -0.05 + p.rnd.uniform(-0.012, 0.0)), (p.rnd.uniform(-1.2, 1.2), 0, p.rnd.uniform(-1.3, 1.3)), 'madera', bisel=0.02)
        for s in (-1, 1):
            p.bola((s * 0.58, -1.15 + d * (i + 0.5), 0.0), 0.030, 'hierro', 2, achata=(1, 1, 0.5), tono=1)
    for s in (-1, 1):
        p.caja((0.13, 2.30, 0.17), (s * 0.58, 0, -0.185), mat='oscura', bisel=0.03)
    return p


def brasas(nombre, semilla):
    """Una casilla de brasas: el fondo es el material `ascua` (se atenúa al apagarla); encima, carbones que dejan ver las grietas."""
    p = Pieza(nombre, 1024, semilla)

    def capa(alto, onda):
        def f(u, v):
            x, y = (u - 0.5) * 2.3, (v - 0.5) * 2.3
            borde = max(0.0, max(abs(x), abs(y)) - 0.95) * 0.35 if onda else 0.0      # hacia la junta se hunde: si no, se ve la cuadrícula
            return Vector((x, y, alto - borde + onda * noise.noise(Vector((x * 1.9, y * 1.9, semilla)))))
        return f
    p.superficie(capa(0.045, 0.0), 6, 6, 'negra')
    p.superficie(capa(0.043, 0.09), 40, 40, 'ascua')      # solo asoma a manchas: la lumbre no es pareja
    n = 8
    for i in range(n):
        for j in range(n):
            r = p.rnd.uniform(0.175, 0.235)
            x = -1.15 + 2.3 * (i + 0.5 + (0.22 if j % 2 else -0.22)) / n + p.rnd.uniform(-0.04, 0.04)
            y = -1.15 + 2.3 * (j + 0.5) / n + p.rnd.uniform(-0.04, 0.04)
            x, y = (max(-1.15 + r * 0.75, min(1.15 - r * 0.75, q)) for q in (x, y))
            p.casco((x, y, 0.05), r, 'negra', (1.0, 0.95, 0.52), 18)
    for _ in range(14):                      # ascuas sueltas
        p.casco((p.rnd.uniform(-1.05, 1.05), p.rnd.uniform(-1.05, 1.05), 0.12), p.rnd.uniform(0.03, 0.055), 'ascua')
    return p


@pieza
def go_brasas_a():
    return brasas('go_brasas_a', 308)


@pieza
def go_brasas_b():
    return brasas('go_brasas_b', 309)


@pieza
def go_perol():
    p = Pieza('go_perol', 1024, 310)
    p.musgo = 0.45
    for i in range(3):
        a = TAU * i / 3 + 0.5
        p.tubo((math.cos(a) * 0.36, math.sin(a) * 0.36, 0), (math.cos(a) * 0.28, math.sin(a) * 0.28, 0.28), 0.045, 'hierro', 8)
    perol(p, (0, 0, 0.16), 0.52, 0.62, grosor=0.03)
    for s in (-1, 1):
        p.caja((0.07, 0.16, 0.12), (s * 0.52, 0, 0.60), mat='oro', bisel=0.02)
        asa(p, (s * 0.57, 0, 0.51), 0.10, 0.018)
    return p


@pieza
def go_colgador_peroles():
    """Barra de hierro en la pared con tres cacharros de cobre. La espalda, en y=0; cuelga hacia -Y (el sur)."""
    p = Pieza('go_colgador_peroles', 1024, 311)
    p.tubo((-0.95, -0.20, 1.75), (0.95, -0.20, 1.75), 0.030, 'hierro', 8, tosco=0)
    for s in (-1, 1):
        p.caja((0.07, 0.22, 0.07), (s * 0.85, -0.11, 1.75), mat='hierro', bisel=0.01)
        p.caja((0.12, 0.05, 0.20), (s * 0.85, -0.025, 1.75), mat='hierro', bisel=0.01)
    p.musgo = 0.35
    for x, r, m in ((-0.58, 0.27, 0.36), (0.02, 0.20, 0.42), (0.55, 0.24, 0.30)):
        p.cuerda([(x, -0.20, 1.80), (x + 0.03, -0.23, 1.74), (x, -0.20, 1.68)], 0.016, 'hierro', trenza=False, lados=6)
        p.caja((0.055, 0.03, m), (x, -0.20, 1.70 - m / 2), mat='hierro', bisel=0.01)
        z = 1.70 - m - r * 0.85
        g = p.m.copy()
        p.m = g @ Matrix.Translation((x, -0.10, z)) @ Matrix.Rotation(math.radians(90), 4, 'X')
        perol(p, (0, 0, 0), r, r * 0.62, grosor=0.02, boca=0.94)
        p.m = g
    return p


@pieza
def go_cajon_lena():
    p = Pieza('go_cajon_lena', 1024, 312)
    W, L, H = 1.15, 0.80, 0.58
    for k in range(3):
        z = H * (k + 0.5) / 3
        for s in (-1, 1):
            p.caja((W, 0.06, H / 3 * 0.94), (0, s * L / 2, z), mat='madera')
            p.caja((0.06, L, H / 3 * 0.94), (s * W / 2, 0, z), mat='madera')
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.caja((0.12, 0.12, H + 0.06), (sx * W / 2, sy * L / 2, H / 2 + 0.01), mat='oscura')
    p.caja((W * 0.9, L * 0.9, 0.05), (0, 0, 0.05), mat='oscura')
    for i in range(14):
        y = p.rnd.uniform(-0.26, 0.26)
        z = 0.14 + 0.085 * (i // 2)
        p.tubo((-0.48, y, z + p.rnd.uniform(-0.03, 0.05)), (0.48, y + p.rnd.uniform(-0.12, 0.12), z + p.rnd.uniform(-0.03, 0.05)), p.rnd.uniform(0.06, 0.085), 'oscura', 8, tapa='corte', tono=p.rnd.random())
    return p


@pieza
def go_horno_roto():
    """Hogar de cocina hundido: espalda en y=0, boca al sur, cascotes delante."""
    p = Pieza('go_horno_roto', 1024, 313)
    p.musgo = 0.45
    muro(p, (-1.0, -0.18), (1.0, -0.18), 0, 1.75, 0.34, alto=0.40)
    muro(p, (-1.0, -0.18), (0.25, -0.18), 1.75, 2.45, 0.32, alto=0.36)
    for s in (-1, 1):
        muro(p, (s * 0.88, -0.95), (s * 0.88, -0.30), 0, 1.15, 0.36, alto=0.40)
    for i in range(6):                       # arco al que le faltan las últimas dovelas
        a = math.radians(178 - 24 * i)
        p.bloque((0.26, 0.46, 0.27), (math.cos(a) * 0.74, -0.86, 0.95 + math.sin(a) * 0.62), (0, 90 - math.degrees(a), 0), cortes=1)
    p.caja((1.5, 0.9, 0.05), (0, -0.55, 0.02), mat='negra', bisel=0)
    for _ in range(12):
        p.casco((p.rnd.uniform(-0.55, 0.55), p.rnd.uniform(-0.95, -0.35), 0.08), p.rnd.uniform(0.07, 0.14), 'negra')
    for _ in range(13):
        r = p.rnd.uniform(0.09, 0.24)
        p.casco((p.rnd.uniform(-0.2, 1.25), p.rnd.uniform(-1.75, -1.05), r * 0.5), r, 'piedra', (1.1, 1, 0.75))
    return p