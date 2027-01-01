# -*- coding: utf-8 -*-
"""Honda del goblin hondero y sus tres piedras, desde docs/conceptos/honda/lamina.png.
  herramientas\\blender\\comun\\ronda.ps1 herramientas\\blender\\honda\\honda.py honda -Salida r1

Qué la hace esta honda y no otra: cuerda gorda trenzada de seis cabos (rombos en dos filas), lazo en gota atado con cuatro
vueltas, bolsa de cuero en forma de ojo con el borde enrollado y cosido con hilo de la misma cuerda, y un nudo de puño.

Todo va en px de la lámina: x a la derecha, z hacia arriba, y hacia el fondo; q() lo pasa a unidades. La boca de la bolsa
está girada E grados hacia el que mira. `construir(det)` da las piezas; det=1 escultura, det<1 la malla de juego.
"""
import math
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.environ.get("TALLER_COMUN") or os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
import taller as T  # noqa: E402

ESC = 414.0                       # px por unidad
CX, CY = 426.5, 48.0              # px de la lámina que cae en el origen
E = math.radians(38.0)            # la boca mira hacia arriba y hacia nosotros
ARRIBA = np.array([0.0, -math.sin(E), math.cos(E)])      # hacia donde se abre la boca
CERCA = np.array([0.0, -math.cos(E), -math.sin(E)])      # hacia el borde de delante

CUERDA, CUERDA_CLARA, CUERDA_HUECO = "#b78d62", "#dab68a", "#5c3a1c"
HILO, HILO_CLARO = "#a87d54", "#caa077"
CUERO, CUERO_OSCURO, CUERO_CLARO = "#66391d", "#472410", "#7a4524"
BORDE, BORDE_CLARO, BORDE_OSCURO = "#8b5332", "#a96a44", "#653719"


def q(x, y, z=None):
    """px de lámina (x, py) y fondo -> unidades. q(px, py, fondo)"""
    z_ = 0.0 if z is None else z
    x, y, z_ = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(z_, float))
    return np.stack([(x - CX), z_, (CY - y)], -1) / ESC


def ruido(P, esc, oct_=2, sem=0):
    return T.ruido(np.asarray(P, np.float32), esc, oct_, sem)


def mezcla(c, color, f):
    return T.mezclar(c, color, np.clip(f, 0, 1))


# ------------------------------------------------------------------ hebras
def fibra(ang, s, sem, fino=1.0):
    """Relieve de hebras a lo largo de un cabo, -1..1. ang en radianes, s en px."""
    a = ang + s * 0.035
    P = np.stack([np.cos(a) * 2.6 * fino, np.sin(a) * 2.6 * fino, s * 0.028 + sem * 7.3], -1)
    return np.clip(1.9 * ruido(P, 1.0, 3, sem % 97), -1, 1)


class Camino:
    """Curva plana de la lámina con radio, muestreada por longitud."""

    def __init__(self, pts, radios):
        P, R = T.catmull(np.array([[x, 0.0, y] for x, y in pts]), 14, np.array(radios, float))
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        self.s, self.P, self.R, self.largo = s, P[:, [0, 2]], R, s[-1]

    def en(self, s):
        s = np.asarray(s, float)
        sc = np.clip(s, 0, self.largo)
        x, y = np.interp(sc, self.s, self.P[:, 0]), np.interp(sc, self.s, self.P[:, 1])
        d = 1.5
        tx = np.interp(sc + d, self.s, self.P[:, 0]) - np.interp(sc - d, self.s, self.P[:, 0])
        ty = np.interp(sc + d, self.s, self.P[:, 1]) - np.interp(sc - d, self.s, self.P[:, 1])
        n = np.maximum(np.hypot(tx, ty), 1e-9)
        tx, ty = tx / n, ty / n
        return x + tx * (s - sc), y + ty * (s - sc), tx, ty, np.interp(sc, self.s, self.R)


N = 3                                     # rombos por vuelta: de frente se ven dos filas al tresbolillo


