# -*- coding: utf-8 -*-
"""Junta las partes del guerrero de la tapadera, las compara con la lámina y guarda output/guerrero_tapadera/partes/montado.blend.
  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\guerrero_tapadera\\montar.py -Argumentos "r1"
"""
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
import bpy  # noqa: E402
import taller as T  # noqa: E402

sal = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 else "r1"
T.abrir("guerrero_tapadera")
T.nueva()
print("CARGADAS", T.cargar_partes(["cabeza", "torso", "brazos", "piernas"]))
for o in bpy.data.objects:
    if o.type == "MESH":
        print("PIEZA %-26s %8d caras" % (o.name, len(o.data.polygons)))
for v in ("frente", "espalda", "cara"):
    T.comparar(v, "monta_%s_%s" % (sal, v), escala=2)
T.hoja("monta_%s_libre" % sal, w=900, h=900)
T.hoja("monta_%s_alto" % sal, vistas=((0, 50), (45, 50), (180, 50), (270, 5)), w=900, h=900)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(T.F.dir_salida("guerrero_tapadera"), "partes", "montado.blend") if hasattr(T, "F") else os.path.abspath("output/guerrero_tapadera/partes/montado.blend"))