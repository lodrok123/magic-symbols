# -*- coding: utf-8 -*-
"""Cabeza del guerrero de la tapadera: cráneo, cara, orejas, cuello (cab_piel), ojos, cejas, colmillos y pelo.
Lo que la hace distinta de un goblin cualquiera: cráneo ancho y mandíbula cuadrada casi igual de ancha, muy redonda; cejas
como tacos que cortan en diagonal unos ojos grandes y limpios; orejas enormes casi horizontales, con el borde de arriba
enrollado y lóbulo gordo; rapado marrón y encima una cresta de gajos macizos peinados de delante-abajo a arriba-su izquierda.
  herramientas\\blender\\comun\\ronda.ps1 herramientas\\blender\\guerrero_tapadera\\cabeza.py guerrero_tapadera -Salida cab_r1 -Vistas cara -Borrador
"""
import math
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bulto import F, u, S, EX, EY, _E, T  # noqa: E402

GRIS = os.environ.get("CAB_GRIS") == "1"
SE, CE = math.sin(_E), math.cos(_E)


def B(px, py, y):
    """Como F, pero py leído en la vista de ESPALDA y px ya pasado al frente (px_f = 2393 - px_espalda)."""
    return np.array([(px - EX) / S, y, ((EY - py) / S + y * SE) / CE], np.float32)


def img(p):
    """Puntos -> (px medio lado izquierdo en imagen: 921 - |dx|, py) en la vista de frente."""
    return EX - np.abs(p[:, 0]) * S, EY - (p[:, 2] * CE + p[:, 1] * SE) * S


def zpy(py):
    return (EY - np.asarray(py, np.float64)) / S / CE


