# -*- coding: utf-8 -*-
"""Horneado del guerrero de la tapadera: de las partes esculpidas a malla de juego con texturas.

    lanzar.ps1 herramientas\\blender\\guerrero_tapadera\\hornear.py -Argumentos "<paso> [borrador]"
    (la cadena entera: herramientas\\blender\\guerrero_tapadera\\cadena.ps1)

Pasos, en este orden (cada uno deja su caché en juego/_cache):
  copiar                partes/*.blend -> juego/_origen (todo lo demás lee de la copia)
  baja:<parte>          malla reducida de cada pieza (cabeza, torso, brazos, piernas, espada)
  recorte               quita lo que nunca se ve (piel bajo vendas y ropa), con margen para que se doble
  uv                    atlas: piel y pelo (2048), ropa (2048), ojos (512) y espada (1024)
  cocer:<parte>         color, normales y rugosidad/metal de cada parte (piezas separadas entre sí: ninguna pinta a otra)
  ao                    oclusión de contacto, suave, sobre la malla de juego montada
  componer              texturas, materiales, cuerpo_bajo.blend y espada_mellada.glb
  hoja_alta, hoja_baja  comparación alta | baja

Las piezas se cogen por prefijo (cab_, tor_, bra_, pie_, esp_) y patrón de nombre: una pieza nueva entra sola y avisa.
Del horneado del asesino (modelo aprobado, no se edita) se usan el desplegado, el cableado de canales y los materiales.
"""
import fnmatch
import importlib.util
import math
import os
import shutil
import sys
import time

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "comun"))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
from mathutils.kdtree import KDTree  # noqa: E402
import taller as T  # noqa: E402

T.abrir("guerrero_tapadera")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
BORRADOR = "borrador" in ARGS
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
SAL = os.path.join(RAIZ, "output", "guerrero_tapadera")
PARTES_BUENAS = os.path.join(SAL, "partes")
JUEGO = os.path.join(SAL, "juego", "_borrador") if BORRADOR else os.path.join(SAL, "juego")
ORIGEN = os.path.join(SAL, "juego", "_origen")
CACHE = os.path.join(JUEGO, "_cache")
TEX = os.path.join(JUEGO, "tex")
HOJAS = os.path.join(JUEGO, "hojas")
for _d in (ORIGEN, CACHE, TEX, HOJAS):
    os.makedirs(_d, exist_ok=True)
T.PARTES = ORIGEN

_esp = importlib.util.spec_from_file_location("ase_hornear", os.path.join(AQUI, "..", "asesino", "hornear.py"))
H = importlib.util.module_from_spec(_esp)
_esp.loader.exec_module(H)

CUERPO = ["cabeza", "torso", "brazos", "piernas"]
PREFIJO = {"cabeza": "cab_", "torso": "tor_", "brazos": "bra_", "piernas": "pie_", "espada": "esp_"}
ATLAS = {"piel": 1024 if BORRADOR else 2048, "ropa": 1024 if BORRADOR else 2048, "ojos": 256 if BORRADOR else 512, "espada": 512 if BORRADOR else 1024}
UVN = H.UVN

# patrón -> (triángulos antes del recorte, densidad de textura, margen del recorte o None = no se recorta)
TABLA = [
    ("cab_piel", 21000, 1.45, 0.030), ("cab_pelo", 15000, 1.15, 0.020), ("cab_ojos*", 2400, 1.0, None),
    ("cab_cejas*", 1200, 1.5, None), ("cab_colmillos*", 500, 1.6, None),
    ("tor_camisa", 6500, 1.0, 0.030), ("tor_chaleco", 6500, 1.0, 0.030), ("tor_pano", 3000, 1.0, 0.030),
    ("tor_solapa_*", 1600, 1.1, 0.020), ("tor_cuello*", 700, 0.9, 0.020), ("tor_faldon", 5500, 1.0, 0.050),
    ("tor_faldon_*", 2200, 1.0, 0.050), ("tor_cuerda*", 7000, 1.1, 0.015), ("tor_nudo*", 500, 1.1, None),
    ("tor_cabo_*", 800, 1.1, None), ("tor_borla_*", 800, 1.0, None), ("tor_boton*", 600, 1.6, None),
    ("tor_puntadas*", 2600, 1.2, None), ("tor_hilo_*", 500, 1.2, None), ("tor_parche*", 700, 1.15, 0.020),
    ("tor_piel*", 1500, 1.0, 0.060),
    ("bra_piel_*", 5600, 1.2, 0.060), ("bra_venda_bloque", 9600, 0.9, 0.060), ("bra_venda*", 1300, 0.9, 0.018), ("bra_cuero*", 1100, 0.9, 0.018),
    ("pie_pantalon", 7000, 0.95, 0.080), ("pie_piel", 9000, 1.05, None), ("pie_venda_talon", 1300, 0.9, 0.025),
    ("pie_venda_bloque", 11000, 1.0, 0.025), ("pie_venda*", 1900, 1.0, 0.025), ("pie_talonera", 1800, 0.9, 0.025),
    ("pie_tira_alta*", 800, 1.0, 0.022), ("pie_tira_baja*", 600, 1.0, 0.022), ("pie_tira*", 1500, 1.0, 0.022),
    ("pie_suela", 900, 0.45, 0.010), ("pie_unas*", 640, 1.0, None),
    ("pie_grapas*", 1800, 1.2, None), ("pie_parche*", 450, 1.1, 0.015),
    ("esp_hoja", 2900, 1.0, None), ("esp_canto*", 700, 1.0, None), ("esp_mango*", 900, 1.0, None), ("esp_pomo*", 600, 1.0, None),
]
TRIS_POR_M2 = 26000  # pieza que no esté en la tabla
ESCALA_TRIS = 0.72  # reparto general; cara, manos y espada van con su cifra


def ficha_de(nombre):
    for patron, tris, peso, margen in TABLA:
        if fnmatch.fnmatch(nombre, patron):
            return tris, peso, margen
    return None


# ------------------------------------------------------------------ articulaciones (para dejar más malla donde dobla)
def zonas_densas():
    """[(centro, radio)] del lado +X; se usan con |x|."""
    sys.path.insert(0, AQUI)
    from bulto import ART
    z = [(ART["hombro"], 0.085), (ART["codo"], 0.075), (ART["muneca"], 0.04), (ART["rodilla"], 0.085), (ART["muslo"], 0.10),
         (ART["tobillo"], 0.05), (ART["cuello"], 0.06), (Vector((0.0, 0.0, float(ART["cadera"][2]) - 0.02)), 0.10)]
    sys.path.insert(0, AQUI)
    import brazos as B
    for puntos, radios in list(B.DEDOS.values()) + [B.PULGAR]:
        for q in puntos[1:4]:
            z.append((B.P(*q), 0.028))
    # la boca es una raja fina: con triángulos grandes sale en dientes de sierra
    from bulto import F
    z += [(F(921, 262, -0.21), 0.050), (F(948, 262, -0.20), 0.045), (F(968, 258, -0.19), 0.035)]
    return [(np.array(c, np.float64), r) for c, r in z]


DENSAS_EN = ("cab_piel", "bra_piel_*", "pie_piel", "pie_pantalon", "tor_camisa", "tor_faldon*")