def trenza(nombre, cam, paso, det, fase=0.0, sem=0):
    """Trenza de rombos tallada en un tubo. Con seis cabos barridos salían mechones retorcidos (r1-r4): los de la lámina son rombos
    anchos y casi planos, separados por líneas finas en X. Las hebras corren a un lado en una fila y al otro en la siguiente."""
    nu, nv = (132, max(int(cam.largo / 0.75), 24)) if det >= 1 else (10, max(int(cam.largo / 6.5), 8))

    def talla(th, s):
        v = th / (2 * math.pi) + 1 / (4 * N)
        a, b = N * (v - s / paso - fase), N * (v + s / paso + fase)
        ia, ib = np.floor(a), np.floor(b)
        fa, fb = a - ia, b - ib
        par = np.mod(ia + ib, 2) < 0.5
        cruz, larg = np.where(par, fa, fb), np.where(par, fb, fa)                 # a lo ancho y a lo largo del cabo
        id_ = np.mod(ia, 2 * N * 50) * 3.1 + np.mod(ib, 2 * N * 50) * 7.7
        return cruz, larg, id_

    def relieve(th, s):
        cruz, larg, _ = talla(th, s)
        x, y = np.abs(cruz * 2 - 1), np.abs(larg * 2 - 1)
        lomo = (1 - x ** 3.0) ** 0.6 * (1 - 0.75 * y ** 5.0)                       # redondo a lo ancho, metiéndose por los extremos
        return lomo, x, y

    def hebra(th, s):
        cruz, larg, id_ = talla(th, s)
        P = np.stack([cruz * 9.0 + 0.8 * np.sin(larg * 3), larg * 1.1, id_ + sem], -1)
        return np.clip(1.8 * ruido(P, 1.0, 3, sem % 97), -1, 1)

    def f(U, V):
        s = V * cam.largo
        x, y, tx, ty, R = cam.en(s)
        th = U * 2 * math.pi
        lomo = relieve(th, s)[0]
        r = R * (0.800 + 0.215 * lomo + (0.018 * hebra(th, s) * lomo if det >= 1 else 0)) if det >= 1 else R * 0.985
        return q(x + ty * r * np.sin(th), y - tx * r * np.sin(th), -r * np.cos(th))
    o = T.superficie(nombre, f, nu, nv, cerrada_u=True, tapas=True)
    U, V = _uv(o)
    th, s = U * 2 * math.pi, V * cam.largo
    lomo, x, y = relieve(th, s)
    h = hebra(th, s)
    c = T.mezclar(T.base_color(th, CUERDA), CUERDA_CLARA, np.clip(0.78 + 0.45 * h, 0, 1))
    c = mezcla(c, CUERDA_HUECO, 0.55 * np.maximum(T.suave(x, 0.80, 1.0), T.suave(y, 0.84, 1.0)))
    c = mezcla(c, CUERDA_HUECO, 0.20 * T.suave(-h, 0.45, 0.9))
    _color(o, c)
    return [o]


def _uv(o):
    a = T.atributo(o, "uv_sup")
    return a[:, 0].astype(float), a[:, 1].astype(float)


def _color(o, c):
    c = np.asarray(c, np.float32)
    if len(c) < len(o.data.vertices):                         # los centros de los abanicos de las tapas
        c = np.vstack([c, np.repeat(c[-1:], len(o.data.vertices) - len(c), 0)])
    T.pintar(o, lambda co, no: c, sombreado=False)


def cabo(nombre, P, radios, det, aplastado=1.0, normal=None, sem=0, claro=0.42, base=CUERDA, luz=CUERDA_CLARA, lados=22, seg=10, fino=1.0):
    """Un cabo suelto con hebras: P puntos 3D en px (x, py, fondo); normal: hacia dónde mira su lado estrecho."""
    P = np.asarray(P, float)
    k = seg if det >= 1 else 1 if len(P) > 6 else max(int(seg * det * 1.3 + 0.5), 1)
    C, R = T.catmull(P, k, np.asarray(radios, float))
    d = np.gradient(C, axis=0)
    d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]
    if normal is None:
        n = np.tile((0.0, 0.0, -1.0), (len(C), 1))
    else:
        n = np.asarray(normal(C), float)
    n = n - d * (n * d).sum(1)[:, None]
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    b = np.cross(d, n)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])
    # puntas redondeadas
    a = np.radians([84, 62, 34]) if det >= 1 else np.radians([60])
    C = np.vstack([C[0] - d[0] * (R[0] * np.sin(a))[:, None], C, C[-1] + d[-1] * (R[-1] * np.sin(a[::-1]))[:, None]])
    s = np.concatenate([s[0] - R[0] * np.sin(a), s, s[-1] + R[-1] * np.sin(a[::-1])])
    R = np.concatenate([R[0] * np.cos(a), R, R[-1] * np.cos(a[::-1])])
    m = len(a)
    n, b = np.vstack([np.repeat(n[:1], m, 0), n, np.repeat(n[-1:], m, 0)]), np.vstack([np.repeat(b[:1], m, 0), b, np.repeat(b[-1:], m, 0)])
    nu = lados if det >= 1 else 5 if lados <= 10 else 6 if lados <= 14 else 8
    nv = len(C)

    def f(U, V):
        j = np.rint(V * (nv - 1)).astype(int)
        fi = U * 2 * math.pi
        fb = fibra(fi, s[j], sem, fino)
        r = R[j] * (1 + 0.06 * fb)
        p = C[j] + n[j] * (r * aplastado * np.sin(fi))[:, None] + b[j] * (r * np.cos(fi))[:, None]
        return q(p[:, 0], p[:, 1], p[:, 2])

    o = T.superficie(nombre, f, nu, nv, cerrada_u=True, tapas=True)
    U, V = _uv(o)
    j = np.rint(V * (nv - 1)).astype(int)
    fb = fibra(U * 2 * math.pi, s[j], sem, fino)
    c = T.mezclar(T.base_color(U, base), luz, np.clip(claro + 0.55 * fb, 0, 1))
    c = mezcla(c, CUERDA_HUECO, 0.28 * T.suave(-fb, 0.45, 0.9))
    c = mezcla(c, CUERDA_HUECO, 0.55 * T.suave(np.sin(U * 2 * math.pi), 0.15, -0.35))
    _color(o, c)
    return o


