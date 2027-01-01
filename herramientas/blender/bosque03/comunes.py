# Trozos que se repiten en las tres láminas: farol, tejado de pizarra, triskel tallado, muro de sillares, escudo de hachas, montones.
import math
from mathutils import Matrix, Vector, noise
from taller import TAU


def hachas(p, centro, r, lado='x'):
    """El emblema del aserradero: dos hachas doradas cruzadas. `lado`: eje al que mira la cara (x o y)."""
    c = Vector(centro)
    hoja = [(-0.07, 0.90), (0.12, 0.84), (0.34, 0.98), (0.56, 0.98), (0.66, 0.68), (0.60, 0.36), (0.42, 0.28), (0.26, 0.46), (0.12, 0.54), (-0.07, 0.50)]
    g = p.m.copy()
    for s in (-1, 1):
        base = Matrix.Identity(4) if lado == 'x' else Matrix.Rotation(math.radians(90), 4, 'Z')
        p.m = g @ Matrix.Translation(c) @ base @ Matrix.Rotation(math.radians(s * 42), 4, 'X')
        p.caja((0.030, r * 0.17, r * 2.0), (s * 0.006, 0, 0), mat='oro', bisel=0.006, tosco=0.3, tono=0.45)
        p.perfil([(y * r * -s, z * r) for y, z in hoja], 0.042, (s * 0.006, 0, 0), mat='oro', bisel=0.007, tono=0.8)
    p.m = g


def escudo(p, centro, r):
    """Escudo de madera con cerco de hierro que mira al sur (-Y)."""
    c = Vector(centro)

    def forma(k):
        pts = [(-0.80, 0.80), (-0.40, 0.86), (0, 1.0), (0.40, 0.86), (0.80, 0.80), (0.84, 0.20), (0.66, -0.42), (0.32, -0.84), (0, -1.06), (-0.32, -0.84), (-0.66, -0.42), (-0.84, 0.20)]
        return [(y * r * k, z * r * k) for y, z in pts]
    p.perfil(forma(1.0), 0.11, c + Vector((0, 0.03, 0)), (0, 0, -90), 'hierro', bisel=0.02, musgo=0)
    p.perfil(forma(0.89), 0.11, c + Vector((0, -0.02, 0)), (0, 0, -90), 'madera', bisel=0.02, tono=0.9, musgo=0)
    hachas(p, c + Vector((0, -0.095, -0.02)), r * 0.60, 'y')


def farol(p, cuelga, k=1.0):
    """Farol de hierro colgado de `cuelga`. La luz es el material `luz`."""
    c = Vector(cuelga)
    m0 = p.musgo
    p.musgo = 0.0

    def z(h):
        return c + Vector((0, 0, -h * k))
    p.anillo(z(0.03), 0.022 * k, 0.040 * k, 0.018 * k, 'hierro', 12, 'Y')
    p.tubo(z(0.155), z(0.065), 0.115 * k, 'hierro', 8, r2=0.030 * k, tosco=0)
    p.tubo(z(0.180), z(0.150), 0.128 * k, 'hierro', 8, tosco=0)
    p.tubo(z(0.395), z(0.180), 0.072 * k, 'luz', 8, r2=0.080 * k, tosco=0)
    for i in range(4):
        a = TAU * (i + 0.5) / 4
        d = Vector((math.cos(a), math.sin(a), 0)) * 0.098 * k
        p.tubo(z(0.40) + d, z(0.17) + d, 0.012 * k, 'hierro', 6, tosco=0)
    p.tubo(z(0.435), z(0.390), 0.125 * k, 'hierro', 8, tosco=0)
    p.tubo(z(0.460), z(0.430), 0.080 * k, 'hierro', 8, tosco=0)
    p.musgo = m0


