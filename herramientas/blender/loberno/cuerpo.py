# -*- coding: utf-8 -*-
"""Loberno, parte `cuerpo`: tronco, muñón de cuello, cuatro patas, zarpas, garras, pelaje de la cruz hacia atrás,
flecos y todo el color del cuerpo. Ver docs/conceptos/loberno/PLAN_AGENTES.md, ENCARGO_ESCULTORES.md y
CORRECCIONES_R1.md (segunda ronda: patas gruesas, zarpas grandes, relieve de pelo, anca, manchas nítidas).

  powershell -ExecutionPolicy Bypass -File herramientas\\blender\\loberno\\lanzar.ps1 herramientas\\blender\\loberno\\cuerpo.py
  ... -Argumentos "1"          calidad final (por defecto borrador, 2)
  ... -Argumentos "1 pocas"    solo lado, tres cuartos por detrás y patas

Objetos: Cuerpo (piel cerrada con relieve de pelo), Garras, Cuerpo_mechones_relieve (plumas acostadas: paletilla,
franja crema, dientes del paso rojo-pardo; para hornear), Cuerpo_mechones_silueta (cruz, flecos de vientre y codo;
geometría en el juego). Salida: output/loberno/partes/cuerpo.blend
"""
import os
import sys
import math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T

ARG = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
T.CALIDAD = float(ARG[0]) if ARG and ARG[0].replace(".", "").isdigit() else 2.0
POCAS = "pocas" in ARG
C = T.CALIDAD

A = {n: T.artic(n) for n in T.ARTIC_PX}


def v3(*a):
    return np.array(a, np.float32)


# ------------------------------------------------------------------ tronco: perfil por estaciones de Y
#        Y      lomo   vientre  semiancho
PERFIL = [(-1.60, 2.34, 1.60, 0.40),          # R8: pecho hondo, vientre recogido, cintura estrecha
          (-1.25, 2.48, 1.30, 0.52),
          (-1.00, 2.53, 1.19, 0.58),
          (-0.60, 2.49, 1.22, 0.60),
          (-0.20, 2.42, 1.40, 0.58),
          (0.17, 2.39, 1.58, 0.55),
          (0.55, 2.43, 1.73, 0.55),
          (0.95, 2.49, 1.81, 0.51),
          (1.30, 2.38, 1.86, 0.40)]
_P = np.array(PERFIL, np.float64)
_TAB = [T.catmull(_P[:, (0, k)], 10)[0] for k in (1, 2, 3)]
YA, YB = float(_P[0, 0]), float(_P[-1, 0])


def perfil(y):
    """(lomo, vientre, semiancho) de la piel del tronco en la estación y."""
    y = np.clip(y, YA, YB)
    return [np.interp(y, t[:, 0], t[:, 1]).astype(np.float32) for t in _TAB]


def zb_en(y):
    return float(perfil(np.array([y], np.float32))[1][0])


def alto_crema(y):
    """Hasta dónde sube la franja crema por encima de la línea del vientre (más detrás del codo)."""
    top = np.interp(y, (-1.30, -1.05, -0.80, -0.45, -0.1, 0.3, 0.62, 0.90), (1.48, 1.45, 1.45, 1.52, 1.64, 1.78, 1.87, 1.84))
    r = np.maximum(top - perfil(np.atleast_1d(np.asarray(y, np.float32)))[1], 0.0)
    return r if np.ndim(y) else float(np.ravel(r)[0])


def tronco(p):
    y = np.clip(p[:, 1], YA, YB)
    dy = p[:, 1] - y
    zt, zb, hw = perfil(y)
    zc, rz = (zt + zb) * 0.5, (zt - zb) * 0.5
    dz = p[:, 2] - zc
    s = dz / rz
    # sección de huevo: quilla estrecha abajo (pecho hondo), algo recogida arriba
    rx = hw * (1.0 - 0.24 * np.clip(-s, 0, 1) ** 2.0 - 0.14 * np.clip(s, 0, 1) ** 2)
    x = p[:, 0]
    k0 = np.sqrt((x / rx) ** 2 + (dz / rz) ** 2)
    k1 = np.sqrt((x / rx ** 2) ** 2 + (dz / rz ** 2) ** 2)
    d = np.where(k1 > 1e-6, k0 * (k0 - 1.0) / np.maximum(k1, 1e-6), -np.minimum(rx, rz))
    return np.where(np.abs(dy) > 0, np.sqrt(np.maximum(d, 0) ** 2 + dy ** 2), d).astype(np.float32)


def nucleo(p):
    """Tronco + grupa + cuello + pecho, sin patas."""
    d = tronco(p)
    d = T.union_s(d, T.elipsoide(p, (0, 0.98, 2.06), (0.57, 0.58, 0.47)), 0.14)          # grupa redonda y potente
    d = T.union_s(d, T.capsula(p, (0, -1.05, 2.03), A["base_craneo"] + v3(0, 0.05, -0.04), 0.48, 0.27), 0.16)
    d = T.union_s(d, T.elipsoide(p, (0, -1.34, 1.66), (0.31, 0.24, 0.44)), 0.14)          # antepecho hondo
    return d


# ------------------------------------------------------------------ patas
def aplastar(q, zs, xs, f, ys=None, fy=1.0):
    """Estrecha (f > 1) o engorda (f < 1) en X, y en Y con fy, alrededor del eje de la pata."""
    cx = np.interp(q[:, 2], zs, xs).astype(np.float32)
    r = q.copy()
    r[:, 0] = cx + (q[:, 0] - cx) * f
    if ys is not None:
        cy = np.interp(q[:, 2], zs, ys).astype(np.float32)
        r[:, 1] = cy + (q[:, 1] - cy) * fy
    return r


