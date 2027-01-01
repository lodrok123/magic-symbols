# Mecanismos que eran provisionales (25/12/2026) y restos grandes de la ciudad moura. Regla: lo que se empuja es redondo y encaja en un hueco redondo; lo que mide o pesa, se mueve.
import math
from mathutils import Matrix, Vector, noise
import taller
from taller import Pieza, TAU
from comunes import triskel, muro

PIEZAS = {}


PIEDRA_RUINA = ('302d27', '5d584c', '857e6f', 'b2aa97', 0.0, 1.0)      # el gris pardo de los muros de Gondemunde: con la piedra verdosa del bosque salían azules


def pieza(f):
    def hecha():
        if f.__name__.startswith('go_'):
            taller.TONOS['piedra'] = PIEDRA_RUINA
        return f()
    PIEZAS[f.__name__] = hecha
    return f


@pieza
def go_placa():
    """Placa de peso de cantería: brocal de dovelas fijo y, dentro, `tabla`: losa redonda con un cuenco gastado del tamaño de la bola."""
    p = Pieza('go_placa', 1024, 401)
    p.musgo = 0.45
    n = 13
    for i in range(n):
        a = TAU * i / n
        p.bloque((0.23, 0.455, 0.24), (math.cos(a) * 0.97, math.sin(a) * 0.97, 0.0), (0, 0, math.degrees(a)), tosco=0.45, cortes=1)
    p.tubo((0, 0, -0.02), (0, 0, 0.012), 0.88, 'surco', 36, tosco=0)
    p.abre('tabla', (0, 0, 0))
    p.musgo = 0.12

    def f(u, v):
        a = TAU * u
        r = 0.84 * v
        if r < 0.60:
            z = 0.045 + 0.145 * (r / 0.60) ** 2.4
        elif r < 0.68:
            z = 0.19 + 0.018 * math.sin((r - 0.60) / 0.08 * math.pi)
        else:
            z = 0.19 - 0.02 * ((r - 0.68) / 0.16) ** 2
        z += 0.007 * noise.noise(Vector((math.cos(a) * r * 5, math.sin(a) * r * 5, 3)))
        return Vector((math.cos(a) * r, math.sin(a) * r, z))
    p.superficie(f, 48, 22, 'piedra', tono=0.95)
    p.superficie(lambda u, v: Vector((math.cos(TAU * u) * 0.84, math.sin(TAU * u) * 0.84, 0.17 - 0.30 * v)), 48, 1, 'piedra', tono=0.25)
    for i in range(12):                       # muescas talladas en el labio
        a = TAU * (i + 0.5) / 12
        p.caja((0.10, 0.028, 0.014), (math.cos(a) * 0.76, math.sin(a) * 0.76, 0.181), (0, 0, math.degrees(a)), 'surco', bisel=0)
    p.mueve((0, 0, 0.058), (-90, 0, 0))
    triskel(p, (0, 0, 0), 0.27)
    return p


@pieza
def go_marca_nivel():
    """Aforador: pilar de 2,4 con muescas al sur. `anillo` (origen en su centro) se pone a la altura pedida; `remate` es el cuenco de arriba."""
    p = Pieza('go_marca_nivel', 1024, 402)
    p.musgo = 0.6
    z = 0.0
    for h, w in ((0.30, 0.46), (0.62, 0.33), (0.60, 0.32), (0.62, 0.32)):
        p.bloque((w, w, h * 0.985), (0, 0, z + h / 2), tosco=0.35, cortes=1)
        z += h
    p.bloque((0.46, 0.46, 0.13), (0, 0, z + 0.055), tosco=0.3, cortes=1, musgo=0.9)
    for i in range(12):
        p.caja((0.20 if i % 3 == 0 else 0.11, 0.02, 0.026), (0, -0.163, 0.42 + 0.14 * i), mat='surco', bisel=0)
    p.abre('anillo', (0, 0, 0))
    p.musgo = 0.0
    for s in (-1, 1):
        p.caja((0.50, 0.07, 0.10), (0, s * 0.215, 0), mat='oro', bisel=0.018, tosco=0.3)
        p.caja((0.07, 0.50, 0.10), (s * 0.215, 0, 0), mat='oro', bisel=0.018, tosco=0.3)
        for t in (-1, 1):
            p.bola((s * 0.215, t * 0.215, 0), 0.062, 'oro', 2)
    p.perfil([(-0.10, 0), (0, 0.10), (0.10, 0), (0, -0.10)], 0.05, (0, -0.265, 0), (0, 0, 90), 'oro', bisel=0.012, tono=0.95)
    p.abre('remate', (0, 0, z + 0.12))
    p.tubo((0, 0, z + 0.10), (0, 0, z + 0.20), 0.13, 'oro', 18, r2=0.20, tosco=0)
    p.bola((0, 0, z + 0.215), 0.155, 'verdin', 3, achata=(1, 1, 0.55))
    return p