# ------------------------------------------------------------------ utilidades
def abrir_escena(rutas):
    """Escena vacía con los objetos malla de los .blend pedidos."""
    T.nueva()
    objs = []
    for r in rutas:
        with bpy.data.libraries.load(r, link=False) as (de, a):
            a.objects = list(de.objects)
        for o in a.objects:
            if o is not None and o.type == "MESH" and not o.name.startswith("_"):
                bpy.context.scene.collection.objects.link(o)
                objs.append(o)
    bpy.context.view_layer.update()
    return sorted(objs, key=lambda o: o.name)


def guardar(ruta):
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=ruta, compress=True)


def co_de(ob):
    co = np.empty(len(ob.data.vertices) * 3, np.float32)
    ob.data.vertices.foreach_get("co", co)
    return co.reshape(-1, 3).astype(np.float64)


def tris_de(ob):
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)


def activo(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def decimar(ob, meta):
    n = tris_de(ob)
    if n > meta:
        activo(ob)
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio = meta / n
        m.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=m.name)


def reducir(ob, meta, densas):
    """Decimado; con `densas`, primero a 3x y luego se sigue reduciendo solo lo que queda lejos de las articulaciones."""
    if not densas:
        decimar(ob, meta)
        return
    decimar(ob, meta * 3)
    co = co_de(ob)
    q = co.copy()
    q[:, 0] = np.abs(q[:, 0])
    cerca = np.zeros(len(co), bool)
    for c, r in densas:
        cerca |= np.linalg.norm(q - c, axis=1) < r
    me = ob.data
    me.calc_loop_triangles()
    t = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get("vertices", t)
    en = int(cerca[t.reshape(-1, 3)].all(1).sum())
    fuera = len(me.loop_triangles) - en
    if fuera <= 0:
        return
    # en las articulaciones se queda como mucho ~2x la densidad media
    quiere_fuera = max(meta - min(en, int(meta * 0.45)), int(meta * 0.5))
    for sel, ratio in ((~cerca, quiere_fuera / fuera), (cerca, min(1.0, meta * 0.45 / max(en, 1)))):
        if ratio >= 0.999:
            continue
        co = co_de(ob)
        q = co.copy()
        q[:, 0] = np.abs(q[:, 0])
        c2 = np.zeros(len(co), bool)
        for c, r in densas:
            c2 |= np.linalg.norm(q - c, axis=1) < r
        marca = c2 if sel is cerca else ~c2
        activo(ob)
        bpy.ops.object.mode_set(mode="EDIT")
        bm = bmesh.from_edit_mesh(ob.data)
        bm.select_mode = {"VERT"}
        for v in bm.verts:
            v.select = bool(marca[v.index])
        bm.select_flush_mode()
        bmesh.update_edit_mesh(ob.data)
        bpy.ops.mesh.decimate(ratio=float(max(ratio, 0.02)))
        bpy.ops.object.mode_set(mode="OBJECT")
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


# ------------------------------------------------------------------ pasos
def copiar():
    for n in CUERPO + ["espada"]:
        shutil.copy2(os.path.join(PARTES_BUENAS, n + ".blend"), os.path.join(ORIGEN, n + ".blend"))
        print("COPIA", n, time.strftime("%H:%M:%S", time.localtime(os.path.getmtime(os.path.join(ORIGEN, n + ".blend")))))


# las vueltas montadas una sobre otra, reducidas por separado, se cruzan (dientes de sierra): UNA sola malla baja por vóxel
UNIONES = {"bra_venda_bloque": "bra_venda*", "pie_venda_bloque": "pie_venda[0-9]*"}
VOXEL = 0.0035


def unir(objs, nombre):
    activo(objs[0])
    for o in objs:
        o.select_set(True)
    if len(objs) > 1:
        bpy.ops.object.join()
    objs[0].name = nombre
    return objs[0]


def bloques(objs):
    """Sustituye en `objs` cada grupo de vueltas por su unión (ya con la transformación aplicada)."""
    for nombre, patron in UNIONES.items():
        vueltas = [o for o in objs if fnmatch.fnmatch(o.name, patron)]
        if not vueltas:
            continue
        for o in vueltas:
            M = o.matrix_world.copy()
            o.parent = None
            o.data.transform(M)
            o.matrix_world = Matrix.Identity(4)
            o.modifiers.clear()
        print("BLOQUE %s <- %s" % (nombre, ", ".join(sorted(o.name for o in vueltas))))
        objs = [o for o in objs if o not in vueltas]
        u = unir(vueltas, nombre)
        activo(u)
        u.data.remesh_voxel_size = VOXEL
        u.data.use_remesh_fix_poles = False
        bpy.ops.object.voxel_remesh()
        suave = u.modifiers.new("suave", "SMOOTH")  # las normales a escalones del vóxel torcían los rayos del horneado
        suave.factor, suave.iterations = 0.5, 12
        bpy.ops.object.modifier_apply(modifier=suave.name)
        u.data.materials.clear()
        objs.append(u)
    return objs


def cerrar_nuca(ob):
    """Cuello del chaleco, por detrás: su cara interior baja hasta la piel del cuello (quedaba un hueco oscuro). El contorno no se toca."""
    me = ob.data
    nor = [v.normal.copy() for v in me.vertices]
    n = 0
    for v, nv in zip(me.vertices, nor):
        x, y = v.co.x, v.co.y
        rho = math.hypot(x, y)
        if y <= 0 or rho < 0.092:
            continue
        hacia_dentro = -(nv.x * x + nv.y * y) / rho
        ang = math.degrees(math.atan2(abs(x), y))
        w = min(max((hacia_dentro - 0.15) / 0.35, 0), 1) * min(max((55 - ang) / 20, 0), 1)
        if w > 0 and rho < 0.135:
            k = (rho - (rho - 0.089) * w) / rho
            v.co.x, v.co.y = x * k, y * k
            n += 1
    print("NUCA %s: %d vértices del borde interior llevados a la piel" % (ob.name, n))


def baja(parte):
    objs = bloques(abrir_escena([os.path.join(ORIGEN, parte + ".blend")]))
    densas = zonas_densas()
    total = 0
    for o in objs:
        M = o.matrix_world.copy()
        o.parent = None
        o.data.transform(M)
        o.matrix_world = Matrix.Identity(4)
        o.modifiers.clear()
        if not o.name.startswith(PREFIJO[parte]):
            print("AVISO pieza sin el prefijo de su parte:", o.name)
        f = ficha_de(o.name)
        if f is None:
            o.data.calc_loop_triangles()
            area = sum(p.area for p in o.data.polygons)
            meta = int(min(max(area * TRIS_POR_M2, 200), 6000))
            print("AVISO PIEZA NUEVA %s: entra con %d triángulos y los pesos de lo que tenga debajo" % (o.name, meta))
        else:
            meta = f[0] if o.name.startswith(("cab_piel", "bra_piel", "esp_")) else int(f[0] * ESCALA_TRIS)
        antes = tris_de(o)
        t0 = time.time()
        reducir(o, meta, densas if any(fnmatch.fnmatch(o.name, p) for p in DENSAS_EN) else None)
        if o.name == "tor_cuello":
            cerrar_nuca(o)
        o.data.shade_smooth()
        for a in [a.name for a in o.data.color_attributes]:
            o.data.color_attributes.remove(o.data.color_attributes[a])
        total += tris_de(o)
        print("BAJA %-22s %8d -> %6d (%.1f s)" % (o.name, antes, tris_de(o), time.time() - t0), flush=True)
    print("BAJA %s total %d" % (parte, total))
    guardar(os.path.join(CACHE, "baja_%s.blend" % parte))