def afinar(q, zs, xs, ys):
    """R9: la pata se afina hacia abajo (caña, carpo y metatarso esbeltos), sobre todo en X."""
    w = T.suave(q[:, 2], 1.00, 0.72)
    cx = np.interp(q[:, 2], zs, xs).astype(np.float32)
    cy = np.interp(q[:, 2], zs, ys).astype(np.float32)
    r = q.copy()
    r[:, 0] = cx + (q[:, 0] - cx) * (1.0 + 0.30 * w)
    r[:, 1] = cy + (q[:, 1] - cy) * (1.0 + 0.40 * w)
    return r


PATA_DX = 0.05                                   # las patas salen algo más separadas: el tórax es más ancho
GORDO_Y = 1.0 / 1.15                             # +15 % de grosor de lado


ZARPA_DX = 0.03                                  # la zarpa va algo abierta respecto del hueso
DEDOS_X = (-0.138, -0.046, 0.046, 0.138)
DEDOS_L = (0.12, 0.20, 0.20, 0.12)


ZS = 1.10                                        # R8: zarpas un 30-40 % más grandes (escala entera, sin estirar)


def _zc(cx, yb):
    return v3(cx + ZARPA_DX + PATA_DX, yb + 0.05, 0.0)


def dedos0(cx, yb):
    """[(arranque, punta, r0, r1)] de los cuatro dedos de una zarpa que mira a -Y, sin escalar."""
    cx = cx + ZARPA_DX + PATA_DX
    fx, fl = (0.95, 0.90) if yb > 0 else (1.0, 1.0)          # trasera: dedos algo más cortos
    return [(v3(cx + xo * 0.86 * fx, yb + 0.02, 0.15), v3(cx + xo * fx, yb - ln * fl, 0.088), 0.070, 0.088)
            for xo, ln in zip(DEDOS_X, DEDOS_L)]


def dedos(cx, yb):
    c = _zc(cx, yb)
    return [(c + (a - c) * ZS, c + (b - c) * ZS, r0 * ZS, r1 * ZS) for a, b, r0, r1 in dedos0(cx, yb)]


def zarpa(q, cx, yb):
    c = _zc(cx, yb)
    return zarpa0(c[None, :] + (q - c[None, :]) / ZS, cx, yb) * ZS


def zarpa0(q, cx, yb):
    q = q.astype(np.float32)
    palma = T.elipsoide(q, (cx + ZARPA_DX + PATA_DX, yb + 0.10, 0.14), (0.165, 0.15, 0.15))
    dd = dedos0(cx, yb)
    dt = None
    for a, b, r0, r1 in dd:
        t = T.capsula(q, a, b, r0, r1)
        dt = t if dt is None else np.minimum(dt, t)
    d = T.union_s(palma, dt, 0.02)
    for i in range(3):        # surcos hondos entre dedos
        m0 = (dd[i][0] + dd[i + 1][0]) * 0.5 + v3(0, 0.05, 0.09)
        m1 = (dd[i][1] + dd[i + 1][1]) * 0.5
        m1[1] = max(dd[i][1][1], dd[i + 1][1][1]) + 0.02
        m1[2] = 0.135
        g = np.minimum(T.capsula(q, m0, m1, 0.016, 0.026), T.capsula(q, m1, m1 + v3(0, -0.10, -0.20), 0.026, 0.034))
        d = T.resta_s(d, g, 0.012)
        # tajo vertical entre dedo y dedo, de la punta hasta la palma: cada dedo queda con volumen propio
        s = np.clip((q[:, 1] - m1[1]) / (m0[1] - m1[1]), -1.0, 1.0)
        xl = m1[0] + (m0[0] - m1[0]) * s
        tajo = np.maximum(np.abs(q[:, 0] - xl) - 0.011, q[:, 1] - (yb + 0.035))
        d = T.resta_s(d, tajo, 0.014)
    return d


def pata_del(q):
    h, c, k, z = A["hombro"], A["codo"], A["carpo"], A["zarpa_del"]
    zs, xs = (z[2], k[2], c[2], h[2]), (z[0], k[0], c[0], h[0])
    q = q - v3(PATA_DX, 0, 0)
    ysd = (z[1] + 0.12, k[1], c[1], h[1])
    qa = aplastar(q, zs, xs, 1.03, ysd, GORDO_Y)
    qb = aplastar(q, zs, xs, 1.28, ysd, GORDO_Y)                                            # brazo menos ancho de frente
    esc = T.elipsoide(q, (0.35, -1.10, 2.00), (0.22, 0.38, 0.52), rot=(-17, 0, 0))          # paletilla
    sup = T.union_s(esc, T.capsula(qb, h, c, 0.285, 0.26), 0.10)                            # brazo
    sup = T.union_s(sup, T.esfera(q, h + v3(-0.02, -0.04, 0.0), 0.225), 0.08)               # punta del hombro
    sup = T.union_s(sup, T.elipsoide(q, (0.39, -0.84, 1.58), (0.16, 0.27, 0.37), rot=(20, 0, 0)), 0.09)  # tríceps
    qa = afinar(qa, zs, xs, ysd)
    inf = T.capsula(qa, c, k, 0.265, 0.232)                                                 # antebrazo
    inf = T.union_s(inf, T.esfera(qa, c + v3(0, 0.13, 0.05), 0.17), 0.07)                   # codo (olécranon)
    inf = T.union_s(inf, T.elipsoide(qa, c + v3(0, -0.08, -0.20), (0.18, 0.16, 0.29)), 0.07)  # extensores
    inf = T.union_s(inf, T.elipsoide(qa, c + v3(0, 0.09, -0.26), (0.155, 0.14, 0.27)), 0.07)  # flexores
    inf = T.union_s(inf, T.esfera(qa, k + v3(0, -0.03, 0.0), 0.285), 0.04)                  # carpo
    inf = T.union_s(inf, T.esfera(qa, k + v3(0, 0.16, -0.05), 0.11), 0.05)                  # almohadilla del carpo
    inf = T.union_s(inf, T.capsula(qa, k, z + v3(0, 0.07, 0.12), 0.235, 0.235), 0.04)       # metacarpo
    inf = T.union_s(inf, zarpa(q + v3(PATA_DX, 0, 0), z[0], z[1]), 0.03)
    return T.union_s(sup, inf, 0.08)