def paso(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ contornos 2D (px de la lámina)
class Contorno:
    """Distancia con signo (en px, negativa dentro) a un contorno suavizado, guardada en una rejilla fina."""

    def __init__(self, pts, seg=8, cerrado=True, margen=60, paso_=0.5):
        P = np.array(pts, np.float64)
        if cerrado:
            Q = np.vstack([P[-2:], P, P[:3]])
            C, _ = T.catmull(np.c_[Q, np.zeros(len(Q))], seg)
            C = C[2 * seg:(2 + len(P)) * seg, :2]
            A, Bb = C, np.roll(C, -1, axis=0)
        else:
            C, _ = T.catmull(np.c_[P, np.zeros(len(P))], seg)
            A, Bb = C[:-1, :2], C[1:, :2]
        self.o = np.floor(C[:, :2].min(0)) - margen
        n = np.ceil((C[:, :2].max(0) + margen - self.o) / paso_).astype(int) + 1
        self.n, self.h = n, paso_
        gx, gy = np.meshgrid(self.o[0] + np.arange(n[0]) * paso_, self.o[1] + np.arange(n[1]) * paso_, indexing="ij")
        g = np.stack([gx.ravel(), gy.ravel()], 1)
        d2 = np.full(len(g), 1e18)
        dentro = np.zeros(len(g), bool)
        for a, b in zip(A, Bb):
            ab = b - a
            l2 = ab @ ab
            if l2 < 1e-12:
                continue
            t = np.clip(((g - a) @ ab) / l2, 0, 1)
            e = g - a - t[:, None] * ab
            d2 = np.minimum(d2, (e * e).sum(1))
            if cerrado and a[1] != b[1]:
                cruza = (a[1] > g[:, 1]) != (b[1] > g[:, 1])
                dentro ^= cruza & (g[:, 0] < (b[0] - a[0]) * (g[:, 1] - a[1]) / (b[1] - a[1]) + a[0])
        d = np.sqrt(d2)
        self.g = np.where(dentro, -d, d).reshape(n).astype(np.float32)

    def suave(self, sigma):
        """Copia con el campo desenfocado `sigma` px: sin la arista del eje medio."""
        o = Contorno.__new__(Contorno)
        o.o, o.n, o.h = self.o, self.n, self.h
        r = int(sigma * 3 / self.h)
        k = np.exp(-0.5 * (np.arange(-r, r + 1) * self.h / sigma) ** 2)
        k /= k.sum()
        g = np.pad(self.g, r, mode="edge")
        g = np.apply_along_axis(lambda v: np.convolve(v, k, mode="valid"), 0, g)
        o.g = np.apply_along_axis(lambda v: np.convolve(v, k, mode="valid"), 1, g).astype(np.float32)
        return o

    def __call__(self, px, py):
        x = np.clip((px - self.o[0]) / self.h, 0, self.n[0] - 1.001)
        y = np.clip((py - self.o[1]) / self.h, 0, self.n[1] - 1.001)
        i, j = x.astype(int), y.astype(int)
        fx, fy = x - i, y - j
        g = self.g
        return (g[i, j] * (1 - fx) + g[i + 1, j] * fx) * (1 - fy) + (g[i, j + 1] * (1 - fx) + g[i + 1, j + 1] * fx) * fy


# lado izquierdo de la imagen (px < 921); el otro es su reflejo
C_OJO = Contorno([(850, 216), (850.4, 211), (853.5, 207), (862, 205), (876, 204), (888, 211), (896, 220), (898.5, 227), (897, 230),
                  (892, 233), (884, 235.6), (875, 236.6), (866, 235.4), (858, 231.4), (853, 226), (850.6, 220)])
C_PARPADO = Contorno([(841, 203), (843.5, 210), (846, 219), (849, 225), (853, 229), (858, 231), (861, 220), (861, 208), (852, 203)])
C_CEJA = Contorno([(839.8, 200.5), (842.5, 196), (848, 192.3), (856.5, 191.6), (855.2, 187.9), (861, 187.9), (870, 190.6),
                   (885, 199.4), (899, 207.6), (903.6, 208.8), (906, 212.5), (905.6, 219), (902.4, 222.7), (897, 221.8),
                   (881, 214.4), (866, 208), (852, 204), (844, 202.2)], seg=5)
C_BOCA = Contorno([(878.5, 263.2), (883, 264.7), (889, 266.6), (900, 267.9), (921, 268.6), (930, 268.4)], cerrado=False)
C_CEJA_RAYA = Contorno([(846, 198), (860, 197.5), (880, 206.5), (903, 217)], cerrado=False)
# oreja, dibujada a la izquierda (px = 1842 - px de la lámina derecha)
_o = lambda L: [(1842 - a, b) for a, b in L]
C_OREJA = Contorno(_o([(1019, 189), (1030, 184), (1045, 178), (1070, 170), (1100, 161), (1125, 153), (1144, 148.6), (1155, 148),
                       (1161, 151), (1162, 156), (1157, 161), (1149, 166), (1139, 173), (1128, 182), (1117, 194), (1106, 207),
                       (1096, 216), (1085, 231), (1070, 245), (1055, 253), (1040, 257.6), (1031, 261.4), (1020, 263), (1006, 258.5),
                       (990, 248), (984, 225), (995, 200)]))
C_BOMBEO = C_OREJA.suave(6.0)
C_CUENCO = Contorno(_o([(1034, 240), (1048, 239), (1060, 235), (1071, 227.5), (1080, 215), (1083.5, 203), (1080, 190), (1062, 190),
                        (1035, 208), (1006, 224), (1002, 237), (1022, 238.5)]))
C_FONDO = Contorno(_o([(1035, 237.5), (1046, 233), (1056, 224), (1060, 214), (1057, 205), (1046, 200), (1030, 212), (1008, 226),
                       (1006, 235), (1024, 237.5)]))
C_CUENCO_S, C_FONDO_S = C_CUENCO.suave(3.0), C_FONDO.suave(6.0)
C_ROSA = Contorno(_o([(1049, 206), (1070, 192), (1100, 180), (1122, 172), (1124, 190), (1112, 210), (1098, 226), (1085, 240), (1070, 247),
                      (1063, 238), (1054, 222)]))


# sierra del pelo (px sin reflejar): frente y espalda enseñan el mismo perfil, así que recorta la cresta de delante a atrás
C_SIERRA = Contorno([(846, 150), (845.8, 126), (847.5, 119.5), (851, 115.5), (854, 112), (858, 110.8), (861, 112.8), (864, 112.8), (866, 107), (870, 101),
                     (874, 99), (879, 95.5), (885, 93), (889.3, 93.4), (890.2, 97.5), (893.3, 100.8), (897, 98), (902, 94), (908, 91.3), (914, 88),
                     (921, 85.6), (928, 84.8), (931.8, 87), (931.3, 94), (934, 96.3), (938, 94.4), (946, 92.6), (953, 91.8), (957.8, 94), (957.8, 101),
                     (961, 102), (966, 100.2), (972, 98.5), (976, 100.3), (978.5, 105), (979.5, 111.3), (983, 112.8), (988, 112.3), (993, 116.5),
                     (996.5, 122), (996.8, 128), (996, 150), (996, 185), (846, 185)], seg=5, margen=40, paso_=0.4)


# ------------------------------------------------------------------ cráneo y cara
_ZC, _H, _M = float(zpy(199)), 95.0 / S / CE, 3.0


def _tabla(filas, a_unidad):
    """Perfil medido (py, valor) -> multiplicador suave por z, quitado el redondeo de arriba y abajo."""
    py = np.array([f[0] for f in filas], np.float64)
    v = np.array([f[1] for f in filas], np.float64) * a_unidad
    ze = np.abs((zpy(py) - _ZC) / _H)
    v = v / (1 - ze ** _M) ** (1 / _M)
    z = np.linspace(_ZC - _H * 1.3, _ZC + _H * 1.3, 400)
    w = np.interp(z, zpy(py)[::-1], v[::-1])
    k = np.exp(-0.5 * (np.arange(-24, 25) / 8.0) ** 2)
    w = np.convolve(np.pad(w, 24, mode="edge"), k / k.sum(), mode="valid")
    return z, w


_WX = _tabla([(118, 58), (125, 67), (135, 76), (140, 80.5), (150, 88), (160, 93), (170, 96.3), (180, 98), (190, 98.3), (200, 97.5), (210, 96),
              (220, 94), (230, 91), (240, 88), (250, 86.5), (260, 84.5), (265, 82.5), (270, 79.5), (275, 75.5), (280, 70), (285, 61.5),
              (290, 48)], 1 / S)
_DF = _tabla([(118, .130), (135, .165), (150, .186), (165, .199), (180, .206), (200, .209), (220, .207), (240, .206), (250, .206),
              (260, .204), (270, .194), (280, .168), (287, .135)], 1.0)
_DB = _tabla([(118, .150), (135, .187), (150, .207), (170, .224), (190, .230), (210, .226), (230, .212), (250, .188), (265, .156),
              (280, .108), (287, .076)], 1.0)


def _g_cab(x, y, z):
    ze = (z - _ZC) / _H
    ax = np.abs(x) / np.interp(z, *_WX)
    ay = np.abs(y) / np.where(y < 0, np.interp(z, *_DF), np.interp(z, *_DB))
    n = np.where(y < 0, 2.75, 2.2)
    r = (ax ** n + ay ** n) ** (1 / n)
    return (r ** _M + np.abs(ze) ** _M) ** (1 / _M) - 1


def craneo(p):
    """Distancia (de primer orden) al cráneo liso, sin rasgos."""
    x, y, z = p[:, 0].astype(np.float64), p[:, 1].astype(np.float64), p[:, 2].astype(np.float64)
    e = 0.002
    g = _g_cab(x, y, z)
    gx, gy, gz = _g_cab(x + e, y, z) - g, _g_cab(x, y + e, z) - g, _g_cab(x, y, z + e) - g
    return (g * e / np.maximum(np.sqrt(gx * gx + gy * gy + gz * gz), e * 0.8)).astype(np.float32)


def sup(px, py, alza=0.0, detras=False):
    """Punto de la piel del cráneo que se ve en (px, py), levantado `alza`."""
    f = B if detras else F
    ys = np.linspace(0.30, 0.0, 600) if detras else np.linspace(-0.30, 0.0, 600)
    P = np.array([f(px, py, y) for y in ys], np.float32)
    d = craneo(P) - alza
    i = int(np.argmax(d < 0)) if (d < 0).any() else len(ys) - 1
    return P[i]


def relieve_cara(p):
    """Cuánto sale (+) o se hunde (-) la piel en cada punto de la cara."""
    px, py = img(p)
    cara = 1 - paso(p[:, 1], -0.10, -0.04)
    e = C_OJO(px, py)
    r = -0.017 * (1 - paso(e, -2.6, 1.4))                                       # cuenca del ojo
    r += 0.0026 * np.exp(-((e - 2.8) / 2.6) ** 2)                               # párpado con su canto
    r -= 0.0030 * (1 - paso(C_PARPADO(px, py), -2.5, 0.5)) * (e > 0)
    r += 0.0085 * np.exp(-((px - 873) / 34) ** 2 - ((py - 193 - (px - 873) * 0.25) / 17) ** 2)      # arco de la ceja
    r -= 0.0060 * np.exp(-((px - 921) / 13) ** 2 - ((py - 221) / 9) ** 2)        # entrecejo
    r += 0.0095 * np.exp(-((px - 862) / 21) ** 2 - ((py - 250) / 15) ** 2)       # moflete
    b = C_BOCA(px, py)
    r += 0.0097 * np.exp(-((px - 921) / 40) ** 2 - ((py - 263) / 17) ** 2)         # el morro sale
    r -= 0.0062 * np.exp(-(b / 1.0) ** 2) * (.35 + .65 * paso(px, 878, 892))                                       # raya de la boca
    ybo = 268.6 - np.clip((921 - px) / 44, 0, 1.2) ** 2 * 5.0
    ancho = 1 - paso(np.abs(px - 921), 26, 46)
    r += 0.0012 * np.exp(-((py - ybo + 4.5) / 4.0) ** 2) * ancho                 # labio de arriba
    r += 0.0026 * np.exp(-((py - ybo - 3.8) / 3.6) ** 2) * ancho                 # labio de abajo
    r -= 0.0020 * np.exp(-((py - 276) / 3.8) ** 2 - ((px - 921) / 20) ** 2)    # hoyo bajo el labio
    r += 0.0060 * np.exp(-((py - 283) / 6.5) ** 2 - ((px - 921) / 24) ** 2)      # barbilla
    r -= 0.0018 * np.exp(-((py - 262.4) / 2.4) ** 2 - ((px - 877) / 2.4) ** 2)   # comisura
    r += 0.0034 * np.exp(-((py - 262) / 6) ** 2 - ((px - 868.5) / 4.5) ** 2)
    r += 0.0040 * np.exp(-((py - 272.5) / 3.0) ** 2 - ((px - 889.5) / 7) ** 2)   # el labio abraza el colmillo
    return (r * cara).astype(np.float32)


_NARIZ = {}


def nariz(p):
    if not _NARIZ:
        c = sup(921, 241)
        _NARIZ["c"] = c
    y0 = float(_NARIZ["c"][1])
    q = T.espejo(p)
    bola = T.elipsoide(q, F(921, 241.9, y0 - 0.003), (u(10.6), 0.0225, u(7.2)))
    ala = T.elipsoide(q, F(927.6, 243.0, y0 - 0.001), (u(6.9), 0.0165, u(5.6)))
    pico = T.elipsoide(q, F(921, 246.2, y0 - 0.006), (u(6.4), 0.0175, u(5.4)))
    d = T.union_s(T.union_s(bola, ala, 0.010), pico, 0.008)
    hoyo = T.elipsoide(q, F(929.6, 249.0, y0 - 0.010), (u(4.0), 0.014, u(2.9)), (0, 18, 0))
    return T.resta_s(d, hoyo, 0.009)


def cuello(p):
    d = T.tubo_curva(p, [F(921, 262, 0.0), F(921, 290, 0.004), F(921, 318, 0.008), F(921, 352, 0.012)], [u(36), u(36), u(37.5), u(45)])
    return np.maximum(d, F(0, 347)[2] - p[:, 2])


# ------------------------------------------------------------------ oreja
def _y_oreja(px):
    """Plano medio de la oreja: sale del costado y se va un poco hacia atrás."""
    t = np.clip((835 - px) / 160, 0, 1)
    return 0.030 + 0.034 * t


_ROLLO = [(1000, 214, 19), (1018, 206.5, 17.0), (1040, 193.5, 14.2), (1060, 185.4, 12.4), (1080, 178.0, 11.2), (1100, 170.6, 9.8), (1120, 163.6, 8.6),
          (1140, 157.2, 7.4), (1153, 154.8, 6.6)]


def rollo(q):
    R = [F(a, b, float(_y_oreja(1842 - a)) - 0.010 - 0.0006 * r) for a, b, r in _ROLLO]
    return T.tubo_curva(q, R, [u(r - .9) for _, _, r in _ROLLO], seg=20)


def oreja(p, caras=False):
    """Lado +X (p ya reflejado). Hoja con cuenco en el haz, envés abombado, borde de arriba enrollado y lóbulo."""
    d = np.full(len(p), 0.2, np.float32)
    medio = np.ones(len(p), np.float32)                          # con caras=True: 0 en el haz, 1 en el envés
    px, py = img(p)
    m = (px < 862) & (p[:, 1] > -0.09) & (p[:, 1] < 0.24)
    if not m.any():
        return d
    q, px, py = p[m], px[m], py[m]
    y = q[:, 1]
    e = C_OREJA(px, py) - 1.8 * paso(px, 690, 740)
    ym = _y_oreja(px)
    raiz = paso(px, 770, 840)                                    # 1 junto a la cabeza
    den = np.clip(1.0 - C_BOMBEO(px, py), 0, 40)
    # haz: borde a la altura del plano medio, y dentro dos escalones hacia el fondo
    c1, c2 = C_CUENCO_S(px, py), C_FONDO_S(px, py)
    haz = ym - 0.012 + 0.0009 * np.clip(den, 0, 14)
    haz += 0.013 * (1 - paso(c1, -9.0, 2.0)) - 0.0036 * np.exp(-((c1 - 3.5) / 3.8) ** 2)
    haz += 0.015 * (1 - paso(c2, -13.0, 4.0))
    haz -= 0.030 * paso(px, 798, 828) * (1 - paso(py, 238, 246))        # junto a la cabeza el cuenco se cierra contra el trago
    enves = ym + 0.012 + (0.020 + 0.040 * raiz) * np.sin(np.clip(den / 30, 0, 1) * 1.57) + 0.014 * raiz
    enves = np.maximum(enves, haz + 0.011)
    if caras:
        medio[m] = (y - haz) / (enves - haz)
        return medio
    d1 = np.maximum(haz - y, y - enves) * 0.8
    hoja = T.inter_s(d1, e / S, 0.014)
    # borde de arriba enrollado, algo por delante de la hoja
    dd = T.union_s(hoja, rollo(q), 0.007)
    lob = T.elipsoide(q, F(1023, 247.0, 0.010), (u(18.5), 0.040, u(16.0)), (0, 6, 0))
    borde = T.tubo_curva(q, [F(a, b, float(_y_oreja(1842 - a)) - c) for a, b, c in ((1036, 249, .022), (1052, 245, .022), (1068, 236, .021), (1083, 221.5, .019),
                                                                              (1098, 204, .013), (1112, 190, .004))],
                         [u(8.0), u(7.4), u(6.4), u(4.8), u(3.2), u(1.6)], seg=8)
    dd = T.union_s(T.union_s(dd, borde, 0.020), lob, 0.022)
    trago = T.elipsoide(q, F(1018.5, 227.5, 0.004), (u(7.4), 0.022, u(8.6)), (0, -38, 0))
    dd = T.union_s(dd, T.elipsoide(q, F(1148.5, 155.6, float(_y_oreja(1842 - 1148)) + .004), (u(7.0), .014, u(6.6))), 0.020)     # punta redonda
    d[m] = T.union_s(dd, trago, 0.018).astype(np.float32)
    return d


# ------------------------------------------------------------------ rapado
def rapado(p):
    """0-1: dónde hay pelo rapado (nuca, sienes y bajo la cresta)."""
    px, py = img(p)
    y, z = p[:, 1], p[:, 2]
    r = T.ruido(p, 26, 2, 5)
    borde = np.interp(py, [138, 143, 150, 160, 170, 180, 190, 200, 215, 232, 245], [40, 62, 71, 79.5, 83.5, 86, 88, 90, 91.5, 92, 99])
    dx = EX - px + 1.5 * r
    zf = EY - z * CE * S
    m1 = paso(dx, borde - 9, borde + 6)
    m2 = paso(y + 0.005 * r - np.interp(py, [190, 215, 250], [-.037, -.02, .02]), -0.022, 0.018)
    m = 1 - (1 - m1) * (1 - m2)
    at = paso(y, -.02, .06)                                       # por detrás el verde entra más despacio y sube por los lados
    pe = zf + 42 * paso(dx, 46, 92) * at + 3 * r
    return m * (1 - paso(pe, 203 + 3 * at, 262 + 13 * at))


def grano(p):
    """Pelo corto: rayitas cortas y desordenadas, ~[-1,1]."""
    w = p + 0.004 * np.stack([T.ruido(p, 60, 1, 3), T.ruido(p, 60, 1, 4), T.ruido(p, 60, 1, 6)], 1)
    a = T.ruido(w * np.array([1.0, 1.0, 0.36], np.float32), 290, 2, 8)
    b = T.ruido(w * np.array([0.5, 0.5, 1.0], np.float32), 270, 2, 9)
    k = paso(T.ruido(p, 34, 1, 12), -0.25, 0.25)
    return a * k + b * (1 - k)


def piel(p):
    q = T.espejo(p)
    c = craneo(p)
    cerca = (np.abs(c) < 0.05)
    if cerca.any():
        pc = p[cerca]
        c[cerca] -= relieve_cara(pc)
        fino = cerca.copy()
        fino[cerca] = np.abs(c[cerca]) < 0.012
        if fino.any():
            c[fino] -= (0.00045 * grano(p[fino]) * rapado(p[fino])).astype(np.float32)
    d = T.union_s(c, cuello(p), 0.016)
    d = T.union_s(d, nariz(p), 0.012)
    return T.union_s(d, oreja(q), 0.008)


# ------------------------------------------------------------------ ojos, cejas y colmillos
def ojos(p):
    px, py = img(p)
    e = C_OJO(px, py)
    b = 0.0135 * np.sqrt(np.clip(1 - ((px - 874) / 27) ** 2 - ((py - 218) / 23) ** 2, 0, 1)) - 0.0105
    d = np.maximum(craneo(p) - b.astype(np.float32), (e - 1.4) / S)
    d = np.maximum(d, -(craneo(p) + 0.035))
    return np.maximum(d, p[:, 1] + 0.03).astype(np.float32)


def cejas(p):
    px, py = img(p)
    e = C_CEJA(px, py)
    t = np.clip((px - 840) / 66, 0, 1)
    alto = 0.027 + 0.007 * paso(t, 0.1, 0.8)
    r = craneo(p)
    lomo = alto * (np.clip(1 - np.clip(1 + e / 8.5, 0, 1) ** 2.4, 0, 1)) ** 0.5
    d = T.inter_s(r - lomo, e / S, 0.004)
    # surcos a lo largo y la mecha de fuera montada
    lar = np.abs(C_CEJA_RAYA(px, py))
    s = (py - (197 + np.clip(px - 858, 0, 60) * 0.46))
    d = d + 0.0013 * np.exp(-((lar - 0.0) / 1.0) ** 2) * paso(t, 0.02, 0.2) * (1 - paso(t, 0.80, 0.98))
    d = d + 0.0009 * np.exp(-((s + 5.0) / 0.9) ** 2) * paso(t, 0.25, 0.4) * (1 - paso(t, 0.7, 0.95))
    d = d + 0.0030 * np.exp(-((px - 856.5 - (py - 191) * 0.85) / 1.3) ** 2) * (1 - paso(py, 194, 202))
    d = np.maximum(d, -(r + 0.012))
    return np.maximum(d, p[:, 1] + 0.03).astype(np.float32)


_COL = {}


def colmillos(p):
    if not _COL:
        P = [sup(1842 - 890.0, 265.4, 0.009), sup(1842 - 888.7, 262.0, 0.014), sup(1842 - 887.1, 257.8, 0.018), sup(1842 - 885.7, 253.6, 0.019)]
        _COL["p"] = P
    return T.tubo_curva(T.espejo(p), _COL["p"], [u(5.4), u(4.6), u(2.7), u(.25)], seg=8)


# ------------------------------------------------------------------ pelo
def normal(P):
    """Normal del cráneo en cada punto."""
    P = np.asarray(P, np.float32)
    e = 0.004
    g = np.stack([craneo(P + e * v) - craneo(P - e * v) for v in np.eye(3, dtype=np.float32)], 1)
    return g / np.maximum(np.linalg.norm(g, axis=1), 1e-6)[:, None]


def posar(P, alza):
    """Lleva un punto cualquiera a `alza` de la piel del cráneo por el camino más corto."""
    P = np.asarray(P, np.float32).reshape(1, 3)
    for _ in range(12):
        P = P - (craneo(P) - alza)[:, None] * normal(P)
    return P[0]


def _camino(filas, detras):
    """(px, py, y) = punto suelto · (px, py, None, alza) = piel que se ve en ese píxel · (px, py, y, alza) = posado en el cráneo."""
    f3 = B if detras else F
    out = []
    for f in filas:
        if f[2] is None:
            out.append(sup(f[0], f[1], f[3], detras))
        else:
            out.append(f3(*f) if len(f) == 3 else posar(f3(*f[:3]), f[3]))
    return np.array(out, np.float64)


# Un solo sistema: hojas abombadas con pico en la raíz y en la punta, montadas como tejas (el canto de su izquierda, levantado).
# (camino raíz -> punta, medio ancho en px, medio grosor, dónde está la panza 0-1, giro en grados)
_DELANTE = [        # nacen pegados a la frente, suben hacia su izquierda y se despegan: cada uno acaba en una punta suelta a su altura
    ([(859.5, 140, None, .000), (856, 126, None, .003), (855.5, 116.5, -.080, .006), (858, 113.5, -.030), (863.5, 114, .005)], 11.5, .017, .30, 6),
    ([(877, 146, None, .000), (876, 131, None, .005), (876.5, 115, -.138), (880.5, 104, -.108), (885, 98, -.086), (891, 92.5, -.060)], 14.5, .025, .36, 14),
    ([(897, 149, None, .000), (898.5, 131, None, .005), (903.5, 115, -.142), (910.5, 105, -.088), (920, 97, -.032), (932, 87, .034)], 16.0, .030, .38, 16),
    ([(921, 152, None, .000), (925.5, 133, None, .006), (932, 116, -.140), (941, 105, -.104), (949, 98.5, -.078), (958.5, 93, -.050)], 19.0, .030, .36, 16),
    ([(954, 146.8, None, .000), (957.5, 131, None, .004), (963, 116, -.105), (968, 110, -.055), (972.5, 105.5, -.010), (978, 99.5, .042)], 15.5, .025, .36, 14),
    ([(981, 139.5, None, .000), (984, 126, None, .003), (986, 117, -.080, .005), (988, 114.5, -.030), (991.5, 117, .020), (996, 125, .058)], 11.5, .017, .34, 0),
    ([(933.5, 148, None, .000), (940, 133, None, .004), (949, 117, -.105, .004)], 9.5, .018, .36, 10),      # los dos finos que cierran los huecos
    ([(966.5, 143, None, .000), (972, 129, None, .003), (977, 117, -.085, .002)], 9.5, .015, .36, 8),
]
_MEDIO = [          # salen de debajo de los de delante, corren hacia atrás y se despegan al final, cada uno a distinta distancia
    # (el segundo pasa por px 900: en px 890 C_SIERRA tiene una muesca y lo partiría en dos)
    ([(870, 117, -.085), (873, 110.5, -.025), (876, 106.5, .035), (881.5, 102.5, .100)], 15.0, .020, .42, 10),
    ([(893, 110, -.080), (899, 103, -.015), (902, 101, .055), (903, 100.5, .115), (904.5, 101.5, .185)], 15.0, .021, .45, 12),
    ([(907, 110, -.075), (913, 104, -.005), (920, 99.5, .070), (930, 89, .138)], 17.0, .023, .42, 14),
    ([(937, 110, -.080), (942, 103.5, -.015), (947, 100.5, .035), (956, 93, .084)], 17.0, .022, .42, 14),
    ([(959, 115, -.050), (962, 109.5, .020), (966, 105.5, .075), (971.5, 104.5, .130), (977.5, 104.5, .186)], 14.5, .020, .45, 10),
]
_DETRAS = [         # largos: nacen bajo los del medio, bajan por detrás y el pico se abre, despegado del rapado
    ([(868, 113, .05, -.008), (862, 116, .10, .0), (857.5, 124.5, .140, .003), (858.5, 139, None, .006)], 12.0, .017, .60, 0),
    ([(874, 122, -.02), (878.5, 118, .045), (879, 120.5, .120), (877.5, 128, None, .006), (877, 143.5, None, .012)], 14.5, .022, .64, 10),
    ([(900, 121, -.01), (907.5, 116, .055), (905.5, 119, .125), (900.5, 130, None, .007), (895.5, 145.5, None, .019)], 17.0, .026, .64, 12),
    ([(934, 117, -.01), (942.5, 111.5, .055), (938, 116, .125), (927, 131, None, .008), (916.5, 150, None, .024)], 20.0, .027, .64, 12),
    ([(960, 118, -.01), (966.5, 115, .06), (964, 122, .118), (959.5, 130.5, None, .006), (952, 141.5, None, .010)], 16.0, .022, .64, 10),
    ([(976, 113, .05, -.008), (981, 116, .10, .0), (981, 123, .135, .003), (975, 130, None, .006)], 12.0, .017, .60, 0),
]


def _lado(sg):
    """Costado: hojas cortas tumbadas hacia atrás; cada punta asoma por el borde, algo despegada, más atrás que la anterior."""
    X = lambda *q: [(EX + sg * a, b, y, z) for a, b, y, z in q]
    return [(X((60, 118, -.105, -.008), (66, 120, -.050, .000), (69, 122.5, .015, .003), (72, 128, .060, .005), (71.5, 136, .095, .004)), 11.0, .015, .46, sg * -16),
            (X((58, 114, -.010, -.009), (63, 116, .045, .000), (65, 120, .088, .004), (64, 127, .120, .005), (60.5, 137, .147, .004)), 11.0, .015, .46, sg * -16)]


_COSTADO = _lado(-1) + _lado(1)
_GAJOS = []


def _hoja(t, panza):
    """Medio ancho relativo a lo largo: gota con pico en la raíz, panza y punta afilada."""
    r = np.clip(t / panza, 0, 1)
    q = np.clip((t - panza) / (1 - panza), 0, 1)
    if panza > .5:                      # la gota está en la punta (los que cuelgan)
        return np.where(t < panza, .3 + .7 * np.sin(r * 1.571) ** .9, (1 - q ** 1.9) ** .50)
    return np.where(t < panza, np.sin(r * 1.571) ** (.48 if panza < .4 else .60), (1 - q ** 1.9) ** .66)


def gajos():
    if not _GAJOS:
        for lista, det in ((_DELANTE, 0), (_MEDIO, 0), (_DETRAS, 1), (_COSTADO, 0)):
            for filas, w, h, panza, giro in lista:
                P = np.array([posar(F(*f[:3]), f[3]) if len(f) == 4 and f[2] is not None else _camino([f], det)[0] for f in filas])
                C, _ = T.catmull(P, 10)
                largo = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
                t = largo / largo[-1]
                per = np.maximum(_hoja(t, panza), .03)
                up = normal(C)
                tg = np.gradient(C, axis=0)
                tg /= np.linalg.norm(tg, axis=1)[:, None]
                lat = np.cross(tg, up)
                lat /= np.linalg.norm(lat, axis=1)[:, None]
                up = np.cross(lat, tg)
                g = math.radians(giro) * np.where(lat[:, :1] > 0, -1, 1)            # levanta el canto de +X
                up = up * np.cos(g) + lat * np.sin(g)
                _GAJOS.append(dict(C=C.astype(np.float32), t=t, w=u(w) * per, h=h * np.maximum(per, .03) ** .8 * (.5 + .5 * paso(1 - t if panza > .5 else t, 0, .45)), up=up.astype(np.float32),
                                   lo=C.min(0) - u(w) - .03, hi=C.max(0) + u(w) + .03, id=len(_GAJOS), cuelga=panza > .5, largo=w > 12))
    return _GAJOS


def _un_gajo(p, g):
    """(distancia, t a lo largo, s a lo ancho -1..1)."""
    C, W, H = g["C"], g["w"], g["h"]
    n = len(p)
    d, tt, ss = np.full(n, 1e9, np.float32), np.zeros(n, np.float32), np.zeros(n, np.float32)
    for i in range(len(C) - 1):
        a, ba = C[i], C[i + 1] - C[i]
        l2 = float(ba @ ba)
        k = np.clip(((p - a) @ ba) / l2, 0, 1)
        q = p - a - ba * k[:, None]
        t = ba / math.sqrt(l2)
        up = g["up"][i] * (1 - k[:, None]) + g["up"][i + 1] * k[:, None]      # marco continuo: los surcos no salen a escalones
        up = up - t * (up @ t)[:, None]
        up = up / np.linalg.norm(up, axis=1)[:, None]
        lat = np.cross(t, up)
        w = W[i] + (W[i + 1] - W[i]) * k
        h = H[i] + (H[i + 1] - H[i]) * k
        qs, qu, qt = (q * lat).sum(1), (q * up).sum(1), q @ t
        c = np.minimum(w, h)
        k0 = np.sqrt((qs / w) ** 2 + (qt / c) ** 2 + (qu / h) ** 2)
        k1 = np.sqrt((qs / w ** 2) ** 2 + (qt / c ** 2) ** 2 + (qu / h ** 2) ** 2)
        di = np.where(k1 > 1e-9, k0 * (k0 - 1) / np.maximum(k1, 1e-9), -np.minimum(w, h))
        m = di < d
        d = np.where(m, di, d)
        tt = np.where(m, g["t"][i] + (g["t"][i + 1] - g["t"][i]) * k, tt)
        ss = np.where(m, qs / w, ss)
    return d, tt, ss


def _surco(s, t, i):
    """0-1 en el fondo de los surcos finos de un gajo."""
    r = np.random.RandomState(40 + i)
    v = np.zeros(len(s), np.float32)
    for c, prof in zip((-.62, -.25, .12, .5), (.6, .8, 1.0, .7)):
        c = c + r.uniform(-.1, .1)
        a, b = r.uniform(-.05, .15), r.uniform(.8, 1.05)
        x = s - c - .10 * np.sin(t * 3 + r.uniform(0, 6))
        v = np.maximum(v, prof * np.exp(-(x / .055) ** 2) * paso(t, a, a + .25) * (1 - paso(t, b - .2, b + .1)))
    return v


def casquete(p):
    """Relleno bajo los gajos: la coronilla nunca enseña hueco."""
    lim = zpy(np.interp(p[:, 1], [-.15, -.05, .05, .15], [134, 124, 124, 130]))
    return T.inter_s(craneo(p) - 0.001 - 0.015 * paso(p[:, 2], lim, lim + .05), lim - p[:, 2], 0.006)


def pelo(p, datos=False):
    d = casquete(p)
    quien, tt, ss = np.full(len(p), -1), np.zeros(len(p), np.float32), np.zeros(len(p), np.float32)
    d2 = np.full(len(p), 1e9, np.float32)
    for g in gajos():
        m = ((p > g["lo"]) & (p < g["hi"])).all(1)
        if not m.any():
            continue
        di, t, s = _un_gajo(p[m], g)
        di = di + (0.0015 if g["largo"] else 0.0006) * _surco(s, t, g["id"])
        ant = d[m]
        if datos:
            d2[m] = np.minimum(d2[m], np.maximum(ant, di))
        gana = di < ant
        idx = np.nonzero(m)[0][gana]
        quien[idx], tt[idx], ss[idx] = g["id"], t[gana], s[gana]
        d[m] = T.union_s(ant, di.astype(np.float32), 0.0025)
    px, py = EX + p[:, 0] * S, EY - p[:, 2] * CE * S
    d = T.inter_s(d, (C_SIERRA(px, py) / S).astype(np.float32), 0.007)
    if datos:
        return d, quien, tt, ss, d2
    # por dentro no hace falta seguir el cráneo: se queda metido 1 cm en la piel
    return np.maximum(d, -(craneo(p) + 0.012))


# ------------------------------------------------------------------ color
PAL = dict(piel="#d0d282", piel_luz="#d8dfa1", piel_sombra="#b3ac58", rubor="#e2bd78", nariz="#cba674", boca="#6f5a22", rapado="#c8a679",
           rosa="#de9477", rosa_hondo="#c4614a", rosa_claro="#eea284", parpado="#8a4a28", pelo="#7d4732", pelo_luz="#925a43", pelo_hondo="#4a2116",
           ceja="#733d22", ceja_honda="#4a2212", blanco="#f2efec", iris="#93471f", iris_borde="#3a1610", pupila="#120a06", diente="#f6f2ea")


def col(n):
    return T.hex_rgb(PAL[n])


def mez(c, color, f):
    """Como T.mezclar, pero color puede ser uno por punto."""
    f = np.asarray(f, np.float64)[:, None]
    return c * (1 - f) + np.asarray(color) * f


def c_piel(co, no):
    px, py = img(co)
    c = T.base_color(co, col("piel"))
    frente = 1 - paso(co[:, 1], -0.10, -0.02)
    r = lambda cx, cy, a, b: np.exp(-((px - cx) / a) ** 2 - ((py - cy) / b) ** 2) * frente
    c = mez(c, col("piel_luz"), 0.75 * r(921, 172, 55, 26) + 0.4 * r(895, 245, 22, 12) + .4 * r(921, 284, 20, 6))
    en_cab = np.abs(co[:, 0]) * S < 99
    c = mez(c, col("piel_sombra"), 0.22 * paso(py, 262, 294) * (1 - r(921, 284, 26, 8)) * en_cab)
    c = mez(c, T.hex_rgb("#cbbd64"), .70 * paso(EY - co[:, 2] * CE * S, 222, 268) * paso(co[:, 1], .02, .10)
            * paso(oreja(T.espejo(co)) - craneo(co), 0.0, .010) * (1 - paso(craneo(co), .003, .025)))      # nuca, más cálida
    c = mez(c, col("rubor"), 0.75 * r(853, 241, 13, 11))
    c = mez(c, col("piel_sombra"), 0.50 * r(921, 275.3, 19, 3.8) + .55 * r(903, 224.5, 9, 3) + .35 * r(921, 261, 5, 2.5))
    c = mez(c, col("nariz"), (1 - paso(nariz(co), 0.0005, 0.006)) * (1 - 0.35 * paso(py, 243, 251)))
    c = mez(c, T.hex_rgb("#f3dcae"), .85 * r(921, 239.6, 5.0, 2.4))              # brillo de la nariz
    c = mez(c, col("boca"), .6 * r(912.3, 248.6, 3.4, 1.7))
    c = mez(c, col("boca"), (np.exp(-(C_BOCA(px, py) / 1.1) ** 2) * (.55 + .35 * paso(px, 880, 890)) + 0.2 * r(876, 262, 3.5, 2.8)) * frente)
    pa = (1 - paso(C_PARPADO(px, py), -1.6, 1.1)) * frente
    c = mez(c, col("parpado"), pa)
    hu = (1 - paso(C_OJO(px, py), -0.2, 0.9)) * frente
    fuera = np.clip(paso(px, 866, 852) + paso(py, 214, 208), 0, 1)
    c = mez(c, col("piel_sombra") * .8, hu)
    c = mez(c, col("parpado") * 0.55, hu * fuera)
    # oreja
    q = T.espejo(co)
    o = (1 - paso(oreja(q), .002, .007)) * (1 - paso(px, 826, 839))
    sr = np.interp(px, [1842 - a for a in (1145, 1120, 1100, 1080, 1060, 1040, 1025)], [163, 171, 180, 188, 197, 208, 218])
    haz = o * (1 - paso(oreja(q, True), .30, .85)) * paso(rollo(q), 0.0004, 0.0045) * paso(py - sr, -8, -3)
    pr = 1842 - px
    a0, a1 = 1030 + .55 * (py - 212), 1064 + 1.1 * (py - 205)                 # del verde al rosa, muy poco a poco
    ros = np.clip((pr - a0) / np.maximum(a1 - a0, 14), 0, 1) * (1 - paso(pr, 1112, 1143))
    c = mez(c, T.hex_rgb("#a3843f"), .8 * haz * paso(pr, 1108, 1130) * (1 - paso(pr, 1132, 1143)))
    c = mez(c, T.hex_rgb("#d3a36a"), .85 * haz * paso(ros, .0, .5))
    c = mez(c, col("rosa"), .95 * haz * paso(ros, .15, .95))
    c1, c2 = C_CUENCO(px, py), C_FONDO(px, py)
    c = mez(c, col("piel_sombra"), .75 * (1 - paso(c2, -5, 3)) * haz * (1 - ros))
    pli = np.exp(-((c1 + 2.5) / 3.2) ** 2)
    c = mez(c, col("rosa_hondo") * .9, .38 * haz * np.clip(pli, 0, 1) * paso(ros, .1, .6))
    c = mez(c, col("piel_sombra") * .75, .30 * haz * np.clip(pli, 0, 1) * (1 - paso(ros, .1, .6)))
    luz = np.exp(-((c1 - 3.5) / 3.0) ** 2)
    c = mez(c, mez(T.base_color(co, T.hex_rgb("#dcd890")), T.hex_rgb("#f2ad8c"), ros), .45 * haz * np.clip(luz, 0, 1) * paso(py, 192, 210))
    som = np.exp(-(np.clip(py - sr - 1, 0, 99) / 9.0) ** 2) * haz
    c = mez(c, mez(T.base_color(co, T.hex_rgb("#7d6a30")), T.hex_rgb("#a33f2b"), paso(ros, .05, .6)), .62 * som)
    c = mez(c, col("piel_sombra") * .72, (1 - paso(np.hypot(px - (1842 - 1027), (py - 232) * 1.2), 1, 8)) * haz * .55)
    # rapado
    m = rapado(co) * paso(oreja(q) - craneo(co), 0.000, 0.006) * paso(cuello(co), 0.0, 0.012)
    g = grano(co)
    c = mez(c, col("rapado") * (1 + 0.05 * g[:, None]), m)
    return c


def c_ojos(co, no):
    px, py = img(co)
    c = T.base_color(co, col("blanco"))
    e = C_OJO(px, py)
    c = c * (1 - 0.12 * np.exp(-((e + 0.5) / 2.0) ** 2))[:, None]
    ceja = C_CEJA(px, py)
    c = c * (1 - 0.30 * np.exp(-(np.clip(ceja, 0, 99) / 3.2) ** 2))[:, None]
    d = np.hypot(px - 880.6, py - 220.6)
    ir = mez(T.base_color(co, col("iris")), col("iris_borde"), np.clip(paso(d, 10.2, 13.0) + .85 * paso(py, 227, 213), 0, 1))
    ir = mez(ir, T.hex_rgb("#a9561f"), .8 * np.exp(-((px - 877) / 7) ** 2 - ((py - 229.5) / 3) ** 2))
    c = mez(c, ir, 1 - paso(d, 12.7, 13.9))
    c = mez(c, col("pupila"), 1 - paso(np.hypot(px - 881, py - 219.6), 6.4, 7.5))
    c = mez(c, T.hex_rgb("#c9beb4"), .75 * (1 - paso(np.hypot((px - 875.2) / 1.0, (py - 217.8) / 1.5), 0.5, 1.6)))
    return c


def c_cejas(co, no):
    px, py = img(co)
    c = T.base_color(co, col("ceja"))
    e = C_CEJA(px, py)
    c = mez(c, col("ceja_honda"), .75 * paso(py - np.interp(px, [840, 858, 906], [197, 200, 220]), 0, 6))
    c = mez(c, T.hex_rgb("#9a5f45"), .6 * np.exp(-((py - np.interp(px, [855, 870, 903], [190, 193, 211])) / 2.0) ** 2) * (px > 855))
    h = T.ruido(np.stack([(px + (py * .5)) * .02, (py - .46 * px) * .55, 0 * px], 1).astype(np.float32), 1.0, 2, 3)
    return c * (1 + 0.07 * h)[:, None]


def c_dientes(co, no):
    px, py = img(co)
    return mez(T.base_color(co, col("diente")), T.hex_rgb("#c9b9a8"), .55 * paso(py, 265.5, 271))


def c_pelo(co, no):
    d, quien, t, s, d2 = pelo(co, True)
    c = T.base_color(co, col("pelo"))
    cu = np.array([g["cuelga"] for g in gajos()] + [False])[quien]
    c = mez(c, col("pelo_luz"), .60 * np.exp(-((np.where(cu, 1 - t, t) - .42) / .26) ** 2) * np.exp(-(s / .6) ** 2))
    c = mez(c, col("pelo_hondo"), .75 * (1 - paso(np.where(cu, 1 - t, t), 0.0, .20)) * (quien >= 0))
    su = np.zeros(len(co), np.float32)
    for i in range(len(gajos())):
        m = quien == i
        if m.any():
            su[m] = _surco(s[m], t[m], i) * (1.0 if gajos()[i]["largo"] else 0.3)
    c = mez(c, col("pelo_hondo"), .30 * su)
    c = mez(c, col("pelo_hondo"), .85 * (1 - paso(np.abs(d2), 0.0, 0.0055)))
    c = mez(c, col("pelo_hondo"), .45 * (quien < 0))
    h = T.ruido(np.stack([t * 2.2, s * 5.0, quien * 7.3], 1).astype(np.float32), 1.0, 3, 2)
    return c * (1 + 0.07 * h)[:, None]


# ------------------------------------------------------------------ montaje
def alisar(ob):
    """Quita los dientes de la rejilla en el canto del ojo y el grano de cuello y orejas sin mover el contorno (Taubin: encoge y devuelve)."""
    me = ob.data
    P = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", P)
    P = P.reshape(-1, 3)
    px, py = img(P)
    m = np.nonzero(((P[:, 1] < -.08) & (np.abs(C_OJO(px, py)) < 5.5)) | ((ob.name == "cab_piel") & ((px < 819) | (P[:, 2] < zpy(292)))))[0]
    E = np.empty(len(me.edges) * 2, np.int32)
    me.edges.foreach_get("vertices", E)
    E = E.reshape(-1, 2)
    grado = np.bincount(E.ravel(), minlength=len(P))
    for _ in range(45):
        for k in (.55, -.57):
            media = np.stack([np.bincount(E[:, 0], P[E[:, 1], j], len(P)) + np.bincount(E[:, 1], P[E[:, 0], j], len(P)) for j in range(3)], 1)
            P[m] += k * (media[m] / np.maximum(grado[m], 1)[:, None] - P[m])
    me.vertices.foreach_set("co", P.astype(np.float32).ravel())
    me.update()


def construir():
    T.coleccion("cabeza")
    mat = T.material("cab_piel_mat", rugosidad=0.62, especular=0.22, vetas=0.0, ao=0.45, ao_distancia=0.07, pelo_fino=0, grano=16)
    piezas = (("cab_piel", piel, (-.62, -.29, .98), (.62, .29, 1.70), .0018, c_piel), ("cab_cejas", cejas, (-.22, -.30, 1.33), (.22, -.02, 1.52), .0017, c_cejas),
              ("cab_colmillos", colmillos, (-.13, -.28, 1.22), (.13, -.10, 1.33), .0013, c_dientes),
              ("cab_pelo", pelo, (-.24, -.27, 1.50), (.24, .27, 1.74), .0021, c_pelo), ("cab_ojos", ojos, (-.20, -.27, 1.28), (.20, -.02, 1.46), .0010, c_ojos))
    gris = T.material("cab_gris", "#b9b4a8", rugosidad=.8, vetas=0, ao=.5, ao_distancia=.07) if GRIS else None
    for n, f, a, b, v, c in piezas:
        ob = T.malla_sdf(n, f, a, b, voxel=v)
        if n in ("cab_piel", "cab_ojos"):
            alisar(ob)
        T.pintar(ob, c)
        T.poner(ob, gris or (T.material("Ojos", rugosidad=.35, especular=.12, vetas=0, ao=0, emision=.08, pelo_fino=0) if n == "cab_ojos" else mat))


if __name__ == "__main__":
    T.abrir("guerrero_tapadera")
    T.nueva()
    with T.cronometro("cabeza"):
        construir()
    T.guardar_parte("cabeza")
