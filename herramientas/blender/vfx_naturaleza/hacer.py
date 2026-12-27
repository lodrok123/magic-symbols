# MALLAS DE LOS VFX DE NATURALEZA DEL CHAMÁN (27/12/2026): hojas, helecho, brote, zarcillos, flor, cruz de cura y jirones de la onda.
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --factory-startup --python herramientas/blender/vfx_naturaleza/hacer.py -- <carpeta glb> <carpeta fotos> [pieza,pieza…]
#
# Todo se modela en coordenadas de GODOT (Y arriba, +Z hacia la cámara del juego); al crear la malla se pasan a las de Blender y el exportador las devuelve.
# El color de vértice NO lleva colores (los pone `natura_paleta.gd`), sino máscaras:  R = tono pintado (0 hondo · 0,5 medio · 1 claro) · G = materia (0 hoja · 0,25 tallo ·
# 0,5 pétalo · 0,75 botón de la flor · 1 cruz) · B = libre (0) · A = radio del tallo / 0,1 (para que un tallo que crece acabe en punta, sin estirarlo).
# UV: x = a través, y = a lo largo (0 raíz · 1 punta): es lo que recorta el shader al crecer y marchitarse.
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

arg = sys.argv[sys.argv.index("--") + 1:]
GLB, FOTOS = arg[0], arg[1]
CUALES = arg[2].split(",") if len(arg) > 2 else None

HOJA, TALLO, PETALO, BOTON, CRUZ = 0.0, 0.25, 0.5, 0.75, 1.0


def V(x=0.0, y=0.0, z=0.0):
    return Vector((x, y, z))


def suave(a, b, x):
    if a == b:
        return 0.0 if x < a else 1.0
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


class Malla:
    def __init__(self):
        self.v, self.f, self.col, self.uv = [], [], [], []

    def vert(self, p, tono=0.5, materia=HOJA, radio=0.0, uv=(0.5, 0.0)):
        self.v.append(Vector(p))
        self.col.append((max(0.0, min(1.0, tono)), materia, 0.0, max(0.0, min(1.0, radio / 0.1))))
        self.uv.append((uv[0], uv[1]))
        return len(self.v) - 1

    def cara(self, *i):
        self.f.append(tuple(i))

    def rejilla(self, filas):
        """filas = lista de listas de índices del mismo largo; une cada fila con la siguiente (cara delantera hacia +Z si las filas suben en Y y las columnas en X)."""
        for a, b in zip(filas, filas[1:]):
            for j in range(len(a) - 1):
                self.cara(a[j], a[j + 1], b[j + 1], b[j])


def tubo(m, camino, radio, lados=7, u0=0.0, u1=1.0, tono=0.45, materia=TALLO, ref=V(0, 0, 1)):
    """Tallo por los puntos de `camino`, con radio(s) y UV.y de u0 a u1. Cierra las puntas."""
    n = len(camino)
    anillos = []
    normal = None
    for i in range(n):
        s = i / (n - 1)
        t = (camino[min(i + 1, n - 1)] - camino[max(i - 1, 0)]).normalized()
        if normal is None:
            normal = ref.cross(t)
            if normal.length < 1e-4:
                normal = V(1, 0, 0).cross(t)
        normal = (normal - t * normal.dot(t)).normalized()
        bi = t.cross(normal).normalized()
        r = radio(s)
        fila = []
        for j in range(lados + 1):
            a = math.tau * (j % lados) / lados
            d = normal * math.cos(a) + bi * math.sin(a)
            # una veta clara a un lado: el tallo se lee redondo incluso de lejos
            fila.append(m.vert(camino[i] + d * r, tono + 0.30 * max(0.0, math.cos(a - 1.2)) - 0.10, materia, r, (j / lados, u0 + (u1 - u0) * s)))
        anillos.append(fila)
    for a, b in zip(anillos, anillos[1:]):
        for j in range(lados):
            m.cara(a[j], a[j + 1], b[j + 1], b[j])


def perfil_hoja(tipo, t):
    """Medio ancho (en largos de hoja) a lo largo de la lámina, t de 0 (base) a 1 (punta)."""
    if tipo == "lanza":
        return 0.175 * math.sin(math.pi * t ** 0.80) ** 0.95 * (1.0 - 0.15 * t)
    if tipo == "redonda":
        return 0.34 * math.sin(math.pi * t ** 0.85) ** 0.62
    # ovalada con punta afilada: ancha en el primer tercio y se estrecha en una punta que sale
    base = math.sin(math.pi * min(1.0, t) ** 0.78) ** 0.92
    return 0.265 * base * (1.0 - 0.30 * suave(0.66, 0.96, t))


