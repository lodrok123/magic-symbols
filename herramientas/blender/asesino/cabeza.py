# -*- coding: utf-8 -*-
"""Cabeza del asesino: cráneo, cara, cuello, orejas, ojos, dientes, cejas y perilla.

  lanzar.ps1 herramientas\\blender\\asesino\\cabeza.py -Argumentos "<etapas>"
Etapas: cara orejas ojos pelo (esculpen y guardan en partes/tmp/cabeza), montar (junta y guarda partes/cabeza.blend),
ver:<vista,...> (capturas), todo. Opciones: q2 (borrador), m16 (muestras).

Se esculpe en «píxeles de la lámina»: x = desde el centro (izquierda del personaje = +), y = px de la vista de lado,
Z = 860 - py. Así cada medida del dibujo se escribe tal cual. d_px * K = distancia real.
"""
import os
import sys
import math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import taller as T  # noqa: E402

K = T.K
TMP = os.path.join(T.PARTES, "tmp", "cabeza")
T.VISTAS["zcara"] = (246, 150, 356, 310)
T.VISTAS["z_lado"] = (560, 150, 700, 300)
T.VISTAS["zojo_lado"] = (610, 175, 672, 225)
T.VISTAS["zojo"] = (292, 175, 342, 225)
T.VISTAS["zboca_lado"] = (605, 210, 672, 264)
T.VISTAS["zboca"] = (252, 205, 350, 262)
T.VISTAS["zoreja"] = (130, 165, 240, 240)
T.VISTAS["zoreja_lado"] = (688, 165, 812, 240)


# ------------------------------------------------------------------ coordenadas
def a_px(p):
    q = np.empty_like(p)
    q[:, 0], q[:, 1], q[:, 2] = p[:, 0] / K, p[:, 1] / K + 712, p[:, 2] / K
    return q


def a_mundo(q):
    q = np.atleast_2d(np.asarray(q, np.float64))
    return np.stack([q[:, 0] * K, (q[:, 1] - 712) * K, q[:, 2] * K], axis=1)


def P(x, y, py):
    return (x, y, 860.0 - py)