def _direcciones(n=96):
    k = np.arange(n) + 0.5
    z = 1 - 2 * k / n
    r = np.sqrt(1 - z * z)
    a = k * math.pi * (3 - 5 ** 0.5)
    return [Vector((float(x), float(y), float(w))) for x, y, w in zip(r * np.cos(a), r * np.sin(a), z)]


def _se_vera(ob, p):
    """Lo que con los brazos caídos queda tapado pero asoma al adelantarlos: la camisa de la axila."""
    return ob.name == "tor_camisa" and abs(p.x) > 0.13 and p.z > 0.86


def recorte():
    objs = abrir_escena([os.path.join(CACHE, "baja_%s.blend" % p) for p in CUERPO])
    V, F = H._tris_mundo(objs)
    bvh = BVHTree.FromPolygons(V.tolist(), F.tolist(), all_triangles=True)
    dirs = _direcciones()

    def visible(p, n):
        o = p + n * 0.0012
        for d in dirs:
            if d.dot(n) > 0.08 and bvh.ray_cast(o, d, 3.0)[0] is None:
                return True
        return False

    total_antes = total = 0
    for ob in objs:
        antes = tris_de(ob)
        total_antes += antes
        f = ficha_de(ob.name)
        margen = 0.03 if f is None else f[2]
        if True:
            bm = bmesh.new()
            bm.from_mesh(ob.data)
            bm.normal_update()
            vv = {v: visible(v.co, v.normal) for v in bm.verts}
            oculta = bm.faces.layers.int.new("oculta")
            vistas, tapadas = [], []
            for c in bm.faces:
                if any(vv[v] for v in c.verts) or visible(c.calc_center_median(), c.normal):
                    vistas.append(c)
                else:
                    tapadas.append(c)
                    c[oculta] = 1
            if margen is not None and tapadas and vistas:
                vs = {v for c in vistas for v in c.verts}
                kd = KDTree(len(vs))
                for i, v in enumerate(vs):
                    kd.insert(v.co, i)
                kd.balance()
                fuera = [c for c in tapadas if kd.find(c.calc_center_median())[2] > margen and not _se_vera(ob, c.calc_center_median())]
                bmesh.ops.delete(bm, geom=fuera, context="FACES")
                # motas sueltas que queden
                bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
            bm.to_mesh(ob.data)
            bm.free()
        total += tris_de(ob)
        if tris_de(ob) != antes:
            print("RECORTE %-22s %6d -> %6d" % (ob.name, antes, tris_de(ob)))
    print("RECORTE total %d -> %d" % (total_antes, total))
    guardar(os.path.join(CACHE, "recortada.blend"))


PIEL_PIEZAS = ("cab_*", "bra_piel*", "tor_piel*", "pie_piel*", "pie_unas*")
AZULES = ("tor_chaleco", "tor_pano", "tor_solapa*", "tor_faldon*", "tor_cuello*")  # el canto gastado es un borde nítido
TAPADA = 0.3  # densidad de textura de las caras que nunca se ven (interior de la ropa y lo que queda de margen)


def _grupo_atlas_nombre(n):
    if n.startswith("esp_"):
        return "espada"
    if n.startswith("cab_ojos"):
        return "ojos"
    return "piel" if any(fnmatch.fnmatch(n, p) for p in PIEL_PIEZAS) else "ropa"


def _grupo_atlas(ob):
    return _grupo_atlas_nombre(ob.name)


def _ocultas(ob):
    a = ob.data.attributes.get("oculta")
    v = np.zeros(len(ob.data.polygons), np.int32)
    if a is not None:
        a.data.foreach_get("value", v)
    return v > 0


def _densidad(ob, lado):
    """Téxeles por unidad de lo que se ve."""
    uvs = H._uvs(ob).astype(np.float64).reshape(-1, 3, 2)
    a, b = uvs[:, 1] - uvs[:, 0], uvs[:, 2] - uvs[:, 0]
    a2 = np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]) / 2
    a3 = np.array([p.area for p in ob.data.polygons])
    m = ~_ocultas(ob)
    return lado * math.sqrt(a2[m].sum() / max(a3[m].sum(), 1e-12))


def _empaquetar(gr, lado, margen):
    """Con cientos de islas el empaquetado por fracción deja mucho aire: se prueban los dos márgenes y queda el mejor."""
    mejor = None
    base = [H._uvs(o).copy() for o in gr]
    for metodo in ("FRACTION", "ADD"):
        for o, u in zip(gr, base):
            o.data.uv_layers[UVN].uv.foreach_set("vector", u.ravel())
        H._editar(gr)
        bpy.ops.uv.pack_islands(rotate=True, margin_method=metodo, margin=margen / lado, shape_method="CONCAVE")
        bpy.ops.object.mode_set(mode="OBJECT")
        n = H._raster(gr, lado)
        oc, pisados = float((n > 0).mean()), int((n > 1).sum())
        if pisados <= 20 and (mejor is None or oc > mejor[0]):
            mejor = (oc, [H._uvs(o).copy() for o in gr], pisados)
    for o, u in zip(gr, mejor[1]):
        o.data.uv_layers[UVN].uv.foreach_set("vector", u.ravel())
    return mejor[0], mejor[2]


def uv():
    objs = abrir_escena([os.path.join(CACHE, "recortada.blend"), os.path.join(CACHE, "baja_espada.blend")])
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    for g, lado in ATLAS.items():
        gr = [o for o in objs if _grupo_atlas(o) == g]
        for o in gr:
            peso = (ficha_de(o.name) or (0, 1.0, 0))[1]
            if g == "ropa":
                peso = 1.5 if any(fnmatch.fnmatch(o.name, p) for p in AZULES) else min(peso, 1.0) * 0.85
            caras = np.where(_ocultas(o), TAPADA, 1.0) * peso
            while o.data.uv_layers:
                o.data.uv_layers.remove(o.data.uv_layers[0])
            o.data.uv_layers.new(name=UVN)
            H._cartas(o, 76, caras.tolist())
        oc, pisados = _empaquetar(gr, lado, 3)
        d = {o.name: _densidad(o, lado) for o in gr}
        azul = [v for n, v in d.items() if any(fnmatch.fnmatch(n, p) for p in AZULES)]
        cara = d.get("cab_piel", 0)
        print("ATLAS %s %d: ocupado %.0f %%, pisados %d; téxeles/unidad: mín %.0f, mediana %.0f%s%s" % (
            g, lado, oc * 100, pisados, min(d.values()), float(np.median(list(d.values()))),
            ", azules mín %.0f" % min(azul) if azul else "", ", cara %.0f" % cara if cara else ""), flush=True)
    guardar(os.path.join(CACHE, "uv.blend"))


RAYOS = ("visible_camera", "visible_diffuse", "visible_glossy", "visible_transmission", "visible_volume_scatter", "visible_shadow")


