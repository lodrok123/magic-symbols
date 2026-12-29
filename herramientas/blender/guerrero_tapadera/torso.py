# -*- coding: utf-8 -*-
"""Torso del guerrero de la tapadera: chaleco cruzado, camisa rota, cuerda, botón, parches y puntadas.
Lo que lo hace distinto de un chaleco cualquiera: el paño de SU izquierda monta en curva hasta la cadera contraria, con la solapa
vuelta y el canto pelado; hombros rectos en alero; faldón en picos con mordiscos; hilo gordo como grapas y cuerda de tres cabos.
Cómo está hecho: un tonel (cuerpo) y un cono (falda) dan la distancia d; cada paño es una capa entre dos distancias recortada con
un contorno en PÍXELES de la lámina (de frente si y < 0, de espalda si y > 0). Para mover un borde se cambia su polígono.
  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\guerrero_tapadera\\torso.py -Argumentos "r1 [gris] [libre] [lupa]"
"""
import math
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bulto import ART, EX, EY, F, S, T, u  # noqa: E402

CE, SE = math.cos(math.radians(5.0)), math.sin(math.radians(5.0))
ARG = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RONDA = ARG[0] if ARG else "r0"
GRIS = "gris" in ARG
EXB, EYB = 1472.0, 788.0        # ancla de la espalda
GR = 4.5                        # grueso del paño, px
XC = 2.0 / S                    # el tronco de la lámina cae 2 px hacia su izquierda en las dos vistas
VOX = 0.0021


# ------------------------------------------------------------------ medidas en píxeles
def px0(p):
    """Altura del punto en px de la lámina como si y = 0 (los costados)."""
    return EY - p[:, 2] * CE * S


def pf(p):
    """(X, P) de frente: X = px - 921, P = py."""
    return p[:, 0] * S, EY - S * (p[:, 2] * CE + p[:, 1] * SE)


def pb(p):
    """(X, P) de espalda, con X en el mismo sentido que de frente: X = 1472 - px_espalda."""
    return p[:, 0] * S, EYB - S * (p[:, 2] * CE - p[:, 1] * SE)


def fr(pts):
    return [(x - EX, y) for x, y in pts]


def ba(pts):
    return [(EXB - x, y) for x, y in pts]


def poli(X, P, pts, abierto=False):
    """Distancia en px con signo a un polígono (negativa dentro) y recorrido s del punto más próximo. abierto: a una línea, sin signo."""
    A = np.asarray(pts, np.float32)
    B = np.roll(A, -1, axis=0)
    if abierto:
        A, B = A[:-1], B[:-1]
    d2 = np.full(len(X), 1e12, np.float32)
    s = np.zeros(len(X), np.float32)
    dentro = np.zeros(len(X), bool)
    ac = 0.0
    for a, b in zip(A, B):
        ex, ey = b - a
        L2 = float(ex * ex + ey * ey)
        if L2 < 1e-9:
            continue
        wx, wy = X - a[0], P - a[1]
        t = np.clip((wx * ex + wy * ey) / L2, 0, 1)
        q = (wx - ex * t) ** 2 + (wy - ey * t) ** 2
        m = q < d2
        d2 = np.where(m, q, d2)
        s = np.where(m, ac + t * math.sqrt(L2), s)
        ac += math.sqrt(L2)
        if not abierto and abs(ey) > 1e-9:
            c = ((a[1] <= P) & (P < b[1])) | ((b[1] <= P) & (P < a[1]))
            dentro ^= c & (X < a[0] + (P - a[1]) * ex / ey)
    d = np.sqrt(d2)
    return (d if abierto else np.where(dentro, -d, d)), s


def lado(p, w=0.012):
    """0 = de frente, 1 = de espalda."""
    return T.suave(p[:, 1], -w, w)


def ip(x, tabla):
    """Interpolación suave (Hermite monótona no hace falta: los puntos van seguidos)."""
    a = np.asarray(tabla, np.float64)
    xs = np.linspace(a[0, 0], a[-1, 0], 400)
    ys = np.interp(xs, a[:, 0], a[:, 1])
    k = max(int(400 * 5.0 / (a[-1, 0] - a[0, 0])), 1)
    ys2 = np.convolve(np.pad(ys, k, mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), mode="valid")
    return np.interp(x, xs, ys2).astype(np.float32)


# ------------------------------------------------------------------ el tonel y el cono
N_SUP = 2.3
ANCHO = [(280, 104), (303, 104), (318, 102), (330, 99), (360, 96), (385, 94), (398, 90.5), (407, 91.5), (420, 87.5), (433, 91.5), (441, 90), (449, 85),
         (460, 80), (475, 80)]                                                     # medio ancho por dentro del paño, px
FONDO = [(280, 0.125), (303, 0.128), (330, 0.148), (360, 0.162), (400, 0.174), (430, 0.182), (445, 0.178), (460, 0.163), (475, 0.16)]


def elipse(p, rx, ry, yc=0.0):
    ax, ay = np.abs(p[:, 0] - XC) / rx, np.abs(p[:, 1] - yc) / ry
    r = np.maximum((ax ** N_SUP + ay ** N_SUP) ** (1.0 / N_SUP), 1e-4)
    gx, gy = (ax / r) ** (N_SUP - 1) / rx, (ay / r) ** (N_SUP - 1) / ry
    return (r - 1.0) / np.maximum(np.sqrt(gx * gx + gy * gy), 1e-3)


def linea_hombro(ax):
    return np.interp(ax, [0, 42, 60, 76, 90, 103, 130], [298.5, 299.5, 301.0, 303.5, 306.0, 308.5, 314.0])


def cuerpo(p):
    """Distancia a la cara de DENTRO del chaleco."""
    q0 = px0(p)
    d = elipse(p, ip(q0, ANCHO) / S, ip(q0, FONDO), -0.004)
    yy = np.minimum(p[:, 1] - 0.012, 0) + np.maximum(p[:, 1] - 0.05, 0)        # la espalda sube llana hasta el cuello
    zt = (EY - linea_hombro(np.abs(p[:, 0]) * S)) / S / CE - 1.9 * yy ** 2
    zt = zt + 0.006 * T.suave(p[:, 1], 0.02, 0.08) * (1 - T.suave(np.abs(p[:, 0]), 0.09, 0.17))
    arriba = (p[:, 2] - zt) / np.sqrt(1 + (3.8 * yy) ** 2)
    return T.inter_s(d, arriba, 0.045).astype(np.float32)


F_ANCHO = [(445, 80), (462, 84), (470, 91.5), (480, 99), (490, 106), (500, 112), (514, 117.5), (530, 123), (560, 131)]
F_FONDO = [(445, 0.158), (462, 0.166), (480, 0.187), (500, 0.206), (515, 0.218), (560, 0.243)]


def angulo(p):
    return np.arctan2(p[:, 0], -p[:, 1])


def falda(p):
    q0 = px0(p)
    a = angulo(p)
    abre = T.suave(q0, 462, 520)
    on = 1.0 + abre * (0.010 + 0.022 * np.sin(a * 7 + 0.6) + 0.012 * np.sin(a * 13 + 2.0))
    return (elipse(p, ip(q0, F_ANCHO) / S * on, ip(q0, F_FONDO) * on) * 0.84).astype(np.float32)


def arrugas(p):
    """Lo que se le resta a d: ondas anchas, frunces sobre la cuerda y grano del paño."""
    q0, a = px0(p), angulo(p)
    fr_ = T.suave(q0, 418, 449) * (1 - T.suave(q0, 462, 490))
    n = T.ruido(p, 7.0, 2, 3)
    o = 0.0035 * T.ruido(p, 9.0, 2, 11)
    o += 0.0042 * fr_ * np.sin(a * 17 + n * 5.0) * (0.55 + 0.45 * T.ruido(p, 5.0, 1, 5))
    r = p.copy()
    r[:, 2] *= 0.55
    o -= 0.0016 * T.surcos(r, 11.0, 21) * T.suave(q0, 330, 400)
    return (o + 0.00045 * T.ruido(p, 150.0, 2, 8)).astype(np.float32)


def capa(d, m, a, b, k=0.005):
    """Paño entre d = a y d = b (unidades) recortado por la máscara m (unidades, negativa dentro), con el canto redondo."""
    return T.inter_s(np.maximum(d - b, a - d), m, k)


# ------------------------------------------------------------------ contornos (px de la lámina)
ESCOTE = fr([(882, 240), (882, 300), (918, 350), (962, 300), (962, 240)])
CRUCE = [(963, 296), (940, 326), (918, 350), (900, 369), (880, 389), (865, 408), (857, 421), (855, 431), (860, 442), (868, 454), (877, 470)]
PANO_IZQ = fr(CRUCE + [(1120, 470), (1120, 296)])
SOLAPA_DER = fr([(881, 286), (864, 288), (857, 295), (850, 302), (845, 315), (842, 324), (843, 328.5), (848, 331), (862, 329), (873, 325), (870, 321.5),
                 (877, 327), (870, 335), (865, 345), (872, 350), (880, 356), (890, 364), (899, 371), (910, 371), (925, 350), (918, 350), (882, 300)])
SOLAPA_IZQ = fr([(960, 286), (984, 290), (993, 299), (999, 314), (1005, 325), (1003, 329), (997, 330), (984, 327.5), (971, 324), (968, 320), (974, 330),
                 (978, 336), (992, 351), (972, 362), (961, 366.5), (941, 376), (925, 384), (906, 395), (890, 406), (874, 417.5), (863, 428), (857, 437),
                 (855, 431), (857, 421), (865, 408), (880, 389), (900, 369), (918, 350), (940, 326), (962, 300)])
SOLAPA_ATRAS = ba([(1400, 270), (1412, 299), (1422, 300.5), (1445, 302), (1472, 303), (1500, 302), (1522, 300.5), (1532, 299), (1544, 270)])
FAL_IZQ = [(801, 512), (801, 515.5), (806, 517), (827, 520), (842, 508.5), (847, 499), (844, 508), (841, 520.5), (850, 524), (859, 527.5), (861.5, 521), (864, 529.5),
           (874, 533), (875.5, 529), (879, 534), (886, 536), (890, 530), (897, 516), (905, 505), (940, 505), (962, 503)]
