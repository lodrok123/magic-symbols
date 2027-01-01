# -*- coding: utf-8 -*-
"""Las dos dagas del asesino: curva y recta. Ver docs/conceptos/asesino_sumicio/GUIA_PIEZAS.md.

    lanzar.ps1 herramientas\\blender\\asesino\\dagas.py -Argumentos "curva"                 todo: esculpe, guarda y compara
    ... -Argumentos "recta hoja"            solo rehace la hoja (con veneno y runa); lo demás sale de partes/tmp/dagas
    ... -Argumentos "curva nada"            no esculpe: junta lo guardado y compara
    ... -Argumentos "curva hoja rapido"     vóxel doble y pocas muestras
    ... añadiendo "vistas"                  además, hoja con otros ángulos y detalles

Todo se dibuja en píxeles del recorte dagas_x3.png y en el sistema del mango: `s` a la derecha del dibujo, `h` a lo largo
del mango hacia la punta, `w` hacia quien mira. En la escena: X = -s, Y = h, Z = w, a escala S (pomo-punta = 0,5).
"""
import os
import sys
import math
import time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix  # noqa: E402
import taller as T  # noqa: E402

TMP = os.path.join(T.PARTES, "tmp", "dagas")
REF = os.path.join(T.SALIDA, "ref", "dagas_x3.png")


# ------------------------------------------------------------------ medidas sacadas del dibujo (px de dagas_x3.png)
class Daga:
    pass


def _curva():
    d = Daga()
    d.labio, d.costado = 0.8, 900
    d.n, d.centro, d.ang = "curva", (423, 282), 18.0
    d.caja = (30, 50, 600, 1340)
    d.punta, d.techo = (122, 1184), (470, 77)
    d.semilla = 3
    # mango: silueta izquierda y derecha
    d.mango_i = [(424, 160), (404, 168), (396, 185), (384, 205), (381, 225), (374, 245), (367, 264), (350, 282), (343, 305), (340, 325),
                 (326, 343), (300, 354), (281, 366), (265, 384), (251, 402), (247, 420), (252, 432)]
    d.mango_d = [(516, 178), (518, 200), (520, 222), (517, 245), (509, 265), (502, 285), (501, 305), (501, 325), (497, 345), (495, 365),
                 (497, 385), (500, 405), (501, 430), (500, 455), (497, 480), (490, 495)]
    # vendas: centro, inclinación (px a cada lado), semiancho, capa
    d.vendas = [(-121, 2, 13, -4), (-97, -5, 17, 0), (-62, 20, 15, 3), (-66, -17, 16, 1), (-38, 3, 13, 0), (-10, -7, 19, 1.5),
                (6, 13, 13, 0), (34, -4, 15, 2), (56, 6, 13, 0.5), (70, -13, 14, 2.5), (92, 9, 14, 0.5), (106, -10, 14, 2.5),
                (128, 9, 13, 1), (140, -9, 15, 3), (160, 3, 13, 0.5), (171, 9, 13, 3)]
    # guarda: silueta y boca (coseno -> h)
    d.guarda_i = [(268, 400), (250, 425), (224, 442), (200, 462), (181, 484), (166, 508), (163, 528), (168, 540)]
    d.guarda_d = [(494, 440), (497, 470), (500, 495), (500, 520), (496, 545), (484, 565), (470, 577)]
    d.boca = [(-1, 322), (-0.88, 304), (-0.64, 262), (-0.3, 224), (0, 211), (0.3, 213), (0.62, 233), (0.85, 256), (1, 270)]
    d.solapa = [[(-22, 172), (18, 193), (52, 214), (75, 236)]]  # borde de la solapa de cuero (s, h); cuero a la derecha
    d.pomo, d.pomo_giro = (3, -153), -5.0
    # hoja: borde del lomo, arista del lomo, arista del filo, filo
    d.L0 = [(262, 400), (215, 462), (185, 510), (161, 558), (149, 580), (139, 600), (123, 640), (109, 680), (97, 720), (87, 760), (78, 800),
            (71, 860), (68, 900), (67, 940), (69, 985), (72, 1020), (79, 1060), (87, 1100), (98, 1140), (110, 1166), (122, 1184)]
    d.L1 = [(290, 412), (238, 470), (208, 520), (190, 556), (172, 590), (155, 625), (135, 668), (120, 706), (105, 750), (95, 790), (86, 850), (80, 900),
            (79, 950), (82, 1000), (89, 1050), (98, 1100), (109, 1145), (122, 1180)]
    d.L2 = [(470, 470), (452, 545), (420, 588), (390, 622), (355, 665), (322, 705), (290, 748), (258, 792), (228, 836), (200, 880), (178, 920),
            (158, 965), (143, 1010), (133, 1060), (127, 1110), (124, 1150), (122.5, 1180)]
    d.L3 = [(520, 490), (480, 543), (434, 598), (401, 640), (370, 680), (339, 720), (310, 760), (284, 800), (260, 840), (240, 880), (219, 920),
            (199, 965), (180, 1012), (166, 1055), (154, 1100), (143, 1140), (133, 1166), (122, 1184)]
    d.grueso = [(150, 16), (400, 15), (700, 12.5), (880, 9), (950, 4.5)]
    d.canto = (0.62, 0.10)  # grueso relativo en el lomo y en el filo
    d.nervio = 0.0
    d.mellas = [(0, 398, 7, 4), (0, 470, 11, 5), (0, 492, 6, 3), (0, 640, 8, 3), (0, 760, 7, 3), (3, 330, 7, 3.5), (3, 405, 6, 3)]
    d.runa = [[(205, 664, 3.6), (206, 640, 4.2), (211, 612, 4.4), (219, 580, 4.8), (223, 566, 4.8)],
              [(221, 567, 4.6), (232, 583, 4.6), (241, 604, 4.4), (246, 625, 4.2), (250, 643, 4.2)],
              [(250, 643, 4.0), (266, 633, 4.2), (288, 622, 4.2), (308, 612, 4.4), (326, 606, 4.8)],
              [(326, 606, 4.8), (312, 630, 4.4), (298, 650, 4.2), (282, 668, 4.2), (265, 686, 4.0)]]
    d.gotas_runa = [[(227, 699, 1.2), (221, 711, 5.2)]]
    d.rayas = [((262, 540), (286, 566)), ((160, 700), (196, 716)), ((120, 815), (128, 850)), ((150, 760), (140, 800)), ((206, 780), (186, 830)),
               ((128, 850), (142, 880)), ((92, 880), (106, 905)), ((330, 560), (352, 588)), ((178, 830), (166, 862)), ((112, 930), (124, 985)),
               ((225, 730), (206, 765)), ((300, 700), (280, 726)), ((250, 520), (238, 552)), ((122, 730), (134, 770)), ((100, 830), (112, 868))]
    # veneno
    d.lados_veneno = (0, 1)
    d.ven_h = (415, 700)          # donde empieza la película y donde ya es gruesa
    d.ven_todo = (948, 990)       # donde pasa a cubrir la punta entera
    d.lleno, d.claro = (740, 930), 1.0
    d.tinte = [(400, 0), (470, 14), (600, 42), (720, 66), (780, 85), (840, 150), (880, 300), (930, 700)]
    d.goteras = [[(223, 900, 3), (215, 938, 6.5), (210, 975, 7), (206, 1002, 13)],
                 [(92, 1100, 3), (103, 1135, 7), (112, 1156, 9), (120, 1176, 7.5), (128, 1192, 6)], [(158, 1085, 3), (155, 1130, 9), (149, 1156, 10), (143, 1174, 8.5), (136, 1192, 6)],
                 [(126, 1130, 6), (131, 1172, 15), (134, 1202, 13), (134, 1235, 12), (134, 1264, 16), (134, 1292, 22.5)]]
    # cola de trapo: puntos (u, v, w), semiancho
    d.cola = [[(486, 372, 26), (512, 402, 26), (528, 440, 20), (531, 490, 14), (526, 545, 12), (532, 600, 10), (541, 650, 8), (541, 692, 8)],
              [(488, 384, 34), (506, 412, 34), (514, 455, 28), (515, 510, 22), (513, 570, 18), (513, 640, 14), (508, 700, 12), (503, 757, 12)],
              [(490, 398, 24), (506, 428, 22), (510, 480, 10), (506, 535, 2), (494, 590, 0), (482, 650, 2), (476, 712, 2)],
              [(488, 380, 10), (516, 418, 8), (524, 470, 4), (522, 530, 2), (520, 600, 0), (522, 665, -2), (515, 737, -2)],
              [(490, 410, 10), (508, 450, 2), (510, 510, -8), (500, 560, -12), (484, 605, -12), (473, 655, -12)],
              [(488, 390, -8), (514, 425, -10), (526, 480, -10), (524, 550, -10), (534, 610, -8), (549, 662, -8)],
              [(490, 395, 0), (512, 440, -14), (518, 500, -20), (512, 570, -22), (500, 630, -20), (492, 690, -18)]]
    d.cola_ancho = [11, 12, 11, 11, 9, 9, 10]
    # tira de tela que cruza la guarda
    d.tira = [(-92, 163), (-50, 172), (-14, 184), (20, 200), (44, 216)]
    return d


