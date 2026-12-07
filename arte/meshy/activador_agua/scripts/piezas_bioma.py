# Activador de agua y surcos de BOSQUE y CUEVA (7/12/2026). Pablo: «haz las versiones de bosque y cueva». Siguen los prompts de
# `arte/meshy/PROMPTS_ACTIVADOR_AGUA.md` (5.2 y 5.3) y `PROMPTS_CONEXIONES.md` (bosque: canaleta de tablas; cueva: surco natural en el
# basalto), pero no salen de Meshy: se MODELAN aquí, con las texturas de los packs que ya están en el repo (Stylescape: madera y corteza;
# Stylescape HD: roca, teñida a basalto o a piedra clara). Se miden con `medir_aa.py`, igual que las de ruinas, y van a `piezas/` con el
# sufijo del bioma (`embudo_bosque.glb`…); `medidas.json` gana sus claves y el juego (`AcueductoMeshy.bioma`) las prefiere a las de ruinas.
#   · bosque: tolva de tablas sobre cuatro patas de tronco con un medio tronco de caño; canaleta de tres tablas (recta y codo); torre de
#     tablas con ataduras, la rendija de delante, la boca de abajo y un engranaje de madera.
#   · cueva: estalagmita de basalto con un cuenco arriba, un reguero por el lado y un labio de roca con canal; losa de basalto con surco
#     (recta y codo); columna de basalto hexagonal con la grieta, cristales verdeazulados, boca de roca y un engranaje de piedra clara; el
#     flotador de piedra pómez (el de ruinas, recoloreado).
# Las piezas que no cambian de bioma (cerrojo, cuenco de fuego, polea, surco en T y puente) son las de ruinas.
#
#   blender --background --factory-startup --python piezas_bioma.py -- [<carpeta de renders>]
import os, sys, math, json, bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix, noise
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun_aa as A
import medir_aa as MA
from medir_aa import r4, t3
C = A.C
g = A.g

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RENDERS = args[0] if args else ""
PIEZAS = os.path.join(A.AQUI, "..", "piezas")
REPO = os.path.normpath(os.path.join(A.AQUI, "..", "..", "..", ".."))
TEX = os.path.join(A.ORIG, "bioma")                    # texturas teñidas (fuera de git: se rehacen aquí)
os.makedirs(TEX, exist_ok=True)
M = {}
noise.seed_set(7)


# ---------------------------------------------------------------------------------------------------------------------
#  Materiales: texturas del repo, recortadas y teñidas
# ---------------------------------------------------------------------------------------------------------------------

def imagen(nombre, ruta, tinte=(1, 1, 1), hacia=None, recorte=None, tam=1024):
    """PNG teñido en originales/bioma/. `recorte` = (x0, y0, x1, y1) en fracciones, desde ARRIBA a la izquierda (como se ve el archivo);
    `hacia` = (color, f): mezcla con ese color."""
    src = bpy.data.images.load(os.path.join(REPO, ruta))
    w, h = src.size
    px = np.empty(w * h * 4, dtype=np.float32)
    src.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)                                       # filas de ABAJO arriba
    if recorte:
        x0, y0, x1, y1 = recorte
        px = px[int(h * (1 - y1)):int(h * (1 - y0)), int(w * x0):int(w * x1)]
    px = px.copy()
    px[..., :3] *= np.array(tinte, dtype=np.float32)
    if hacia:
        col, f = hacia
        px[..., :3] = px[..., :3] * (1 - f) + np.array(col, dtype=np.float32) * f
    px[..., 3] = 1.0
    hh, ww = px.shape[:2]
    im = bpy.data.images.new(nombre, ww, hh)
    im.pixels.foreach_set(np.clip(px, 0, 1).ravel())
    if ww != tam:
        im.scale(tam, tam)
    im.filepath_raw = os.path.join(TEX, nombre + ".png")
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(src)
    return im


def liso(nombre, color):
    im = bpy.data.images.new(nombre, 16, 16)
    im.pixels.foreach_set(np.tile(np.array(list(color) + [1.0], dtype=np.float32), 256))
    im.filepath_raw = os.path.join(TEX, nombre + ".png")
    im.file_format = "PNG"
    im.save()
    return im