def hoja(m, tipo="oval", largo=1.0, mat=None, filas=36, cols=11, comba=0.14, pliegue=0.22, onda=1.0, enrollada=0.0, peciolo=0.12, u_base=None, u_largo=None, venas=5,
         materia=HOJA, con_peciolo=True, claro=0.0):
    """Hoja en el plano XY con el haz hacia +Z, pecíolo en el origen y la punta en +Y. `mat` la coloca (Matrix 4x4). u_base/u_largo: UV.y cuando va en un tallo."""
    mat = mat or Matrix.Identity(4)
    ub = 0.0 if u_base is None else u_base
    ul = 1.0 if u_largo is None else u_largo

    def punto(t, k):                      # t 0..1 a lo largo · k -1..1 a través
        w = perfil_hoja(tipo, t)
        ondula = 1.0 + 0.055 * onda * math.sin(t * 17.0 + (1.7 if k > 0 else 0.0)) * abs(k) ** 3 * math.sin(math.pi * t)
        x = k * w * ondula
        y = peciolo + t * (1.0 - peciolo)
        # nervio central en relieve y nervios laterales que salen hacia la punta
        nervio = 0.030 * math.exp(-(k / 0.13) ** 2) * (1.0 - 0.75 * t)
        fase = (t - 0.34 * abs(k) * (w / 0.3)) * venas
        lateral = math.exp(-((fase - math.floor(fase) - 0.5) / 0.17) ** 2) * suave(0.10, 0.30, abs(k)) * (1.0 - suave(0.72, 0.95, abs(k))) * suave(0.05, 0.2, t) * (1.0 - suave(0.8, 0.95, t))
        z = nervio + 0.005 * lateral + pliegue * abs(x) * (1.0 - 0.3 * t) - comba * (t - 0.45) ** 2 * 1.6 + comba * 0.10
        z += 0.018 * onda * math.sin(t * 13.0 + (0.6 if k > 0 else 2.4)) * abs(k) ** 2 * math.sin(math.pi * t)
        if enrollada > 0.0:               # el borde se enrosca hacia dentro (hoja joven)
            a = enrollada * abs(k) ** 1.6 * 2.6 * (1.0 - 0.35 * t)
            r = w / max(0.001, a) if a > 0.001 else 0.0
            if a > 0.001:
                x = math.copysign(r * math.sin(a * abs(k)) , k)
                z += r * (1.0 - math.cos(a * abs(k)))
        return V(x, y, z), lateral

    grid = []
    for i in range(filas + 1):
        t = i / filas
        fila = []
        for j in range(-cols, cols + 1):
            k = j / cols
            p, lat = punto(t, k)
            tono = 0.56 if k < 0 else 0.40                                   # una mitad más clara que la otra, como en la lámina
            tono += 0.16 * suave(0.2, 0.9, t) - 0.14 * (1.0 - suave(0.0, 0.3, t))
            tono += 0.07 * lat
            tono = tono + (0.80 - tono) * suave(0.78, 1.0, abs(k))            # borde más claro
            if j == 0:
                tono = 0.98 - 0.25 * t
            elif abs(j) == 1:
                tono = max(tono, 0.62 - 0.2 * t)
            fila.append(m.vert(mat @ (p * largo), tono + claro, materia, 0.0, (0.5 + 0.5 * k, min(1.0, ub + ul * (peciolo + t * (1.0 - peciolo))))))
        grid.append(fila)
    m.rejilla(grid)
    if con_peciolo and peciolo > 0.0:
        cam = [mat @ (V(0, peciolo * 1.25 * s, -0.004 + 0.022 * math.sin(math.pi * s * 0.8)) * largo) for s in [i / 6 for i in range(7)]]
        escala = mat.to_scale().x
        tubo(m, cam, lambda s: (0.026 - 0.010 * s) * largo * escala, 6, ub, ub + ul * peciolo * 1.2, 0.42, TALLO)


# ---------------------------------------------------------------- piezas ----------------------------------------------------------------

