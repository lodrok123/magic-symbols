# -*- coding: utf-8 -*-
"""Piel del cuerpo: escamas, vientre, franjas y calaveras, pintadas en las UV (s, ang).

Todo se calcula sobre la SUPERFICIE (posición 3D de cada texel), no sobre píxeles de textura:
así las celdas no se estiran y la costura del vientre no se nota. Las escamas y las calaveras
están calcadas de la lámina: las coordenadas son píxeles de ampliaciones x11 de los recortes
ref/lateral.png y ref/cenital.png (x = x0 + zx/11, y = zy/11).

Salidas en output/vibora_modelo/mapas/: color.png, normal.png, etiquetas.png (para medir).
Se dibuja, no se copia: ningún píxel del concepto entra en la textura.
"""
import math
import os
import sys
import time
import bpy
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util
import forma

MAPAS = os.path.join(util.SALIDA, "mapas")
W, H = 4096, 2048
PX_CEN = 516.0 / 509.0      # px de la cenital -> px de la lateral
CEN_U0, CEN_EJE = 9.0, 45.5
AMP = 11.0                  # ampliación de los calcos

# ---------------------------------------------------------------- COLORES (albedo sRGB)
# Calibrados para que, con la luz del comparador, el render dé la media medida en la lámina.
ALBEDO = {
    "teja": (0.630, 0.332, 0.209),
    "marron": (0.362, 0.230, 0.174),
    "vientre": (0.700, 0.515, 0.345),
    "calavera": (0.900, 0.702, 0.518),
}

# ---------------------------------------------------------------- CALCO de la LATERAL (flanco)
# Trazos en ampliaciones x18 con realce de surcos: x = x0 + zx/18, y = 36 + zy/18.
AMP_LAT, Y0_LAT = 18.0, 36.0
# borde entre la teja y el marrón (festoneado por las escamas)
L_TEJA = [
    (88, [(0, 190), (170, 170), (320, 185), (420, 178), (600, 195), (700, 193), (830, 165), (950, 178),
          (1050, 222), (1180, 212), (1290, 190)]),
    (160, [(0, 190), (120, 230), (300, 272), (450, 232), (600, 185), (720, 158), (900, 112), (1000, 122),
           (1150, 170), (1250, 150)]),
    (232, [(0, 135), (200, 150), (320, 162), (450, 175), (550, 182), (700, 248), (900, 274), (1050, 262),
           (1200, 218)]),
    (304, [(0, 232), (200, 245), (350, 260), (550, 266), (700, 254), (850, 262), (1000, 302), (1100, 310),
           (1250, 270)]),
    (376, [(0, 262), (150, 300), (350, 258), (550, 272), (750, 310), (900, 350), (1050, 322), (1200, 332)]),
    (448, [(0, 335), (150, 362), (300, 392), (450, 438), (550, 412), (700, 402), (850, 422), (1000, 445),
           (1150, 455), (1300, 462), (1420, 468)]),
]
# borde entre el marrón y el vientre
L_VIENTRE = [
    (88, [(0, 515), (200, 505), (300, 545), (500, 568), (700, 573), (900, 566), (1000, 575), (1100, 612),
          (1200, 632)]),
    (160, [(0, 632), (200, 638), (450, 618), (700, 532), (900, 472), (1100, 455), (1250, 462)]),
    (232, [(0, 448), (200, 458), (500, 482), (700, 540), (900, 556), (1100, 570), (1250, 562)]),
    (304, [(0, 558), (600, 556), (1250, 546)]),
    (376, [(0, 540), (500, 546), (900, 530), (1250, 535)]),
    (448, [(0, 540), (700, 540), (900, 535), (1150, 520), (1420, 505)]),
]
# Surcos del vientre: x en el borde superior (lateral); cada uno se curva en arco hacia abajo.
# Separación contada en la lámina: apretadas en la garganta, unos 17-19 px en el tronco, menguando en la cola.
def _placas():
    res, x = [44.0, 56.0, 68.0, 80.0], 80.0
    n = 0
    while x < 516:
        paso = float(np.interp(x, [80, 110, 170, 240, 330, 420, 470, 516], [12.5, 13.0, 16.0, 18.5, 18.0, 15.0, 12.0, 8.0]))
        x += paso * (1.0 + 0.07 * math.sin(n * 2.4 + 0.7))
        res.append(x)
        n += 1
    return res


PLACAS = _placas()

# ---------------------------------------------------------------- ESCAMAS: losas encajadas
# Tamaño de la piel a lo largo (px de la lateral): sirve para el grosor de juntas y el relieve.
ESC_U = [90, 180, 300, 400, 470, 524]
ESC_ANCHO = [18.5, 21.0, 20.0, 16.5, 12.5, 8.0]
# Centros de las losas rojas del lomo, puestos a mano sobre la cenital (px del recorte ref/cenital.png).
# Debajo de cada calavera va además una losa (CALAVERAS) para que las de alrededor la abracen.
LOSAS_LOMO = [
    (108, 33), (110, 56), (123, 41), (141, 26), (141.5, 56), (157, 12),                              # cuello
    (178, 7), (199, 11), (196, 70),                                                      # calavera 1
    (213, 24), (215, 51), (206, 62), (201, 33),
    (228, 25), (230.5, 41.5), (227, 58.5), (248, 29.5), (249, 50.5),                                # hexágonos
    (265, 19.5), (287, 19), (308, 27), (311, 49), (297, 63), (274, 64),                             # calavera 2
    (327, 41), (322, 57), (336, 29), (336, 55),
    (357, 23.5), (384, 31.5), (385.5, 52), (357, 59),                                               # calavera 3
    (388, 42), (399, 33), (402, 51.5), (409.5, 42.5),
    (428, 31), (446, 35), (446.5, 50), (429, 54),                                                   # calavera 4
    (457, 41.5), (471, 33.5), (471, 51), (487, 38), (487, 47.5), (497, 43), (508, 43.5),            # cola
]
LARGO_U = [80, 100, 180, 300, 400, 470, 524]
LARGO_TEJA = [19.0, 22.0, 27.0, 25.0, 20.0, 15.0, 10.0]     # losas del costado de la teja: largo
LARGO_MARRON = [21.0, 23.0, 28.0, 25.0, 21.0, 15.0, 10.0]   # franja parda: largo de sus losas


