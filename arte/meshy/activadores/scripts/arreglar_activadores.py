# Activadores de las ruinas (Meshy, 3/12/2026): separa los cuatro GLB de Pablo en piezas, los arregla donde no se parecían a su
# referencia (`conceptos/`) y los deja en `piezas/`, con el origen en el CENTRO DE LA BASE y el frente hacia -Y de Blender (+Z en Godot).
# Escala: la de Meshy (1 u de ancho); el juego la encaja con escala UNIFORME (nunca se estira).
#
#   blender --background --factory-startup --python arreglar_activadores.py -- <carpeta activadores> [<carpeta de renders>]
#
# Arreglos:
#   · braseros: el tercero salió con DOS muescas: se le talla la tercera (booleana con el mismo alto y hondo que las suyas). La piedra
#     salía casi blanca: se tiñe hacia el gris lila de las ruinas (solo los píxeles claros: el hierro y el musgo no cambian).
#   · campana: la campana (con su cadena y su badajo) se separa del pórtico para que pueda balancearse; su origen es el gancho.
#   · losas y torno: tal cual (se parecen a su referencia); solo se separan y se centran.
import sys, os, math, bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "..", "trampas", "scripts"))
import comun as C

args = sys.argv[sys.argv.index("--") + 1:]
RAIZ = args[0]
RENDERS = args[1] if len(args) > 1 else ""
ORIG = os.path.join(RAIZ, "originales")
PIEZAS = os.path.join(RAIZ, "piezas")
os.makedirs(PIEZAS, exist_ok=True)


def partir(o, regla, nombre):
    """Copia de `o` con solo las caras cuyo centro cumple `regla(centro)`."""
    n = C.copiar(o)
    n.name = nombre
    bm = bmesh.new()
    bm.from_mesh(n.data)
    fuera = [f for f in bm.faces if not regla(f.calc_center_median())]
    bmesh.ops.delete(bm, geom=fuera, context="FACES")
    bm.to_mesh(n.data)
    bm.free()
    return n


def base_de(obs):
    mn, mx = C.caja_de(obs)
    return Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z)), mx - mn


def centrar(ob, punto):
    ob.data.transform(Matrix.Translation(-punto))


def exportar(obs, nombre):
    for ob in bpy.context.scene.objects:
        ob.select_set(ob in obs)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(PIEZAS, nombre + ".glb"), export_format="GLB", use_selection=True,
                              export_apply=True, export_image_format="JPEG", export_jpeg_quality=88)
    mn, mx = C.caja_de(obs)
    print("PIEZA %s tam (X, Y, alto Z) = %s" % (nombre, tuple(round(v, 3) for v in mx - mn)))


def foto(obs, nombre):
    if not RENDERS:
        return
    for ob in bpy.context.scene.objects:
        if ob.type == "MESH":
            ob.hide_render = ob not in obs
    mn, mx = C.caja_de(obs)
    C.render(os.path.join(RENDERS, nombre), (mn + mx) / 2, max(mx - mn) * 1.4,
             vistas=(("frente", (0.25, -1, 0.45)), ("juego", (0.0, -0.75, 1.0))))


def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


# 3/12 (Pablo: «armoniza los colores para que no destaquen con el mapa»). Medido en el juego (RuinasCompactas): el suelo de las ruinas es
# gris NEUTRO (~66, 65, 68 de 255) y la piedra de Meshy tiraba a lila (azul 25-30 puntos por encima: 86, 82, 110) y algo más clara.
# La piedra se lleva a ese gris (sin nada del lila) y baja un 15 % de brillo: se sigue leyendo sobre el suelo sin saltar.
# Solo cambia lo que es piedra lila o malva (azul por encima del verde; las losas salieron malva): bronce, cuerda, madera, hierro y musgo no se tocan.
NEUTRO = np.array([1.04, 1.0, 0.88], dtype=np.float32)    # gris algo cálido: la luz de las ruinas es fría (con 1, 0,99, 1,03 salía azulada: 68, 70, 90)
LILA_QUEDA = 0.0
BRILLO_PIEDRA = 0.85


