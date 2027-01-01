# -*- coding: utf-8 -*-
"""Bulto en gris del guerrero de la tapadera: proporciones de la lámina y fronteras entre partes. Las partes importan de aquí
F() y las formas (cabeza, torso, brazo, pierna...) para que casen; el detalle va en cada parte.
  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\guerrero_tapadera\\bulto.py -Argumentos "r1"
"""
import math
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
_COMUN = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun")
sys.path.insert(0, os.environ.get("TALLER_COMUN") or _COMUN)
import taller as T  # noqa: E402

S = 414.0                       # px de la lámina por unidad (alto total 1,70 = el del guerrero de siempre)
EX, EY = 921.0, 787.0           # px del origen (entre los pies) en la vista de frente
_E = math.radians(5.0)          # la cámara de la lámina mira 5 grados desde arriba


def F(px, py, y=0.0):
    """Píxel de la vista de FRENTE y su profundidad y (-Y = hacia delante) -> punto 3D. Un lado (px > 921 = +X = su izquierda)."""
    return np.array([(px - EX) / S, y, ((EY - py) / S - y * math.sin(_E)) / math.cos(_E)], np.float32)


def u(px):
    return px / S


# Articulaciones del lado izquierdo (+X); el derecho es su reflejo. (px, py, y)
ART = {
    "cadera": F(921, 545, 0.0), "cintura": F(921, 463, 0.0), "cuello": F(921, 306, 0.0), "cabeza": F(921, 284, 0.0),
    "hombro": F(1028, 344, 0.01), "codo": F(1078, 408, 0.012), "muneca": F(1116, 470, -0.02), "dedos": F(1147, 536, -0.05),
    "muslo": F(984, 560, 0.0), "rodilla": F(1005, 650, -0.005), "tobillo": F(1010, 742, 0.02), "punta": F(1042, 780, -0.20),
}


def cabeza(p):
    q = T.espejo(p)
    craneo = T.elipsoide(q, F(921, 190, 0.01), (u(98), 0.235, u(88)))
    cara = T.caja(q, F(921, 238, -0.035), (u(83), 0.165, u(56)), r=u(50))
    return T.union_s(craneo, cara, 0.07)


def oreja(p):
    q = T.espejo(p)
    a = [F(1000, 222, 0.03), F(1050, 210, 0.04), F(1100, 186, 0.06), F(1158, 154, 0.09)]
    return T.tubo_curva(q, a, [u(38), u(37), u(22), u(7)], aplastado=0.42, arriba=(0.0, -1.0, 0.0))


def pelo(p):
    return T.elipsoide(p, F(921, 122, 0.0), (u(74), 0.17, u(33)))


def cuello(p):
    return T.capsula(p, F(921, 330, 0.01), F(921, 280, 0.0), u(38), u(37))


def torso(p):
    q = T.espejo(p)
    pecho = T.caja(q, F(921, 372, 0.0), (u(97), 0.165, u(73)), r=0.085)
    panza = T.elipsoide(q, F(921, 425, -0.012), (u(98), 0.19, u(55)))
    cintura = T.elipsoide(q, F(921, 400, 0.0), (u(90), 0.175, u(80)))      # el costado se mete en la sisa y vuelve a salir en la panza
    return T.union_s(T.inter_s(pecho, T.union_s(cintura, T.caja(q, F(921, 325, 0.0), (u(100), 0.17, u(32)), r=0.05), 0.06), 0.02), panza, 0.04)


def faldon(p):
    q = T.espejo(p)
    z0, z1 = F(0, 462)[2], F(0, 535)[2]
    t = np.clip((z0 - q[:, 2]) / (z0 - z1), 0.0, 1.0)
    rx, ry = u(92) + t * u(34), 0.165 + t * 0.055
    r = np.sqrt((q[:, 0] / rx) ** 2 + (q[:, 1] / ry) ** 2)
    d = (r - 1.0) * np.minimum(rx, ry) * 0.9
    return np.maximum(d, np.maximum(q[:, 2] - z0, z1 - q[:, 2]))


def pantalon(p):
    q = T.espejo(p)
    cad = T.elipsoide(q, F(921, 520, 0.0), (u(112), 0.19, u(56)))
    pierna = T.capsula(q, F(976, 545, 0.0), F(1001, 604, 0.0), u(58), u(66))
    d = T.union_s(cad, pierna, 0.03)
    return np.maximum(d, F(0, 632)[2] - q[:, 2])