# ------------------------------------------------------------------ lazo y cuerdas
LAZO = Camino([(128, 46), (117, 43.2), (108, 40.6), (99, 36.4), (90, 31.3), (80, 28.3), (70, 26), (60, 25.2), (50, 26), (41, 30), (34, 37.5), (31, 47), (33.5, 56.5),
               (41, 64), (50, 68), (60, 70), (70, 69.2), (80, 67.2), (90, 64), (99, 60), (108, 56.6), (117, 54), (128, 51)],
              [6.6, 7.2, 7.4, 7.4, 7.6, 7.7, 7.9, 7.9, 7.7, 7.8, 7.6, 7.6, 7.6, 7.8, 7.8, 7.8, 7.6, 7.6, 7.6, 7.4, 7.4, 7.2, 6.6])
IZQ = Camino([(132, 49), (146, 50.5), (170, 52), (190, 54), (220, 55.7), (240, 55.6), (260, 54.4), (280, 52.4), (300, 49), (327, 45.3), (345, 43.5)],
             [8.6, 8.8, 9.0, 9.1, 9.2, 9.2, 9.1, 9.0, 8.9, 9.0, 9.0])
DER = Camino([(508, 42), (526, 43.8), (545, 45.5), (565, 48.6), (585, 51), (605, 52.4), (630, 53), (650, 52.4), (670, 51), (690, 49.5), (702, 48)],
             [9.0, 9.0, 9.0, 9.0, 9.0, 8.9, 8.9, 8.9, 8.8, 8.6, 8.4])


def aro(nombre, x, y, rx, ry, w, h, ladeo, det, sem, claro=0.42):
    """Una vuelta de cuerda alrededor del eje: centro (x, y), semiejes en el papel (ry) y en el fondo (rx)."""
    fi = np.linspace(0, 2 * math.pi, 41)[:-1] + math.pi                 # el empalme, por detrás
    fi = np.append(fi, fi[0] + 2 * math.pi + 0.15)
    P = np.stack([x + ladeo * np.sin(fi), y - ry * np.sin(fi), -rx * np.cos(fi)], -1)
    ctr = np.array([x, y, 0.0])

    def fuera(C):
        v = C - ctr
        v[:, 0] = 0
        return v
    paso = 1 if det >= 1 else 3
    return cabo(nombre, np.vstack([P[::paso], P[-1:]]) if paso > 1 else P, np.full(len(P[::paso]) + (1 if paso > 1 else 0), w), det, h / w, fuera, sem, claro, seg=3 if det >= 1 else 1, fino=1.4)


def ataduras(det):
    o = []
    for k, (x, y, r, w, l) in enumerate([(119, 48.6, 10.7, 5.3, 0.6), (128, 48.8, 10.4, 4.6, 0.9), (134.5, 49.0, 10.2, 4.0, 0.7), (141.2, 49.2, 9.9, 4.8, 0.8)]):
        o.append(aro("lazo_atado%d" % k, x, y, r * 0.92, r, w, 4.0, l, det, 200 + k))
    for k, (x, y, r, w, l) in enumerate([(338.3, 43.4, 12.2, 4.3, 0.5), (346.6, 43.4, 13.1, 4.9, 0.7)]):
        o.append(aro("cue_atado_i%d" % k, x, y, r * 0.95, r, w, 3.6, l, det, 230 + k))
    for k, (x, y, r, w, l) in enumerate([(504.3, 43.0, 13.4, 4.7, -0.7), (511.6, 42.9, 12.4, 3.8, -0.5), (516.6, 42.9, 11.8, 3.0, -0.4)]):
        o.append(aro("cue_atado_d%d" % k, x, y, r * 0.95, r, w, 3.6, l, det, 250 + k))
    return o