@pieza
def go_surco_mazo():
    """Lo que ha roído el mazo en el suelo: franja de 6,7 x 1,1 con rayas claras en arco y cascotes a los lados. El vaivén va en X."""
    p = Pieza('go_surco_mazo', 1024, 403)

    def borde(x, s):
        k = max(0.0, 1 - (abs(x) / 3.36) ** 6)
        return s * (0.50 * k + 0.07 * noise.noise(Vector((x * 1.9, s * 5, 1))))
    p.superficie(lambda u, v: Vector(((u - 0.5) * 6.7, borde((u - 0.5) * 6.7, -1) * (1 - v) + borde((u - 0.5) * 6.7, 1) * v, 0.006 + 0.012 * math.sin(v * math.pi))), 60, 6, 'piedra', tono=0.0, musgo=0)
    for i in range(17):
        y = p.rnd.uniform(-0.36, 0.36)
        c = p.rnd.uniform(-1.2, 1.2)
        L = p.rnd.uniform(1.2, 3.6)
        g = p.rnd.uniform(0.012, 0.035)

        def raya(u, v, y=y, c=c, L=L, g=g):
            x = max(-3.1, min(3.1, c + (u - 0.5) * L))
            return Vector((x, y + 0.05 * math.sin(x * 0.9) + (v - 0.5) * g * math.sin(u * math.pi), 0.024))
        p.superficie(raya, 14, 1, 'nitido', grosor=0.006, tono=0.5, musgo=0)
    p.musgo = 0.25
    for i in range(46):
        x = p.rnd.choice((-1, 1)) * p.rnd.uniform(0.3, 3.5)
        s = p.rnd.choice((-1, 1))
        r = p.rnd.uniform(0.035, 0.10) * (1.5 if abs(x) > 2.8 else 1.0)
        p.casco((x, s * p.rnd.uniform(0.50, 0.72), r * 0.45), r, 'piedra', (1, 1, 0.75), 9)
    return p


def _brocal(nombre, semilla, faltan=()):
    p = Pieza(nombre, 512, semilla)
    p.musgo = 0.6
    x = -1.15
    anchos = [0.50, 0.38, 0.55, 0.42, 0.45]
    p.rnd.shuffle(anchos)
    for i, w in enumerate(anchos):
        if i in faltan:
            p.bloque((w * 0.55, 0.30, 0.10), (x + w / 2, 0.02, 0.0), (p.rnd.uniform(-9, 9), p.rnd.uniform(-7, 7), p.rnd.uniform(-20, 20)), tosco=1.6, cortes=1)
        else:
            p.bloque((w * 0.965, 0.40 * p.rnd.uniform(0.93, 1.06), 0.24), (x + w / 2, p.rnd.uniform(-0.015, 0.015), 0.0 + p.rnd.uniform(-0.012, 0.012)), (p.rnd.uniform(-2, 2), 0, p.rnd.uniform(-1.5, 1.5)), tosco=0.7, cortes=1)
        x += w
    return p


