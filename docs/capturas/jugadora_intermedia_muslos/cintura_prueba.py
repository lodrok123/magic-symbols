"""PRUEBA (no toca el juego): cintura más ancha sobre el cuerpo del juego (ya con muslos, cadera y espinilla). x se abre por c(z) desde el centro
(y algo de fondo, ×(1 + (c−1)·0,4)), sin brazos. Render frente / tres cuartos / lado y medidas de cintura y cadera."""
import bpy, sys
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
glb, carpeta, etiqueta, K = a[0], a[1], a[2], float(a[3])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
for o in list(bpy.data.objects):
    if o.type == "MESH" and "Icosphere" in o.name:
        bpy.data.objects.remove(o)
obj = next(o for o in bpy.data.objects if o.type == "MESH")
me = obj.data
H = max(v.co.z for v in me.vertices)
nom = {g.index: g.name for g in obj.vertex_groups}

def suave(t):
    t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)

def rampa(z, ps):
    if z <= ps[0][0]: return ps[0][1]
    for (za, va), (zb, vb) in zip(ps, ps[1:]):
        if z <= zb: return va + (vb - va) * suave((z - za) / (zb - za))
    return ps[-1][1]

C = [(0.53, 1.0), (0.59, K), (0.65, K), (0.72, 1.0)]
brazo = [sum(g.weight for g in v.groups if g.group in nom and any(k in nom[g.group] for k in ("Arm", "Hand"))) for v in me.vertices]
for v, b in zip(me.vertices, brazo):
    f = 1.0 - suave(b / 0.2)
    c = rampa(v.co.z / H, C)
    v.co.x *= 1 + (c - 1) * f
    v.co.y *= 1 + (c - 1) * 0.4 * f
me.update()

# medidas por cortes (sin brazos)
P = [v.co.copy() for v in me.vertices]
ar = [(e.vertices[0], e.vertices[1]) for e in me.edges]
def ancho(z):
    zz = z * H; xs = []
    for i, j in ar:
        if max(brazo[i], brazo[j]) > 0.2: continue
        pa, pb = P[i], P[j]
        if (pa.z - zz) * (pb.z - zz) > 0 or pa.z == pb.z: continue
        t = (zz - pa.z) / (pb.z - pa.z); xs.append(pa.x + (pb.x - pa.x) * t)
    return (max(xs) - min(xs)) / H if xs else 0
cint = min(ancho(z / 100) for z in range(58, 67))
cad = max(ancho(z / 100) for z in range(42, 52))
print("MEDIDA %s cintura %.3f cadera %.3f cadera/cintura %.2f" % (etiqueta, cint, cad, cad / cint))

def camara(n, pos, mira, tam):
    cd = bpy.data.cameras.new(n); cd.type = "ORTHO"; cd.ortho_scale = tam
    c = bpy.data.objects.new(n, cd); bpy.context.scene.collection.objects.link(c)
    c.location = pos; c.rotation_euler = (Vector(mira) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    return c
m = 0.5 * H
for n, pos in (("frente", (0, -6, m)), ("tres", (-4.2, -4.2, m)), ("lado", (6, 0, m))):
    sc = bpy.context.scene
    sc.camera = camara(n, pos, (0, 0, m), 1.15 * H)
    sc.render.engine = "BLENDER_WORKBENCH"; sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 600, 900
    sc.render.filepath = f"{carpeta}/{n}_{etiqueta}.png"
    bpy.ops.render.render(write_still=True)