def virola(nombre, x0, x1, y, r, det, sem):
    """Anillo de cuero que remata la bolsa."""
    nu, nv = (72, 34) if det >= 1 else (16, 7)

    def f(U, V):
        a = math.pi * V
        x = (x0 + x1) / 2 - (x1 - x0) / 2 * np.sign(np.cos(a)) * np.abs(np.cos(a)) ** 0.8
        fi = 2 * math.pi * U
        rr = 7.0 + (r - 7.0) * np.sin(a) ** 0.52
        rr = rr + 0.35 * ruido(np.stack([np.cos(fi) * 2, np.sin(fi) * 2, x * 0.12], -1), 1.0, 2, sem)
        return q(x, y - rr * np.sin(fi), -rr * np.cos(fi))
    o = T.superficie(nombre, f, nu, nv, cerrada_u=True, fuera=True)
    T.pintar(o, lambda co, no: color_borde(co, sem))
    return o


# ------------------------------------------------------------------ bolsa
_FX = [340, 351, 360, 370, 380, 390, 400, 412, 427, 440, 455, 468, 480, 490, 500, 512]
_FY = [31.0, 28.5, 22.5, 17.3, 13.4, 10.4, 8.3, 6.8, 6.0, 6.9, 9.0, 12.8, 18.0, 23.8, 30.0, 33.0]
_NX = [340, 351, 360, 370, 380, 390, 400, 415, 427, 440, 455, 465, 475, 485, 495, 501, 512]
_NY = [41, 40.0, 43.3, 49, 54.2, 59.2, 63, 66.2, 67.0, 66.2, 62.8, 59.0, 54, 48.2, 42.2, 39.6, 41]
_BX = [340, 351, 360, 370, 380, 390, 400, 412, 427, 442, 455, 465, 475, 485, 495, 501, 512]
_BY = [55.5, 60, 65.6, 71, 76, 81, 85.3, 88.6, 89.6, 88.7, 85, 81.2, 76.3, 70, 62.8, 58.4, 54.5]
R_BORDE = 4.4


def _liso(x, X, Y):
    """Interpolación suave de la tabla (media de tres vecinos muy cercanos para quitar los codos)."""
    return sum(np.interp(x + d, X, Y) * w for d, w in ((-6, .15), (-3, .2), (0, .3), (3, .2), (6, .15)))


def boca(x):
    """Centro (py), medio ancho y hondura de la bolsa en x, en px reales (sin escorzo)."""
    lejos, cerca, fondo = _liso(x, _FX, _FY) + R_BORDE, _liso(x, _NX, _NY), _liso(x, _BX, _BY)
    medio = (lejos + cerca) / 2
    W = np.maximum((cerca - lejos) / 2, 0.6) / math.sin(E)
    a = 1.625                                                       # exponente dual de la superelipse 2,6
    D = np.maximum((fondo - medio) ** a - (W * math.sin(E)) ** a, 1.0) ** (1 / a) / math.cos(E)
    return medio, W, D


def en_bolsa(x, w, d):
    """x en px; w hacia el borde de delante; d hacia arriba de la boca -> unidades"""
    m = boca(x)[0]
    p = np.outer(w, CERCA) + np.outer(d, ARRIBA)
    return np.stack([x - CX, p[:, 1], (CY - m) + p[:, 2]], -1) / ESC


def piel_bolsa(x, a, dentro=0.0):
    """Sección en U: a de 0 (borde de delante) a pi (el de detrás)."""
    _, W, D = boca(x)
    ex = 2 / 2.6
    w = np.maximum(W - dentro, 0.3) * np.sign(np.cos(a)) * np.abs(np.cos(a)) ** ex
    d = -np.maximum(D - dentro, 0.3) * np.abs(np.sin(a)) ** ex
    return w, d


def color_borde(co, sem=0):
    P = np.asarray(co, np.float32)
    n, g = ruido(P, 26.0, 3, 40 + sem), ruido(P, 110.0, 2, 41)
    c = T.mezclar(T.base_color(co, BORDE), BORDE_CLARO, np.clip(0.30 + 0.9 * n + 0.25 * g, 0, 1))
    return mezcla(c, BORDE_OSCURO, 0.55 * T.suave(-n, 0.05, 0.5))