# ---------------------------------------------------------------- CALAVERAS
# Dibujo calcado de la primera calavera de la cenital (ampliación x11, x0=85).
CAL_CONTORNO = [(1040, 164), (1100, 171), (1160, 193), (1205, 220), (1232, 246), (1285, 268), (1325, 305),
                (1355, 350), (1370, 402), (1362, 450), (1338, 500), (1305, 535), (1262, 560), (1215, 576),
                (1198, 625), (1187, 690), (1170, 710), (1142, 718), (1117, 706), (1103, 668), (1093, 628),
                (1085, 668), (1076, 708), (1058, 721), (1030, 721), (1010, 705), (1002, 668), (993, 630),
                (983, 672), (970, 705), (950, 718), (918, 716), (893, 697), (882, 660), (874, 615),
                (850, 578), (795, 558), (740, 525), (703, 478), (686, 430), (686, 385), (702, 338),
                (730, 298), (772, 266), (822, 248), (850, 214), (905, 185), (970, 168)]
CAL_NARIZ = [(1040, 455), (1055, 478), (1076, 525), (1074, 545), (1057, 549), (1040, 535),
             (1022, 549), (1006, 546), (1002, 525), (1024, 478)]
# cuencas: centro, semieje mayor, menor, giro (grados, en imagen: y hacia abajo)
CAL_OJOS = [(897, 390, 96, 79, -38), (1176, 392, 96, 79, 38)]
CAL_CENTRO = (1028.0, 442.5)       # centro de la caja del dibujo
CAL_CAJA = (684.0, 557.0)          # ancho y alto de la caja
# cinco calaveras en la cenital: (centro x, centro y, ancho, alto) en px del recorte
CALAVERAS = [(178.4, 40.3, 62.3, 50.6), (278.9, 41.6, 44.1, 35.2), (360.3, 41.9, 33.4, 26.1),
             (430.6, 42.0, 20.8, 17.7), (473.3, 42.4, 14.7, 11.9)]
# Las calaveras van casi centradas (manda la cenital: el juego se ve desde arriba), corridas hacia el
# costado izquierdo esta fracción del semiancho para que de lado se lean la nariz y la mandíbula.
CAL_CORRE = float(os.environ.get("VIBORA_CAL_CORRE", "0.03"))
# Hacia dónde apunta el cráneo: "costado" (así cuadra la vista cenital) o "cabeza" (girada 90 grados:
# cráneo hacia la cabeza de la víbora y dientes hacia la cola, como en la S y la enroscada del dibujo).
CAL_GIRO = os.environ.get("VIBORA_CAL_GIRO", "costado")

def interp(x, tabla):
    return np.interp(x, [p[0] for p in tabla], [p[1] for p in tabla]).astype(np.float32)


def suave(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- superficie -> textura
def rasterizar():
    """Posición (px lateral: v, u, h), normal y zona de cada texel. Fila 0 = V=0."""
    pos = np.zeros((H, W, 3), np.float32)
    nor = np.zeros((H, W, 3), np.float32)
    zona = np.full((H, W), -1, np.int8)
    for nombre in ("Cuerpo", "Mandibula"):
        ob = bpy.data.objects[nombre]
        me = ob.data
        me.calc_loop_triangles()
        co = np.empty(len(me.vertices) * 3, np.float32)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3) + np.array(ob.location, np.float32)
        vn = np.empty(len(me.vertices) * 3, np.float32)
        me.vertices.foreach_get("normal", vn)
        vn = vn.reshape(-1, 3)
        uvl = me.uv_layers["UVMap"].data
        # a px: (v, u, h)
        px = np.stack([co[:, 0] / forma.K, forma.U0 + (co[:, 1] + forma.LARGO / 2) / forma.K,
                       co[:, 2] / forma.K], axis=1)
        if "zona" in me.attributes:
            zonas = np.array([d.value for d in me.attributes["zona"].data])
        else:
            zonas = np.array([p.material_index for p in me.polygons])
        for t in me.loop_triangles:
            z = int(zonas[t.polygon_index])
            if z > 2:
                continue
            uv = np.array([uvl[li].uv for li in t.loops], np.float64) * (W, H) - 0.5
            (x0, y0), (x1, y1), (x2, y2) = uv
            den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
            if abs(den) < 1e-3:
                continue
            xa, xb = max(int(np.floor(uv[:, 0].min())), 0), min(int(np.ceil(uv[:, 0].max())), W - 1)
            ya, yb = int(np.floor(uv[:, 1].min())), int(np.ceil(uv[:, 1].max()))
            xs = np.arange(xa, xb + 1)
            ys = np.arange(ya, yb + 1)
            gx, gy = xs[None, :] - x2, ys[:, None] - y2
            l0 = ((y1 - y2) * gx + (x2 - x1) * gy) / den
            l1 = ((y2 - y0) * gx + (x0 - x2) * gy) / den
            l2 = 1 - l0 - l1
            dentro = (l0 >= -0.002) & (l1 >= -0.002) & (l2 >= -0.002)
            if not dentro.any():
                continue
            iy, ix = np.nonzero(dentro)
            b = np.stack([l0[iy, ix], l1[iy, ix], l2[iy, ix]], axis=1).astype(np.float32)
            fy, fx = ys[iy] % H, xs[ix]
            vi = list(t.vertices)
            pos[fy, fx] = b @ px[vi]
            nor[fy, fx] = b @ vn[vi]
            zona[fy, fx] = z
    return pos, nor, zona