def hoja_a():
    m = Malla()
    hoja(m, "oval", comba=0.20, pliegue=0.24, onda=1.0)
    return m


def hoja_b():
    m = Malla()
    hoja(m, "lanza", comba=0.30, pliegue=0.34, onda=1.3, peciolo=0.14, venas=7)
    return m


def hoja_c():
    m = Malla()
    hoja(m, "oval", comba=-0.16, pliegue=0.10, onda=0.4, enrollada=1.0, peciolo=0.15, venas=4, claro=0.10)
    return m


def _fronde(theta, abre):
    """Fronde de helecho: raquis en el plano XY (sube en Y y se arquea hacia +X) con 9 pares de folíolos. theta(s) = ángulo desde la vertical; `abre` 0..1 despliega los folíolos."""
    m = Malla()
    n = 48
    pts, dirs = [V()], []
    for i in range(n):
        s = (i + 0.5) / n
        a = theta(s)
        d = V(math.sin(a), math.cos(a), 0.0)
        dirs.append(d)
        pts.append(pts[-1] + d / n)

    def en(s):
        x = max(0.0, min(0.9999, s)) * n
        i = int(x)
        return pts[i].lerp(pts[i + 1], x - i), dirs[i]

    tubo(m, pts, lambda s: 0.030 * (1.0 - s) ** 0.7 + 0.006, 7, 0.0, 1.0, 0.45, TALLO)
    pares = 9
    for k in range(pares):
        s = 0.17 + 0.80 * k / (pares - 1)
        p, d = en(s)
        lado_sup = V(-d.y, d.x, 0.0)            # la cara de arriba del fronde
        tam = 0.30 * math.sin(math.pi * (0.16 + 0.80 * (k + 0.5) / pares)) ** 0.7 * (1.0 - 0.28 * s)
        tam *= 0.34 + 0.66 * abre(s)
        for signo in (1.0, -1.0):
            sale = (V(0, 0, signo) * (0.30 + 0.62 * abre(s)) + d * (0.95 - 0.45 * abre(s)) + lado_sup * 0.16).normalized()
            normal = (lado_sup - sale * lado_sup.dot(sale)).normalized()
            x = sale.cross(normal).normalized()
            mat = Matrix(((x.x, sale.x, normal.x, p.x), (x.y, sale.y, normal.y, p.y), (x.z, sale.z, normal.z, p.z), (0, 0, 0, 1)))
            hoja(m, "lanza" if tam > 0.2 else "oval", tam, mat, filas=9, cols=3, comba=0.35, pliegue=0.30, onda=2.2, peciolo=0.06, u_base=s - 0.03, u_largo=0.10, venas=4,
                 con_peciolo=False, claro=0.04)
    p, d = en(0.985)
    lado = V(-d.y, d.x, 0.0)
    x = d.cross(lado).normalized()
    mat = Matrix(((x.x, d.x, lado.x, p.x), (x.y, d.y, lado.y, p.y), (x.z, d.z, lado.z, p.z), (0, 0, 0, 1)))
    hoja(m, "lanza", 0.11 * (0.4 + 0.6 * abre(1.0)), mat, filas=9, cols=3, peciolo=0.05, u_base=0.93, u_largo=0.07, con_peciolo=False, claro=0.08)
    return m


def helecho():
    """Base = abierto; claves «cayado» (cerrado) y «medio»."""
    abierto = _fronde(lambda s: 0.10 + 1.55 * s ** 1.5, lambda s: 1.0)
    medio = _fronde(lambda s: 0.06 + 0.55 * s + 4.0 * s ** 5, lambda s: 1.0 - 0.85 * suave(0.35, 0.9, s))
    cayado = _fronde(lambda s: 0.02 + 0.20 * s + 9.5 * s ** 3.2, lambda s: 0.05)
    abierto.claves = {"cayado": cayado.v, "medio": medio.v}
    return abierto