def tejado(p, origen, u, v, largo, filas, musgo=0.9, mat='pizarra', ancho=0.40):
    """Faldón: `origen` = esquina del alero, `u` = a lo largo del alero, `v` = del alero a la cumbre (con su longitud)."""
    o, u, v = Vector(origen), Vector(u).normalized(), Vector(v)
    S = v.length
    v = v.normalized()
    n = u.cross(v).normalized()
    m0, g0 = p.musgo, p.m.copy()
    base = Matrix((u, v, n)).transposed().to_4x4()
    base.translation = o
    paso = S / filas
    # tablero por debajo
    p.m = g0 @ base
    p.caja((largo * 0.99, S * 0.99, 0.05), (largo / 2, S / 2, -0.055), mat='oscura', musgo=0, bisel=0.01)
    for f in range(filas):
        x = -p.rnd.uniform(0, ancho * 0.6) if f % 2 else 0.0
        while x < largo - 0.03:
            w = ancho * p.rnd.uniform(0.72, 1.25)
            x0, x1 = max(x, 0.0), min(x + w, largo)
            if largo - x1 < 0.12:
                x1 = largo
            x = x1 if x1 == largo else x + w
            if x1 - x0 < 0.06:
                continue
            p.musgo = musgo * 0.80 + (0.12 if f == 0 else 0.0)
            p.caja((x1 - x0 - 0.018, paso * 1.42, 0.062), ((x0 + x1) / 2, paso * (f + 0.52) + p.rnd.uniform(-0.03, 0.02), 0.030 + p.rnd.uniform(-0.006, 0.010)),
                   (-4.5, 0, p.rnd.uniform(-1.8, 1.8)), mat, bisel=0.014, tosco=1.6)
    p.m, p.musgo = g0, m0


def triskel(p, centro, r, mira=-90):
    """Tres espirales talladas. Mira al sur; `mira` = ángulo en planta de la cara."""
    g = p.m.copy()
    p.m = g @ Matrix.Translation(Vector(centro)) @ Matrix.Rotation(math.radians(mira + 90), 4, 'Z')
    for k in range(3):
        a0 = TAU * k / 3 + math.pi / 2
        c = Vector((math.cos(a0), 0, math.sin(a0))) * r * 0.54
        pts = [Vector((0, 0, 0)).lerp(c, 0.0)]
        n = 16
        for i in range(n + 1):
            t = i / n
            a = a0 + math.pi + 0.55 + t * TAU * 1.55
            q = r * (0.46 * (1 - t) + 0.07)
            pts.append(c + Vector((math.cos(a) * q, 0, math.sin(a) * q)))
        p.cuerda(pts, r * 0.062, 'surco', trenza=False, lados=6)
    p.m = g


def muro(p, a, b, z0, z1, grueso, alto=0.45):
    """Sillares irregulares entre dos puntos de la planta."""
    a, b = Vector((*a, 0)), Vector((*b, 0))
    d = b - a
    L = d.length
    ang = math.degrees(math.atan2(d.y, d.x))
    d.normalize()
    filas = max(1, round((z1 - z0) / alto))
    h = (z1 - z0) / filas
    for f in range(filas):
        x = 0.0
        w = h * p.rnd.uniform(0.7, 1.6)
        while x < L - 0.01:
            if L - x - w < h * 0.6:
                w = L - x
            p.bloque((w * 0.975, grueso * p.rnd.uniform(0.94, 1.10), h * 0.975), a + d * (x + w / 2) + Vector((0, 0, z0 + h * (f + 0.5))), (0, 0, ang), tosco=0.8, cortes=1)
            x += w
            w = h * p.rnd.uniform(1.0, 2.0)


def monton(p, c, r, h, mat, n, tam=0.10):
    """Montón de virutas: bulto y tiras sueltas encima."""
    c = Vector(c)
    s = p.rnd.uniform(0, 50)

    def f(u, v):
        a = TAU * u
        q = r * v * (1 + 0.16 * noise.noise(Vector((math.cos(a) * 1.5 + s, math.sin(a) * 1.5, 0))))
        return c + Vector((math.cos(a) * q, math.sin(a) * q, h * (1 - v) ** 0.9 * (1 + 0.25 * noise.noise(Vector((q * 5, a * 2, s)))) - 0.02))
    p.superficie(f, 26, 8, mat, tono=0.25)
    for _ in range(n):
        v = p.rnd.random() ** 0.6 * 1.12
        a = p.rnd.uniform(0, TAU)
        q = c + Vector((math.cos(a) * r * v, math.sin(a) * r * v, h * max(0.0, 1 - v) ** 0.9 + 0.012))
        L = tam * p.rnd.uniform(0.7, 1.8)
        t = p.rnd.uniform(0, TAU)
        d = Vector((math.cos(t), math.sin(t), 0)) * L
        z = Vector((0, 0, L * p.rnd.uniform(0.05, 0.45)))
        w = Vector((-d.y, d.x, 0)).normalized() * tam * 0.20
        def cinta(u, k, q=q, d=d, z=z, w=w):
            return q + d * (u - 0.5) + z * math.sin(u * math.pi) + w * (k - 0.5) * 2
        p.superficie(cinta, 4, 1, mat, grosor=0.012)