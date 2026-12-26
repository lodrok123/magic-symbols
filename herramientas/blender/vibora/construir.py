# -*- coding: utf-8 -*-
"""Regenera todo: recortes del concepto, modelo, vibora.blend, comparaciones, esqueleto y GLB.

Las posturas (poses.py) y la lámina (lamina.py) se lanzan aparte sobre vibora_rig.blend.

  & "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" --background --factory-startup
      --python herramientas\\blender\\vibora\\construir.py
"""
import os
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import util
import recortes
import forma
import piel
import luces
import comparar

os.makedirs(util.SALIDA, exist_ok=True)
gdignore = os.path.join(util.SALIDA, ".gdignore")
if not os.path.exists(gdignore):
    open(gdignore, "w").close()
recortes.ejecutar()
forma.construir()
piel.aplicar()
luces.preparar()
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
comparar.ejecutar(args)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(util.SALIDA, "vibora.blend"), check_existing=False)
print("LISTO", os.path.join(util.SALIDA, "vibora.blend"))

# A partir de aquí la escena se modifica (une las mallas): va después de comparar y de guardar.
import esqueleto
import exportar

esqueleto.construir()      # guarda además vibora_rig.blend
exportar.exportar()        # arte/modelos/vibora/vibora.glb