def brote():
    m = Malla()
    cam = [V(0.07 * math.sin(s * 2.6), 0.62 * s, 0.03 * math.sin(s * 3.1)) for s in [i / 14 for i in range(15)]]
    tubo(m, cam, lambda s: 0.042 - 0.022 * s, 8, 0.0, 0.62, 0.45)
    cima = cam[-1]
    for signo, largo, caida in ((1.0, 0.46, 0.80), (-1.0, 0.40, 1.00)):
        eje = V(signo * math.sin(caida), math.cos(caida), 0.10 * signo).normalized()
        normal = V(-signo * math.cos(caida), math.sin(caida), 0.55).normalized()
        normal = (normal - eje * normal.dot(eje)).normalized()
        x = eje.cross(normal).normalized()
        mat = Matrix(((x.x, eje.x, normal.x, cima.x), (x.y, eje.y, normal.y, cima.y), (x.z, eje.z, normal.z, cima.z), (0, 0, 0, 1)))
        hoja(m, "redonda", largo, mat, filas=16, cols=6, comba=0.22, pliegue=0.34, onda=0.5, peciolo=0.10, u_base=0.60, u_largo=0.40, venas=3, claro=0.08)
    mat = Matrix.Translation(cima) @ Matrix.Rotation(-0.12, 4, 'Z')
    hoja(m, "oval", 0.24, mat, filas=12, cols=4, enrollada=1.1, comba=-0.1, peciolo=0.08, u_base=0.65, u_largo=0.35, venas=3, claro=0.18)
    return m


def _camino_con_hojas(m, camino, radio, hojas, fuera_de, ref=V(0, 0, 1)):
    """Tallo con hojitas: hojas = [(s, lado, largo, tipo)]. fuera_de(p) = hacia dónde mira el haz."""
    n = len(camino)
    tubo(m, camino, radio, 7, 0.0, 1.0, 0.45, TALLO, ref)
    for s, signo, largo, tipo in hojas:
        i = int(s * (n - 1))
        p = camino[i]
        t = (camino[min(i + 1, n - 1)] - camino[max(i - 1, 0)]).normalized()
        nor = fuera_de(p)
        nor = (nor - t * nor.dot(t)).normalized()
        lado = t.cross(nor).normalized() * signo
        eje = (lado * 0.85 + t * 0.55 + nor * 0.12).normalized()
        normal = (nor - eje * nor.dot(eje)).normalized()
        x = eje.cross(normal).normalized()
        mat = Matrix(((x.x, eje.x, normal.x, p.x), (x.y, eje.y, normal.y, p.y), (x.z, eje.z, normal.z, p.z), (0, 0, 0, 1)))
        hoja(m, tipo, largo, mat, filas=12, cols=4, comba=0.25, pliegue=0.26, onda=0.8, peciolo=0.16, u_base=s, u_largo=0.13, venas=4)


def _zarcillo_esfera(lon0, lon1, lat1, rizo_signo, semilla, hojas):
    """Trepa por una esfera de radio 1 (centro en el origen) desde la base y acaba en un rizo apoyado en ella."""
    rng = random.Random(semilla)

    def en_esfera(lon, lat, r=1.035):
        return V(math.sin(lon) * math.cos(lat), math.sin(lat), math.cos(lon) * math.cos(lat)) * r

    pts = []
    n = 60
    for i in range(n + 1):
        s = i / n
        lat = math.radians(-78.0) + (math.radians(lat1) - math.radians(-78.0)) * s ** 0.92
        lon = math.radians(lon0 + (lon1 - lon0) * suave(0.0, 1.0, s) + 9.0 * math.sin(s * 9.0 + semilla))
        pts.append(en_esfera(lon, lat, 1.03 + 0.012 * math.sin(s * 14.0)))
    # el rizo: una espiral que se cierra en el plano tangente del último punto
    p = pts[-1]
    nor = p.normalized()
    t = (pts[-1] - pts[-3]).normalized()
    b = nor.cross(t).normalized() * rizo_signo
    ang, paso, pos = 0.0, 0.030, p.copy()
    for i in range(34):
        u = i / 33
        ang += 0.11 + 0.36 * u * u
        d = t * math.cos(ang) + b * math.sin(ang)
        pos = pos + d * paso * (1.0 - 0.62 * u)
        pts.append(pos.normalized() * (1.035 + 0.02 * u))
    m = Malla()
    _camino_con_hojas(m, pts, lambda s: 0.033 * (1.0 - s) ** 0.75 + 0.006, hojas, lambda q: (q.normalized() + V(0.0, 0.55, 0.95)).normalized(), V(0, 1, 0))   # haz algo vuelto a la cámara del juego
    return m


