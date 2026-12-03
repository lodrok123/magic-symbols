# Blender: separa un GLB de Meshy en sus PIEZAS (agrupa las islas por cercanía en X), las lista y saca un primer plano de cada una
# (3/4 y desde arriba). También guarda la textura y, por pieza, el recuadro UV que ocupa.
# blender --background --factory-startup --python piezas.py -- <glb> <salida_prefijo>
import sys, math, bpy, bmesh
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
glb, salida = args[0], args[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
o = [x for x in bpy.context.scene.objects if x.type == "MESH"][0]
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
img = None
for n in o.material_slots[0].material.node_tree.nodes:
    if n.type == "TEX_IMAGE" and img is None:
        img = n.image
if img:
    img.filepath_raw = salida + "_textura.png"; img.file_format = "PNG"; img.save()
    print("TEXTURA", img.size[:])
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.separate(type="LOOSE")
bpy.ops.object.mode_set(mode="OBJECT")
islas = [x for x in bpy.context.scene.objects if x.type == "MESH"]
def caja(ob):
    pts = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    return Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts))), Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
# grupos: islas cuyas cajas se solapan en planta (XY), unidas transitivamente
cajas = [caja(ob) for ob in islas]
padre = list(range(len(islas)))
def raiz(i):
    while padre[i] != i:
        padre[i] = padre[padre[i]]; i = padre[i]
    return i
M = 0.004
for i in range(len(islas)):
    a, b = cajas[i]
    for j in range(i + 1, len(islas)):
        c, d = cajas[j]
        if a.x - M < d.x and c.x - M < b.x and a.y - M < d.y and c.y - M < b.y:
            padre[raiz(i)] = raiz(j)
gd = {}
for i, ob in enumerate(islas):
    gd.setdefault(raiz(i), []).append(ob)
grupos = [{"obs": v} for v in sorted(gd.values(), key=lambda v: -len(v))]
print("PIEZAS", len(grupos))
scn = bpy.context.scene
scn.render.engine = "BLENDER_EEVEE"; scn.render.resolution_x = 900; scn.render.resolution_y = 900
scn.world = bpy.data.worlds.new("w"); scn.world.color = (0.85, 0.85, 0.85)
sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); scn.collection.objects.link(sol)
sol.rotation_euler = (math.radians(45), 0, math.radians(30)); sol.data.energy = 3.5
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scn.collection.objects.link(cam); scn.camera = cam
cam.data.type = "ORTHO"
for gi, g in enumerate(grupos):
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for ob in g["obs"]:
        a, b = caja(ob)
        mn = Vector(map(min, mn, a)); mx = Vector(map(max, mx, b))
    print("PIEZA %d: %d islas, centro %s, tam %s" % (gi, len(g["obs"]), tuple(round(v, 3) for v in (mn + mx) / 2), tuple(round(v, 3) for v in mx - mn)))
    for ob in islas:
        ob.hide_render = ob not in g["obs"]
    centro = (mn + mx) / 2
    cam.data.ortho_scale = max(mx - mn) * 1.3
    for nombre, d in (("34", Vector((1.0, -1.3, 1.0))), ("arriba", Vector((0, -0.001, 1)))):
        d.normalize()
        cam.location = centro + d * 5
        cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
        scn.render.filepath = "%s_p%d_%s.png" % (salida, gi, nombre)
        bpy.ops.render.render(write_still=True)