def pata_tra(q):
    h, r, c, z = A["cadera"], A["rodilla"], A["corvejon"], A["zarpa_tra"]
    zs, xs = (z[2], c[2], r[2], h[2]), (z[0], c[0], r[0], h[0])
    q = q - v3(PATA_DX, 0, 0)
    yst = (z[1] + 0.12, c[1], r[1], h[1])
    qa = aplastar(q, zs, xs, 1.5, yst, GORDO_Y)
    sup = T.elipsoide(q, (0.36, 0.90, 1.78), (0.235, 0.62, 0.74), rot=(-22, 0, 0))         # muslo con masa de lado
    sup = T.union_s(sup, T.elipsoide(q, (0.37, 1.20, 1.86), (0.21, 0.31, 0.45), rot=(-10, 0, 0)), 0.10)  # nalga
    sup = T.union_s(sup, T.esfera(qa, r + v3(-0.02, -0.03, 0.02), 0.25), 0.07)                # rodilla
    qa = afinar(aplastar(q, zs, xs, 1.30, yst, GORDO_Y), zs, xs, yst)
    qm = qa
    sup = T.inter_s(sup, 0.14 - q[:, 0], 0.06)                                              # ingle limpia
    inf = T.capsula(aplastar(q, zs, xs, 1.5, yst, GORDO_Y), r, c + (r - c) * 0.35, 0.265, 0.25)   # pierna alta
    inf = T.union_s(inf, T.capsula(qa, r, c, 0.24, 0.20), 0.06)                            # pierna
    inf = T.union_s(inf, T.elipsoide(qa, (0.41, 1.06, 1.33), (0.19, 0.19, 0.28), rot=(40, 0, 0)), 0.07)  # gemelo
    inf = T.union_s(inf, T.esfera(qa, c + v3(0, 0.15, 0.10), 0.13), 0.05)                   # punta del corvejón
    inf = T.union_s(inf, T.esfera(qa, c + v3(0.01, 0.02, 0), 0.255), 0.03)                     # corvejón marcado
    inf = T.union_s(inf, T.capsula(qm, c + v3(0, -0.03, 0), z + v3(0, 0.09, 0.14), 0.225, 0.225), 0.05)  # metatarso
    inf = T.union_s(inf, zarpa(q + v3(PATA_DX, 0, 0), z[0], z[1]), 0.03)
    return T.union_s(sup, inf, 0.09)


def cuerpo_sdf(p):
    d = nucleo(p)
    q = T.espejo(p)
    d = T.union_s(d, pata_del(q), 0.09)
    d = T.union_s(d, pata_tra(q), 0.10)
    return np.maximum(d, -p[:, 2])        # plantas planas en el suelo


def garras_sdf(p):
    q = T.espejo(p)
    d = np.full(len(p), 1e9, np.float32)
    for n in ("zarpa_del", "zarpa_tra"):
        z = A[n]
        for a, b, r0, r1 in dedos(z[0], z[1]):
            u = (b - a) / np.linalg.norm(b - a)
            ini = b + u * 0.065 * ZS + v3(0, 0, 0.02 * ZS)
            med = ini + v3(0, -0.028, -0.022) * ZS
            fin = med + v3(0, -0.012, -0.034) * ZS
            g = T.union_s(T.capsula(q, ini, med, 0.031 * ZS, 0.024 * ZS), T.capsula(q, med, fin, 0.024 * ZS, 0.010 * ZS), 0.012)
            d = np.minimum(d, g)
    return np.maximum(d, -p[:, 2] + 0.004)


# ------------------------------------------------------------------ esculpir
T.nueva()
T.coleccion("cuerpo")
with T.cronometro("piel"):
    piel = T.malla_sdf("Cuerpo", cuerpo_sdf, (-1.1, -2.3, -0.06), (1.1, 1.8, 2.75), voxel=0.0085, suavizar=2,
                       margen=2.2)
with T.cronometro("garras"):
    garras = T.malla_sdf("Garras", garras_sdf, (-1.0, -2.15, -0.02), (1.0, 1.1, 0.32), voxel=0.004, suavizar=1)