def _rango(u):
    ht, hb, _, _ = forma.alturas(u)
    return hb, ht


# ---------------------------------------------------------------- fronteras calcadas
def _puntos(trazos):
    return [(x0 + zx / AMP_LAT, Y0_LAT + zy / AMP_LAT) for x0, pts in trazos for zx, zy in pts]


def borde(x, trazos):
    """y (recorte lateral) de una frontera calcada en la columna x."""
    p = sorted(_puntos(trazos))
    return np.interp(x, [a for a, _ in p], [b for _, b in p]).astype(np.float32)


def ruido3(P, escala, semilla=0):
    """Ruido de valor suave en 3D, 0..1 (manchas de pincel)."""
    q = P / escala + 100.0
    i = np.floor(q).astype(np.int64)
    f = (q - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    res = np.zeros(len(P), np.float32)
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = ((i[:, 0] + dx) * 73856093) ^ ((i[:, 1] + dy) * 19349663) ^ ((i[:, 2] + dz) * 83492791)
                h = (h ^ semilla * 2654435761) & 0x7FFFFFFF
                h = ((h * 1103515245 + 12345) >> 8) & 0xFFFF
                peso = ((f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1])
                        * (f[:, 2] if dz else 1 - f[:, 2]))
                res += peso * (h.astype(np.float32) / 65535.0)
    return res


# ---------------------------------------------------------------- escamas
def arco_rapido(u, v, h):
    """Longitud de arco (con signo) de muchos texeles: como cabeza.arcos_de, pero interpolando."""
    import cabeza as cab
    # interpolando entre secciones: a saltos, las fronteras salían con dientes de sierra
    a = np.zeros(u.shape, np.float32)
    k = np.floor(u * 2).astype(np.int32)
    t = (u * 2 - k).astype(np.float32)
    orden = np.argsort(k, kind="stable")
    cortes = np.nonzero(np.diff(k[orden]))[0] + 1
    for ids in np.split(orden, cortes):
        x, y = np.abs(v[ids]), h[ids]
        for paso in (0, 1):
            vv, hh, largo, i = cab.seccion((k[ids[0]] + paso) / 2)
            res = np.interp(-y, -hh, largo)
            llano = x < 0.6 * vv[i]                  # arriba y abajo manda el semiancho
            alto = llano & (y >= hh[i])
            bajo = llano & (y < hh[i])
            res[alto] = np.interp(x[alto], vv[:i + 1], largo[:i + 1])
            res[bajo] = np.interp(x[bajo], vv[i:][::-1], largo[i:][::-1])
            a[ids] += res.astype(np.float32) * (t[ids] if paso else 1 - t[ids])
    return np.where(v < 0, -a, a)


def fronteras(us):
    """Para cada u: longitud de arco de las fronteras teja/marrón y marrón/vientre, por lado (+1, -1)."""
    import cabeza as cab
    res = {}
    for lado in (1, -1):
        uj = us if lado > 0 else us + 4.5 * np.sin(us * 0.09)
        yt = borde(uj, L_TEJA) - (0.0 if lado > 0 else 0.8 * np.sin(us * 0.17))
        yv = borde(us, L_VIENTRE)
        at = np.array([cab.arco(float(u), "h", float(forma.SUELO_Y - y)) for u, y in zip(us, yt)])
        av = np.array([cab.arco(float(u), "h", float(forma.SUELO_Y - y)) for u, y in zip(us, yv)])
        res[lado] = (at, np.maximum(av, at + 2.0))
    return res


def _azar(i, j, k):
    x = np.sin(i * 12.9898 + j * 39.3467 + k * 78.233 + 1.7) * 43758.5453
    return (x - np.floor(x)) - 0.5