def zarcillo_a():
    return _zarcillo_esfera(-28.0, -112.0, 34.0, 1.0, 3, [(0.27, -1, 0.31, "oval"), (0.41, 1, 0.28, "lanza"), (0.54, -1, 0.23, "oval"), (0.66, 1, 0.17, "oval")])


def zarcillo_b():
    return _zarcillo_esfera(46.0, 122.0, 12.0, -1.0, 8, [(0.32, 1, 0.31, "oval"), (0.49, -1, 0.22, "lanza"), (0.64, 1, 0.18, "oval")])


def zarcillo_rastrero():
    """Para el sello: repta sobre un arco de radio 1 en el suelo (de -38° a +30°), se levanta al final y se riza."""
    pts = []
    n = 46
    for i in range(n + 1):
        s = i / n
        a = math.radians(-38.0 + 68.0 * s)
        r = 1.0 + 0.040 * math.sin(s * 10.0) * (1.0 - s * 0.4)
        y = 0.016 + 0.012 * math.sin(s * 15.0) + 0.085 * suave(0.72, 1.0, s)
        pts.append(V(math.sin(a) * r, y, math.cos(a) * r))
    t = (pts[-1] - pts[-3]).normalized()
    b = V(0, 1, 0)
    ang, pos = 0.0, pts[-1].copy()
    for i in range(30):
        u = i / 29
        ang += 0.14 + 0.36 * u * u
        d = t * math.cos(ang) + b * math.sin(ang)
        pos = pos + d * 0.0135 * (1.0 - 0.6 * u)
        pts.append(pos.copy())
    m = Malla()
    _camino_con_hojas(m, pts, lambda s: 0.016 * (1.0 - s) ** 0.6 + 0.0038,
                      [(0.07, 1, 0.22, "oval"), (0.16, -1, 0.19, "oval"), (0.27, 1, 0.24, "oval"), (0.37, -1, 0.18, "lanza"), (0.47, 1, 0.19, "oval"), (0.56, -1, 0.15, "oval"), (0.66, 1, 0.11, "oval")],
                      lambda q: V(0, 1, 0), V(0, 1, 0))
    return m


def brote_curvo():
    """Brote bajo de tallo curvo (se vence hacia +X), para los pies del curado."""
    m = Malla()
    cam = [V(0.30 * s * s, 0.46 * math.sin(s * 1.9) / math.sin(1.9), 0.05 * math.sin(s * 4.0)) for s in [i / 14 for i in range(15)]]
    tubo(m, cam, lambda s: 0.040 - 0.024 * s, 8, 0.0, 0.6, 0.45)
    cima = cam[-1]
    for signo, largo, caida in ((1.0, 0.44, 1.25), (-1.0, 0.34, 0.55)):
        eje = V(signo * math.sin(caida) + 0.25, math.cos(caida), 0.22 * signo).normalized()
        normal = V(-signo * 0.3, 0.85, 0.45)
        normal = (normal - eje * normal.dot(eje)).normalized()
        x = eje.cross(normal).normalized()
        mat = Matrix(((x.x, eje.x, normal.x, cima.x), (x.y, eje.y, normal.y, cima.y), (x.z, eje.z, normal.z, cima.z), (0, 0, 0, 1)))
        hoja(m, "oval", largo, mat, filas=16, cols=6, comba=0.30, pliegue=0.32, onda=0.6, peciolo=0.10, u_base=0.58, u_largo=0.42, venas=3, claro=0.06)
    return m