@pieza
def go_brocal_a():
    """Un lado de casilla (2,3) de borde de estanque o de sima. A lo largo de X; asoma 0,12."""
    return _brocal('go_brocal_a', 411)


@pieza
def go_brocal_b():
    return _brocal('go_brocal_b', 417)


@pieza
def go_brocal_roto():
    return _brocal('go_brocal_roto', 423, (1, 2))


@pieza
def go_brocal_esquina():
    p = Pieza('go_brocal_esquina', 512, 427)
    p.musgo = 0.7
    p.bloque((0.44, 0.44, 0.28), (0, 0, 0.0), tosco=0.6, cortes=1)
    return p


@pieza
def go_candil():
    """Candil de pared: ménsula de piedra y cuenco de bronce con brasa. La pared queda al norte (y=0,28); origen en la base de la ménsula."""
    p = Pieza('go_candil', 512, 404)
    p.musgo = 0.4
    p.bloque((0.40, 0.30, 0.22), (0, 0.18, 0.12), tosco=0.5, cortes=1)
    p.bloque((0.30, 0.36, 0.16), (0, 0.10, 0.28), tosco=0.5, cortes=1)
    p.musgo = 0
    p.tubo((0, -0.04, 0.35), (0, -0.04, 0.42), 0.07, 'oro', 14, r2=0.10, tosco=0)

    def cuenco(u, v):
        a = TAU * u
        r = 0.23 * math.sin(min(v * 1.12, 1) * math.pi / 2) + 0.004
        return Vector((math.cos(a) * r, -0.04 + math.sin(a) * r, 0.42 + 0.17 * v ** 1.8))
    p.superficie(cuenco, 26, 7, 'oro', grosor=0.022, tono=0.5)
    p.anillo((0, -0.04, 0.59), 0.20, 0.25, 0.035, 'oro', 26, 'Z')
    p.bola((0, -0.04, 0.55), 0.17, 'ascua', 2, achata=(1, 1, 0.42))
    return p


@pieza
def go_umbral():
    """Umbral gastado por los pasos: tres losas largas, la del medio hundida en el centro."""
    p = Pieza('go_umbral', 1024, 405)
    p.musgo = 0.35
    for k, (y, w) in enumerate(((-0.68, 0.62), (0.0, 0.70), (0.69, 0.62))):
        def f(u, v, y=y, w=w, k=k):
            x = (u - 0.5) * 2.06
            t = (v - 0.5) * 2
            z = 0.115 - 0.028 * math.exp(-(x / 0.52) ** 2) * (1.0 if k == 1 else 0.55) - 0.05 * abs(t) ** 8 - 0.05 * abs(x / 1.03) ** 14
            return Vector((x + 0.02 * noise.noise(Vector((v * 3, k, 0))), y + t * w * 0.49 + 0.018 * noise.noise(Vector((x * 2, k * 4, t))), z + 0.006 * noise.noise(Vector((x * 5, t * 4, k)))))
        p.superficie(f, 30, 10, 'piedra', tono=0.75 + 0.1 * k)
    p.caja((2.02, 1.98, 0.09), (0, 0, 0.018), mat='surco', bisel=0)
    for s in (-1, 1):
        p.mueve((s * 0.80, 0, 0.114), (-90, 0, 0))
        triskel(p, (0, 0, 0), 0.13)
    return p


@pieza
def bq_milladoiro():
    """Montón de piedras de caminante (0,95 de alto): marca por dónde sigue la senda."""
    p = Pieza('bq_milladoiro', 1024, 406)
    p.musgo = 0.6
    z = 0.0
    for r, h in ((0.40, 0.24), (0.33, 0.21), (0.27, 0.17), (0.20, 0.15), (0.14, 0.12), (0.085, 0.09)):
        p.bola((p.rnd.uniform(-0.04, 0.04), p.rnd.uniform(-0.04, 0.04), z + h * 0.5), 1.0, 'piedra', 3, 0.10, (r, r * p.rnd.uniform(0.82, 1.0), h * 0.60), giro=(p.rnd.uniform(-6, 6), p.rnd.uniform(-6, 6), p.rnd.uniform(0, 180)))
        z += h * 0.93
    for i in range(9):
        a = TAU * i / 9 + p.rnd.uniform(-0.2, 0.2)
        r = p.rnd.uniform(0.06, 0.13)
        p.bola((math.cos(a) * 0.50, math.sin(a) * 0.50, r * 0.4), r, 'piedra', 2, 0.2, (1, 0.8, 0.6))
    return p


