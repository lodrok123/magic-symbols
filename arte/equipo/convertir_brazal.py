# Brazal del Resguardo (Meshy «Moonstone Bracer», 9/12/2026): FBX + PNG → arte/equipo/brazal_resguardo.glb.
# - Une las mallas y hornea transformaciones.
# - Orienta: el EJE DEL TUBO (el agujero por donde pasa el brazo) a lo largo de +Y en Godot, centrado en el origen;
#   la PIEDRA hacia +Z en Godot (−Y en Blender). El eje se mide (la dimensión en la que el tubo es hueco) y la piedra se
#   detecta por el color de la textura (blanco azulado claro y poco saturado).
# - Parte la malla en dos materiales: «brazal» (cuero y bronce) y «piedra» (la gema), para teñirla y encenderla en el juego.
# - Escala: LARGO (a lo largo del eje) = el argumento largo_u, en unidades del modelo de la jugadora (1,7 de alto).
#   blender --background --factory-startup --python convertir_brazal.py -- <carpeta del fbx> <salida.glb> [<carpeta de fotos>] [largo_u]
import os, sys, math, bpy, bmesh
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
ORIGEN, SALIDA = a[0], a[1]
FOTOS = a[2] if len(a) > 2 else ""
LARGO = float(a[3]) if len(a) > 3 else 0.0

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
fbx = [f for f in os.listdir(ORIGEN) if f.lower().endswith(".fbx")][0]
bpy.ops.import_scene.fbx(filepath=os.path.join(ORIGEN, fbx))
mallas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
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
ob.name = "brazal_resguardo"
me = ob.data


def caja():
    xs = [v.co for v in me.vertices]
    mn = Vector((min(p.x for p in xs), min(p.y for p in xs), min(p.z for p in xs)))
    mx = Vector((max(p.x for p in xs), max(p.y for p in xs), max(p.z for p in xs)))
    return mn, mx


mn, mx = caja()
print("CAJA ORIGINAL", tuple(round(x, 3) for x in mn), tuple(round(x, 3) for x in mx), "verts", len(me.vertices), "tris", sum(len(p.vertices) - 2 for p in me.polygons))
me.transform(Matrix.Translation(-(mn + mx) / 2))

# --- textura de color, para detectar la piedra ---
pngs = {f: os.path.join(ORIGEN, f) for f in os.listdir(ORIGEN) if f.lower().endswith(".png")}
def tex(sufijo):
    for f, r in pngs.items():
        base = f[:-4]
        if (sufijo == "" and base.endswith("_texture")) or (sufijo and base.endswith(sufijo)):
            return r
    return None
img_color = bpy.data.images.load(tex(""))
W, H = img_color.size
px = list(img_color.pixels)


def muestra(uv):
    x = min(W - 1, max(0, int((uv.x % 1.0) * W)))
    y = min(H - 1, max(0, int((uv.y % 1.0) * H)))
    i = (y * W + x) * 4
    return px[i], px[i + 1], px[i + 2]


def es_piedra(c):
    r, g, b = c
    mx_, mn_ = max(c), min(c)
    luz = (r + g + b) / 3
    sat = (mx_ - mn_) / max(mx_, 1e-6)
    return luz > 0.55 and sat < 0.28 and b >= r - 0.02


bm = bmesh.new()
bm.from_mesh(me)
uvl = bm.loops.layers.uv.active
piedra = set()
for f in bm.faces:
    votos = sum(1 for l in f.loops if es_piedra(muestra(l[uvl].uv)))
    if votos * 2 > len(f.loops):
        piedra.add(f.index)
# quedarse con la mancha de piedra más grande (por conectividad), para no coger brillos del bronce
bm.faces.ensure_lookup_table()
vistas = set()
grupos = []
for i in piedra:
    if i in vistas:
        continue
    pila, g = [i], []
    vistas.add(i)
    while pila:
        k = pila.pop()
        g.append(k)
        for e in bm.faces[k].edges:
            for f2 in e.link_faces:
                if f2.index in piedra and f2.index not in vistas:
                    vistas.add(f2.index)
                    pila.append(f2.index)
    grupos.append(g)