def flor():
    """Florecilla de 5 pétalos, mirando a +Y, de diámetro 1, sobre un tallito corto."""
    m = Malla()
    cam = [V(0.03 * math.sin(s * 3.0), -0.42 + 0.42 * s, 0.0) for s in [i / 6 for i in range(7)]]
    tubo(m, cam, lambda s: 0.038 - 0.008 * s, 6, 0.0, 0.4, 0.45)
    for k in range(5):
        a = math.tau * k / 5 + 0.3
        grid = []
        for i in range(11):
            t = i / 10
            w = 0.215 * math.sin(math.pi * (0.10 + 0.88 * t) ** 1.25) ** 0.7 if t < 1.0 else 0.04
            muesca = 0.035 * suave(0.82, 1.0, t)
            fila = []
            for j in range(-5, 6):
                q = j / 5
                r = 0.06 + 0.44 * t - muesca * (1.0 - min(1.0, abs(q) * 2.2))
                y = 0.16 * t * t + 0.07 * (q * q) * math.sin(math.pi * t) - 0.012 * math.exp(-(q / 0.18) ** 2)
                d = V(math.sin(a), 0, math.cos(a))
                l = V(math.cos(a), 0, -math.sin(a))
                fila.append(m.vert(d * r + l * q * w + V(0, y, 0), 0.35 + 0.65 * suave(0.0, 0.55, t) - 0.10 * (j == 0), PETALO, 0.0, (0.5 + 0.5 * q, 0.4 + 0.6 * t)))
            grid.append(fila)
        m.rejilla(grid)
    anillos = []
    for i in range(6):
        f = i / 5 * math.pi * 0.5
        fila = []
        for j in range(13):
            a = math.tau * (j % 12) / 12
            fila.append(m.vert(V(math.cos(a) * 0.125 * math.cos(f), 0.02 + 0.10 * math.sin(f), math.sin(a) * 0.125 * math.cos(f)), 0.4 + 0.5 * math.sin(f), BOTON, 0.0, (j / 12, 0.45)))
        anillos.append(fila)
    for a, b in zip(anillos, anillos[1:]):
        for j in range(12):
            m.cara(a[j], b[j], b[j + 1], a[j + 1])
    return m


def cruz():
    """Cruz de cura de la lámina, con volumen: brazos redondeados, canto biselado y cara algo abombada. Ancho 1, mira a +Z."""
    brazo, medio, rp, ri = 0.5, 0.172, 0.085, 0.055
    contorno = []

    def arco(cx, cy, r, a0, a1, n=5):
        for i in range(n + 1):
            a = math.radians(a0 + (a1 - a0) * i / n)
            contorno.append((cx + r * math.cos(a), cy + r * math.sin(a)))

    # brazo derecho, arriba, izquierdo, abajo (sentido antihorario); en cada entrante, una curva cóncava
    for g in range(4):
        base = len(contorno)
        arco(brazo - rp, -medio + rp, rp, -90, 0)
        arco(brazo - rp, medio - rp, rp, 0, 90)
        arco(medio + ri, medio + ri, ri, 270, 180, 4)
        giro = math.radians(90 * g)
        for i in range(base, len(contorno)):
            x, y = contorno[i]
            contorno[i] = (x * math.cos(giro) - y * math.sin(giro), x * math.sin(giro) + y * math.cos(giro))
    bm = bmesh.new()
    delante = [bm.verts.new((x, y, 0.085)) for x, y in contorno]
    atras = [bm.verts.new((x, y, -0.085)) for x, y in contorno]
    bm.faces.new(delante)
    bm.faces.new(list(reversed(atras)))
    n = len(contorno)
    for i in range(n):
        bm.faces.new((delante[i], atras[i], atras[(i + 1) % n], delante[(i + 1) % n]))
    bm.normal_update()
    aristas = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(60)]
    bmesh.ops.bevel(bm, geom=aristas, offset=0.050, segments=3, profile=0.6, affect='EDGES', clamp_overlap=True)
    bm.normal_update()
    bm.verts.ensure_lookup_table()
    m = Malla()
    idx = {}
    for v in bm.verts:
        d = math.hypot(v.co.x, v.co.y)
        z = v.co.z + math.copysign(0.035 * max(0.0, 1.0 - d / 0.45), v.co.z)
        plano = abs(v.co.z) > 0.084
        tono = 0.45 + (0.40 * max(0.0, 1.0 - d / 0.40) if plano else 0.12)
        idx[v.index] = m.vert(V(v.co.x, v.co.y, z), tono, CRUZ, 0.0, (v.co.x + 0.5, v.co.y + 0.5))
    for f in bm.faces:
        m.cara(*[idx[v.index] for v in f.verts])
    bm.free()
    m.duro = 50.0
    return m