def bolsa(det):
    nu, nv = (220, 120) if det >= 1 else (25, 13)
    x0, x1 = 341.0, 511.0

    def cara(dentro, sem):
        def f(U, V):
            x = x0 + (x1 - x0) * U
            a = math.pi * V
            w, d = piel_bolsa(x, a, dentro)
            P = np.stack([x * 0.03, w * 0.03, d * 0.03], -1)
            k = 0.25 * ruido(P, 2.2, 3, sem) + 0.15 * ruido(P, 9.0, 2, sem + 1)
            _, W, D = boca(x)
            esc = 1 + k / np.maximum(np.hypot(W, D) * 0.7, 6)
            return en_bolsa(x, w * esc, d * esc)
        return f
    fuera, dentro = cara(0.0, 60), cara(3.6, 70)

    def f(U, V):
        # una sola tira: por fuera de delante a detrás y vuelve por dentro
        j = np.rint(V * (2 * nv - 1))
        v2 = np.where(j < nv, j, 2 * nv - 1 - j) / (nv - 1)                  # las dos caras acaban justo en el canto
        return np.where((V < 0.5)[:, None], fuera(U, v2), dentro(U, v2))
    o = T.superficie("cue_bolsa", f, nu, nv * 2, fuera=True)

    def color(co, no):
        U, V = _uv(o)
        P = co.astype(np.float32)
        n, g = ruido(P, 14.0, 3, 80), ruido(P, 90.0, 2, 81)
        c = T.mezclar(T.base_color(co, CUERO), CUERO_CLARO, np.clip(0.30 + 0.9 * n + 0.3 * g, 0, 1))
        c = mezcla(c, CUERO_OSCURO, 0.28 * T.suave(-n - 0.3 * g, 0.0, 0.6))
        d = (co * ESC) @ ARRIBA
        c = mezcla(c, CUERO_OSCURO, np.where(V < 0.5, 0.25 * T.suave(d, -20, -50), 0.0))
        c = mezcla(c, "#3c1c08", np.where(V < 0.5, 0.0, 0.92))
        return c
    T.pintar(o, color)
    piezas = [o]
    # bordes enrollados
    for lado, nombre in ((1, "cerca"), (-1, "lejos")):
        ns, nl = (150, 26) if det >= 1 else (25, 6)

        def f(U, V, lado=lado):
            x = 341 + (511 - 341) * V
            _, W, _ = boca(x)
            fi = 2 * math.pi * U
            P = np.stack([x * 0.05, np.cos(fi), np.sin(fi)], -1)
            r = R_BORDE + 0.45 * ruido(P, 1.3, 2, 90 + lado)
            return en_bolsa(x, lado * (W + 0.2) + r * np.cos(fi), r * np.sin(fi) + 0.6)
        b = T.superficie("cue_borde_" + nombre, f, nl, ns, cerrada_u=True, tapas=True)
        T.pintar(b, lambda co, no: color_borde(co, 3))
        piezas.append(b)
    return piezas


PUNT_CERCA = [[(351, 45), (359, 50)], [(372, 53.5), (375.5, 59)], [(379, 60.5), (388, 65)], [(395, 67), (402, 69)], [(404, 70.8), (411, 71.2)], [(419, 71), (427, 73.6), (435, 71.5)],
              [(441, 71), (454, 68)], [(457, 67.3), (463, 64.2)], [(469, 62.5), (473, 57.5)], [(477, 57), (483, 53)], [(488, 50.5), (501, 45)]]
PUNT_LEJOS = [[(357, 33), (365, 29)], [(374, 25), (383, 20.5)], [(387, 19), (395, 16.5)], [(399, 16), (408, 14.3)], [(413, 14), (425, 14.8), (436, 14.4)], [(440, 14.6), (450, 16)],
              [(454, 17), (462, 20)], [(464, 21), (470, 22)], [(474, 23.5), (480, 27)], [(487, 30), (495, 34)]]
LAZ_CERCA = [(367, 2.6, 2.2), (393.5, 2.8, 0.6), (413, 2.4, 1.6), (437.5, 2.7, -0.4), (456.5, 1.9, -1.8), (470, 1.5, -2.2), (484.5, 2.5, -2.4)]
LAZ_LEJOS = [(370, 2.4, -2.0), (385.5, 2.2, -2.4), (411.5, 1.0, -0.8), (440, 1.3, 1.2), (452, 1.0, 1.2), (466, 2.0, 2.6), (483, 2.4, 2.0)]


