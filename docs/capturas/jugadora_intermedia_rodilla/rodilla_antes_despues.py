"""Rodilla de jugadora_intermedia: pesos actuales frente a pesos con la mezcla muslo/espinilla estrechada (solo para ver; no guarda el GLB)."""
import bpy, sys, math
from mathutils import Vector, Quaternion
a = sys.argv[sys.argv.index("--") + 1:]
glb, carpeta, banda = a[0], a[1], float(a[2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
for o in list(bpy.data.objects):
    if "Icosphere" in o.name:
        bpy.data.objects.remove(o)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
malla = next(o for o in bpy.data.objects if o.type == "MESH")
pre = "mixamorig_" if "mixamorig_Hips" in rig.pose.bones else "mixamorig:"
H = 1.7

def cam(nombre, pos, mira, tam):
    cd = bpy.data.cameras.new(nombre); cd.type = "ORTHO"; cd.ortho_scale = tam
    c = bpy.data.objects.new(nombre, cd); bpy.context.scene.collection.objects.link(c)
    c.location = pos; c.rotation_euler = (Vector(mira) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    return c

def foto(ruta, c):
    sc = bpy.context.scene; sc.camera = c
    sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x = 700; sc.render.resolution_y = 700; sc.render.filepath = ruta
    bpy.ops.render.render(write_still=True)

def girar(hueso, eje, grados):
    pb = rig.pose.bones[hueso]; bpy.context.view_layer.update()
    m = (rig.matrix_world @ pb.matrix).to_3x3().normalized()
    pb.rotation_mode = "QUATERNION"
    pb.rotation_quaternion = pb.rotation_quaternion @ Quaternion(m.inverted() @ Vector(eje), math.radians(grados))

def reposo():
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = Quaternion()

lado = cam("lado", (6, 0, 0.42 * H), (0, 0, 0.42 * H), 0.75 * H)
frente = cam("frente", (0, -6, 0.32 * H), (0, 0, 0.32 * H), 0.55 * H)

def poses(etq):
    for grados_muslo, grados_rodilla, nombre in ((80, -90, "90"), (30, -50, "50")):
        reposo()
        girar(pre + "LeftUpLeg", (1, 0, 0), grados_muslo)
        girar(pre + "LeftLeg", (1, 0, 0), grados_rodilla)
        foto(f"{carpeta}/rodilla_{nombre}_lado_{etq}.png", lado)
        foto(f"{carpeta}/rodilla_{nombre}_frente_{etq}.png", frente)
    reposo()

poses("actual")

# estrechar la mezcla: alrededor de la altura del hueso Leg, ± banda (en fracción del alto)
kz = {s: (rig.matrix_world @ rig.data.bones[pre + s + "Leg"].head_local).z for s in ("Left", "Right")}
grupos = {g.name: g for g in malla.vertex_groups}
tocados = 0
for v in malla.data.vertices:
    z = (malla.matrix_world @ v.co).z
    for s in ("Left", "Right"):
        up, lg = grupos[pre + s + "UpLeg"], grupos[pre + s + "Leg"]
        wu = next((g.weight for g in v.groups if g.group == up.index), 0.0)
        wl = next((g.weight for g in v.groups if g.group == lg.index), 0.0)
        tot = wu + wl
        if tot < 0.02 or not (0.12 * H < z < 0.45 * H):
            continue
        t = (kz[s] + banda * H - z) / (2 * banda * H)   # 0 arriba de la banda (muslo) … 1 abajo (espinilla)
        t = min(1.0, max(0.0, t)); t = t * t * (3 - 2 * t)
        up.add([v.index], tot * (1 - t), "REPLACE"); lg.add([v.index], tot * t, "REPLACE")
        tocados += 1
print("vertices tocados", tocados)
poses("estrecha")