def _preparar_cocido(muestras, distancia=0.06):
    T._preparar("CYCLES", muestras)
    sc = bpy.context.scene
    sc.cycles.use_adaptive_sampling = False
    sc.cycles.samples = muestras
    bk = sc.render.bake
    bk.use_clear = False
    bk.margin = 0
    bk.use_cage = False
    bk.normal_space = "TANGENT"
    if sc.world is None:
        sc.world = bpy.data.worlds.new("w")
    sc.world.light_settings.distance = distancia
    print("CYCLES en", sc.cycles.device)


def _nueva_img(nombre, lado):
    img = bpy.data.images.new(nombre, lado, lado, alpha=True, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.zeros(lado * lado * 4, np.float32))
    return img


def _leer(img):
    lado = img.size[0]
    d = np.empty(lado * lado * 4, np.float32)
    img.pixels.foreach_get(d)
    return d.reshape(lado, lado, 4)[:, :, :3].copy()


def _mat_destino():
    mat = bpy.data.materials.new("_horneo")
    mat.use_nodes = True
    nodo = mat.node_tree.nodes.new("ShaderNodeTexImage")
    mat.node_tree.nodes.active = nodo
    return mat, nodo


# por PIEZA (la alta comparte materiales entre piel, venda y cuero): (rugosidad, metal). El resto, mate.
BRILLOS = [("cab_ojos*", 0.20, 0.0), ("cab_colmillos*", 0.35, 0.0), ("tor_boton*", 0.34, 0.65), ("esp_canto*", 0.34, 0.75),
           ("esp_hoja*", 0.42, 0.6), ("esp_mango*", 0.7, 0.0), ("esp_pomo*", 0.7, 0.0), ("bra_cuero*", 0.7, 0.0),
           ("pie_tira*", 0.7, 0.0), ("pie_talonera*", 0.7, 0.0), ("pie_suela*", 0.7, 0.0), ("*", 0.9, 0.0)]