FAL_FIN = [(968, 511), (976, 526), (979, 531), (985, 531), (1002, 526), (1010, 523), (1012, 516), (1015, 522), (1033, 520), (1046, 517), (1049, 513)]
FALDON_1 = fr([(700, 440), (700, 512)] + FAL_IZQ + FAL_FIN + [(1140, 513), (1140, 440)])
FALDON_2 = fr([(876, 458), (883, 477), (890, 497), (897, 517), (907, 538), (914, 551), (917.5, 552.5), (932, 544), (933.5, 537.5), (937, 542), (950, 534.5),
               (948.5, 525), (953, 533), (966, 524), (965, 512), (961.5, 501)] + FAL_FIN + [(1140, 513), (1140, 440), (876, 440)])
FALDON_B = ba([(1200, 440), (1200, 514), (1350, 514), (1351, 517), (1357, 519.5), (1375, 522), (1384, 524), (1396, 513), (1397, 504), (1399.5, 524), (1418, 528.5),
               (1419.5, 523), (1421.5, 529.5), (1441, 534), (1443, 530.5), (1445, 535), (1455, 538.5), (1459, 538), (1465, 523), (1473, 497), (1482, 523),
               (1488, 538), (1493, 539), (1520, 531.5), (1521, 525), (1524, 531), (1534, 527.5), (1535, 523), (1538, 526), (1546, 523), (1545, 507),
               (1549, 514), (1559, 525), (1580, 520.5), (1590, 518.5), (1593, 514), (1740, 514), (1740, 440)])
PARCHE_F = fr([(961, 401), (964, 398.5), (975, 396.5), (986, 392), (993, 389.5), (1002, 392.5), (1012, 398.5), (1014, 404), (1012, 420), (1011, 435), (1008, 446),
               (1004, 470), (958, 470), (962, 445), (964, 425), (965, 411), (962, 407)])
PARCHE_B = ba([(1489, 397), (1497, 396.5), (1509, 390), (1521, 384.5), (1533, 387.5), (1543, 393), (1553, 398), (1552, 404), (1549, 412), (1547, 430), (1546, 445),
               (1544, 470), (1486, 470), (1488, 445), (1491, 425), (1491, 408), (1489, 405)])
# medio ancho donde corta la sisa, según py a la altura del costado
SISA = [(290, 101.5), (306, 101.5), (309, 98), (314, 94.5), (320, 92), (330, 89), (345, 87), (365, 86.5), (380, 88), (392, 91.5), (399, 100), (404, 112), (416, 150), (470, 200)]


def sisa(p):
    """Distancia (px, negativa dentro del chaleco) al corte de la sisa."""
    q0 = px0(p)
    t = lado(p, 0.05)
    x = np.abs(p[:, 0]) * S - np.sign(p[:, 0]) * 1.5 * (1 - t)
    atras = T.suave(q0, 309, 325) * (1 - T.suave(q0, 385, 398)) * 5.5 + 3.0
    return (x - ip2(q0, SISA) + atras * t) * 0.93


def ip2(x, tabla):
    a = np.asarray(tabla, np.float32)
    return np.interp(x, a[:, 0], a[:, 1]).astype(np.float32)


def ro_cuello(p):
    return np.sqrt(p[:, 0] ** 2 + (p[:, 1] - 0.008) ** 2)


def mezcla(p, mf, mb):
    t = lado(p)
    return mf * (1 - t) + mb * t


R_CUE = 0.101


# ------------------------------------------------------------------ piezas del chaleco
def tronco(p):
    d = cuerpo(p) - arrugas(p)
    X, P = pf(p)
    v = -poli(X, P, ESCOTE)[0]
    m = mezcla(p, v, np.full(len(p), -60.0, np.float32))
    si = sisa(p)
    m = np.maximum(m, si) / S
    m = np.maximum(m, R_CUE - ro_cuello(p))
    m = np.maximum(m, (px0(p) - 466) / S)
    b = GR / S + 0.0022 * np.exp(-((si + 3.0) / 3.0) ** 2)
    d = d + 0.0012 * np.exp(-((p[:, 0] * S + 1) / 0.9) ** 2) * T.suave(p[:, 1], 0.05, 0.08)      # costura del centro de la espalda
    x, q = pb(p)
    cos, _ = poli(x, q, SIETE, True)
    d = d + (0.0030 * np.exp(-(cos / 1.6) ** 2) - 0.0022 * np.exp(-((cos - 4.5) / 2.4) ** 2)) * T.suave(p[:, 1], 0.05, 0.08)
    return capa(d, m, 0.0, b, 0.006)


def subir(p):
    """La solapa vuelve sobre sí misma junto al cuello: más alta cuanto más cerca."""
    r = ro_cuello(p)
    return (0.017 - 0.011 * T.suave(p[:, 1], 0.03, 0.09)) * (1 - T.suave(r, R_CUE, 0.165))


def costado(p, a=985, b=1016):
    q0 = px0(p)
    return (1 - T.suave(p[:, 0] * S + EX, a, b)) * (1 - 0.7 * T.suave(q0, 438, 452) * (1 - T.suave(q0, 470, 480)))


def pano_izq(p):
    d = cuerpo(p) - arrugas(p)
    X, P = pf(p)
    m = np.maximum(poli(X, P, PANO_IZQ)[0], sisa(p) + 1.0) / S
    m = np.maximum(np.maximum(m, p[:, 1] + 0.01), np.maximum(R_CUE - ro_cuello(p), (px0(p) - 466) / S))
    b = GR / S + (4.5 / S) * costado(p) - 0.0004
    return capa(d, m, 0.002, b, 0.005)


def solapa_der(p):
    d = cuerpo(p) - 0.7 * arrugas(p)
    X, P = pf(p)
    m = mezcla(p, poli(X, P, SOLAPA_DER)[0], np.where(p[:, 0] < 0, poli(*pb(p), SOLAPA_ATRAS)[0], 40.0)) / S
    m = np.maximum(m, R_CUE - ro_cuello(p))
    m = np.maximum(m, p[:, 1] - 0.02)
    pico = np.exp(-(np.hypot(X - (865 - EX), P - 346) / 15.0) ** 2) + 0.35 * np.exp(-(np.hypot(X - (878 - EX), P - 357) / 9.0) ** 2)
    alza = 7.5 / S * np.minimum(pico, 1.0)                    # el pico roto se despega del pecho
    return capa(d, m, 0.004 + 1.25 * alza, (GR + 5.2) / S + subir(p) + alza, 0.005)


def solapa_izq(p):
    d = cuerpo(p) - 0.7 * arrugas(p)
    X, P = pf(p)
    m = mezcla(p, poli(X, P, SOLAPA_IZQ)[0], np.where(p[:, 0] > 0, poli(*pb(p), SOLAPA_ATRAS)[0], 40.0)) / S
    m = np.maximum(m, R_CUE - ro_cuello(p))
    m = np.maximum(m, p[:, 1] - 0.02)
    cae = T.suave(P, 330, 350)
    return capa(d, m, 0.004, (GR + 5.2 + 4.2 * cae) / S + subir(p), 0.005)


def cuello_atras(p):
    d = cuerpo(p) - 0.7 * arrugas(p)
    m = np.maximum(poli(*pb(p), SOLAPA_ATRAS)[0] / S, R_CUE - ro_cuello(p))
    mf = np.minimum(poli(*pf(p), SOLAPA_DER)[0], poli(*pf(p), SOLAPA_IZQ)[0]) / S
    m = mezcla(p, np.maximum(mf, R_CUE - ro_cuello(p)), m)
    m = np.maximum(m, 0.017 - p[:, 1])
    d = d + 0.0030 * np.exp(-(p[:, 0] * S / 0.9) ** 2) * T.suave(p[:, 1], 0.03, 0.06)
    return capa(d, m, 0.001, (GR + 5.2) / S + subir(p) + 0.0004, 0.002)


def faldon_1(p):
    d = falda(p) - 0.8 * arrugas(p)
    m = mezcla(p, poli(*pf(p), FALDON_1)[0], poli(*pb(p), FALDON_B)[0]) / S
    m = np.maximum(m, (454 - px0(p)) / S)
    x = p[:, 0] * S
    d = d + 0.0014 * np.exp(-((x + 1) / 0.9) ** 2) * T.suave(p[:, 1], 0.05, 0.08)
    return capa(d, m, 0.0, GR / S, 0.005)


def faldon_2(p):
    d = falda(p) - 0.8 * arrugas(p)
    X, P = pf(p)
    m = np.maximum(poli(X, P, FALDON_2)[0] / S, np.maximum((454 - px0(p)) / S, p[:, 1] + 0.02))
    b = GR / S + (5.0 / S) * costado(p, 1000, 1032) - 0.0004
    return capa(d, m, 0.003, b, 0.005)


def _parche(p, m, base):
    d = cuerpo(p) - arrugas(p)
    d = d - 0.0016 * T.ruido(p, 26.0, 2, 31) + 0.0012 * T.surcos(p, 17.0, 9)
    borde = 0.0022 * T.suave(m * S, -7.0, 0.0)          # el canto se levanta un poco del chaleco
    m = m + 1.1 / S * T.ruido(p, 55.0, 2, 41)
    return capa(d, m, base - 0.002, base + (0.0085 + borde) * (1 - 0.6 * T.suave(px0(p), 436, 450)), 0.004)


def parche_f(p):
    m = np.maximum(poli(*pf(p), PARCHE_F)[0] / S, np.maximum((px0(p) - 464) / S, p[:, 1]))
    return _parche(p, m, GR / S + 4.0 / S * costado(p))


DOBLEZ = fr([(962.8, 405.0), (965.2, 401.0), (967, 401.0), (972.4, 404.6), (969.9, 409.2), (966.3, 407.4)])      # 2,2 px por dentro: el resto lo da el radio


def doblez(p):
    """La esquina de arriba a la izquierda, vuelta sobre el parche."""
    d = cuerpo(p) - arrugas(p)
    X, P = pf(p)
    m = np.maximum((poli(X, P, DOBLEZ)[0] - 2.3 + 0.5 * T.ruido(p, 60.0, 2, 23)) / S, p[:, 1])
    base = (GR + 4.0) / S + 0.0070
    sube = 0.0040 * T.suave(X * 0.55 + P * 0.83, -61.0 * 0.0 + (965 - EX) * 0.55 + 402 * 0.83, (970 - EX) * 0.55 + 411 * 0.83)      # el canto de abajo se despega
    return capa(d, m, base + sube * 0.6, base + 0.0068 + sube - 0.0010 * T.ruido(p, 45.0, 2, 24), 0.0062)