def material(nombre, im, rugosidad=0.85, emision=None):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexImage")
    tc.image = im
    nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rugosidad
    bsdf.inputs["Metallic"].default_value = 0.0
    if emision:
        bsdf.inputs["Emission Color"].default_value = list(emision) + [1.0]
        bsdf.inputs["Emission Strength"].default_value = 0.6
    return m


def materiales():
    T = {}
    T["tablas"] = material("tablas_bosque", imagen("tablas_bosque", "arte/stylescape/texturas/T_Wood_D.png", (0.92, 0.88, 0.8), recorte=(0, 0, 0.5, 0.5)))
    T["corteza"] = material("corteza_bosque", imagen("corteza_bosque", "arte/stylescape_hd/texturas/StylescapeHD__T_Bark_D.png", (0.9, 0.9, 0.9)))
    T["cuerda"] = material("cuerda_bosque", liso("cuerda_bosque", (0.62, 0.5, 0.32)))
    T["basalto"] = material("basalto_cueva", imagen("basalto_cueva", "arte/stylescape_hd/texturas/StylescapeHD__T_Rocks_D.png", (0.5, 0.53, 0.6)))
    T["piedra_clara"] = material("piedra_clara_cueva", imagen("piedra_clara_cueva", "arte/stylescape_hd/texturas/StylescapeHD__T_Rocks_D.png", (1.05, 1.02, 0.95), hacia=((0.78, 0.76, 0.7), 0.35)))
    T["cristal"] = material("cristal_cueva", liso("cristal_cueva", (0.22, 0.72, 0.7)), 0.3, emision=(0.15, 0.55, 0.52))
    return T


# ---------------------------------------------------------------------------------------------------------------------
#  Geometría
# ---------------------------------------------------------------------------------------------------------------------

def limpiar():
    for ob in list(bpy.context.scene.objects):
        bpy.data.objects.remove(ob, do_unlink=True)


def objeto(nombre, bm):
    me = bpy.data.meshes.new(nombre)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def caja(nombre, a, b, cortes=0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    a, b = Vector(a), Vector(b)
    for v in bm.verts:
        f = v.co + Vector((0.5, 0.5, 0.5))
        v.co = Vector((a.x + f.x * (b.x - a.x), a.y + f.y * (b.y - a.y), a.z + f.z * (b.z - a.z)))
    if cortes:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cortes, use_grid_fill=True)
    return objeto(nombre, bm)