@pieza
def go_tapa_pano():
    """Tapa de paño atado para una vasija (boca de 0,54). Origen en el plano de la boca."""
    p = Pieza('go_tapa_pano', 512, 407)

    def f(u, v):
        a = TAU * u
        pl = 1 + 0.10 * math.sin(a * 9) * max(0.0, v - 0.62) / 0.38
        if v < 0.62:
            r = 0.285 * v / 0.62
            z = 0.075 * math.cos(v / 0.62 * math.pi / 2) + 0.01
        else:
            t = (v - 0.62) / 0.38
            r = 0.285 + 0.075 * t ** 1.4
            z = 0.01 - 0.19 * t
        return Vector((math.cos(a) * r * pl, math.sin(a) * r * pl, z + 0.008 * math.sin(a * 5) * v))
    p.superficie(f, 54, 14, 'tela', grosor=0.012, tono=0.7)
    p.cuerda([(math.cos(TAU * i / 16) * 0.312, math.sin(TAU * i / 16) * 0.312, -0.045) for i in range(16)], 0.020, 'cuerda', cerrada=True)
    p.cuerda([(0.05, -0.32, -0.05), (0.09, -0.37, -0.12), (0.07, -0.37, -0.22)], 0.014)
    p.cuerda([(0.05, -0.32, -0.05), (0.0, -0.375, -0.12), (0.01, -0.37, -0.19)], 0.014)
    return p


# ------------------------------------------------------------------------------------------------ restos de la ciudad

def tambor(p, c, r, L, giro, estrias=16):
    """Tambor de columna tumbado, con estrías."""
    g = p.m.copy()
    p.m = g @ Matrix.Translation(Vector(c)) @ Matrix.Rotation(math.radians(giro[2]), 4, 'Z') @ Matrix.Rotation(math.radians(giro[1]), 4, 'Y') @ Matrix.Rotation(math.radians(giro[0]), 4, 'X')
    s = p.rnd.uniform(0, 50)

    def f(u, v):
        a = TAU * u
        x = (v - 0.5) * L
        q = r * (1 - 0.055 * abs(math.sin(a * estrias / 2)) ** 0.6 * (1 if 0.06 < v < 0.94 else 0)) * (1 + 0.05 * noise.noise(Vector((math.cos(a) * 1.4 + s, math.sin(a) * 1.4, x * 1.6))))
        q *= 1 - 0.10 * max(0.0, abs(v - 0.5) * 2 - 0.93) / 0.07
        x += 0.07 * r * noise.noise(Vector((math.cos(a) * 1.8, math.sin(a) * 1.8, s + (9 if v > 0.5 else 0)))) * (1 if v in (0.0, 1.0) else 0)
        return Vector((x, math.cos(a) * q, math.sin(a) * q))
    p.superficie(f, estrias * 4, 16, 'piedra')
    for v in (0.0, 1.0):
        p.superficie(lambda u, w, v=v: Vector((f(u, v).x * 1.0 + (0.012 if v else -0.012) * (1 - w), f(u, v).y * w, f(u, v).z * w)), estrias * 2, 4, 'piedra', tono=0.9, musgo=0)
    p.m = g