def parche_b(p):
    m = np.maximum(poli(*pb(p), PARCHE_B)[0] / S, np.maximum((px0(p) - 464) / S, -p[:, 1]))
    raja = poli(*pb(p), ba([(1517, 456), (1520, 449), (1525, 442.5)]), True)[0]
    return np.maximum(_parche(p, m, GR / S), (1.0 - raja) / S)


# ------------------------------------------------------------------ camisa y piel
ESC_CAMISA = fr([(872, 240), (873, 299), (889, 310), (898, 314), (906, 317), (910, 323), (911, 328), (914, 331), (915, 336), (919, 340), (925, 339), (927, 333),
                 (931, 328), (933, 321), (939, 317), (950, 313), (969, 299), (970, 240)])
HOM, COD = np.array(ART["hombro"], np.float32), np.array(ART["codo"], np.float32)
DIR = (COD - HOM) / np.linalg.norm(COD - HOM)
HEM_F_IZQ = fr([(900, 270), (1066.5, 270), (1066.5, 328), (1064.5, 329.8), (1062.5, 328.2), (1059.5, 328.4), (1055.5, 329.6), (1050, 326.8), (1052, 331), (1054, 336),
                (1053.6, 340.3), (1048, 340.4), (1043.5, 340.1), (1041.6, 338.2), (1040, 336.8), (1037.2, 339.6), (1034.2, 341.2), (1037.2, 344), (1039.2, 347), (1041.2, 350),
                (1038.6, 354), (1036.6, 357.6), (1038, 361), (1038.4, 365), (1036.8, 368.4), (1032.5, 369.8), (1028.4, 372.6), (1026.6, 372.4), (1024.8, 375.6), (1026.6, 379),
                (1027, 383), (1028.4, 386), (1027.4, 389), (1025.8, 392.4), (1023.2, 391.4), (1021.4, 395), (1019, 399), (1018, 402), (1000, 408), (900, 408)])
HEM_F_DER = fr([(940, 270), (777.5, 270), (777.5, 328), (780, 329.6), (784.5, 328), (790, 328.8), (796.5, 328.6), (794.4, 332), (793.4, 336), (793, 339.4), (794.6, 341.2),
                (800, 341), (806, 340.6), (808.6, 339), (811.2, 337.2), (811.2, 341), (810.4, 344), (808.4, 347), (807.3, 350), (809, 354), (811.2, 358.6), (810.8, 361),
                (809.2, 363.4), (810.4, 366), (809.4, 368.8), (813, 370), (817, 370.8), (820, 371.4), (820, 374), (821.8, 376.6), (820, 379), (819.8, 383), (818.6, 386.4),
                (820.6, 389), (822.4, 392.2), (825.4, 391.4), (826.6, 395), (828.6, 399), (830, 402), (845, 408), (940, 408)])
_HB = [(1450, 270), (1330, 270), (1330, 329.4), (1332, 331), (1335.5, 330.4), (1340.5, 331.4), (1348, 331.2), (1353, 330.6), (1356.4, 329), (1353.2, 333), (1352, 337),
       (1351.8, 341), (1353, 344.4), (1358, 344), (1363, 343.2), (1367, 342), (1368.6, 339.6), (1369.8, 344.6), (1367, 348.4), (1366, 353), (1365.4, 358), (1366.4, 361.4),
       (1364.8, 364), (1366, 367.4), (1368, 369.8), (1372, 370.8), (1377, 371.2), (1375.6, 376), (1374.4, 381), (1373.6, 386), (1375, 389.4), (1379.5, 389.8), (1378.4, 393),
       (1379.6, 397), (1381, 402), (1395, 408), (1450, 408)]
HEM_B_IZQ = ba(_HB)
HEM_B_DER = [(-x, y) for x, y in HEM_B_IZQ]
R_MANGA = 2.0


def manga_d(p):
    """Distancia a la cara de fuera de la manga (los dos lados)."""
    q = T.espejo(p) - HOM
    s = q @ DIR
    sp = np.maximum(s, -7.0 / S)
    R = (33.3 + R_MANGA + 0.33 * np.clip(s * S + 7.0, 0, 32)) / S
    return (np.linalg.norm(q - sp[:, None] * DIR[None, :], axis=1) - R) * 0.95, s * S


RAYAS = [fr(l) for l in ([(1035, 341), (1027, 353), (1020, 370), (1016, 392)], [(1050, 328), (1036, 322), (1022, 318)], [(1025, 376), (1021, 368), (1015, 356)],
                         [(1033, 330), (1031, 340), (1026, 350)])]
RAYAS += [fr(l) for l in ([(811, 341), (820, 353), (827, 366), (833, 386)], [(796, 329), (808, 322), (822, 318)], [(821, 372), (826, 382), (830, 392)],
                          [(812, 332), (816, 342), (823, 351)])]
RAYAS_B = [ba(l) for l in ([(1369, 341), (1377, 353), (1383, 368), (1388, 384)], [(1355, 330), (1367, 323), (1380, 318)], [(1376, 371), (1383, 376), (1387, 388)])]
RAYAS_B += [[(-x, y) for x, y in l] for l in RAYAS_B]


def camisa(p):
    dc = cuerpo(p) + 0.0035
    X, P = pf(p)
    xb, pb_ = pb(p)
    # cuerpo de la camisa: macizo, abierto en el escote
    esc = -poli(X, P, ESC_CAMISA)[0] / S
    m = np.maximum(mezcla(p, esc, np.full(len(p), -0.1, np.float32)), 0.095 + 0.034 * (1 - T.suave(px0(p), 301, 308)) - ro_cuello(p))
    m = np.maximum(m, np.minimum(np.minimum(307 - px0(p), 60 - np.abs(X)) / S, p[:, 1] + 0.045))      # nada por detrás del cuello: se veía por el hueco de la solapa
    m = np.maximum(m, (px0(p) - 452) / S)
    dc = dc - 0.0012 * T.ruido(p, 22.0, 2, 4)
    tela = np.maximum(dc, -(dc + 0.007))
    lejos = (np.abs(X) - 70) / S          # hacia el costado se llena para coser con la manga
    cu = T.inter_s(T.inter_s(np.minimum(tela, np.maximum(dc, -lejos)), m, 0.004), np.abs(X) / S - 92.0 / S, 0.01)
    # manga: cáscara con el bajo roto en hojas
    dm, s = manga_d(p)
    izq = p[:, 0] > 0
    hf = np.where(izq, poli(X, P, HEM_F_IZQ)[0], poli(X, P, HEM_F_DER)[0])
    hb = np.where(izq, poli(xb, pb_, HEM_B_IZQ)[0], poli(xb, pb_, HEM_B_DER)[0])
    t = T.suave(p[:, 1], -0.004, 0.024)
    h = hf * (1 - t) + hb * t + 0.55 * T.ruido(p, 95.0, 2, 51)             # el roto no es una curva limpia
    ray = np.full(len(p), 99.0, np.float32)
    for l in RAYAS:
        ray = np.minimum(ray, np.where(p[:, 1] < 0.0, poli(X, P, l, True)[0], 99.0))
    for l in RAYAS_B:
        ray = np.minimum(ray, np.where(p[:, 1] >= 0.0, poli(xb, pb_, l, True)[0], 99.0))
    dm = dm + 0.0017 * np.exp(-(ray / 1.8) ** 2) - 0.0006 * np.exp(-((ray - 4.5) / 2.6) ** 2)
    dm = dm - 0.0022 * T.ruido(p, 13.0, 2, 14)
    dm = dm - 0.0020 * T.suave(h, -8.0, 0.0)                # las hojas se vuelven un poco hacia fuera
    ma = T.inter_s(np.maximum(dm, -(dm + 3.2 / S)), h / S, 0.0014)
    ma = np.maximum(ma, 72 / S - np.abs(p[:, 0]))
    return T.union_s(cu, ma, 0.010)


def piel(p):
    d = cuerpo(p) + 0.0105 + 0.026 * (1 - T.suave(px0(p), 298, 330))         # el pecho se aparta para que arriba solo quede el cuello
    cue = T.tubo_curva(p, [F(921, 262, 0.0), F(921, 290, 0.004), F(921, 318, 0.008), F(921, 352, 0.012)], [u(36.5), u(36.5), u(38), u(44)])     # el de cabeza.py, medio px más gordo
    cue = cue - 4.6 / S * (1 - T.suave(px0(p), 288, 299)) * (1 - T.suave(p[:, 1], -0.03, 0.02))          # arriba se abre un poco y corta la mandíbula de través: la junta cae en el pliegue y sale limpia
    d = T.union_s(d, cue, 0.026)
    d = d - 0.0016 * np.exp(-((np.abs(p[:, 0]) * S - 15) / 7.0) ** 2) * T.suave(px0(p), 322, 336)       # las clavículas, apenas
    X, P = pf(p)
    lim = np.maximum(np.abs(X) - 52, np.maximum(px0(p) - 362, 279 - px0(p))) / S
    return T.inter_s(T.inter_s(d, lim, 0.0015), p[:, 1] - 0.09, 0.01)


# ------------------------------------------------------------------ color
SIETE = ba([(1404, 388), (1420, 380), (1445, 366), (1462, 353), (1478, 340), (1494, 323), (1508, 308)])


def medio(x0, y0, x1, y1):
    """Color medio de un trozo de la lámina (px de la lámina entera)."""
    im = T.lamina()
    return tuple(float(c) for c in np.asarray(im[y0:y1, x0:x1, :3]).reshape(-1, 3).mean(axis=0))


AZUL = np.array([0.88, 0.98, 1.025])         # corrige el tono del paño para que la mediana del render sea la de la lámina (ver medir_tono)


def tela_col(co, base, claro, f, sem=0):
    """Paño: base con pinceladas, y hacia `claro` con peso f."""
    c = T.base_color(co, base) * AZUL
    q = co.astype(np.float32).copy()
    q = np.stack([q[:, 0] * 0.8 + q[:, 2] * 0.6, q[:, 1], (q[:, 2] * 0.8 - q[:, 0] * 0.6) * 4.0], axis=1).astype(np.float32)
    v = 1 + 0.07 * T.ruido(q, 14.0, 3, sem) + 0.05 * T.ruido(co.astype(np.float32), 5.0, 2, sem + 3)
    c = c * v[:, None]
    g = 1 + 0.05 * T.ruido(q, 30.0, 2, sem + 5)
    cl = np.clip(T.base_color(co, claro) * np.array([1.05, 1.06, 1.06]) * g[:, None], 0, 1)
    f = np.clip(f, 0, 1)[:, None]
    cl = np.clip(cl * (1 + np.array([-0.15, 0.0, 0.05]) * (1 - f) ** 2), 0, 1)       # lo poco gastado tira a azul, no a gris
    return c * (1 - f) + cl * f