def suave(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def gauss(q, c, r):
    """Mancha elíptica suave en px: 1 en c, cae con radios r."""
    e = (q - np.array(P(*c), np.float32)) / np.asarray(r, np.float32)
    return np.exp(-(e * e).sum(axis=1))


# ------------------------------------------------------------------ cuerpo de la cabeza por secciones
YC = 690.0
# py: [(x, y) de delante a detrás]
FILAS = {
    150: [(0, 634), (12, 636), (26, 644), (37, 656), (44, 670), (48, 690), (44, 716), (28, 732), (0, 739)],
    165: [(0, 625), (12, 627), (25, 634), (36, 648), (44, 666), (48, 690), (45, 716), (30, 738), (0, 746)],
    178: [(0, 618), (12, 621), (25, 629), (36, 645), (43, 664), (48, 690), (45, 716), (30, 740), (0, 750)],
    189: [(0, 615), (11, 618), (24, 628), (35, 645), (42, 663), (47, 690), (45, 716), (30, 740), (0, 750)],
    198: [(0, 617), (9, 622), (17, 632), (26, 637), (36, 648), (43, 664), (47, 690), (44, 716), (30, 738), (0, 748)],
    207: [(0, 617), (9, 622), (17, 630), (27, 636), (37, 648), (45, 664), (48, 690), (44, 716), (30, 736), (0, 746)],
    215: [(0, 616), (9, 620), (19, 630), (30, 641), (40, 653), (46, 667), (48, 690), (44, 716), (30, 734), (0, 744)],
    225: [(0, 612.5), (8, 616), (20, 632), (33, 650), (41, 664), (45, 690), (42, 716), (28, 734), (0, 744)],
    238: [(0, 612.5), (8, 616.5), (20, 634), (31, 650), (38, 665), (41, 690), (38, 716), (26, 732), (0, 742)],
    250: [(0, 619), (8, 622), (17, 634), (26, 648), (33, 665), (37, 690), (36, 716), (25, 732), (0, 740)],
    260: [(0, 623), (7, 625), (14, 634), (21, 647), (27, 662), (31, 690), (32, 716), (24, 732), (0, 740)],
    268: [(0, 624), (6, 626), (11, 633), (16, 643), (21, 656), (25, 690), (28, 716), (22, 732), (0, 740)],
    276: [(0, 625), (5, 627), (9, 633), (13, 642), (17, 654), (22, 690), (26, 716), (22, 732), (0, 740)],
    290: [(0, 628), (4, 630), (8, 635), (11, 643), (15, 654), (20, 690), (24, 716), (20, 732), (0, 740)],
}
_NT, _Z0, _Z1, _DZ = 241, 860 - 300, 860 - 140, 0.5


def _borra(a, sigma, eje, reflejo):
    n = int(sigma * 3) + 1
    g = np.exp(-0.5 * (np.arange(-n, n + 1) / sigma) ** 2)
    g /= g.sum()
    pad = [(0, 0), (0, 0)]
    pad[eje] = (n, n)
    b = np.pad(a, pad, mode="reflect" if reflejo else "edge")
    return np.apply_along_axis(lambda v: np.convolve(v, g, mode="valid"), eje, b)


def _loft():
    th = np.linspace(0, math.pi, _NT)
    pys = sorted(FILAS)
    filas = []
    for py in pys:
        pts, _ = T.catmull([(x, y) for x, y in FILAS[py]], 8)
        a = np.arctan2(np.abs(pts[:, 0]), -(pts[:, 1] - YC))
        r = np.hypot(pts[:, 0], pts[:, 1] - YC)
        o = np.argsort(a)
        filas.append(np.interp(th, a[o], r[o]))
    filas = np.array(filas)  # (filas, th)
    zs = np.arange(_Z0, _Z1 + 0.01, _DZ)
    zf = 860 - np.array(pys, float)
    # Catmull por columnas: pendiente en cada fila y Hermite
    o = np.argsort(zf)
    zf, filas = zf[o], filas[o]
    m = np.gradient(filas, zf, axis=0)
    i = np.clip(np.searchsorted(zf, zs) - 1, 0, len(zf) - 2)
    h = (zf[i + 1] - zf[i])[:, None]
    t = np.clip((zs - zf[i]) / (zf[i + 1] - zf[i]), 0, 1)[:, None]
    r = ((2 * t ** 3 - 3 * t ** 2 + 1) * filas[i] + (t ** 3 - 2 * t ** 2 + t) * h * m[i]
         + (-2 * t ** 3 + 3 * t ** 2) * filas[i + 1] + (t ** 3 - t ** 2) * h * m[i + 1])
    r = _borra(_borra(r, 3.0, 0, False), 4.0, 1, True)
    rz = np.gradient(r, _DZ, axis=0)
    rt = np.gradient(r, th[1], axis=1) / r
    n = 1.0 / np.sqrt(1 + rz ** 2 + rt ** 2)
    return r.astype(np.float32), _borra(_borra(n, 6, 0, False), 4, 1, True).astype(np.float32)


_R, _N = _loft()


def loft(q):
    ax, y = np.abs(q[:, 0]), q[:, 1] - YC
    rho = np.sqrt(ax * ax + y * y)
    u = np.arctan2(ax, -y) * ((_NT - 1) / math.pi)
    v = np.clip((q[:, 2] - _Z0) / _DZ, 0, _R.shape[0] - 1.001)
    i, j = np.minimum(u.astype(np.int32), _NT - 2), v.astype(np.int32)
    fu, fv = u - i, v - j

    def lee(G):
        return ((G[j, i] * (1 - fu) + G[j, i + 1] * fu) * (1 - fv) + (G[j + 1, i] * (1 - fu) + G[j + 1, i + 1] * fu) * fv)
    return ((rho - lee(_R)) * lee(_N)).astype(np.float32)


# ------------------------------------------------------------------ primitivas en px
def tubo_px(q, pts, radios, sx=1.0, seg=5):
    """Tubo por conos redondeados, con caja envolvente. pts en (x, y, py). sx: anchura relativa en x."""
    A, R = T.catmull([P(*c) for c in pts], seg, radios)
    if sx != 1.0:
        q = q * np.array((1 / sx, 1, 1), np.float32)
        A = A * np.array((1 / sx, 1, 1))
    return cadena(q, A, R)


def cadena(q, A, R):
    """Conos redondeados seguidos; lejos de su caja basta la distancia a la caja."""
    m = float(np.max(R))
    mn, mx = (A.min(0) - m).astype(np.float32), (A.max(0) + m).astype(np.float32)
    d = T._norma(np.maximum(np.maximum(mn - q, q - mx), 0))
    k = np.nonzero(d < 9)[0]
    if len(k):
        p, e = q[k], np.full(len(k), 1e6, np.float32)
        for i in range(len(A) - 1):
            e = np.minimum(e, T.capsula(p, A[i], A[i + 1], float(R[i]), float(R[i + 1])))
        d[k] = e
    return d


def elipse(q, c, r, rot=None):
    return T.elipsoide(q, P(*c), r, rot)


def interp_z(q, tabla):
    """tabla {py: (v0, v1, ...)} -> columnas interpoladas en la altura de q."""
    pys = np.array(sorted(tabla), float)
    V = np.array([tabla[k] for k in sorted(tabla)], float)
    py = 860 - q[:, 2]
    return [np.interp(py, pys, V[:, k]).astype(np.float32) for k in range(V.shape[1])]


CUELLO = {225: (25, 704, 32), 250: (24.5, 700, 34), 262: (24, 699, 34.5), 270: (23.5, 701, 36), 278: (23.5, 704, 36.5),
          286: (24, 707, 36), 298: (25.5, 708, 35.5), 310: (29, 706, 35), 320: (33, 702, 36), 336: (37, 698, 38), 360: (40, 698, 42)}


def cuello(q):
    rx, yc, ry = interp_z(q, CUELLO)
    u, v = q[:, 0] / rx, (q[:, 1] - yc) / ry
    k0 = np.sqrt(u * u + v * v)
    k1 = np.sqrt((u / rx) ** 2 + (v / ry) ** 2)
    d = np.where(k1 > 1e-5, k0 * (k0 - 1) / np.maximum(k1, 1e-5), -20).astype(np.float32)
    d = T.inter_s(d, (860 - 355) - q[:, 2], 3)
    return np.maximum(d, q[:, 2] - (860 - 222))


_JY = np.array([600, 622, 632, 640, 650, 660, 670, 680, 692, 710, 750], float)
_JP = np.array([286, 280, 276.5, 272.5, 268.5, 262, 254.5, 246, 237, 231, 227], float)

# nariz: (x, y, py), radio
NARIZ = [(0, 625, 205), (0, 612, 208), (0, 599, 212.5), (0, 588, 219.3), (0, 579.8, 227.5), (0, 575, 236.5), (0, 573, 244.6)]
NARIZ_R = [8.5, 12.0, 13.6, 12.6, 10.8, 8.4, 5.8]


def nariz(q):
    d = tubo_px(q, NARIZ, NARIZ_R, sx=0.82)
    d = T.union_s(d, tubo_px(q, [(0, 594, 221), (0, 603, 222.5), (0, 613, 224)], [4.5, 5.0, 4.5]), 5)
    ala = tubo_px(q, [(7, 592, 221), (9.5, 602, 218.8), (10.8, 613, 217.8), (10.2, 617, 219)], [4.2, 6.0, 7.9, 7.6])
    return d, ala


OJO = np.array(P(22.8, 644.0, 199.8), np.float32)
OJO_R = 14.0
_PX = np.array([-43, -36, -25, -10, 15, 42, 64, 82, 92])  # giro alrededor del ojo: 0 = de frente, 90 = de lado
_PSUP = np.array([206.0, 204.8, 202.8, 199.9, 197.8, 196.9, 197.4, 199.7, 203])
_PINF = np.array([203.0, 204.4, 205.3, 205.6, 205.5, 204.6, 203.2, 201.0, 198])


_GX = np.linspace(-80, 130, 421)


def _redonda(v):
    g = np.exp(-0.5 * (np.arange(-30, 31) * 0.5 / 5.0) ** 2)
    d = np.interp(_GX, _PX, v)
    return np.convolve(np.pad(d, 30, mode="edge"), g / g.sum(), mode="valid")


_GSUP, _GINF = _redonda(_PSUP), _redonda(_PINF)


def apertura(q):
    """<0 dentro de la rendija del ojo."""
    g = np.degrees(np.arctan2(q[:, 0] - OJO[0], OJO[1] - q[:, 1]))
    sup = 860 - np.interp(g, _GX, _GSUP)
    inf = 860 - np.interp(g, _GX, _GINF)
    return (np.maximum(q[:, 2] - sup, inf - q[:, 2]) * 0.88).astype(np.float32)


def en_ojo(giro, py, r):
    """Punto de la esfera del ojo (radio r) a un giro y una altura."""
    dz = (860 - py) - float(OJO[2])
    h, a = math.sqrt(max(r * r - dz * dz, 0.0)), math.radians(giro)
    return (float(OJO[0]) + h * math.sin(a), float(OJO[1]) - h * math.cos(a), py)


_BX = np.array([0, 5, 10, 16, 22, 27, 31, 34, 36.5, 38])
_BSUP = np.array([242.0, 241.8, 241.0, 238.9, 235.5, 231.6, 227.4, 223.8, 220.2, 222])
_BINF = np.array([247.8, 247.6, 246.7, 244.2, 240.1, 235.3, 230.4, 225.5, 220.2, 215])


def ladea(q):
    """Sonrisa ladeada: la comisura derecha del personaje sube y la otra baja un poco. Devuelve el punto sin ladear."""
    x, py = q[:, 0], 860 - q[:, 2]
    sube = (3.4 * suave(-x, 2, 34) - 1.2 * suave(x, 2, 34)) * np.exp(-((py - 225) / 14) ** 2) * suave(py, 205, 214)
    q = q.copy()
    q[:, 2] -= (sube * suave(-q[:, 1], -680, -660)).astype(np.float32)
    return q


def boca(q):
    sup = 860 - np.interp(q[:, 0], _BX, _BSUP)
    inf = 860 - np.interp(q[:, 0], _BX, _BINF)
    return (np.maximum(q[:, 2] - sup, inf - q[:, 2]) * 0.8).astype(np.float32)


# ------------------------------------------------------------------ formas grandes (sobre q con x >= 0)
def macizo(q, cuenca=True):
    d = loft(q)
    d = T.inter_s(d, q[:, 2] - (860 - 152), 16)
    d = T.union_s(d, elipse(q, (0, 687, 178), (49, 64, 54)), 9)
    # mandíbula: corte por debajo
    zj = 860 - np.interp(q[:, 1], _JY, _JP)
    d = T.inter_s(d, ((zj - q[:, 2]) * 0.86).astype(np.float32), 5)
    d = T.union_s(d, elipse(q, (0, 662, 254), (17, 26, 13)), 5)
    d = T.union_s(d, elipse(q, (0, 714, 228), (27, 24, 30)), 12)  # nuca
    d = T.union_s(d, cuello(q), 8)
    # barbilla en punta
    d = T.union_s(d, elipse(q, (0, 632, 268), (8.5, 8.0, 8.5)), 6)
    # arco ciliar
    d = T.union_s(d, tubo_px(q, [(4, 621, 198), (13, 625, 193.5), (23, 632, 187.5), (33, 644, 184.5), (41, 659, 189)],
                             [5.0, 6.4, 7.0, 6.2, 4.0]), 6)
    # cuenca
    if cuenca:
        d = T.resta_s(d, elipse(q, (25, 633, 200), (10, 5, 6.5)), 5)
        d = T.resta_s(d, elipse(q, (12, 621.5, 203), (3.5, 3.5, 3.5)), 4)
    # pómulo de la sonrisa
    d = T.union_s(d, tubo_px(q, [(14, 628.5, 208), (21, 635.5, 212), (30, 646, 213.2), (40, 661, 212.2)], [4.2, 7.0, 9.3, 8.7]), 7)
    d = T.union_s(d, elipse(q, (41.5, 667, 212.5), (8.5, 14, 8)), 10)
    # morro: labio de arriba abombado
    d = T.union_s(d, elipse(q, (8, 633, 228.5), (20, 15, 10), (0, 0, 35)), 9)
    # mejilla hundida detrás de la boca
    d = T.resta_s(d, elipse(q, (47, 668, 236), (6.5, 17, 11), (0, 0, 14)), 9)
    return d


def con_ojo(q, d):
    s = T.esfera(q, OJO, OJO_R)
    delante = q[:, 1] - 656
    parpado = np.maximum(s - 2.0, delante)
    parpado = np.maximum(parpado, np.abs(q[:, 2] - OJO[2] + 0.5) - 9.5)
    d = T.union_s(d, parpado.astype(np.float32), 3.5)
    ap = apertura(q)
    d = T.resta_s(d, T.inter_s(np.maximum(ap, delante + 5).astype(np.float32), s - 9, 3), 1.4)
    # lagrimal: cierra el hueco entre la nariz y el globo
    d = T.union_s(d, elipse(q, (12.0, 631.0, 202.6), (4.2, 6.5, 3.8)), 3.5)
    return d


def proy(f, x=None, py=None, y=None):
    """Punto de la superficie de f visto de frente (x, py) o de lado (y, py). Todo arrays."""
    n = len(py)
    q = np.zeros((n, 3), np.float32)
    q[:, 2] = 860 - np.asarray(py)
    if y is None:
        q[:, 0], q[:, 1] = x, 540
        eje, s = 1, 1.0
    else:
        q[:, 0], q[:, 1] = 95, y
        eje, s = 0, -1.0
    for _ in range(140):
        q[:, eje] += s * np.clip(f(q) * 0.7, -4, 8)
    return q


def normal(f, q):
    g = np.zeros_like(q)
    for k in range(3):
        e = np.zeros(3, np.float32)
        e[k] = 0.4
        g[:, k] = f(q + e) - f(q - e)
    return g / np.maximum(np.linalg.norm(g, axis=1), 1e-6)[:, None]


def en_piel(f, pts):
    """pts: (x, py) de frente o ('S', y, py) de lado."""
    out = np.zeros((len(pts), 3), np.float32)
    fr = [i for i, c in enumerate(pts) if len(c) == 2]
    la = [i for i, c in enumerate(pts) if len(c) == 3]
    if fr:
        out[fr] = proy(f, x=np.array([pts[i][0] for i in fr], float), py=np.array([pts[i][1] for i in fr], float))
    if la:
        out[la] = proy(f, y=np.array([pts[i][1] for i in la], float), py=np.array([pts[i][2] for i in la], float))
    return out


class Trazo:
    """Arruga (prof > 0) o bulto (prof < 0) a lo largo de una curva pegada a la piel, con labio a cada lado."""

    def __init__(self, f, pts, prof, ancho, labio=(0.0, 0.0), ref=(0, 0, 1), punta=(0.2, 0.2)):
        A = en_piel(f, pts)
        self.A, _ = T.catmull(A, 5)
        self.A = self.A.astype(np.float32)
        n = len(self.A)
        t = np.linspace(0, 1, n)
        fin = np.ones(n)
        if punta[0] > 0:
            fin *= suave(t, -0.02, punta[0])
        if punta[1] > 0:
            fin *= suave(1 - t, -0.02, punta[1])
        self.prof = (np.interp(t, np.linspace(0, 1, np.size(prof)), np.atleast_1d(prof)) * fin).astype(np.float32)
        self.ancho = np.interp(t, np.linspace(0, 1, np.size(ancho)), np.atleast_1d(ancho)).astype(np.float32)
        self.fin = fin.astype(np.float32)
        N = normal(f, self.A)
        Tg = np.gradient(self.A, axis=0)
        S = np.cross(Tg, N)
        S /= np.maximum(np.linalg.norm(S, axis=1), 1e-6)[:, None]
        if (S @ np.array(ref, np.float32)).sum() < 0:
            S = -S
        self.S = S.astype(np.float32)
        self.labio = labio
        m = float(self.ancho.max()) * (4.5 if max(labio) > 0 else 2.6)
        self.mn, self.mx = self.A.min(0) - m, self.A.max(0) + m

    def aplica(self, d, q):
        k = np.nonzero(((q > self.mn) & (q < self.mx)).all(axis=1))[0]
        if not len(k):
            return
        p = q[k]
        mejor = np.full(len(p), 1e9, np.float32)
        lado = np.zeros(len(p), np.float32)
        pr, an, fi = np.zeros(len(p), np.float32), np.ones(len(p), np.float32), np.zeros(len(p), np.float32)
        for i in range(len(self.A) - 1):
            a, ba = self.A[i], self.A[i + 1] - self.A[i]
            pa = p - a
            h = np.clip((pa @ ba) / max(float(ba @ ba), 1e-9), 0, 1)
            r = pa - ba[None, :] * h[:, None]
            d2 = np.einsum("ij,ij->i", r, r)
            m = d2 < mejor
            mejor[m] = d2[m]
            lado[m] = (r @ self.S[i])[m]
            for dst, src in ((pr, self.prof), (an, self.ancho), (fi, self.fin)):
                dst[m] = (src[i] + (src[i + 1] - src[i]) * h)[m]
        s = np.sqrt(mejor) / an
        e = pr * np.exp(-s * s)
        for signo, alto in ((1, self.labio[0]), (-1, self.labio[1])):
            if alto:
                e -= alto * fi * np.exp(-((s - 1.9) / 1.05) ** 2) * suave(signo * lado / an, 0.0, 1.2)
        d[k] += e

    def linea(self, q, ancho=1.0):
        """1 en el eje de la arruga, 0 fuera: para pintarla fina."""
        out = np.zeros(len(q), np.float32)
        k = np.nonzero(((q > self.mn) & (q < self.mx)).all(axis=1))[0]
        if len(k):
            p = q[k]
            m = np.zeros(len(p), np.float32)
            for i in range(len(self.A) - 1):
                a, ba = self.A[i], self.A[i + 1] - self.A[i]
                h = np.clip(((p - a) @ ba) / max(float(ba @ ba), 1e-9), 0, 1)
                r = p - a - ba[None, :] * h[:, None]
                m = np.maximum(m, np.exp(-np.einsum("ij,ij->i", r, r) / ancho ** 2) * (self.fin[i] + (self.fin[i + 1] - self.fin[i]) * h))
            out[k] = m
        return out


# ------------------------------------------------------------------ arrugas
_TRAZOS = None


def trazos():
    global _TRAZOS
    if _TRAZOS is not None:
        return _TRAZOS

    def f0(q):
        return macizo(q)

    def fo(q):
        return con_ojo(q, macizo(q))

    def fn(q):
        n, a = nariz(q)
        return T.union_s(macizo(q), T.union_s(n, a, 3), 6)
    S = "S"
    L = []

    def arr(f, pts, prof, ancho, labio=(0.0, 0.0), ref=(0, 0, 1), punta=(0.2, 0.2), tinta=0.0, trazo=0.9):
        L.append(Trazo(f, pts, prof, ancho, labio, ref, punta))
        L[-1].tinta, L[-1].trazo = tinta, trazo

    def fina(f, pts, prof=0.45, tinta=0.55, punta=(0.3, 0.45), trazo=0.75):
        """Arruga fina: relieve escaso y línea pintada."""
        arr(f, pts, prof, 1.0, (0.12, 0.12), punta=punta, tinta=tinta, trazo=trazo)
    # surco nasolabial: de la aleta, por debajo del pómulo, y vuelta alrededor de la boca
    arr(f0, [(10, 209), (15, 215.5), (21, 219.5), (28, 221), (35, 219), (40, 219), (S, 660, 224), (S, 662, 233), (S, 658, 244),
             (S, 651, 254), (S, 644, 262)], [1.3, 1.6, 1.6, 1.4, 0.9, 0.5, 0.2], [1.1, 1.2, 1.4, 1.9, 2.3], (0.35, 0.1),
        ref=(0.4, 0, 1), punta=(0.12, 0.25), tinta=0.75, trazo=1.0)
    # hoyuelo de la comisura
    arr(f0, [(37.6, 218.5), (39.4, 222), (38.7, 228), (35.5, 236), (30, 245), (24, 254)], [0.9, 1.0, 0.5, 0.3, 0.1], [1.3, 1.5, 1.8, 1.8],
        (0.35, 0.15), ref=(1, 0, 0), punta=(0.2, 0.3), tinta=0.45)
    # pliegue de fuera de la mejilla
    arr(f0, [(S, 664, 214), (S, 669, 224), (S, 670, 235), (S, 666, 246), (S, 659, 255)], [0.25, 0.45, 0.3, 0.1], 2.6, (0.1, 0.1),
        ref=(0, 1, 0), tinta=0.25)
    # bolsas de los ojos
    arr(fo, [(9, 206), (14, 208.6), (21, 210), (28, 209.2), (34, 206), (39, 201.5)], [0.6, 0.85, 0.75, 0.4], 1.1, (0.3, 0.15), punta=(0.15, 0.3), tinta=0.6)
    fina(fo, [(13, 211.0), (20, 213.0), (27, 212.6), (34, 209.6), (39, 205.0)], 0.35, 0.4)
    # patas de gallo
    arr(fo, [(37, 199.5), (S, 656, 196.5), (S, 664, 193)], [0.55, 0.2], 1.0, (0.2, 0.2), punta=(0.1, 0.8), tinta=0.6, trazo=0.8)
    arr(fo, [(37.5, 201.5), (S, 657, 201), (S, 666, 200.5)], [0.5, 0.2], 1.0, (0.2, 0.2), punta=(0.1, 0.8), tinta=0.6, trazo=0.8)
    fina(fo, [(38, 203.5), (S, 657, 204.8), (S, 667, 207)], 0.45, 0.55, (0.1, 0.8))
    fina(fo, [(38.5, 205.5), (S, 656, 208.2), (S, 663, 212)], 0.35, 0.45, (0.2, 0.7))
    fina(fo, [(36.5, 197.5), (S, 655, 192.5), (S, 661, 187.5)], 0.35, 0.45, (0.2, 0.7))
    # mejilla: líneas finas que acompañan a la sonrisa
    fina(f0, [(S, 666, 216), (S, 672, 226), (S, 673, 238), (S, 668, 250)], 0.3, 0.35)
    fina(f0, [(S, 654, 236), (S, 652, 246), (S, 646, 256), (S, 640, 263)], 0.35, 0.4)
    fina(f0, [(S, 647, 240), (S, 645, 248), (S, 640, 256)], 0.25, 0.3)
    # pliegue del párpado de arriba
    arr(fo, [(12, 199.5), (17, 193.6), (24, 191.2), (31, 192.2), (36.5, 197)], [0.7, 0.85, 0.7], 1.1, (0.2, 0.3), punta=(0.15, 0.15), tinta=0.5)
    # ceño
    arr(f0, [(6.5, 199), (5.8, 192), (6.6, 184), (9.5, 176)], [1.1, 1.1, 0.75, 0.3], [1.2, 1.15, 1.0], (0.4, 0.3), ref=(1, 0, 0), punta=(0.08, 0.35), tinta=0.65)
    fina(f0, [(3.2, 197), (2.9, 190), (3.8, 182), (6.0, 175)], 0.45, 0.45)
    fina(f0, [(11, 190), (13, 183), (17, 177), (22, 172.5)], 0.35, 0.4)
    arr(f0, [(0.6, 193), (0.5, 186), (0.9, 178)], [0.3, 0.4, 0.2], 1.1, (0.1, 0.1), ref=(1, 0, 0), punta=(0.45, 0.45), tinta=0.3)
    # frente
    arr(f0, [(6, 175), (14, 171.5), (23, 172), (32, 175.5)], [0.35, 0.5, 0.3], 1.1, (0.15, 0.15), tinta=0.45, trazo=0.8)
    arr(f0, [(9, 183), (15, 179.5), (23, 177.5), (31, 177)], [0.25, 0.4, 0.25], 1.1, (0.15, 0.15), tinta=0.4, trazo=0.8)
    fina(f0, [(1, 170), (8, 168.3), (17, 168.0), (27, 170.8)], 0.35, 0.35)
    arr(f0, [(0, 166), (9, 164.5), (19, 164.5), (29, 167.5)], [0.25, 0.35, 0.2], 1.1, (0.12, 0.12), punta=(0, 0.3), tinta=0.35, trazo=0.8)
    # nariz: arrugas del puente y la línea del costado
    arr(fn, [(0, 197.0), (4, 198.0), (7.5, 201)], [0.35, 0.4, 0.3], 1.0, (0.12, 0.12), punta=(0, 0.3), tinta=0.4, trazo=0.7)
    arr(fn, [(0, 200.8), (4.5, 201.8), (8.5, 205)], [0.35, 0.4, 0.3], 1.0, (0.12, 0.12), punta=(0, 0.3), tinta=0.4, trazo=0.7)
    fina(fn, [(0, 194.0), (3.5, 194.8), (6.0, 197.0)], 0.3, 0.35, (0, 0.4))
    fina(fn, [(0, 204.0), (4.5, 205.2), (8.0, 208.0)], 0.25, 0.3, (0, 0.4))
    arr(fn, [(S, 622, 205.5), (S, 613, 206.5), (S, 602, 207.5), (S, 592, 211.5), (S, 584, 218)], [0.7, 0.7, 0.6, 0.3], [1.4, 1.5, 1.4], (0.3, 0.2), punta=(0.2, 0.4))
    arr(fn, [(S, 623, 201.5), (S, 615, 201), (S, 607, 200.5)], 0.35, 1.1, (0.15, 0.15), tinta=0.3)
    # borde de la aleta
    arr(fn, [(S, 600, 212.5), (S, 608, 209.3), (S, 617, 208.6), (S, 624.3, 212.5), (S, 624.3, 217.5)],
        [0.5, 1.0, 1.2, 1.1, 0.5], [1.2, 1.3, 1.4], (0, 0), punta=(0.25, 0.4), tinta=0.45)
    # bajo el labio y barbilla
    arr(f0, [(0, 255.5), (7, 255), (14, 251.8), (19, 248)], [1.2, 1.0, 0.5], 2.0, (0.2, 0.15), punta=(0, 0.35))
    arr(f0, [(S, 640, 268), (S, 645, 261), (S, 650, 253)], [0.35, 0.4, 0.2], 1.9, (0.15, 0.15), ref=(0, 1, 0))
    # surco del labio de arriba y morro
    arr(f0, [(0, 229), (0, 234), (0, 239)], 0.5, 2.8, (0.1, 0), ref=(1, 0, 0))
    arr(f0, [(16, 226), (20, 229), (25, 229)], 0.25, 1.2, (0.1, 0.1))
    # cuello: tendones y pliegues
    arr(cuello, [(23, 262), (18, 280), (11, 298), (4.5, 311)], [-1.6, -2.8, -2.9, -2.4], [3.2, 2.8, 2.4], punta=(0.2, 0.05))
    arr(cuello, [(16, 268), (11, 284), (6, 299), (2, 309)], [1.2, 1.8, 1.6], 2.4, ref=(1, 0, 0), punta=(0.25, 0.1))
    arr(cuello, [(0, 288), (6, 288.6), (12, 286)], 0.45, 1.4, (0.15, 0.15), punta=(0, 0.3))
    arr(cuello, [(0, 297), (5, 297.8), (9, 296)], 0.35, 1.4, (0.1, 0.1), punta=(0, 0.3))
    # clavículas y esternón
    arr(cuello, [(4.5, 313.5), (12, 312.5), (19, 309.5), (24, 307)], [-2.6, -2.8, -2.2, -1.0], [2.8, 2.5, 2.4], punta=(0.05, 0.4))
    arr(cuello, [(5, 318.5), (13, 318), (23, 315)], 1.2, 2.6)
    arr(cuello, [(0, 311), (0, 314)], 2.0, 3.6, punta=(0, 0))
    arr(cuello, [(0, 320), (0, 332), (0, 345)], 0.9, 2.4, punta=(0.1, 0))
    _TRAZOS = L
    return L


def cabeza(q0):
    q = ladea(q0)
    q[:, 0] = np.abs(q[:, 0])
    d = macizo(q)
    n, a = nariz(q)
    d = con_ojo(q, d)
    # la nariz sale de la frente sin escalón: la fusión se abre hacia el entrecejo
    w = suave(q[:, 2], 860 - 208, 860 - 197) * suave(-q[:, 0], -10, -4)
    d = T.union_s(d, n, 6) * (1 - w) + T.union_s(d, n, 9) * w  # más de 9 no: fuera de su caja la distancia es aproximada
    d = T.union_s(d, a, 2.6)
    for t in trazos():
        t.aplica(d, q)
    # aletas y agujeros de la nariz
    d = T.resta_s(d, elipse(q, AGUJERO, (3.6, 6.4, 4.8), (0, 0, 8)), 1.5)
    # boca: hueco siguiendo la piel
    f = loft(q)
    b = np.maximum(np.maximum(boca(q), f - 5), np.maximum(-(f + 17), q[:, 1] - 668))
    d = T.resta_s(d, b.astype(np.float32), 0.6)
    # labios
    for tb, r in LABIOS():
        d = T.union_s(d, tubo_px(q, tb, r, seg=3), 2.6)
    # párpados
    for tb, r in PARPADOS:
        d = T.union_s(d, tubo_px(q, tb, r, seg=3), 1.1)
    s = T.esfera(q, OJO, OJO_R + 0.25)
    d = np.where(q[:, 1] < 650, np.maximum(d, -s), d)
    # piel
    m = np.abs(d) < 4
    if m.any():
        w = q0[m] * K
        r = T.ruido(w, 55, 3, 3) * 0.45
        ar = T.surcos(w * np.array((1, 1, 1.9), np.float32), 95, 5) * 0.09
        cu = np.maximum(suave(860 - q0[m][:, 2], 262, 280), 1.5 * suave(-q0[m][:, 1], -618, -608))
        d[m] += r * 0.6 + ar * (1 - 0.6 * cu)
    return d.astype(np.float32)


AGUJERO = (8.0, 608.5, 227.2)
PARPADOS = [
    ([en_ojo(x, float(np.interp(x, _PX, _PSUP)) - 1.3, OJO_R + 1.3) for x in (-36, -25, -10, 15, 42, 64, 82)],
     [1.1, 1.7, 2.3, 2.6, 2.4, 1.9, 1.0]),
    ([en_ojo(x, float(np.interp(x, _PX, _PINF)) + 0.7, OJO_R + 1.0) for x in (-36, -25, -10, 15, 42, 64, 82)],
     [0.8, 1.1, 1.3, 1.4, 1.3, 1.1, 0.8]),
]
_LAB = None


def LABIOS():
    global _LAB
    if _LAB is None:
        xs = np.array([0, 6, 13, 20, 26, 31, 35])
        up, lo = np.interp(xs, _BX, _BSUP), np.interp(xs, _BX, _BINF)
        a = en_piel(macizo, list(zip(xs, up - 1.0)))
        b = en_piel(macizo, list(zip(xs, lo + 1.6)))
        a[:, 1] += 0.9
        b[:, 1] += np.array([-0.6, -0.4, 0.2, 0.6, 0.8, 0.8, 0.8])
        _LAB = [([(p[0], p[1], 860 - p[2]) for p in a], [1.5, 1.5, 1.4, 1.2, 0.9, 0.6, 0.35]),
                ([(p[0], p[1], 860 - p[2]) for p in b], [2.1, 2.0, 1.5, 1.0, 0.7, 0.45, 0.3])]
    return _LAB


# ------------------------------------------------------------------ color
def mezcla(c, h, m):
    return c + (T.hex_rgb(h)[None, :] - c) * np.clip(m, 0, 1)[:, None]


def huecos(ob, pasos=(4, 30)):
    """Cavidad por vértice a varias escalas (en px; + = hueco, - = resalte)."""
    co, no = T._verts(ob)
    me = ob.data
    e = np.empty(len(me.edges) * 2, np.int32)
    me.edges.foreach_get("vertices", e)
    a, b = e[::2], e[1::2]
    n = len(co)
    gr = np.maximum(np.bincount(a, minlength=n) + np.bincount(b, minlength=n), 1)[:, None]
    v, res, hechos = co.astype(np.float64), [], 0
    for p in pasos:
        for _ in range(p - hechos):
            v = np.stack([np.bincount(a, v[b, c], n) + np.bincount(b, v[a, c], n) for c in range(3)], axis=1) / gr
        hechos = p
        res.append((np.einsum("ij,ij->i", v - co, no) / K).astype(np.float32))
    return res


def mat_piel(nombre="piel_cabeza"):
    m = T.material(nombre, "piel", T.COLORES["piel_oliva"], atributo="Col", relieve=0.25, rugosidad=0.58)
    # pecas, manchas y venillas más suaves que las del taller: aquí el color va pintado
    nt = m.node_tree
    bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    # rugosidad pintada: el lomo de la nariz brilla algo más; dentro del oído, ni rugosidad baja ni reflejo del cielo
    for dato, entrada in (("Rug", "Roughness"),) + ((("Esp", "Specular IOR Level"),) if nombre == "piel_oreja" else ()):
        at = nt.nodes.new("ShaderNodeAttribute")
        at.attribute_name = dato
        nt.links.new(at.outputs["Fac"], bs.inputs[entrada])
    for n in nt.nodes:
        if n.type == "MATH" and n.operation == "MULTIPLY" and abs(n.inputs[1].default_value - 0.38) < 1e-4:
            n.inputs[1].default_value = 0.10
        if n.type == "MAP_RANGE":
            for viejo, nuevo, k in ((0.4, 0.14, 4), (0.28, 0.12, 4), (0.92, 0.975, 3)):
                if abs(n.inputs[k].default_value - viejo) < 1e-4:
                    n.inputs[k].default_value = nuevo
        if n.type == "BUMP" and abs(n.inputs["Strength"].default_value - 0.35) < 1e-4:
            n.inputs["Strength"].default_value = 0.18
    return m


VOX_CARA, VOX_OREJA = 0.0006, 0.00075


def pinta_cabeza(ob):
    esc = 0.0006 / (VOX_CARA * T.CALIDAD)  # los pasos de huecos() se ajustaron a vóxel 0,0006
    c1, c2, c3 = huecos(ob, (int(6 * esc) + 1, int(60 * esc ** 2) + 1, int(400 * esc ** 2) + 1))
    print("HUECOS", *[np.round(np.percentile(c, (2, 10, 50, 90, 98)), 2) for c in (c1, c2, c3)])

    def fn(co, no):
        q = a_px(co)
        s = ladea(q)
        s[:, 0] = np.abs(s[:, 0])
        py = 860 - s[:, 2]
        n = len(q)
        c = np.repeat(T.hex_rgb("#ccb264")[None, :], n, axis=0)
        r1, r2 = T.ruido(co, 26, 3, 1), T.ruido(co, 60, 3, 2)
        c = mezcla(c, "#8a8438", suave(r1, -0.1, 0.7) * 0.4)
        c = mezcla(c, "#ccb166", suave(r2, 0.0, 0.7) * 0.2)
        # valor grande: luz en lo alto, verde en los lados y bajo los volúmenes
        luz = np.zeros(n, np.float32)
        for ce, ra, f in (((30, 642, 211), (12, 16, 5.5), 1.0), ((0, 626, 262), (9, 9, 6), 0.9), ((15, 622, 182), (8, 12, 7), 0.9),
                          ((14, 626, 229), (9, 12, 6), 0.75), ((22, 640, 254), (10, 14, 5), 0.6), ((0, 615, 186), (4, 9, 8), 0.6),
                          ((41, 658, 238), (3, 7, 12), 0.5)):
            luz = np.maximum(luz, gauss(s, ce, ra) * f)
        verde = np.zeros(n, np.float32)
        for ce, ra, f in (((44, 668, 234), (10, 14, 16), 1.0), ((46, 668, 195), (9, 16, 14), 0.8), ((14, 630, 253), (13, 9, 3.2), 0.7),
                          ((22, 632, 222), (12, 13, 3.0), 0.35), ((30, 655, 263), (14, 22, 7), 0.9), ((0, 612, 230), (4, 8, 5), 0.5)):
            verde = np.maximum(verde, gauss(s, ce, ra) * f)
        c = mezcla(c, "#525619", verde * 0.95)
        c = mezcla(c, "#fae6a2", luz * 0.85)
        # zonas altas amarillentas, bajos verdosos
        c = mezcla(c, "#f0d78c", np.maximum(suave(-c2, 0.05, 0.6), suave(-c3, 0.3, 2.2)) * 0.6)
        c = mezcla(c, "#625a20", suave(-no[:, 2], 0.0, 0.9) * 0.65)
        # mejilla hundida y cuello
        c = mezcla(c, "#6c6224", gauss(s, (45, 674, 238), (13, 22, 15)) * 0.75)
        c = mezcla(c, "#695c22", suave(py + (s[:, 1] - 660) * 0.5, 258, 276) * suave(s[:, 1], 638, 656) * suave(-py, -345, -290) * 0.95)
        # los lados de la cara, más hondos
        c = mezcla(c, "#836d2e", suave(s[:, 1], 648, 684) * suave(-py, -262, -240) * suave(py, 150, 200) * 0.75)
        c = mezcla(c, "#7e7030", gauss(s, (32, 650, 250), (14, 18, 8)) * 0.35)
        # rubor del pómulo
        c = mezcla(c, "#e39a62", gauss(s, (31, 645, 214.5), (12, 15, 5)) * 0.75)
        # ojeras
        c = mezcla(c, "#6b5222", gauss(s, (23, 634, 201), (14, 13, 6.5)) * 0.75)
        c = mezcla(c, "#4a3a18", gauss(s, (11, 627, 201), (5, 9, 5)) * 0.65)
        # sombra de la barba y de las cejas en la piel
        c = mezcla(c, "#3d3318", gauss(s, (0, 626, 271.5), (6.5, 8, 5.5)) * 0.8)
        c = mezcla(c, "#5a4a1e", suave(-tubo_px(s, CEJA_PIEL(), np.array(CEJA_A) * 0.6, seg=2), -2.2, 0.8) * 0.6)
        # nariz y aletas
        dn, da = nariz(s)
        t = suave(-s[:, 1], -626, -586)
        salm = suave(-T.union_s(dn, da + 0.3, 5), -1.8 - 3.0 * suave(-py, -212, -200), 0.2)
        en_ala = suave(-da, -2.2, 0.0) * suave(-s[:, 1], -626, -615)
        c = mezcla(c, "#cf9a56", salm * suave(-s[:, 1], -630, -606) * 0.6)  # paso del verde al rosado
        c = mezcla(c, "#d9804c", salm * np.maximum(t, en_ala))
        punta = suave(-s[:, 1] + (py - 225) * 0.4, -596, -566)
        c = mezcla(c, "#d9603f", salm * np.maximum(punta * 0.95, en_ala * 0.85))
        c = mezcla(c, "#ad4128", salm * suave(-s[:, 1], -588, -570) * suave(py, 232, 250) * 0.6)
        c = mezcla(c, "#a8452a", salm * np.maximum(t, en_ala) * suave(-no[:, 2], 0.1, 0.9) * 0.6)
        lomo = salm * t * np.exp(-(s[:, 0] / 4.5) ** 2) * suave(no[:, 2] - no[:, 1] * 0.7, 0.3, 1.0)
        c = mezcla(c, "#ffc3a0", lomo * 0.75)
        c = mezcla(c, "#f7ab84", en_ala * salm * suave(no[:, 2], 0.2, 0.9) * 0.45)
        rojo = salm * np.maximum(t, en_ala)
        ven = suave(T.surcos(co, 70, 12), 0.72, 0.98) * suave(T.ruido(co, 40, 2, 13), 0.05, 0.4)
        c = mezcla(c, "#b03a2a", rojo * ven * 0.45)
        f1, _ = T.celdas(co, 330, 3)
        c = mezcla(c, "#a8492e", rojo * suave(-f1, -0.34, -0.16) * suave(T.ruido(co, 55, 2, 14), -0.1, 0.4) * 0.3)
        # labios
        for (tb, r), h, k in zip(LABIOS(), ("#8a6a34", "#9c6a38"), (0.45, 0.7)):
            c = mezcla(c, h, suave(-tubo_px(s, tb, r, seg=3), -1.6, 0.2) * k)
        # pecho
        c = mezcla(c, "#b79a56", suave(py, 306, 322) * 0.5)
        # huecos y cantos
        c = mezcla(c, "#4a3812", suave(c1, 0.05, 0.36) * 0.6)
        c = mezcla(c, "#5f5219", np.maximum(suave(c2, 0.12, 0.9), 0.55 * suave(c3, 0.5, 2.8)) * 0.55)
        c = mezcla(c, "#f2d898", suave(-c1, 0.05, 0.3) * 0.25)
        # arrugas dibujadas: línea fina en el fondo de cada pliegue
        for tr in trazos():
            if tr.tinta:
                c = mezcla(c, "#43300f", tr.linea(s, tr.trazo) * tr.tinta)
        # interior de la boca y agujeros de la nariz
        dentro = suave(-loft(s), 2.0, 5.0) * suave(-boca(s), -2.5, -0.8) * (s[:, 0] < 40) * (s[:, 1] < 668)
        c = mezcla(c, "#1d0b07", dentro)
        c = mezcla(c, "#2a0f08", suave(-elipse(s, AGUJERO, (3.6, 6.4, 4.8), (0, 0, 8)), -0.8, 0.4))
        # borde de los párpados
        for (tb, r), h, kk in zip(PARPADOS, ("#5e451a", "#5a4119"), (0.8, 0.6)):
            c = mezcla(c, h, suave(-tubo_px(s, tb, r, seg=3), -1.0, 0.1) * kk)
        orla = suave(-apertura(s), -2.6, -0.6) * (s[:, 1] < 660) * suave(-T.esfera(s, OJO, OJO_R), -6, -4)
        c = mezcla(c, "#241004", orla * np.where(py < 860 - OJO[2] + 2.5, 0.9, 0.5))
        return c

    def rug(co, no):
        """Rugosidad en gris (se guarda lineal): 0,58 en la piel, 0,36 en el lomo de la nariz."""
        s = a_px(co)
        s[:, 0] = np.abs(s[:, 0])
        dn, da = nariz(s)
        m = suave(-np.minimum(dn, da + 0.6), -2.4, 0.2) * suave(-s[:, 1], -619, -600)
        v = 0.66 - 0.28 * m + 0.02 * T.ruido(co, 90, 2, 15)
        return np.repeat((1.055 * v ** (1 / 2.4) - 0.055)[:, None], 3, axis=1)
    T.pintar(ob, fn)
    T.pintar(ob, rug, "Rug")
    T.poner(ob, mat_piel())


def etapa_cara():
    trazos(), LABIOS()

    def f(p):
        return cabeza(a_px(p)) * K
    mn, mx = a_mundo([(-60, 555, 860 - 362)])[0], a_mundo([(60, 762, 860 - 112)])[0]
    ob = T.malla_sdf("Cabeza", f, mn, mx, voxel=VOX_CARA, suavizar=1)
    with T.cronometro("pintar"):
        pinta_cabeza(ob)
    ob["zona"] = "cabeza"


# ------------------------------------------------------------------ orejas (en su plano: u a lo largo, v arriba, w hacia delante)
OR_O = np.array(P(45.5, 697.0, 0), np.float32) * np.array((1, 1, 0), np.float32)
_eu = np.array((103.0, 108.0, 0.0))
OR_E = (_eu / np.linalg.norm(_eu)).astype(np.float32)          # de la raíz a la punta
OR_W = np.array((OR_E[1], -OR_E[0], 0), np.float32)            # hacia fuera y hacia delante
OR_K = 108.0 / float(np.linalg.norm(_eu))                      # y_lado = 697 + u*OR_K


def u_de(ylado):
    return (ylado - 697.0) / OR_K


# contorno medido en la vista de lado (y, py)
OR_ARR = [(680, 199), (697, 193), (706, 187.5), (716, 183), (730, 178.6), (745, 176.6), (760, 177), (775, 179), (782, 181), (790, 184), (800, 189.5), (805, 196)]
OR_ABA = [(804.8, 199.5), (801, 201), (795, 200.2), (788.4, 201.2), (787.2, 199.8), (786.2, 198.0), (784.6, 197.2), (783.0, 197.8), (782.2, 199.6), (781.2, 201.4), (779.2, 202.6), (776, 203.6), (771.5, 204.9),
          (770.4, 203.4), (769.4, 201.8), (767.6, 201.0), (765.6, 201.8), (764.8, 204.0), (764.0, 206.8), (762.4, 208.8), (760, 209.6), (758.6, 208.6), (756.6, 211.2), (757, 211.5), (748, 216.5), (740, 220.5), (731, 226.4), (719, 227.2), (712, 231), (704, 232), (697, 230), (680, 226)]


def _poli(pts):
    return np.array([(u_de(y), 860 - py) for y, py in pts])


OR_POL = None


def or_poligono():
    global OR_POL
    if OR_POL is None:
        a, _ = T.catmull(_poli(OR_ARR), 3)
        OR_POL = np.vstack([a, _poli(OR_ABA)]).astype(np.float32)
    return OR_POL


def d_poligono(x, y, V):
    d = np.full(len(x), 1e9, np.float32)
    s = np.ones(len(x), np.float32)
    n = len(V)
    for i in range(n):
        a, b = V[i], V[i - 1]
        ex, ey = b[0] - a[0], b[1] - a[1]
        wx, wy = x - a[0], y - a[1]
        h = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1)
        d = np.minimum(d, (wx - ex * h) ** 2 + (wy - ey * h) ** 2)
        c1, c2, c3 = y >= a[1], y < b[1], ex * wy > ey * wx
        s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * np.sqrt(d)