@pieza
def go_columna_caida():
    """Columna moura caída en tres tambores y su capitel. 4,3 x 1,5."""
    p = Pieza('go_columna_caida', 1024, 431)
    p.musgo = 0.75
    tambor(p, (-1.45, 0.05, 0.40), 0.44, 1.10, (20, 1, 4))
    tambor(p, (-0.18, 0.10, 0.38), 0.42, 1.15, (70, 0, -5))
    tambor(p, (1.05, -0.16, 0.34), 0.41, 0.95, (140, 3, -24))
    p.bloque((0.80, 0.80, 0.30), (1.95, 0.22, 0.30), (62, 12, 28), tosco=0.8)
    p.bloque((0.62, 0.62, 0.20), (1.72, 0.30, 0.52), (62, 12, 28), tosco=0.6)
    for i in range(16):
        r = p.rnd.uniform(0.05, 0.16)
        p.casco((p.rnd.uniform(-1.9, 2.2), p.rnd.choice((-1, 1)) * p.rnd.uniform(0.40, 0.72), r * 0.45), r, 'piedra', (1, 1, 0.8), 9)
    return p


@pieza
def go_dintel_caido():
    """Dintel de una puerta grande, partido en dos sobre sus propios cascotes, con el triskel y las cazoletas. 3,1 x 1,3."""
    p = Pieza('go_dintel_caido', 1024, 432)
    p.musgo = 0.6
    p.mueve((-0.72, 0.05, 0.42), (-16, 9, 6))
    p.bloque((1.55, 0.50, 0.66), (0, 0, 0), tosco=0.6)
    triskel(p, (0.12, -0.262, 0.0), 0.25)
    p.mueve((0.86, -0.02, 0.36), (-22, -15, -11))
    p.bloque((1.40, 0.48, 0.64), (0, 0, 0), tosco=0.8)
    for k in range(3):
        p.anillo((0.10, -0.245, 0.0), 0.07 + 0.075 * k, 0.092 + 0.075 * k, 0.02, 'surco', 26, 'Y')
    p.mueve()
    for x, y, a, b, c in ((0.08, 0.10, 0.5, 0.42, 0.3), (-1.35, 0.25, 0.45, 0.4, 0.34), (1.45, 0.22, 0.42, 0.5, 0.28), (0.25, -0.45, 0.34, 0.28, 0.2), (-0.5, -0.5, 0.26, 0.3, 0.18)):
        p.bloque((a, b, c), (x, y, c * 0.42), (p.rnd.uniform(-9, 9), p.rnd.uniform(-9, 9), p.rnd.uniform(0, 90)), cortes=1)
    for i in range(16):
        r = p.rnd.uniform(0.04, 0.12)
        p.casco((p.rnd.uniform(-1.5, 1.6), p.rnd.uniform(-0.66, 0.5), r * 0.45), r, 'piedra', (1, 1, 0.8), 9)
    return p


@pieza
def go_estela():
    """Estela moura vencida, con triskel, círculos concéntricos y serpiente. 1,1 de ancho y 2,1 de alto."""
    p = Pieza('go_estela', 1024, 433)
    p.musgo = 0.65
    p.mueve((0, 0, 0), (-7, 5, -8))
    pts = [(-0.52, -0.25), (0.50, -0.25), (0.53, 0.7), (0.50, 1.45), (0.40, 1.80), (0.20, 2.02), (-0.06, 2.06), (-0.30, 1.93), (-0.40, 1.74), (-0.36, 1.62), (-0.50, 1.40), (-0.54, 0.6)]
    p.perfil(pts, 0.30, (0, 0, 0), (0, 0, -90), 'piedra', bisel=0.05, tono=0.6)
    triskel(p, (0.02, -0.158, 1.46), 0.33)
    for k in range(3):
        p.anillo((0.0, -0.152, 0.86), 0.05 + 0.065 * k, 0.070 + 0.065 * k, 0.03, 'surco', 28, 'Y')
    p.cuerda([(-0.34 + 0.085 * i, -0.156, 0.38 + 0.075 * math.sin(i * 1.5)) for i in range(9)], 0.022, 'surco', trenza=False, lados=6)
    p.mueve()
    p.musgo = 0.85
    for i in range(9):
        a = TAU * i / 9 + 0.3
        w = p.rnd.uniform(0.22, 0.40)
        p.bloque((w, w * 0.8, w * 0.6), (math.cos(a) * 0.66, math.sin(a) * 0.42, w * 0.16), (p.rnd.uniform(-10, 10), p.rnd.uniform(-10, 10), p.rnd.uniform(0, 90)), cortes=1)
    return p