# ------------------------------------------------------------------ flujo del pelo y relieve de pelo corto
def flujo_v(P):
    """Hacia dónde va la punta: a la cola en el lomo, atrás y abajo en los costados, abajo en las patas, adelante
    en los dedos."""
    P = np.asarray(P, np.float32)
    x, z = P[:, 0], P[:, 2]
    s = np.clip(np.abs(x) / 0.42, 0, 1)
    g = T.ruido(P, 1.4, 2, 7)
    F = np.stack([0.08 * np.sign(x) * s, np.ones(len(P), np.float32), -0.62 * s - 0.05 + 0.30 * g], axis=1)
    wp = T.suave(z, 1.50, 1.05)[:, None]
    F = F * (1 - wp) + np.stack([0.15 * g, np.full(len(P), 0.22, np.float32), -np.ones(len(P), np.float32)], axis=1) * wp
    wz = T.suave(z, 0.34, 0.16)[:, None]
    F = F * (1 - wz) + np.array((0.0, -1.0, -0.25), np.float32)[None, :] * wz
    return F.astype(np.float32)


def mullido(co):
    """Fino en las patas, mullido en costado, lomo y muslo."""
    return 0.005 + 0.012 * T.suave(co[:, 2], 0.85, 1.40)


with T.cronometro("relieve de pelo"):
    esc = max(1.0, C * 0.8)
    T.relieve_pelo(piel, flujo_v, tam=0.085 * esc, ancho=0.026 * esc, profundidad=mullido, veta=0.45, azar_ang=14,
                   oscurecer=0.15, tono=0.08, semilla=2)


# ------------------------------------------------------------------ manchas (elipses irregulares de borde limpio)
# costado izquierdo (+X), copiado de la vista «lado»: (px, py del recorte x3, semieje mayor, menor, ángulo del mayor)
MANCHAS_LADO = [
    # paletilla y hombro (R9: medianas, ovaladas, separadas)
    (515, 215, 28, 22, 80), (590, 228, 26, 20, 60), (500, 292, 19, 15, 80), (545, 275, 15, 11, 75),
    (603, 290, 13, 10, 10), (655, 255, 22, 14, 15), (715, 238, 15, 11, 20), (465, 258, 11, 9, 0),
    (450, 350, 16, 13, 80), (505, 385, 12, 10, 0), (425, 295, 12, 10, 0), (485, 338, 10, 8, 0), (560, 330, 11, 9, 30),
    # (la hilera del lomo va en MANCHAS_LOMO, vista desde arriba)
    # anca y muslo, bajando hasta media pata
    (968, 198, 28, 20, 15), (930, 262, 23, 19, 70), (1040, 250, 21, 15, 55), (1005, 312, 23, 13, 78),
    (986, 256, 12, 9, 70), (1053, 336, 15, 10, 70), (972, 332, 11, 9, 0), (1012, 380, 15, 11, 70),
    (950, 402, 16, 12, 80), (1000, 432, 12, 9, 0), (1068, 290, 10, 8, 70), (928, 172, 17, 9, 0),
    (1030, 222, 9, 7, 0), (962, 455, 10, 8, 80),
]
# lomo visto desde arriba (x, y, semieje a lo largo, semieje a lo ancho)
# R11: manchas dorsales grandes de la cruz a la grupa (la cámara del juego mira desde arriba)
_DORSO = [(0.16, -0.40, 0.15, 0.11), (0.18, 0.02, 0.16, 0.12), (0.15, 0.45, 0.14, 0.11), (0.19, 0.86, 0.15, 0.12),
          (0.14, 1.24, 0.12, 0.10), (0.40, -0.62, 0.13, 0.10), (0.42, -0.18, 0.15, 0.11), (0.38, 0.25, 0.13, 0.10),
          (0.37, 0.65, 0.12, 0.10), (0.33, 1.40, 0.10, 0.08), (0.30, -0.80, 0.11, 0.09),
          (0.50, -0.40, 0.12, 0.10), (0.51, 0.05, 0.13, 0.10), (0.49, 0.46, 0.11, 0.09)]
MANCHAS_LOMO = _DORSO + [(-x * 0.95, y + (0.17 if x < 0.3 else -0.15), a * 0.95, b) for x, y, a, b in _DORSO] + \
               [(0.0, -0.18, 0.09, 0.06), (0.02, 0.24, 0.09, 0.06), (-0.02, 0.66, 0.09, 0.06), (0.0, 1.06, 0.085, 0.06)]
ESC_MANCHA = 1.85
ESC_DORSO = 1.18


def poner_mancha(lista, P, N, ra, rb, eje, semilla):
    n = N / max(np.linalg.norm(N), 1e-9)
    t1 = np.asarray(eje, np.float64)
    t1 = t1 - n * float(t1 @ n)
    if np.linalg.norm(t1) < 1e-4:
        t1 = np.cross(n, (1.0, 0.0, 0.0))
    t1 = t1 / np.linalg.norm(t1)
    lista.append([P.astype(np.float32), n.astype(np.float32), t1.astype(np.float32),
                  np.cross(n, t1).astype(np.float32), float(ra), float(rb), int(semilla)])


