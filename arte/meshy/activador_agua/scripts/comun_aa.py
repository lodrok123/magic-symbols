# Utilidades del activador de agua (7/12/2026): importar los FBX de Meshy con su textura y separarlos en piezas.
import os, sys, math, bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "..", "trampas", "scripts"))
import comun as C  # noqa: E402

ORIG = os.path.join(AQUI, "..", "originales")


def material(nombre):
    """Material con el color y el normal de Meshy (el metálico y la rugosidad, fijos: en el juego se ven mate)."""
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexImage")
    tc.image = bpy.data.images.load(os.path.join(ORIG, nombre + "_color.png"))
    nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = bpy.data.images.load(os.path.join(ORIG, nombre + "_normal.png"))
    tn.image.colorspace_settings.name = "Non-Color"
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.85
    bsdf.inputs["Metallic"].default_value = 0.0
    return m


def importar(nombre):
    """Importa originales/<nombre>.fbx con su material; aplica la transformación y devuelve UNA malla."""
    for ob in list(bpy.context.scene.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    bpy.ops.import_scene.fbx(filepath=os.path.join(ORIG, nombre + ".fbx"))
    mallas = [x for x in bpy.context.scene.objects if x.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for m in mallas:
        m.select_set(True)
    bpy.context.view_layer.objects.active = mallas[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(mallas) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    for ob in list(bpy.context.scene.objects):
        if ob.type != "MESH":
            bpy.data.objects.remove(ob, do_unlink=True)
    o.data.materials.clear()
    o.data.materials.append(material(nombre))
    return o


def piezas(o, n):
    """Separa en islas y las agrupa por planta; devuelve los `n` grupos mayores ordenados por X."""
    islas = C.separar(o)
    grupos = C.grupos_planta(islas, margen=0.002)
    grupos = [g for g in grupos if max(C.caja_de(g)[1] - C.caja_de(g)[0]) > 0.02]
    sobran = grupos[n:]
    grupos = grupos[:n]
    # las migajas sueltas se pegan al grupo más cercano
    cen = lambda g: (C.caja_de(g)[0] + C.caja_de(g)[1]) / 2
    for g in sobran:
        mas = min(grupos, key=lambda h: (cen(h) - cen(g)).length)
        mas.extend(g)
    grupos.sort(key=lambda g: cen(g).x)
    return grupos


def unir(obs, nombre):
    if len(obs) == 1:
        obs[0].name = nombre
        return obs[0]
    return C.unir(list(obs), nombre)


def a_base(obs):
    """Lleva el conjunto para que el centro de su base quede en el origen. Devuelve el desplazamiento aplicado."""
    mn, mx = C.caja_de(obs)
    base = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    for x in obs:
        C.hornear(x)
        x.data.transform(Matrix.Translation(-base))
    return base


def girar_z(obs, ang, centro=Vector((0, 0, 0))):
    T = Matrix.Translation(centro) @ Matrix.Rotation(ang, 4, "Z") @ Matrix.Translation(-centro)
    for x in obs:
        C.hornear(x)
        x.data.transform(T)


def bvh(obs):
    vs, ps = [], []
    for ob in obs:
        off = len(vs)
        vs += [ob.matrix_world @ v.co for v in ob.data.vertices]
        ps += [[off + i for i in p.vertices] for p in ob.data.polygons]
    return BVHTree.FromPolygons(vs, ps)


def rayo(t, origen, dir, lejos=50.0):
    loc, nor, idx, d = t.ray_cast(Vector(origen), Vector(dir).normalized(), lejos)
    return loc


def g(v):
    """Blender (x, y, z) -> Godot (x, y, z) = (x, z, -y), redondeado."""
    return [round(v[0], 4), round(v[2], 4), round(-v[1], 4)]


def exportar(obs, ruta):
    for ob in bpy.context.scene.objects:
        ob.select_set(ob in obs)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_apply=True,
                              export_image_format="JPEG", export_jpeg_quality=88)
