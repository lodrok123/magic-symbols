# -*- coding: utf-8 -*-
"""Bicho de prueba del taller: elipsoide con capa de mechones, manchas y dos colores.
Pasa por esculpir -> colorear -> guardar_parte -> comparar. Sirve también de ejemplo para los escultores.

  lanzar.ps1 herramientas/blender/loberno/prueba_taller.py                      (borrador)
  lanzar.ps1 herramientas/blender/loberno/prueba_taller.py -Argumentos "1"      (calidad final)
  añade "workbench" a los argumentos para probar el otro motor.
"""
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T

ARG = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
T.CALIDAD = float(ARG[0]) if ARG and ARG[0].replace(".", "").isdigit() else 2.0
MOTOR = "BLENDER_WORKBENCH" if "workbench" in ARG else None

T.nueva()
T.coleccion("prueba")
centro = np.array((0.0, 0.0, 1.9), np.float32)


def base(p):
    tronco = T.elipsoide(p, centro, (0.55, 1.35, 0.65))
    cuello = T.capsula(p, T.artic("base_cuello") + (0, 0.2, -0.3), T.artic("base_craneo"), 0.45, 0.3)
    d = T.union_s(tronco, cuello, 0.2)
    q = T.espejo(p)
    for a, b, ra, rb in (("hombro", "codo", 0.26, 0.17), ("codo", "carpo", 0.17, 0.11), ("carpo", "zarpa_del", 0.11, 0.14),
                         ("cadera", "rodilla", 0.34, 0.2), ("rodilla", "corvejon", 0.2, 0.11),
                         ("corvejon", "zarpa_tra", 0.11, 0.14)):
        d = T.union_s(d, T.capsula(q, T.artic(a), T.artic(b), ra, rb), 0.08)
    return d


with T.cronometro("esculpir base"):
    piel = T.malla_sdf("piel", base, (-1.0, -2.6, -0.05), (1.0, 1.8, 3.1), voxel=0.014)


# capa de mechones directos sobre el lomo, peinados hacia atrás y hacia abajo
def flujo(P):
    return np.stack([P[:, 0] * 0.3, np.ones(len(P)), np.full(len(P), -0.45)], axis=1)


with T.cronometro("sembrar y mallar mechones"):
    capa = T.sembrar_superficie(piel, 0.2, flujo, largo=0.42, ancho=0.2, grosor=0.07,
                                donde=lambda co, no: (co[:, 2] > 1.7) & (co[:, 1] > -1.4), inclinacion=12, semilla=3)
    # collar a lo largo de un arco alrededor del cuello
    aro = T.circulo((0, -1.35, 2.0), (0, -1, 0.35), (0.55, 0.45), -165, 165, 24)
    collar = T.sembrar_curva(aro, 0.17, (0, 1, -0.25), lambda q, s: q - np.array((0, -1.35, 2.0)), (0.6, 0.6), 0.24,
                             0.09, inclinacion=18, filas=2, semilla=5)
    ob_capa = T.mechones("lomo", capa, "teja")
    ob_collar = T.mechones("collar", collar, "melena")
print("MECHONES", len(capa), len(collar))

# unos pocos fundidos por SDF (pechera): prueba del otro camino
pechera = T.sembrar_curva([(-0.28, -1.55, 1.75), (0, -1.7, 1.62), (0.28, -1.55, 1.75)], 0.14, (0, -0.1, -1),
                          (0, -1, 0.1), 0.5, 0.18, 0.08, inclinacion=8, filas=2, semilla=9)


def pecho(p):
    d = T.elipsoide(p, (0, -1.3, 1.75), (0.4, 0.35, 0.45))
    return T.fundir(p, d, pechera, k=0.08)


with T.cronometro("fundir pechera (SDF)"):
    ob_pecho = T.malla_sdf("pechera", pecho, (-0.8, -2.1, 0.9), (0.8, -0.85, 2.4), voxel=0.012)

# color: teja y crema de vientre, patas pardas y manchas granate
manchas = T.sembrar_manchas(piel, lambda co, no: (co[:, 2] > 1.75) & (co[:, 1] > -0.9) & (np.abs(no[:, 0]) > 0.2),
                            0.34, radio=(0.07, 0.15), semilla=2)


def pelaje(co, no):
    c = T.base_color(co, "teja")
    c = T.mezclar(c, "crema", T.suave(co[:, 2], 1.65, 1.40) * T.suave(co[:, 2], 0.9, 1.1))
    c = T.mezclar(c, "mancha", T.mascara_manchas(co, no, manchas))
    return T.mezclar(c, "pata", T.suave(co[:, 2], 1.25, 0.85))


with T.cronometro("colorear"):
    T.pintar(piel, pelaje)
    T.pintar(ob_capa, pelaje)
    T.pintar(ob_collar, lambda co, no: T.mezclar(T.base_color(co, "melena"), "teja",
                                                  T.atributo(ob_collar, "mechon")[:, 0]))
    T.pintar(ob_pecho, "crema")
for ob in (piel, ob_capa, ob_collar):
    print("REVISAR", ob.name, T.revisar(ob))

T.guardar_parte("prueba")
with T.cronometro("comparar lado"):
    T.comparar("lado", "prueba_lado", motor=MOTOR)
with T.cronometro("comparar tres_cuartos_detras"):
    T.comparar("tres_cuartos_detras", "prueba_34", motor=MOTOR)
with T.cronometro("comparar frente"):
    T.comparar("frente", "prueba_frente", motor=MOTOR)