# fondo de los cortes hondos (px) y hasta qué distancia de él la banda sigue estrecha
CORTES_F = [(x, y, r) for (x, y), r in zip(fr([(843, 505), (965, 503), (870, 322), (969, 321)]), (13, 19, 10, 10))]
CORTES_B = [(x, y, r) for (x, y), r in zip(ba([(1397, 508), (1473, 495), (1546, 508)]), (13, 25, 13))]


MARCA = {}            # "m": vértices cerca de una frontera de desconchado (los que densificar() parte)


def gasto(d, s, p, ancho, sem=0, nivel=1.0):
    """Pintura seca desconchada junto al canto, como en la lámina: filo claro liso de 2-3 px, tono medio plano de ancho muy desigual y,
    en su frontera, desconchones de borde nítido (umbral, no degradado) con alguna mota suelta. El ruido de la frontera es igual en todas
    las direcciones: nada de rayitas hacia dentro. d = distancia al canto en px, s = recorrido, p = puntos, nivel = fuerza (0-1)."""
    q = p * np.float32(S)
    z = np.zeros(len(d), np.float32)
    d = np.abs(d).astype(np.float32)
    a = np.full(len(d), 9.0, np.float32)                                    # 1 = ya fuera de la zona del corte
    for (X, P), l, m in ((pf(p), CORTES_F, p[:, 1] < 0), (pb(p), CORTES_B, p[:, 1] >= 0)):
        for x, y, r in l:
            a = np.minimum(a, np.where(m, np.hypot(X - x, P - y) / r, 9.0))

    def largo(fr_, k):
        return T.ruido(np.stack([s * fr_, z + sem + k, z], axis=1).astype(np.float32), 1.0, 1, k)
    w = np.maximum(ancho * (1 + 0.38 * largo(0.045, 1) + 0.30 * largo(0.13, 2)) * (0.24 + 0.76 * T.suave(a, 0.12, 1.0)), 0)
    fino = np.clip(w / 9.0, 0.05, 1.0) ** 1.3
    n1, n2, n3 = T.ruido(q, 0.21, 2, sem + 1), T.ruido(q, 0.60, 2, sem + 2), T.ruido(q, 0.16, 2, sem + 3)
    h = d - w - (3.6 * n1 + 2.4 * n2) * fino                              # < 0: queda pintura gastada
    chapa = T.suave(h, 0.22, -0.22)
    dentro = T.suave(d + 3.0 * n3, 1.05 * w, 0.35 * w)                       # hacia el azul el medio baja un poco, sin contorno
    grano = T.ruido(q, 0.42, 2, sem + 7)                                    # moteado fino de pintura seca
    filo = T.suave(d - 0.8 * n3, 3.6, 1.8) * T.suave(w, 0.4, 1.6)
    motas = T.suave(T.ruido(q, 0.50, 1, sem + 5), 0.56, 0.62) * T.suave(h, 5.5, 3.5) * T.suave(w, 2.0, 5.0)
    f = np.maximum(chapa * (0.58 + 0.19 * dentro) * (1 + 0.08 * n3 + 0.17 * grano), 0.42 * motas)
    f = np.maximum(f, 0.96 * filo * (1 + 0.05 * grano)) * nivel * (w > 0.35)
    if "m" in MARCA:
        MARCA["m"] |= (np.abs(h) < 1.6) | ((h > 0) & (h < 5.5) & (motas > 0.01)) & (w > 0.35)
    return f