def semillas():
    """Centros de las losas en (u, arco). Devuelve (S (N,2), clase 0 teja / 1 marrón, fija, us, fronteras)."""
    import cabeza as cab
    us = np.arange(60.0, 540.0, 2.0)
    fr = fronteras(us)
    S, cls, fija = [], [], []

    def a_t(u, lado):
        return float(np.interp(u, us, fr[lado][0]))

    def a_v(u, lado):
        return float(np.interp(u, us, fr[lado][1]))

    def poner(u, a, c, f=False):
        S.append((u, a))
        cls.append(c)
        fija.append(f)

    for cx, cy, an, al in CALAVERAS:                       # bajo cada calavera, una losa que no se mueve
        u = forma.U0 + (cx - CEN_U0) * PX_CEN
        poner(u, CAL_CORRE * forma.SEMIANCHO(u), 0, True)
    for n, (x, y) in enumerate(LOSAS_LOMO):                # las puestas a mano
        u = forma.U0 + (x - CEN_U0) * PX_CEN
        v = (y - CEN_EJE) * PX_CEN
        lado = 1 if v >= 0 else -1
        a = cab.arco(float(u), "v", float(abs(v)))
        tope = a_t(u, lado) - 0.22 * np.interp(u, LARGO_U, LARGO_TEJA)
        poner(u, lado * min(a, max(tope, 0.0)), 0)
    mano = np.array(S, float)
    for lado in (1, -1):
        # teja del costado, debajo de lo que se ve desde arriba
        u, n = 100.0 + (0 if lado > 0 else 7), 0
        while u < 520:
            L = float(np.interp(u, LARGO_U, LARGO_TEJA))
            a = a_t(u, lado) - 0.30 * L
            cerca = np.sqrt((mano[:, 0] - u) ** 2 + (mano[:, 1] - lado * a) ** 2).min()
            if a > 0.45 * L and cerca > 0.52 * L:
                poner(u, lado * a, 0)
                mano = np.vstack([mano, (u, lado * a)])
            u += L * (0.5 + 0.2 * _azar(n, lado, 5))
            n += 1
        # franja parda: dos hileras al tresbolillo
        for fila in (0, 1):
            u, n = 86.0 + fila * 12.0 + (0 if lado > 0 else 9), 0
            while u < 521:
                L = float(np.interp(u, LARGO_U, LARGO_MARRON))
                t, v_ = a_t(u, lado), a_v(u, lado)
                ancho = max(v_ - t, 2.0)
                uu = u + L * 0.22 * float(_azar(n, fila + 3 * lado, 1))
                a = t + ancho * (0.27 if fila == 0 else 0.76) + ancho * 0.16 * float(_azar(n, fila + 3 * lado, 2))
                poner(uu, lado * a, 1)
                u += L * (1.0 + 0.34 * float(_azar(n, fila + 3 * lado, 3)))
                n += 1
    return np.array(S, float), np.array(cls), np.array(fija), us, fr


def relajar(S, cls, fija, us, fr, pasos=1, cuanto=0.55):
    """Lloyd suave sobre una rejilla (u, arco): iguala las losas sin que pierdan el dibujo a mano."""
    u = np.arange(80.0, 524.0, 1.2, dtype=np.float32)
    a = np.arange(-90.0, 90.0, 1.2, dtype=np.float32)
    U, A_ = np.meshgrid(u, a, indexing="ij")
    U, A_ = U.ravel(), A_.ravel()
    lim = np.where(A_ >= 0, np.interp(U, us, fr[1][1]), np.interp(U, us, fr[-1][1]))
    ok = np.abs(A_) < lim
    U, A_ = U[ok], A_[ok]
    for _ in range(pasos):
        mejor = np.full(len(U), 1e12, np.float32)
        cual = np.zeros(len(U), np.int32)
        for k, (su, sa) in enumerate(S):
            ids = np.nonzero(np.abs(U - su) < 45)[0]
            d = (U[ids] - su) ** 2 + (A_[ids] - sa) ** 2
            g = d < mejor[ids]
            mejor[ids[g]] = d[g]
            cual[ids[g]] = k
        peso = np.bincount(cual, minlength=len(S))
        cu = np.bincount(cual, U, len(S)) / np.maximum(peso, 1)
        ca = np.bincount(cual, A_, len(S)) / np.maximum(peso, 1)
        mueve = (~fija) & (peso > 0)
        S[mueve] += cuanto * (np.stack([cu, ca], axis=1)[mueve] - S[mueve])
    return S