manchas = []
_rm = np.random.RandomState(5)
for i, (ix, iy, ia, ib, ang) in enumerate(MANCHAS_LADO):
    yy, zz = T.lado(978 + ix / 3.0, 5 + iy / 3.0)
    # R8: tamaños muy distintos (las grandes crecen, las chicas encogen) y formas como en la lámina, no lunares
    ib = max(ib, 0.55 * ia)
    ra, rb = ia / 3.0 * T.K * ESC_MANCHA, ib / 3.0 * T.K * ESC_MANCHA
    for sx in (1, -1):
        if sx < 0:      # costado derecho: parecido, no reflejado
            if _rm.rand() < 0.12:
                continue
            yy, zz = yy + _rm.uniform(-0.13, 0.13), zz + _rm.uniform(-0.09, 0.07)
            ra, rb, ang = ra * _rm.uniform(0.8, 1.2), rb * _rm.uniform(0.8, 1.2), ang + _rm.uniform(-25, 25)
        P, N = T.rayo(piel, (2.0 * sx, yy, zz), (-sx, 0, 0))
        if P is None:
            P, N = T.rayo(piel, (0.12 * sx, yy, 4.0), (0, 0, -1))
        if P is not None:
            a = math.radians(ang)
            poner_mancha(manchas, P, N, ra, rb, (0, math.cos(a), math.sin(a)), 100 + i + (0 if sx > 0 else 400))
for i, (x, yy, ra, rb) in enumerate(MANCHAS_LOMO):
    P, N = T.rayo(piel, (x, yy, 4.0), (0, 0, -1))
    if P is not None:
        poner_mancha(manchas, P, N, ra * ESC_DORSO, rb * ESC_DORSO, (0, 1, 0), 900 + i)
for i, (x, zz, ra, rb, ang) in enumerate([(0.24, 2.12, 0.13, 0.09, 60), (-0.22, 1.98, 0.12, 0.08, -50),
                                         (0.36, 1.72, 0.11, 0.07, 80), (-0.38, 1.62, 0.10, 0.07, 95),
                                         (0.30, 1.40, 0.07, 0.05, 85), (-0.30, 2.25, 0.07, 0.05, 20)]):
    P, N = T.rayo(piel, (x, 3.0, zz), (0, -1, 0))        # grupa y nalgas vistas por detrás
    if P is not None:
        a = math.radians(ang)
        poner_mancha(manchas, P, N, ra, rb, (math.cos(a), 0, math.sin(a)), 950 + i)
for _ in range(3):        # las que se pisan encogen hasta separarse: nítidas, sin cacahuetes
    for i in range(len(manchas)):
        for j in range(i + 1, len(manchas)):
            a, b = manchas[i], manchas[j]
            d = float(np.linalg.norm(a[0] - b[0]))
            s = 0.3 * (a[4] + b[4]) + 0.7 * (a[4] + b[4] + a[5] + b[5]) * 0.5
            if d < 1.08 * s:
                f = max(d / (1.08 * s), 0.62)
                for m in (a, b):
                    m[4], m[5] = m[4] * f, m[5] * f
manchas = [m for m in manchas if m[4] > 0.028]
print("MANCHAS", len(manchas))


def mascara(co, no, irregular=0.44, borde=0.14):
    m = np.zeros(len(co), np.float32)
    for c, n, t1, t2, ra, rb, s in manchas:
        cerca = np.all(np.abs(co - c) < ra * 1.8, axis=1)
        if not cerca.any():
            continue
        q = co[cerca] - c
        h = q @ n
        d = np.sqrt(((q @ t1) / ra) ** 2 + ((q @ t2) / rb) ** 2)
        d = d * (1 + irregular * T.ruido(co[cerca], 0.40 / ra, 2, s) + 0.14 * T.ruido(co[cerca], 1.3 / ra, 1, s + 7))
        v = T.suave(d, 1 + borde, 1 - borde) * ((np.abs(h) < ra * 1.1) & (no[cerca] @ n > -0.05))
        m[cerca] = np.maximum(m[cerca], v)
    return m


# ------------------------------------------------------------------ color
LIM_DEL, LIM_TRA = 1.00, 0.95       # a media caña: centro del paso rojo -> pardo


def dientes(co):
    """Ruido en mechas verticales alrededor de la pata: la frontera del pardo sube y baja en dientes."""
    return T.ruido(co * v3(5.5, 5.5, 1.0), 1.0, 1, 8)


def peso_pata(q):
    """0 rojo … 1 pardo-negro."""
    y, z = q[:, 1], q[:, 2]
    dn = 0.12 * dientes(q)
    del_ = T.suave(z, LIM_DEL + 0.34 + dn, LIM_DEL - 0.20 + dn) * (y < -0.3)
    tra = T.suave(z, LIM_TRA + 0.34 + dn, LIM_TRA - 0.20 + dn) * (y > 0.3)
    return np.maximum(del_, tra)


def peso_crema(q):
    y, z = q[:, 1], q[:, 2]
    _, zb, _ = perfil(y)
    lim = zb + alto_crema(y) * (0.95 + 0.15 * T.ruido(q * v3(2, 9, 0.5), 1.0, 2, 5))      # borde en mechas
    w = T.suave(z, lim + 0.05, lim - 0.04) * T.suave(np.abs(nucleo(q)), 0.14, 0.08)     # degradado, sin corte duro
    return w * T.suave(y, -1.50, -1.36) * T.suave(y, 1.05, 0.85)


TONO = np.array((1.0, 1.0, 1.0), np.float32)[None, :]      # teja más profundo y rojo
CREMA = "crema"
MANCHA = T.hex_rgb("#521f24")       # granate opaco
PATA = T.hex_rgb("pata") * 0.55 + T.hex_rgb("#40363e") * 0.45                 # calcetín algo más frío