def _jiron(span, ancho, semilla, desgarro):
    """Cinta en arco de radio 1 en el plano XZ; cabeza en el ángulo 0 (+Z), cola en -span. UV.y 0 cola · 1 cabeza. La cola se abre en dos puntas con un hueco."""
    m = Malla()
    rng = random.Random(semilla)
    fases = [rng.random() * math.tau for _ in range(4)]

    def tira(u0, u1, desplaza, grosor, punta0, punta1, n):
        grid = []
        for i in range(n + 1):
            f = i / n
            u = u0 + (u1 - u0) * f
            a = -span * (1.0 - u)
            w = ancho * grosor * (0.20 + 0.80 * u ** 0.8) * (1.0 + 0.30 * math.sin(u * 11.0 + fases[0]) + 0.16 * math.sin(u * 27.0 + fases[1]))
            w *= suave(0.0, punta0, f) * (1.0 - suave(1.0 - punta1, 1.0, f))
            r = 1.0 + desplaza * (1.0 - u) + 0.022 * math.sin(u * 8.0 + fases[2])
            alza = 0.045 * math.sin(math.pi * u) + 0.012 * math.sin(u * 19.0 + fases[3])
            fila = []
            for j in range(-3, 4):
                q = j / 3
                rr = r + q * w * (1.15 if q < 0 else 0.85)
                diente = desgarro * w * 0.55 * max(0.0, math.sin(u * 46.0 + q * 3.0)) * (abs(j) == 3) * (q < 0) * (1.0 - u)
                rr += diente
                y = alza + (1.0 - q * q) * w * 0.65
                tono = 0.30 + 0.62 * max(0.0, 1.0 - abs(q - 0.25) * 1.3) * (0.45 + 0.55 * u)
                fila.append(m.vert(V(math.sin(a) * rr, y, math.cos(a) * rr), tono, HOJA, 0.0, (0.5 + 0.5 * q, u)))
            grid.append(fila)
        for p, s in zip(grid, grid[1:]):
            for j in range(6):
                m.cara(p[j], s[j], s[j + 1], p[j + 1])

    tira(0.0, 1.0, 0.0, 1.0, 0.30, 0.10, 64)          # una sola cinta: las hebras las pinta el shader (las puntas sueltas salían a rayitas)
    return m


def jiron_a():
    return _jiron(math.radians(165), 0.112, 1, 1.0)


def jiron_b():
    return _jiron(math.radians(130), 0.094, 5, 0.7)


def jiron_c():
    return _jiron(math.radians(100), 0.080, 9, 1.0)


PIEZAS = {f.__name__: f for f in (hoja_a, hoja_b, hoja_c, helecho, brote, brote_curvo, zarcillo_a, zarcillo_b, zarcillo_rastrero, flor, cruz, jiron_a, jiron_b, jiron_c)}


# ---------------------------------------------------------------- salida ----------------------------------------------------------------

def a_blender(p):
    return (p.x, -p.z, p.y)