def densificar(ob, pinta, niveles=2):
    """Parte en triángulos más pequeños solo las caras de fuera por donde pasa una frontera de gasto(), para que el color por vértice
    dé un borde nítido (de 0,9 px entre vértices a 0,2). La forma no cambia y la malla sigue cerrada."""
    import bpy
    me = ob.data
    me.calc_loop_triangles()
    tri = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get("vertices", tri)
    tri = tri.reshape(-1, 3)
    co, no = T._verts(ob)
    co, no = co.astype(np.float32), no.astype(np.float32)
    for _ in range(niveles):
        MARCA["m"] = np.zeros(len(co), bool)
        pinta(co, no)
        m = MARCA.pop("m") & (no[:, 0] * co[:, 0] * 0.6 + no[:, 1] * co[:, 1] + 0.02 * np.abs(no[:, 2]) > -0.03)
        n = len(co)
        ar = np.sort(np.stack([tri, np.roll(tri, -1, axis=1)], axis=2).reshape(-1, 2), axis=1)        # aristas de cada lado del triángulo
        cl = ar[:, 0].astype(np.int64) * n + ar[:, 1]
        un, inv = np.unique(cl, return_inverse=True)
        e0, e1 = (un // n).astype(np.int64), (un % n).astype(np.int64)
        parte = m[e0] | m[e1]
        nuevo = np.full(len(un), -1, np.int64)
        nuevo[parte] = n + np.arange(int(parte.sum()))
        co = np.vstack([co, 0.5 * (co[e0[parte]] + co[e1[parte]])])
        nn = no[e0[parte]] + no[e1[parte]]
        no = np.vstack([no, nn / np.maximum(np.linalg.norm(nn, axis=1), 1e-9)[:, None]])
        M = nuevo[inv].reshape(-1, 3)                      # punto medio de los lados ab, bc, ca (o -1)
        k = (M >= 0).sum(axis=1)
        sale = [tri[k == 0]]
        t, q = tri[k == 3], M[k == 3]
        sale += [np.stack([t[:, 0], q[:, 0], q[:, 2]], 1), np.stack([q[:, 0], t[:, 1], q[:, 1]], 1), np.stack([q[:, 2], q[:, 1], t[:, 2]], 1), q]
        for r in range(3):
            g = (k == 1) & (M[:, r] >= 0)
            t, q = np.roll(tri[g], -r, axis=1), M[g, r]
            sale += [np.stack([t[:, 0], q, t[:, 2]], 1), np.stack([q, t[:, 1], t[:, 2]], 1)]
            g = (k == 2) & (M[:, r] < 0)                   # el lado r queda entero
            t, q = np.roll(tri[g], -r, axis=1), np.roll(M[g], -r, axis=1)
            sale += [np.stack([t[:, 0], t[:, 1], q[:, 1]], 1), np.stack([t[:, 0], q[:, 1], q[:, 2]], 1), np.stack([q[:, 2], q[:, 1], t[:, 2]], 1)]
        tri = np.vstack(sale).astype(np.int64)
    nueva = bpy.data.meshes.new(me.name)
    nueva.vertices.add(len(co))
    nueva.vertices.foreach_set("co", co.ravel())
    nueva.loops.add(len(tri) * 3)
    nueva.loops.foreach_set("vertex_index", tri.astype(np.int32).ravel())
    nueva.polygons.add(len(tri))
    nueva.polygons.foreach_set("loop_start", np.arange(0, len(tri) * 3, 3, dtype=np.int32))
    nueva.update(calc_edges=True)
    nueva.polygons.foreach_set("use_smooth", np.ones(len(tri), bool))
    nueva.validate()
    ob.data = nueva
    bpy.data.meshes.remove(me)


def costura(p, c, tabla):
    """Raya fina y oscura de la costura del centro de la espalda (px 1473). tabla: (alturas py, cuánto oscurece)."""
    x, P = np.abs(p[:, 0] * S + 1.0), pb(p)[1]
    v = p[:, 1] > 0.03
    if "m" in MARCA:
        MARCA["m"] |= v & (x < 1.7)
    k = np.interp(P, *tabla) * (1 + 0.25 * T.ruido(np.stack([0 * P, 0 * P, P * 0.09], axis=1).astype(np.float32), 1.0, 2, 61))
    return c * (1 - np.clip(k, 0, 0.9) * v * T.suave(x, 0.95, 0.25))[:, None]


def col_tronco(co, no):
    p = co.astype(np.float32)
    si = np.abs(sisa(p))
    q0 = px0(p)
    an = 6.4 * (1 - T.suave(q0, 372, 398))
    f = gasto(si, q0 + 400 * (p[:, 1] > 0), p, an, 3) * (1 - T.suave(q0, 392, 402)) * (T.suave(np.abs(p[:, 0]) * S, 60, 76))
    c = costura(p, tela_col(co, "chaleco", "chaleco_canto", f, 1), ([290, 310, 420, 450], [0.26, 0.22, 0.20, 0.24]))
    X, P = pf(p)
    d, _ = poli(X, P, fr([(874, 329), (865, 345), (880, 356), (896, 368)]), True)
    return c * (1 - 0.30 * T.suave(d, 6.5, 0.5) * (p[:, 1] < 0))[:, None]          # oclusión bajo el pico despegado


def col_pano(co, no):
    p = co.astype(np.float32)
    X, P = pf(p)
    d, s = poli(X, P, fr(CRUCE), True)
    f = gasto(d, s, p, 9.0, 5, 1 - 0.5 * T.suave(P, 428, 442)) * T.suave(P, 380, 420)
    si = np.abs(sisa(p))
    f = np.maximum(f, gasto(si, px0(p), p, 6.4 * (1 - T.suave(P, 372, 398)), 3) * (1 - T.suave(P, 392, 402)) * T.suave(p[:, 0] * S, 60, 76))
    return tela_col(co, "chaleco", "chaleco_canto", f, 1)


BORDE_IZQ = fr([(985, 292), (993, 299), (999, 314), (1005, 325), (1003, 329), (997, 330), (984, 327.5), (971, 324)])
BORDE_DER = fr([(857, 295), (850, 302), (845, 315), (842, 324), (843, 328.5), (848, 331), (862, 329), (873, 325)])


def col_solapa_izq(co, no):
    p = co.astype(np.float32)
    X, P = pf(p)
    q = p * np.float32(S)
    onda = T.ruido(q, 0.055, 2, 31)
    d, s = poli(X, P, fr([(966, 306), (940, 326), (918, 350), (900, 369), (880, 389), (865, 408), (857, 421), (856, 434)]), True)
    f = gasto(d, s, p, 10.0, 7) * T.suave(P, 298, 310)
    # aguada: de casi nada junto al botón a clara entera en la punta de abajo (pesos medidos en la lámina)
    velo = np.interp(P + 7 * onda, [316, 340, 356, 370, 385, 400, 418], [0.04, 0.09, 0.17, 0.26, 0.46, 0.70, 0.84]).astype(np.float32)
    velo = velo + 0.14 * T.suave(d + 4 * onda, 20, 8) * T.suave(P, 306, 322) * (1 - T.suave(P, 375, 400))
    f = np.maximum(f, velo * (1 + 0.10 * T.ruido(q, 0.30, 2, 33)))
    d, s = poli(X, P, BORDE_IZQ, True)
    f = np.maximum(f, gasto(d, s, p, 8.5, 8))
    d, s = poli(X, P, fr([(970, 363), (941, 376), (925, 384), (906, 395), (890, 406), (874, 417.5), (863, 428)]), True)
    f = np.maximum(f, np.interp(P, [360, 372, 390, 412], [0.55, 0.92, 0.88, 0.70]).astype(np.float32) * T.suave(d, 5.2, 3.0))
    d, s = poli(X, P, fr([(968, 320), (974, 330), (978, 336)]), True)
    f = np.maximum(f, 0.75 * T.suave(d + 0.8 * onda, 3.2, 2.4))
    return tela_col(co, "chaleco", "chaleco_canto", f, 2)


def col_solapa_der(co, no):
    p = co.astype(np.float32)
    X, P = pf(p)
    q = p * np.float32(S)
    onda = T.ruido(q, 0.055, 2, 35)
    d, s = poli(X, P, fr([(878, 296), (884, 304), (900, 327), (918, 350)]), True)
    an = np.interp(P, [300, 318, 332, 350], [9.0, 11.5, 10.5, 6.5]).astype(np.float32)
    f = gasto(d, s, p, an, 11) * T.suave(P, 296, 308)
    f = np.maximum(f, (0.13 * T.suave(P, 318, 328) + 0.17 * T.suave(d + 5 * onda, an + 13, an + 1) * T.suave(P, 300, 314)) * (1 + 0.10 * T.ruido(q, 0.30, 2, 36)))
    d, s = poli(X, P, BORDE_DER, True)
    f = np.maximum(f, gasto(d, s, p, 8.5, 12))
    d, s = poli(X, P, fr([(877, 327), (870, 335), (865, 345), (872, 350), (880, 356), (890, 364), (899, 371)]), True)
    f = np.maximum(f, gasto(d, s, p, 3.0, 13, 0.92))
    return tela_col(co, "chaleco", "chaleco_canto", f, 2)


def col_cuello(co, no):
    p = co.astype(np.float32)
    X, P = pb(p)
    f = gasto(np.maximum(P - 290.0, 0), X + 200, p, 5.0, 15) * T.suave(p[:, 1], 0.0, 0.06)
    return costura(p, tela_col(co, "chaleco", "chaleco_canto", f, 2), ([285, 305], [0.40, 0.28]))


# motas de pintura gastada que suben por la costura desde la abertura: (px, py, radio); radio negativo = rizo (anillo)
MOTAS = [(1469.8, 491.4, -1.7), (1477.4, 491.6, -1.8), (1467.4, 492.8, 1.4), (1469.6, 494.2, 0.8), (1467.0, 497.0, 0.9), (1471.2, 497.6, 0.8), (1476.2, 497.4, 1.5), (1465.0, 500.0, 1.1), (1480.6, 495.6, 0.8),
         (1470.6, 501.0, 1.4), (1477.6, 500.6, 1.6), (1482.4, 499.6, 1.0), (1485.6, 497.2, 0.8), (1470.2, 488.4, 0.7), (1478.6, 488.4, 0.7), (1462.6, 497.0, 0.6)]


def motas(p):
    q = p * np.float32(S)
    X, P = pb(p)
    X, P = X + 0.7 * T.ruido(q, 0.55, 2, 63), P + 0.9 * T.ruido(q, 0.55, 2, 64)
    d = np.full(len(p), 9.0, np.float32)
    for x, y, r in MOTAS:
        h = np.hypot(X - (EXB - x), P - y)
        if r < 0:                                # rizo: anillo roto, más gordo por un lado
            g = np.arctan2(P - y, (X - (EXB - x)) * np.sign(x - EXB - 1))
            h = np.abs(h + r) - 0.50 - 0.30 * np.cos(g - 0.6) + 1.2 * T.suave(np.cos(g + 2.0), 0.55, 0.85)
            r = 0.0
        d = np.minimum(d, h - r)
    d = np.where(p[:, 1] > 0.03, d, 9.0)
    if "m" in MARCA:
        MARCA["m"] |= d < 0.8
    return T.suave(d, 0.25, -0.25)


BAJO_B = ba([(1330, 514), (1351, 517), (1384, 524), (1396, 513), (1399.5, 524), (1457, 538.5), (1465, 523), (1472, 499), (1482, 523), (1490, 538.5), (1546, 523),
             (1549, 514), (1559, 525), (1593, 516), (1610, 514)])


def col_faldon_1(co, no):
    p = co.astype(np.float32)
    lf = fr([(780, 514), (801, 515), (827, 520), (842, 508.5), (841, 520.5), (859, 527.5), (886, 536), (897, 516)])
    lr = fr([(968, 511), (979, 531), (985, 531), (1015, 522), (1046, 517), (1070, 513)])
    d1, s1 = poli(*pf(p), lf, True)
    d2, s2 = poli(*pf(p), lr, True)
    d, s = np.where(d1 < d2, d1, d2), np.where(d1 < d2, s1, s2 + 300)
    ff = gasto(d, s, p, 13.0, 21)
    db, sb = poli(*pb(p), BAJO_B, True)
    fb = gasto(db, sb, p, 13.0, 22)
    t = lado(p)
    c = tela_col(co, "chaleco", "chaleco_canto", np.maximum(ff * (1 - t) + fb * t, 0.50 * motas(p)), 4)
    return costura(p, c, ([465, 478, 490, 499], [0.34, 0.32, 0.50, 0.78]))


def col_faldon_2(co, no):
    p = co.astype(np.float32)
    X, P = pf(p)
    d, s = poli(X, P, fr([(876, 458), (883, 477), (890, 497), (897, 517), (907, 538), (914, 551)]), True)
    onda = T.ruido(p * np.float32(S), 0.2, 2, 37)
    f = gasto(d, s, p, 10.5, 24, np.interp(P, [470, 494, 506], [0.30, 0.45, 1.0]).astype(np.float32))
    f = np.maximum(f, 0.25 * T.suave(d + onda, 14.5, 11.5) * (1 - T.suave(P, 494, 508)))              # sobre la grapa la tira entera va a medio tono
    d, s = poli(X, P, fr([(914, 551), (917.5, 552.5), (966, 524), (966, 513), (968, 511), (979, 531), (985, 531), (1015, 522), (1046, 517), (1070, 513)]), True)
    f = np.maximum(f, gasto(d, s, p, 13.0, 25))
    return tela_col(co, "chaleco", "chaleco_canto", f, 4)


def col_parche(co, no):
    p = co.astype(np.float32)
    X, P = pf(p)
    c = T.base_color(co, "parche_ocre") * (1 + 0.10 * T.ruido(p, 24.0, 3, 6))[:, None]
    m = np.where(p[:, 1] < 0, poli(X, P, PARCHE_F)[0], poli(*pb(p), PARCHE_B)[0])
    c = c * (1 - 0.25 * T.suave(m, -5, 0))[:, None]
    uso = T.ruido(p, 11.0, 2, 17)                                            # manchas de uso, anchas: unas más pardas, otras más doradas
    c = c * (1 - np.array([0.06, 0.08, 0.13])[None, :] * T.suave(uso, 0.0, 0.55)[:, None] + np.array([0.05, 0.05, 0.02])[None, :] * T.suave(uso, -0.05, -0.5)[:, None])
    q = p + 0.0035 * np.stack([T.ruido(p, 130.0, 1, 21), 0 * X, T.ruido(p, 130.0, 1, 22)], axis=1)      # las motas salen torcidas
    f1, _ = T.celdas(q, 34.0, 3)
    X, P = pf(q)
    de = np.full(len(p), 9.0, np.float32)
    for (x, y), r, al in zip(fr([(1009.5, 403), (975, 424), (999, 414), (986, 437), (1002, 436)]), (1.3, 1.1, 1.2, 0.9, 1.0), (0.6, 1.5, 0.8, 1.2, 0.7)):
        de = np.minimum(de, np.hypot((X - x) * al, P - y) / r)
    k = np.where(p[:, 1] < 0, T.suave(de, 1.3, 0.5), T.suave(f1, 0.15, 0.06))
    return c * (1 - 0.20 * k)[:, None]


def col_doblez(co, no):
    p = co.astype(np.float32)
    X, P = pf(p)
    m = poli(X, P, DOBLEZ)[0]
    c = 1.02 * T.base_color(co, "parche_ocre") * (1 + 0.10 * T.ruido(p, 30.0, 2, 9))[:, None]
    return c * (1 - 0.22 * T.suave(m, -0.6, 1.4))[:, None]


def tapado(co, no, piezas, hs=(2.0, 5.0, 9.0)):
    """Cuánto tapan las otras piezas a cada vértice (0-1), midiendo sus distancias a varios px de la superficie: sombra lisa, sin grano."""
    p, n = co.astype(np.float32), no.astype(np.float32)
    o = np.zeros(len(p), np.float32)
    for h in hs:
        q = p + n * np.float32(h / S)
        d = np.full(len(p), 99.0, np.float32)
        for f in piezas:
            d = np.minimum(d, f(q) * S)
        o += np.clip(1 - d / h, 0, 1) / len(hs)
    return T.suave(o, 0.0, 1.0)


CHALECO = (tronco, pano_izq, solapa_der, solapa_izq, cuello_atras)


def col_camisa(co, no):
    p = co.astype(np.float32)
    c = T.base_color(co, "camisa") * (1 + 0.05 * T.ruido(p, 16.0, 3, 6))[:, None]
    q0 = px0(p)
    c = c * (0.97 - 0.10 * T.suave(q0, 345, 400))[:, None]
    hondo = 0.62 * T.suave(q0, 354, 402) * T.suave(np.abs(p[:, 0]) * S, 116, 92) * (np.abs(p[:, 0]) * S > 60)      # abajo, contra el costado, parda
    c = T.mezclar(c, (0.53, 0.41, 0.31), hondo)
    c = c * (1 - np.array([0.30, 0.38, 0.44])[None, :] * tapado(co, no, CHALECO)[:, None])
    return np.clip(c, 0, 1)


PIEL = dict(base="#d0d282", luz="#d8dfa1", sombra="#b3ac58")             # los de cabeza.py


def col_piel(co, no):
    """Mismos verdes que la cabeza; bajo la barbilla la sombra es un degradado liso (medida en la lámina, a media fuerza: la luz pone el resto)."""
    p = co.astype(np.float32)
    P = np.where(p[:, 1] < 0, pf(p)[1], px0(p) + 8)
    hx = {k: T.hex_rgb(v) for k, v in PIEL.items()}
    c = T.mezclar(T.base_color(co, hx["base"]), hx["sombra"], np.interp(P, [296, 306, 318, 330], [1.0, 0.75, 0.30, 0.0]))
    c = T.mezclar(c, hx["luz"], 0.45 * T.suave(P, 320, 334))
    c = c * np.interp(P, [294, 300, 310, 320], [0.80, 0.82, 0.93, 1.0])[:, None]
    return np.clip(c * (1 - np.array([0.28, 0.34, 0.40])[None, :] * tapado(co, no, CHALECO + (camisa,), (1.5, 4.0, 7.0))[:, None]), 0, 1)


# ------------------------------------------------------------------ cuerda, nudo, borlas
TINTE = {}            # nombre -> factor de tono por vértice (surcos oscuros)


def anillo(n=1600):
    """Centro de la cuerda alrededor de la cintura, por longitud de arco; empieza y acaba dentro del nudo (px 992)."""
    a = np.linspace(0, 2 * math.pi, 4000)
    rx, ry = 87.0 / S, 0.1775
    x = rx * np.sign(np.sin(a)) * np.abs(np.sin(a)) ** (2 / N_SUP)
    y = -ry * np.sign(np.cos(a)) * np.abs(np.cos(a)) ** (2 / N_SUP)
    z = np.full_like(x, (EY - 460.0) / S / CE) + 0.012 * np.clip(y / ry, 0, 1) + 0.0035 * np.clip(-y / ry, 0, 1)
    P = np.stack([x + XC, y, z], axis=1)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    t = np.linspace(0, s[-1], n, endpoint=False)
    C = np.stack([np.interp(t, s, P[:, k]) for k in range(3)], axis=1)
    k0 = int(np.argmin(np.abs(C[:, 0] - 71 / S) + 10 * (C[:, 1] > 0)))
    C = np.roll(C, -k0, axis=0)
    return np.vstack([C, C[:1]])


def cordon(nombre, C, fuera, R, paso, giro, semilla=0, lados=132):
    """Cuerda trenzada como una sola malla: dos familias de tres cordones que se cruzan por encima y por debajo.
    C: eje (n,3) · fuera(tg): eje «hacia delante» de la sección · R: radio por fuera en px · paso: px entre dos hojas de la misma fila
    giro(s): cuánto está girada la trenza sobre sí misma (rad) a s px del principio; es lo que rompe la espiga."""
    n = len(C)
    tg = np.gradient(C, axis=0)
    tg /= np.linalg.norm(tg, axis=1)[:, None]
    A = fuera(tg)
    A = A - tg * np.einsum("ij,ij->i", A, tg)[:, None]
    A /= np.linalg.norm(A, axis=1)[:, None]
    B = np.cross(tg, A)
    largo = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]) * S

    def forma(U, V):
        i = np.rint(V * (n - 1)).astype(int)
        th, sp = U * 2 * math.pi, largo[i]
        rnd = 0.22 * T.ruido(np.stack([sp * 0.035, 0 * sp, 0 * sp + semilla], axis=1).astype(np.float32), 1.0, 1, 7)
        fi = 3 * (th - giro(sp)) / (2 * math.pi)
        a, b = fi + sp / paso + rnd, fi - sp / paso + 0.5 * rnd
        ia, ib = np.rint(a), np.rint(b)
        fa, fb = a - ia, b - ib

        def cinta(x, otro, im, signo):
            lomo = 1 - np.abs(2 * x) ** 2.1
            return 2.9 * np.sqrt(np.clip(lomo, 0, 1)) + signo * 1.15 * np.cos(math.pi * otro) * np.where(im.astype(int) % 2 == 0, 1.0, -1.0)
        ha, hb = cinta(fa, b, ia, 1.0), cinta(fb, a, ib, -1.0)
        arr = ha >= hb
        h, x = np.where(arr, ha, hb), np.where(arr, fa, fb)
        id_ = np.where(arr, np.mod(ia, 3) * 7.3, np.mod(ib, 3) * 3.1 + 50)
        fibra = np.cos(2 * math.pi * x * 6 + id_) * 0.5 + 0.5 * np.cos(2 * math.pi * x * 11 + id_ * 2)
        r = R - 4.05 + h + 0.045 * fibra
        hondo = np.abs(ha - hb)
        TINTE[nombre] = ((1 - 0.30 * np.exp(-(hondo / 0.55) ** 2)) * (1 + 0.018 * fibra + 0.04 * np.sin(id_ * 1.7))).astype(np.float32)
        r = r * np.sqrt(np.clip(1 - np.clip(1 - np.minimum(sp, largo[-1] - sp) / 3.0, 0, 1) ** 2 * 0.98, 0.02, 1))
        return C[i] + (A[i] * np.cos(th)[:, None] + B[i] * np.sin(th)[:, None]) * (r / S)[:, None]
    return T.superficie(nombre, forma, lados, n, cerrada_u=True, tapas=True)


