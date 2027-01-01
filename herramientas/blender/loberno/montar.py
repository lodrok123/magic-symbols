# -*- coding: utf-8 -*-
"""Junta las partes que existan (cabeza, cuerpo, cola) en output/loberno/montado.blend y saca las vistas.

  lanzar.ps1 herramientas/blender/loberno/montar.py
  lanzar.ps1 herramientas/blender/loberno/montar.py -Argumentos "lado frente"      (solo esas vistas)
  lanzar.ps1 herramientas/blender/loberno/montar.py -Argumentos "workbench"        (motor rápido sin luces)
Vistas: lado, tres_cuartos_detras, frente (junto a la lámina y con contorno), tres_cuartos_delante, juego (junto a la
lámina), cenital, juego_detras. Salidas: output/loberno/capturas/todo_<vista>.png
"""
import os
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T

PARTES = ["cuerpo", "cabeza", "cola"]
VISTAS = ["lado", "tres_cuartos_detras", "frente", "tres_cuartos_delante", "cenital", "juego", "juego_detras"]


def main(args):
    motor = "BLENDER_WORKBENCH" if "workbench" in args else None
    vistas = [a for a in args if a in VISTAS] or VISTAS
    T.nueva()
    hechas = T.cargar_partes(PARTES)
    if not hechas:
        print("AVISO no hay ninguna parte en", T.PARTES)
        return
    mallas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    lo = [min((o.matrix_world @ v.co)[i] for o in mallas for v in o.data.vertices) for i in range(3)]
    hi = [max((o.matrix_world @ v.co)[i] for o in mallas for v in o.data.vertices) for i in range(3)]
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in mallas)
    print("MONTADO %s: %d objetos, %d triángulos, caja %s - %s" % (
        "+".join(c.name for c in hechas), len(mallas), tris, [round(v, 2) for v in lo], [round(v, 2) for v in hi]))
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(T.SALIDA, "montado.blend"), copy=True, compress=True)
    for v in vistas:
        with T.cronometro("vista " + v):
            T.comparar(v, "todo_" + v, motor=motor)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