def brazo(p):
    q = T.espejo(p)
    A = ART
    alto = T.capsula(q, A["hombro"], A["codo"], u(34), u(31))
    ante = T.tubo_curva(q, [A["codo"], F(1096, 438, 0.0), A["muneca"]], [u(38), u(40), u(32)])
    return T.union_s(alto, ante, 0.02)


def mano(p):
    q = T.espejo(p) + np.array([u(8), 0.0, 0.0], np.float32)      # dibujada en px de frente; 8 px hacia dentro = la media con la espalda
    palma = T.elipsoide(q, F(1138, 487, -0.035), (u(35), 0.062, u(27)))
    d = palma
    for a, b, c in (((1140, 500), (1150, 520), (1149, 534)), ((1154, 498), (1166, 518), (1167, 532)), ((1164, 494), (1176, 510), (1177, 524))):
        d = T.union_s(d, T.tubo_curva(q, [F(*a, -0.04), F(*b, -0.055), F(*c, -0.05)], [u(12), u(11), u(9.5)]), 0.012)
    return T.union_s(d, T.tubo_curva(q, [F(1112, 487, -0.05), F(1097, 503, -0.085), F(1098, 520, -0.10)], [u(14), u(12), u(10)]), 0.015)


def pierna(p):
    q = T.espejo(p)
    return T.tubo_curva(q, [F(1000, 600, 0.0), F(1006, 645, 0.0), F(1007, 682, 0.01), F(1011, 712, 0.015), F(1011, 757, 0.02)],
                        [u(46), u(46), u(51), u(43), u(43)])


def pie(p):
    q = T.espejo(p)
    talon = T.elipsoide(q, F(1010, 762, 0.03), (u(43), 0.115, u(28)))
    d = T.union_s(talon, T.capsula(q, F(1016, 752, 0.0), F(1034, 768, -0.13), u(32), u(27)), 0.03)
    for x, y, r in ((1016, -0.205, 20), (1048, -0.205, 14.5), (1068, -0.185, 12.5), (1083, -0.160, 11)):
        c = F(x, 0, y)
        c[2] = r / S * 0.98
        d = T.union_s(d, T.esfera(q, c, r / S), 0.014)
    return np.maximum(d, -q[:, 2])


PIEZAS = {
    "cabeza": (cabeza, "piel", (-0.3, -0.3, 1.1), (0.3, 0.3, 1.75)), "oreja": (oreja, "piel", (-0.65, -0.2, 1.1), (0.65, 0.25, 1.65)),
    "pelo": (pelo, "pelo", (-0.3, -0.3, 1.4), (0.3, 0.3, 1.75)), "cuello": (cuello, "piel", (-0.2, -0.2, 1.0), (0.2, 0.2, 1.35)),
    "torso": (torso, "chaleco", (-0.35, -0.3, 0.6), (0.35, 0.3, 1.25)), "faldon": (faldon, "chaleco", (-0.4, -0.35, 0.5), (0.4, 0.35, 0.85)),
    "pantalon": (pantalon, "pantalon", (-0.45, -0.3, 0.3), (0.45, 0.3, 0.8)), "brazo": (brazo, "piel_brazo", (-0.7, -0.2, 0.6), (0.7, 0.2, 1.25)),
    "mano": (mano, "piel_brazo", (-0.75, -0.25, 0.5), (0.75, 0.15, 0.85)), "pierna": (pierna, "venda", (-0.4, -0.2, -0.1), (0.4, 0.2, 0.65)),
    "pie": (pie, "piel", (-0.55, -0.35, -0.03), (0.55, 0.25, 0.2)),
}

if __name__ == "__main__":
    sal = (sys.argv[sys.argv.index("--") + 1:] or ["r1"])[0] if "--" in sys.argv else "r1"
    T.abrir("guerrero_tapadera")
    T.nueva()
    T.coleccion("bulto")
    mat = T.material()
    for n, (f, col, a, b) in PIEZAS.items():
        ob = T.malla_sdf(n, f, a, b, voxel=0.009)
        T.pintar(ob, col)
        T.poner(ob, mat)
    T.guardar_parte("bulto")
    for v in ("frente", "espalda"):
        print("IOU", v, T.comparar(v, "bulto_%s_%s" % (sal, v)))
    T.hoja("bulto_%s_libre" % sal)