def oclusion(co, no):
    """Sombra pintada bajo la melena, en el vientre, entre las patas y en el arranque de la cola."""
    y, z = co[:, 1], co[:, 2]
    o = 0.10 * T.suave(y, -0.85, -1.30) * T.suave(z, 1.5, 1.9)
    o = np.maximum(o, 0.20 * T.suave(np.linalg.norm(co - A["cola_0"], axis=1), 0.50, 0.15))
    o = np.maximum(o, 0.05 * T.suave(z, 2.0, 1.4) * T.suave(z, 0.9, 1.2))
    o = np.maximum(o, 0.14 * np.clip(-no[:, 2], 0, 1) * (z > 0.4))
    return o


def tono_alto(co):
    """1 en costados y patas; 0,85/0,95 en el alto del lomo y en la cruz."""
    co = np.asarray(co, np.float32)
    zt = perfil(co[:, 1])[0]
    w = T.suave(co[:, 2], zt - 0.42, zt - 0.10) * T.suave(co[:, 1], 1.5, 1.1)
    return 1.0 - 0.10 * w


def pelaje(co, no, peinado=True):
    co = np.asarray(co, np.float32)
    no = np.asarray(no, np.float32)
    q = T.peinar(piel, co, flujo_v, 0.025) if peinado else co     # borde de mancha nítido, apenas peinado
    q2 = T.peinar(piel, co, flujo_v, 0.11) if peinado else co
    c = T.base_color(co, "teja") * TONO * (0.96 + 0.05 * T.ruido(co, 2.3, 2, 3)[:, None])
    c = np.asarray(c, np.float32) * tono_alto(co)[:, None]                       # ×0,85 en el alto del lomo y la cruz
    c = T.mezclar(c, MANCHA, mascara(q, no))
    c = T.mezclar(c, CREMA, peso_crema(q2))
    wb = np.clip(np.maximum(no[:, 1] * 1.6, -no[:, 0] * np.sign(co[:, 0]) * 1.6) - 0.2, 0, 1)   # brazo alto por detrás y por dentro
    wb = wb * T.suave(co[:, 2], 1.72, 1.55) * T.suave(co[:, 2], 1.10, 1.25) * T.suave(co[:, 1], -1.30, -1.15) * T.suave(co[:, 1], -0.55, -0.70)
    c = np.asarray(c, np.float32) * (1.0 - oclusion(co, no))[:, None]
    w = peso_pata(q2)
    c = np.asarray(c, np.float32)
    oscuro = PATA[None, :] * 1.18 * (0.92 + 0.10 * T.ruido(co, 5.0, 2, 4)[:, None])
    c = c * (1 - w[:, None]) + oscuro * w[:, None]
    # almohadillas y planta algo más oscuras
    return np.clip(c * (1.0 - 0.18 * T.suave(co[:, 2], 0.05, 0.0))[:, None], 0, 1)


with T.cronometro("pintar piel"):
    T.pintar(piel, pelaje)
    T.pintar(garras, lambda co, no: T.degradado(co[:, 2], [(0.02, "#5a3e36"), (0.09, "#4a302c"), (0.16, "#3e2a28")]))


# ------------------------------------------------------------------ mechones blandos (recetas de prueba_pelo.py)
def zona_dientes(sx):
    def f(co, no):
        y, z = co[:, 1], co[:, 2]
        lim = np.where(y < 0, LIM_DEL, LIM_TRA)
        alto = 0.10 + 0.16 * (0.5 + 0.5 * dientes(co))          # banda de altura desigual
        en = (np.abs(y) > 0.3) & (no[:, 0] * sx > -0.35) & (z > lim + 0.02) & (z < lim + alto) & (co[:, 0] * sx > 0.10) & (np.abs(no[:, 2]) < 0.6)
        return en * (np.abs(nucleo(co)) > 0.10)
    return f


PICO = dict(T.BLANDO, afilado=2.5, panza=0.22, fondo_estria=0.04, flecos=(1, 3))     # R8: estrechos y de punta


def zona_capa(y0, y1):
    """Capa de cruz: lomo y alto de los costados; baja mucho por la paletilla y se recoge hacia atrás."""
    def f(co, no):
        y, z = co[:, 1], co[:, 2]
        zt = perfil(y)[0]
        baja = np.interp(y, (-1.15, -0.92, -0.72), (0.22, 0.14, 0.04))
        return (y > y0) & (y <= y1) & (z > zt - baja) & (no[:, 2] > -0.25)
    return f


def largo_capa(P):
    return np.interp(P[:, 1], (-1.10, -0.72), (0.50, 0.36))