def _brillos(obs):
    """Fija rugosidad y metal en una copia de cada material, según la pieza: solo brillan ojos, colmillos, botón y espada."""
    hechos = {}
    for o in obs:
        clave = next((r, met) for p, r, met in BRILLOS if fnmatch.fnmatch(o.name, p))
        for s in o.material_slots:
            m = s.material
            if m is None:
                continue
            if (m.name, clave) not in hechos:
                n = m.copy()
                b = next(x for x in n.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
                for entrada, v in (("Roughness", clave[0]), ("Metallic", clave[1])):
                    for l in list(b.inputs[entrada].links):
                        n.node_tree.links.remove(l)
                    b.inputs[entrada].default_value = v
                hechos[(m.name, clave)] = n
            s.material = hechos[(m.name, clave)]


def cocer(parte):
    """Cada pieza se cuece desde SU alta y separada de las demás (desplazadas las dos lo mismo): así ninguna pinta a otra."""
    T.nueva()
    with bpy.data.libraries.load(os.path.join(CACHE, "uv.blend"), link=False) as (de, a):
        a.objects = [n for n in de.objects if n.startswith(PREFIJO[parte])]
    bajas = [o for o in a.objects if o is not None]
    for o in bajas:
        bpy.context.scene.collection.objects.link(o)
    nombres = [o.name for o in bajas]
    for o in bajas:
        o.name = "B_" + o.name
    with bpy.data.libraries.load(os.path.join(ORIGEN, parte + ".blend"), link=False) as (de, a):
        quiere = [p for n, p in UNIONES.items() if n in nombres]
        a.objects = [n for n in de.objects if n in nombres or any(fnmatch.fnmatch(n, p) for p in quiere)]
    altas = {o.name: o for o in a.objects if o is not None}
    for o in altas.values():
        bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    for n, patron in UNIONES.items():
        if n not in nombres:
            continue
        vueltas = [altas.pop(k) for k in [k for k in altas if fnmatch.fnmatch(k, patron)]]
        for o in vueltas:
            M = o.matrix_world.copy()
            o.parent = None
            o.data.transform(M)
            o.matrix_world = Matrix.Identity(4)
            o.modifiers.clear()
        altas[n] = unir(vueltas, n)
    bpy.context.view_layer.update()
    grupos = {}
    for i, (n, b) in enumerate(zip(nombres, bajas)):
        al = altas[n]
        M = al.matrix_world.copy()
        al.parent = None
        al.data.transform(M)
        al.matrix_world = Matrix.Identity(4)
        al.modifiers.clear()
        off = Matrix.Translation((3.0 * (i % 5), 3.0 * (i // 5), 0.0))
        al.data.transform(off)
        b.data.transform(off)
        grupos.setdefault(_grupo_atlas_nombre(n), []).append((al, b))
    for o in list(altas.values()) + bajas:
        o.data.update()
    for g, pares in grupos.items():
        lado = ATLAS[g]
        al = [p[0] for p in pares]
        bj = [p[1] for p in pares]
        _brillos(al)
        mats = list({s.material for a in al for s in a.material_slots if s.material})

        def juntar(obs, nombre):
            activo(obs[0])
            for o in obs:
                o.select_set(True)
            if len(obs) > 1:
                bpy.ops.object.join()
            obs[0].name = nombre
            return obs[0]

        a_un = juntar(al, "alta_" + g)
        b_un = juntar(bj, "baja_" + g)
        for o in bpy.context.scene.objects:
            o.hide_render = o not in (a_un, b_un)
        _preparar_cocido(4 if BORRADOR else 12)
        for r in RAYOS:
            setattr(b_un, r, False)
        mat, nodo = _mat_destino()
        b_un.data.materials.clear()
        b_un.data.materials.append(mat)
        for p in b_un.data.polygons:
            p.material_index = 0
        buf = {}
        for canal in ("cobertura", "color", "rm", "normal"):
            t0 = time.time()
            img = _nueva_img("_h_" + canal, lado)
            nodo.image = img
            deshacer = H._cablear(mats, canal) if canal != "normal" else []
            bpy.context.scene.cycles.samples = {"cobertura": 1, "rm": 1}.get(canal, 4 if BORRADOR else 12)
            activo(b_un)
            a_un.select_set(True)
            bpy.context.view_layer.objects.active = b_un
            bpy.ops.object.bake(type="NORMAL" if canal == "normal" else "EMIT", use_selected_to_active=True, use_clear=False,
                                margin=0,  # en la cabeza el rayo sale de más lejos: con 0,006 el borde fino de la oreja pillaba el rosa de dentro
                                cage_extrusion={"cabeza": 0.014, "espada": 0.006}.get(parte, 0.011),
                                max_ray_distance={"cabeza": 0.035, "espada": 0.02}.get(parte, 0.03))
            H._descablear(deshacer)
            buf[canal] = _leer(img)
            bpy.data.images.remove(img)
            print("COCIDO %s %s %s %.1f s" % (parte, g, canal, time.time() - t0), flush=True)
        isla = H._raster([b_un], lado) > 0
        acierto = buf["cobertura"][:, :, 0] > 0.5
        print("RAYOS sin acierto %s: %.2f %% (%d texels)" % (g, 100.0 * (isla & ~acierto).sum() / max(isla.sum(), 1),
                                                             (isla & ~acierto).sum()))
        np.savez(os.path.join(CACHE, "cocido_%s_%s.npz" % (parte, g)), color=buf["color"].astype(np.float16),
                 rm=buf["rm"].astype(np.float16), normal=buf["normal"].astype(np.float16), acierto=acierto)


def ao():
    """Oclusión sobre la propia malla de juego montada, en dos radios: contacto (lo que una pieza le hace a otra) y pliegues."""
    objs = abrir_escena([os.path.join(CACHE, "uv.blend")])
    for g, lado in ATLAS.items():
        gr = [o for o in objs if _grupo_atlas(o) == g]
        for o in objs:
            o.hide_render = (_grupo_atlas(o) == "espada") != (g == "espada")
        for o in gr:
            o.data.materials.clear()
        mat, nodo = _mat_destino()
        for o in gr:
            o.data.materials.append(mat)
        for sufijo, distancia in (("ao", 0.05), ("aoancha", 0.14)):
            _preparar_cocido(16 if BORRADOR else 48, distancia)
            img = _nueva_img("_" + sufijo, lado)
            nodo.image = img
            bpy.ops.object.select_all(action="DESELECT")
            for o in gr:
                o.select_set(True)
            bpy.context.view_layer.objects.active = gr[0]
            t0 = time.time()
            bpy.ops.object.bake(type="AO", use_selected_to_active=False, use_clear=False, margin=0)
            np.save(os.path.join(CACHE, "%s_%s.npy" % (sufijo, g)), _leer(img)[:, :, 0].astype(np.float16))
            print("AO %s %s %.1f s" % (g, sufijo, time.time() - t0), flush=True)
            bpy.data.images.remove(img)


def _suavizar(a, valido):
    """Media 3x3 que solo mira texels válidos."""
    s = np.zeros_like(a)
    w = np.zeros_like(a)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            v = np.roll(valido, (dy, dx), (0, 1))
            s += np.where(v, np.roll(a, (dy, dx), (0, 1)), 0)
            w += v
    return np.where(w > 0, s / np.maximum(w, 1), a)




# ---------------------------------------------------------------------------
# la pintura: el juego ilumina plano, así que la luz y la sombra van dentro del color
# ---------------------------------------------------------------------------
# zona: (patrones de pieza, mediana final sRGB de la lámina por zona (ficha.json) o None, cuánto se oye la oclusión, tinte)
# el tinte dice cuánto baja cada canal en sombra: la piel vira a oliva, el beige a rosado, el paño a frío
ZONAS = {
    "piel": (("cab_piel", "bra_piel*", "tor_piel", "pie_piel"), (213, 197, 122), 1.12, (1.18, 0.93, 1.05)),
    "unas": (("pie_unas",), None, 0.6, (1.05, 1.0, 1.0)),
    "venda": (("bra_venda*", "pie_venda*"), (217, 187, 160), 0.7, (0.92, 1.06, 1.08)),
    "camisa": (("tor_camisa",), (222, 196, 172), 0.9, (0.92, 1.06, 1.08)),
    "azul": (("tor_chaleco", "tor_pano", "tor_solapa*", "tor_faldon*", "tor_cuello*"), (43, 64, 75), 0.9, (1.08, 1.0, 0.92)),
    "pantalon": (("pie_pantalon",), (45, 50, 58), 0.9, (1.06, 1.02, 0.92)),
    "ocre": (("tor_parche", "tor_parche_atras", "pie_parche_ocre*"), (170, 120, 50), 0.8, (0.95, 1.05, 1.1)),
    "verde": (("pie_parche_verde*", "pie_parche_lado"), (70, 106, 106), 0.8, (1.08, 0.98, 0.95)),
    "cuerda": (("tor_cuerda", "tor_nudo*", "tor_cabo*", "tor_borla*"), (196, 163, 130), 0.9, (0.92, 1.06, 1.1)),
    "cuero": (("bra_cuero*", "pie_tira*", "pie_talonera", "pie_suela"), (142, 79, 48), 0.8, (0.94, 1.05, 1.06)),
    "pelo": (("cab_pelo", "cab_cejas"), (132, 79, 57), 0.6, (0.96, 1.03, 1.05)),
}
LIMPIAS = ("cab_ojos", "cab_colmillos")  # limpios: ni luz ni oclusión
VENDAS_PASO = {"bra": 0.050, "pie": 0.042}  # alto de cada vuelta


def _zona(nombre):
    return next((z for z, f in ZONAS.items() if any(fnmatch.fnmatch(nombre, p) for p in f[0])), None)


def _paso(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def _rasterizar(objs, lado, normales):
    """Por téxel: pieza, posición y normal (objeto, en reposo, con el detalle del mapa horneado)."""
    pieza = np.full((lado, lado), -1, np.int16)
    pos = np.zeros((lado, lado, 3), np.float32)
    nor = np.zeros((lado, lado, 3), np.float32)
    geo = np.zeros((lado, lado, 3), np.float32)
    for k, o in enumerate(objs):
        me = o.data
        me.calc_loop_triangles()
        me.calc_tangents()
        uv = np.empty(len(me.loops) * 2, np.float32)
        me.uv_layers[0].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2) * lado - 0.5
        co = co_de(o).reshape(-1, 3)
        vi = np.array([lo.vertex_index for lo in me.loops])
        T3 = np.array([lo.tangent for lo in me.loops], np.float32)
        N3 = np.array([lo.normal for lo in me.loops], np.float32)
        S = np.array([lo.bitangent_sign for lo in me.loops], np.float32)
        for t in me.loop_triangles:
            l = list(t.loops)
            a, b, c = uv[l]
            x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int), 0)
            x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int), lado - 1)
            d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(d) < 1e-9 or x1 < x0 or y1 < y0:
                continue
            X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
            wb = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / d
            wc = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / d
            wa = 1 - wb - wc
            m = (wa >= -0.02) & (wb >= -0.02) & (wc >= -0.02)
            if not m.any():
                continue
            X, Y = X[m], Y[m]
            W = np.stack((wa[m], wb[m], wc[m]), 1).astype(np.float32)
            n = W @ N3[l]
            tg = W @ T3[l]
            m3 = normales[Y, X] * 2 - 1
            bt = np.cross(n, tg) * S[l[0]]
            pieza[Y, X] = k
            pos[Y, X] = W @ co[vi[l]]
            geo[Y, X] = n
            nor[Y, X] = tg * m3[:, 0:1] + bt * m3[:, 1:2] + n * m3[:, 2:3]
        me.free_tangents()
    nor /= np.maximum(np.linalg.norm(nor, axis=2, keepdims=True), 1e-6)
    geo /= np.maximum(np.linalg.norm(geo, axis=2, keepdims=True), 1e-6)
    return pieza, pos, nor, geo


def _mediana_local(img, ys, xs, radio=4):
    """Mediana de una ventana (muestreada) alrededor de cada téxel pedido."""
    lado = img.shape[0]
    pasos = range(-radio, radio + 1, 2)
    v = np.stack([img[np.clip(ys + dy, 0, lado - 1), np.clip(xs + dx, 0, lado - 1)] for dy in pasos for dx in pasos], 1)
    return np.median(v, 1)