def mezcla(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def color_foto(c):
    r, g = c[0], c[1]
    if g > 0.9:
        tres = ((0.05, 0.42, 0.20), (0.30, 0.82, 0.22), (0.95, 0.95, 0.60))
    elif g > 0.6:
        tres = ((0.62, 0.40, 0.08), (0.95, 0.72, 0.18), (1.0, 0.92, 0.55))
    elif g > 0.4:
        tres = ((0.55, 0.66, 0.45), (0.93, 0.90, 0.68), (0.98, 0.97, 0.84))
    elif g > 0.15:
        tres = ((0.06, 0.20, 0.14), (0.22, 0.42, 0.12), (0.52, 0.66, 0.24))
    else:
        tres = ((0.03, 0.24, 0.22), (0.20, 0.62, 0.20), (0.78, 0.93, 0.42))
    s = mezcla(tres[0], tres[1], min(1.0, r * 2.0)) if r < 0.5 else mezcla(tres[1], tres[2], r * 2.0 - 1.0)
    return (s[0], s[1], s[2], 1.0)


def objeto(nombre, m):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([a_blender(p) for p in m.v], [], m.f)
    me.update()
    masc = me.color_attributes.new("mascara", 'FLOAT_COLOR', 'POINT')
    for i, c in enumerate(m.col):
        masc.data[i].color = c
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            vi = me.loops[li].vertex_index
            uv.data[li].uv = (m.uv[vi][0], 1.0 - m.uv[vi][1])
    duro = getattr(m, "duro", None)
    if duro:
        me.set_sharp_from_angle(angle=math.radians(duro))
    o = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(o)
    claves = getattr(m, "claves", None)
    if claves:
        o.shape_key_add(name="Base", from_mix=False)
        for k, verts in claves.items():
            sk = o.shape_key_add(name=k, from_mix=False)
            sk.value = 0.0                                  # (Blender 5 las crea a 1)
            for i, p in enumerate(verts):
                sk.data[i].co = a_blender(p)
    return o


def exporta(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=os.path.join(GLB, o.name + ".glb"), export_format='GLB', use_selection=True, export_yup=True, export_materials='NONE',
                              export_vertex_color='ACTIVE', export_tangents=False, export_animations=False, export_morph=True, export_morph_normal=True)


def foto(objetos, claves_de):
    """Una sola hoja de contactos con todas las piezas, desde la cámara del juego (30°) y con el helecho además en sus otras dos fases."""
    cols = 5
    copias = []
    lista = []
    for o in objetos:
        if o.data.shape_keys:
            for k in ("cayado", "medio"):
                c = o.copy()
                c.data = o.data.copy()
                bpy.context.scene.collection.objects.link(c)
                c.data.shape_keys.key_blocks[k].value = 1.0
                c.name = o.name + "_" + k
                lista.append(c)
        lista.append(o)
    paso = 1.9
    for n, o in enumerate(lista):
        me = o.data
        ver = me.color_attributes.new("ver", 'FLOAT_COLOR', 'POINT')
        masc = me.color_attributes["mascara"]
        for i in range(len(me.vertices)):
            ver.data[i].color = color_foto(masc.data[i].color)
        me.color_attributes.active_color = me.color_attributes["ver"]
        bpy.context.view_layer.update()
        pts = [Vector(c) for c in o.bound_box]
        lo = Vector([min(p[i] for p in pts) for i in range(3)])
        hi = Vector([max(p[i] for p in pts) for i in range(3)])
        c = (lo + hi) * 0.5
        esc = 1.55 / max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, 0.001)
        o.scale = (esc, esc, esc)
        o.location = Vector(((n % cols) * paso, 0.0, -(n // cols) * paso)) - c * esc
    bpy.context.view_layer.update()
    esc = bpy.context.scene
    esc.render.engine = 'BLENDER_WORKBENCH'
    sh = esc.display.shading
    sh.light = 'STUDIO'
    sh.color_type = 'VERTEX'
    sh.show_cavity = True
    sh.show_object_outline = False
    esc.world = bpy.data.worlds.new('w')
    esc.world.color = (0.012, 0.016, 0.030)
    esc.view_settings.view_transform = 'Standard'
    filas = (len(lista) + cols - 1) // cols
    esc.render.resolution_x, esc.render.resolution_y = 1600, int(1600 * filas / cols)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    esc.collection.objects.link(cam)
    esc.camera = cam
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = max(cols * paso, filas * paso)
    medio = Vector(((cols - 1) * paso / 2, 0, -(filas - 1) * paso / 2))
    for suf, dirv in (("frente", Vector((0.0, -1.0, 0.0))), ("juego", Vector((0.35, -1.0, 0.62)))):
        # en la vista picada las piezas giran cada una sobre sí mismas, para que la rejilla no se descuadre
        giro = Matrix.Identity(4)
        if suf == "juego":
            giro = Matrix.Rotation(math.radians(30), 4, 'X') @ Matrix.Rotation(math.radians(28), 4, 'Z')
        antes = []
        for n, o in enumerate(lista):
            antes.append(o.matrix_world.copy())
            centro = Vector(((n % cols) * paso, 0.0, -(n // cols) * paso))
            o.matrix_world = Matrix.Translation(centro) @ giro @ Matrix.Translation(-centro) @ o.matrix_world
        cam.location = medio + Vector((0, -30, 0))
        cam.rotation_euler = (math.radians(90), 0, 0)
        esc.render.filepath = os.path.join(FOTOS, "piezas_%s.png" % suf)
        bpy.ops.render.render(write_still=True)
        for o, mm in zip(lista, antes):
            o.matrix_world = mm
    print("orden de la hoja:", [o.name for o in lista])


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(GLB, exist_ok=True)
os.makedirs(FOTOS, exist_ok=True)
hechos = []
for nombre in (CUALES or list(PIEZAS)):
    m = PIEZAS[nombre]()
    o = objeto(nombre, m)
    exporta(o)
    tri = sum(len(f) - 2 for f in m.f)
    print("PIEZA %s: %d tri, %d vértices" % (nombre, tri, len(m.v)), flush=True)
    hechos.append(o)
foto(hechos, None)
