# Medidas de la tapadera del sumiciu, calcadas de la lámina (docs/conceptos/tapadera) y del contrato con el juego.
# Todo en coordenadas de Godot (X a la derecha, Y arriba, +Z la cara), unidades del juego. modelo.py las pasa a Blender al final.
import math

RX, RY = 0.265, 0.285          # semiejes del disco: casi redondo; el mayor es el radio del contrato (0,285)

# Calco del panel 02 (recorte 530,125,620x610 de la lámina ampliado x2): centro y semiejes del disco en esos píxeles.
C02, S02 = (672.0, 601.0), (532.0, 596.0)


def p2(u, v):
    """Punto del panel 02 (píxeles del recorte x2) -> (x, y) del modelo."""
    return ((u - C02[0]) / S02[0] * RX, -(v - C02[1]) / S02[1] * RY)


# Panel 03 (recorte 1160,125,610x610 ampliado x2), visto por detrás: la derecha del dibujo es -X.
K3 = 0.285 / 581.0
EJE_Z = -0.073                 # eje del antebrazo (paralelo a X) y del mango
BRAZO_X, BRAZO_R = 0.065, 0.050
MANGO_X, MANGO_R, MANGO_L = -0.12, 0.020, 0.282


def pc(u, v):
    """Zona de la correa: el u=390 del dibujo cae en la x del contrato (+0,065)."""
    return (BRAZO_X + (390.0 - u) * K3, (619.0 - v) * K3)


def pm(u, v):
    """Zona del mango: el u=868 del dibujo cae en x=-0,12."""
    return (MANGO_X + (868.0 - u) * K3, (619.0 - v) * K3)


def pi(u, v):
    """Resto del interior (la chapa doblada), a escala del disco."""
    return (-(u - 572.0) / 557.0 * RX, -(v - 619.0) / 581.0 * RY)


# Perfil del disco: (radio normalizado, z). Cara de fuera del centro al canto, y la de dentro del canto al centro.
# Cara de fuera: cúpula, escalón en sombra (hasta 0,847), arista viva del labio (0,849) y banda ancha y redonda del reborde.
LABIO = 0.848                   # radio del labio interior por fuera
# 28/12: relieve de verdad (Pablo: «me da la impresión de que es textura pintada»): cúpula alta con hombro, canal hondo y rulo alto.
PERFIL_F = [(0.0, 0.085), (0.2, 0.0822), (0.35, 0.0765), (0.48, 0.0690), (0.58, 0.0605), (0.66, 0.0510), (0.71, 0.0430), (0.745, 0.0320),
            (0.775, 0.0165), (0.793, 0.0090), (0.812, 0.0108), (0.835, 0.022), (0.854, 0.034), (0.868, 0.040), (0.890, 0.0445), (0.915, 0.046),
            (0.945, 0.0415), (0.975, 0.029), (0.987, 0.019), (0.995, 0.0075), (1.0, -0.006)]
# Cara de dentro: banda del reborde ancha y plana (hasta el labio en 0,862) y el fondo.
LABIO_D = 0.862
PERFIL_D = [(1.0, -0.006), (0.995, -0.0145), (0.983, -0.0188), (0.970, -0.020), (0.920, -0.020), (0.882, -0.020), (0.870, -0.0188), (0.8625, -0.0055),
            (0.845, -0.0025), (0.75, 0.0115), (0.70, 0.019), (0.55, 0.0300), (0.4, 0.0370), (0.2, 0.0420), (0.0, 0.0435)]

def interp(tabla, r):
    t = sorted(tabla)
    if r <= t[0][0]:
        return t[0][1]
    for (a, za), (b, zb) in zip(t, t[1:]):
        if r <= b:
            return za + (zb - za) * (r - a) / max(b - a, 1e-9)
    return t[-1][1]


def rho(x, y):
    return math.hypot(x / RX, y / RY)


def z_fuera(x, y):
    return interp(PERFIL_F, min(rho(x, y), 1.0))


def z_dentro(x, y):
    return interp(PERFIL_D[1:], min(rho(x, y), 1.0))


# Los mordiscos son ABOLLADURAS del rulo: la misma chapa se hunde y se pliega en facetas, sin que falte material.
# (ángulo en grados, cuánto se corre el rulo: negativo hacia dentro y positivo hacia fuera, cuánto se hunde la cresta en z)
MORDISCOS = [
    [(82, 0.0, 0.0), (74, 0.032, 0.0095), (66, 0.026, 0.0075), (61, -0.038, 0.0), (56, -0.026, 0.002), (50, 0.0, 0.0)],                  # arriba a la derecha
    [(21, 0.0, 0.0), (13, -0.032, 0.0), (8, -0.024, 0.002), (3, 0.040, 0.0090), (-3, 0.022, 0.0050), (-10, 0.0, 0.0)],                    # canto derecho
    [(196, 0.0, 0.0), (209, 0.042, 0.0085), (217, 0.034, 0.0070), (223, -0.026, 0.0), (228, -0.020, 0.0), (234, 0.052, 0.0100),
     (239, 0.036, 0.0070), (244, -0.012, 0.0), (250, 0.0, 0.0)],                                                                          # abajo a la izquierda
]
# La silueta exterior es un óvalo limpio; solo una muesca corta en el canto derecho: (ángulo, anchura, cuánto entra).
MUESCAS = [(2.0, 3.0, 0.016)]