def escamas(u, a):
    """Losas del lomo y de la franja parda: Voronoi relajado con las esquinas redondeadas.

    u, a (arco con signo): px. Devuelve un diccionario por texel: cls (0 teja, 1 marrón, 2 vientre),
    e (px desde el centro de la junta hacia dentro de la losa), x, y (posición respecto al centro de la
    losa, en losas), azar."""
    S, cls, fija, us, fr = semillas()
    S = relajar(S, cls, fija, us, fr)
    n = len(u)
    K = 9
    P = np.stack([u, a], axis=1).astype(np.float32)
    # la junta no es de tiralíneas: se tuerce un poco
    Q = np.stack([u, a, a * 0.5], axis=1)
    P[:, 0] += 1.3 * (ruido3(Q, 7.0, 31) - 0.5)
    P[:, 1] += 1.3 * (ruido3(Q, 7.0, 32) - 0.5)
    lado = np.where(a >= 0, 1, -1)
    at = np.where(a >= 0, np.interp(u, us, fr[1][0]), np.interp(u, us, fr[-1][0])).astype(np.float32)
    av = np.where(a >= 0, np.interp(u, us, fr[1][1]), np.interp(u, us, fr[-1][1])).astype(np.float32)
    orden = np.argsort((u / 6).astype(np.int32), kind="stable")
    cortes = np.nonzero(np.diff((u[orden] / 6).astype(np.int32)))[0] + 1
    trozos = np.split(orden, cortes)
    radio = (np.clip(np.interp(u, ESC_U, ESC_ANCHO) / 20.0, 0.4, 1.05) * 1.15).astype(np.float32)

    def voronoi(clase):
        e = np.full(n, 50.0, np.float32)
        cual = np.zeros(n, np.int32)
        for ids in trozos:
            um = float(u[ids].mean())
            cand = np.nonzero((np.abs(S[:, 0] - um) < 60) & (cls == clase))[0]
            if not len(cand):
                continue
            C = S[cand].astype(np.float32)
            d2 = ((P[ids, None, :] - C[None, :, :]) ** 2).sum(axis=2)
            k = min(K, len(cand))
            v = np.argsort(d2, axis=1)[:, :k]
            fila = np.arange(len(ids))
            uno = v[:, 0]
            d1 = d2[fila, uno]
            C1 = C[uno]
            acum = np.zeros(len(ids), np.float32)
            minimo = np.full(len(ids), 50.0, np.float32)
            r = radio[ids]
            for j in range(1, k):
                otro = v[:, j]
                entre = np.sqrt(((C[otro] - C1) ** 2).sum(axis=1))
                bis = (d2[fila, otro] - d1) / (2 * np.maximum(entre, 0.5))
                acum += np.exp(-np.minimum(bis, 30) / r)
                minimo = np.minimum(minimo, bis)
            e[ids] = np.minimum(minimo, -r * np.log(np.maximum(acum, 1e-12)))
            cual[ids] = cand[uno]
        return e, cual

    et, ct = voronoi(0)
    em, cm = voronoi(1)

    def festón(cual, largo, fuerza):
        L = np.interp(u, LARGO_U, largo)
        du = np.clip(np.abs(u - S[cual, 0]) / (0.55 * L), 0, 1)
        return (0.38 - du ** 2) * L * fuerza

    # las dos fronteras son las calcadas, festoneadas: cada losa acaba en un canto redondo sobre la siguiente
    borde_t = at + festón(ct, LARGO_TEJA, 0.15) - 0.11 * np.interp(u, LARGO_U, LARGO_TEJA)
    teja = np.abs(a) < borde_t
    cual = np.where(teja, ct, cm)
    # (mínimo suave también contra la frontera: esquinas redondeadas en el festón)
    def blando(x, y):
        x, y = np.minimum(x, 30.0), np.minimum(y, 30.0)
        return (-radio * np.log(np.exp(-x / radio) + np.exp(-y / radio))).astype(np.float32)

    e = np.where(teja, blando(et, borde_t - np.abs(a) + 0.35), blando(em, np.abs(a) - borde_t + 0.35)).astype(np.float32)
    c = np.where(teja, 0, 1).astype(np.int8)
    fin = av + festón(cm, LARGO_MARRON, 0.10)
    c[np.abs(a) > fin] = 2
    e = np.where(c == 1, np.minimum(e, fin - np.abs(a) + 0.2), e).astype(np.float32)
    tam = np.interp(u, ESC_U, ESC_ANCHO)
    return dict(cls=c, e=e, x=np.clip((u - S[cual, 0]) / tam, -1, 1).astype(np.float32),
                y=np.clip((a - S[cual, 1]) * lado / tam, -1, 1).astype(np.float32),
                azar=_azar(cual, cual * 7 % 13, 3).astype(np.float32))


# ---------------------------------------------------------------- formas 2D
def sd_poligono(x, y, pts):
    """Distancia con signo (negativa dentro)."""
    d2 = np.full(x.shape, 1e12, np.float32)
    dentro = np.zeros(x.shape, bool)
    n = len(pts)
    for i in range(n):
        ax, ay = pts[i]
        bx, by = pts[(i + 1) % n]
        ex, ey = bx - ax, by - ay
        wx, wy = x - ax, y - ay
        t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1)
        d2 = np.minimum(d2, (wx - ex * t) ** 2 + (wy - ey * t) ** 2)
        if ey != 0:
            cruza = ((ay > y) != (by > y)) & (x < ax + wy * ex / ey)
            dentro ^= cruza
    d = np.sqrt(d2)
    return np.where(dentro, -d, d)


def redondear(pts, n=5):
    """Curva cerrada (Catmull-Rom) por los puntos del calco."""
    p = np.array(pts, float)
    a, b, c, d = np.roll(p, 1, 0), p, np.roll(p, -1, 0), np.roll(p, -2, 0)
    res = []
    for k in range(n):
        s = k / n
        res.append(0.5 * (2 * b + (c - a) * s + (2 * a - 5 * b + 4 * c - d) * s * s + (3 * b - a - 3 * c + d) * s ** 3))
    return [tuple(q) for q in np.stack(res, axis=1).reshape(-1, 2)]