def or_hoja(u, v):
    """Hondura de la lámina de la oreja (w de su superficie media)."""
    py = 860 - v
    w = -3.0 * np.sin(np.clip(u / 146, 0, 1) * math.pi) + 0.0
    # concha honda junto a la raíz, y canal bajo el borde de arriba
    w = w - 7.0 * np.exp(-(((u - 28) / 19) ** 2 + ((py - 205) / 12) ** 2) ** 1.5)
    eje = np.interp(u, [0, 20, 45, 70, 95, 120, 140], [196, 192, 188, 186.5, 188, 192, 197])
    w = w - 3.0 * np.exp(-((py - eje) / 5.0) ** 2) * suave(u, 20, 45) * suave(-u, -138, -110)
    return w.astype(np.float32)


def tubo_or(L, pts, radios, seg=4):
    """pts (y_lado, py, w)."""
    A, R = T.catmull([(u_de(y), 860 - py, w) for y, py, w in pts], seg, radios)
    return cadena(L, A, R)


def a_oreja(q):
    r = q - OR_O
    return np.stack([r @ OR_E, r[:, 2], r @ OR_W], axis=1)


# borde de arriba: centro del rollo, un radio por dentro del contorno
OR_BORDE = [(690, 199, 1), (700, 195.5, 3.5), (712, 189.5, 5), (728, 184.2, 5), (745, 181.8, 4.2), (760, 181.8, 3.4), (775, 183.6, 2.4), (788, 187.4, 1.4), (797, 192.0, 0.6), (801.2, 196.2, 0)]
OR_BORDE_R = [5.5, 6.0, 5.8, 5.6, 5.3, 5.0, 4.6, 4.2, 4.0, 3.8]