def costuras(piel, det):
    """Lazadas sobre el borde enrollado y puntadas sueltas debajo, donde están en la lámina; y sus gemelas en la cara que no se ve."""
    piezas = []
    n = 0

    def mundo(P):                       # unidades -> px (x, py, fondo), lo que pide cabo()
        P = np.asarray(P, float) * ESC
        return np.stack([P[:, 0] + CX, CY - P[:, 2], P[:, 1]], -1)
    for lado, lista in ((1, LAZ_CERCA), (-1, LAZ_LEJOS)):
        for x, w, lad in lista:
            fi = np.linspace(0, 2 * math.pi, 15 if det >= 1 else 10)
            xs = x + lad * np.sin(fi)
            _, W, _ = boca(np.full_like(fi, x))
            r = R_BORDE + (0.30 if lado > 0 else -0.25)
            baja = np.where(np.sin(fi) < 0, 1.9, 1.0)
            P = mundo(en_bolsa(xs, lado * (W + 0.2) + r * np.cos(fi), r * np.sin(fi) * baja + 0.6))
            ctr = mundo(en_bolsa(np.array([x]), np.array([lado * W[0]]), np.array([0.6])))[0]
            piezas.append(cabo("cos_lazada%d" % n, P, w * (0.62 + 0.30 * np.clip(np.sin(fi + 0.5), 0, 1)), det, 0.50, lambda C, ctr=ctr: C - ctr, 300 + n, 0.35, HILO, HILO_CLARO, 14, 4, 1.3))
            n += 1
    for lado, lista in ((1, PUNT_CERCA), (-1, PUNT_LEJOS)):
        for pts in lista:
            C = T.catmull(np.array([[a, 0, b] for a, b in pts], float), 6)[0][:, [0, 2]]
            H = []
            for a, b in C[:: 1 if det >= 1 else 2]:
                p, _ = T.rayo(piel, q(a, b, -400.0), (0, 1, 0))
                if p is not None:
                    H.append(p)
            if len(H) < 2:
                print("AVISO puntada fuera de la bolsa", pts)
                continue
            H = np.array(H)
            x = H[:, 0] * ESC + CX
            m = boca(x)[0]
            rel = np.stack([H[:, 0] * 0, H[:, 1] * ESC, H[:, 2] * ESC - (CY - m)], -1)
            w, d = rel @ CERCA, rel @ ARRIBA
            fuera = 1.0 if lado > 0 else -1.0                     # las de delante van por fuera; las de detrás, por dentro
            for esp in (1, -1):
                w2 = w * esp
                alza = np.sign(w2) * fuera * 0.15
                P = mundo(en_bolsa(x, w2 + alza, d))
                nn = np.array(CERCA) * np.sign(w2[0]) * fuera
                nn = np.array([0.0, -nn[2], nn[1]])
                ra = np.full(len(P), 1.25)
                ra[0] = ra[-1] = 0.75
                piezas.append(cabo("cos_puntada%d" % n, P, ra, det, 0.8, lambda C, nn=nn: np.tile(nn, (len(C), 1)), 400 + n, 0.30, HILO, HILO_CLARO, 10, 2, 1.0))
                n += 1
    return piezas


# ------------------------------------------------------------------ nudo
# cada cabo: puntos (px, py), radios y cuánto sobresale (px) respecto a la bola
NUDO_C, NUDO_R = np.array([708.0, 48.0]), 13.5
NUDO = [([(692.5, 37.5), (695.5, 39.5), (700, 43.5), (704, 48), (704.5, 53)], [4.8, 6.3, 7.1, 6.8, 4.4], 2.2),      # la banda grande
        ([(697, 34.5), (701.5, 33), (704, 36.5), (706, 42)], [3.4, 4.6, 4.2, 2.6], -1.2),
        ([(713, 33.6), (713, 36.5), (711.5, 39.5), (710.6, 43)], [4.0, 6.0, 5.4, 3.0], 0.8),
        ([(712.5, 44.2), (717.5, 42.6), (721.8, 42.3), (722.5, 46)], [2.2, 5.6, 6.2, 4.5], 0.6),
        ([(719, 46.5), (723.5, 49), (722, 54)], [3.0, 4.4, 3.6], -1.4),
        ([(711.6, 46.5), (715.6, 49.5), (717.6, 53.6), (717, 58)], [2.0, 3.9, 4.0, 2.6], 1.0),
        ([(713.5, 58), (718, 59.5), (722, 57.5)], [4.2, 5.4, 3.2], -1.2),
        ([(710.6, 47), (709.2, 53), (707, 59), (704.5, 63)], [2.4, 4.8, 6.2, 5.0], 1.0),
        ([(702, 61.5), (707.5, 63.8), (713, 61.8)], [3.8, 4.3, 3.8], -1.6),
        ([(695.5, 47.5), (696, 53), (697, 58.6), (699.5, 61)], [2.6, 5.2, 6.0, 4.6], 0.4)]


def nudo(det):
    piezas = []
    n = 0
    for cara in (-1, 1):
        for pts, rad, sale in NUDO:
            P = np.array(pts, float)
            d = np.linalg.norm(P - NUDO_C, axis=1)
            y = np.sqrt(np.maximum(NUDO_R ** 2 - d ** 2, 2.0)) * 0.86
            y = y + sale
            y[-1] -= 4.0
            y[0] -= 2.5
            Q = np.stack([P[:, 0], P[:, 1], cara * y], -1)
            rad = np.array(rad) * (1.17 if n % len(NUDO) else 1.0)
            piezas.append(cabo("nudo%d" % n, Q, rad, det, 0.80, lambda C: C - np.array([NUDO_C[0], NUDO_C[1], 0.0]), 500 + n, 0.80, lados=26, seg=9, fino=0.9))
            n += 1
    o = T.superficie("nudo_alma", lambda U, V: q(NUDO_C[0] + 12.5 * np.cos(U * 2 * math.pi) * np.sin(V * math.pi), NUDO_C[1] + 12.5 * np.sin(U * 2 * math.pi) * np.sin(V * math.pi),
                                                 12.0 * np.cos(V * math.pi)), 24, 14, cerrada_u=True, tapas=True)
    T.pintar(o, "#8a6238")
    return piezas + [o]