def _quitar_motas(c, pieza, nombres, pos):
    """Puntos oscuros en la piel y rayitas claras en el paño: se cambian por la mediana de alrededor."""
    lum = c @ np.array((0.3, 0.59, 0.11), np.float32)
    total = 0
    for k, n in enumerate(nombres):
        z = _zona(n)
        if z not in ("piel", "azul", "pantalon"):
            continue
        ys, xs = np.nonzero(pieza == k)
        if not len(ys):
            continue
        med = np.concatenate([_mediana_local(lum, ys[i:i + 200000], xs[i:i + 200000], 6) for i in range(0, len(ys), 200000)])
        v = lum[ys, xs]
        if z == "piel":
            mal = v < med - 0.10
            if n == "cab_piel":
                mal &= False  # boca, párpados y nariz son líneas pintadas
        else:
            mal = (v > med + 0.16) & (v > 0.50)
            if n.startswith(("tor_chaleco", "tor_faldon")):  # garabatos oscuros del horneado en los costados (no la costura)
                mal |= (v < med - 0.045) & (np.abs(pos[ys, xs, 0]) > 0.10)
        if mal.any():
            y, x = ys[mal], xs[mal]
            cm = np.stack([_mediana_local(c[:, :, j], y, x, 8) for j in range(3)], 1)
            c[y, x] = cm
            total += int(mal.sum())
    print("MOTAS %d téxeles cambiados" % total)


def _vueltas(P, nombre):
    """Sombra de las vueltas de venda: bandas a lo largo del antebrazo o la espinilla, un poco en espiral."""
    sys.path.insert(0, AQUI)
    from bulto import ART
    k = np.ones(len(P), np.float32)
    paso = VENDAS_PASO[nombre[:3]]
    for signo, lado_x in ((-1, P[:, 0] < 0), (1, P[:, 0] >= 0)):
        if not lado_x.any():
            continue
        if nombre.startswith("bra"):  # eje del antebrazo (muñeca -> codo)
            eje = np.array(ART["codo"], np.float32) - np.array(ART["muneca"], np.float32)
            eje[0] *= signo
        else:
            eje = np.array((0.0, 0.0, 1.0), np.float32)
        eje /= np.linalg.norm(eje)
        Q = P[lado_x]
        c = Q.mean(0)
        u = np.cross(eje, (0.0, 1.0, 0.0))
        u /= np.linalg.norm(u)
        v = np.cross(eje, u)
        ang = np.arctan2((Q - c) @ v, (Q - c) @ u)
        f = np.mod(((Q - c) @ eje + 0.010 * np.sin(ang)) / paso, 1.0)
        # f=1 es el borde de abajo de la vuelta de encima: justo ahí, en sombra
        k[lado_x] = 1.0 - 0.24 * _paso(0.55, 0.88, f) * (1 - _paso(0.95, 1.0, f))
    return k


def _pintar_cuerpo(objs, lado, color, normales, aos, hecho):
    """color lineal horneado -> color sRGB final con la luz de arriba, los pliegues y las medianas de la lámina."""
    nombres = [o.name for o in objs]
    pieza, P, N, G = _rasterizar(objs, lado, normales)
    dentro = pieza >= 0
    base = H._srgb(H._rellenar(color, hecho & dentro))
    _quitar_motas(base, pieza, nombres, P)
    a1, a2 = aos
    a1 = _suavizar(_suavizar(_suavizar(a1, dentro), dentro), dentro)
    a2 = _suavizar(_suavizar(_suavizar(a2, dentro), dentro), dentro)

    a3 = a2
    for _ in range(12):
        a3 = _suavizar(a3, dentro)
    ys, xs = np.nonzero(dentro)
    idx = pieza[ys, xs]
    c = base[ys, xs]
    p, n = P[ys, xs], N[ys, xs]
    luz = 0.73 + 0.27 * _paso(-0.85, 0.65, n[:, 2])
    pliegue = 0.6 * _paso(0.0, 0.55, 0.95 - a1[ys, xs]) + 0.4 * _paso(0.0, 0.55, 0.90 - a2[ys, xs])
    sombra = np.ones(len(ys), np.float32)
    tinte = np.ones((len(ys), 3), np.float32)
    zonas = np.array([_zona(x) or "" for x in nombres])[idx]

    for k, nombre in enumerate(nombres):
        s = idx == k
        if not s.any() or nombre.startswith(LIMPIAS):
            continue
        z = _zona(nombre)
        fuerza = ZONAS[z][2] if z else 0.8
        lz = luz[s]
        oc = pliegue[s] * fuerza
        if nombre == "cab_piel":  # la cara limpia: mejillas sin pliegue y luz más suave
            q = p[s]
            oc = oc * np.where(np.abs(q[:, 0]) > 0.20, 0.35, 0.60)  # dentro de la oreja el rosa no se ensucia
            rosa = (_paso(0.0, 0.10, c[s][:, 0] - c[s][:, 1]) * _paso(0.235, 0.27, np.abs(q[:, 0])))[:, None]
            c[s] = c[s] * (1 + rosa * np.array((0.04, -0.05, -0.02), np.float32))
            cara = 1 - _paso(-0.14, -0.08, q[:, 1])  # la cara mira a -y
            lz = 1 - (1 - lz) * (1 - 0.3 * cara)
            oc = oc * (1 - 0.35 * cara)
        if nombre.startswith("bra_piel"):  # el brazo se levanta y gira: la sombra fuerte de la axila quedaba a la vista como una mancha
            brazo = _paso(0.78, 0.86, p[s][:, 2])  # la mano conserva la suya entre los dedos
            lz = 1 - (1 - lz) * (1 - 0.5 * brazo)
            oc = oc * (1 - 0.8 * brazo)
        if nombre == "tor_camisa":  # con el brazo adelantado se ve el fondo de la sisa: era una bolsa parda
            lz = 1 - (1 - lz) * 0.65
            oc = oc * 0.45
        sombra[s] = lz * (1 - 0.32 * oc)
        if z:
            tinte[s] = ZONAS[z][3]
        if z == "azul":  # paños casi pegados: la oclusión fina dibujaba garabatos en los costados
            oc = (0.4 * _paso(0.1, 0.6, 0.95 - a3[ys[s], xs[s]]) + 0.4 * _paso(0.0, 0.55, 0.90 - a2[ys[s], xs[s]])) * fuerza
            sombra[s] = lz * (1 - 0.32 * oc)
        if z == "venda":  # la malla reducida del bloque da rayas: luz de la malla suavizada y solo la sombra ancha
            lz = 0.74 + 0.26 * _paso(-0.85, 0.65, G[ys[s], xs[s], 2])
            sombra[s] = lz * (1 - 0.14 * _paso(0.1, 0.6, 0.9 - a3[ys[s], xs[s]]))
        if z == "venda":
            c[s] = np.array(ZONAS[z][1], np.float32) / 255  # fuera las rayitas del horneado
            sombra[s] *= _vueltas(p[s], nombre)
            sombra[s] *= np.where(p[s][:, 2] < 0.165, 0.76, 1.0) if nombre.startswith("pie") else 1.0
        if z == "azul":  # el canto gastado, más apagado
            lum = c[s] @ np.array((0.3, 0.59, 0.11), np.float32)
            med = np.median(lum)
            claro = _paso(med + 0.05, med + 0.20, lum)[:, None]
            c[s] = c[s] * (1 - 0.42 * claro) + np.median(c[s], 0) * (0.42 * claro)

    final = c * np.clip(1 - (1 - sombra)[:, None] * tinte, 0, 1)
    visible = (a1[ys, xs] > 0.85) & (n[:, 2] > -0.25)  # la mediana de la lámina es la de lo que se ve a la luz
    for z, f in ZONAS.items():
        s = zonas == z
        if f[1] is None or not s.any():
            continue
        antes = np.median(final[s & visible], 0)
        k = np.array(f[1], np.float32) / 255 / np.maximum(antes, 1e-3)
        final[s] *= k
        print("ZONA %-9s mediana %s -> %s" % (z, (antes * 255).astype(int), list(f[1])))
    out = base.copy()
    out[ys, xs] = np.clip(final, 0, 1)
    return H._rellenar(out, dentro)