with T.cronometro("plumas"):
    rel_dientes, fl_patas, fl_vientre, fl_grupa, fl_capa = [], [], [], [], []
    for y0, y1, inc, sem in ((-1.15, -0.92, (9, 14), 30), (-0.92, -0.72, (5, 9), 31)):
        fl_capa += T.sembrar_plumas(piel, flujo_v, largo=largo_capa, ancho=lambda P: largo_capa(P) / 4.0,
                                    donde=zona_capa(y0, y1), densidad=1.0, mezcla=0.5, menor=(0.6, 0.85), azar=0.35,
                                    azar_ang=13, inclinacion=inc, curva=(0, 6), arco=(-14, -2), garfio=(-20, -4),
                                    onda=(-3, 3), torsion=(-6, 6), arco_por_lado=True, semilla=sem, **PICO)
    for sx in (1, -1):
        # dientes del paso rojo -> calcetín: pocos; el paso es sobre todo degradado pintado
        rel_dientes += T.sembrar_plumas(piel, flujo_v, largo=0.27, ancho=0.08, grosor=0.05, donde=zona_dientes(sx),
                                        densidad=0.25, mezcla=0.5, menor=(0.6, 0.85), azar=0.35, azar_ang=9,
                                        inclinacion=(3, 6), curva=(-2, 3), arco=(-8, 8), garfio=(-8, 8),
                                        semilla=40 + sx, **PICO)
        # vientre: mechones estrechos y puntiagudos, de la franja crema hacia atrás y abajo, en dos filas irregulares
        cam = []
        for yy in np.linspace(-0.80, 0.08, 8):
            P, _ = T.rayo(piel, (3.0 * sx, yy, zb_en(yy) + 0.80 * alto_crema(float(yy))), (-sx, 0, 0))
            if P is not None:
                cam.append(P)
        fl_vientre += T.sembrar_plumas_curva(cam, 0.05, (0.0, 0.96, -0.28), (sx, 0.0, -0.40), largo=(0.34, 0.27),
                                             ancho=(0.10, 0.08), grosor=0.05, filas=1, mezcla=0.45,
                                             menor=(0.6, 0.85), azar=0.35, azar_ang=12, inclinacion=(2, 7),
                                             curva=(0, 5), arco=(-8, 8), garfio=(0, 10), onda=0, sobre=piel,
                                             semilla=50 + sx, **PICO)
    # flecos de patas: escalonados, pegados, estrechos (vista de lado: y, z, ángulo, largo, ancho)
    fl_patas += T.a_mano(piel, "lado", [(-0.74, 1.26, -64, 0.36, 0.10), (-0.82, 1.14, -74, 0.24, 0.065),
                                        (-0.76, 1.04, -70, 0.30, 0.08)],
                         simetrico=True, sobre=piel, inclinacion=7, curva=3, garfio=(6, 18), semilla=70, **PICO)
    fl_patas += T.a_mano(piel, "lado", [(1.38, 1.62, -58, 0.42, 0.115), (1.46, 1.46, -66, 0.30, 0.08),
                                        (1.40, 1.32, -60, 0.36, 0.10), (1.50, 1.20, -70, 0.26, 0.07)],
                         simetrico=True, sobre=piel, inclinacion=7, curva=3, garfio=(6, 18), semilla=80, **PICO)
    # arranque de la cola: hilera de mechones rojos cortos sobre la grupa, que montan sobre la raíz de la cola
    cam = []
    for a in np.linspace(-62, 62, 7):
        x = 0.46 * math.sin(math.radians(a))
        P, _ = T.rayo(piel, (x, 1.02 + 0.12 * math.cos(math.radians(a)), 4.0), (0, 0, -1))
        if P is not None:
            cam.append(P)
    fl_grupa += T.sembrar_plumas_curva(cam, 0.075, (0, 0.85, -0.55), lambda q, s: (q[0], 0.3, 0.7), largo=(0.40, 0.40),
                                       ancho=(0.11, 0.11), grosor=0.06, filas=2, sep_filas=0.10, mezcla=0.45,
                                       menor=(0.6, 0.85), azar=0.35, azar_ang=13, inclinacion=(5, 9), curva=(-10, -4),
                                       arco=(-8, 8), garfio=(-22, -8), sobre=piel, semilla=90, **PICO)


def pintar_capa(ob, lista):
    """El rojo de la melena, más oscuro que el costado; puntas algo más claras."""
    base = T.hex_rgb("teja")[None, :] * 0.95 * (1 + np.random.RandomState(9).uniform(-0.05, 0.05, (len(lista), 1)))
    T.pintar_mechones(ob, lista, raiz=base * 0.90, punta=T.mezclar(base, "p_ocre", 0.12), sombra_raiz=0.45,
                      veta=0.20, lomo=0.14)


def pintar_crema(ob, lista):
    crema, sombra = T.hex_rgb(CREMA)[None, :], T.hex_rgb("crema_sombra")[None, :]
    var = 1 + np.random.RandomState(5).uniform(-0.04, 0.04, (len(lista), 1))
    T.pintar_mechones(ob, lista, raiz=((crema * 0.6 + sombra * 0.4) * var).astype(np.float32),
                      punta=(crema * var).astype(np.float32), sombra_raiz=0.40)


def rojo(lista, semilla):
    P, _ = T.raices(lista)
    return T.base_color(P, "teja") * TONO * (0.97 + np.random.RandomState(semilla).uniform(-0.05, 0.05, (len(lista), 1)))


def pintar_dientes(ob, lista):
    """Rojos en la raíz, se oscurecen hacia la punta, que cae sobre el calcetín."""
    base = rojo(lista, 6)
    T.pintar_mechones(ob, lista, raiz=base * 0.92, punta=T.mezclar(base, PATA, 0.40), mezcla=(0.5, 1.0),
                      sombra_raiz=0.42, veta=0.18)


def pintar_rojas(ob, lista):
    base = rojo(lista, 7)
    T.pintar_mechones(ob, lista, raiz=base * 0.88, punta=T.mezclar(base, "p_ocre", 0.10), sombra_raiz=0.45, veta=0.20)


def hacer(nombre, lista, pintor):
    ob = T.mechones(nombre, lista)
    pintor(ob, lista)
    return ob