def armonizar(img):
    px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
    rgb = px[:, :3]
    lum = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    # lila o malva: el azul por encima del verde y el rojo no muy por encima del azul (el bronce, la cuerda y el musgo no lo cumplen)
    lila = np.clip((rgb[:, 2] - rgb[:, 1]) / 0.03, 0.0, 1.0) * np.clip((rgb[:, 2] - rgb[:, 0] + 0.04) / 0.04, 0.0, 1.0)
    gris = lum[:, None] * NEUTRO[None, :]
    nuevo = gris + (rgb - gris) * LILA_QUEDA
    nuevo = nuevo * BRILLO_PIEDRA
    rgb[:] = rgb * (1.0 - lila[:, None]) + nuevo * lila[:, None]
    img.pixels[:] = np.clip(px, 0.0, 1.0).ravel()
    img.pack()
    print("ARMONIZADA", img.name, "píxeles de piedra lila: %.0f %%" % (100.0 * float((lila > 0.5).mean())))


def armonizar_todo():
    for i in bpy.data.images:
        if i.size[0] > 0:
            armonizar(i)


# ---------------------------------------------------------------- campana
o = C.importar(os.path.join(ORIG, "campana_meshy.glb"))
armonizar_todo()
ES_CAMPANA = lambda c: abs(c.x) < 0.2 and c.z < 0.262
portico = partir(o, lambda c: not ES_CAMPANA(c), "portico")
campana = partir(o, ES_CAMPANA, "campana")
C.borrar([o])
b, _ = base_de([portico])
mnc, mxc = C.caja(campana)
gancho = Vector(((mnc.x + mxc.x) / 2, (mnc.y + mxc.y) / 2, mxc.z))
centrar(portico, b)
centrar(campana, gancho)                     # la campana cuelga de su origen: girarla sobre X la balancea
campana.location = gancho - b
foto([portico, campana], "campana")
exportar([portico, campana], "campana_portico")
print("GANCHO (sobre la base) =", tuple(round(v, 3) for v in gancho - b))

# ---------------------------------------------------------------- losas
limpiar()
o = C.importar(os.path.join(ORIG, "losas_meshy.glb"))
armonizar_todo()
# Unas caras sueltas casi negras (tres triangulitos junto al talón derecho y la punta abierta de un listón del marco): toman el color
# de la piedra de al lado (el UV del centro de la losa pequeña).
img = [i for i in bpy.data.images if i.size[0] > 0][0]
W, H = img.size
px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)
uvl = o.data.uv_layers.active.data
def _color(uv):
    return px[min(H - 1, max(0, int(uv[1] * H))), min(W - 1, max(0, int(uv[0] * W))), :3]
centro = min((p for p in o.data.polygons if p.normal.z > 0.9), key=lambda p: (p.center - Vector((0.33, -0.03, 0.01))).length)
uv_piedra = Vector(uvl[centro.loop_indices[0]].uv)
negras = 0
for p in o.data.polygons:
    uvm = sum((Vector(uvl[li].uv) for li in p.loop_indices), Vector((0.0, 0.0))) / len(p.loop_indices)
    if float(np.dot(_color(uvm), [0.299, 0.587, 0.114])) < 0.12:
        negras += 1
        for li in p.loop_indices:
            uvl[li].uv = uv_piedra
print("LOSAS caras negras repintadas:", negras)
# Las manchas del talón son caras DEL REVÉS que asoman en la cara de arriba (se ven pero miran hacia dentro), unas debajo de otras:
# se quitan las que alcanzan los rayos desde arriba y desde la cámara del juego, hasta que no quede ninguna.
for vuelta in range(8):
    o.data.update()
    dg = bpy.context.evaluated_depsgraph_get()
    reves = set()
    for D in (Vector((0.0, 0.0, -1.0)), Vector((0.0, 0.75, -1.0)).normalized()):
        for i in range(700):
            for j in range(440):
                x = -0.5 + i * 0.00143; y = -0.33 + j * 0.0015
                ok, _, _, idx, _, _ = bpy.context.scene.ray_cast(dg, Vector((x, y, 0.0)) - D, D)
                if ok and o.data.polygons[idx].normal.dot(D) > 0.0:
                    reves.add(idx)
    if not reves:
        break
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[k] for k in reves], context="FACES")
    bm.to_mesh(o.data); bm.free()
    print("LOSAS vuelta", vuelta, "caras del revés quitadas:", len(reves))
for nombre, regla in (("losa_peso", lambda c: c.x < 0.08), ("losa_pisar", lambda c: c.x > 0.1)):
    p = partir(o, regla, nombre)
    b, _ = base_de([p])
    centrar(p, b)
    p.hide_set(False)
    foto([p], nombre)
    exportar([p], nombre)
    p.hide_render = True
    bpy.data.objects.remove(p, do_unlink=True)