# ------------------------------------------------------------------ piedras
CONTORNOS = {
    "piedra_1": [(761, 54), (763, 44.5), (769.5, 37), (780, 30), (790, 26.5), (800, 25), (810, 26.4), (818, 31), (823.3, 38), (826, 47), (825, 56), (820, 64), (812, 70.5), (802, 75), (793, 77),
                 (782, 76), (772, 72), (765, 65)],
    "piedra_bolsa": [(389, 48), (391, 39), (397, 31.5), (406, 25.5), (416, 22), (426, 20.8), (436, 22), (446, 25.5), (455, 31.5), (461, 39), (463, 48), (460, 57), (453, 65),
                     (442, 71), (426, 73.5), (410, 71), (398, 65), (391.5, 57)],
    "piedra_2": [(836, 55), (839, 45), (846, 36), (856, 29.5), (866, 26.5), (874, 26.2), (884, 29), (892, 36), (897, 45), (898.6, 53), (896, 62), (890, 69.5), (880, 75.3), (868, 77),
                 (856, 75.6), (846, 70.5), (839, 63)],
    "piedra_3": [(910, 53), (913, 43), (920, 34), (930, 28.2), (941, 26.2), (952, 28), (962, 34), (968, 43), (971, 53), (969, 62), (962, 70), (952, 75.5), (941, 77), (929, 75.6), (919, 70.3),
                 (912.5, 62)],
}
PIEDRA = {  # base, clara, oscura, vetas [(puntos, medio ancho)], color de veta
    "piedra_1": ("#898788", "#a09e9e", "#6b6969", [([(763, 55), (775, 51), (786, 46.5), (799, 42), (811, 39.3), (823, 42)], 0.75), ([(808, 40), (816, 35), (820, 32)], 0.5),
                                                  ([(806, 59), (803, 64), (800, 70)], 0.7), ([(770, 43), (780, 44.5)], 0.45)], "#bfae9b"),
    "piedra_bolsa": ("#868485", "#9d9b9b", "#6b6969", [([(391, 38), (400, 42), (409, 41.5), (418, 37), (428, 34), (434, 30)], 0.7), ([(405, 52), (409, 46), (410, 42)], 0.5), ([(436, 50), (446, 46), (458, 45)], 0.6)], "#c6bcb0"),
    "piedra_2": ("#aca091", "#c3b8a9", "#8a7e70", [([(842, 55), (852, 52), (860, 48), (872, 43)], 0.8), ([(858, 47), (866, 50)], 0.5)], "#d6cbbd"),
    "piedra_3": ("#6c6a68", "#827f7d", "#524f4e", [([(915, 60), (922, 57), (929, 55), (935, 52), (944, 50.5), (955, 53)], 0.65), ([(958, 58), (966, 55), (969, 51)], 0.6), ([(916, 41), (922, 45)], 0.55),
                                                   ([(921, 63), (925, 69)], 0.4)], "#b59f86"),
}
FONDO_PIEDRA = {"piedra_bolsa": 27.0, "piedra_1": 26.5, "piedra_2": 27.0, "piedra_3": 27.0}


def _polar(nombre):
    K = CONTORNOS[nombre]
    P = T.catmull(np.array([[x, 0, y] for x, y in K[-3:] + K + K[:4]], float), 10)[0][:, [0, 2]]
    P = P[30:30 + 10 * len(K)]
    c = np.array([(P[:, 0].min() + P[:, 0].max()) / 2, (P[:, 1].min() + P[:, 1].max()) / 2])
    v = P - c
    a, r = np.arctan2(-v[:, 1], v[:, 0]), np.linalg.norm(v, axis=1)
    o = np.argsort(a)
    a, r = a[o], r[o]
    fino = np.linspace(-math.pi, math.pi, 361)[:-1]                    # sin esquinas: media móvil de unos 16 grados
    rf = np.interp(fino, np.concatenate([a - 2 * math.pi, a, a + 2 * math.pi]), np.tile(r, 3))
    g = np.exp(-(np.arange(-16, 17) / 8.0) ** 2)
    a, r = fino, np.convolve(np.concatenate([rf[-16:], rf, rf[:16]]), g / g.sum(), "valid")
    return c, np.concatenate([a - 2 * math.pi, a, a + 2 * math.pi]), np.tile(r, 3)