def calaveras(x, y, arriba):
    """x, y en px de la cenital. Devuelve (cobertura 0..1, distancia al hueso en px)."""
    cob = np.zeros(x.shape, np.float32)
    lejos = np.full(x.shape, 1e3, np.float32)
    # borde pintado: el contorno tiembla un poco, no es de vector
    tiembla = (ruido3(np.stack([x, y, x * 0.37], axis=1), 4.0, 5) - 0.5) * 0.30
    for cx, cy, an, al in CALAVERAS:
        cy = cy + CAL_CORRE * forma.SEMIANCHO(forma.U0 + (cx - CEN_U0) * PX_CEN) / PX_CEN
        girada = CAL_GIRO == "cabeza"
        medio_x, medio_y = (al, an) if girada else (an, al)          # caja sobre el cuerpo
        ids = np.nonzero(arriba & (np.abs(x - cx) < medio_x * 0.75) & (np.abs(y - cy) < medio_y * 0.75))[0]
        if not len(ids):
            continue
        # al espacio del dibujo
        fx, fy = CAL_CAJA[0] / an, CAL_CAJA[1] / al
        a_lo_ancho, a_lo_alto = (cy - y[ids], x[ids] - cx) if girada else (x[ids] - cx, y[ids] - cy)
        dx = CAL_CENTRO[0] + a_lo_ancho * fx
        dy = CAL_CENTRO[1] + a_lo_alto * fy
        k = (fx + fy) / 2                      # unidades de dibujo por px
        sd = sd_poligono(dx, dy, redondear(CAL_CONTORNO, 4))
        lejos[ids] = np.minimum(lejos[ids], sd / k)
        for ex, ey, a, b, giro in CAL_OJOS:
            c, s = np.cos(np.radians(giro)), np.sin(np.radians(giro))
            px = (dx - ex) * c + (dy - ey) * s
            py = -(dx - ex) * s + (dy - ey) * c
            r = np.sqrt((px / a) ** 2 + (py / b) ** 2)
            sd = np.maximum(sd, (1 - r) * b)
        sd = np.maximum(sd, -sd_poligono(dx, (dy - 472.0) / 1.12 + 448.0, CAL_NARIZ) * 1.12) + tiembla[ids] * k
        cob[ids] = np.maximum(cob[ids], np.clip(0.5 - sd / k / 0.16, 0, 1))
    return cob, lejos