grupos.sort(key=len, reverse=True)
print("MANCHAS DE PIEDRA", [len(g) for g in grupos[:6]])
gema = set(grupos[0]) if grupos else set()
# cerrar huecos: caras rodeadas de piedra
for _ in range(2):
    nuevas = set()
    for f in bm.faces:
        if f.index in gema:
            continue
        vec = [f2.index for e in f.edges for f2 in e.link_faces if f2 != f]
        if vec and sum(1 for v in vec if v in gema) * 3 >= len(vec) * 2:
            nuevas.add(f.index)
    gema |= nuevas
centro_gema = Vector()
for i in gema:
    centro_gema += bm.faces[i].calc_center_median()
centro_gema /= max(len(gema), 1)
print("CARAS PIEDRA", len(gema), "de", len(bm.faces), "centro", tuple(round(x, 3) for x in centro_gema))

# --- eje del tubo: la dirección (de las tres de la caja) en la que el centro está VACÍO ---
co = [v.co.copy() for v in bm.verts]
mn, mx = caja()
tam = mx - mn
mejor, mejor_eje = -1, 0
for eje in range(3):
    o1, o2 = [k for k in range(3) if k != eje]
    r = 0.18 * min(tam[o1], tam[o2])
    dentro = sum(1 for p in co if abs(p[o1]) < r and abs(p[o2]) < r)
    hueco = 1.0 - dentro / len(co)
    print("EJE", "XYZ"[eje], "vértices cerca del centro", dentro)
    if hueco > mejor:
        mejor, mejor_eje = hueco, eje
print("EJE DEL TUBO", "XYZ"[mejor_eje], "largo", round(tam[mejor_eje], 3))

# girar: eje del tubo → Z de Blender (= +Y de Godot); piedra → −Y de Blender (= +Z de Godot)
eje_v = Vector((0, 0, 0)); eje_v[mejor_eje] = 1.0
R1 = eje_v.rotation_difference(Vector((0, 0, 1))).to_matrix().to_4x4()
bm.transform(R1)
cg = R1 @ centro_gema
ang = math.atan2(cg.x, -cg.y)          # llevar (cg.x, cg.y) a (0, −r)
R2 = Matrix.Rotation(ang, 4, "Z")
bm.transform(R2)

# Las bocas del tubo vienen tapadas (Meshy cierra la malla). No se quitan: quitarlas abría agujeros en la pared (probado el 9/12).
# Con el radio interior del tamaño del antebrazo, las tapas quedan dentro del brazo y no se ven.

# --- la piedra, por GEOMETRÍA: la mancha de color da el centro y el óvalo; dentro del óvalo, hacia fuera y que no sea bronce ---
bm.to_mesh(me)
mn, mx = caja()
me.transform(Matrix.Translation(-(mn + mx) / 2))
mn, mx = caja()
bm.free()
bm = bmesh.new(); bm.from_mesh(me)
uvl = bm.loops.layers.uv.active
bm.faces.ensure_lookup_table()
col = []
for f in bm.faces:
    cs = [muestra(l[uvl].uv) for l in f.loops]
    col.append(tuple(sum(c[k] for c in cs) / len(cs) for k in range(3)))
semilla = [f for f in bm.faces if es_piedra(col[f.index]) and f.calc_center_median().y < 0]
# la mancha más grande del lado de la piedra
def isla_principal(indices):
    pendientes = set(indices)
    mayor = set()
    while pendientes:
        pila = [pendientes.pop()]
        isla = set(pila)
        while pila:
            for arista in bm.faces[pila.pop()].edges:
                for vecina in arista.link_faces:
                    if vecina.index in pendientes:
                        pendientes.remove(vecina.index)
                        isla.add(vecina.index)
                        pila.append(vecina.index)
        if len(isla) > len(mayor):
            mayor = isla
    if not mayor:
        raise ValueError("No se encontró la piedra central del brazal")
    return mayor


ps = [bm.faces[i].calc_center_median() for i in isla_principal(f.index for f in semilla)]
cx = sum(p.x for p in ps) / len(ps); cz = sum(p.z for p in ps) / len(ps)
ax = max(abs(p.x - cx) for p in ps) * 1.12; az = max(abs(p.z - cz) for p in ps) * 1.12
ymax = max(p.y for p in ps)