def oreja(L):
    u, v = L[:, 0], L[:, 1]
    d2 = d_poligono(u, v, or_poligono())
    w0 = or_hoja(u, v)
    # cara de delante: la hoja; cara de detrás: lisa, con el bulto suave de la concha
    py = 860 - v
    atras = -3.0 * np.sin(np.clip(u / 146, 0, 1) * math.pi) - 2.6 - 5.0 * suave(-u, -75, -10) \
        - 5.5 * np.exp(-(((u - 24) / 26) ** 2 + ((py - 206) / 15) ** 2))
    d = np.maximum(L[:, 2] - w0 - 1.3, np.minimum(atras, w0 - 2.4) - L[:, 2]) * 0.85
    d = T.inter_s(d.astype(np.float32), d2, 1.8)
    d = T.union_s(d, tubo_or(L, OR_BORDE, OR_BORDE_R), 1.6)
    d = T.union_s(d, T.elipsoide(L, (u_de(712), 860 - 208, -14.5), (26, 17, 3.5)), 11)  # fondo macizo tras el conducto
    # antihélix: sale del lóbulo y rodea la concha; otro pliegue corre hacia la punta
    d = T.union_s(d, tubo_or(L, [(700, 220, 1), (711, 217.6, 1.6), (723, 217, 1.0), (733, 211.5, -0.6), (737.5, 203, -2.4), (736, 195, -4), (730, 190, -4.5)],
                             [2.6, 3.0, 3.2, 3.2, 3.0, 2.4, 1.2]), 2.6)
    d = T.union_s(d, tubo_or(L, [(735, 212, -2.5), (745, 203.5, -3.5), (757, 196.5, -5), (768, 193, -5)], [2.0, 2.4, 1.9, 0.8]), 4.0)
    # borde de abajo y lóbulo
    d = T.union_s(d, tubo_or(L, [(700, 226, 1.5), (710, 226.8, 1.8), (720, 223, 0.8), (732, 221.8, 0), (745, 214.4, -1), (757, 207.8, -1.4), (764, 204, -1.6)],
                             [4.8, 4.4, 3.6, 3.2, 2.6, 2.2, 1.6]), 2.4)
    # trago
    d = T.union_s(d, tubo_or(L, [(693, 201, 1), (700, 205, 4.0), (704, 210, 3.4)], [5.0, 4.4, 3.0]), 2.5)
    # raíz: se mete en la cabeza
    d = T.union_s(d, T.elipsoide(L, (u_de(693), 860 - 211, -5), (13, 17, 9)), 6)
    # conducto y surcos
    d = T.resta_s(d, T.elipsoide(L, (u_de(711), 860 - 210, -4.5), (8.5, 6.0, 5.5), (0, 0, -12)), 3.0)
    for pts, prof, ancho in OR_SURCOS:
        d = d + surco_or(L, pts, prof, ancho) * suave(L[:, 2] - w0, -1.5, 0.5)
    m = np.abs(d) < 4
    if m.any():
        w = L[m] * K
        d[m] += T.ruido(w, 45, 3, 9) * 0.5 + T.surcos(w * np.array((0.6, 1.6, 1), np.float32), 60, 4) * 0.35
    return d.astype(np.float32)


