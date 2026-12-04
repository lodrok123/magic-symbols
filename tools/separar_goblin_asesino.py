"""Separa el goblin asesino de la generación de Meshy del 30/11 («Patchwork Goblin Scout»).

Meshy sacó DOS figuras en una sola malla, una al lado de la otra: a la izquierda (x < 0) la que mira de frente y a la
derecha la vista de espalda convertida en otra figura (no vale). Se queda la de la izquierda, con los pies en z = 0,
centrada en x y escalada a la altura de goblin_base (el donante del rig), para que las medidas de autorig_goblin_asesino.py
estén en la misma escala que las de los otros goblins rigueados por script.

blender -b --python tools/separar_goblin_asesino.py -- Meshy_AI_Patchwork_Goblin_Scout_20261130_texture.glb salida.glb
"""

import sys

import bmesh
import bpy

ALTURA = 0.98   # la de goblin_base en el GLB (el juego lo lleva a 0,85)


def main():
    entrada, salida = sys.argv[sys.argv.index("--") + 1:]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=entrada)
    obj = max((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    fuera = [v for v in bm.verts if v.co.x > 0.0]
    bmesh.ops.delete(bm, geom=fuera, context="VERTS")
    # Ojo: la malla de Meshy no va soldada (cada isla de UV es una pieza), así que NO se filtran islas pequeñas:
    # serían trozos de la propia figura. El hilo suelto que se ve junto a la mano está en la figura de la derecha.
    bm.to_mesh(obj.data)
    bm.free()

    me = obj.data
    xs = [v.co.x for v in me.vertices]
    zs = [v.co.z for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    k = ALTURA / (max(zs) - min(zs))
    cx = (min(xs) + max(xs)) / 2
    cy = (min(ys) + max(ys)) / 2
    z0 = min(zs)
    for v in me.vertices:
        v.co.x = (v.co.x - cx) * k
        v.co.y = (v.co.y - cy) * k
        v.co.z = (v.co.z - z0) * k
    me.update()
    print("vertices %d, escala x%.4f, caja x %.3f..%.3f  y %.3f..%.3f  z 0..%.3f" % (
        len(me.vertices), k, min(v.co.x for v in me.vertices), max(v.co.x for v in me.vertices),
        min(v.co.y for v in me.vertices), max(v.co.y for v in me.vertices), max(v.co.z for v in me.vertices)))
    bpy.ops.export_scene.gltf(filepath=salida, export_format="GLB", use_selection=True)


if __name__ == "__main__":
    main()