def bronce(c):
    r, g, b = c
    return r > b + 0.12 and r > 0.35


gema = set()
for f in bm.faces:
    p = f.calc_center_median()
    if p.y > ymax + 0.02:
        continue
    if ((p.x - cx) / ax) ** 2 + ((p.z - cz) / az) ** 2 > 1.0:
        continue
    if bronce(col[f.index]):
        continue
    gema.add(f.index)
# El óvalo también alcanza facetas de los cristales laterales y el interior.
# Solo la superficie continua del cabujón debe recibir el tinte de las esencias.
gema = isla_principal(gema)
print("PIEDRA: óvalo", round(ax, 3), round(az, 3), "centro", round(cx, 3), round(cz, 3), "caras", len(gema))
bm.to_mesh(me)
if LARGO > 0:
    me.transform(Matrix.Scale(LARGO / max(mx.z - mn.z, 1e-6), 4))
mn, mx = caja()
print("CAJA FINAL (Blender, Z = eje del tubo, −Y = piedra)", tuple(round(x, 4) for x in mn), tuple(round(x, 4) for x in mx))

# radio interior del tubo (el hueco), a media altura
bm2 = bmesh.new(); bm2.from_mesh(me)
radios = sorted(math.hypot(v.co.x, v.co.y) for v in bm2.verts if abs(v.co.z) < 0.15 * (mx.z - mn.z))
print("RADIO INTERIOR (percentil 3)", round(radios[int(len(radios) * 0.03)], 4), "EXTERIOR", round(radios[-1], 4))
bm2.free()


def material(nombre, emite):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    c = nt.nodes.new("ShaderNodeTexImage"); c.image = img_color
    nt.links.new(c.outputs["Color"], bsdf.inputs["Base Color"])
    if tex("_roughness"):
        r = nt.nodes.new("ShaderNodeTexImage"); r.image = bpy.data.images.load(tex("_roughness")); r.image.colorspace_settings.name = "Non-Color"
        nt.links.new(r.outputs["Color"], bsdf.inputs["Roughness"])
    if tex("_metallic") and not emite:
        mt = nt.nodes.new("ShaderNodeTexImage"); mt.image = bpy.data.images.load(tex("_metallic")); mt.image.colorspace_settings.name = "Non-Color"
        nt.links.new(mt.outputs["Color"], bsdf.inputs["Metallic"])
    if tex("_normal"):
        n = nt.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(tex("_normal")); n.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(n.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


me.materials.clear()
me.materials.append(material("brazal", False))
me.materials.append(material("piedra", True))
for p in me.polygons:
    p.material_index = 1 if p.index in gema else 0
bm.free()

# texturas a 1024, como las demás piezas de equipo (el brazal se ve pequeño)
for im in bpy.data.images:
    if im.size[0] > 1024:
        im.scale(1024, 1024)
os.makedirs(os.path.dirname(SALIDA), exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=SALIDA, use_selection=True, export_format="GLB", export_yup=True)
print("GLB", SALIDA, os.path.getsize(SALIDA))

if FOTOS:
    os.makedirs(FOTOS, exist_ok=True)
    # la piedra en magenta en una copia, para ver qué se ha detectado
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
    sc.render.resolution_x, sc.render.resolution_y = 700, 700
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.4, 0.4, 0.42, 1); sc.world = w
    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); sc.collection.objects.link(sol)
    sol.rotation_euler = (math.radians(40), 0, math.radians(-30)); sol.data.energy = 3.0
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    tam = max(mx - mn)
    vistas_cam = (("frente_piedra", (0, -1, 0.2)), ("lado", (1, 0, 0.2)), ("eje", (0, -0.05, 1)))
    for marcar in (False, True):
        if marcar:
            mg = bpy.data.materials.new("marca"); mg.use_nodes = True
            mg.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (1, 0, 1, 1)
            me.materials[1] = mg
        for nombre, d in vistas_cam:
            cam.location = Vector(d).normalized() * tam * 2.2
            cam.rotation_euler = (Vector((0, 0, 0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = os.path.join(FOTOS, "brazal_%s%s.png" % (nombre, "_marca" if marcar else ""))
            bpy.ops.render.render(write_still=True)
print("LISTO")