def trenza():
    C = anillo()
    return cordon("tor_cuerda", C, lambda tg: np.cross(tg, (0, 0, 1.0)) * np.sign((np.cross(tg, (0, 0, 1.0)) * (C - C.mean(axis=0))).sum()), 11.4, 20.0,
                  lambda sp: 0.95 * np.sin(sp / 74.0 + 0.4) + 0.35 * np.sin(sp / 31.0), 3)


def cabo(nombre, pts, r, giro, n=320):
    """Cabo que cuelga, trenzado como la cuerda."""
    P = T.remuestrear(pts, 0.1 / S)
    P = np.stack([np.interp(np.linspace(0, len(P) - 1, n), np.arange(len(P)), P[:, e]) for e in range(3)], axis=1)
    return cordon(nombre, P, lambda tg: np.tile((0, -1.0, 0), (len(tg), 1)), r, 17.0, lambda sp: giro + sp / 70.0, 11, lados=110)


def lobulo(nombre, pts, radios, fibras=15):
    """Vuelta del nudo: tubo gordo y liso, con fibras muy finas a lo largo."""
    P, _ = T.catmull(np.asarray(pts, float), 24)
    r0, r1, r2 = np.asarray(radios, float) / S
    t = np.linspace(0, 1, len(P))
    R = r0 + (r2 - r0) * t * t * (3 - 2 * t) + (r1 - (r0 + r2) / 2) * np.sin(math.pi * t) ** 2      # llega plano a los extremos: sin pliegue
    a = np.radians(np.linspace(89, 4, 22))
    d0, d1 = P[0] - P[1], P[-1] - P[-2]
    d0, d1 = d0 / np.linalg.norm(d0), d1 / np.linalg.norm(d1)
    P = np.vstack([P[0] + d0 * (R[0] * np.sin(a))[:, None], P, P[-1] + d1 * (R[-1] * np.sin(a[::-1]))[:, None]])
    R = np.concatenate([R[0] * np.cos(a), R, R[-1] * np.cos(a[::-1])])
    lg = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.column_stack([P, R]), axis=0), axis=1))])
    t = np.linspace(0, lg[-1], 96)                                  # anillos a la misma distancia: si se amontonan, se ve una raya
    P, R = np.stack([np.interp(t, lg, P[:, e]) for e in range(3)], axis=1), np.interp(t, lg, R)
    tg = np.gradient(P, axis=0)
    tg /= np.linalg.norm(tg, axis=1)[:, None]
    A = np.array([0, -1.0, 0]) - tg * (tg @ np.array([0, -1.0, 0]))[:, None]
    A /= np.linalg.norm(A, axis=1)[:, None]
    B = np.cross(tg, A)
    n, caja = len(P), {}

    def forma(U, V):
        k = np.rint(V * (n - 1)).astype(int)
        th = U * 2 * math.pi
        lleno = T.suave(R[k] / R.max(), 0.55, 0.97)                     # las fibras se apagan hacia la punta
        o = (0.040 * np.cos(th * fibras + 0.25 * np.sin(k * 0.03)) + 0.022 * np.cos(th * 2 * fibras + 2)) * lleno
        caja["o"] = o
        return P[k] + (A[k] * np.cos(th)[:, None] + B[k] * np.sin(th)[:, None]) * (R[k] + o / S)[:, None]
    ob = T.superficie(nombre, forma, 112, n, cerrada_u=True, tapas=True)
    TINTE[nombre] = (1 + 0.30 * caja["o"]).astype(np.float32)
    return ob


def barril(p, c, r, h, e, eje=(0, 0, 1.0)):
    q = p - np.asarray(c, np.float32)
    ej = np.asarray(eje, np.float32) / np.linalg.norm(eje)
    al = q @ ej
    ro = np.linalg.norm(q - al[:, None] * ej[None, :], axis=1)
    dx, dy = ro - (r - e), np.abs(al) - (h - e)
    return np.minimum(np.maximum(dx, dy), 0) + np.sqrt(np.maximum(dx, 0) ** 2 + np.maximum(dy, 0) ** 2) - e


def borla(p, c1, c2, eje, giro):
    """Anilla (c1) y bola (c2) con su hendidura."""
    an = barril(p, c1, 11.6 / S, 7.0 / S, 6.0 / S, eje)
    bo = T.esfera(p, c2, 12.8 / S)
    q = p - np.asarray(c2, np.float32)
    ran = np.abs(q[:, 0] * math.cos(giro) + q[:, 2] * math.sin(giro) + 4.0 / S - 6.0 * q[:, 0] ** 2)
    bo = bo + 0.0024 * np.exp(-(ran * S / 1.0) ** 2)
    bo = bo - 0.0007 * T.ruido(p, 40.0, 2, 3)
    return T.union(an, bo)


