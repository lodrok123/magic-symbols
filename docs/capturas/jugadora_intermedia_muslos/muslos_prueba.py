"""PRUEBA (no toca el juego): jugadora_intermedia con muslos y cadera más anchos, render de frente, tres cuartos y lado, antes y después.
Campo: (1) cadera: x se abre por h(z) alrededor del centro; (2) muslo: la sección se ensancha por g(z) alrededor del eje de la pierna (hacia dentro solo
el 30 %). Alturas en fracción del alto."""
import bpy, sys, math
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
glb, carpeta, K_MUSLO, K_CADERA = a[0], a[1], float(a[2]), float(a[3])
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
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)

def rampa(z, puntos):
    if z <= puntos[0][0]:
        return puntos[0][1]
    for (za, va), (zb, vb) in zip(puntos, puntos[1:]):
        if z <= zb:
            return va + (vb - va) * suave((z - za) / (zb - za))
    return puntos[-1][1]

H_CADERA = [(0.42, 1.0), (0.50, K_CADERA), (0.54, K_CADERA), (0.62, 1.0)]
G_MUSLO = [(0.31, 1.0), (0.39, K_MUSLO), (0.45, K_MUSLO), (0.53, 1.0)]

def peso(v, sub):
    return sum(g.weight for g in v.groups if g.group in nom and sub in nom[g.group])

# eje de cada pierna por bandas (centro de la sección del lado), con la malla original
ejes = {}
for lado in (1, -1):
    for i in range(25, 60):
        z0 = i / 100
        s = [v.co for v in me.vertices if z0 * H <= v.co.z < (z0 + 0.01) * H and v.co.x * lado > 0.003 * H and peso(v, "Arm") + peso(v, "Hand") < 0.2]
        if s:
            ejes[(lado, i)] = ((max(p.x for p in s) + min(p.x for p in s)) / 2, (max(p.y for p in s) + min(p.y for p in s)) / 2)

def foto(nombre, cam):
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 600, 900
    sc.render.filepath = f"{carpeta}/{nombre}.png"
    bpy.ops.render.render(write_still=True)

def camara(nombre, pos, mira, tam):
    cd = bpy.data.cameras.new(nombre); cd.type = "ORTHO"; cd.ortho_scale = tam
    c = bpy.data.objects.new(nombre, cd); bpy.context.scene.collection.objects.link(c)
    c.location = pos; c.rotation_euler = (Vector(mira) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    return c

m = 0.5 * H
cams = {"frente": camara("f", (0, -6, m), (0, 0, m), 1.15 * H), "tres": camara("t", (-4.2, -4.2, m), (0, 0, m), 1.15 * H),
        "lado": camara("l", (6, 0, m), (0, 0, m), 1.15 * H)}
for n, c in cams.items():
    foto(f"{n}_antes", c)

for v in me.vertices:
    if peso(v, "Arm") + peso(v, "Hand") > 0.2:
        continue
    zr = v.co.z / H
    g = rampa(zr, G_MUSLO)
    lado = 1 if v.co.x > 0 else -1
    e = ejes.get((lado, int(zr * 100)))
    if g != 1.0 and e is not None and peso(v, "UpLeg") > 0.3:
        dx, dy = v.co.x - e[0], v.co.y - e[1]
        hacia_dentro = dx * lado < 0
        v.co.x = e[0] + dx * (1 + (g - 1) * (0.3 if hacia_dentro else 1.0))
        v.co.y = e[1] + dy * g
    v.co.x *= rampa(zr, H_CADERA)
me.update()
for n, c in cams.items():
    foto(f"{n}_despues", c)
print("PRUEBA hecha", K_MUSLO, K_CADERA)
