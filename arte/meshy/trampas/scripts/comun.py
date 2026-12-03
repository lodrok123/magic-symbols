# Utilidades comunes de los arreglos de los GLB de Meshy (3/12/2026).
import math, bpy, bmesh
from mathutils import Vector, Matrix


def importar(glb):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    o = [x for x in bpy.context.scene.objects if x.type == "MESH"][0]
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return o


def separar(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    return [x for x in bpy.context.scene.objects if x.type == "MESH"]


def caja(ob):
    pts = [ob.matrix_world @ v.co for v in ob.data.vertices]
    return (Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts))),
            Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts))))


def caja_de(obs):
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for ob in obs:
        a, b = caja(ob)
        mn = Vector(map(min, mn, a)); mx = Vector(map(max, mx, b))
    return mn, mx


def grupos_planta(islas, margen=0.004):
    cajas = [caja(ob) for ob in islas]
    padre = list(range(len(islas)))
    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]; i = padre[i]
        return i
    for i in range(len(islas)):
        a, b = cajas[i]
        for j in range(i + 1, len(islas)):
            c, d = cajas[j]
            if a.x - margen < d.x and c.x - margen < b.x and a.y - margen < d.y and c.y - margen < b.y:
                padre[raiz(i)] = raiz(j)
    g = {}
    for i, ob in enumerate(islas):
        g.setdefault(raiz(i), []).append(ob)
    return sorted(g.values(), key=lambda v: -len(v))


def borrar(obs):
    for ob in obs:
        bpy.data.objects.remove(ob, do_unlink=True)


def copiar(ob):
    n = ob.copy(); n.data = ob.data.copy()
    bpy.context.scene.collection.objects.link(n)
    return n


def hornear(ob):
    """Aplica la transformación del objeto a su malla."""
    ob.data.transform(ob.matrix_world)
    ob.matrix_world = Matrix.Identity(4)


def unir(obs, nombre):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    obs[0].name = nombre
    return obs[0]


def caja_uv(ob, uv_rect, material):
    """Pone `material` en todas las caras del objeto y proyecta sus UV: caras que miran arriba/abajo, desde arriba;
    las de lado, desde su lado. Todo dentro del rectángulo `uv_rect` = (u0, v0, u1, v1)."""
    me = ob.data
    if material.name not in [m.name for m in me.materials if m]:
        me.materials.append(material)
    idx = [m.name if m else "" for m in me.materials].index(material.name)
    mn, mx = caja(ob)
    tam = mx - mn
    if not me.uv_layers:
        me.uv_layers.new()
    uv = me.uv_layers.active.data
    u0, v0, u1, v1 = uv_rect
    for p in me.polygons:
        p.material_index = idx
        n = p.normal
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            if abs(n.z) > 0.7:
                s, t = (co.x - mn.x) / max(tam.x, 1e-6), (co.y - mn.y) / max(tam.y, 1e-6)
            elif abs(n.x) > abs(n.y):
                s, t = (co.y - mn.y) / max(tam.y, 1e-6), (co.z - mn.z) / max(tam.z, 1e-6) * 0.25
            else:
                s, t = (co.x - mn.x) / max(tam.x, 1e-6), (co.z - mn.z) / max(tam.z, 1e-6) * 0.25
            uv[li].uv = (u0 + (u1 - u0) * s, v0 + (v1 - v0) * t)


def uv_punto(ob, u, v, material):
    """Todo el objeto a un solo punto de la textura (color liso: hierro, agujero)."""
    me = ob.data
    if material.name not in [m.name for m in me.materials if m]:
        me.materials.append(material)
    idx = [m.name if m else "" for m in me.materials].index(material.name)
    if not me.uv_layers:
        me.uv_layers.new()
    for p in me.polygons:
        p.material_index = idx
    for d in me.uv_layers.active.data:
        d.uv = (u, v)


def material_con_imagen(nombre, ruta):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    tex = m.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(ruta)
    m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    return m


def render(salida, centro, tam, vistas=(("34", (1.0, -1.3, 0.9)), ("arriba", (0, -0.001, 1)))):
    scn = bpy.context.scene
    scn.render.engine = "BLENDER_EEVEE"; scn.render.resolution_x = 1000; scn.render.resolution_y = 800
    if scn.world is None:
        scn.world = bpy.data.worlds.new("w")
    scn.world.color = (0.9, 0.9, 0.9)
    if "sol" not in bpy.data.objects:
        sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); scn.collection.objects.link(sol)
        sol.rotation_euler = (math.radians(45), 0, math.radians(30)); sol.data.energy = 3.5
    cam = bpy.data.objects.get("cam")
    if cam is None:
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scn.collection.objects.link(cam)
    scn.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = tam * 1.25
    for nombre, d in vistas:
        d = Vector(d).normalized()
        cam.location = centro + d * 6
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        scn.render.filepath = "%s_%s.png" % (salida, nombre)
        bpy.ops.render.render(write_still=True)


def exportar(ruta):
    for ob in list(bpy.context.scene.objects):
        ob.select_set(ob.type == "MESH")
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_apply=True)
