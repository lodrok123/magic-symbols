# Rostro dormido de Giamonios (Meshy «Mossbeard Mountain», 7/12/2026): Meshy ya no da GLB, solo FBX + PNG. Este guion lo pasa a GLB
# con sus texturas (color, normal, rugosidad), con el origen en el centro de la base y el frente hacia -Y (en Godot, +Z: a la cámara).
#   blender --background --factory-startup --python convertir_rostro.py -- <carpeta del fbx> <salida.glb> [<carpeta de fotos>] [giro_z_grados] [ancho_u]
import os, sys, math, bpy
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
ORIGEN, SALIDA = a[0], a[1]
FOTOS = a[2] if len(a) > 2 else ""
GIRO = float(a[3]) if len(a) > 3 else 0.0
ANCHO = float(a[4]) if len(a) > 4 else 7.0

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
fbx = [f for f in os.listdir(ORIGEN) if f.lower().endswith(".fbx")][0]
bpy.ops.import_scene.fbx(filepath=os.path.join(ORIGEN, fbx))
mallas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
# hornear transformaciones y unir
bpy.ops.object.select_all(action="DESELECT")
for o in mallas:
    o.select_set(True)
bpy.context.view_layer.objects.active = mallas[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if len(mallas) > 1:
    bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
for o in list(bpy.context.scene.objects):
    if o != ob:
        bpy.data.objects.remove(o, do_unlink=True)
ob.parent = None
ob.name = "rostro_giamonios"
me = ob.data
me.transform(Matrix.Rotation(math.radians(GIRO), 4, "Z"))


def caja():
    xs = [v.co for v in me.vertices]
    mn = Vector((min(p.x for p in xs), min(p.y for p in xs), min(p.z for p in xs)))
    mx = Vector((max(p.x for p in xs), max(p.y for p in xs), max(p.z for p in xs)))
    return mn, mx


mn, mx = caja()
print("CAJA ORIGINAL", tuple(round(x, 3) for x in mn), tuple(round(x, 3) for x in mx))
k = ANCHO / max(mx.x - mn.x, 1e-6)
me.transform(Matrix.Translation(Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z))))
me.transform(Matrix.Scale(k, 4))
mn, mx = caja()
print("CAJA FINAL", tuple(round(x, 3) for x in mn), tuple(round(x, 3) for x in mx), "tris", sum(len(p.vertices) - 2 for p in me.polygons))

# material con las tres texturas
pngs = {f: os.path.join(ORIGEN, f) for f in os.listdir(ORIGEN) if f.lower().endswith(".png")}
def tex(sufijo):
    for f, r in pngs.items():
        base = f[:-4]
        if (sufijo == "" and base.endswith("_texture")) or (sufijo and base.endswith(sufijo)):
            return r
    return None
m = bpy.data.materials.new("rostro_giamonios")
m.use_nodes = True
nt = m.node_tree
bsdf = nt.nodes["Principled BSDF"]
c = nt.nodes.new("ShaderNodeTexImage"); c.image = bpy.data.images.load(tex(""))
nt.links.new(c.outputs["Color"], bsdf.inputs["Base Color"])
if tex("_roughness"):
    r = nt.nodes.new("ShaderNodeTexImage"); r.image = bpy.data.images.load(tex("_roughness")); r.image.colorspace_settings.name = "Non-Color"
    nt.links.new(r.outputs["Color"], bsdf.inputs["Roughness"])
if tex("_normal"):
    n = nt.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(tex("_normal")); n.image.colorspace_settings.name = "Non-Color"
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(n.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
bsdf.inputs["Metallic"].default_value = 0.0
me.materials.clear()
me.materials.append(m)

os.makedirs(os.path.dirname(SALIDA), exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=SALIDA, use_selection=True, export_format="GLB", export_yup=True)
print("GLB", SALIDA, os.path.getsize(SALIDA))

if FOTOS:
    os.makedirs(FOTOS, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
    sc.render.resolution_x, sc.render.resolution_y = 800, 600
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.35, 0.35, 0.38, 1); sc.world = w
    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); sc.collection.objects.link(sol)
    sol.rotation_euler = (math.radians(50), 0, math.radians(20)); sol.data.energy = 3.0
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    centro = (mn + mx) / 2
    tam = max(mx - mn)
    for nombre, d in (("menos_y", (0, -1, 0.35)), ("mas_y", (0, 1, 0.35)), ("menos_x", (-1, 0, 0.35)), ("mas_x", (1, 0, 0.35)), ("juego", (0, -1, 0.75))):
        cam.location = centro + Vector(d).normalized() * tam * 1.7
        cam.rotation_euler = (centro - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(FOTOS, "rostro_%s.png" % nombre)
        bpy.ops.render.render(write_still=True)
print("LISTO")