# Las dos abolladuras hundidas de la izquierda (píxeles del panel 02), radio y hondo.
ABOLLADURAS = [(p2(268, 772), 0.028, 0.022), (p2(372, 978), 0.026, 0.020), (p2(866, 92), 0.022, 0.012)]

CERCO_R = 0.187                # el cerco fino
# Remaches de hierro sueltos junto al cerco.
REMACHES = [p2(410, 322), p2(945, 318), p2(438, 848), p2(953, 771)]
# Hollín (abajo a la derecha): contorno en píxeles del panel 02.
HOLLIN = [p2(u, v) for u, v in [(618, 1112), (600, 1010), (645, 975), (632, 915), (690, 878), (708, 815), (752, 790), (772, 735), (805, 752), (822, 800),
                                (868, 802), (905, 755), (952, 738), (975, 690), (1022, 668), (1048, 602), (1092, 590), (1105, 640), (1145, 640),
                                (1120, 730), (1050, 800), (940, 880), (860, 1000), (780, 1100), (690, 1135)]]
BRILLOS_CANTO = [(p2(1140, 525), 0.022, 0.8), (p2(215, 700), 0.020, 0.55), (p2(890, 135), 0.026, 0.7), (p2(330, 1020), 0.030, 0.6), (p2(640, 42), 0.040, 0.5)]
# El nudo y las dos colas del trapo (contornos del panel 02): la de delante corta y ancha, la de detrás larga; el bajo en picos.
KNOT_XY = p2(287, 170)
COLA_CORTA = [(232, 190), (165, 250), (112, 322), (99, 347), (110, 350), (66, 398), (14, 466), (60, 446), (66, 478), (98, 438), (106, 447), (130, 424),
              (133, 486), (160, 420), (172, 412), (188, 434), (206, 396), (210, 468), (234, 524), (241, 450), (252, 458), (261, 482), (276, 428),
              (297, 402), (300, 340), (322, 260), (322, 215)]
COLA_LARGA = [(215, 215), (140, 300), (92, 390), (54, 505), (35, 600), (48, 618), (30, 628), (12, 700), (50, 670), (40, 764), (55, 748), (64, 770),
              (48, 866), (73, 838), (76, 884), (86, 996), (102, 912), (116, 938), (127, 918), (122, 828), (150, 718), (141, 694), (170, 565),
              (205, 500), (240, 390), (290, 250)]
# La arpillera (esquinas en píxeles del panel 03: arriba-izquierda y abajo-derecha del dibujo)
ARPILLERA = (228, 398, 542, 930)
# La chapa de hierro (contorno del panel 02) y sus remaches.
CHAPA = [p2(u, v) for u, v in [(752, 1066), (792, 1022), (822, 975), (840, 925), (848, 884), (878, 862), (902, 848), (952, 842), (1000, 818), (1040, 785),
                               (1062, 745), (1088, 720), (1122, 718), (1158, 742), (1194, 764), (1180, 815), (1162, 872), (1135, 935), (1102, 978),
                               (1076, 978), (1092, 1000), (1070, 1008), (1046, 996), (1012, 1048), (960, 1100), (892, 1142), (830, 1170), (790, 1182),
                               (772, 1125)]]
CHAPA_REMACHES = [p2(1114, 791), p2(910, 908), p2(829, 1077)]
# Por dentro, la misma chapa doblada (panel 03).
CHAPA_D = [pi(u, v) for u, v in [(36, 798), (70, 778), (108, 768), (128, 795), (150, 855), (195, 915), (262, 978), (325, 1012), (346, 1038), (332, 1072),
                                 (305, 1134), (255, 1122), (180, 1070), (110, 990), (60, 900)]]
CHAPA_D_REMACHES = [pi(99, 840), pi(272, 1038)]

# El asa: pletina plana de ancho constante. Eje en (x, y) del panel 02 y cuánto se separa del disco: sube casi recta desde cada pie,
# dobla y corre casi horizontal por arriba.
ASA = [(p2(503, 594), -0.0046), (p2(546, 580), -0.0042), (p2(583, 520), 0.034), (p2(624, 499), 0.043), (p2(694, 492), 0.045), (p2(764, 493), 0.043),
       (p2(806, 509), 0.034), (p2(842, 562), -0.0042), (p2(886, 572), -0.0046)]
ASA_PIES = [p2(503, 594), p2(886, 571)]
ASA_ANCHO = 0.040