@pieza
def go_derrumbe():
    """Rincón venido abajo: sillares en cuesta hacia el sureste, dos vigas y raíces. El rincón del muro queda al noroeste. 2,7 x 2,4 x 1,6."""
    p = Pieza('go_derrumbe', 2048, 434)
    p.musgo = 0.7
    for f, (n, z, R) in enumerate(((11, 0.17, 2.1), (8, 0.47, 1.5), (5, 0.78, 0.95), (3, 1.08, 0.5))):
        for i in range(n):
            a = math.radians(-90 * (i + 0.5) / n + p.rnd.uniform(-5, 5))
            q = R * p.rnd.uniform(0.45, 1.0)
            w = p.rnd.uniform(0.38, 0.62)
            p.bloque((w, w * 0.78, w * 0.66), (-1.1 + math.cos(a) * q, 1.05 + math.sin(a) * q, z), (p.rnd.uniform(-20, 20), p.rnd.uniform(-20, 20), p.rnd.uniform(0, 90)), tosco=0.9, cortes=1)
    p.musgo = 0.2
    p.caja((2.5, 0.20, 0.22), (0.0, 0.10, 0.86), (0, 26, -38), 'oscura', tosco=1.5)
    p.caja((1.7, 0.17, 0.19), (-0.35, -0.35, 0.62), (0, 21, -72), 'oscura', tosco=1.5)
    for k in range(5):
        x, y = -1.0 + 0.32 * k, 0.95 - 0.12 * k
        p.cuerda([(x, y, 1.35 - 0.2 * k), (x + 0.25, y - 0.35, 0.95 - 0.12 * k), (x + 0.35, y - 0.85, 0.52), (x + 0.62, y - 1.25, 0.10)], 0.050, 'raiz', trenza=False, lados=7, r_fin=0.012)
    for i in range(20):
        r = p.rnd.uniform(0.05, 0.14)
        a = math.radians(p.rnd.uniform(-90, 0))
        p.casco((-1.1 + math.cos(a) * p.rnd.uniform(1.9, 2.5), 1.05 + math.sin(a) * p.rnd.uniform(1.9, 2.4), r * 0.45), r, 'piedra', (1, 1, 0.8), 9)
    return p

@pieza
def go_escalones():
    """Boca de una escalera de piedra que baja hacia el norte: dos zancas y cinco huellas gastadas, cada una más hundida en la sombra."""
    p = Pieza('go_escalones', 1024, 441)
    p.musgo = 0.5
    for s in (-1, 1):
        y = -1.05
        for w in (0.62, 0.50, 0.55, 0.43):
            p.bloque((0.26, w * 0.97, 0.30), (s * 0.98, y + w / 2, 0.10), tosco=0.6, cortes=1)
            y += w
    p.bloque((2.2, 0.26, 0.30), (0, 1.10, 0.10), tosco=0.5, cortes=1)
    p.caja((1.75, 2.05, 0.02), (0, 0, 0.005), mat='negra', bisel=0)
    for k in range(5):
        def f(u, v, k=k):
            x = (u - 0.5) * 1.72
            t = v - 0.5
            return Vector((x, -0.86 + 0.40 * k + t * (0.37 - 0.025 * k), 0.115 - 0.021 * k - 0.022 * math.exp(-(x / 0.45) ** 2) + 0.005 * noise.noise(Vector((x * 4, k * 3, t * 5)))))
        p.superficie(f, 24, 4, 'piedra' if k < 3 else 'surco', tono=max(0.0, 0.9 - 0.34 * k), musgo=0.15 if k == 0 else 0)
    return p
