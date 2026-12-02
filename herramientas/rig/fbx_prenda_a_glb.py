"""Pasa una prenda de Meshy en FBX (zip «texture_fbx»: un .fbx y su .png de color) al .glb que espera herramientas/rig/encajar_ropa.py:
una malla, normalizada a ±0,5 de alto y centrada, con la textura de color enchufada al material. Imprime la caja y hacia dónde mira.

  blender -b --factory-startup -P herramientas/rig/fbx_prenda_a_glb.py -- <prenda.fbx> <textura.png> <salida.glb> [girar180]

`girar180`: si la prenda mira a +Y (encajar_ropa la quiere de frente hacia −Y en Blender).
"""
import math
import sys

import bpy
from mathutils import Matrix, Vector


def main():
    a = sys.argv[sys.argv.index("--") + 1:]
    fbx, png, salida = a[0], a[1], a[2]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # 2/12: también vale un .glb de Meshy (con «-» en lugar del .png se queda con su material): sirve para normalizarlo y sacar su perfil y una foto.
    if fbx.lower().endswith(".glb"):
        bpy.ops.import_scene.gltf(filepath=fbx)
    else:
        bpy.ops.import_scene.fbx(filepath=fbx)
    mallas = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in mallas:
        o.select_set(True)
    bpy.context.view_layer.objects.active = mallas[0]
    if len(mallas) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    if o.parent:
        bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if "girar180" in a:
        o.data.transform(Matrix.Rotation(math.pi, 4, "Z"))
    vs = [v.co for v in o.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    k = 1.0 / (mx.z - mn.z)
    c = (mn + mx) * 0.5
    for v in o.data.vertices:
        v.co = (v.co - c) * k
    o.data.update()
    t = (mx - mn) * k
    print("PRENDA caja X ±%.3f  Y ±%.3f  Z ±0.500  (%d vértices, %d caras; alto original %.3f)" % (t.x / 2, t.y / 2, len(o.data.vertices), len(o.data.polygons), mx.z - mn.z))
    # perfil por alturas, para escribir la config de encaje
    for i in range(10):
        z0, z1 = -0.5 + i * 0.1, -0.4 + i * 0.1
        s = [v.co for v in o.data.vertices if z0 <= v.co.z < z1]
        if s:
            print("PRENDA z %+.1f..%+.1f  x %+.3f..%+.3f  y %+.3f..%+.3f  n %d" % (z0, z1, min(p.x for p in s), max(p.x for p in s), min(p.y for p in s), max(p.y for p in s), len(s)))
    if png != "-":
        mat = bpy.data.materials.new("ropa")
        mat.use_nodes = True
        bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(png)
        tex.image.name = "ropa_basecolor"
        mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        o.data.materials.clear()
        o.data.materials.append(mat)
    for viejo in [x for x in bpy.data.objects if x is not o]:
        bpy.data.objects.remove(viejo, do_unlink=True)
    # foto de frente y de lado (junto al .glb), para ver qué trae la prenda
    for nombre, pos in (("frente", (0, -5, 0)), ("lado", (5, 0, 0))):
        cd = bpy.data.cameras.new(nombre)
        cd.type = "ORTHO"
        cd.ortho_scale = 1.1
        cam = bpy.data.objects.new(nombre, cd)
        bpy.context.scene.collection.objects.link(cam)
        cam.location = pos
        cam.rotation_euler = (-Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc = bpy.context.scene
        sc.camera = cam
        sc.render.engine = "BLENDER_WORKBENCH"
        sc.display.shading.light = "STUDIO"
        sc.display.shading.color_type = "TEXTURE"
        sc.render.resolution_x = 800
        sc.render.resolution_y = 800
        sc.render.filepath = salida[:-4] + "_" + nombre + ".png"
        bpy.ops.render.render(write_still=True)
        bpy.data.objects.remove(cam, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=salida, export_format="GLB", use_selection=True)
    print("PRENDA hecho:", salida)


main()
