# Mide el antebrazo izquierdo de un personaje con esqueleto Mixamo (para encajar el Brazal del Resguardo, 9/12/2026).
# Da, en unidades del modelo y en el espacio del hueso LeftForeArm (+Y = hacia la mano): el largo del antebrazo y, a varias alturas,
# el centro y el radio de la sección de la piel (vértices con peso en LeftForeArm o LeftHand).
#   blender --background --factory-startup --python medir_antebrazo.py -- <personaje.glb>
import sys, math, bpy
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
bpy.ops.import_scene.gltf(filepath=a[0])
arm = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"][0]
bones = arm.data.bones
def hueso(fin):
    for b in bones:
        if b.name == fin or b.name.endswith(":" + fin) or b.name.endswith("_" + fin):
            return b
fa, mano = hueso("LeftForeArm"), hueso("LeftHand")
M = arm.matrix_world
cab = M @ fa.head_local
pun = M @ mano.head_local
eje = (pun - cab)
largo = eje.length
eje.normalize()
print("ANTEBRAZO largo", round(largo, 4), "codo", tuple(round(x, 4) for x in cab), "muñeca", tuple(round(x, 4) for x in pun))
mf = fa.matrix_local.to_3x3()
print("EJES del hueso en el mundo (reposo): X", tuple(round(x, 3) for x in (M.to_3x3() @ mf).col[0]), "Y", tuple(round(x, 3) for x in (M.to_3x3() @ mf).col[1]), "Z", tuple(round(x, 3) for x in (M.to_3x3() @ mf).col[2]))
alto_total = 0
for o in bpy.context.scene.objects:
    if o.type != "MESH":
        continue
    zs = [(o.matrix_world @ v.co).z for v in o.data.vertices]
    alto_total = max(alto_total, max(zs) - min(zs))
    gi = {g.index: g.name for g in o.vertex_groups}
    pts = []
    for v in o.data.vertices:
        w = sum(g.weight for g in v.groups if gi.get(g.group, "").endswith(("LeftForeArm", "LeftHand")) and g.weight > 0.3)
        if w > 0.3:
            pts.append(o.matrix_world @ v.co)
    print("MALLA", o.name, "vértices del antebrazo/mano", len(pts))
    for t in (0.55, 0.65, 0.75, 0.85, 0.95, 1.0):
        c = cab + eje * (largo * t)
        sec = [p for p in pts if abs((p - c).dot(eje)) < 0.006]
        if not sec:
            continue
        cen = sum(sec, Vector()) / len(sec)
        rs = [((p - cen) - eje * (p - cen).dot(eje)).length for p in sec]
        print("  a %.2f del codo: centro" % t, tuple(round(x, 4) for x in cen), "radio medio", round(sum(rs) / len(rs), 4), "máx", round(max(rs), 4), "n", len(sec))
print("ALTO", round(alto_total, 3))