def _recta():
    d = Daga()
    d.labio, d.costado = 0.1, 104
    d.n, d.centro, d.ang = "recta", (774, 265), 0.0
    d.caja = (630, 20, 950, 1320)
    d.punta, d.techo = (774, 1184), (775, 30)
    d.semilla = 11
    d.mango_i = [(735, 108), (722, 122), (714, 140), (709, 160), (708, 180), (713, 200), (711, 220), (711, 236), (704, 256), (703, 276), (707, 296),
                 (705, 318), (697, 334), (684, 348), (677, 366), (680, 380), (674, 398), (677, 412), (690, 425)]
    d.mango_d = [(815, 108), (829, 122), (835, 140), (842, 160), (843, 180), (837, 200), (836, 220), (842, 238), (849, 258), (847, 280), (844, 300),
                 (850, 318), (862, 334), (874, 350), (882, 366), (884, 382), (886, 398), (882, 414), (868, 425)]
    d.vendas = [(-131, 3, 12, -3), (-104, -9, 15, 1), (-96, 9, 13, 2), (-74, 16, 15, 3), (-76, -14, 14, 1), (-50, -7, 14, 0.5),
                (-24, 8, 17, 1.5), (-6, -12, 14, 3), (16, 4, 15, 0), (36, -4, 14, 2), (52, 4, 11, 0), (76, -9, 15, 1.5), (92, 8, 14, 0.5),
                (106, -9, 14, 3), (124, 8, 13, 1), (138, -6, 13, 2)]
    d.guarda_i = [(690, 385), (676, 412), (662, 436), (652, 456), (651, 474), (658, 488), (668, 494)]
    d.guarda_d = [(860, 385), (876, 412), (888, 434), (895, 452), (894, 468), (888, 480), (880, 486)]
    d.boca = [(-1, 228), (-0.9, 221), (-0.76, 204), (-0.6, 198), (0, 196), (0.6, 197), (0.78, 203), (0.92, 214), (1, 219)]
    d.solapa = [[(6, 140), (40, 163), (80, 186), (130, 217)], [(6, 146), (-40, 163), (-84, 182), (-137, 206)]]
    d.pomo, d.pomo_giro = (2, -175), 0.0
    d.L0 = [(684, 420), (680, 480), (678, 540), (681, 580), (686, 620), (689, 660), (693, 700), (698, 740), (704, 780), (710, 820), (716, 860), (723, 910),
            (729, 950), (735, 992), (742, 1040), (749, 1090), (757, 1138), (774, 1184)]
    d.L1 = [(698, 420), (694, 480), (695, 560), (703, 640), (711, 700), (716, 780), (724, 850), (736, 920), (747, 985), (757, 1060), (764, 1120), (773, 1178)]
    d.L2 = [(852, 420), (856, 480), (855, 560), (847, 640), (839, 700), (831, 770), (819, 850), (808, 920), (799, 985), (790, 1060), (784, 1120), (775, 1178)]
    d.L3 = [(864, 420), (867, 480), (868, 540), (865, 580), (861, 620), (857, 660), (852, 700), (848, 740), (842, 780), (836, 820), (830, 860), (823, 910),
            (817, 950), (811, 992), (804, 1040), (798, 1090), (791, 1138), (774, 1184)]
    d.grueso = [(150, 13), (400, 12.5), (700, 10.5), (860, 8), (918, 4)]
    d.canto = (0.12, 0.12)
    d.nervio = 0.55
    d.mellas = [(0, 352, 6, 3), (0, 428, 10, 5), (0, 470, 7, 4), (3, 392, 9, 6), (3, 420, 6, 3), (3, 505, 7, 3), (0, 560, 7, 3), (3, 590, 6, 3)]
    d.runa = [[(747, 622, 3.4), (738, 600, 4.4), (733, 575, 4.8), (728, 548, 5.0), (722, 529, 4.4)],
              [(722, 529, 4.8), (737, 543, 5.0), (752, 563, 5.0), (764, 582, 5.0), (774, 598, 4.8)],
              [(774, 598, 4.8), (784, 580, 5.0), (796, 562, 5.0), (811, 543, 5.0), (829, 529, 4.8)],
              [(829, 529, 4.8), (824, 556, 5.0), (820, 578, 4.8), (814, 600, 4.4), (806, 619, 3.6)]]
    d.gotas_runa = [[(774, 624, 1.0), (773, 640, 3.6), (773, 656, 6.2)], [(772, 670, 0.8), (771, 684, 2.4), (771, 692, 4.2)]]
    d.rayas = [((724, 690), (751, 788)), ((706, 660), (716, 690)), ((716, 690), (704, 726)), ((700, 560), (716, 540)), ((800, 520), (812, 500)),
               ((836, 650), (850, 655)), ((735, 490), (752, 520)), ((742, 720), (756, 744)), ((800, 700), (788, 736)), ((820, 600), (840, 616)),
               ((790, 800), (802, 830)), ((734, 820), (728, 850)), ((700, 740), (716, 760)), ((800, 640), (816, 676)), ((752, 860), (744, 890))]
    d.lados_veneno = (1, 1)
    d.ven_h = (590, 800)
    d.ven_todo = (905, 940)
    d.lleno, d.claro = (600, 880), 0.3
    d.tinte = [(490, 0), (560, 14), (620, 48), (670, 90), (730, 200), (800, 700)]
    d.goteras = [[(750, 1078, 2), (752, 1115, 7), (755, 1146, 10.5), (761, 1166, 9), (769, 1184, 6)], [(797, 1078, 2), (796, 1115, 7), (793, 1146, 10.5), (787, 1166, 9), (779, 1184, 6)],
                 [(774, 1110, 5), (774, 1165, 17), (774, 1196, 12), (774, 1226, 9), (774, 1254, 11.5), (774, 1282, 17)]]
    d.cola = [[(860, 338, 20), (888, 362, 24), (902, 398, 22), (905, 440, 18), (906, 490, 14), (908, 540, 10), (916, 584, 10)],
              [(860, 346, 30), (882, 374, 32), (892, 416, 28), (894, 470, 22), (897, 530, 18), (899, 580, 16), (899, 636, 16)],
              [(860, 360, 22), (874, 392, 16), (882, 440, 14), (886, 490, 10), (884, 540, 8), (880, 602, 8)],
              [(862, 342, 4), (892, 370, 4), (906, 416, 2), (905, 470, 0), (902, 530, 0), (906, 580, 0), (908, 618, 0)],
              [(860, 358, -6), (882, 392, -10), (892, 440, -12), (893, 500, -14), (888, 550, -14), (891, 600, -14)],
              [(858, 348, -16), (884, 376, -18), (902, 416, -16), (909, 460, -14), (908, 520, -12), (921, 572, -12)]]
    d.cola_ancho = [10, 11, 9, 10, 9, 9]
    d.tira = [(-74, 92), (-40, 112), (-6, 134), (30, 155), (62, 175), (88, 192)]
    return d


