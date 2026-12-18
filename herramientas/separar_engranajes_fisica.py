# 16/12/2026 · Hoja de Meshy «Rustic Gearworks» (Pablo, para el torno de dos marchas de la tanda fisica_totk): palanca sobre piedra, engranaje
# grande (12 dientes) y engranaje pequeño (6 dientes). Meshy solo da FBX + PNG: este guion de Blender trocea la hoja en cuatro piezas y las escribe
# como .gltf que comparten las mismas texturas:
#   palanca_base      piedra + cuadrante de dos muescas + placa del eje. Origen: centro de la base, en el suelo.
#   palanca_mango     el mango con su pomo. Origen: el EJE de giro (para inclinarlo de una muesca a la otra). Sale tal cual, inclinado como en la hoja.
#   engranaje_grande  origen en el centro del cubo; el eje de giro es Z en Godot (la rueda queda de pie, de cara a +Z).
#   engranaje_chico   ídem.
# Escala UNIFORME (nada se deforma): ESCALA × la hoja de Meshy, que mide 1 u de ancho. Con 2,2 el grande da ~0,95 u y el pequeño ~0,44 u.
#   blender --background --factory-startup --python herramientas/separar_engranajes_fisica.py -- <carpeta del fbx> <carpeta de texturas> <salida>
# La carpeta de texturas lleva engranajes_color.jpg, engranajes_normal.png, engranajes_roughness.png y engranajes_metallic.png (las de Meshy renombradas).
import os, sys, bpy
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
ORIGEN, TEX, SALIDA = a[0], a[1], a[2]
ESCALA = 2.2

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
fbx = [f for f in os.listdir(ORIGEN) if f.lower().endswith(".fbx")][0]
bpy.ops.import_scene.fbx(filepath=os.path.join(ORIGEN, fbx))
ms = [o for o in bpy.context.scene.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in ms:
    o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if len(ms) > 1:
    bpy.ops.object.join()
for o in list(bpy.context.scene.objects):
    if o.type != "MESH":
        bpy.data.objects.remove(o, do_unlink=True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.separate(type="LOOSE")
bpy.ops.object.mode_set(mode="OBJECT")


def caja(obs):
    vs = [o.matrix_world @ v.co for o in obs for v in o.data.vertices]
    return Vector([min(v[i] for v in vs) for i in range(3)]), Vector([max(v[i] for v in vs) for i in range(3)])


partes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
grupos = {"palanca_base": [], "palanca_mango": [], "engranaje_grande": [], "engranaje_chico": []}
izq = []
for o in partes:
    mn, mx = caja([o])
    cx = (mn.x + mx.x) / 2
    if cx < -0.2:
        izq.append(o)
    elif cx < 0.28:
        grupos["engranaje_grande"].append(o)
    else:
        grupos["engranaje_chico"].append(o)
# el mango: la parte de la palanca que llega más alto (el pomo)
mango = max(izq, key=lambda o: caja([o])[1].z)
grupos["palanca_mango"].append(mango)
grupos["palanca_base"] = [o for o in izq if o != mango]

# eje de la palanca: media de los vértices más bajos del mango (donde entra en la placa)
vs = sorted([mango.matrix_world @ v.co for v in mango.data.vertices], key=lambda v: v.z)
bajos = vs[: max(8, len(vs) // 25)]
pivote = sum(bajos, Vector()) / len(bajos)
print("PIVOTE", tuple(round(x, 4) for x in pivote))

# material común con las cuatro texturas
m = bpy.data.materials.new("engranajes")
m.use_nodes = True
nt = m.node_tree
bsdf = nt.nodes["Principled BSDF"]
def imagen(nombre, color=True):
    n = nt.nodes.new("ShaderNodeTexImage")
    n.image = bpy.data.images.load(os.path.join(TEX, nombre))
    if not color:
        n.image.colorspace_settings.name = "Non-Color"
    return n
nt.links.new(imagen("engranajes_color.jpg").outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(imagen("engranajes_roughness.png", False).outputs["Color"], bsdf.inputs["Roughness"])
nt.links.new(imagen("engranajes_metallic.png", False).outputs["Color"], bsdf.inputs["Metallic"])
nm = nt.nodes.new("ShaderNodeNormalMap")
nt.links.new(imagen("engranajes_normal.png", False).outputs["Color"], nm.inputs["Color"])
nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

os.makedirs(SALIDA, exist_ok=True)
for nombre, obs in grupos.items():
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = nombre
    me = ob.data
    me.materials.clear()
    me.materials.append(m)
    mn, mx = caja([ob])
    if nombre == "palanca_base":
        o0 = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    elif nombre == "palanca_mango":
        o0 = pivote
    else:
        o0 = (mn + mx) / 2
    me.transform(Matrix.Translation(-o0))
    me.transform(Matrix.Scale(ESCALA, 4))
    ob.location = (0, 0, 0)
    mn, mx = caja([ob])
    print("PIEZA", nombre, "caja", tuple(round(x, 3) for x in mn), tuple(round(x, 3) for x in mx), "tris", sum(len(p.vertices) - 2 for p in me.polygons))
    if nombre == "palanca_base":
        print("PIVOTE_EN_BASE", tuple(round(x, 4) for x in (pivote - o0) * ESCALA))
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SALIDA, nombre + ".gltf"), use_selection=True, export_format="GLTF_SEPARATE",
                              export_yup=True, export_image_format="AUTO")
print("LISTO")