# ---------------------------------------------------------------- pintura
def pintar():
    t0 = time.time()
    pos, nor, zona = rasterizar()
    val = zona >= 0
    P = pos[val]
    Z = zona[val]
    v, u, h = P[:, 0].copy(), P[:, 1].copy(), P[:, 2].copy()
    n = len(P)

    us = np.arange(0, 530, 0.5)
    rang = np.array([_rango(a) for a in us], np.float32)
    hb = np.interp(u, us, rang[:, 0]).astype(np.float32)
    ht = np.interp(u, us, rang[:, 1]).astype(np.float32)

    import cabeza as cab
    # coordenadas de la lateral; el flanco derecho (que no se ve) va corrido para que no sea un calco
    y = forma.SUELO_Y - h
    y_v = borde(u, L_VIENTRE)
    arco = arco_rapido(u, v, h)                     # longitud de arco desde el lomo, con signo
    es = escamas(u, arco)
    e = es["e"]
    vientre = es["cls"] == 2
    marron = es["cls"] == 1
    # la cabeza: colores base y surcos bajo las placas (cabeza.py)
    u_cab = np.interp(h, [0, 9, 14, 18, 24, 30, 35, 40, 45, 62], [79, 79, 80, 83, 88, 92, 96, 94, 90, 82]).astype(np.float32)
    cabeza = u < u_cab
    cuerpo_m = ~cabeza

    tam = np.interp(u, ESC_U, ESC_ANCHO).astype(np.float32)

    col = np.zeros((n, 3), np.float32)
    etq = np.zeros(n, np.int8)                       # 0 teja, 1 marrón, 2 vientre, 3 calavera
    etq[marron] = 1
    etq[vientre] = 2
    import cabeza as cab
    lab = np.array([cab.borde_labio(a) if a < 50 else forma.SUELO_Y - forma.LABIO(a) for a in us], np.float32)
    cz = np.where(((Z == 2) & (u > 24)) | (h < np.interp(u, us, lab)), 2, 0).astype(np.int8)     # en el morro manda el labio
    etq[cabeza] = cz[cabeza]
    for i, nom in enumerate(("teja", "marron", "vientre")):
        col[etq == i] = ALBEDO[nom]

    # manchas de pincel dentro de cada escama, muy suaves: el dibujo lo hacen las escamas
    Q = P * np.array([1.0, 0.7, 1.0], np.float32)
    pincel = 1 + 0.07 * (ruido3(Q, 9.0, 1) - 0.5) + 0.025 * (ruido3(Q, 3.6, 2) - 0.5)
    grosor = 0.85 + 0.3 * ruido3(P, 11.0, 3)         # surcos de grosor apenas variable

    # --- losas planas: casi un solo color por losa, junta fina apenas más oscura y bisel corto en el canto
    alto = np.zeros(n, np.float32)                   # relieve en px
    esc = cuerpo_m & ~vientre
    fino = np.clip(tam / 18, 0.45, 1.1)
    surco = 1 - suave((e - 0.2 * fino) / (0.6 * fino * grosor))
    surco *= suave((u - u_cab) / 5)                   # los surcos nacen detrás de la mejilla
    xl, yl, azar = es["x"], es["y"], es["azar"]
    tono = 1 + 0.11 * azar
    tono *= 1 - 0.025 * np.where(marron, 1.3 * yl, xl)
    tono *= 0.955 + 0.055 * suave(e / (tam * 0.22))
    tono *= pincel
    tono = np.where(marron, tono * 1.03, tono * 0.985)
    fondo = np.where(marron, 0.87, 0.76)
    mult = (tono * (1 - (1 - fondo) * surco)).astype(np.float32)
    col[esc] *= mult[esc, None]
    domo = suave(e / (tam * 0.11))
    alto[esc] = (tam * 0.032 * domo * np.where(marron, 0.7, 1.0))[esc]

    # --- placas del vientre: surcos en arco, como en la lateral
    h_v0 = forma.SUELO_Y - y_v
    tb = np.clip((h_v0 - h) / np.maximum(h_v0, 6), 0, 1)
    ux = u - (2.0 * tb - 9.0 * tb * tb)
    pl = np.array(PLACAS, np.float32)
    j = np.clip(np.searchsorted(pl, ux), 1, len(pl) - 1)
    a_, b_ = pl[j - 1], pl[j]
    dp = np.minimum(np.abs(ux - a_), np.abs(b_ - ux))
    dp = np.where(ux < pl[0], pl[0] - ux, dp)
    d_borde = np.clip(y - y_v, 0, None)              # surco entre el vientre y las escamas de encima
    dv_ = np.minimum(dp, d_borde + 0.2)
    ancho_p = 0.40 * grosor * np.clip(tam / 18, 0.6, 1.0)
    surco_p = 1 - suave((dv_ - ancho_p * 0.4) / (ancho_p * 1.1))
    frac = np.clip((ux - a_) / np.maximum(b_ - a_, 1), 0, 1)
    tono_p = (1 + np.array([0, .018, -.014, .01, -.02, .014, -.006], np.float32)[j % 7]) * (1 + 0.4 * (pincel - 1))
    # cada banda: clara en el medio, algo más oscura junto a las dos junturas y a las escamas de encima
    tono_p *= 0.95 + 0.085 * suave(dp / 5.5) + 0.04 * (0.5 - frac)
    tono_p *= 1 - 0.08 * np.exp(-d_borde / 2.5)
    tono_p *= 0.975 + 0.07 * suave(1 - tb * 2.2)
    mp = (tono_p * (1 - 0.21 * surco_p)).astype(np.float32)
    plv = cuerpo_m & vientre
    col[plv] *= mp[plv, None]
    gar = cabeza & (etq == 2)                        # las ventrales siguen por la garganta, sin escalón
    w_ = suave((u - (u_cab - 16)) / 14) * suave((18 - h) / 7)
    col[gar] *= (1 + (mp - 1) * w_)[gar, None]
    alto[plv] = (np.clip(tam / 18, 0.5, 1) * suave(dv_ / 3.5) * (0.6 + 0.6 * frac))[plv]

    # sombra propia de la franja marrón hacia abajo
    m_ = esc & marron
    col[m_] *= (0.93 + 0.10 * suave((y_v - y) / 18))[m_, None]
    # la luz del comparador (y la del juego) ya apaga el flanco; la lámina es más plana: se aclara abajo
    f = np.clip((h - hb) / np.maximum(ht - hb, 1), 0, 1)
    col *= (1 + 0.14 * suave((0.75 - f) / 0.55))[:, None]        # también bajo la cara: sin escalón

    # --- calaveras (planas, sin surcos dentro)
    xc = CEN_U0 + (u - forma.U0) / PX_CEN
    yc = CEN_EJE + v / PX_CEN
    arriba = h > hb + 0.42 * (ht - hb)
    cob, sd = calaveras(xc, yc, arriba & cuerpo_m)
    # entre la calavera y el hueso no hay marrón: la teja la rodea
    orla = (sd < 3.0) & (etq == 1) & arriba
    col[orla] = np.array(ALBEDO["teja"], np.float32) * (mult * 0.98)[orla, None]
    etq[orla] = 0
    liso = suave(1 - sd / 0.8)                        # dentro de la caja del cráneo, sin relieve
    alto = alto * (1 - liso) + (tam * 0.05) * liso
    hueso = np.array(ALBEDO["calavera"], np.float32)
    var = (1 + 0.09 * (ruido3(P, 6.0, 7) - 0.5) + 0.04 * (ruido3(P, 2.6, 8) - 0.5)
           - 0.05 * suave((v - 4) / 22))
    dentro = sd < 0                                   # cuencas y nariz: teja lisa, sin surcos
    col[dentro] = np.array(ALBEDO["teja"], np.float32) * (0.97 * pincel)[dentro, None]
    etq[dentro] = 0
    col = col * (1 - cob[:, None]) + (hueso[None, :] * var[:, None]) * cob[:, None]
    etq[cob > 0.5] = 3

    # --- cabeza: pincel y surcos oscuros entre las placas
    import cabeza as cab
    zc = np.nonzero((u < 122) & (h > 0))[0]
    a_ = cab.arcos_de(u[zc], v[zc], h[zc])
    sd_ = cab.surcos(u[zc], a_, None)
    col[zc[cabeza[zc]]] *= (0.95 * pincel[zc[cabeza[zc]]])[:, None]
    junto_ = 1 - suave((sd_ - 0.5) / 1.3)
    col[zc] *= (1 - 0.22 * junto_)[:, None]
    alto[zc] *= suave((sd_ - 0.5) / 4.0)
    alto *= suave((u - u_cab) / 7)                    # sin escalón de relieve donde acaba la cabeza

    # --- montar imágenes
    img = np.zeros((H, W, 3), np.float32)
    img[val] = np.clip(col, 0, 1)
    suavizar_fronteras(img, etq, val)
    rel = np.zeros((H, W), np.float32)
    rel[val] = alto
    normal = mapa_normal(pos, rel, val)
    colores = np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1], [1, 1, 1]], np.float32)
    lab = np.zeros((H, W, 3), np.float32)
    lab[val] = colores[etq]

    os.makedirs(MAPAS, exist_ok=True)
    for nombre, arr in (("color", img), ("normal", normal), ("etiquetas", lab)):
        arr = rellenar(arr, val, 10)
        util.guardar(os.path.join(MAPAS, nombre + ".png"), arr[::-1])
    print("PIEL texeles=%d en %.1f s" % (n, time.time() - t0))