def preparar(d):
    a = math.radians(d.ang)
    d.co, d.se = math.cos(a), math.sin(a)
    hp, ht = sh(d, *d.punta)[1], sh(d, *d.techo)[1]
    d.S = 0.5 / float(hp - ht)
    d.h_punta = float(hp)
    for k in ("mango_i", "mango_d", "guarda_i", "guarda_d", "L0", "L1", "L2", "L3"):
        setattr(d, k, linea(d, getattr(d, k), getattr(d, k) and k[0] == "L"))
    d.lisas = [[L[0], L[1].copy()] for L in (d.L0, d.L1, d.L2, d.L3)]
    rnd = np.random.RandomState(d.semilla)
    for lado, h0, r, prof in d.mellas:  # melladuras: el borde entra
        L = d.L0 if lado == 0 else d.L3
        H = L[0]
        t = np.clip(1 - np.abs(H - h0) / r, 0, 1)
        t2 = np.clip(1 - np.abs(H - h0 - r * 0.4) / (r * 0.6), 0, 1) * 0.5
        L[1][:] += (1 if lado == 0 else -1) * prof * np.maximum(t, t2)
    for L, sg in ((d.L0, 1), (d.L3, -1)):  # filo irregular
        n = np.interp(L[0], np.arange(-500, 1500, 23), rnd.uniform(0, 1.0, 87))
        L[1][:] += sg * n * (L[0] < d.h_punta - 60)
    d.runa_sh = [[(*sh(d, u, v), r * 0.9) for u, v, r in t] for t in d.runa + d.gotas_runa]
    d.rayas_sh = [(sh(d, *p), sh(d, *q)) for p, q in d.rayas]
    return d


def sh(d, u, v):
    du, dv = np.asarray(u, np.float64) - d.centro[0], np.asarray(v, np.float64) - d.centro[1]
    return du * d.co + dv * d.se, -du * d.se + dv * d.co


def linea(d, puntos, hoja=False):
    """Puntos del dibujo -> (H, s) densos, para interpolar s(h)."""
    s, h = sh(d, *np.array(puntos, float).T)
    P, _ = T.catmull(np.stack([s, h, 0 * s], 1), 12)
    o = np.argsort(P[:, 1])
    H = np.arange(P[o[0], 1], P[o[-1], 1] + 0.5, 1.0)
    s = np.interp(H, P[o, 1], P[o, 0])
    if hoja:  # pasada la punta los bordes se cruzan
        H = np.append(H, H[-1] + 40)
        s = np.append(s, s[-1] + (s[-1] - s[-12]) * 3)
    return [H, s]


def en(L, h):
    return np.interp(h, L[0], L[1]).astype(np.float32)


def loc(d, s, h, w):
    return np.stack([-np.asarray(s), np.asarray(h), np.asarray(w)], axis=-1) * d.S


def shw(d, p):
    return -p[:, 0] / d.S, p[:, 1] / d.S, p[:, 2] / d.S


