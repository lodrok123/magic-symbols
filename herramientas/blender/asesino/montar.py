# -*- coding: utf-8 -*-
"""Junta todas las partes y saca las vistas del personaje entero.

  lanzar.ps1 herramientas/blender/asesino/montar.py -Argumentos "frente lado"
Vistas: frente, lado, espalda (junto a la lámina) y tres, juego (libres). Sin argumentos, todas. Cada grupo de vistas se
puede lanzar aparte para que corran a la vez. Salidas: output/asesino/capturas/todo_<vista>.png
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T

PARTES = ["piernas", "torso", "cabeza", "gorro"]
LIBRES = {
    "tres": ((35, 6), (-35, 6), (145, 10), (-145, 10)),
    # La cámara del juego mira unos 30° por encima del suelo (y algo más alta en algunas salas).
    "juego": ((20, 30), (70, 30), (-60, 30), (160, 40)),
}


def ejecutar(vistas):
    T.nueva()
    T.cargar_partes(PARTES)
    for v in vistas:
        salida = os.path.join(T.CAPTURAS, "todo_%s.png" % v)
        with T.cronometro("vista " + v):
            if v in LIBRES:
                T.hoja(salida, (0, 0, 0.5), 0.85, vistas=LIBRES[v], w=640, h=860)
            else:
                print("IoU", v, round(T.comparar(v, salida=salida), 3))


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ejecutar(a or ["frente", "lado", "espalda", "tres", "juego"])