def _pintar_espada(objs, lado, color, normales, aos, hecho):
    """Acero gris frío, bisel y mellas claros, óxido solo en vetas. Pensada para verse con el tono del juego en blanco."""
    nombres = [o.name for o in objs]
    pieza, P, N, G = _rasterizar(objs, lado, normales)
    dentro = pieza >= 0
    base = H._srgb(H._rellenar(color, hecho & dentro))
    a1 = _suavizar(_suavizar(aos[0], dentro), dentro)
    ys, xs = np.nonzero(dentro)
    idx = pieza[ys, xs]
    c = base[ys, xs]
    n, p = N[ys, xs], P[ys, xs]
    sombra = (0.80 + 0.20 * _paso(-0.85, 0.65, n[:, 2])) * (1 - 0.3 * _paso(0.0, 0.55, 0.95 - a1[ys, xs]))
    lum = np.array((0.3, 0.59, 0.11), np.float32)
    for k, nombre in enumerate(nombres):
        s = idx == k
        if not s.any():
            continue
        if nombre.startswith(("esp_hoja", "esp_canto")):
            q = c[s]
            veta = _paso(0.07, 0.20, q[:, 0] - q[:, 1])[:, None]  # solo lo claramente rojizo es óxido
            claro = nombre.startswith("esp_canto")
            acero = np.array((112, 119, 130) if not claro else (122, 128, 138), np.float32) / 255
            if nombre.startswith("esp_hoja"):
                v = p[s] - p[s].mean(0)
                plano = np.linalg.svd(v, full_matrices=False)[2][2]  # la normal de la cara plana de la hoja
                bisel = 1 - _paso(0.80, 0.97, np.abs(n[s] @ plano))
                acero = acero + (np.array((184, 192, 204), np.float32) / 255 - acero) * bisel[:, None]
            tono = np.clip(1 + 0.5 * (q @ lum - np.median(q @ lum)), 0.85, 1.12)[:, None]
            gris = acero * tono
            oxido = np.array((126, 72, 52), np.float32) / 255
            c[s] = gris * (1 - 0.8 * veta) + oxido * (0.8 * veta)
    out = base.copy()
    out[ys, xs] = np.clip(c * sombra[:, None], 0, 1)
    return H._rellenar(out, dentro)


def componer():
    rutas = {}
    hechos = {}
    lienzos = {}
    for g, lado in ATLAS.items():
        color = np.zeros((lado, lado, 3), np.float32)
        rm = np.zeros((lado, lado, 3), np.float32)
        normal = np.zeros((lado, lado, 3), np.float32)
        hecho = np.zeros((lado, lado), bool)
        for p in CUERPO + ["espada"]:
            f = os.path.join(CACHE, "cocido_%s_%s.npz" % (p, g))
            if (p == "espada") != (g == "espada") or not os.path.exists(f):
                continue
            z = np.load(f)
            m = z["acierto"]
            color[m] = z["color"][m]
            rm[m] = z["rm"][m]
            normal[m] = z["normal"][m]
            hecho |= m
        hechos[g] = hecho
        aos = [np.load(os.path.join(CACHE, "%s_%s.npy" % (q, g))).astype(np.float32) for q in ("ao", "aoancha")]
        rm = H._rellenar(rm, hecho)
        n = H._rellenar(normal, hecho) * 2 - 1
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
        lienzos[g] = (color, rm, n, hecho, aos)
    objs = abrir_escena([os.path.join(CACHE, "uv.blend")])
    for g, lado in ATLAS.items():
        color, rm, n, hecho, aos = lienzos.pop(g)
        gr = [o for o in objs if _grupo_atlas(o) == g]
        normales = (n * 0.5 + 0.5).astype(np.float32)
        if g == "ojos":
            final = H._srgb(H._rellenar(color, hecho))
        else:
            final = (_pintar_espada if g == "espada" else _pintar_cuerpo)(gr, lado, color, normales, aos, hecho)
        orm = rm.copy()
        orm[:, :, 0] = 1.0  # la oclusión ya va en el color
        nombre = {"piel": "goblin_tapadero_piel", "ropa": "goblin_tapadero_ropa", "ojos": "goblin_tapadero_ojos",
                  "espada": "espada_mellada"}[g]
        r = {"color": os.path.join(TEX, nombre + "_color.jpg"), "normal": os.path.join(TEX, nombre + "_normal.png"),
             "orm": os.path.join(TEX, nombre + "_orm.png")}
        H._guardar_img(r["color"], final.astype(np.float32), 95)
        H._guardar_img(r["normal"], (n * 0.5 + 0.5).astype(np.float32))
        H._guardar_img(r["orm"], np.clip(orm, 0, 1))
        rutas[g] = r

    objs = abrir_escena([os.path.join(CACHE, "uv.blend")])  # limpia: calc_tangents no deja rastro en lo exportado
    for o in objs:
        o.data.materials.clear()
    for m in list(bpy.data.materials):  # las de taller, fuera: los nombres finales quedan libres
        bpy.data.materials.remove(m)
    mats = {}
    for g, nombre in (("piel", "GoblinPiel"), ("ropa", "GoblinRopa"), ("ojos", "Ojos"), ("espada", "EspadaMellada")):
        r = dict(rutas[g])
        if g == "ojos":
            r = {"color": r["color"], "normal": r["normal"], "emision": r["color"], "emision_fuerza": 0.08}
        mats[g] = H.material_atlas(nombre, r, False)
        if g == "ojos":
            next(n for n in mats[g].node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Roughness"].default_value = 0.3
    for o in objs:
        o.data.materials.clear()
        o.data.materials.append(mats[_grupo_atlas(o)])
        for p in o.data.polygons:
            p.material_index = 0
    _astillas(objs, hechos)
    _cuello(objs, rutas)
    espada = [o for o in objs if _grupo_atlas(o) == "espada"]
    cuerpo = [o for o in objs if o not in espada]
    for o in cuerpo:
        print("PIEZA %-22s %6d tris" % (o.name, tris_de(o)))
    print("CUERPO %d triángulos, ESPADA %d" % (sum(map(tris_de, cuerpo)), sum(map(tris_de, espada))))
    # la espada: una malla, origen en el puño
    activo(espada[0])
    copias = []
    for o in espada:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        copias.append(c)
    bpy.ops.object.select_all(action="DESELECT")
    for c in copias:
        c.select_set(True)
    bpy.context.view_layer.objects.active = copias[0]
    bpy.ops.object.join()
    copias[0].name = copias[0].data.name = "EspadaMellada"
    ruta = os.path.join(JUEGO, "espada_mellada.glb")
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_yup=True, export_tangents=True,
                              export_normals=True, export_animations=False)
    print("GLB %s %.0f KB" % (ruta, os.path.getsize(ruta) / 1024))
    bpy.data.objects.remove(copias[0])
    for o in espada:
        bpy.data.objects.remove(o)
    bpy.ops.file.pack_all()
    guardar(os.path.join(JUEGO, "cuerpo_bajo.blend"))