OR_SURCOS = [
    ([(706, 222.5), (718, 221.4), (730, 217.5), (741, 210.5), (752, 204), (763, 199)], 1.6, 1.5),
    ([(744, 197), (756, 190.5), (770, 188.5)], 0.9, 1.6),
    ([(748, 214), (757, 208.3), (765, 203.5)], 0.7, 1.0),
    ([(740, 199), (743, 192), (741, 187)], 1.0, 1.7),
    ([(772, 199), (782, 195), (792, 194.5)], 0.7, 1.3),
]


def surco_or(L, pts, prof, ancho):
    """Surco suave en el plano de la oreja."""
    A, _ = T.catmull([(u_de(y), 860 - py) for y, py in pts], 5)
    A = A.astype(np.float32)
    p = L[:, :2]
    d2, tt = np.full(len(p), 1e9, np.float32), np.zeros(len(p), np.float32)
    n = len(A) - 1
    for i in range(n):
        a, ba = A[i], A[i + 1] - A[i]
        h = np.clip(((p - a) @ ba) / float(ba @ ba), 0, 1)
        r = p - a - ba[None, :] * h[:, None]
        e = np.einsum("ij,ij->i", r, r)
        m = e < d2
        d2[m], tt[m] = e[m], ((i + h) / n)[m]
    return (prof * np.exp(-d2 / ancho ** 2) * suave(tt, -0.02, 0.25) * suave(1 - tt, -0.02, 0.3)).astype(np.float32)


