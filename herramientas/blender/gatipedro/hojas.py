"""27/12/2026 · Gatipedro, parte C: hojas comparadas en docs/conceptos/gatipedro/hojas/ (desde gatipedro_clips.blend).

  blender … --python hojas.py                        todas (modelo y clips)
  blender … --python hojas.py -- modelo Sal Susto    solo esas
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comun import *   # noqa: F401,F403
import clips as C
from rig import Rig

LAMINAS = {"Marcha5": 0, "Dormido": 1, "Sal": 2, "Ronroneo": 3, "Susto": 4, "Goteo": 5, "Lenguetazo": 6, "Estornudo": 7, "Pesadilla": 8}
SIN_LAMINA = {"Alerta": 9, "Despertar": 10, "Giro180": 11, "Capturado": 12}
FOTOS = {   # fotograma central de cada tramo del CSV (desde 1)
    "Marcha5": [1, 7, 12, 18, 23, 29],
    "Dormido": [8, 23, 38, 53, 68, 83],
    "Sal": [4, 10, 15, 23, 33, 43],
    "Ronroneo": [6, 18, 30, 42, 54, 66],
    "Susto": [2, 6, 10, 18, 26, 33],
    "Goteo": [8, 23, 35, 44, 51, 57],
    "Lenguetazo": [2, 6, 9, 11, 14, 17],
    "Estornudo": [4, 13, 21, 28, 35, 42],
    "Pesadilla": [4, 12, 21, 29, 38, 49],
    "Alerta": [1, 12, 21, 33, 45, 55],
    "Despertar": [1, 4, 7, 10, 14, 20],
    "Giro180": [1, 5, 8, 11, 14, 18],
    "Capturado": [1, 7, 11, 15, 23, 30],
}


def centro_y_escala(nombre):
    if nombre == "Lenguetazo":
        return Vector((0, -4.3, 2.0)), 13.4
    if nombre in ("Susto",):
        return Vector((0, -0.2, 3.0)), 9.2
    if nombre == "Ronroneo":
        return Vector((0, -0.55, 1.7)), 6.9
    if nombre == "Capturado":
        return Vector((0, -0.2, 2.6)), 7.6
    return Vector((0, -0.55, 1.9)), 6.4


def hojas_clip(arm, cam, nombre):
    accion = bpy.data.actions[nombre]
    num = LAMINAS.get(nombre, SIN_LAMINA.get(nombre))
    for sufijo, vista, ancho, alto, factor in (("", VISTA_LAMINA, 520, 430, 1.0), ("_juego", VISTA_JUEGO, 420, 340, 1.55)):
        cam.obj.data.ortho_scale = 1
        sc = bpy.context.scene
        sc.render.resolution_x, sc.render.resolution_y = ancho, alto
        centro, escala = centro_y_escala(nombre)
        celdas = []
        for f in FOTOS[nombre]:
            reposo(arm)
            poner_accion(arm, accion)
            sc.frame_set(f - 1)
            bpy.context.view_layer.update()
            celdas.append(sobre_crema(cam.foto(centro, vista, escala * factor)))
        hoja = rejilla(celdas, ["%02d" % (i + 1) for i in range(6)])
        guardar_png(hoja, os.path.join(HOJAS, "%02d_%s%s.png" % (num, nombre, sufijo)))
    print("HOJA", nombre)


def hoja_modelo(arm, malla, cam):
    """El gato en reposo y con cada añadido activado."""
    poner_accion(arm, None)
    reposo(arm)
    rig = Rig(arm, malla)
    casos = [
        ("reposo", {}),
        ("boca abierta", {"boca": 45.0}),
        ("lengua al suelo", {"boca": 24.0, "cab": (-0.2, 0.05, 0), "cab_r": (10, 0, 0), "lengua": C.columna(2.5)}),
        ("lengua proyectada", {"boca": 44.0, "lengua": C.lengua([("rec", 7.0, 1.5)], 3.1, 4.2, 0.0, 1.7)}),
        ("ojos cerrados", {"ojos": 1.0}),
        ("ojos de susto", {"susto": 1.0, "boca": 30.0}),
        ("barriga redonda", {"barriga": 1.45}),
        ("erizado", {"erizo": 1.0, "lomo": 0.5}),
        ("cuerno de cerca", {"ojos": 0.5}),
        ("susto de lado", {"susto": 1.0, "boca": 30.0}),
        ("barriga desde arriba", {"barriga": 1.45}),
        ("columna", {"boca": 26.0, "pec": (0.6, 0, 0), "pec_r": (-22, 0, 0), "cab": (0.2, 0, 0), "cab_r": (16, 0, 0), "lengua": C.columna(2.75)}),
    ]
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = 520, 430
    celdas = []
    for i, (nombre, cambios) in enumerate(casos):
        p = C.mezclar(C.P(**cambios), C.P(**cambios), 0.0)
        M, extra = rig.resolver(p, p, lambda j: p, C.lengua_de(p["lengua"]))
        rig.poner(rig.canales(M, extra))
        if nombre == "lengua proyectada":
            centro, escala = Vector((0, -3.0, 2.0)), 9.6
        elif nombre in ("ojos cerrados", "ojos de susto", "boca abierta", "cuerno de cerca", "susto de lado"):
            centro, escala = Vector((0.25, -2.1, 2.1)), 2.7
        else:
            centro, escala = Vector((0, -0.55, 1.9)), 6.4
        vista = VISTA_JUEGO if nombre == "barriga desde arriba" else (Vector((1, -0.25, 0.05)) if nombre == "susto de lado" else VISTA_LAMINA)
        celdas.append(sobre_crema(cam.foto(centro, vista, escala)))
    guardar_png(rejilla(celdas, ["%d" % (i + 1) for i in range(len(casos))], 4), os.path.join(HOJAS, "_modelo.png"))
    print("HOJA modelo")


def main():
    pedidas = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.open_mainfile(filepath=BLEND_CLIPS)
    arm, malla = preparar()
    cam = Camara(520, 430)
    for nombre in (pedidas or ["modelo"] + list(FOTOS)):
        if nombre == "modelo":
            hoja_modelo(arm, malla, cam)
        else:
            hojas_clip(arm, cam, nombre)
    if os.path.exists(cam.tmp):
        os.remove(cam.tmp)


main()