def piedra(nombre, det, centro=None, escala=1.0, giro=0.0, nombre_ob=None, tinte=None):
    """La silueta es la de la lámina; el fondo, un canto redondo. centro/escala/giro: para meterla en la bolsa sin deformarla."""
    c, A, R = _polar(nombre)
    base, clara, oscura, vetas, cv = PIEDRA[nombre]
    if tinte:
        base, clara, oscura = PIEDRA[tinte][:3]
    nu, nv = (150, 90) if det >= 1 else (22, 13)
    F = FONDO_PIEDRA[nombre]
    local = {}

    def f(U, V):
        a, t = U * 2 * math.pi, 0.02 + V * (math.pi - 0.04)          # sin cerrar en punto: la tapa lo remata
        r = np.interp(a, A, R)
        p = np.stack([r * np.cos(a) * np.sin(t), -F * np.cos(t), r * np.sin(a) * np.sin(t)], -1)
        k = 0.7 * ruido(p, 0.045, 2, 7) + 0.10 * ruido(p, 0.5, 2, 8)
        p = p * (1 + (k * (0.35 + 0.65 * np.abs(np.cos(t))) / 28))[:, None]
        local["p"] = p
        g = math.radians(giro)
        x, z = p[:, 0] * math.cos(g) - p[:, 2] * math.sin(g), p[:, 0] * math.sin(g) + p[:, 2] * math.cos(g)
        o = (c[0], c[1], 0.0) if centro is None else centro
        return q(o[0] + x * escala, o[1] - z * escala, o[2] + p[:, 1] * escala)
    o = T.superficie(nombre_ob or nombre, f, nu, nv, cerrada_u=True, tapas=True)
    p = local["p"]
    n, g, m = ruido(p, 0.07, 3, 11), ruido(p, 0.9, 2, 12), ruido(p, 0.33, 2, 13)
    col = T.mezclar(T.base_color(p, base), clara, np.clip(0.30 + 0.9 * n + 0.35 * g, 0, 1))
    col = mezcla(col, oscura, 0.25 * T.suave(-n - 0.4 * g, 0.05, 0.7))
    col = mezcla(col, oscura, 0.40 * T.suave(m, 0.42, 0.62))
    col = mezcla(col, cv, 0.35 * T.suave(-m, 0.45, 0.65))
    P2 = np.stack([p[:, 0] + c[0], 0 * p[:, 0], c[1] - p[:, 2]], -1)
    for pts, w in vetas:
        L = T.catmull(np.array([[a, 0, b] for a, b in pts], float), 8)[0]
        L[:, 0] += 0.8 * ruido(L, 0.25, 2, 21)
        L[:, 2] += 0.8 * ruido(L + 50, 0.25, 2, 22)
        d = np.min(np.linalg.norm(P2[:, None, :] - L[None], axis=2), axis=1)
        col = mezcla(col, cv, np.clip(0.42 + 1.1 * m + 0.6 * g, 0.05, 0.85) * np.exp(-(d / (w * 0.75)) ** 2) + 0.10 * np.exp(-(d / (w * 3.5)) ** 2))
    _color(o, col)
    return o


def construir(det=1.0, piel=None):
    """{grupo: [objetos]}. piel: la bolsa de la escultura, para que las puntadas de la malla ligera caigan en el mismo sitio."""
    g = {}
    g["cuerda"] = trenza("lazo", LAZO, 60.0, det, 0.3, 1) + trenza("cuerda_i", IZQ, 69.0, det, 0.10, 31) + trenza("cuerda_d", DER, 72.0, det, 0.05, 61)
    g["atado"] = ataduras(det)
    b = bolsa(det)
    g["cuero"] = b + [virola("cue_virola_i", 325.5, 337.0, 43.6, 14.6, det, 1), virola("cue_virola_d", 515.5, 526.5, 43.2, 14.6, det, 2)]
    g["costura"] = costuras(piel or b[0], det)
    g["nudo"] = nudo(det)
    g["piedra_bolsa"] = [piedra("piedra_bolsa", det, (426, 47.3, 6.0))]
    g["piedras"] = [piedra(n, det) for n in ("piedra_1", "piedra_2", "piedra_3")]
    return g


def materiales():
    k = dict(vetas=0.04, grano=90.0, ao=0.75, ao_distancia=0.035)
    return {"cuerda": T.material("cuerda", rugosidad=0.85, especular=0.12, **k), "cuero": T.material("cuero", rugosidad=0.5, especular=0.35, **k),
            "piedra": T.material("piedra", rugosidad=0.72, especular=0.22, **k)}


if __name__ == "__main__":
    T.abrir("honda")
    T.nueva()
    T.coleccion("honda")
    M = materiales()
    G = construir(1.0)
    for g, obs in G.items():
        for o in obs:
            T.poner(o, M["cuero" if g == "cuero" else "piedra" if g.startswith("piedra") else "cuerda"])
        malas = [o.name for o in obs if T.revisar(o)[2] <= 0]
        print("GRUPO %-13s %d piezas, %d caras %s" % (g, len(obs), sum(len(o.data.polygons) for o in obs), "| volumen negativo: " + ", ".join(malas) if malas else ""))
    T.guardar_parte("honda")