def pinta_oreja(ob):
    esc = 0.0006 / (VOX_OREJA * T.CALIDAD)
    c1, c2 = huecos(ob, (int(6 * esc) + 1, int(60 * esc ** 2) + 1))

    def fn(co, no):
        q = a_px(co)
        L = a_oreja(q)
        nw = no @ (OR_W)
        y, py = 697 + L[:, 0] * OR_K, 860 - L[:, 1]
        c = np.repeat(T.hex_rgb("#cd7746")[None, :], len(q), axis=0)
        r1, r2 = T.ruido(co, 24, 3, 6), T.ruido(co, 60, 3, 7)
        c = mezcla(c, "#b25a34", suave(r1, -0.1, 0.7) * 0.5)
        borde = suave(-tubo_or(L, OR_BORDE, OR_BORDE_R), -1.8, 0.0)
        c = mezcla(c, "#de9458", borde * 0.9)
        c = mezcla(c, "#c06a44", suave(y, 770, 800) * 0.4)
        # por detrás, más tostada
        c = mezcla(c, "#b97d4c", suave(-nw, 0.0, 0.7) * (1 - borde) * 0.7)
        # raíz oliva
        c = mezcla(c, "#d9ac68", suave(-y - (py - 200) * 0.3, -745, -706) * np.maximum(borde, 0.4) * 0.8)
        c = mezcla(c, "#bfa158", suave(-y, -712, -698) * 0.85)
        c = mezcla(c, "#c9a064", suave(-y, -724, -706) * suave(py, 216, 222) * 0.6)
        # canal y concha oscuros (solo por delante)
        fr = suave(nw, -0.3, 0.2)
        eje = np.interp(y, [700, 730, 760, 790, 800], [196, 190.5, 188.5, 193, 197])
        c = mezcla(c, "#7a3c1c", np.exp(-((py - eje) / 5.0) ** 2) * suave(y, 712, 735) * (1 - borde) * fr * 0.9)
        c = mezcla(c, "#7e4526", np.exp(-(((y - 721) / 11) ** 2 + ((py - 204) / 9) ** 2) ** 2) * (1 - borde) * fr * 0.75)
        c = mezcla(c, "#5a2410", np.exp(-(((y - 712) / 11) ** 2 + ((py - 209) / 8.5) ** 2) ** 2) * (1 - borde) * fr * 0.8)
        c = mezcla(c, "#2e0f06", np.exp(-(((y - 710.5) / 8) ** 2 + ((py - 209.5) / 6.5) ** 2) ** 2) * (1 - borde) * fr * 0.95)
        for pts, _, an in OR_SURCOS:
            c = mezcla(c, "#7a3c1c", surco_or(L, pts, 1.0, an * 1.1) * fr * 0.6)
        canto = suave(d_poligono(L[:, 0], L[:, 1], or_poligono()), -2.4, -0.6) * suave(y, 715, 735)
        c = mezcla(c, "#f3b684", canto * 0.65)
        c = mezcla(c, "#6a3218", suave(c1, 0.04, 0.35) * 0.65)
        c = mezcla(c, "#6a3218", suave(c2, 0.6, 3.0) * 0.55)
        c = mezcla(c, "#f0b888", suave(-c1, 0.05, 0.30) * 0.35)
        c = mezcla(c, "#dca070", suave(r2, 0.1, 0.8) * 0.25)
        return c

    def hondo(co):
        L = a_oreja(a_px(co))
        y, py = 697 + L[:, 0] * OR_K, 860 - L[:, 1]
        return np.exp(-(((y - 711) / 11) ** 2 + ((py - 209) / 8.5) ** 2) ** 2)

    def gris(v):  # se guarda lineal
        return np.repeat((1.055 * np.maximum(v, 0.004) ** (1 / 2.4) - 0.055)[:, None], 3, axis=1)
    T.pintar(ob, fn)
    T.pintar(ob, lambda co, no: gris(0.58 + 0.4 * hondo(co)), "Rug")
    T.pintar(ob, lambda co, no: gris(0.5 * (1 - hondo(co))), "Esp")
    T.poner(ob, mat_piel("piel_oreja"))