def ss(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tab(x, t):
    t = np.array(t, float)
    return np.interp(x, t[:, 0], t[:, 1]).astype(np.float32)


def mix(a, b, t):
    a, b = [T.hex_rgb(c) if isinstance(c, str) else c for c in (a, b)]
    return a + (b - a) * np.asarray(t, np.float32)[..., None]


def poner_color(ob, rgb, capa="Col"):
    me = ob.data
    if capa in me.attributes:
        me.attributes.remove(me.attributes[capa])
    a = me.color_attributes.new(capa, "FLOAT_COLOR", "POINT")
    c = T.lineal(np.clip(rgb, 0, 1).reshape(-1, 3))
    a.data.foreach_set("color", np.hstack([c, np.ones((len(c), 1), np.float32)]).astype(np.float32).ravel())


def poner_valor(ob, nombre, v):
    a = ob.data.attributes.new(nombre, "FLOAT", "POINT")
    a.data.foreach_set("value", np.ascontiguousarray(v, np.float32))


# ------------------------------------------------------------------ hoja
def dist_trazos(d, s, h, trazos):
    """Distancia (px) al borde de unos trazos de grosor variable; lejos vale 99."""
    r = np.full(len(s), 99.0, np.float32)
    pts = np.array([q for t in trazos for q in t])
    m = np.where((s > pts[:, 0].min() - 45) & (s < pts[:, 0].max() + 45) & (h > pts[:, 1].min() - 45) & (h < pts[:, 1].max() + 45))[0]
    if len(m) == 0:
        return r
    x, y = s[m], h[m]
    rr = np.full(len(m), 99.0, np.float32)
    for t in trazos:
        t = np.array(t, float)
        P, R = T.catmull(np.stack([t[:, 0], t[:, 1], 0 * t[:, 0]], 1), 5, t[:, 2])
        for i in range(len(P) - 1):
            a, b = P[i, :2], P[i + 1, :2] - P[i, :2]
            k = np.clip(((x - a[0]) * b[0] + (y - a[1]) * b[1]) / max(b @ b, 1e-9), 0, 1)
            di = np.hypot(x - a[0] - k * b[0], y - a[1] - k * b[1]) - (R[i] + (R[i + 1] - R[i]) * k)
            rr = np.minimum(rr, di)
    r[m] = rr
    return r


def dist_rayas(d, s, h):
    """1 en el centro de cada arañazo."""
    r = np.zeros(len(s), np.float32)
    tem = T.ruido(np.stack([s * 0.03, h * 0.05, 0 * s], 1).astype(np.float32), 1.0, 3, 12) * 7
    for (a, b) in d.rayas_sh:
        a, b = np.array(a), np.array(b)
        m = np.where((np.abs(s - (a[0] + b[0]) / 2) < abs(a[0] - b[0]) / 2 + 9) & (np.abs(h - (a[1] + b[1]) / 2) < abs(a[1] - b[1]) / 2 + 9))[0]
        if len(m) == 0:
            continue
        x, y, q = s[m] + tem[m], h[m], b - a
        k = np.clip(((x - a[0]) * q[0] + (y - a[1]) * q[1]) / (q @ q), 0, 1)
        di = np.hypot(x - a[0] - k * q[0], y - a[1] - k * q[1])
        r[m] = np.maximum(r[m], np.clip(1 - di / (0.6 + 0.9 * np.sin(np.pi * np.clip(k * 0.9 + 0.08, 0, 1))), 0, 1))
    return r


def lineas_hoja(d, h):
    return tuple(en(L, h) for L in d.lisas)


def alto_hoja(d, s, h):
    """Medio grueso de la hoja lisa."""
    L0, L1, L2, L3 = lineas_hoja(d, h)
    H = tab(h, d.grueso)
    k0, k3 = d.canto
    f0 = k0 + (1 - k0) * (s - L0) / np.maximum(L1 - L0, 1.0)
    f3 = k3 + (1 - k3) * (L3 - s) / np.maximum(L3 - L2, 1.0)
    c = (L1 + L2) * 0.5
    med = 1 + d.nervio * np.clip(1 - np.abs(s - c) / np.maximum((L2 - L1) * 0.5, 1.0), 0, 1) * ss(d.h_punta - h, 0, 120)
    return H * np.clip(np.minimum(np.minimum(f0, f3), med), 0.02, 2), (L0, L1, L2, L3)


def f_hoja(d, detalle=True):
    def f(p):
        s, h, w = shw(d, p)
        alto, (L0, L1, L2, L3) = alto_hoja(d, s, h)
        if detalle:
            q = p / d.S * np.float32(1 / 100.0)  # centenas de píxel
            alto = alto + T.ruido(q, 3.2, 3, 5) * 1.0 - T.surcos(q, 6.5, 21) * 0.6 - dist_rayas(d, s, h) * 1.6
            alto = alto - 3.0 * ss(-dist_trazos(d, s, h, d.runa_sh), -1.8, 0.2)
        borde = np.maximum(en(d.L0, h) - s, s - en(d.L3, h)) * 0.88
        return np.maximum(np.maximum(borde, (np.abs(w) - alto) * 0.9), 130 - h) * d.S
    return f


def fuera_arista(d, s, L):
    """Cuánto se ha pasado de la arista hacia el filo envenenado (px); negativo, hacia el centro."""
    m = s - L[2]
    if d.lados_veneno[0]:
        m = np.maximum(m, L[1] - s)
    return m


def pelicula(d, s, h, L):
    """Grueso de la película de veneno y distancia a su orilla."""
    ola = np.sin(h * 0.052 + d.semilla) * 3 + np.sin(h * 0.021) * 4
    m = fuera_arista(d, s, L) + 2 + ola * 0.6 + 170 * ss(h, *d.ven_todo) ** 1.5 - 14 * (1 - ss(h, d.ven_h[0], d.ven_h[1] - 90))
    g = 0.2 + 5.6 * ss(h, *d.ven_h)
    th = g * ss(m, -1, 9) + 1.6 * np.exp(-((m - 8) / 5.0) ** 2) * ss(h, *d.ven_h) - 0.9
    return th, m


def f_veneno(d):
    got = []
    for g in d.goteras:
        Q, R = T.catmull(np.array([(*sh(d, u, v), 0) for u, v, r in g]), 5, [r for _, _, r in g])
        got.append((Q, np.interp(np.linspace(0, len(g) - 1, len(R)), np.arange(len(g)), [r for _, _, r in g])))

    def f(p):
        s, h, w = shw(d, p)
        alto, L = alto_hoja(d, s, h)
        th, m = pelicula(d, s, h, L)
        dx = np.maximum(L[0] - s, s - L[3]) * 0.88
        dz = (np.abs(w) - alto) * 0.9
        base = T.union_s(-T.union_s(-dx, -dz, 5.0), np.full(len(s), 1e3, np.float32), 0)  # canto redondeado
        base = np.maximum(base - th, np.maximum(-4 - m, d.ven_h[0] - h))
        q = np.stack([s, h, w], 1).astype(np.float32)
        for Q, R in got:
            c = T.union(*[T.capsula(q, Q[i], Q[i + 1], R[i], R[i + 1]) for i in range(len(Q) - 1)])
            base = T.union_s(base, c, 5.0)
        return base * d.S
    return f


def color_hoja(d, p, n):
    s, h, w = shw(d, p)
    _, L = alto_hoja(d, s, h)
    L0, L1, L2, L3 = L
    q = p / d.S * np.float32(0.01)
    n1, n2, n3 = T.ruido(q, 2.2, 4, 1), T.ruido(q, 6.5, 3, 2), T.ruido(q, 17, 2, 3)
    c = mix("#463d3a", "#6b5f59", ss(n1 + 0.5 * n2 + 0.55 * d.claro * ss(h, 330, 600) - 0.3, -0.6, 0.6))
    c = mix(c, "#312927", 0.5 * ss(T.ruido(q, 3.6, 3, 7), 0.12, 0.55))
    c = c * (1 + 0.20 * n3 + 0.12 * n2)[:, None]
    # vetas claras del forjado
    ve = np.maximum(T.surcos(q, 6.5, 21) ** 2 * ss(n1, -0.25, 0.35), T.surcos(q, 13, 23) ** 2 * ss(n1 + n2, -0.2, 0.4) * 0.8)
    c = mix(c, "#a99b91", 0.42 * ve)
    c = mix(c, "#cbbdb0", 0.55 * T.surcos(q, 2.2, 27) ** 4 * ss(n2, 0.05, 0.4))
    # biseles
    bis = np.maximum(ss(L1 - s, 0, 2.5), ss(s - L2, 0, 2.5))
    veta = T.ruido(np.stack([s * 0.12, h * 0.012, w * 0.02], 1).astype(np.float32), 1.0, 3, 4)
    c = mix(c, mix("#4c433e", "#8a7e75", ss(veta, -0.45, 0.45)), 0.85 * bis)
    # aristas brillantes, rotas a trozos
    roto = 0.25 + 0.75 * ss(T.ruido(q, 3.0, 4, 31), -0.5, 0.0)
    ari = np.maximum(np.exp(-((s - L1) / 2.3) ** 2), np.exp(-((s - L2) / 2.3) ** 2))
    if d.nervio:
        ari = np.maximum(ari, np.exp(-((s - (L1 + L2) / 2) / 1.6) ** 2) * (0.35 + 0.65 * ss(T.ruido(q, 2.0, 4, 33), -0.3, 0.3)))
    ari = np.maximum(ari, 0.7 * np.exp(-(np.minimum(s - L0, L3 - s) / 2.4) ** 2) * (1 - 0.8 * ss(np.abs(n[:, 0]), 0.55, 0.9)))
    c = mix(c, "#f6ead9", np.clip(ari * roto, 0, 1) * 0.95)
    ray = dist_rayas(d, s, h)
    c = mix(c, "#cbbdaf", 0.7 * ray)
    # sombra bajo la guarda
    c = c * (1 - 0.45 * np.exp(-np.clip(h - 215, 0, None) / 22))[:, None]
    # verde: tinte del veneno y halo de la runa
    m = fuera_arista(d, s, L)
    an = np.maximum(tab(h, d.tinte), 0.01)
    g = np.clip(1 + (np.minimum(m, 0) + 5 * n2 + 3 * n3) / an, 0, 1) * ss(an, 0, 16)
    g = np.clip(g, 0, 1) ** 1.25
    hilos = T.ruido(np.stack([s * 0.16, h * 0.014, w * 0.03], 1).astype(np.float32), 1.0, 3, 44)
    lleno = ss(h, *d.lleno)
    v = 0.10 + 0.42 * g + 0.42 * lleno + 0.30 * hilos + 0.12 * n2 + 0.7 * ari
    verde = mix(mix("#4d5a08", "#8fa406", ss(v, 0.1, 0.8)), "#d3e61e", ss(v, 0.75, 1.35))
    c = mix(c, verde * (1 + 0.10 * n3)[:, None], 0.94 * g)
    dr = np.maximum(dist_trazos(d, s, h, d.runa_sh), 0)
    halo = 0.75 * np.exp(-dr / 5.5) + 0.22 * np.exp(-dr / 16)
    c = mix(c, "#8fa800", np.clip(halo, 0, 0.9))
    return c, np.clip(0.55 * g + 0.8 * halo, 0, 1)


def color_veneno(d, p, n):
    s, h, w = shw(d, p)
    _, L = alto_hoja(d, s, h)
    th, m = pelicula(d, s, h, L)
    q = p / d.S * np.float32(0.01)
    n2 = T.ruido(np.stack([s * 0.05, h * 0.012, w * 0.05], 1).astype(np.float32), 1.0, 2, 6)
    an = np.maximum(L[3] - L[2], 6)
    x = np.clip((s - L[2]) / an, -1, 1.3)                       # 0 en la arista, 1 en el filo
    if d.lados_veneno[0]:
        x = np.maximum(x, np.clip((L[1] - s) / np.maximum(L[1] - L[0], 6), -1, 1.3))
    orilla = np.exp(-(np.clip(m - 3, 0, None) / 3.8) ** 2)
    arista = np.exp(-((x) * an / 3.5) ** 2)
    filo = ss(x, 0.72, 1.0)
    b = 0.16 + 0.35 * n2 + 0.75 * orilla * (1 - 0.7 * ss(h, d.ven_todo[0] - 70, d.ven_todo[0] - 5)) + 0.8 * arista + 0.45 * filo
    # hilo de luz a lo largo del filo, como un reflejo
    b = b + 0.5 * np.exp(-((x - 0.62) / 0.07) ** 2) * ss(n2, -0.1, 0.3) * ss(h, d.ven_h[1], d.ven_h[1] + 80)
    b = b - 0.45 * (1 - ss(np.abs(n[:, 2]), 0.15, 0.7)) + 0.35 * ss(np.abs(n[:, 2]), 0.93, 1.0) * ss(h, d.h_punta - 110, d.h_punta - 60)
    fuera = ss(h, d.h_punta - 40, d.h_punta + 5)                # la gota: centro claro y contorno oliva
    cen = 0.04 + 0.72 * ss(np.abs(n[:, 2]), 0.45, 1.0) + 0.5 * ss(n[:, 1], 0.3, 0.95) + 0.25 * n2
    b = b * (1 - fuera) + cen * fuera
    c = mix("#536600", "#9db400", ss(b, 0.05, 0.65))
    c = mix(c, "#e4f62c", ss(b, 0.5, 1.05))
    return c + 0.03 * T.ruido(q, 8, 2, 3)[:, None]


def mat_brillo(nombre, tipo, rug, fuerza, por_atributo=False, relieve=0.5, espec=None):
    """Material del taller con el color pintado y emisión del mismo color (opcionalmente por zonas: atributo Brillo)."""
    m = T.material(nombre, tipo, "#6a5f5a", atributo="Col", rugosidad=rug, relieve=relieve)
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    a = nt.nodes.new("ShaderNodeAttribute")
    a.attribute_name = "Col"
    nt.links.new(a.outputs["Color"], b.inputs["Emission Color"])
    if por_atributo:
        g = nt.nodes.new("ShaderNodeAttribute")
        g.attribute_name = "Brillo"
        k = nt.nodes.new("ShaderNodeMath")
        k.operation = "MULTIPLY"
        k.inputs[1].default_value = fuerza
        nt.links.new(g.outputs["Fac"], k.inputs[0])
        nt.links.new(k.outputs[0], b.inputs["Emission Strength"])
    else:
        b.inputs["Emission Strength"].default_value = fuerza
    if espec is not None:
        b.inputs["Specular IOR Level"].default_value = espec
    return m


def caja_hoja(d, h0, h1, extra=0):
    H = np.arange(h0, h1)
    a, b = en(d.L0, H).min() - 12 - extra, en(d.L3, H).max() + 12 + extra
    A, B = loc(d, b, h0, -34), loc(d, a, h1, 34)
    return np.minimum(A, B), np.maximum(A, B)


def hacer_hoja(d):
    lo, hi = caja_hoja(d, 126, d.h_punta + 8)
    ob = T.malla_sdf("Hoja_" + d.n, f_hoja(d), lo, hi, voxel=0.0005, suavizar=1)
    co, no = T._verts(ob)
    c, br = color_hoja(d, co, no)
    poner_color(ob, c)
    poner_valor(ob, "Brillo", br)
    T.poner(ob, mat_brillo("daga_%s_hierro" % d.n, "liso", 0.45, 0.42, True))
    gmax = max(sh(d, u, v)[1] + r for g in d.goteras for u, v, r in g)
    lo, hi = caja_hoja(d, d.ven_h[0] - 6, gmax + 8, 16)
    ve = T.malla_sdf("Veneno_" + d.n, f_veneno(d), lo, hi, voxel=0.0006, suavizar=3)
    co, no = T._verts(ve)
    poner_color(ve, color_veneno(d, co, no))
    T.poner(ve, mat_brillo("daga_%s_veneno" % d.n, "liso", 0.12, 0.25, relieve=0.0, espec=0.22))

    pts = np.array([q for t in d.runa_sh for q in t])

    def f(p):
        s, h, w = shw(d, p)
        alto, _ = alto_hoja(d, s, h)
        dr = dist_trazos(d, s, h, d.runa_sh)
        return np.maximum(dr * 0.9, np.maximum(np.abs(w) - alto + 0.7 + 0.06 * np.clip(dr + 4, 0, 4) ** 2, alto - 5 - np.abs(w))) * d.S
    A, B = loc(d, pts[:, 0].max() + 9, pts[:, 1].min() - 9, -30), loc(d, pts[:, 0].min() - 9, pts[:, 1].max() + 9, 30)
    ru = T.malla_sdf("Runa_" + d.n, f, np.minimum(A, B), np.maximum(A, B), voxel=0.0005, suavizar=2)
    co, _ = T._verts(ru)
    s, h, w = shw(d, co)
    k = ss(-dist_trazos(d, s, h, d.runa_sh), 0.0, 3.4)
    poner_color(ru, mix("#b4d400", "#eaff3c", k))
    T.poner(ru, mat_brillo("daga_%s_runa" % d.n, "liso", 0.4, 0.75, relieve=0.0, espec=0.2))
    return [ob, ve, ru]


# ------------------------------------------------------------------ mango
def eje_mango(d, h, izq, der):
    a, b = en(izq, h), en(der, h)
    return (a + b) / 2, (b - a) / 2


def fondo_mango(a):
    """Semieje en profundidad según el semiancho: el puño casi redondo, la base más plana."""
    return np.where(a < 66, a * 0.92, 60.7 + (a - 66) * 0.22)


def vendas(d, th, h):
    """Relieve de las tiras (px hacia fuera), sombra de pliegue 0-1 y número de tira."""
    best = np.full(th.shape, -9.0)
    segundo = np.full(th.shape, -9.0)
    luz = np.zeros(th.shape)
    cual = np.zeros(th.shape, int)
    rnd = np.random.RandomState(d.semilla + 50)
    ct, st = np.cos(th), np.sin(th)
    for i, (h0, A, W, capa) in enumerate(d.vendas):
        f = rnd.uniform(0, 6.28, 3)
        # por detrás las capas cambian de orden
        hi = h0 + A * ct + 2.2 * np.sin(2 * th + f[0]) + 1.6 * np.sin(3 * th + f[1])
        Wi = W * (1.1 + 0.14 * np.sin(th + f[2]) + 0.08 * np.sin(4 * th + f[0]))
        y = (h - hi) / Wi
        x = np.stack([ct * 0.9 + i * 7.3, st * 0.9 + i * 3.1, y * 0.95 + i * 5], -1).reshape(-1, 3).astype(np.float32)
        pl = T.ruido(x, 1.25, 2, i + 3).reshape(th.shape)
        fino = T.ruido(x * np.array((1.6, 1.6, 4.5), np.float32), 1.3, 2, i + 9).reshape(th.shape)
        surco = np.zeros(th.shape)
        for k, (y0, amp) in enumerate(((-0.28, 0.5), (0.36, 0.45))):  # dos pliegues por tira que vagan y se apagan
            z = np.stack([ct * 1.1 + i * 3.7 + k * 9, st * 1.1, 0 * ct + k + i], -1).reshape(-1, 3).astype(np.float32)
            va, fu = T.ruido(z, 1.0, 2, 60 + i).reshape(th.shape), T.ruido(z, 0.7, 1, 90 + i).reshape(th.shape)
            if k and i % 2:
                continue
            surco = np.maximum(surco, np.exp(-((y - y0 - amp * va) / 0.12) ** 2) * ss(fu, -0.35, 0.15))
        perfil = np.sqrt(np.clip(1 - np.abs(y) ** 2.1, 0, 1))
        r = 1.5 * capa * (0.8 + 0.4 * np.sin(th + f[1])) + 12.5 * perfil - 4.5 * surco * perfil + 1.3 * pl + 0.3 * fino
        r = np.where(np.abs(y) < 1, r, -9)
        g = r > best
        segundo = np.where(g, best, np.maximum(segundo, r))
        best = np.where(g, r, best)
        luz = np.where(g, np.clip(perfil * (1 - 0.7 * surco) + 0.10 * fino, 0, 1), luz)
        cual = np.where(g, i, cual)
    junta = np.exp(-((best - segundo) / 1.7) ** 2) * ss(best, -2, 2)  # canal donde una tira monta sobre otra
    sombra = np.exp(-(best - segundo) / 2.1)
    return np.maximum(best - 2.6 * junta, 5), luz * (1 - 0.75 * sombra), cual


def color_tela(luz, p, tono=0.0):
    n = T.ruido(p, 26, 3, 5)
    c = mix("#35100f", "#7c3a38", ss(luz, 0.1, 0.62))
    c = mix(c, "#a05a52", 0.75 * ss(luz + 0.35 * n, 0.68, 1.15))
    c = mix(c, "#6a3a2a", 0.28 * ss(T.ruido(p, 40, 3, 15), 0.05, 0.5))
    return c * (1 + tono + 0.09 * T.ruido(p, 150, 2, 8))[..., None]


def cerrada(ob):
    """Normales hacia fuera."""
    if T.revisar(ob, False)[2] < 0:
        ob.data.flip_normals()
    return ob


def soldar(ob):
    """Une los vértices de los extremos, que están todos en el mismo punto. Después de pintar."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    n = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if v.index < 960 or v.index >= n - 960], dist=2e-7)
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def hacer_empunadura(d):
    nu, nv = (900, 760) if T.CALIDAD <= 1 else (450, 380)
    h0, h1 = d.vendas[0][0] - 14, max(v[0] for v in d.vendas) + 13
    sal = {}

    def f(U, V):
        th = -U * 2 * math.pi + math.pi / 2
        th = -th
        t = np.clip((V - 0.01) / 0.98, 0, 1)
        h = h0 + (h1 - h0) * t
        c, a = eje_mango(d, h, d.mango_i, d.mango_d)
        b = fondo_mango(a)
        r, luz, _ = vendas(d, th, h)
        r = r - 9.5
        # la base suelta más bulto y las puntas se meten
        r = r - 16 * (1 - ss(t, 0, 0.02)) - 16 * ss(t, 0.985, 1)
        k = np.where((V < 0.004) | (V > 0.996), 0.0, 1.0)
        sal["luz"] = luz
        return loc(d, c + (a + r) * np.cos(th) * k, h, (b + r) * np.sin(th) * k)
    ob = cerrada(T.superficie("Empunadura_" + d.n, f, nu, nv, cerrada_u=True))
    co, _ = T._verts(ob)
    poner_color(ob, color_tela(sal["luz"], co))
    T.poner(ob, T.material("daga_%s_tela" % d.n, "lino", "#7a3535", atributo="Col", escala=1.7, relieve=0.55))
    return ob


def superficie_guarda(d, th, h):
    """Punto exterior de la guarda sin labio ni solapas: (s, w)."""
    c, a = eje_mango(d, h, d.guarda_i, d.guarda_d)
    t = ss(h, 150, 235)
    b = 68 * (1 - t) + 50 * t
    return c, a, b


def dist_solapa(d, s, h):
    """>0 dentro del cuero, px hasta su borde."""
    r = np.full(np.shape(s), -99.0)
    for k, pts in enumerate(d.solapa):
        P = np.array(pts, float)
        if P[-1, 0] < P[0, 0]:
            P = P[::-1]
        hb = np.interp(s, P[:, 0], P[:, 1])
        pend = np.interp(s, (P[1:, 0] + P[:-1, 0]) / 2, np.diff(P[:, 1]) / np.diff(P[:, 0]))
        x = (hb - h) / np.hypot(1, pend)
        if k == 0:
            x = np.minimum(x, 99) if len(d.solapa) > 1 else np.where(s > P[-1, 0], 60, x)
            x = np.minimum(x, (s - P[0, 0] + 8))
        else:
            x = np.minimum(x, (P[-1, 0] + 8 - s))
        r = np.maximum(r, x)
    return r


def hacer_guarda(d):
    nu, nv = (900, 420) if T.CALIDAD <= 1 else (450, 210)
    h0 = d.vendas[-1][0] - 34
    fin = d.vendas[-1][0] + 9
    sal = {}

    def f(U, V):
        th = U * 2 * math.pi - math.pi / 2
        ct, st = np.cos(th), np.sin(th)
        hb = tab(ct, d.boca) + 1.6 * T.ruido(np.stack([ct * 3, st * 3, 0 * ct], 1).astype(np.float32), 1.6, 3, 4)
        t = np.clip(V / 0.74, 0, 1)
        lab = np.clip((V - 0.74) / 0.10, 0, 1)      # vuelta del labio
        den = np.clip((V - 0.84) / 0.16, 0, 1)      # por dentro, hasta cerrar contra la hoja
        h = h0 + (hb - h0) * t
        c, a, b = superficie_guarda(d, th, h)
        s0 = c + a * ct
        falta = hb - h                               # px hasta la boca
        sol = dist_solapa(d, s0, h)
        p3 = np.stack([s0, h, b * st], 1).astype(np.float32) * 0.01
        cos = ss(np.abs(s0), d.costado - 8, d.costado + 8)
        r = 5.0 * np.maximum(ss(sol, -1, 3), cos) + 1.8 * ss(sol, 0, 3) * (1 - ss(sol, 8, 13)) * (1 - cos)
        lb = d.labio + (1 - d.labio) * np.maximum(ss(sol, -4, 4), cos)
        r += lb * (1 - 0.6 * cos * (d.costado < 500)) * (3.2 * (1 - ss(falta, 14, 19)) - 2.0 * np.exp(-((falta - 19.5) / 2.5) ** 2))
        r += 1.6 * T.ruido(p3, 3.0, 3, 2) - 0.5 * T.surcos(p3, 3.4, 6) - 15 * (1 - ss(h - fin - d.vendas[-1][1] * ct, -14, 2))
        R = 6.0
        r = r - R * (1 - np.sqrt(np.clip(1 - (np.clip(R - falta, 0, R) / R) ** 2, 0, 1)))
        r = r - (R + 7) * lab
        k = np.where(V <= 0, 0, 1 - den)
        c = c * (1 - den)
        h = h * (1 - den) + 185 * den + np.sin(lab * math.pi) * 1.5
        sal.update(lb=lb, cos=cos, ct=ct, sol=sol, falta=np.where(V > 0.8, 30, falta), dentro=ss(V, 0.77, 0.84), s=s0, p=p3)
        return loc(d, c + (a + r) * ct * k, h, np.sign(st) * np.maximum((b + r) * np.abs(st), 0) * k)

    ob = T.superficie("Guarda_" + d.n, f, nu, nv, cerrada_u=True)
    cerrada(ob)
    p = sal["p"]
    n1, n2, n3 = T.ruido(p, 2.5, 4, 3), T.ruido(p, 7, 3, 4), T.ruido(p, 16, 2, 5)
    hierro = mix("#4a3a34", "#7a665b", ss(n1 + 0.4 * n2, -0.4, 0.5))
    cuero = mix("#4b3222", "#7b5a3c", ss(n1 + 0.4 * n2, -0.4, 0.5))
    sol, falta = sal["sol"], sal["falta"]
    lado = sal["cos"]
    c = mix(hierro, cuero, np.maximum(ss(sol, -1, 1), lado))
    sol = np.where(lado > 0.3, 40, sol)
    c = c * (1 + 0.14 * n2 + 0.12 * n3)[:, None]
    ribete = np.maximum(ss(sol, 0, 1.5) * (1 - ss(sol, 8, 10)), sal["lb"] * (1 - ss(falta, 14, 18)))
    c = mix(c, mix("#66453a", "#6e5030", ss(sol, -1, 1)), 0.6 * ribete)
    hueco = np.maximum(np.exp(-((sol - 11) / 2.0) ** 2), sal["lb"] * np.exp(-((falta - 19) / 2.4) ** 2))
    hueco = np.maximum(hueco, np.exp(-((sol + 2.5) / 2.2) ** 2))
    c = mix(c, "#22140e", 0.75 * hueco)
    canto = np.maximum(np.exp(-((sol - 2.2) / 1.7) ** 2), np.maximum(np.exp(-((falta - 3) / 2.2) ** 2), 0.8 * sal["lb"] * np.exp(-((falta - 15) / 1.3) ** 2)))
    c = mix(c, "#d3b48c", 0.8 * canto * (0.25 + 0.75 * ss(n1 + 0.5 * n2, -0.35, 0.25)))
    c = mix(c, "#b89f88", 0.4 * T.surcos(p, 7.5, 6) ** 3 * ss(n1, -0.1, 0.4))
    c = mix(c, "#130d0a", 0.85 * sal["dentro"])
    if d.costado > 500:  # arista batida del hierro, cerca del canto del lomo
        c = mix(c, "#cbb59f", 0.8 * np.exp(-((sal["ct"] + 0.80 + 0.03 * n1) / 0.014) ** 2) * ss(falta, 20, 30) * (0.3 + 0.7 * ss(n2, -0.3, 0.1)))
    poner_color(ob, c)
    T.poner(ob, T.material("daga_%s_guarda" % d.n, "liso", "#5a4334", atributo="Col", rugosidad=0.5, relieve=1.0))
    return ob


PERFIL_POMO = [(0, 50), (46, 46), (54, 38), (59, 31), (68, 25), (78, 18), (83, 13), (84.5, 6), (85, -4), (84, -14), (81, -20), (74, -29), (62, -40),
               (46, -50), (28, -57), (12, -60), (0, -60.5)]


def hacer_pomo(d):
    nu, nv = 480, 260
    P = T.catmull(np.array([(a, b, 0) for a, b in PERFIL_POMO], float), 5)[0][:, :2]
    P[:, 0] = np.maximum(P[:, 0], 0)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    g = math.radians(d.pomo_giro)
    sal = {}

    def f(U, V):
        th = U * 2 * math.pi
        L = V * s[-1]
        r, h = np.interp(L, s, P[:, 0]), np.interp(L, s, P[:, 1])
        # facetas a golpe de lima en el canto, y canto que sube en las dos caras como en el dibujo
        fac = np.cos((np.mod(th, 2 * math.pi / 14) - math.pi / 14))
        canto = ss(h, -32, -18) * (1 - ss(h, 12, 26))
        r = r * (1 - canto * 0.55 * (1 - fac) / (1 - math.cos(math.pi / 14)) * (1 - math.cos(math.pi / 14)))
        q = np.stack([np.cos(th) * r, np.sin(th) * r, h], 1).astype(np.float32) * 0.01
        n = T.ruido(q, 3.0, 3, d.semilla)
        r = r + (1.5 * n - 0.5 * T.surcos(q, 4, 8)) * ss(r, 0, 25)
        sube = -9 * np.sin(th) ** 2 * ss(r, 40, 78)
        sal.update(q=q, h=h, r=r, n=n)
        a, b = r * np.cos(th), h + sube
        return loc(d, d.pomo[0] + a * math.cos(g) - b * math.sin(g), d.pomo[1] + a * math.sin(g) + b * math.cos(g), r * np.sin(th))
    ob = T.superficie("Pomo_" + d.n, f, nu, nv, cerrada_u=True)
    cerrada(ob)
    q, h, r = sal["q"], sal["h"], sal["r"]
    n1, n2, n3 = T.ruido(q, 2.6, 4, 3), T.ruido(q, 8, 3, 4), T.ruido(q, 18, 2, 5)
    c = mix("#3c2c22", "#5c4738", ss(n1 + 0.4 * n2, -0.4, 0.5))
    banda = ss(h, -20, -16) * (1 - ss(h, 10, 15))
    c = mix(c, mix("#5a3d2e", "#7f5f49", ss(n2, -0.4, 0.4)), 0.7 * banda)
    c = mix(c, "#2f2015", 0.75 * ss(h, 13, 28))
    c = c * (1 + 0.16 * n2 + 0.14 * n3)[:, None]
    canto = np.maximum(np.exp(-((h + 20) / 2.0) ** 2), 0.8 * np.exp(-((h - 13) / 2.0) ** 2))
    c = mix(c, "#dcc29c", 0.75 * canto * (0.35 + 0.65 * ss(n1 + 0.4 * n2, -0.4, 0.2)))
    c = mix(c, "#c3a98a", 0.3 * T.surcos(q, 4, 8) ** 3 * ss(n1, -0.1, 0.4))
    poner_color(ob, c)
    T.poner(ob, T.material("daga_%s_pomo" % d.n, "liso", "#6b4b38", atributo="Col", rugosidad=0.6, relieve=1.0))
    return ob


def tira(d, nombre, pts, ancho, grueso, arriba, semilla, onda=3.0, picos=0.25, nv=260, nu=56, tono=0.0, raiz=0.012):
    """Tira de tela (px, sistema s,h,w): sección plana con pliegues, borde irregular y final en punta."""
    ancho = np.atleast_1d(ancho)
    P, W = T.catmull(np.array(pts, float), 14, ancho)
    l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    x = np.linspace(0, l[-1], nv)
    P = np.stack([np.interp(x, l, P[:, k]) for k in range(3)], 1)
    W = np.interp(x, l, W)
    _, up, lat = T._marcos(P, arriba)
    rnd = np.random.RandomState(semilla)
    ph = rnd.uniform(0, 6.28, 4)
    sal = {}

    def f(U, V):
        i = np.round(V * (nv - 1)).astype(int)
        th = U * 2 * math.pi
        a, b = np.cos(th), np.sin(th)
        lado = np.sign(a)
        jag = T.ruido(np.stack([x[i] * 0.045, lado * 3, 0 * a + semilla], 1).astype(np.float32), 1.0, 3, semilla % 40)
        fin = np.clip((1 - V) / 0.10, 0, 1) ** 0.7 * np.clip(V / raiz, 0, 1) ** 0.5
        w = W[i] * (1 + picos * jag) * np.maximum(fin, 0.02)
        n = T.ruido(np.stack([a * 1.5 + semilla, x[i] * 0.012, 0 * a], 1).astype(np.float32), 1.0, 2, semilla % 50)
        hilo = T.ruido(np.stack([a * 7 + semilla, x[i] * 0.02, 0 * a], 1).astype(np.float32), 1.0, 2, 3)
        pl = np.sin(a * 3.3 + ph[0] + x[i] * 0.011) * 0.6 + n * 1.3
        esc = np.minimum(w / np.maximum(W.max(), 1), 1)
        y = b * np.abs(b) ** 0.0 * grueso * (0.35 + 0.65 * np.sqrt(np.clip(1 - a * a, 0, 1))) * np.maximum(fin, 0.1) + (pl * onda + 0.8 * hilo) * esc
        sal["luz"] = np.clip(0.55 + 0.38 * pl * np.sign(b) + 0.2 * hilo, 0, 1)
        Q = P[i] + lat[i] * (w * a)[:, None] + up[i] * y[:, None]
        Q = np.where(((V < 0.001) | (V > 0.999))[:, None], P[i], Q)
        return loc(d, Q[:, 0], Q[:, 1], Q[:, 2])
    ob = cerrada(T.superficie(nombre, f, nu, nv, cerrada_u=True))
    co, _ = T._verts(ob)
    poner_color(ob, color_tela(sal["luz"], co, tono + rnd.uniform(-0.14, 0.06)))
    return soldar(ob)


def hacer_cola(d):
    rnd = np.random.RandomState(d.semilla + 7)
    obs = []
    for i, (pts, an) in enumerate(zip(d.cola, d.cola_ancho)):
        Q = np.array([(*sh(d, u, v), w) for u, v, w in pts])
        n = len(Q)
        anchos = np.interp(np.linspace(0, 1, n), [0, 0.15, 0.6, 1], [an * 0.8, an, an, an * 0.55])
        g = rnd.uniform(-0.5, 0.5)
        arriba = (math.sin(g), 0, math.cos(g))
        obs.append(tira(d, "c%d" % i, Q, anchos, 3.6, arriba, 100 + i + d.semilla * 10, onda=3.4, picos=0.3))
        # jirones: la punta se abre en varias lenguas de largo distinto
        fin, ant = Q[-1], Q[-2]
        for j in range(7):
            k = rnd.uniform(0.0, 0.6) if j < 4 else rnd.uniform(-1.3, -0.1)
            ini = ant * (1 - k) + fin * k + np.array((rnd.uniform(-1, 1) * an * 0.55, 0, rnd.uniform(-5, 5)))
            dr = (fin - ant) / np.linalg.norm(fin - ant)
            lar = rnd.uniform(16, 40)
            q = [ini - dr * 16, ini + dr * lar * 0.4 + rnd.uniform(-2, 2, 3), ini + dr * lar + rnd.uniform(-5, 5, 3) * (1, 0.3, 1)]
            obs.append(tira(d, "c%d_%d" % (i, j), q, [an * 0.40, an * 0.34, an * 0.16], 1.6, arriba, 300 + i * 10 + j, onda=1.2, picos=0.7, nv=70, raiz=0.35,
                            nu=24))
    ob = T.juntar("Cola_" + d.n, obs)
    T.poner(ob, T.material("daga_%s_trapo" % d.n, "lino", "#7a3535", atributo="Col", escala=1.7, relieve=0.8))
    return ob


def hacer_tira(d):
    """La punta de la venda que cruza la guarda en diagonal, por las dos caras."""
    obs = []
    for cara in (1, -1):
        Q = []
        for s, h in d.tira:
            c1, a1 = eje_mango(d, np.array([h]), d.mango_i, d.mango_d)
            c2, a2, b2 = superficie_guarda(d, None, np.array([float(h)]))
            w1 = (fondo_mango(a1) + 5) * np.sqrt(np.clip(1 - ((s - c1) / (a1 + 5)) ** 2, 0.02, 1))
            w2 = (b2 + 9) * np.sqrt(np.clip(1 - ((s - c2) / (a2 + 9)) ** 2, 0.02, 1))
            fin = d.vendas[-1][0] + 10
            Q.append((s, h, cara * float(max(w1[0] if h < fin else 0, w2[0]))))
        obs.append(tira(d, "t", Q, [9, 11, 11, 10, 6], 3.0, (0, 0, cara), 40 + cara, onda=1.0, picos=0.12, tono=0.28))
    ob = T.juntar("Tira_" + d.n, obs)
    T.poner(ob, bpy.data.materials.get("daga_%s_tela" % d.n) or T.material("daga_%s_tela" % d.n, "lino", "#7a3535", atributo="Col", escala=1.7,
                                                                       relieve=0.55))
    return ob


PIEZAS = {"hoja": hacer_hoja, "empunadura": hacer_empunadura, "tira": hacer_tira, "guarda": hacer_guarda, "pomo": hacer_pomo,
          "cola": hacer_cola}


# ------------------------------------------------------------------ comparar con la lámina
ZONAS = {"curva": dict(hierro=(110, 720, 180, 860), arriba=(240, 520, 400, 560), lomo=(100, 680, 112, 740), vendas=(390, 200, 500, 340),
                       base=(290, 370, 470, 430), pomo=(410, 100, 530, 140), guardaI=(210, 450, 300, 490), guardaD=(410, 470, 480, 520),
                       trapo=(505, 480, 530, 620), veneno=(130, 1050, 150, 1140), peli=(200, 880, 230, 920), gota=(120, 1270, 150, 1300)),
         "recta": dict(hierro=(730, 680, 820, 760), arriba=(700, 480, 840, 520), vendas=(720, 150, 830, 320), base=(700, 340, 860, 390),
                       pomo=(705, 60, 845, 90), guardaI=(680, 430, 730, 460), hierroG=(740, 430, 800, 460), trapo=(885, 460, 905, 580),
                       veneno=(755, 1000, 795, 1100), degradado=(730, 880, 815, 940), gota=(765, 1260, 785, 1290))}


def girar(d, obs, si=True):
    """Pone la daga como en el dibujo (cámara de frente) o la devuelve a su sitio."""
    M = Matrix(((-d.co, -d.se, 0, 0), (0, 0, -1, 0), (d.se, -d.co, 0, 0), (0, 0, 0, 1))) if si else Matrix.Identity(4)
    for o in obs:
        o.matrix_world = M
    bpy.context.view_layer.update()


def comparar(d, obs, rapido, caja=None, salida=None, escala=1.0):
    girar(d, obs)
    u0, v0, u1, v1 = caja or d.caja
    w, h = int((u1 - u0) * escala), int((v1 - v0) * escala)
    pos = (((u0 + u1) / 2 - d.centro[0]) * d.S, -3, -((v0 + v1) / 2 - d.centro[1]) * d.S)
    rgba = T._render(pos, 0, 0, w, h, ortho=(u1 - u0) * d.S, muestras=12 if rapido else 48)
    girar(d, obs, False)
    ref = T.cargar(REF)[v0:v1, u0:u1, :3]
    fondo = np.median(T.cargar(REF)[:15, :15, :3].reshape(-1, 3), 0)
    ref = T.escalar(ref, w, h)
    ml = np.abs(ref - fondo).max(2) > 0.1
    mm = rgba[:, :, 3] > 0.5
    iou = (ml & mm).sum() / (ml | mm).sum()
    mod = rgba[:, :, :3] * rgba[:, :, 3:4] + fondo * (1 - rgba[:, :, 3:4])
    den = ml.copy()
    for k in (1, 2):
        den &= np.roll(ml, k, 0) & np.roll(ml, -k, 0) & np.roll(ml, k, 1) & np.roll(ml, -k, 1)
    sup = mod.copy()
    sup[ml & ~den] = (1, 0.05, 0.05)
    sep = np.full((h, 6, 3), 0.25, np.float32)
    ruta = T._ruta(salida or "daga_" + d.n)
    T.guardar(ruta, np.concatenate([ref, sep, mod, sep, sup] if caja is None else [ref, sep, mod], 1).astype(np.float32))
    if caja is None:
        for n, (a, b, c, e) in ZONAS[d.n].items():
            k = [np.median(im[b - v0:e - v0, a - u0:c - u0].reshape(-1, 3), 0) for im in (ref, mod)]
            print("  ZONA %-8s lamina %s  modelo %s" % (n, T.rgb_hex(k[0]), T.rgb_hex(k[1])))
    print("IOU %s %.3f -> %s" % (d.n, iou, ruta), flush=True)


def vistas(d, obs, rapido):
    """De pie, con la hoja hacia abajo como en el dibujo: caras, canto y tres cuartos."""
    girar(d, obs)
    m = 12 if rapido else 40
    v0, v1 = d.techo[1], max(v for g in d.goteras for _, v, _ in g)
    obj = ((sum((d.caja[0], d.caja[2])) / 2 - d.centro[0]) * d.S * 0.6, 0, -((v0 + v1) / 2 - d.centro[1]) * d.S)
    T.hoja("daga_%s_vistas" % d.n, obj, 0.33, vistas=((0, 0), (45, 10), (90, 0), (180, 0), (-50, 35)), w=520, h=895, muestras=m)
    girar(d, obs, False)


def principal():
    arg = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["curva"]
    rapido = "rapido" in arg
    T.CALIDAD = 2.0 if rapido else 1.0
    d = preparar(_recta() if "recta" in arg else _curva())
    pedidas = [p for p in PIEZAS if p in arg] or ([] if "nada" in arg else list(PIEZAS))
    os.makedirs(TMP, exist_ok=True)
    t0 = time.time()
    T.nueva()
    nombre = "daga_" + d.n
    T.coleccion(nombre)
    for pz, fn in PIEZAS.items():
        ruta = os.path.join(TMP, "%s_%s.blend" % (d.n, pz))
        if pz in pedidas or not os.path.exists(ruta):
            with T.cronometro(pz):
                r = fn(d)
            r = r if isinstance(r, list) else [r]
            for o in r:
                if pz in ("empunadura", "guarda", "pomo"):
                    soldar(o)
                o["zona"] = nombre
                print("  %s: %d caras, revisar %s" % (o.name, len(o.data.polygons), T.revisar(o, False)), flush=True)
            bpy.data.libraries.write(ruta, set(r), compress=True)
        else:
            with bpy.data.libraries.load(ruta, link=False) as (de, a):
                a.objects = list(de.objects)
            for o in a.objects:
                bpy.data.collections[nombre].objects.link(o)
    obs = list(bpy.data.collections[nombre].objects)
    T.guardar_parte(nombre)
    todo = np.concatenate([T._verts(o)[0] for o in obs if not o.name.startswith("Veneno")])
    print("MEDIDAS", nombre, "S=%.6f" % d.S, todo.min(0).round(4), todo.max(0).round(4), "largo %.4f" % (todo[:, 1].max() - todo[:, 1].min()))
    print("CONSTRUCCION %s: %.1f s" % (nombre, time.time() - t0), flush=True)
    comparar(d, obs, rapido)
    if "detalle" in arg:
        u0, v0, u1, v1 = d.caja
        comparar(d, obs, rapido, (u0 + 10, v0, u1, v0 + 560), "daga_%s_mango" % d.n, 1.7)
        comparar(d, obs, rapido, (u0 + 10, v0 + 480, u1 - 20, v1), "daga_%s_filo" % d.n, 1.4)
    if "vistas" in arg:
        vistas(d, obs, rapido)


if __name__ == "__main__":
    principal()