def prisma(nombre, lados, r1, r2, a, b, eje="Z", centro=(0, 0), giro=0.0, cortes=0):
    """Cono truncado de `lados` caras (r1 en `a`, r2 en `b`) a lo largo de `eje`, con su centro en `centro` (las otras dos coordenadas)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=lados, radius1=r1, radius2=r2, depth=abs(b - a))
    bmesh.ops.rotate(bm, verts=bm.verts[:], cent=(0, 0, 0), matrix=Matrix.Rotation(giro, 3, "Z"))
    if cortes:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cortes, use_grid_fill=True)
    if eje == "X":
        bmesh.ops.rotate(bm, verts=bm.verts[:], cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(90), 3, "Y"))
        bmesh.ops.translate(bm, verts=bm.verts[:], vec=((a + b) / 2, centro[0], centro[1]))
    elif eje == "Y":
        bmesh.ops.rotate(bm, verts=bm.verts[:], cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(-90), 3, "X"))
        bmesh.ops.translate(bm, verts=bm.verts[:], vec=(centro[0], (a + b) / 2, centro[1]))
    else:
        bmesh.ops.translate(bm, verts=bm.verts[:], vec=(centro[0], centro[1], (a + b) / 2))
    return objeto(nombre, bm)


def esfera(nombre, r, centro, escala=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=r)
    for v in bm.verts:
        v.co = Vector((v.co.x * escala[0] + centro[0], v.co.y * escala[1] + centro[1], v.co.z * escala[2] + centro[2]))
    return objeto(nombre, bm)


def booleana(ob, otros, op="DIFFERENCE"):
    for otro in (otros if isinstance(otros, list) else [otros]):
        mod = ob.modifiers.new("b", "BOOLEAN")
        mod.operation = op
        mod.object = otro
        mod.solver = "EXACT"
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        ob.modifiers.clear()
        viejo = ob.data
        ob.data = me
        bpy.data.meshes.remove(viejo)
        bpy.data.objects.remove(otro, do_unlink=True)
    return ob


def girar(obs, ang, eje, centro):
    T = Matrix.Translation(Vector(centro)) @ Matrix.Rotation(ang, 4, eje) @ Matrix.Translation(-Vector(centro))
    for ob in obs:
        C.hornear(ob)
        ob.data.transform(T)


def ruido(ob, amp, escala, filtro=lambda co: True, radial=False):
    for v in ob.data.vertices:
        if not filtro(v.co):
            continue
        n = noise.noise_vector(v.co * escala)
        if radial:
            d = Vector((v.co.x, v.co.y, 0))
            if d.length > 1e-4:
                v.co += d.normalized() * n.x * amp
        else:
            v.co += n * amp


def uv_mundo(ob, mat, escala=1.0, largo=None):
    """UV por proyección desde el lado al que mira cada cara (unidades del mundo × escala). `largo` (0, 1, 2 = x, y, z): ese eje va a lo
    largo de la V de la textura (las vetas de las tablas van a lo largo de la V)."""
    me = ob.data
    me.materials.clear()
    me.materials.append(mat)
    if not me.uv_layers:
        me.uv_layers.new()
    uv = me.uv_layers.active.data
    for p in me.polygons:
        p.material_index = 0
        n = p.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        otros = [i for i in range(3) if i != ax]
        for li in p.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            if largo in otros:
                u_eje = otros[0] if otros[1] == largo else otros[1]
                uv[li].uv = (co[u_eje] * escala, co[largo] * escala)
            else:
                uv[li].uv = (co[otros[0]] * escala, co[otros[1]] * escala)
    return ob


def unir(obs, nombre):
    obs = [o for o in obs if o is not None]
    return obs[0] if len(obs) == 1 else C.unir(obs, nombre)


def engranaje(nombre, centro, radio, grueso, dientes, mat, escala_uv):
    """Rueda dentada de eje X (gira con rotation.x en el juego), con su eje."""
    cx, cy, cz = centro
    disco = prisma(nombre, 24, radio * 0.86, radio * 0.86, cx - grueso / 2, cx + grueso / 2, "X", (cy, cz))
    partes = [disco]
    for k in range(dientes):
        a = 2 * math.pi * k / dientes
        d = caja(nombre + "_d%d" % k, (cx - grueso / 2, -radio * 0.1, radio * 0.8), (cx + grueso / 2, radio * 0.1, radio))
        girar([d], a, "X", (0, 0, 0))
        C.hornear(d)
        d.data.transform(Matrix.Translation((0, cy, cz)))
        partes.append(d)
    buje = prisma(nombre + "_eje", 12, radio * 0.2, radio * 0.2, cx - grueso * 1.6, cx + grueso * 0.9, "X", (cy, cz))
    partes.append(buje)
    for pp in partes:
        uv_mundo(pp, mat, escala_uv)
    return unir(partes, nombre)


# ---------------------------------------------------------------------------------------------------------------------
#  Medidas (las mismas claves que las de ruinas)
# ---------------------------------------------------------------------------------------------------------------------

def foto(obs, nombre):
    if not RENDERS:
        return
    for x in [x for x in bpy.context.scene.objects if x.type == "MESH"]:
        x.hide_render = x not in obs
    mn, mx = C.caja_de(obs)
    C.render(os.path.join(RENDERS, nombre), (mn + mx) / 2, max(mx - mn) * 1.15,
             (("34", (1.0, -1.3, 0.9)), ("frente", (0, -1, 0.15)), ("arriba", (0, -0.001, 1))))


def medir_embudo(clave, obs, paso):
    A.a_base(obs)
    t = A.bvh(obs)
    mn, mx = C.caja_de(obs)
    cu = MA.cuenco(t, mn, mx, paso)
    xs, ay, az0, alto, ancho = MA.cano(t, mn, mx, cu["fondo"], paso=paso, asoma=0.02, hondo=0.012)
    assert ancho > 0.0, "%s: no encuentro el hueco del caño" % clave
    M[clave] = {
        "glb": clave + ".glb", "tam": t3(mx - mn), "ancho_planta": r4(max(mx.x - mn.x, mx.y - mn.y)),
        "boca_centro": g(cu["centro"]), "borde_alto": r4(cu["borde_alto"]), "rebosa_alto": r4(cu["rebosa_alto"]), "radio_boca": r4(cu["radio_boca"]),
        "fondo_alto": r4(cu["fondo"]), "perfil": cu["perfil"],
        "cano_salida": g(Vector((xs, ay, az0))), "cano_hueco_alto": r4(alto), "cano_hueco_ancho": r4(ancho),
    }
    print(clave.upper(), json.dumps({k: v for k, v in M[clave].items() if k != "perfil"}))
    ob = unir(obs, clave)
    foto([ob], clave)
    A.exportar([ob], os.path.join(PIEZAS, clave + ".glb"))


def medir_recto(clave, obs):
    A.a_base(obs)
    t = A.bvh(obs)
    mn, mx = C.caja_de(obs)
    secs = [MA.seccion(t, Vector((x, mn.y - 0.01, 0)), Vector((x, mx.y + 0.01, 0))) for x in (mn.x * 0.5, 0.0, mx.x * 0.5)]
    s = secs[1]
    M[clave] = {"glb": clave + ".glb", "largo": r4(mx.x - mn.x), "ancho_ext": r4(mx.y - mn.y), "fondo": r4(min(x["fondo"] for x in secs)),
                "labio": r4(s["labio"]), "ancho_int": r4(s["ancho_int"]), "centro_z": r4(-s["centro"].y)}
    print(clave.upper(), json.dumps(M[clave]))
    ob = unir(obs, clave)
    foto([ob], clave)
    A.exportar([ob], os.path.join(PIEZAS, clave + ".glb"))


def medir_codo(clave, obs):
    A.a_base(obs)
    t = A.bvh(obs)
    mn, mx = C.caja_de(obs)
    s_y = MA.seccion(t, Vector((mn.x - 0.01, mx.y - 0.03, 0)), Vector((mx.x + 0.01, mx.y - 0.03, 0)))   # cerca de +Y: corta a lo ancho (X)
    s_x = MA.seccion(t, Vector((mx.x - 0.03, mn.y - 0.01, 0)), Vector((mx.x - 0.03, mx.y + 0.01, 0)))   # cerca de +X: corta a lo ancho (Y)
    esq = Vector((s_y["centro"].x, s_x["centro"].y, 0))
    M[clave] = {"glb": clave + ".glb", "esquina": g(esq), "fin_x": r4(mx.x), "fin_menos_z": r4(-mx.y),
                "brazo_x": r4(mx.x - esq.x), "brazo_z": r4(mx.y - esq.y), "fondo": r4(min(s_x["fondo"], s_y["fondo"])),
                "labio": r4(s_x["labio"]), "ancho_int": r4((s_x["ancho_int"] + s_y["ancho_int"]) / 2), "tam": t3(mx - mn)}
    print(clave.upper(), json.dumps(M[clave]))
    ob = unir(obs, clave)
    foto([ob], clave)
    A.exportar([ob], os.path.join(PIEZAS, clave + ".glb"))


def medir_columna(clave, cuerpo, eng, entrada_caja, lim_x, paso=0.004):
    bmn, bmx = C.caja_de(cuerpo)
    base = Vector(((bmn.x + bmx.x) / 2, (bmn.y + bmx.y) / 2, bmn.z))
    MA.mover(cuerpo + [eng], base)
    emn, emx = Vector(entrada_caja[0]) - base, Vector(entrada_caja[1]) - base
    t = A.bvh(cuerpo)
    bmn, bmx = C.caja_de(cuerpo)
    fr = MA.frente(t, bmn, bmx, paso)
    cara_y, rx0, rx1, rz0, rz1, r_fondo = MA.ranura(fr, bmn, bmx, paso, lim_x=lim_x)
    ex, ez, eh, ew = MA.entrada(fr, emn, emx)
    gmn, gmx = C.caja(eng)
    gc = (gmn + gmx) / 2
    M[clave] = {
        "glb": clave + ".glb", "tam": t3(bmx - bmn), "alto": r4(bmx.z - bmn.z),
        "cara_delante": r4(-cara_y),
        "ranura_x": [r4(rx0), r4(rx1)], "ranura_y": [r4(rz0), r4(rz1)], "ranura_fondo": r4(-r_fondo),
        "entrada": g(Vector((ex, emn.y, ez))), "entrada_alto": r4(eh), "entrada_ancho": r4(ew),
        "engranaje_centro": g(gc), "engranaje_radio": r4(max(gmx.y - gmn.y, gmx.z - gmn.z) / 2), "engranaje_eje": "x",
    }
    print(clave.upper(), json.dumps(M[clave]))
    cue = unir(cuerpo, clave)
    eng.name = "engranaje"
    MA.nodo_en(eng, gc)
    foto([cue, eng], clave)
    A.exportar([cue, eng], os.path.join(PIEZAS, clave + ".glb"))


# =====================================================================================================================
#  BOSQUE
# =====================================================================================================================
T = materiales()
TA, CO, CU = T["tablas"], T["corteza"], T["cuerda"]
UV_T = 1.6                       # una tabla de la textura ~ 0,16 de ancho

# ---- EMBUDO: tolva de tablas, cuatro patas de tronco, caño de medio tronco hacia +X ----
limpiar()
tolva = prisma("tolva", 4, 0.16 * math.sqrt(2), 0.46 * math.sqrt(2), 0.42, 0.9, giro=math.radians(45))
hueco = prisma("hueco", 4, 0.115 * math.sqrt(2), 0.42 * math.sqrt(2), 0.47, 0.98, giro=math.radians(45))
booleana(tolva, hueco)
uv_mundo(tolva, TA, UV_T, largo=2)
aro = [caja("aro_n", (-0.5, 0.4, 0.88), (0.5, 0.5, 0.95)), caja("aro_s", (-0.5, -0.5, 0.88), (0.5, -0.4, 0.95)),
       caja("aro_e", (0.4, -0.4, 0.88), (0.5, 0.4, 0.95)), caja("aro_o", (-0.5, -0.4, 0.88), (-0.4, 0.4, 0.95))]
for k, x in enumerate(aro):
    uv_mundo(x, TA, UV_T, largo=0 if k < 2 else 1)
girar([tolva] + aro, math.radians(7), "X", (0, 0, 0.66))      # la boca, inclinada hacia la cámara (-Y): rebosa por delante
patas = []
for sx in (-1, 1):
    for sy in (-1, 1):
        p = prisma("pata", 10, 0.055, 0.05, 0.0, 0.62, centro=(0.27 * sx, 0.27 * sy))
        ruido(p, 0.008, 6.0, radial=True)
        patas.append(uv_mundo(p, CO, 1.2, largo=2))
# caño: medio tronco hueco, hacia +X y bajando 20°, cortado en vertical
cano = prisma("cano", 14, 0.085, 0.085, -0.15, 0.95, "X", (0.0, 0.0))
booleana(cano, [prisma("cano_h", 14, 0.062, 0.062, -0.2, 1.0, "X", (0.0, 0.0)), caja("cano_tapa", (-0.3, -0.2, 0.012), (1.1, 0.2, 0.2))])
girar([cano], math.radians(20), "Y", (0, 0, 0))
C.hornear(cano)
cano.data.transform(Matrix.Translation((0.0, 0.0, 0.45)))
booleana(cano, caja("cano_corte", (0.68, -0.3, -0.5), (1.5, 0.3, 1.0)))
uv_mundo(cano, CO, 1.2, largo=0)
apoyo = uv_mundo(prisma("apoyo", 8, 0.04, 0.035, 0.0, 0.11, centro=(0.58, 0.0)), CO, 1.2, largo=2)
medir_embudo("embudo_bosque", [tolva] + aro + patas + [cano, apoyo], 0.004)

# ---- SURCO RECTO: canaleta de tres tablas (suelo y dos costados) a lo largo de X ----
limpiar()
suelo = uv_mundo(caja("suelo", (-1.15, -0.21, 0.0), (1.15, 0.21, 0.05)), TA, UV_T, largo=0)
lado1 = uv_mundo(caja("lado1", (-1.15, -0.21, 0.05), (1.15, -0.15, 0.16)), TA, UV_T, largo=0)
lado2 = uv_mundo(caja("lado2", (-1.15, 0.15, 0.05), (1.15, 0.21, 0.16)), TA, UV_T, largo=0)
cunas = []
for x in (-0.75, 0.75):       # dos cuñas que sujetan los costados (por fuera, sin tocar el canal)
    for sy in (-1, 1):
        cunas.append(uv_mundo(caja("cuna", (x - 0.04, 0.21 * sy - (0.0 if sy > 0 else 0.03), 0.0), (x + 0.04, 0.21 * sy + (0.03 if sy > 0 else 0.0), 0.13)), CO, 1.2, largo=2))
medir_recto("surco_recto_bosque", [suelo, lado1, lado2] + cunas)

# ---- SURCO CODO: la misma canaleta girando 90° (brazos hacia +X y +Y de Blender) ----
limpiar()
B = 1.15
partes = [
    uv_mundo(caja("suelo_x", (-0.21, -0.21, 0.0), (B, 0.21, 0.05)), TA, UV_T, largo=0),
    uv_mundo(caja("suelo_y", (-0.21, 0.21, 0.0), (0.21, B, 0.05)), TA, UV_T, largo=1),
    uv_mundo(caja("fuera_x", (-0.21, -0.21, 0.05), (B, -0.15, 0.16)), TA, UV_T, largo=0),
    uv_mundo(caja("fuera_y", (-0.21, -0.15, 0.05), (-0.15, B, 0.16)), TA, UV_T, largo=1),
    uv_mundo(caja("dentro_x", (0.15, 0.15, 0.05), (B, 0.21, 0.16)), TA, UV_T, largo=0),
    uv_mundo(caja("dentro_y", (0.15, 0.21, 0.05), (0.21, B, 0.16)), TA, UV_T, largo=1),
]
medir_codo("surco_codo_bosque", partes)

# ---- COLUMNA: torre de tablas hueca, rendija delante (-Y), boca abajo, engranaje de madera en +X ----
limpiar()
H = 2.5
cuerpo = [
    uv_mundo(caja("atras", (-0.4, 0.32, 0.0), (0.4, 0.4, H)), TA, UV_T, largo=2),
    uv_mundo(caja("izq", (-0.4, -0.32, 0.0), (-0.32, 0.32, H)), TA, UV_T, largo=2),
    uv_mundo(caja("der", (0.32, -0.32, 0.0), (0.4, 0.32, H)), TA, UV_T, largo=2),
    uv_mundo(caja("del_i", (-0.4, -0.4, 0.0), (-0.13, -0.32, H)), TA, UV_T, largo=2),
    uv_mundo(caja("del_d", (0.13, -0.4, 0.0), (0.4, -0.32, H)), TA, UV_T, largo=2),
    uv_mundo(caja("del_abajo", (-0.13, -0.4, 0.0), (0.13, -0.32, 0.3)), TA, UV_T, largo=2),
    uv_mundo(caja("del_arriba", (-0.13, -0.4, 2.25), (0.13, -0.32, H)), TA, UV_T, largo=2),
    uv_mundo(caja("pozo", (-0.32, -0.32, 0.0), (0.32, 0.32, 0.07)), TA, UV_T, largo=0),
    uv_mundo(caja("tapa", (-0.45, -0.45, H), (0.45, 0.45, H + 0.1)), TA, UV_T, largo=0),
    uv_mundo(caja("atadura1", (-0.415, -0.415, 0.12), (0.415, 0.415, 0.2)), CU, 2.0),
    uv_mundo(caja("atadura2", (-0.415, -0.415, 2.34), (0.415, 0.415, 2.42)), CU, 2.0),
]
boca = caja("boca", (-0.16, -0.56, 0.0), (0.16, -0.4, 0.22))
booleana(boca, caja("boca_h", (-0.1, -0.7, 0.07), (0.1, -0.3, 0.32)))
for i, x in enumerate(cuerpo):
    if x.name.startswith("del_abajo"):
        booleana(x, caja("boca_h2", (-0.1, -0.7, 0.07), (0.1, -0.3, 0.32)))
        uv_mundo(x, TA, UV_T, largo=2)
uv_mundo(boca, TA, UV_T, largo=1)
cuerpo.append(boca)
eng = engranaje("engranaje", (0.455, 0.0, 2.15), 0.3, 0.07, 12, TA, UV_T)
medir_columna("columna_bosque", cuerpo, eng, ((-0.16, -0.56, 0.0), (0.16, -0.4, 0.22)), lim_x=0.25)

# =====================================================================================================================
#  CUEVA
# =====================================================================================================================
BA, PC, CR = T["basalto"], T["piedra_clara"], T["cristal"]
UV_R = 1.1

# ---- EMBUDO: estalagmita de basalto con cuenco arriba (inclinado hacia la cámara) y reguero hasta un labio de roca en +X ----
limpiar()
est = prisma("estalagmita", 11, 0.42, 0.34, 0.0, 0.86, cortes=3)
ruido(est, 0.03, 3.5, filtro=lambda co: co.z > 0.02, radial=True)
corte = caja("corte_boca", (-1, -1, 0.0), (1, 1, 1.0))
C.hornear(corte); corte.data.transform(Matrix.Translation((0, 0, 0.8)))
girar([corte], math.radians(7), "X", (0, 0, 0.8))
booleana(est, [corte, esfera("cuenco", 0.3, (0.0, 0.0, 0.84), (1.0, 1.0, 0.7)),
               caja("reguero", (0.27, -0.065, 0.1), (0.6, 0.065, 0.6))])
uv_mundo(est, BA, UV_R)
labio = caja("labio", (0.3, -0.14, 0.0), (0.66, 0.14, 0.2), cortes=2)
ruido(labio, 0.012, 6.0, filtro=lambda co: co.x < 0.65 and co.z > 0.01)
booleana(labio, caja("labio_canal", (0.2, -0.065, 0.1), (0.9, 0.065, 0.4)))
uv_mundo(labio, BA, UV_R)
medir_embudo("embudo_cueva", [est, labio], 0.004)

# ---- SURCO RECTO: losa de basalto con un surco natural a lo largo de X ----
limpiar()
losa = caja("losa", (-1.15, -0.225, 0.0), (1.15, 0.225, 0.12), cortes=6)
ruido(losa, 0.012, 5.0, filtro=lambda co: co.z > 0.1 and abs(co.x) < 1.13)
booleana(losa, prisma("surco", 20, 0.15, 0.15, -1.3, 1.3, "X", (0.0, 0.19)))
uv_mundo(losa, BA, UV_R)
medir_recto("surco_recto_cueva", [losa])

# ---- SURCO CODO ----
limpiar()
B = 1.15
lx = caja("losa_x", (-0.225, -0.225, 0.0), (B, 0.225, 0.12), cortes=4)
ly = caja("losa_y", (-0.225, 0.2, 0.0), (0.225, B, 0.12), cortes=4)
for x in (lx, ly):
    ruido(x, 0.012, 5.0, filtro=lambda co: co.z > 0.1 and co.x < B - 0.02 and co.y < B - 0.02)
booleana(lx, ly, "UNION")
booleana(lx, [prisma("surco_x", 20, 0.15, 0.15, 0.0, B + 0.2, "X", (0.0, 0.19)), prisma("surco_y", 20, 0.15, 0.15, 0.0, B + 0.2, "Y", (0.0, 0.19)),
              esfera("surco_c", 0.15, (0.0, 0.0, 0.19))])
uv_mundo(lx, BA, UV_R)
medir_codo("surco_codo_cueva", [lx])

# ---- COLUMNA: basalto hexagonal (una cara plana delante, -Y) hueco, grieta delante, cristales, boca de roca, engranaje de piedra clara ----
limpiar()
H = 2.5
col = prisma("columna", 6, 0.47, 0.43, 0.0, H, giro=math.radians(30), cortes=4)      # giro: una cara plana delante (-Y), no una arista
ruido(col, 0.006, 3.0, radial=True)
remate = prisma("remate", 6, 0.43, 0.3, H, H + 0.14, giro=math.radians(30), cortes=1)
ruido(remate, 0.02, 4.0, radial=True)
booleana(col, [prisma("pozo", 16, 0.27, 0.27, 0.07, 2.42), caja("grieta", (-0.11, -0.7, 0.32), (0.11, -0.1, 2.2)),
               caja("boca_h", (-0.1, -0.8, 0.07), (0.1, -0.2, 0.3))])
uv_mundo(col, BA, UV_R)
uv_mundo(remate, BA, UV_R)
boca = caja("boca", (-0.17, -0.6, 0.0), (0.17, -0.38, 0.24), cortes=2)
ruido(boca, 0.01, 6.0, filtro=lambda co: co.z > 0.01 and co.y > -0.59)      # la cara de delante, plana: es donde se mide la boca
booleana(boca, caja("boca_h2", (-0.1, -0.8, 0.07), (0.1, -0.2, 0.3)))
uv_mundo(boca, BA, UV_R)
cristales = []
for k, (x, z, alto_c, ang) in enumerate([(-0.15, 0.6, 0.12, 0.3), (0.15, 0.95, 0.09, -0.4), (-0.14, 1.5, 0.1, -0.2), (0.16, 1.85, 0.13, 0.35), (-0.15, 2.1, 0.08, 0.5)]):
    c = caja("cristal%d" % k, (x - 0.018, -0.44, z), (x + 0.018, -0.4, z + alto_c))
    girar([c], ang, "Y", (x, -0.42, z))
    cristales.append(uv_mundo(c, CR, 4.0))
eng = engranaje("engranaje", (0.52, 0.0, 2.15), 0.28, 0.07, 10, PC, UV_R)
medir_columna("columna_cueva", [col, remate, boca] + cristales, eng, ((-0.17, -0.6, 0.0), (0.17, -0.38, 0.24)), lim_x=0.2)

# ---- FLOTADOR de piedra pómez: el de ruinas, con su textura aclarada ----
limpiar()
bpy.ops.import_scene.gltf(filepath=os.path.join(PIEZAS, "flotador.glb"))
fl = [x for x in bpy.context.scene.objects if x.type == "MESH"]
for ob in fl:
    for ms in ob.data.materials:
        for nd in ms.node_tree.nodes:
            if nd.type == "TEX_IMAGE" and nd.image is not None and "normal" not in nd.image.name.lower() and nd.outputs["Color"].is_linked:
                im = nd.image
                w, h = im.size
                px = np.empty(w * h * 4, dtype=np.float32)
                im.pixels.foreach_get(px)
                px = px.reshape(-1, 4)
                lum = px[:, :3].mean(axis=1, keepdims=True)
                px[:, :3] = lum * 0.45 + np.array((0.8, 0.78, 0.72), dtype=np.float32) * 0.55
                nuevo = bpy.data.images.new("flotador_pomez", w, h)
                nuevo.pixels.foreach_set(px.ravel())
                nuevo.filepath_raw = os.path.join(TEX, "flotador_pomez.png")
                nuevo.file_format = "PNG"
                nuevo.save()
                nd.image = nuevo
with open(MA.MEDIDAS, encoding="utf-8") as f:
    mf = dict(json.load(f)["flotador"])
mf["glb"] = "flotador_cueva.glb"
M["flotador_cueva"] = mf
foto(fl, "flotador_cueva")
A.exportar(fl, os.path.join(PIEZAS, "flotador_cueva.glb"))

MA.guardar(M)
print("OK piezas de bosque y cueva:", ", ".join(sorted(M)))