def etapa_orejas():
    def f(p):
        return oreja(a_oreja(a_px(p))) * K
    mn, mx = a_mundo([(20, 662, 860 - 240)])[0], a_mundo([(156, 812, 860 - 168)])[0]
    ob = T.malla_sdf("Oreja_I", f, mn, mx, voxel=VOX_OREJA, suavizar=1)
    with T.cronometro("pintar oreja"):
        pinta_oreja(ob)
    ob["zona"] = "cabeza"
    T.reflejar(ob, "Oreja_D")["zona"] = "cabeza"


# ------------------------------------------------------------------ ojos, dientes, encía
def piel_simple(q0):
    """Piel sin arrugas ni boca: para colocar cosas encima."""
    q = q0.copy()
    q[:, 0] = np.abs(q[:, 0])
    return macizo(q)


def etapa_ojos():
    c = a_mundo([OJO])[0]
    r = OJO_R * K
    ob = T.malla_sdf("Ojo_I", lambda p: T.esfera(p, c, r), c - r * 1.2, c + r * 1.2, voxel=0.0005, suavizar=2)
    mira = np.array((0.12, -1.0, -0.10))
    mira /= np.linalg.norm(mira)

    def fn(co, no):
        d = (co - c) / r
        a = np.arccos(np.clip(d @ mira, -1, 1)) * OJO_R  # distancia en px sobre el ojo
        lat = np.arctan2(d[:, 2], d[:, 0])
        n = T.ruido(np.stack([np.cos(lat) * 2, np.sin(lat) * 2, a * 0.05], axis=1).astype(np.float32), 4, 2)
        k = np.repeat(T.hex_rgb("#c98a30")[None, :], len(co), axis=0)
        k = mezcla(k, "#8a4a1c", suave(-d[:, 0] * OJO_R, 6, 10) * 0.8)
        iris = suave(-a, -14.5, -13.0)
        k = mezcla(k, "#e79a22", iris)
        k = mezcla(k, "#ffdc6a", iris * suave(-a, -10.5, -4.0) * suave(-d[:, 2], -0.25, 0.30) * 0.9)
        k = mezcla(k, "#a3560f", iris * suave(n, 0.0, 0.5) * 0.45)
        k = mezcla(k, "#4e230a", suave(a, 11.0, 13.5) * suave(-a, -16.0, -14.0) * 0.45)
        k = mezcla(k, "#7a3a0c", suave(-a, -3.8, -2.4) * 0.7)
        k = mezcla(k, "#0b0604", suave(-a, -2.5, -2.1))
        # sombra del párpado de arriba
        k = mezcla(k, "#3a1c08", suave(d[:, 2] * OJO_R, -0.6, 3.0) * 0.7)
        b = np.array((0.09, -0.98, -0.075))
        b /= np.linalg.norm(b)
        k = mezcla(k, "#ffffff", suave(-np.arccos(np.clip(d @ b, -1, 1)) * OJO_R, -1.15, -0.75))
        return k
    T.pintar(ob, fn)
    m = T.material("ojo_asesino", "liso", "#e39a2a", atributo="Col", relieve=0.0, rugosidad=0.12, emision=0.45)
    T.poner(ob, m)
    ob["zona"] = "cabeza"
    T.reflejar(ob, "Ojo_D")["zona"] = "cabeza"
    dientes()


def _arco(xs, py_de, dentro):
    """Puntos y tangentes sobre la piel a la altura de la boca, metidos `dentro` px."""
    xs = np.asarray(xs, float)
    py = py_de(np.abs(xs))
    q = proy(piel_simple, x=xs, py=py)
    e = 0.6
    q1, q2 = proy(piel_simple, x=xs - e, py=py), proy(piel_simple, x=xs + e, py=py)
    t = q2 - q1
    t[:, 2] = 0
    t /= np.linalg.norm(t, axis=1)[:, None]
    n = np.stack([t[:, 1], -t[:, 0], np.zeros(len(t))], axis=1)  # hacia fuera
    return q - n * dentro, t, n


MELLA = 4  # el único hueco, estrecho, en la fila de arriba


def dientes():
    rnd = np.random.RandomState(7)
    medio = lambda x: (np.interp(x, _BX, _BSUP) + np.interp(x, _BX, _BINF)) / 2  # noqa: E731
    # reparto por longitud de arco
    xs = np.linspace(-34, 34, 137)
    q, _, _ = _arco(xs, medio, 4.5)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, :2], axis=0), axis=1))])
    for nombre, sup in (("Dientes_sup", True), ("Dientes_inf", False)):
        anchos = []
        while sum(anchos) < s[-1] - 5:
            anchos.append(rnd.uniform(3.9, 6.6) if sup else rnd.uniform(3.8, 5.6))
        anchos = np.array(anchos) * s[-1] / sum(anchos)
        cen = np.cumsum(anchos) - anchos / 2
        xc = np.interp(cen, s, xs)
        A, tg, nn = _arco(xc, medio, 4.8 if sup else 7.4)
        piezas = []
        for i, x in enumerate(xc):
            ax = abs(x)
            top, bot = np.interp(ax, _BX, _BSUP), np.interp(ax, _BX, _BINF)
            g = bot - top
            if sup:
                z1, z0 = 860 - top + 3.0, 860 - (top + g * rnd.uniform(0.78, 1.0))
            else:
                z1, z0 = 860 - (bot - g * rnd.uniform(0.10, 0.22)), 860 - bot - 3.5
            hueco = rnd.uniform(-0.10, 0.16)
            if sup and i == MELLA:
                hueco = 0.75
            M = np.stack([tg[i], nn[i], (0, 0, 1)]).astype(np.float32)
            cc = np.array((A[i, 0], A[i, 1], (z0 + z1) / 2), np.float32) + nn[i] * rnd.uniform(-0.5, 0.5)
            piezas.append((M, cc, anchos[i] / 2 - hueco, (z1 - z0) / 2, rnd.uniform(-0.15, 0.15), 1 if sup else -1))

        def f(p):
            q = ladea(a_px(p))
            d = np.full(len(q), 1e6, np.float32)
            for M, cc, a, h, inc, sg in piezas:
                k = np.nonzero(np.abs(q - cc).max(axis=1) < 14)[0]
                if not len(k):
                    continue
                L = (q[k] - cc) @ M.T
                x = L[:, 0] + L[:, 2] * inc
                z = L[:, 2] * sg  # raíz arriba
                ancho = a * (1.0 - 0.06 * suave(z, -h * 0.2, h))  # estrecha hacia la encía
                rr = min(1.6, a * 0.7)
                y = L[:, 1] + (0.10 * z if sg > 0 else 0) + 0.06 * x * x / max(a, 1) * 1.0
                e = np.sqrt((np.maximum(np.abs(x) - ancho + rr, 0)) ** 2 + (np.maximum(np.abs(y) - 2.2 + rr, 0)) ** 2
                            + (np.maximum(np.abs(z) - h + rr, 0)) ** 2) - rr
                e += 0.18 * np.exp(-(x / 0.5) ** 2) * suave(y, 0.5, 1.5)
                d[k] = np.minimum(d[k], e * 0.9)
            return d * K
        mn, mx = a_mundo([(-46, 606, 860 - 258)])[0], a_mundo([(46, 672, 860 - 212)])[0]
        ob = T.malla_sdf(nombre, f, mn, mx, voxel=0.0004, suavizar=2)

        def color(co, no, sup=sup):
            q = ladea(a_px(co))
            top = 860 - np.interp(np.abs(q[:, 0]), _BX, _BSUP)
            bot = 860 - np.interp(np.abs(q[:, 0]), _BX, _BINF)
            c = np.repeat(T.hex_rgb("#ffe08a")[None, :], len(q), axis=0)
            c = mezcla(c, "#b97a28", suave(T.ruido(co, 90, 3, 8), -0.1, 0.6) * 0.6)
            enc = suave(q[:, 2] - top + 1.5 * T.ruido(co, 160, 2, 9), -2.4, 0.6) if sup else suave(bot - q[:, 2], -1.2, 0.8)
            c = mezcla(c, "#5e3410", enc * 0.9)
            c = mezcla(c, "#6a3a16", suave(np.abs(q[:, 0]), 24, 35) * 0.4)
            return c
        T.pintar(ob, color)
        T.poner(ob, T.material("diente_asesino", "liso", "#d8b872", atributo="Col", relieve=0.6, rugosidad=0.3, emision=0.18))
        ob["zona"] = "cabeza"
    # encía y lengua oscura
    xs = np.linspace(-34, 34, 15)
    ens = []
    for sup in (True, False):
        A, _, _ = _arco(xs, medio, 7.0)
        A[:, 2] = 860 - (np.interp(np.abs(xs), _BX, _BSUP) - 1.0 if sup else np.interp(np.abs(xs), _BX, _BINF) - 0.6)
        ens.append((A, np.interp(np.abs(xs), [0, 25, 34], [3.4, 2.8, 1.4])))

    def f(p):
        q = ladea(a_px(p))
        d = np.full(len(q), 1e6, np.float32)
        for A, R in ens:
            for i in range(len(A) - 1):
                d = np.minimum(d, T.capsula(q, A[i], A[i + 1], float(R[i]), float(R[i + 1])))
        d = T.union_s(d, elipse(q, (0, 648, 243), (15, 20, 9)), 1.5)
        return (d + T.ruido(p, 120, 2) * 0.3) * K
    mn, mx = a_mundo([(-46, 606, 860 - 262)])[0], a_mundo([(46, 676, 860 - 212)])[0]
    ob = T.malla_sdf("Encia", f, mn, mx, voxel=0.0009, suavizar=2)
    T.poner(ob, T.material("encia_asesino", "liso", "#4a1c14", color2="#2a0e0a", rugosidad=0.35))
    ob["zona"] = "cabeza"


# ------------------------------------------------------------------ cejas y perilla
CEJA = [(6.5, 201.6), (10.5, 199.4), (17.5, 195.0), (25, 189.8), (31, 185.0), (36, 181.0), (40, 178.6), (42, 179.0)]
CEJA_A = [2.4, 3.1, 3.5, 3.4, 2.9, 2.2, 1.5, 0.8]  # media anchura


_CP = None