# ------------------------------------------------------------------ hilo
def dispara(px, py, objs, atras=False):
    """Punto y normal donde el píxel de la lámina toca la ropa (o el más cercano que la toque, si cae en un corte)."""
    for r in (0, 1.5, 3, 5):
        for a in range(8 if r else 1):
            q, n = _dispara(px + r * math.cos(a * math.pi / 4), py + r * math.sin(a * math.pi / 4), objs, atras)
            if q is not None:
                return q, n
    raise SystemExit("La puntada de (%s, %s) no toca nada" % (px, py))


def _dispara(px, py, objs, atras=False):
    if atras:
        o = np.array([-(px - EXB) / S, 1.0, ((EYB - py) / S + 1.0 * SE) / CE])
        v = np.array([0, -CE, -SE])
    else:
        o = np.array(F(px, py, -1.0), np.float64)
        v = np.array([0, CE, -SE])
    mejor = None
    for ob in objs:
        q, n = T.rayo(ob, o, v)
        if q is not None and (mejor is None or np.linalg.norm(q - o) < np.linalg.norm(mejor[0] - o)):
            mejor = (q, n)
    return mejor or (None, None)


def grapa(nombre, a, b, objs, atras=False, r=1.9, alto=1.2, mete=2.6, plana=1.0):
    """Hilo gordo de a a b: sale del paño, hace lomo y vuelve a entrar."""
    pts = []
    for t in (0.0, 0.25, 0.5, 0.75, 1.0):
        q, n = dispara(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, objs, atras)
        if n[1] * (1 if atras else -1) < 0:
            n = -n
        pts.append((q, n))
    nm = np.mean([n for _, n in pts], axis=0)
    nm /= np.linalg.norm(nm)
    # recto entre las puntas: el hilo no copia los escalones, los salta
    q0, q4 = pts[0][0], pts[-1][0]
    P = []
    alza = max(0.0, max(float((q - (q0 + (q4 - q0) * t)) @ nm) for (q, _), t in zip(pts, (0, 0.25, 0.5, 0.75, 1.0))))
    for t, h in ((0.0, -mete), (0.06, 0.2), (0.28, alto), (0.72, alto), (0.94, 0.2), (1.0, -mete)):
        P.append(q0 + (q4 - q0) * t + nm * (h / S + (alza if 0.2 < t < 0.8 else 0.0)))
    return T.tubo(nombre, P, [r * k / S for k in (0.9, 1.0, 1.04, 1.04, 1.0, 0.9)], lados=12, seg=5, aplastado=plana, arriba=tuple(nm))


PEGADA = {"alto": 0.35, "plana": 0.62, "r": 2.1}          # las de los parches: chatas y contra la tela


def hilo(nombre, linea, objs, atras=False, r=1.5, alto=0.7, paso=4.0):
    a = np.asarray(linea, np.float64)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(a, axis=0), axis=1))])
    t = np.linspace(0, s[-1], max(int(s[-1] / paso), 2) + 1)
    P = []
    for i, k in enumerate(t):
        q, n = dispara(np.interp(k, s, a[:, 0]), np.interp(k, s, a[:, 1]), objs, atras)
        if n[1] * (1 if atras else -1) < 0:
            n = -n
        P.append(q + n * ((alto if 0 < i < len(t) - 1 else -1.5) / S))
    return T.tubo(nombre, P, r / S, lados=9, seg=3)


# ------------------------------------------------------------------ montaje
LISAS = {"frente": {"panza": (905, 418, 940, 438), "pecho": (930, 392, 955, 412), "costado": (838, 355, 858, 378), "canto": (912, 530, 924, 540), "cuerda": (880, 458, 940, 472)},
         "espalda": {"espalda": (1430, 385, 1475, 430), "hombro": (1410, 315, 1450, 345), "faldon": (1420, 485, 1455, 505), "canto": (1425, 524, 1445, 532)}}


def zonas(nombre, extra=()):
    """Hojas ampliadas [lámina | modelo] de mi parte, de frente y de espalda."""
    for v, caja in (("frente", (770, 280, 1075, 560)), ("espalda", (1322, 280, 1624, 560))):
        x0, y0, x1, y1 = caja
        vx, vy = T.VISTAS[v][0], T.VISTAS[v][1]
        k = 4
        im = T.render_vista(v, escala=k, muestras=256)
        al = im[:, :, 3:4]
        im = im[:, :, :3] * al + np.array([0.996, 0.957, 0.925]) * (1 - al)
        for z, (a, b, c, d) in LISAS[v].items():
            m1 = np.median(T.lamina()[b:d, a:c, :3].reshape(-1, 3), axis=0)
            m2 = np.median(im[(b - vy) * k:(d - vy) * k, (a - vx) * k:(c - vx) * k].reshape(-1, 3), axis=0)
            print("TONO %-8s %-8s lamina %s modelo %s  razon %s" % (v, z, np.round(m1 * 255), np.round(m2 * 255), np.round(m1 / m2, 3)))
        im = im[(y0 - vy) * k:(y1 - vy) * k, (x0 - vx) * k:(x1 - vx) * k]
        la = T.escalar(T.lamina()[y0:y1, x0:x1, :3], (x1 - x0) * k, (y1 - y0) * k)
        ruta = os.path.join(T.CAPTURAS, "%s_%s_zona.png" % (nombre, v))
        T.guardar(ruta, np.hstack([la, np.zeros((la.shape[0], 8, 3)), im]).astype(np.float32))
        print("ZONA ->", ruta)


LUPAS = {"frente": {"cuerda": (820, 435, 1035, 480), "nudo": (960, 435, 1035, 555), "solapa": (838, 285, 925, 375), "parche": (950, 380, 1020, 460), "bajo": (798, 465, 985, 556),
                    "cuello": (870, 285, 975, 355), "cruce": (850, 335, 1000, 440), "manga_i": (1008, 303, 1072, 408), "manga_d": (772, 303, 836, 408)},
         "espalda": {"cuerda": (1372, 440, 1572, 480), "bajo": (1348, 470, 1596, 545), "costura": (1435, 285, 1510, 512), "manga": (1325, 303, 1389, 408)}}


def lupas(nombre):
    """Trozos muy ampliados [lámina sobre modelo o al lado], uno por archivo."""
    k = 9
    for v, cajas in LUPAS.items():
        vx, vy = T.VISTAS[v][0], T.VISTAS[v][1]
        im = T.render_vista(v, escala=k, muestras=256)
        im = im[:, :, :3] * im[:, :, 3:4] + np.array([0.996, 0.957, 0.925]) * (1 - im[:, :, 3:4])
        for z, (x0, y0, x1, y1) in cajas.items():
            mo = im[(y0 - vy) * k:(y1 - vy) * k, (x0 - vx) * k:(x1 - vx) * k]
            la = T.escalar(T.lamina()[y0:y1, x0:x1, :3], (x1 - x0) * k, (y1 - y0) * k)
            ancha = (x1 - x0) > 1.8 * (y1 - y0)
            hueco = np.zeros((8, la.shape[1], 3)) if ancha else np.zeros((la.shape[0], 8, 3))
            T.guardar(os.path.join(T.CAPTURAS, "%s_lupa_%s_%s.png" % (nombre, v, z)), (np.vstack if ancha else np.hstack)([la, hueco, mo]).astype(np.float32))


def compania():
    """Para mirar: carga las partes de los demás y, si faltan, las del bulto."""
    import bpy
    hay = [n for n in ("cabeza", "brazos", "piernas") if os.path.exists(os.path.join(T.PARTES, n + ".blend"))]
    T.cargar_partes(hay)
    de = {"cabeza": ("cabeza", "oreja", "pelo", "cuello"), "brazos": ("brazo", "mano"), "piernas": ("pantalon", "pierna", "pie")}
    fuera = ["torso", "faldon"] + [x for h in hay for x in de[h]]
    if len(hay) < 3:
        T.cargar_partes(["bulto"])
        for o in list(bpy.data.collections["bulto"].objects):
            if o.name.split(".")[0] in fuera:
                bpy.data.objects.remove(o)
    print("COMPAÑIA", hay)