with T.cronometro("mallas de plumas"):
    ob_rel = T.juntar("Cuerpo_mechones_relieve", [hacer("_r_dientes", rel_dientes, pintar_dientes)])
    ob_sil = T.juntar("Cuerpo_mechones_silueta", [hacer("_s_patas", fl_patas, pintar_rojas),
                                                  hacer("_s_grupa", fl_grupa, pintar_rojas),
                                                  hacer("_s_capa", fl_capa, pintar_capa),
                                                  hacer("_s_vientre", fl_vientre, pintar_crema)])
print("PLUMAS dientes %d, patas %d, grupa %d, vientre %d, capa %d" % (
    len(rel_dientes), len(fl_patas), len(fl_grupa), len(fl_vientre), len(fl_capa)))
tris = 0
for ob in (piel, garras, ob_rel, ob_sil):
    t = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    tris += t
    co, _ = T._verts(ob)
    print("OBJETO %s: %d tri, caja %s %s, revisar %s" % (ob.name, t, np.round(co.min(0), 2), np.round(co.max(0), 2),
                                                        T.revisar(ob, avisar=False)))
print("TRIANGULOS", tris)


# medidas para el informe: anchos de lado (Y) y de frente (X) de las patas +X a varias alturas, y anca
def medir():
    co, _ = T._verts(piel)
    izq = co[co[:, 0] > 0.02]
    for nombre, sel, alturas in (("delantera", izq[:, 1] < -0.2, (1.10, 0.75, 0.45, 0.14)),
                                 ("trasera", izq[:, 1] > 0.2, (1.10, 0.86, 0.50, 0.14))):
        p = izq[sel]
        for z in alturas:
            f = p[np.abs(p[:, 2] - z) < 0.012]
            if len(f):
                print("MEDIDA %s z=%.2f: de lado %.3f (Y %.2f a %.2f), de frente %.3f (X %.2f a %.2f)" % (
                    nombre, z, np.ptp(f[:, 1]), f[:, 1].min(), f[:, 1].max(), np.ptp(f[:, 0]), f[:, 0].min(), f[:, 0].max()))
    for nombre, sel in (("zarpa delantera", izq[:, 1] < -0.2), ("zarpa trasera", izq[:, 1] > 0.2)):
        f = izq[sel & (izq[:, 2] < 0.2)]
        print("MEDIDA %s: largo %.3f (Y %.2f a %.2f), ancho %.3f (X %.2f a %.2f)" % (
            nombre, np.ptp(f[:, 1]), f[:, 1].min(), f[:, 1].max(), np.ptp(f[:, 0]), f[:, 0].min(), f[:, 0].max()))
    print("MEDIDA semiancho: tórax %.3f, hombros %.3f, cintura %.3f, cadera %.3f" % (
        co[(np.abs(co[:, 1] + 0.6) < 0.3) & (co[:, 2] > 1.5)][:, 0].max(), co[(co[:, 1] < -0.95) & (co[:, 2] > 1.3)][:, 0].max(),
        co[(np.abs(co[:, 1] - 0.15) < 0.08) & (co[:, 2] > 1.9)][:, 0].max(), co[(co[:, 1] > 0.7) & (co[:, 2] > 1.3)][:, 0].max()))
    for yy in (-0.8, 0.4):
        f = co[(np.abs(co[:, 1] - yy) < 0.03) & (np.abs(co[:, 0]) < 0.06)]
        print("MEDIDA tronco y=%.1f: alto %.3f (Z %.2f a %.2f)" % (yy, np.ptp(f[:, 2]), f[:, 2].min(), f[:, 2].max()))
    tr = co[co[:, 1] > 0.4]
    print("MEDIDA anca: X máx %.3f a z=%.2f, grupa Z máx %.3f, Y máx %.3f; hueco de ingle a z=1.3: X mín %.3f" % (
        tr[:, 0].max(), tr[np.argmax(tr[:, 0]), 2], tr[:, 2].max(), tr[:, 1].max(),
        np.abs(tr[np.abs(tr[:, 2] - 1.3) < 0.02][:, 0]).min()))


medir()
T.guardar_parte("cuerpo")

# ------------------------------------------------------------------ capturas
T.comparar("lado", "cuerpo_lado")
T.comparar("tres_cuartos_detras", "cuerpo_34_detras")
T.render_libre((0, -1.15, 0.75), 90, 0, 1.9, 1000, 800, "cuerpo_pata_del")
T.render_libre((0, 1.15, 0.75), 90, 0, 1.9, 1000, 800, "cuerpo_pata_tra")
T.render_libre((0.3, -1.35, 0.3), 30, 22, 1.5, 1100, 800, "cuerpo_zarpa")
if not POCAS:
    T.comparar("tres_cuartos_delante", "cuerpo_34_delante")
    T.comparar("juego", "cuerpo_juego")
    T.comparar("juego_detras", "cuerpo_juego_detras")
    T.comparar("frente_cuerpo", "cuerpo_frente")
    T.render_libre((0, 0, 1.3), 180, 4, 3.4, 800, 800, "cuerpo_detras")
    T.render_libre((0, -0.1, 1.2), 90, -55, 4.6, 1100, 700, "cuerpo_debajo")
    T.render_libre((0, -0.1, 1.9), 90, 60, 4.2, 1100, 700, "cuerpo_arriba")
    T.render_libre((0, -0.1, 1.5), -90, 0, 4.6, 1200, 800, "cuerpo_lado_derecho")
    T.render_libre((0.5, 0.2, 1.95), 90, 6, 2.2, 1300, 800, "cuerpo_costado")