def _astillas(objs, hechos):
    """Triángulos tan finos que no pillan ningún téxel: en vez de leer el relleno de la isla de al lado (motas del color
    de la piel en el pelo), se llevan, sin cambiar de forma, sobre una cara vecina que sí se horneó."""
    total = 0
    for o in objs:
        hecho = hechos[_grupo_atlas(o)]
        lado = hecho.shape[0]
        me = o.data
        uv = np.empty(len(me.loops) * 2, np.float32)
        me.uv_layers[0].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2)
        caras = [list(p.loop_indices) for p in me.polygons]
        cent = np.array([uv[c].mean(0) for c in caras])

        def vale(p):
            return bool(hecho[min(int(p[1] * lado), lado - 1), min(int(p[0] * lado), lado - 1)])

        def area(c):  # en téxeles
            q = uv[c] * lado
            a1, a2 = q[1:-1] - q[0], q[2:] - q[0]
            return 0.5 * float(np.abs(a1[:, 0] * a2[:, 1] - a1[:, 1] * a2[:, 0]).sum())

        buena = [vale(cent[i]) and area(c) >= 0.6 for i, c in enumerate(caras)]
        de_vert = {}
        for i, p in enumerate(me.polygons):
            for v in p.vertices:
                de_vert.setdefault(v, []).append(i)
        destino = {i: cent[i] for i, b in enumerate(buena) if b}
        frente = list(destino)
        while frente:
            sig = []
            for i in frente:
                for v in me.polygons[i].vertices:
                    for j in de_vert[v]:
                        if j not in destino:
                            destino[j] = destino[i]
                            sig.append(j)
            frente = sig
        nueva = uv.copy()
        for i, b in enumerate(buena):
            if not b and i in destino:
                nueva[caras[i]] = uv[caras[i]] - cent[i] + destino[i]
                total += 1
        me.uv_layers[0].data.foreach_set("uv", nueva.ravel())
        me.update()
    print("ASTILLAS %d caras sin téxel propio, llevadas a la vecina" % total)


def _cuello(objs, rutas):
    """La juntura del cuello: el escote del torso toma, cerca del cuello de la cabeza, sus mismas normales."""
    cab = next((o for o in objs if o.name == "cab_piel"), None)
    tor = next((o for o in objs if o.name.startswith("tor_piel")), None)
    if cab is None or tor is None:
        print("AVISO sin cab_piel o tor_piel: no se iguala el cuello")
        return
    V, F = H._tris_mundo([cab])
    bvh = BVHTree.FromPolygons(V.tolist(), F.tolist(), all_triangles=True)
    me = tor.data
    # Las dos pieles del cuello van a milímetros y, reducidas, se cruzan en dientes de sierra: la del torso se mete por dentro.
    metidos = 0
    for v in me.vertices:
        eje = Vector((0, 0, v.co.z))
        r = v.co - eje
        if v.co.z < 1.09 or r.length < 0.04:
            continue
        hit = bvh.ray_cast(eje, r.normalized(), 0.2)
        if hit[0] is not None and -0.02 < r.length - (hit[3] - 0.007) < 0.03 and r.length > hit[3] - 0.007:
            v.co = eje + r.normalized() * (hit[3] - 0.007)
            metidos += 1
    me.update()
    print("CUELLO %d vértices del torso metidos bajo la piel de la cabeza" % metidos)
    normales = [v.normal.copy() for v in me.vertices]
    cn = [n.vector.copy() for n in cab.data.vertex_normals]
    n_cambiadas = 0
    from mathutils.interpolate import poly_3d_calc
    for v in me.vertices:
        p, _, i, d = bvh.find_nearest(v.co)
        if i is None or d > 0.022:
            continue
        t = F[i].tolist()
        w = poly_3d_calc([Vector(V[k]) for k in t], p)
        nc = sum((cn[k] * x for k, x in zip(t, w)), Vector()).normalized()
        k = 1 - min(max((d - 0.004) / 0.018, 0), 1)
        normales[v.index] = (normales[v.index] * (1 - k) + nc * k).normalized()
        n_cambiadas += 1
    me.normals_split_custom_set_from_vertices(normales)
    print("CUELLO normales igualadas en %d vértices del escote" % n_cambiadas)


VISTAS = ("frente", "espalda", "cara")
LIBRES = (("tres", 35, 14), ("juego", 30, 50), ("juego_atras", 160, 50))


def _renders(prefijo):
    for v in VISTAS:
        r = T.medir(v, 2 if v != "cara" else 3, "BLENDER_EEVEE", 24)
        fila = T.fila_de(r)
        T.guardar(os.path.join(HOJAS, "_%s_%s.png" % (prefijo, v)), fila)
        print("MEDIDA %s %s %s" % (prefijo, v, T.resumen(r)))
    for n, az, el in LIBRES:
        img = T.render_libre((0, 0, 0.87), az, el, 1.75, 1100, 1250, motor="BLENDER_EEVEE", muestras=24)
        T.guardar(os.path.join(HOJAS, "_%s_%s.png" % (prefijo, n)), img)


def hoja_alta():
    T.nueva()
    T.cargar_partes(CUERPO)
    _renders("alta")


def _leer_png(ruta):
    im = bpy.data.images.load(ruta, check_existing=False)
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)[::-1, :, :3]


def hoja_baja():
    """Hojas alta | baja: en las vistas de la ficha, [lámina | alta | contorno] arriba y [lámina | baja | contorno] abajo."""
    T.nueva()
    bpy.ops.wm.open_mainfile(filepath=os.path.join(JUEGO, "cuerpo_bajo.blend"))
    _renders("baja")
    for v in VISTAS:
        a = _leer_png(os.path.join(HOJAS, "_alta_%s.png" % v))
        b = _leer_png(os.path.join(HOJAS, "_baja_%s.png" % v))
        T.guardar(os.path.join(HOJAS, "alta_baja_%s.png" % v), T.apilar([a, b]))
    fila = []
    for n, _, _ in LIBRES:
        fila.append([_leer_png(os.path.join(HOJAS, "_%s_%s.png" % (p, n))) for p in ("alta", "baja")])
    for (n, _, _), (a, b) in zip(LIBRES, fila):
        T.guardar(os.path.join(HOJAS, "alta_baja_%s.png" % n), np.concatenate([a, np.full((a.shape[0], 10, 3), 0.15), b], 1))
    for f in os.listdir(HOJAS):
        if f.startswith("_"):
            if f.startswith("_baja"):
                os.remove(os.path.join(HOJAS, f))
    print("HOJAS en", HOJAS)


PASOS = {"copiar": copiar, "recorte": recorte, "uv": uv, "ao": ao, "componer": componer, "hoja_alta": hoja_alta,
         "hoja_baja": hoja_baja}

if __name__ == "__main__":
    for a in ARGS:
        if a == "borrador":
            continue
        t0 = time.time()
        if a.startswith("baja:"):
            baja(a[5:])
        elif a.startswith("cocer:"):
            cocer(a[6:])
        else:
            PASOS[a]()
        print("PASO %s en %.1f s" % (a, time.time() - t0), flush=True)
