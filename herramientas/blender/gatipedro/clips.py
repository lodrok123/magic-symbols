"""27/12/2026 · Gatipedro, parte B: los 13 clips nuevos. Lee output/gatipedro/gatipedro_modelo.blend y escribe gatipedro_clips.blend.

LAS POSES SON DATOS y están al principio: cada una parte de la neutra (rig.NEUTRA) y dice solo lo que cambia.
  ternas = (arriba, delante, lado a su izquierda), en unidades del modelo (el gato mide 3,84 de alto)
  *_r    = (cabeceo morro abajo, guiñada a su izquierda, ladeo a su derecha), en grados
  orejas = (atrás izq, abre izq, atrás der, abre der)       cola = (base, rizo por tramo, giro base, giro por tramo); base + = hacia delante
  patas  = (arriba, delante, abre, cabeceo de la planta, ladeo[, guiñada]) respecto a su apoyo de reposo
  lengua = puntos por los que pasa desde el labio:  b(delante, arriba, lado) junto al labio · h(…) igual pero girando con la cabeza ·
           s(delante, lado, alto) sobre el suelo · a(delante, arriba, lado) fijo en el espacio del gato
Fotogramas como en Eventos_30fps.csv: desde 1 e inclusivos. Cada pose de la lámina se alcanza al principio de su tramo y se asienta dentro.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *   # noqa: F401,F403
from rig import Rig, NEUTRA, PATAS, rot


# ───────────────────────────── lengua ─────────────────────────────
def b(delante, arriba, lado=0.0):
    return ("b", delante, arriba, lado)


def h(delante, arriba, lado=0.0):
    return ("h", delante, arriba, lado)


def s(delante, lado=0.0, alto=0.0):
    return ("s", delante, lado, alto)


def a(delante, arriba, lado=0.0):
    return ("a", delante, arriba, lado)


def lengua(pts, grosor=1.0, punta=1.0, plano=0.0, base=0.85):
    return dict(pts=pts, grosor=grosor, punta=punta, plano=plano, base=base)


def rec(delante, alto):
    return ("rec", delante, alto)


def plomo(grosor=1.15, punta=2.3, delante=0.0):
    """La lengua a plomo bajo la barbilla, con la punta aplastada en el suelo."""
    return lengua([("plomo", delante)], grosor, punta, 1.0)


def columna(t, grosor=1.15, punta=2.3):
    """La lengua de pie hasta el suelo, con la punta aplastada en `t` (delante)."""
    return lengua([("col", t)], grosor, punta, 1.0)


def P(base=None, **cambios):
    r = dict(NEUTRA if base is None else base)
    r.setdefault("lengua", None)
    for k, v in cambios.items():
        if k not in r and k != "lengua":
            raise KeyError(k)
        r[k] = v
    return r


# ───────────────────────────── 00 · marcha con cinco apoyos (ciclo de 33) ─────────────────────────────
M_PERIODO = 33
M_PASO = 2.00                  # unidades del modelo que avanza el cuerpo en cada ciclo
M_LENGUA_T = 3.70              # dónde se planta la punta (delante, en el mundo, medido desde el gato al empezar el ciclo)
M_PLANTADA = (6, 22)           # fotogramas (desde 0) con la punta quieta en el suelo
M_AVANCE = [(0, 0.0), (6, 0.08), (11, 0.25), (17, 0.54), (22, 0.76), (28, 0.91), (33, 1.0)]   # parte del paso recorrida
M_MANOS = [(0, 0, 0), (6, 0, 0), (10, 1.30, 0.66), (13, 1.25, 0.90), (16, 0.95, 1.04), (20, 0.0, 1.0), (33, 0.0, 1.0)]   # (f, alto, parte del paso)
M_PIES = [(0, 0, 0), (13, 0, 0), (17, 0.80, 0.55), (21, 0.45, 0.88), (25, 0.0, 1.0), (33, 0.0, 1.0)]
M_CABECEO_MANO = [(0, 0), (6, 0), (8, 30), (10, 12), (14, -18), (18, -8), (20, 0), (33, 0)]
M_CABECEO_PIE = [(0, 0), (13, 0), (16, 40), (22, 0), (33, 0)]
ACECHO = P(cad=(-0.12, -0.05, 0), pec=(-0.34, 0.05, 0), cab=(-0.25, 0.15, 0), cab_r=(12, 0, 0), orejas=(8, 6, 8, 6),
           cola=(6, 5, 0, 0), ojos=0.22, mano_L=(0, 0, 0.12, 0, 0), mano_R=(0, 0, 0.12, 0, 0))
MARCHA = [   # (fotograma desde 0, postura)
    (0, P(ACECHO, cab=(-0.12, 0.22, 0), cab_r=(9, 0, 0), boca=16, lengua=lengua([b(0.30, -0.08), b(0.46, -0.36), b(0.50, -0.58)], 1.05, 1.2))),
    (6, P(ACECHO, pec=(-0.48, 0.14, 0), cab=(-0.32, 0.26, 0), cab_r=(13, 0, 0), boca=20, lomo=0.10, ojos=0.18,
          lengua=lengua([b(0.22, -0.20), s(3.20, LENGUA_X, 0.22), s(M_LENGUA_T, LENGUA_X)], 1.05, 2.2, 1.0))),
    (11, P(ACECHO, cad=(-0.20, -0.10, 0), pec=(0.62, -0.06, 0), pec_r=(-24, 0, 0), cab=(0.22, 0.05, 0), cab_r=(16, 0, 0), boca=30, lomo=0.12,
           cola=(14, 6, 0, 0), ojos=0.28, orejas=(14, 8, 14, 8), lengua=columna(M_LENGUA_T))),
    (17, P(ACECHO, cad=(0.05, 0.05, 0), pec=(0.10, 0.18, 0), pec_r=(-4, 0, 0), cab=(-0.20, 0.10, 0), cab_r=(12, 0, 0), boca=30,
           cola=(-6, 7, 0, 0), orejas=(20, 8, 20, 8), lengua=columna(M_LENGUA_T))),
    (22, P(ACECHO, cad=(0.34, 0.0, 0), cad_r=(10, 0, 0), pec=(-0.52, 0.06, 0), lomo=0.55, erizo=0.35, cab=(-0.25, 0.0, 0), cab_r=(10, 0, 0),
           boca=28, cola=(-14, 8, 0, 0), lengua=columna(M_LENGUA_T, 1.2, 2.2))),
    (27, P(ACECHO, boca=12, ojos=0.3, cab=(-0.30, 0.18, 0), lengua=lengua([b(0.05, -0.22), b(0.07, -0.46)], 1.0, 1.1))),
    (33, None),   # = la primera
]

# ───────────────────────────── 01 · dormido de pie (90; bucle 61-90) ─────────────────────────────
DORM_BASE = P(cola=(8, 7, 0, 0), mano_L=(0, -0.05, 0.05, 0, 0), mano_R=(0, -0.05, 0.05, 0, 0))
D01 = P(DORM_BASE, cab=(0.14, -0.05, 0), cab_r=(-6, 0, 0), ojos=0.52, orejas=(6, 8, 6, 8))
D02 = P(DORM_BASE, pec=(-0.20, -0.05, 0), cab=(-0.34, 0.05, 0), cab_r=(24, 0, 5), ojos=1.0, orejas=(16, 16, 16, 16), cola=(2, 6, 0, 0))
D03 = P(DORM_BASE, pec=(-0.36, 0.0, 0), cab=(-0.60, 0.12, 0), cab_r=(27, 0, 7), ojos=1.0, boca=22, orejas=(20, 20, 20, 20), cola=(-8, 5, 0, 0),
        lengua=plomo(1.1, 1.9))
D04 = P(DORM_BASE, pec=(-0.16, 0.0, 0), lomo=-0.10, cab=(0.0, 0.05, 0), cab_r=(9, 8, 3), ojos=1.0, boca=20, orejas=(22, 22, 22, 22),
        cola=(-46, -1, 0, 0), barriga=1.02, lengua=plomo(1.15, 2.4))
D05 = P(D04, pec=(0.02, -0.02, 0), lomo=0.02, cab=(0.18, 0.02, 0), cab_r=(5, 8, 3), barriga=1.12, erizo=0.18, cola=(-44, -1, 0, 0),
        lengua=plomo(1.0, 2.2))
D06 = P(D04, pec=(-0.34, 0.02, 0), lomo=-0.18, cab=(-0.22, 0.06, 0), cab_r=(13, 8, 4), barriga=1.0, cola=(-60, -4, 0, 0), caida=1.0,
        lengua=plomo(1.45, 3.0))
# ───────────────────────────── 02 · el sabor de la sal (48) ─────────────────────────────
SAL_BASE = P(mano_L=(0, 0.10, 0.20, 0, 0), mano_R=(0, 0.10, 0.20, 0, 0), cola=(4, 7, 0, 0))
S01 = P(SAL_BASE, cad=(-0.10, -0.1, 0), pec=(-0.74, 0.14, 0), cab=(-0.44, 0.34, 0), cab_r=(8, 0, 0), ojos=0.30, orejas=(8, 4, 8, 4), lomo=0.15,
        lenguita=0.0)
S02 = P(S01, cab=(-0.46, 0.44, 0), cab_r=(10, 0, 8), boca=22, ojos=1.0, orejas=(20, 10, 20, 10),
        lengua=lengua([rec(2.95, 0.10)], 1.15, 1.5, 0.6))
S03 = P(SAL_BASE, cad=(-0.05, -0.40, 0), cad_r=(-8, 0, 0), pec=(0.55, -0.60, 0), pec_r=(-24, 0, 0), cab=(0.45, -0.25, 0), cab_r=(-18, 8, 0),
        libre=1.0, boca=62, susto=1.0, orejas=(42, 10, 42, 10), erizo=0.85, cola=(22, 9, 0, 0), mano_L=(0.55, 0.05, 0.25, -26, 0),
        mano_R=(0.20, -0.20, 0.20, -10, 0))
S04 = P(SAL_BASE, pec=(0.08, -0.08, 0), cab=(0.38, -0.08, -0.06), cab_r=(-8, -2, -8), libre=1.0, boca=40, ojos=1.0, orejas=(26, 26, 6, 18),
        erizo=0.4, cola=(4, 9, 14, 3), lengua=lengua([h(0.34, -0.06, 0.12), h(0.52, -0.26, 0.40), h(0.46, -0.56, 0.58)], 1.15, 1.45))
S05 = P(SAL_BASE, pec=(0.08, -0.08, 0), cab=(0.38, -0.08, 0.12), cab_r=(-8, 40, 8), libre=1.0, boca=40, ojos=1.0, orejas=(6, 18, 26, 26),
        erizo=0.4, cola=(4, 9, -16, -3), lengua=lengua([h(0.34, -0.06, -0.12), h(0.52, -0.26, -0.40), h(0.46, -0.56, -0.58)], 1.15, 1.45))
S06 = P(SAL_BASE, pec=(-0.12, 0.0, 0), cab=(0.14, 0.02, 0), cab_r=(2, 20, 24), boca=16, guino=1.0, ojos=0.0, orejas=(34, 24, 8, 6),
        lomo=0.18, erizo=0.2, cola=(-10, 8, 0, 0), lengua=lengua([h(0.20, -0.06, 0.16), h(0.20, -0.20, 0.36), h(0.14, -0.34, 0.46)], 1.1, 1.35))
# ───────────────────────────── 03 · ronroneo satisfecho (72; bucle 37-72) ─────────────────────────────
R01 = P(cab=(0.22, -0.05, 0), cab_r=(-10, 0, 0), ojos=0.42, barriga=1.30, boca=10, lenguita=0.0, cola=(8, 8, 0, 0),
        mano_L=(0, 0.05, 0.22, 0, 0), mano_R=(0, 0.05, 0.22, 0, 0), pie_L=(0, 0.0, 0.22, 0, 0), pie_R=(0, 0.0, 0.22, 0, 0),
        lengua=lengua([h(0.18, 0.02, 0.06), h(0.22, 0.20, 0.08), h(0.08, 0.32, 0.04), h(-0.02, 0.27, 0.0)], 1.05, 1.0))
R02 = P(cad=(-1.05, 0.45, 0), cad_r=(-30, 0, 0), pec=(0.02, -0.10, 0), pec_r=(-10, 0, 0), cab=(0.22, -0.12, 0), cab_r=(-14, 0, 0), ojos=0.45,
        barriga=1.36, orejas=(6, 12, 6, 12), cola=(-30, 6, 0, 0), enrosca=0.55,
        mano_L=(0, -0.20, 0.02, 0, 0), mano_R=(0, -0.20, 0.02, 0, 0), pie_L=(0, 1.15, 0.36, 0, 0), pie_R=(0, 1.15, 0.36, 0, 0))
R03 = P(R02, cad=(-1.16, 0.50, 0), cab=(0.22, -0.14, 0), cab_r=(-17, 0, 0), ojos=0.4, enrosca=1.0)
R04 = P(R03, pec=(0.20, -0.14, 0), pec_r=(-13, 0, 0), cab=(0.36, -0.16, 0), cab_r=(-36, 0, 0), ojos=1.0, barriga=1.46, orejas=(10, 18, 10, 18))
R05 = P(R04, cab=(0.34, -0.16, 0), cab_r=(-34, 0, 0), barriga=1.41, erizo=0.14)
R06 = P(R03, pec=(-0.06, -0.08, 0), pec_r=(-8, 0, 0), cab=(0.0, -0.04, 0), cab_r=(2, 0, -8), ojos=1.0, barriga=1.33, orejas=(16, 20, 16, 20))

# ───────────────────────────── 04 · susto ante el fuego (36) ─────────────────────────────
F01 = P(cab=(-0.02, 0.10, 0), cab_r=(2, 0, 0), ojos=0.25, cola=(6, 8, 0, 0), mano_R=(0.48, 0.55, 0.05, 38, 0), mano_L=(0, -0.12, 0.05, 0, 0))
F02 = P(pec=(-0.20, -0.10, 0), cab=(0.22, -0.16, 0), cab_r=(-8, 0, 0), boca=30, susto=1.0, orejas=(-8, 4, -8, 4), erizo=0.55, cola=(12, 8, 0, 0),
        mano_L=(0, 0.08, 0.28, 0, 0), mano_R=(0, 0.08, 0.28, 0, 0))
F03 = P(cad=(-0.55, -0.15, 0), pec=(-0.98, -0.08, 0), lomo=0.30, cab=(-0.66, 0.12, 0), cab_r=(6, 0, 0), ojos=0.30, orejas=(36, 22, 36, 22),
        erizo=0.45, cola=(16, 9, 0, 0), mano_L=(0, 0.30, 0.34, 0, 0), mano_R=(0, 0.30, 0.34, 0, 0), pie_L=(0, -0.05, 0.22, 0, 0),
        pie_R=(0, -0.05, 0.22, 0, 0))
F04 = P(cad=(-0.55, 0.30, 0), cad_r=(-34, 0, 0), pec=(0.52, -0.50, 0), pec_r=(-30, 0, 0), cab=(0.14, -0.06, 0), cab_r=(-12, 0, 0), boca=44,
        susto=1.0, orejas=(-4, 26, -4, 26), erizo=1.0, cola=(8, -3, 0, 0), alta=1.0, giro=28.0,
        mano_L=(1.20, 0.25, 0.85, -72, -18), mano_R=(1.20, 0.25, 0.85, -72, -18), pie_L=(0.62, 0.85, 0.72, -76, -14), pie_R=(0.62, 0.85, 0.72, -76, -14))
F05 = P(cad=(-0.22, -0.05, 0), pec=(-0.52, 0.05, 0), lomo=0.25, cab=(-0.28, 0.14, 0), cab_r=(12, 0, 0), ojos=0.22, orejas=(18, 14, 18, 14),
        erizo=0.55, cola=(4, 9, 0, 0), mano_L=(0, 0.22, 0.42, 0, 0), mano_R=(0, 0.22, 0.42, 0, 0), pie_L=(0, -0.1, 0.30, 0, 0),
        pie_R=(0, -0.1, 0.30, 0, 0))
F06 = P(salto=0.55, cad=(0.12, -0.28, 0), cad_r=(-4, 0, 0), pec=(0.02, 0.30, 0), cab=(-0.05, 0.30, 0), cab_r=(2, 0, 0), ojos=0.15,
        orejas=(48, 6, 48, 6), erizo=0.3, cola=(-72, 4, 0, 0), mano_L=(0.55, 1.10, 0.10, -28, 0), mano_R=(0.30, 0.85, 0.10, -16, 0),
        pie_L=(0.42, -0.85, 0.05, 48, 0), pie_R=(0.18, -0.65, 0.05, 36, 0))
SUSTO_SALTO = [(1, 0.0), (12, 0.0), (15, 1.75), (18, 2.30), (21, 1.85), (23, 0.75), (24, 0.0), (29, 0.0)]

# ───────────────────────────── 05 · goteo soporífero (60; bucle 31-60) ─────────────────────────────
G_BASE = P(mano_L=(0, 0.05, 0.18, 0, 0), mano_R=(0, 0.05, 0.18, 0, 0), cola=(6, 8, 0, 0))
G01 = P(G_BASE, cab=(0.16, -0.02, 0), cab_r=(-6, 0, 0), orejas=(-4, 2, -4, 2))
G02 = P(G_BASE, cad=(0.08, 0, 0), pec=(-0.34, 0.05, 0), cab=(-0.02, 0.16, 0), cab_r=(26, 16, 8), libre=1.0, ojos=0.35, orejas=(8, 8, 8, 8),
        lomo=0.15, erizo=0.2)
G03 = P(G_BASE, cad=(0.26, -0.10, 0), cad_r=(9, 0, 0), pec=(-0.62, 0.12, 0), pec_r=(8, 0, 0), cab=(0.02, 0.38, 0), cab_r=(22, 22, 12),
        libre=1.0, ojos=1.0, orejas=(16, 14, 16, 14), lomo=0.20, erizo=0.45, cola=(14, 9, 0, 0), mano_L=(0, 0.30, 0.34, 0, 0),
        mano_R=(0, 0.30, 0.34, 0, 0))
G04 = P(G03, cab=(0.0, 0.40, 0), cab_r=(24, 22, 12))
G05 = P(G03, cab=(-0.02, 0.40, 0), cab_r=(26, 22, 12), erizo=0.52)
G06 = P(G03, pec=(-0.58, 0.12, 0), cab=(0.03, 0.36, 0), cab_r=(20, 22, 12), erizo=0.55, cola=(18, 9, 0, 0))
# ───────────────────────────── 06 · lengüetazo (18) ─────────────────────────────
L_ALCANCE = 2.0 / U_JUEGO       # la punta llega a 2 u de juego del centro del gato
L_ALTO = 1.55
L_BASE = P(mano_L=(0, 0.14, 0.16, 0, 0), mano_R=(0, 0.14, 0.16, 0, 0), cola=(4, 8, 0, 0))
L01 = P(L_BASE, pec=(-0.18, 0.02, 0), cab=(-0.04, 0.10, 0), cab_r=(2, 0, 0), ojos=0.18, orejas=(2, 4, 2, 4))
L02 = P(L_BASE, cad=(-0.95, -0.20, 0), pec=(-1.05, -0.10, 0), lomo=0.55, cab=(-0.50, -0.05, 0), cab_r=(2, 0, 0), libre=1.0, ojos=0.22,
        orejas=(30, 18, 30, 18), erizo=0.25, cola=(16, 9, 0, 0), mano_L=(0, 0.42, 0.34, 0, 0), mano_R=(0, 0.42, 0.34, 0, 0),
        pie_L=(0, 0.20, 0.25, 0, 0), pie_R=(0, 0.20, 0.25, 0, 0))
L03 = P(L_BASE, cad=(0.0, 0.05, 0), pec=(-0.14, 0.34, 0), cab=(0.05, 0.46, 0), cab_r=(-10, 0, 0), boca=66, ojos=0.3, orejas=(40, 14, 40, 14),
        cola=(-12, 7, 0, 0), mano_L=(0, 0.42, 0.2, 0, 0), mano_R=(0, 0.42, 0.2, 0, 0),
        lengua=lengua([rec(0.80 * L_ALCANCE, L_ALTO)], 3.1, 3.8, 0.0, 1.7))
L04 = P(L03, cab=(0.03, 0.52, 0), ojos=0.45, lengua=lengua([rec(L_ALCANCE - 0.3, L_ALTO)], 3.1, 4.3, 0.0, 1.7))
L05 = P(L_BASE, pec=(-0.20, 0.0, 0), cab=(0.20, -0.06, 0), cab_r=(-14, 0, 0), boca=56, ojos=1.0, orejas=(22, 14, 22, 14), cola=(4, 9, 0, 0),
        lengua=lengua([b(0.90, 0.35), b(1.85, 0.20), b(2.15, -0.55), b(1.60, -1.15), b(0.90, -0.85), b(1.05, -0.40)], 1.9, 2.1, 0.0, 1.3))
L06 = P(L_BASE, pec=(-0.30, 0.04, 0), cab=(-0.14, 0.12, 0), cab_r=(5, 0, 0), ojos=0.15, orejas=(4, 6, 4, 6))
# ───────────────────────────── 07 · estornudo acuático (45) ─────────────────────────────
E_BASE = P(mano_L=(0, 0.08, 0.20, 0, 0), mano_R=(0, 0.08, 0.20, 0, 0), cola=(6, 8, 0, 0))
E01 = P(E_BASE, pec=(-0.34, 0.05, 0), cab=(-0.08, 0.20, 0), cab_r=(-6, 0, 6), ojos=0.45, boca=4, orejas=(4, 10, 4, 10))
E02 = P(E_BASE, cad=(-0.08, -0.05, 0), pec=(0.42, -0.20, 0), pec_r=(-15, 0, 0), cab=(0.36, -0.18, 0), cab_r=(-36, 0, 0), libre=1.0, ojos=0.8,
        boca=14, barriga=1.14, erizo=0.3, orejas=(12, 8, 12, 8), cola=(14, 8, 0, 0))
E03 = P(E_BASE, pec=(-0.20, -0.05, 0), cab=(0.10, 0.06, 0), cab_r=(6, 0, 0), ojos=1.0, orejas=(28, 26, 28, 26), erizo=0.35)
E04 = P(E_BASE, cad=(0.22, -0.05, 0), cad_r=(8, 0, 0), pec=(-0.62, 0.34, 0), pec_r=(10, 0, 0), lomo=0.25, cab=(-0.04, 0.40, 0),
        cab_r=(16, 16, 6), libre=1.0, ojos=1.0, boca=46, orejas=(44, 20, 44, 20), erizo=0.6, cola=(16, 9, 0, 0),
        mano_L=(0, 0.42, 0.34, 0, 0), mano_R=(0, 0.42, 0.34, 0, 0))
E05 = P(E_BASE, pec=(-0.44, 0.04, 0), cab=(-0.05, 0.22, 0), cab_r=(28, 8, -6), libre=1.0, ojos=0.22, boca=6, orejas=(12, 10, 12, 10), erizo=0.25)
E06 = P(E_BASE, pec=(0.06, -0.08, 0), cab=(0.34, -0.10, 0), cab_r=(-22, 0, 8), ojos=1.0, orejas=(14, 24, 14, 24), cola=(10, 9, 0, 0))
# ───────────────────────────── 08 · falsa pesadilla (54) ─────────────────────────────
N_BASE = P(mano_L=(0, 0.05, 0.14, 0, 0), mano_R=(0, 0.05, 0.14, 0, 0), cola=(4, 8, 0, 0))
N01 = P(N_BASE, cab=(0.12, -0.02, 0), cab_r=(-4, 0, 0), ojos=0.15, orejas=(-8, 2, -8, 2))
N02 = P(N_BASE, cad=(-0.46, -0.15, 0), pec=(-0.80, -0.05, 0), lomo=0.25, cab=(-0.20, 0.04, 0), cab_r=(4, 0, 0), ojos=1.0, orejas=(22, 20, 22, 20),
        cola=(14, 9, 0, 0), mano_L=(0, 0.28, 0.24, 0, 0), mano_R=(0, 0.28, 0.24, 0, 0))
N03 = P(N_BASE, cad=(0.16, 0.30, 0), pec=(-0.12, -0.20, 0), lomo=0.90, erizo=1.0, cab=(0.04, 0.08, 0), cab_r=(2, 0, 0), boca=34, ojos=0.3,
        orejas=(30, 26, 30, 26), cola=(20, 4, 0, 0), mano_L=(0, 0.20, 0.30, 0, 0), mano_R=(0, 0.20, 0.30, 0, 0))
N04 = P(N_BASE, pec=(-0.30, 0.02, 0), lomo=0.25, erizo=0.45, cab=(-0.10, 0.10, 0), cab_r=(6, 0, 0), ojos=0.3, orejas=(8, 8, 8, 8))
N05 = P(N_BASE, pec=(-0.08, -0.02, 0), cab=(0.20, -0.08, 0), cab_r=(-9, -8, 0), ojos=0.3, orejas=(2, 8, 2, 8), erizo=0.2, cola=(10, 9, 8, 2))
N06 = P(F06, boca=30, ojos=0.2)

# ───────────────────────────── sin lámina ─────────────────────────────
ALERTA = P(cab=(0.24, -0.06, 0), cab_r=(-6, 0, 0), orejas=(-12, 2, -12, 2), pec=(0.04, 0, 0), cola=(-4, 8, 0, 0))


# ───────────────────────────── interpolación ─────────────────────────────
def curva(nombre, u):
    u = max(0.0, min(1.0, u))
    if nombre == "lineal":
        return u
    if nombre == "golpe":                # acelera y choca
        return u * u
    if nombre == "frena":
        return 1.0 - (1.0 - u) ** 3
    if nombre == "sobre":                # llega, se pasa un poco y se asienta
        c = 1.45
        return 1.0 + (c + 1.0) * (u - 1.0) ** 3 + c * (u - 1.0) ** 2
    if nombre == "antes":                # recoge un poco antes de salir (anticipación) y se pasa al llegar
        c = 1.1
        if u < 0.5:
            return ((2 * u) ** 2 * ((c + 1) * 2 * u - c)) / 2
        return ((2 * u - 2) ** 2 * ((c + 1) * (2 * u - 2) + c) + 2) / 2
    return u * u * (3.0 - 2.0 * u)


def mez(x, y, u):
    if isinstance(x, tuple):
        n = max(len(x), len(y))
        x, y = x + (0.0,) * (n - len(x)), y + (0.0,) * (n - len(y))
        return tuple(i + (j - i) * u for i, j in zip(x, y))
    return x + (y - x) * u


def mezclar(p0, p1, u):
    r = {k: mez(p0[k], p1[k], u) for k in NEUTRA}
    r["lengua"] = [(p0.get("lengua"), p1.get("lengua"), u)]
    # Una pata que cambia de sitio da un paso: se levanta mientras viaja, y no se pasa de largo al posarse. Así no patina.
    q = max(0.0, min(1.0, u))
    for n in PATAS:
        x, y = p0[n], p1[n]
        lejos = math.hypot(y[1] - x[1], y[2] - x[2])
        if lejos > 0.02:
            v = list(mez(x, y, q))
            if min(x[0], y[0]) < 0.25:
                v[0] += min(0.24, 0.07 + 0.5 * lejos) * math.sin(math.pi * q)
            r[n] = tuple(v)
    return r


def en_claves(claves, f):
    """claves: [(fotograma, postura, curva de llegada)]."""
    if f <= claves[0][0]:
        return mezclar(claves[0][1], claves[0][1], 0.0)
    for (f0, p0, _), (f1, p1, c) in zip(claves, claves[1:]):
        if f <= f1:
            return mezclar(p0, p1, curva(c, (f - f0) / (f1 - f0)))
    return mezclar(claves[-1][1], claves[-1][1], 0.0)


def tabla(puntos, x):
    if x <= puntos[0][0]:
        return puntos[0][1]
    for (x0, y0), (x1, y1) in zip(puntos, puntos[1:]):
        if x <= x1:
            u = (x - x0) / (x1 - x0)
            return y0 + (y1 - y0) * (u * u * (3 - 2 * u))
    return puntos[-1][1]


def hermite(puntos, x):
    """Curva monótona y sin paradas (para el avance)."""
    xs, ys = [p[0] for p in puntos], [p[1] for p in puntos]
    d = [(ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]) for i in range(len(xs) - 1)]
    m = [(d[-1] + d[0]) / 2 if i in (0, len(xs) - 1) else (0 if d[i - 1] * d[i] <= 0 else 2 / (1 / d[i - 1] + 1 / d[i])) for i in range(len(xs))]
    for i in range(len(xs) - 1):
        if x <= xs[i + 1]:
            hh = xs[i + 1] - xs[i]
            t = (x - xs[i]) / hh
            return (ys[i] * (2 * t ** 3 - 3 * t * t + 1) + m[i] * hh * (t ** 3 - 2 * t * t + t) +
                    ys[i + 1] * (-2 * t ** 3 + 3 * t * t) + m[i + 1] * hh * (t ** 3 - t * t))
    return ys[-1]


# ───────────────────────────── de la descripción de la lengua a sus 8 puntos ─────────────────────────────
def catmull(ps, n=14):
    ext = [ps[0] * 2 - ps[1]] + ps + [ps[-1] * 2 - ps[-2]]
    sal = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for k in range(n):
            t = k / n
            sal.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    sal.append(ps[-1])
    return sal


def repartir(linea, n=8):
    acum = [0.0]
    for x, y in zip(linea, linea[1:]):
        acum.append(acum[-1] + (y - x).length)
    total = acum[-1]
    sal, j = [], 0
    for i in range(n):
        d = total * i / (n - 1)
        while j < len(linea) - 2 and acum[j + 1] < d:
            j += 1
        tramo = acum[j + 1] - acum[j]
        sal.append(linea[j].lerp(linea[j + 1], (d - acum[j]) / tramo if tramo > 1e-9 else 0.0))
    return sal


RECOGIDA = 0.60                 # escala de la lengua dentro de la boca (así apenas asoma)


def puntos_lengua(spec, Dj, D, avance=0.0):
    """8 puntos, escalas y aplanado. `avance` = lo que el juego ya ha movido al gato (solo cuenta para los puntos sobre el suelo)."""
    if spec is None:
        pts = [Dj @ LENGUA_RAIZ.lerp(LENGUA_PUNTA, i / 7.0) for i in range(8)]
        return pts, [RECOGIDA] * 8, 0.0
    raiz = Dj @ LENGUA_RAIZ
    labio = Dj @ Vector((LENGUA_X, -2.32, 1.395))
    ctl = [raiz, labio]
    giro = D.to_3x3()
    for q in spec["pts"]:
        if q[0] == "b":
            ctl.append(labio + B(q[2], q[1], q[3]))
        elif q[0] == "h":
            ctl.append(labio + giro @ B(q[2], q[1], q[3]))
        elif q[0] == "col":                                  # recta y tiesa desde delante del labio hasta el suelo
            alto = labio + B(-0.04, 0.05)
            pie = Vector((LENGUA_X, -(q[1] - avance), 0.07))
            ctl += [alto, alto.lerp(pie, 0.34), alto.lerp(pie, 0.67), pie]
        elif q[0] == "rec":                                  # tensa y recta desde el labio
            fin = Vector((LENGUA_X, -q[1], q[2]))
            ctl += [labio.lerp(fin, 0.34), labio.lerp(fin, 0.67), fin]
        elif q[0] == "plomo":
            alto = labio + B(-0.08, 0.06)
            pie = Vector((LENGUA_X, alto.y - q[1], 0.07))
            ctl += [alto, alto.lerp(pie, 0.34), alto.lerp(pie, 0.67), pie]
        elif q[0] == "s":
            ctl.append(Vector((q[2], -(q[1] - avance), 0.045 + q[3])))
        else:
            ctl.append(Vector((q[3], -q[1], q[2])))
    pts = repartir(catmull(ctl))
    g, pu = spec["grosor"], spec["punta"]
    ba = spec["base"]
    esc = [ba, (ba + g) / 2] + [g] * 4 + [(g * 2 + pu) / 3, pu]
    return pts, esc, spec["plano"]


def lengua_de(mezclas, avance=0.0):
    """mezclas = [(spec0, spec1, u)] → función que el rig llama con las deformaciones de mandíbula y cabeza."""
    def f(Dj, D):
        (s0, s1, u), = mezclas
        u = max(0.0, min(1.0, u))
        p0, e0, f0 = puntos_lengua(s0, Dj, D, avance)
        p1, e1, f1 = puntos_lengua(s1, Dj, D, avance)
        pts = [x.lerp(y, u) for x, y in zip(p0, p1)]
        for q in pts[2:]:
            q.z = max(q.z, 0.045)
        return pts, [x + (y - x) * u for x, y in zip(e0, e1)], f0 + (f1 - f0) * u
    return f


# ───────────────────────────── los clips ─────────────────────────────
class Clip:
    def __init__(self, nombre, n, cuerpo, bucle=None, periodo=None, avance=None, retardo=1.0):
        self.nombre, self.n, self.cuerpo = nombre, n, cuerpo
        self.bucle = bucle              # (inicio, fin) en fotogramas desde 1
        self.periodo = periodo          # (desde, largo) para que los retardos den la vuelta
        self.avance = avance or (lambda f: 0.0)
        self.retardo = retardo

    def atrasado(self, f, d):
        x = f - d * self.retardo
        if self.periodo and f >= self.periodo[0]:
            desde, largo = self.periodo
            while x < desde:
                x += largo
        return self.cuerpo(max(1.0, x))

    def pose(self, rig, f):
        p = self.cuerpo(f)
        M, extra = rig.resolver(p, self.atrasado(f, 2.0), lambda i: self.atrasado(f, 1.0 + 0.55 * i), lengua_de(p["lengua"], self.avance(f)))
        return M, extra


def con_claves(claves, extra=None):
    def f(x):
        p = en_claves(claves, x)
        if extra:
            extra(x, p)
        return p
    return f


def sumar(p, clave, *deltas):
    v = p[clave]
    if isinstance(v, tuple):
        d = deltas + (0.0,) * (len(v) - len(deltas))
        p[clave] = tuple(i + j for i, j in zip(v, d))
    else:
        p[clave] = v + deltas[0]


def onda(f, desde, hasta, ciclos, entrada=2.0):
    """Seno amortiguado en los bordes de [desde, hasta]."""
    if f <= desde or f >= hasta:
        return 0.0
    env = min(1.0, (f - desde) / entrada, (hasta - f) / entrada)
    return env * math.sin(2 * math.pi * ciclos * (f - desde) / (hasta - desde))


def pasos(poses, momentos):
    """momentos: [(llega, se_queda_hasta)] por pose. Devuelve claves con anticipación y asiento."""
    claves = []
    for i, (p, (llega, hasta, c)) in enumerate(zip(poses, momentos)):
        claves.append((llega, p, c))
        if hasta > llega:
            claves.append((hasta, p, "suave"))
    return claves


def clip_marcha():
    claves = []
    for f, p in MARCHA:
        claves.append((f, p if p is not None else MARCHA[0][1], "suave"))

    def avance(f):
        x = (f - 1) % M_PERIODO
        return M_PASO * hermite(M_AVANCE, x)

    def cuerpo(f):
        x = (f - 1) % M_PERIODO
        ciclo = int(math.floor((f - 1) / M_PERIODO))
        p = en_claves(claves, x)
        av = avance(f)
        for tabla_, patas, abre in ((M_MANOS, ("mano_L", "mano_R"), 0.22), (M_PIES, ("pie_L", "pie_R"), 0.05)):
            for i, n in enumerate(patas):
                y = max(0.0, min(M_PERIODO, x - (0.6 if i else 0.0))) if 0 < x < M_PERIODO else x
                alto = tabla([(k, v) for k, v, _ in tabla_], y)
                parte = tabla([(k, v) for k, _, v in tabla_], y)
                quieto = sumar  # noqa: F841
                v = p[n]
                suben = min(1.0, alto / 0.5)
                cabeceo = 0.0
                cabeceo = tabla(M_CABECEO_MANO if n.startswith("mano") else M_CABECEO_PIE, y)
                p[n] = (alto, M_PASO * parte - av, v[2] + abre * suben, cabeceo, 0.0)
        fase = 2 * math.pi * x / M_PERIODO
        sumar(p, "cola", 0, 0, 13.0 * math.sin(fase), 2.2 * math.sin(fase - 0.9))      # contrapeso
        sumar(p, "cab_r", 3.5 * math.sin(2 * fase), 0, 3.0 * math.sin(fase))           # cabeceo leve
        return p

    return Clip("Marcha5", M_PERIODO + 1, cuerpo, bucle=(1, M_PERIODO + 1), periodo=(-1000, M_PERIODO), avance=avance, retardo=0.6)


def clip_dormido():
    claves = [(1, D01, "suave"), (9, D01, "suave"), (20, D02, "antes"), (26, D02, "suave"), (37, D03, "sobre"), (43, D03, "suave"),
              (52, D04, "sobre"), (61, D04, "suave"), (69, D05, "suave"), (71, D05, "suave"), (82, D06, "suave"), (84, D06, "suave"), (90, D04, "suave")]

    def extra(f, p):
        sumar(p, "cab_r", 7.0 * onda(f, 16, 30, 1.0), 0, 0)          # el cabeceo de quien se duerme
        sumar(p, "orejas", 14 * onda(f, 30, 34, 1.0, 1.0), 0, 0, 0)
    return Clip("Dormido", 90, con_claves(claves, extra), bucle=(61, 90), periodo=(61, 29))


def clip_sal():
    claves = [(1, P(S01, cab=(-0.42, 0.22, 0), pec=(-0.6, 0.1, 0)), "suave"), (4, S01, "frena"), (7, S01, "suave"), (10, S02, "golpe"),
              (12, S02, "suave"), (15, S03, "frena"), (18, P(S03, cab=(0.38, -0.20, 0)), "suave"), (22, S04, "antes"), (27, S04, "suave"),
              (32, S05, "antes"), (37, S05, "suave"), (43, S06, "sobre"), (48, P(S06, cab_r=(4, 16, 18)), "suave")]

    def extra(f, p):
        sumar(p, "cab", 0, 0.05 * onda(f, 1, 8, 2.5), 0)                  # olfatea
        sumar(p, "cab_r", 0, 0, 9 * onda(f, 19, 40, 4.0))
        sumar(p, "pec_r", 0, 6 * onda(f, 19, 40, 2.0), 0)
    return Clip("Sal", 48, con_claves(claves, extra), retardo=0.8)


def clip_ronroneo():
    claves = [(1, R01, "suave"), (8, R01, "suave"), (17, R02, "sobre"), (23, R02, "suave"), (29, R03, "frena"), (37, R03, "suave"),
              (42, R04, "suave"), (48, R04, "suave"), (52, R05, "suave"), (60, R05, "suave"), (67, R06, "suave"), (69, R06, "suave"),
              (72, R03, "suave")]

    def extra(f, p):
        v = onda(f, 48, 62, 4.6, 2.0)                                    # ronronea: temblor pequeño y rápido
        sumar(p, "cab_r", 2.6 * v, 0, 1.6 * v)
        sumar(p, "pec", 0.035 * v, 0, 0)
        sumar(p, "barriga", 0.018 * v)
        sumar(p, "orejas", 0, 3 * v, 0, 3 * v)
        p["punta"] = 0.5 - 0.5 * math.cos(2 * math.pi * (f - 37) / 35) if f > 37 else 0.0     # sube y cae una vez por vuelta
    return Clip("Ronroneo", 72, con_claves(claves, extra), bucle=(37, 72), periodo=(37, 35))


def clip_susto():
    claves = [(1, F01, "suave"), (4, F01, "suave"), (6, F02, "frena"), (8, F02, "suave"), (11, F03, "sobre"), (12, F03, "suave"),
              (15, F04, "frena"), (21, F04, "suave"), (25, F05, "golpe"), (27, P(F05, pec=(-0.66, 0.05, 0), cad=(-0.34, -0.05, 0)), "frena"),
              (29, F05, "suave"), (32, F06, "antes"), (36, P(F06, salto=0.35), "suave")]

    def extra(f, p):
        p["salto"] = tabla(SUSTO_SALTO, f) if f <= 29 else p["salto"]
        sumar(p, "cab_r", 0, 12 * onda(f, 25, 31, 1.0, 1.0), 0)           # busca salidas
        for n in ("mano_L", "pie_R"):
            sumar(p, n, 0.10 * onda(f, 14, 23, 1.5), 0, 0, 0, 0)
    return Clip("Susto", 36, con_claves(claves, extra), retardo=0.8)


def clip_goteo():
    claves = [(1, G01, "suave"), (13, P(G01, cab_r=(-9, 0, 0)), "suave"), (23, G02, "antes"), (28, G02, "suave"), (31, G03, "sobre"),
              (38, G03, "suave"), (43, G04, "suave"), (48, G04, "suave"), (51, G05, "golpe"), (54, G05, "suave"), (58, G06, "suave"),
              (60, G03, "suave")]

    def extra(f, p):
        sumar(p, "orejas", 12 * onda(f, 5, 11, 1.0, 1.0), 0, 0, 0)
        sumar(p, "cab", 0.035 * onda(f, 41, 46, 1.0, 1.0), 0, 0)
        sumar(p, "cola", 0, 0, 0, 1.8 * onda(f, 31, 60, 1.0, 8.0))
    return Clip("Goteo", 60, con_claves(claves, extra), bucle=(31, 60), periodo=(31, 29))


def clip_lenguetazo():
    claves = [(1, L01, "suave"), (3, L01, "suave"), (6, L02, "frena"), (7, L02, "suave"), (9, L03, "golpe"), (11, L04, "frena"),
              (12, L04, "suave"), (14, L05, "frena"), (15, L05, "suave"), (17, L06, "suave"), (18, L06, "suave")]
    return Clip("Lenguetazo", 18, con_claves(claves), retardo=0.5)


def clip_estornudo():
    claves = [(1, E01, "suave"), (8, E01, "suave"), (14, E02, "sobre"), (18, P(E02, cab_r=(-40, 0, 0)), "suave"), (21, E03, "golpe"),
              (23, E03, "suave"), (26, E04, "golpe"), (32, P(E04, cab_r=(13, 16, 6)), "suave"), (35, E05, "sobre"), (38, E05, "suave"),
              (41, E06, "sobre"), (45, P(E06, cab_r=(-18, 0, 0), ojos=0.3, cab=(0.2, -0.06, 0)), "suave")]

    def extra(f, p):
        sumar(p, "cab", 0, 0, 0.05 * onda(f, 1, 9, 3.0))
        sumar(p, "cab_r", 4 * onda(f, 2, 9, 3.0), 0, 16 * onda(f, 18, 25, 2.0, 1.0))
        sumar(p, "pec", 0.07 * onda(f, 25, 31, 2.0, 1.0), -0.08 * onda(f, 25, 31, 2.0, 1.0), 0)
        v = onda(f, 37, 45, 2.0, 1.2)
        sumar(p, "cab_r", 0, 22 * v, 16 * v)
        sumar(p, "pec_r", 0, 0, 11 * v)
        sumar(p, "lomo", 0.14 * v)
        sumar(p, "cola", 0, 0, -14 * v, 0)
    return Clip("Estornudo", 45, con_claves(claves, extra), retardo=0.8)


def clip_pesadilla():
    claves = [(1, N01, "suave"), (8, N01, "suave"), (13, N02, "sobre"), (17, N02, "suave"), (21, N03, "antes"), (25, N03, "suave"),
              (29, N04, "suave"), (34, N04, "suave"), (38, N05, "sobre"), (43, N05, "suave"), (46, P(F03, boca=12, ojos=0.2, cab=(-0.3, 0.1, 0)), "frena"),
              (49, N06, "golpe"), (54, P(N06, salto=0.3), "suave")]

    def extra(f, p):
        sumar(p, "cab_r", 0, 16 * onda(f, 1, 9, 1.0, 1.5), 0)             # mira las dos salidas
        sumar(p, "erizo", 0.12 * onda(f, 19, 27, 3.0, 1.0))
        sumar(p, "pec", 0, 0, 0.10 * onda(f, 25, 36, 1.5))
        sumar(p, "cab_r", 0, 0, 9 * onda(f, 25, 36, 1.5))
    return Clip("Pesadilla", 54, con_claves(claves, extra), retardo=0.8)


def clip_alerta():
    def cuerpo(f):
        t = (f - 1) % 59                                                   # el 60 repite el 1
        p = mezclar(ALERTA, ALERTA, 0.0)
        r = math.sin(2 * math.pi * 4 * t / 59)                             # respiración corta
        sumar(p, "pec", 0.030 * r, 0, 0)
        sumar(p, "barriga", 0.022 * r)
        sumar(p, "cab", 0.018 * math.sin(2 * math.pi * 4 * (t - 2) / 59), 0, 0)
        giro_i = tabla([(0, 0), (8, 0), (12, 1), (20, 1), (25, 0), (59, 0)], t)
        giro_d = tabla([(0, 0), (30, 0), (34, 1), (44, 1), (50, 0), (59, 0)], t)
        sumar(p, "orejas", 16 * giro_i, 30 * giro_i, 16 * giro_d, 30 * giro_d)
        sumar(p, "cab_r", 0, 9 * giro_i - 11 * giro_d, 0)
        return p

    def con_cola(f):
        return cuerpo(f)
    c = Clip("Alerta", 60, con_cola, bucle=(1, 60), periodo=(-1000, 59))

    def pose(rig, f):
        p = cuerpo(f)
        t = (f - 1) % 59

        def cola(i):
            q = c.atrasado(f, 1.0 + 0.55 * i)
            if i >= 5:                                                     # solo la punta, nerviosa
                lat = tabla([(0, 0), (16, 0), (19, 1), (22, -1), (25, 0.6), (28, 0), (41, 0), (44, -0.8), (47, 0.8), (50, 0), (59, 0)],
                            (t - (i - 5)) % 59)
                sumar(q, "cola", 0, 0, 0, 22 * lat)
            return q
        return rig.resolver(p, c.atrasado(f, 2.0), cola, lengua_de(p["lengua"]))
    c.pose = pose
    return c


def clip_despertar():
    dormido = P(D04)
    respingo = P(ALERTA, cab=(0.62, -0.26, 0), cab_r=(-18, 0, 0), pec=(0.24, -0.14, 0), susto=1.0, erizo=0.75, boca=20, lomo=0.25,
                 orejas=(-16, 8, -16, 8), cola=(22, 3, 0, 0), mano_L=(0.30, -0.10, 0.22, -20, 0), mano_R=(0.06, 0.05, 0.22, 0, 0))
    asiento = P(ALERTA, cab=(0.10, 0.0, 0), pec=(-0.14, 0, 0), erizo=0.3, ojos=0.15, mano_L=(0, -0.05, 0.14, 0, 0), mano_R=(0, 0.05, 0.14, 0, 0))
    retraida = P(respingo, lengua=None, boca=30)
    claves = [(1, dormido, "suave"), (3, P(dormido, ojos=1.0, orejas=(-18, 4, -18, 4)), "frena"), (6, retraida, "golpe"), (9, P(retraida, boca=12), "suave"),
              (14, asiento, "suave"), (20, ALERTA, "suave")]
    return Clip("Despertar", 20, con_claves(claves), retardo=0.6)


def clip_giro(rig):
    N = 18
    pasitos = {"mano_R": ((1, 6), (8, 13)), "pie_L": ((2, 7), (9, 14)), "mano_L": ((4, 10), (12, 17)), "pie_R": ((5, 11), (13, 18))}
    base = P(cad=(-0.12, 0, 0), pec=(-0.26, 0, 0), cab=(-0.10, 0.05, 0), ojos=0.15, orejas=(10, 8, 10, 8), cola=(6, 7, 0, 0))

    def yaw_en(f):
        return 180.0 * hermite([(1, 0.0), (4, 0.10), (9, 0.50), (14, 0.90), (18, 1.0)], max(1.0, min(N, f)))

    def cuerpo(f):
        p = mezclar(base, base, 0.0)
        k = math.sin(math.pi * max(0.0, min(1.0, (f - 1) / (N - 1))))
        giro = yaw_en(f)
        p["giro"] = giro
        sumar(p, "cab_r", 0, max(-60.0, min(60.0, yaw_en(f + 3) - giro)), 0)          # la cabeza va por delante…
        sumar(p, "cola", 0, 0, 0.30 * (giro - yaw_en(f - 3)), 0)                      # …y la cola por detrás
        sumar(p, "pec", -0.16 * k, 0, 0)
        for n, (uno, dos) in pasitos.items():
            u1 = curva("suave", (f - uno[0]) / (uno[1] - uno[0]))
            u2 = curva("suave", (f - dos[0]) / (dos[1] - dos[0]))
            yaw = 90.0 * u1 + 90.0 * u2
            alto = 0.0
            for f0, f1 in (uno, dos):
                if f0 < f < f1:
                    alto = 0.42 * math.sin(math.pi * (f - f0) / (f1 - f0))
            planta = rig.planta[n]
            mundo = Matrix.Rotation(math.radians(yaw), 3, "Z") @ planta
            c = Matrix.Rotation(math.radians(-giro), 3, "Z") @ mundo
            lado = PATAS[n][0]
            p[n] = (alto + (c.z - planta.z), -(c.y - planta.y), (c.x - planta.x) * lado, 0.0, 0.0, yaw - giro)
        return p
    return Clip("Giro180", N, cuerpo, retardo=0.7)

def clip_capturado():
    colgado = P(cad=(-0.40, 0.10, 0), cad_r=(-14, 0, 0), pec=(-0.14, -0.05, 0), pec_r=(10, 0, 0), lomo=0.55, cab=(0.0, 0.0, 0), cab_r=(-10, 0, 0),
                susto=1.0, boca=30, orejas=(20, 30, 20, 30), erizo=0.8, cola=(-50, 4, 0, 0), salto=1.15,
                mano_L=(-0.10, 0.30, 0.25, 15, 0), mano_R=(-0.10, 0.30, 0.25, 15, 0), pie_L=(-0.12, 0.20, 0.20, 30, 0), pie_R=(-0.12, 0.20, 0.20, 30, 0))
    rendido = P(colgado, cad=(-0.20, 0.45, 0), cad_r=(22, 0, 0), pec=(-0.20, -0.20, 0), lomo=0.65, cab=(-0.50, -0.05, 0), cab_r=(34, 0, 10),
                susto=0.0, ojos=1.0, boca=0, orejas=(58, 34, 58, 34), erizo=0.0, cola=(-88, -7, 14, 4),
                mano_L=(0.42, -0.10, -0.06, 34, 0), mano_R=(0.42, -0.10, -0.06, 34, 0), pie_L=(0.62, 0.75, -0.02, -34, 0), pie_R=(0.62, 0.75, -0.02, -34, 0))
    rendido = P(colgado, cad=(-0.05, 0.55, 0), cad_r=(30, 0, 0), pec=(-0.15, -0.30, 0), lomo=0.75, cab=(-0.25, -0.05, 0), cab_r=(24, 14, 10),
                susto=0.0, ojos=1.0, boca=0, orejas=(62, 36, 62, 36), erizo=0.0, cola=(-60, 0, 0, 0), entre=1.0,
                mano_L=(0.85, -0.35, -0.08, 40, 0), mano_R=(0.85, -0.35, -0.08, 40, 0), pie_L=(1.0, 0.95, -0.02, -40, 0), pie_R=(1.0, 0.95, -0.02, -40, 0))
    claves = [(1, P(ALERTA, susto=1.0, erizo=0.5), "suave"), (5, colgado, "sobre"), (20, colgado, "suave"), (27, rendido, "sobre"), (30, rendido, "suave")]

    def extra(f, p):
        env = max(0.0, min(1.0, (f - 4) / 3.0, (22 - f) / 6.0))
        for i, n in enumerate(("mano_L", "pie_R", "mano_R", "pie_L")):
            fase = 2 * math.pi * (f / 6.0) + (0.0 if i < 2 else math.pi) + (0.6 if n.startswith("pie") else 0.0)
            sumar(p, n, 0.34 * env * math.sin(fase), 0.52 * env * math.cos(fase), 0.10 * env, 30 * env * math.sin(fase), 0)
        sumar(p, "pec_r", 0, 12 * env * math.sin(2 * math.pi * f / 8.0), 10 * env * math.sin(2 * math.pi * f / 7.0))
        sumar(p, "cab_r", 0, -22 * env * math.sin(2 * math.pi * f / 8.0), 0)
        sumar(p, "cola", 0, 0, 14 * env * math.sin(2 * math.pi * f / 9.0), 4 * env * math.sin(2 * math.pi * f / 9.0))
        sumar(p, "salto", 0.05 * onda(f, 24, 30, 2.0, 1.0))
    return Clip("Capturado", 30, con_claves(claves, extra), retardo=0.7)


def todos(rig):
    return [clip_marcha(), clip_dormido(), clip_sal(), clip_ronroneo(), clip_susto(), clip_goteo(), clip_lenguetazo(), clip_estornudo(),
            clip_pesadilla(), clip_alerta(), clip_despertar(), clip_giro(rig), clip_capturado()]


EMPALME = {"Susto": (33, 36), "Pesadilla": (50, 54)}     # estos acaban en el primer fotograma de Gallop


def originales_con_extras(rig, acciones):
    """Los 12 clips del lince, con los huesos nuevos en reposo. La mandíbula sigue a la piel que la rodea (mezcla Head/Neck) para que la
    barbilla quede donde estaba."""
    pesos = PESOS_CARA
    sc = bpy.context.scene
    for nombre in ORIGINALES:
        acc = acciones[nombre]
        n = int(round(acc.frame_range[1] - acc.frame_range[0])) + 1
        nuevos = []
        for k in range(n):
            poner_accion(rig.arm, None)
            reposo(rig.arm)
            poner_accion(rig.arm, acc)
            sc.frame_set(int(round(acc.frame_range[0])) + k)
            bpy.context.view_layer.update()
            M = {h: rig.arm.pose.bones[h].matrix.copy() for h in rig.huesos if h not in NUEVOS}
            mezcla = Matrix.Diagonal((0, 0, 0, 0))
            for h, w in pesos.items():
                d = M[h] @ rig.rest[h].inverted()
                for i in range(4):
                    mezcla[i] += d[i] * w
            M["Jaw"] = mezcla @ rig.rest["Jaw"]
            loc, q, esc = (rig.rel["Jaw"].inverted() @ (M["Head"].inverted() @ M["Jaw"])).decompose()
            c = {}
            for h in NUEVOS:
                c[h] = (Vector((0, 0, 0)), Quaternion(), Vector((1, 1, 1)))
            c["Jaw"] = (loc, q, esc)
            c["Lengua1"] = (Vector((0, 0, 0)), Quaternion(), Vector((RECOGIDA,) * 3))
            for h in OCULTOS:
                c[h] = (Vector((0, 0, 0)), Quaternion(), Vector((NADA,) * 3))
            nuevos.append(c)
        poner_accion(rig.arm, acc)
        previas = {}
        for k, c in enumerate(nuevos):
            for h, (loc, q, esc) in c.items():
                pb = rig.arm.pose.bones[h]
                q = q.copy()
                if h in previas:
                    q.make_compatible(previas[h])
                previas[h] = q
                pb.location, pb.rotation_quaternion, pb.scale = loc, q, esc
                f = int(round(acc.frame_range[0])) + k
                pb.keyframe_insert("location", frame=f, group=h)
                pb.keyframe_insert("rotation_quaternion", frame=f, group=h)
                pb.keyframe_insert("scale", frame=f, group=h)
        poner_accion(rig.arm, None)
        reposo(rig.arm)


def arranque_gallop(rig, acciones):
    acc = acciones["Gallop"]
    reposo(rig.arm)
    poner_accion(rig.arm, acc)
    bpy.context.scene.frame_set(int(round(acc.frame_range[0])))
    bpy.context.view_layer.update()
    c = {h: (p.location.copy(), p.rotation_quaternion.copy(), p.scale.copy()) for h, p in ((h, rig.arm.pose.bones[h]) for h in rig.huesos)}
    poner_accion(rig.arm, None)
    reposo(rig.arm)
    return c


def fundir(c, d, w):
    r = {}
    for h, (l, q, e) in c.items():
        if h in NUEVOS:
            r[h] = (l, q, e)
            continue
        l2, q2, e2 = d[h]
        q2 = q2.copy()
        q2.make_compatible(q)
        r[h] = (l.lerp(l2, w), q.slerp(q2, w), e.lerp(e2, w))
    return r


def main():
    solo = None
    if "--" in sys.argv:
        solo = [x for x in sys.argv[sys.argv.index("--") + 1:] if x]
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.open_mainfile(filepath=BLEND_MODELO)
    bpy.context.scene.render.fps = FPS
    arm, malla = preparar()
    rig = Rig(arm, malla)
    acciones = {a.name.split("_Armature")[0]: a for a in bpy.data.actions}
    gallop = arranque_gallop(rig, acciones)
    originales_con_extras(rig, acciones)
    meta = {"fps": FPS, "u_juego_por_u_modelo": U_JUEGO, "clips": {}}
    for clip in todos(rig):
        fotos, peor = [], {}
        for k in range(clip.n):
            f = k + 1
            M, extra = clip.pose(rig, f)
            c = rig.canales(M, extra)
            if clip.nombre in EMPALME:
                f0, f1 = EMPALME[clip.nombre]
                if f > f0:
                    c = fundir(c, gallop, curva("suave", (f - f0) / (f1 - f0)))
            fotos.append(c)
            for n, v in rig.alcance.items():
                peor[n] = max(peor.get(n, 0), v)
        rig.nueva_accion(clip.nombre, fotos)
        d = {"fotogramas": clip.n, "duracion": round((clip.n - 1) / FPS, 4), "bucle": None}
        if clip.bucle:
            d["bucle"] = {"inicio": clip.bucle[0], "fin": clip.bucle[1], "inicio_s": round((clip.bucle[0] - 1) / FPS, 4),
                          "fin_s": round((clip.bucle[1] - 1) / FPS, 4)}
        meta["clips"][clip.nombre] = d
        print("CLIP %-11s %3d fotogramas · estirado máx de patas %s" % (clip.nombre, clip.n,
              " ".join("%s %.0f%%" % (n, v * 100) for n, v in peor.items())))
    for nombre in ORIGINALES:
        a_ = acciones[nombre]
        n = int(round(a_.frame_range[1] - a_.frame_range[0])) + 1
        meta["clips"][nombre] = {"fotogramas": n, "duracion": round((n - 1) / FPS, 4), "bucle": None, "original_del_lince": True}

    # ── datos para el juego ──
    m = meta["clips"]["Marcha5"]
    avance = clip_marcha().avance
    m["paso_u_modelo"] = M_PASO
    m["paso_u_juego"] = round(M_PASO * U_JUEGO, 4)
    m["avance"] = [round(avance(k + 1) / M_PASO, 5) if k < M_PERIODO else 1.0 for k in range(M_PERIODO + 1)]
    m["lengua_plantada"] = [M_PLANTADA[0] + 1, M_PLANTADA[1] + 1]
    c = todos(rig)[6]
    punta, boca = None, None
    for f in (11, 12):
        M, _ = c.pose(rig, f)
        punta, boca = M["Lengua8"].translation.copy(), M["Lengua1"].translation.copy()
    lg = meta["clips"]["Lenguetazo"]
    lg["contacto"] = [11, 12]
    lg["punta_en_contacto"] = {"delante": round(-punta.y, 3), "arriba": round(punta.z, 3), "lado": round(punta.x, 3)}
    lg["alcance_u_modelo_desde_el_centro"] = round(-punta.y, 3)
    lg["alcance_u_juego_desde_el_centro"] = round(-punta.y * U_JUEGO, 3)
    lg["alcance_u_modelo_desde_la_boca"] = round((punta - boca).length, 3)
    lg["alcance_u_juego_desde_la_boca"] = round((punta - boca).length * U_JUEGO, 3)
    su = meta["clips"]["Susto"]
    su["salto_max_u_modelo"] = max(v for _, v in SUSTO_SALTO)
    su["salto_max_u_juego"] = round(su["salto_max_u_modelo"] * U_JUEGO, 3)
    su["empalma_con"] = "Gallop (fotograma 1)"
    meta["clips"]["Pesadilla"]["empalma_con"] = "Gallop (fotograma 1)"
    meta["clips"]["Giro180"]["acaba_girado_grados"] = 180
    meta["clips"]["Giro180"]["sentido"] = "guiñada positiva: hacia la izquierda del gato; centro = origen del modelo"
    meta["clips"]["Capturado"]["sube_u_modelo"] = 1.15
    meta["clips"]["Estornudo"]["emite"] = [24, 32]
    head = rig.arm.data.bones["Head"]
    pl = Vector(rig.arm["punta_cuerno_en_head"])
    meta["cuerno"] = {"punta_local_a_Head_blender": [round(x, 4) for x in pl],
                      "punta_en_reposo_espacio_gltf": [round(x, 4) for x in (rig.arm["punta_cuerno_reposo"][0], rig.arm["punta_cuerno_reposo"][2],
                                                                            -rig.arm["punta_cuerno_reposo"][1])],
                      "pesos": PESOS_CUERNO,
                      "nota": "coordenadas locales del hueso Head en reposo; el cuerno se mueve con la mezcla de huesos de `pesos`, no solo con Head"}
    meta["huesos_nuevos"] = NUEVOS
    punta_rest = Vector(rig.arm["punta_cuerno_reposo"])
    for nombre, marcos in (("Goteo", (31, 43, 51, 60)), ("Estornudo", (24, 28, 32))):
        cl = next(c_ for c_ in todos(rig) if c_.nombre == nombre)
        puntas = {}
        for f in marcos:
            M, _ = cl.pose(rig, f)
            q = Vector((0, 0, 0))
            for h, w in PESOS_CUERNO.items():
                q += (M[h] @ rig.inv[h] @ punta_rest) * w
            puntas[str(f)] = [round(q.x, 3), round(q.z, 3), round(-q.y, 3)]
        meta["clips"][nombre]["punta_cuerno_espacio_gltf"] = puntas
    with open(os.path.join(SALIDA, "clips_meta.json"), "w", encoding="utf-8") as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    for a_ in bpy.data.actions:
        a_.use_fake_user = True
    poner_accion(arm, None)
    reposo(arm)
    ocultar_extras(arm)
    arm.pose.bones["Lengua1"].scale = (RECOGIDA,) * 3
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_CLIPS, compress=True)
    print("CLIPS", BLEND_CLIPS)


if __name__ == "__main__":
    main()