# ---------------------------------------------------------------- torno
limpiar()
o = C.importar(os.path.join(ORIG, "torno_meshy.glb"))
armonizar_todo()
o.name = "torno"
b, _ = base_de([o])
centrar(o, b)
foto([o], "torno")
exportar([o], "torno")

# ---------------------------------------------------------------- braseros
limpiar()
o = C.importar(os.path.join(ORIG, "braseros_meshy.glb"))

# 1) La piedra salía casi blanca: se oscurece en gris (solo lo claro y poco saturado) y luego se armoniza como las demás.
img = [i for i in bpy.data.images if i.size[0] > 0][0]
px = np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)
rgb = px[:, :3]
lum = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
sat = rgb.max(1) - rgb.min(1)
peso = np.clip((lum - 0.45) / 0.3, 0.0, 1.0) * np.clip(1.0 - sat / 0.25, 0.0, 1.0)
TINTE = np.array([0.70, 0.675, 0.645], dtype=np.float32)
rgb[:] = rgb * (1.0 - peso[:, None]) + rgb * TINTE[None, :] * peso[:, None]
img.pixels[:] = px.ravel()
img.pack()
armonizar(img)

# 2) El color del fondo de una muesca: el de las caras hundidas del primer brasero (la muesca de z -0.075..-0.04).
me = o.data
uvl = me.uv_layers.active.data
fondo = [p for p in me.polygons if -0.5 < p.center.x < -0.2 and -0.07 < p.center.z < -0.045 and p.normal.y < -0.6 and p.center.y > -0.08]
uv_fondo = Vector((0.0, 0.0))
for p in fondo:
    for li in p.loop_indices:
        uv_fondo += Vector(uvl[li].uv)
uv_fondo /= max(1, sum(len(p.loop_indices) for p in fondo))
print("MUESCA caras de fondo", len(fondo), "uv", tuple(round(v, 3) for v in uv_fondo))

braseros = []
for i, (x0, x1) in enumerate(((-0.55, -0.19), (-0.18, 0.19), (0.19, 0.55))):
    braseros.append(partir(o, lambda c, x0=x0, x1=x1: x0 < c.x < x1, "brasero_muescas_%d" % (i + 1)))
C.borrar([o])

# 3) La tercera muesca del tercero: mismas medidas que las suyas (alto 0,025, hondo 0,03), debajo de la más baja.
b3 = braseros[2]
fr = [p for p in b3.data.polygons if p.normal.y < -0.6 and p.center.z < 0.03]
y_frente = min(p.center.y for p in fr)
hund = [p for p in fr if p.center.y > y_frente + 0.015 and -0.11 < p.center.z < -0.075]
x_m0 = min(min(b3.data.vertices[v].co.x for v in p.vertices) for p in hund)
x_m1 = max(max(b3.data.vertices[v].co.x for v in p.vertices) for p in hund)
print("MUESCA del tercero: frente y=%.3f, x %.3f..%.3f (%d caras)" % (y_frente, x_m0, x_m1, len(hund)))
Z0, Z1 = -0.147, -0.122
bpy.ops.mesh.primitive_cube_add(size=1.0)
corte = bpy.context.active_object
corte.scale = (x_m1 - x_m0, 0.1, Z1 - Z0)
corte.location = ((x_m0 + x_m1) / 2, y_frente + 0.03 - 0.05, (Z0 + Z1) / 2)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
corte.data.materials.append(b3.data.materials[0])
uvc = corte.data.uv_layers[0] if corte.data.uv_layers else corte.data.uv_layers.new()
uvc.name = b3.data.uv_layers.active.name
for d in uvc.data:
    d.uv = uv_fondo
m = b3.modifiers.new("muesca", "BOOLEAN")
m.operation = "DIFFERENCE"
m.object = corte
m.solver = "EXACT"
m.material_mode = "TRANSFER"
bpy.context.view_layer.objects.active = b3
bpy.ops.object.modifier_apply(modifier="muesca")
C.borrar([corte])

for br in braseros:
    b, _ = base_de([br])
    centrar(br, b)
for br in braseros:
    foto([br], br.name)
for br in braseros:
    exportar([br], br.name)
print("HECHO")