def suavizar_fronteras(img, etq, val, pasadas=2):
    """Quita los dientes de sierra donde dos colores se tocan sin junta: media 3x3 solo en esa franja."""
    cls = np.full((H, W), -1, np.int8)
    cls[val] = etq
    borde = np.zeros((H, W), bool)
    for eje in (0, 1):
        for d in (1, -1):
            borde |= (np.roll(cls, d, eje) != cls) & (np.roll(cls, d, eje) >= 0)
    borde &= val
    for eje in (0, 1):
        for d in (1, -1):
            borde |= np.roll(borde, d, eje) & val
    ys, xs = np.nonzero(borde)
    for _ in range(pasadas):
        suma = np.zeros((len(ys), 3), np.float32)
        peso = np.zeros(len(ys), np.float32)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                yy, xx = (ys + dy) % H, (xs + dx) % W
                p = val[yy, xx].astype(np.float32) * (2 - abs(dx)) * (2 - abs(dy))
                suma += img[yy, xx] * p[:, None]
                peso += p
        img[ys, xs] = suma / peso[:, None]


def mapa_normal(pos, rel, val):
    """Normales en espacio tangente (U = columnas, V = filas hacia arriba)."""
    res = np.zeros((H, W, 3), np.float32)
    res[..., 2] = 1
    pend = []
    for eje in (1, 0):
        sig, ant = np.roll(val, -1, eje), np.roll(val, 1, eje)
        rs = np.where(sig, np.roll(rel, -1, eje), rel)
        ra = np.where(ant, np.roll(rel, 1, eje), rel)
        ps = np.where(sig[..., None], np.roll(pos, -1, eje), pos)
        pa = np.where(ant[..., None], np.roll(pos, 1, eje), pos)
        largo = np.sqrt(((ps - pa) ** 2).sum(2))
        pend.append(np.where(largo > 0.03, (rs - ra) / np.maximum(largo, 0.03), 0))
    FUERZA = 0.85
    nx = -np.clip(pend[0] * FUERZA, -1.5, 1.5)
    ny = -np.clip(pend[1] * FUERZA, -1.5, 1.5)
    nz = np.ones_like(nx)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    res[..., 0], res[..., 1], res[..., 2] = nx / l, ny / l, nz / l
    res[~val] = (0, 0, 1)
    return res * 0.5 + 0.5


def rellenar(arr, val, pasos):
    """Sangra los bordes de las islas UV para que no se vean costuras al filtrar."""
    arr, val = arr.copy(), val.copy()
    for _ in range(pasos):
        for eje, d in ((0, 1), (0, -1), (1, 1), (1, -1)):
            nuevo = ~val & np.roll(val, d, eje)
            if nuevo.any():
                arr[nuevo] = np.roll(arr, d, eje)[nuevo]
                val |= nuevo
    return arr


# ---------------------------------------------------------------- material
def _imagen(nombre, datos=False):
    img = bpy.data.images.load(os.path.join(MAPAS, nombre + ".png"), check_existing=False)
    if datos:
        img.colorspace_settings.name = "Non-Color"
    img.name = "vibora_" + nombre
    return img


def material_piel():
    m = bpy.data.materials.new("Piel")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.92
    b.inputs["Specular IOR Level"].default_value = 0.08
    tc = nt.nodes.new("ShaderNodeTexImage")
    tc.image = _imagen("color")
    nt.links.new(tc.outputs["Color"], b.inputs["Base Color"])
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = _imagen("normal", True)
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.uv_map = "UVMap"
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    return m


def _color_plano(nombre, rgb):
    m = bpy.data.materials.get(nombre)
    if m is None:
        return
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb]
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*lin, 1)
    m.diffuse_color = (*lin, 1)


def aplicar():
    """Pinta los mapas y deja Cuerpo y Mandibula con un solo material de piel (+ Boca)."""
    for nombre in ("Cuerpo", "Mandibula"):
        me = bpy.data.objects[nombre].data
        if "zona" not in me.attributes:      # 0 teja, 1 costado, 2 vientre, 3 boca (de forma.py)
            idx = [p.material_index for p in me.polygons]
            a = me.attributes.new("zona", "INT", "FACE")
            a.data.foreach_set("value", np.array(idx, np.int32))
    pintar()
    piel = material_piel()
    for nombre in ("Cuerpo", "Mandibula"):
        me = bpy.data.objects[nombre].data
        boca, labio = me.materials[3], me.materials[4]
        zonas = [d.value for d in me.attributes["zona"].data]
        me.materials.clear()
        me.materials.append(piel)
        me.materials.append(boca)
        me.materials.append(labio)
        for p, z in zip(me.polygons, zonas):
            p.material_index = {3: 1, 4: 2}.get(z, 0)
    # las piezas sueltas de la cabeza (cejas, sienes) comparten la teja pintada
    _color_plano("Teja", ALBEDO["teja"])
    _color_plano("Vientre", ALBEDO["vientre"])       # borde interior del labio