def main():
    T.abrir("guerrero_tapadera")
    T.nueva()
    T.coleccion("torso")
    v = VOX
    mat = T.material("tela", vetas=0.04, ao=0.6, ao_distancia=0.045, grano=60.0)
    pie = T.material("tor_piel_mat", rugosidad=0.62, especular=0.22, vetas=0.02, ao=0, pelo_fino=0, grano=40)      # sin AO de material: su grano ensucia la sombra; va pintada (tapado)
    cam = T.material("tor_camisa_mat", vetas=0.04, ao=0, grano=60.0)
    met = T.material("laton", rugosidad=0.38, especular=0.5, vetas=0.05, ao=0.5, ao_distancia=0.03, grano=70.0, metal=0.0)
    COL = {"tor_chaleco": col_tronco, "tor_pano": col_pano, "tor_solapa_der": col_solapa_der, "tor_solapa_izq": col_solapa_izq, "tor_cuello": col_cuello,
           "tor_faldon": col_faldon_1, "tor_faldon_cruce": col_faldon_2, "tor_parche": col_parche, "tor_parche_doblez": col_doblez, "tor_parche_atras": col_parche, "tor_camisa": col_camisa,
           "tor_piel": col_piel}
    G = {}
    a, b = (-0.33, -0.27, 0.74), (0.33, 0.27, 1.26)
    f0, f1 = (-0.36, -0.30, 0.52), (0.36, 0.30, 0.84)
    for n, fn, mi, ma, vx in (
            ("tor_chaleco", tronco, a, b, v), ("tor_pano", pano_izq, (-0.2, -0.27, 0.74), (0.33, 0.0, 1.26), v),
            ("tor_solapa_der", solapa_der, (-0.23, -0.25, 0.95), (0.03, 0.05, 1.27), v), ("tor_solapa_izq", solapa_izq, (-0.18, -0.27, 0.78), (0.23, 0.05, 1.27), v),
            ("tor_cuello", cuello_atras, (-0.23, -0.03, 1.10), (0.23, 0.25, 1.27), v), ("tor_faldon", faldon_1, f0, f1, v),
            ("tor_faldon_cruce", faldon_2, (-0.14, -0.31, 0.50), (0.36, 0.0, 0.84), v), ("tor_parche", parche_f, (0.05, -0.27, 0.74), (0.28, 0.0, 1.0), v),
            ("tor_parche_doblez", doblez, (0.05, -0.27, 0.86), (0.16, -0.05, 0.98), 0.0016), ("tor_parche_atras", parche_b, (-0.25, 0.0, 0.74), (0.0, 0.27, 1.02), v),
            ("tor_camisa", camisa, (-0.40, -0.21, 0.76), (0.40, 0.21, 1.22), 0.0014), ("tor_piel", piel, (-0.15, -0.21, 0.98), (0.15, 0.12, 1.27), v)):
        G[n] = T.malla_sdf(n, fn, mi, ma, voxel=vx)
    ropa = [G[k] for k in ("tor_chaleco", "tor_pano", "tor_solapa_der", "tor_solapa_izq", "tor_cuello", "tor_parche", "tor_parche_doblez", "tor_parche_atras", "tor_faldon", "tor_faldon_cruce")]

    # cuerda y nudo
    cu = [trenza()]
    z = (EY - 460.0) / S / CE
    yk = -0.166

    def K(px, py, y=0.0):
        return F(px, py, yk + y)
    cu += [lobulo("tor_nudo_1", [K(980.2, 452.8, -0.006), K(984.6, 454.6, -0.014), K(988.6, 459.8, -0.012)], [8.3, 9.0, 7.8]),
           lobulo("tor_nudo_2", [K(992.0, 450.8, 0.006), K(997.4, 451.8, 0.000), K(1001.6, 457.4, 0.001)], [7.6, 8.2, 7.2]),
           lobulo("tor_nudo_3", [K(996.8, 460.4, -0.020), K(997.8, 465.8, -0.026), K(994.4, 471.4, -0.018)], [5.9, 7.0, 6.6]),
           lobulo("tor_nudo_4", [K(979.8, 472.0, -0.008), K(981.6, 471.0, -0.012), K(983.4, 470.0, -0.010)], [8.8, 9.1, 8.8])]
    for i, (l, c1, c2, g) in enumerate(((((986, 474), (989, 488), (990.5, 500), (992, 519)), (992, 520), (992.5, 538.5), 0.0),
                                        (((999, 472), (1004, 484), (1009, 497), (1015.3, 519)), (1015.5, 520), (1018, 538.5), 0.55))):
        y = [dispara(q[0], min(q[1], 508), ropa)[0][1] - 9.0 / S for q in l]
        P = [F(q[0], q[1], yy) for q, yy in zip(l, y)]
        P[0][1] = yk + 0.004
        cu.append(cabo("tor_cabo_%d" % i, P, 8.3, (0.5, 1.4)[i]))
        A, B = F(c1[0], c1[1], y[-1] - 0.002), F(c2[0], c2[1], y[-1] - 0.003)
        cu.append(T.malla_sdf("tor_borla_%d" % i, lambda p, A=A, B=B, g=g: borla(p, A, B, B - A, g), np.minimum(A, B) - 0.045, np.maximum(A, B) + 0.045, voxel=0.0012))

    # botón de latón en dos escalones
    q, n = dispara(978, 350, ropa)
    nb = n * np.array([1, 1, 0.4])
    nb /= np.linalg.norm(nb)
    nb = nb if nb[1] < 0 else -nb

    def boton(p):
        c = q + nb * 0.004
        plato = barril(p, c, 15.3 / S, 5.0 / S, 4.4 / S, nb)
        h = (p - np.asarray(c, np.float32)) @ nb.astype(np.float32)
        ro = np.linalg.norm(p - np.asarray(c, np.float32) - h[:, None] * nb[None, :].astype(np.float32), axis=1) * S
        plato = plato + 0.0050 * np.exp(-((ro - 10.6) / 1.3) ** 2)
        cup = T.elipsoide(p, c + nb * 0.007, np.full(3, 9.3 / S))
        cup = np.maximum(cup, -h - 0.004)
        return np.minimum(plato, cup + 0.0) - 0.0005 * T.ruido(p, 45.0, 2, 3)
    G["tor_boton"] = T.malla_sdf("tor_boton", boton, q - 0.055, q + 0.055, voxel=0.0013)

    # puntadas
    hi = []
    for i, (p0, p1) in enumerate((((920, 377), (927, 388)), ((937, 368.5), (942, 379.5)), ((953.5, 359.5), (961, 369)), ((909, 392.5), (904.5, 398)), ((886, 349), (880, 357)),
                                  ((852, 382), (855.5, 388.5)), ((850, 389), (847.5, 394.5)), ((858.5, 404), (862.5, 409)), ((861.5, 433), (873, 431)), ((871, 421.5), (871, 428)),
                                  ((871, 437), (873, 441)), ((985, 384), (989, 397)), ((1002, 387), (1003, 399.5)), ((963, 400.5), (973, 405.5)), ((956.5, 428), (969, 432)),
                                  ((1006, 430), (1012, 431.5)), ((889, 504), (905, 498)))):
        hi.append(grapa("tor_h%d" % i, p0, p1, ropa, **(dict(PEGADA, r=1.5) if i == 13 else PEGADA if 11 <= i <= 15 else {})))
    hi.append(hilo("tor_h17", [(843.4, 507.6), (845.2, 503.6), (848, 498.6)], ropa, r=0.62, alto=0.25, paso=3))        # hebra suelta, no grapa
    hi.append(hilo("tor_hs", [(876.5, 327), (873, 333), (869.5, 335.5), (868, 341), (865.5, 345)], ropa, r=0.95, alto=0.3, paso=3))
    for i, (p0, p1) in enumerate((((1418, 371), (1425.5, 386)), ((1440, 356.5), (1446, 373.5)), ((1455, 346.5), (1466, 359)), ((1471, 334), (1483, 344)), ((1488.5, 317.5), (1498.5, 327)),
                                  ((1506.5, 306), (1512.5, 312)), ((1514, 379.5), (1519.5, 392)), ((1540.5, 384), (1537.5, 397)), ((1492, 397.5), (1502, 403)), ((1483, 421), (1497, 430.5)),
                                  ((1544, 429), (1550, 430)))):
        hi.append(grapa("tor_b%d" % i, p0, p1, ropa, True, **(PEGADA if 6 <= i <= 10 else {"alto": 1.6 if i < 6 else 1.2})))
    hi.append(hilo("tor_b11", [(1396.4, 505.2), (1398.6, 507.4), (1400.0, 510.6)], ropa, True, r=0.85, alto=0.2, paso=2.5))
    hi.append(hilo("tor_b12", [(1397.4, 504.4), (1395.4, 506.4), (1393.6, 508.6)], ropa, True, r=0.6, alto=0.2, paso=2.5))
    G["tor_hilo_siete"] = (hilo("tor_hilo_siete", [(EXB - x, y) for x, y in SIETE], ropa, True, r=1.45, alto=0.9))
    G["tor_puntadas"] = T.juntar("tor_puntadas", hi)

    # color y material
    for k, ob in G.items():
        if GRIS:
            T.pintar(ob, (0.55, 0.56, 0.58))
        elif k == "tor_boton":
            pl, cu_ = np.array(medio(967, 344, 970, 354)), np.array(medio(975, 344, 984, 354))

            def col_boton(co, no):
                h = (co - q - nb * 0.004) @ nb
                ro = np.linalg.norm(co - q - nb * 0.004 - h[:, None] * nb[None, :], axis=1) * S
                c = T.mezclar(T.base_color(co, tuple(cu_)), tuple(pl), T.suave(ro, 9.6, 10.6))
                return c * (1 - 0.45 * np.exp(-((ro - 10.6) / 1.0) ** 2))[:, None]
            T.pintar(ob, col_boton)
        elif k == "tor_hilo_siete":
            T.pintar(ob, medio(1431, 372, 1434, 374))
        elif k == "tor_puntadas":
            def col_puntadas(co, no):
                p = co.astype(np.float32)
                c = T.base_color(co, tuple(0.92 * np.array(medio(1444, 362, 1447, 368))))
                X, P = pf(p)
                c[(p[:, 1] < 0) & (np.abs(X - (846 - EX)) < 5) & (np.abs(P - 503) < 8)] = (0.62, 0.66, 0.64)
                X, P = pb(p)
                c[(p[:, 1] > 0) & (np.abs(X - (EXB - 1398)) < 5) & (np.abs(P - 508) < 8)] = (0.42, 0.41, 0.39)
                c[(p[:, 1] > 0) & (np.abs(X - (EXB - 1394.6)) < 1.5 + 0.4 * (507 - P)) & (np.abs(P - 506.5) < 3.2)] = (0.55, 0.62, 0.62)
                return c
            T.pintar(ob, col_puntadas)
        else:
            if k in ("tor_chaleco", "tor_pano", "tor_solapa_der", "tor_solapa_izq", "tor_cuello", "tor_faldon", "tor_faldon_cruce"):
                densificar(ob, COL[k])
            T.pintar(ob, COL[k])
        T.poner(ob, met if k == "tor_boton" else pie if k == "tor_piel" else cam if k == "tor_camisa" else mat)
    for ob in cu:
        if GRIS:
            T.pintar(ob, (0.62, 0.61, 0.58))
        else:
            ti = np.ones(len(ob.data.vertices), np.float32)
            if ob.name in TINTE:
                m = min(len(ti), len(TINTE[ob.name]))
                ti[:m] = TINTE[ob.name][:m]
            T.pintar(ob, lambda co, no, ti=ti: np.clip(T.base_color(co, "cuerda") * np.array([1.04, 1.08, 1.12]) * ti[:, None], 0, 1))
        T.poner(ob, mat)
    print("REVISAR", {o.name: T.revisar(o, False)[:2] for o in list(G.values()) + cu})
    print("VERTICES", {o.name: len(o.data.vertices) for o in list(G.values()) + cu})
    T.guardar_parte("torso")
    compania()
    zonas("torso_" + RONDA)
    if "lupa" in ARG:
        lupas("torso_" + RONDA)
    for v in ("frente", "espalda"):
        print("IOU montado", v, T.comparar(v, "torso_%s_%s_montado" % (RONDA, v), escala=2, muestras=256))
    if "libre" in ARG:
        T.hoja("torso_%s_libre" % RONDA, objetivo=(0, 0, 0.9), ancho=1.15, muestras=256)


if __name__ == "__main__":
    main()