def CEJA_PIEL():
    """La línea de la ceja sobre la piel, en (x, y, py)."""
    global _CP
    if _CP is None:
        A = proy(lambda q: macizo(q, False), x=np.array([k[0] for k in CEJA], float), py=np.array([k[1] for k in CEJA], float))
        _CP = [(float(a[0]), float(a[1]), float(860 - a[2])) for a in A]
    return _CP


def hebra(nombre, pts, r, lados=6):
    n = len(pts)
    t = np.linspace(0, 1, n)
    rad = np.maximum(r * np.clip(1 - t ** 2.2, 0, 1) ** 0.8, r * 0.08) * (0.35 + 0.65 * suave(t, 0, 0.3))
    return T.tubo(nombre, a_mundo(pts), rad * K, lados=lados, seg=3)


def etapa_pelo():
    pelo = T.material("pelo_cara", "pelo", "#1f1913", relieve=0.6)
    rnd = np.random.RandomState(11)
    C, A = T.catmull(CEJA, 12, CEJA_A)
    n = len(C)

    def piel(q0):
        q = q0.copy()
        q[:, 0] = np.abs(q[:, 0])
        return macizo(q, False)
    hebras = []
    # solo pelos sueltos: salen de la piel, siguen el arco y clarean en los bordes y en las puntas
    m = 440
    ts = np.sort(rnd.beta(1.15, 1.25, m))
    trozos = []
    for i in range(m):
        k = ts[i] * (n - 1) * 0.86
        c = np.array([np.interp(k, np.arange(n), C[:, j]) for j in (0, 1)])
        c2 = np.array([np.interp(min(k + 2, n - 1), np.arange(n), C[:, j]) for j in (0, 1)])
        tg = (c2 - c) / max(np.linalg.norm(c2 - c), 1e-6)
        pr = np.array((tg[1], -tg[0]))  # hacia arriba en la lámina
        if pr[1] > 0:
            pr = -pr
        o = float(np.clip(rnd.normal(0, 0.5), -1.05, 1.05))
        p0 = c + pr * o * float(np.interp(k, np.arange(n), A))
        dentro = 1 - float(suave(np.float64(ts[i]), 0.0, 0.22))   # junto a la nariz los pelos suben
        abre = -0.10 * o + 0.10 + 0.55 * dentro + rnd.normal(0, 0.15)
        dr = tg * math.cos(abre) + pr * math.sin(abre)
        L = rnd.uniform(4.2, 8.2) * (1 - 0.35 * dentro) * (1 - 0.5 * float(suave(np.float64(ts[i]), 0.5, 1.0)))
        s2 = np.linspace(0, 1, 5)
        cae = tg * 0.8 - pr * 0.6  # la punta vuelve hacia la cola
        pts = p0 + dr[None, :] * (L * s2)[:, None] + cae[None, :] * (L * 0.16 * s2 ** 2)[:, None]
        trozos.append((pts, rnd.uniform(0.24, 0.46), rnd.uniform(0.6, 1.6)))
    todo = np.concatenate([t[0] for t in trozos])
    Q = proy(piel, x=todo[:, 0], py=todo[:, 1])
    NN = normal(piel, Q)
    for i, (t, r, alz) in enumerate(trozos):
        s = np.linspace(0, 1, 5)
        q = Q[i * 5:i * 5 + 5] + NN[i * 5:i * 5 + 5] * (-0.7 + (0.7 + alz) * np.sin(np.minimum(s * 1.5, 1) * math.pi / 2))[:, None]
        hebras.append(hebra("c", q, r, 5))
    ob = T.juntar("Ceja_I", hebras)
    T.poner(ob, pelo)
    ob["zona"] = "cabeza"
    T.reflejar(ob, "Ceja_D")["zona"] = "cabeza"
    # perilla: mechones de largo distinto que nacen del mentón, por delante y por debajo
    rnd = np.random.RandomState(5)
    PUNTAS = np.array([P(0.2, 622.5, 294.5), P(-3.0, 621.5, 288.5), P(2.9, 622.0, 291.0), P(-5.2, 624.5, 282.5), P(4.9, 625.0, 284.5),
                       P(1.4, 627.0, 291.5), P(-1.9, 630.0, 288.0), P(3.0, 631.5, 285.5), P(-3.2, 632.5, 283.0), P(0.4, 634.0, 283.0)])
    m, gordos = 400, 34
    del_, x0 = rnd.uniform(0, 1, m) < 0.55, np.zeros(m)
    R = np.zeros((m, 3), np.float32)
    u = rnd.uniform(0, 1, m) ** 0.8
    x0 = rnd.uniform(-1, 1, m) * np.where(del_, 1.2 + 4.8 * np.minimum(u * 1.4, 1), 5.6 - 1.6 * u)
    # delante: nace en pico bajo el labio y se ensancha
    i = np.nonzero(del_)[0]
    R[i] = proy(piel, x=x0[i], py=263.5 + np.abs(x0[i]) * 0.8 + u[i] * 8.5)
    # debajo: se busca la piel subiendo desde el cuello
    i = np.nonzero(~del_)[0]
    q = np.stack([x0[i], 625 + 11 * u[i], np.full(len(i), 860 - 288.0)], axis=1).astype(np.float32)
    for _ in range(120):
        q[:, 2] += np.clip(piel(q) * 0.7, -2, 4)
    R[i] = q
    NR = normal(piel, R)
    piezas = []
    for i in range(m):
        grueso = i < gordos
        j = int(np.argmin(np.abs(PUNTAS[:, 0] - x0[i]) + 0.55 * np.abs(PUNTAS[:, 1] - 2 - R[i, 1]) + rnd.uniform(0, 2.2, len(PUNTAS))))
        a = R[i] - NR[i] * (1.6 if grueso else 0.8)
        lg = rnd.uniform(0.62, 0.95) if grueso else rnd.uniform(0.55, 1.06)
        punta = R[i] + (PUNTAS[j] - R[i]) * lg + rnd.normal(0, 0.75, 3) * np.array((1, 1, 0.8))
        alto = float(np.linalg.norm(punta - R[i]))
        b = R[i] + NR[i] * (0.8 if grueso else rnd.uniform(0.5, 1.5)) + np.array((0, 0, -0.16 * alto))
        c = b * 0.45 + punta * 0.55 + np.array((x0[i] * 0.10 + rnd.normal(0, 0.4), -0.9 if del_[i] else 0.2, 0))
        pts = np.array([a, b, c, punta])
        if grueso:
            piezas.append(T.mechon("p", a_mundo(pts), 3.0 * K, 1.7 * K, surcos=3, lados=18, seg=7,
                                   arriba=tuple(NR[i] * np.array((1, 1, 0.2))), semilla=i))
        else:
            piezas.append(hebra("p", pts, rnd.uniform(0.28, 0.58)))
    ob = T.juntar("Perilla", piezas)
    T.poner(ob, pelo)
    ob["zona"] = "cabeza"


# ------------------------------------------------------------------ guardar, cargar, ver
ETAPAS = {"cara": etapa_cara, "orejas": etapa_orejas, "ojos": etapa_ojos, "pelo": etapa_pelo}


def guarda(nombre):
    os.makedirs(TMP, exist_ok=True)
    bpy.data.libraries.write(os.path.join(TMP, nombre + ".blend"), {bpy.data.collections["tmp_" + nombre]}, compress=False)


def carga(col):
    for n in ETAPAS:
        ruta = os.path.join(TMP, n + ".blend")
        if not os.path.exists(ruta):
            print("AVISO falta", ruta)
            continue
        with bpy.data.libraries.load(ruta, link=False) as (de, a):
            a.objects = list(de.objects)
        for o in a.objects:
            col.objects.link(o)


OBJ = (0, -0.045, 0.80)


def ver(vistas, muestras):
    for v in vistas:
        if v in T.VISTAS:
            T.comparar(v, "cabeza_" + v, escala=3 if v in ("cara", "cara_lado", "nuca") else 13 if v[:3] in ("zoj", "zbo") else 6, muestras=muestras)
        elif v == "dibujo":  # la lámina de frente está girada unos 18 grados
            c = T.VISTAS["zcara"]
            ref = T.escalar(T.lamina()[c[1]:c[3], c[0]:c[2]], 770, 1120)
            X, Z = T.frente((c[0] + c[2]) / 2 - 7, (c[1] + c[3]) / 2)
            mod = T.render_libre((X, -0.03, Z), -18, 0, 110 * K, 770, 1120, muestras=muestras)
            T.guardar(T._ruta("cabeza_dibujo"), np.concatenate([ref, mod], axis=1))
        elif v == "hoja":
            T.hoja("cabeza_hoja", OBJ, 0.30, ((-40, 5), (40, 5), (40, 40)), 640, 700, muestras=muestras)
        elif v == "giro":
            T.hoja("cabeza_giro", OBJ, 0.42, ((0, 0), (20, 30), (135, 10), (180, 5)), 600, 560, muestras=muestras)
        else:  # az_el_ancho
            az, el, an = [float(k) for k in v.split("_")]
            T.render_libre(OBJ, az, el, an, 900, 900, salida="cabeza_libre_%s" % v, muestras=muestras)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["todo"]
    if "q2" in args:
        T.CALIDAD = 2.0
    muestras = next((int(a[1:]) for a in args if a[0] == "m" and a[1:].isdigit()), 32)
    pide = list(ETAPAS) if "todo" in args else [a for a in args if a in ETAPAS]
    for e in pide:
        T.nueva()
        T.coleccion("tmp_" + e)
        with T.cronometro("etapa " + e):
            ETAPAS[e]()
        guarda(e)
    vistas = [v for a in args if a.startswith("ver:") for v in a[4:].split(",")]
    if vistas or "montar" in args or "todo" in args:
        T.nueva()
        carga(T.coleccion("cabeza"))
        if "montar" in args or "todo" in args:
            tri = 0
            for o in bpy.data.objects:
                o.data.calc_loop_triangles()
                n = len(o.data.loop_triangles)
                tri += n
                print("PIEZA %s: %d triángulos, zona %s, revisar %s" % (o.name, n, o.get("zona"), T.revisar(o, False)))
            print("PIEZA total: %d triángulos" % tri)
            T.guardar_parte("cabeza")
        with T.cronometro("ver"):
            ver(vistas, muestras)
