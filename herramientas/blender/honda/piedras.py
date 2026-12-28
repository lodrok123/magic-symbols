"""Las tres piedras de la lámina de la honda en un solo GLB para el juego (28/12/2026, Pablo: «integra las piedras para todo el recorrido»).

Lee output/honda/juego/piedra_honda_1..3.glb (las deja hornear.py) y escribe arte/equipo/piedras_honda.glb con PiedraHonda1..3: centradas, el largo en X y a la escala del
goblin (K: que la primera mida de largo lo que la piedra que lleva dentro goblin_hondero.glb). Van sin material: usan el atlas de la honda, que ya está en el modelo del goblin.

    powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\honda\\piedras.py -Filtro PIEDRA
"""
import os

import bpy

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
SAL = os.path.join(RAIZ, "output", "honda", "juego")
LARGO = 0.1208                      # PiedraHonda de goblin_hondero.glb

bpy.ops.wm.read_factory_settings(use_empty=True)
piedras = []
for i in (1, 2, 3):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SAL, "piedra_honda_%d.glb" % i))
    o = next(x for x in bpy.data.objects if x not in antes and x.type == "MESH")
    piedras.append(o)
K = LARGO / piedras[0].dimensions.x
for i, o in enumerate(piedras):
    o.name = o.data.name = "PiedraHonda%d" % (i + 1)
    o.parent = None
    o.matrix_world.identity()
    for v in o.data.vertices:
        v.co *= K
    o.data.update()
for o in list(bpy.data.objects):
    if o not in piedras:
        bpy.data.objects.remove(o)
bpy.context.view_layer.update()
bpy.ops.object.select_all(action="SELECT")
ruta = os.path.join(RAIZ, "arte", "equipo", "piedras_honda.glb")
bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_yup=True, export_materials="NONE", export_animations=False, export_texcoords=True, export_normals=True)
print("PIEDRA", ruta, "%.0f KB" % (os.path.getsize(ruta) / 1e3), [(o.name, [round(x, 4) for x in o.dimensions], len(o.data.uv_layers)) for o in piedras])
