# -*- coding: utf-8 -*-
"""Horneado del asesino entero, por grupos cacheados. La tabla de piezas está en cuerpo_piezas.json.

    lanzar.ps1 herramientas\\blender\\asesino\\hornear_cuerpo.py -Argumentos "lista"
    herramientas\\blender\\asesino\\hornear_cuerpo.ps1 [-Parte torso] [-Borrador]   lo pendiente, en tandas de ~1 min
    ... -Argumentos "plan"               qué queda pendiente y en qué tandas
    ... -Argumentos "grupos capa,faja"   solo esos grupos            (añadir "forzar" para ignorar la caché)
    ... -Argumentos "componer"           atlas global, cuerpo_bajo.blend y GLB de prueba
    ... -Argumentos "comparar"           renders alta | baja

Cada grupo se hornea en una tesela propia (output/asesino/partes/tmp/horneado/<grupo>.blend + .npz). "componer"
reempaqueta las islas de todos en los atlas y remuestrea las teselas (girando las normales con cada isla), así que
cambiar una pieza solo rehornea los grupos que la usan o la tienen de vecina (huella de cada objeto, leída de un
manifiesto que se rehace al cambiar la fecha del .blend). Las partes se leen de una copia y cada grupo carga solo
sus objetos.
"""
import os
import sys
import ast
import re
import shutil
import json
import math
import time
import zlib
import fnmatch
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
from mathutils.kdtree import KDTree  # noqa: E402
import taller as T  # noqa: E402
import hornear as H  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
TABLA = json.load(open(os.path.join(AQUI, "cuerpo_piezas.json"), encoding="utf-8"))
BORRADOR = "borrador" in sys.argv  # pasada rápida de prueba: cuarta parte de resolución, pocas muestras, su caché
CACHE = os.path.join(T.PARTES, "tmp", "horneado" + ("_borrador" if BORRADOR else ""))
ORIGEN = os.path.join(T.PARTES, "tmp", "horneado_origen")
MUESTRAS = {"cobertura": 1, "color": 32, "emision": 32, "rm": 8, "ao": 48, "normal": 8}
if BORRADOR:
    MUESTRAS = {"cobertura": 1, "color": 6, "emision": 4, "rm": 2, "ao": 12, "normal": 2}
    for _a in TABLA["atlas"].values():
        _a["lado"] //= 4
        _a["densidad_horneo"] //= 4
VERSION = 3
MARGEN_TAPADO = 0.015
CANALES = ("cobertura", "color", "emision", "rm", "ao", "normal")
AO_DIST = 0.02


# ------------------------------------------------------------------ fichas: saber qué hay sin cargarlo
class Ficha(dict):
    """Lo que hace falta saber de un objeto de una parte sin tenerlo en memoria."""
    name = property(lambda self: self["name"])


_COPIADAS = {}


def _fuente(parte):
    return os.path.join(T.PARTES, parte + ".blend")


def _ruta_parte(parte):
    """Copia de la parte (los escultores pueden guardarla mientras se lee). Una sola por proceso."""
    if parte in _COPIADAS:
        return _COPIADAS[parte]
    os.makedirs(ORIGEN, exist_ok=True)
    copia = os.path.join(ORIGEN, parte + ".blend")
    for _ in range(20):
        a = os.stat(_fuente(parte))
        if os.path.exists(copia):
            c = os.stat(copia)
            if c.st_size == a.st_size and abs(c.st_mtime - a.st_mtime) < 0.01:
                break
        shutil.copy2(_fuente(parte), copia)
        b = os.stat(_fuente(parte))
        if (a.st_size, a.st_mtime_ns) == (b.st_size, b.st_mtime_ns):
            break
        time.sleep(3)
    else:
        raise RuntimeError("%s.blend no para de cambiar" % parte)
    print("FUENTE %s guardada %s" % (parte, time.strftime("%H:%M:%S", time.localtime(os.stat(copia).st_mtime))), flush=True)
    _COPIADAS[parte] = copia
    return copia


def fichas_de(parte):
    """Manifiesto de una parte (se rehace solo cuando cambia la fecha o el tamaño de su .blend)."""
    st = os.stat(_ruta_parte(parte))  # la copia conserva fecha y tamaño
    sello = "%d:%d" % (st.st_mtime_ns, st.st_size)
    ruta = os.path.join(CACHE, "manifiesto_%s.json" % parte)
    if os.path.exists(ruta):
        d = json.load(open(ruta, encoding="utf-8"))
        if d["sello"] == sello:
            return [Ficha(o) for o in d["objetos"]]
    T.nueva()
    obs = []
    for c in T.cargar_partes([parte]):
        obs += [o for o in c.all_objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    res = []
    for o in obs:
        lo, hi = _bbox(o)
        res.append({"name": o.name, "_parte": parte, "zona": o.get("zona", parte), "pelusa": int(o.get("pelusa", 0)),
                    "lo": [float(x) for x in lo], "hi": [float(x) for x in hi], "caras": len(o.data.polygons),
                    "huella": _huella(o), "mats": [m.material.name for m in o.material_slots if m.material]})
    os.makedirs(CACHE, exist_ok=True)
    tmp = ruta + ".%d" % os.getpid()
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump({"sello": sello, "objetos": res}, f)
    os.replace(tmp, ruta)
    print("MANIFIESTO %s: %d objetos" % (parte, len(res)), flush=True)
    return [Ficha(o) for o in res]


def fichas():
    res = []
    for parte in TABLA["partes"]:
        if not os.path.exists(_fuente(parte)):
            print("AVISO falta la parte", parte, flush=True)
            continue
        res += fichas_de(parte)
    return res


def cargar(pedidas, limite_caras=None):
    """Añade a la escena solo esos objetos. Devuelve {nombre: objeto}. limite_caras: decima las altas mayores."""
    res = {}
    if limite_caras:  # las grandes entran y se aligeran de una en una: nunca están todas enteras a la vez
        grandes = list({f.name: f for f in pedidas if f["caras"] > limite_caras and not f["pelusa"]}.values())
        if grandes and (len(grandes) > 1 or len(pedidas) > 1):
            for f in grandes:
                res[f.name] = _ligera(f, limite_caras)
            pedidas = [f for f in pedidas if f.name not in res]
    for parte in TABLA["partes"]:
        # sin repetidos: pedir dos veces el mismo objeto a libraries.load tumba Blender
        nombres = list(dict.fromkeys(f.name for f in pedidas if f["_parte"] == parte))
        if not nombres:
            continue
        with bpy.data.libraries.load(_ruta_parte(parte), link=False) as (de, a):
            a.objects = list(nombres)
        for nombre, o in zip(nombres, a.objects):
            o["_parte"] = parte
            bpy.context.scene.collection.objects.link(o)
            o.hide_viewport = False
            res[nombre] = o
    bpy.context.view_layer.update()
    if limite_caras:
        for o in res.values():
            if not o.get("pelusa") and len(o.data.polygons) > limite_caras:
                m = o.modifiers.new("d", "DECIMATE")
                m.ratio = limite_caras / len(o.data.polygons)
                H._aplicar(o)
    return res


def _ligera(f, limite_caras):
    """Versión decimada de un objeto que solo tapa o da oclusión, guardada por su huella: se calcula una vez."""
    ruta = os.path.join(T.PARTES, "tmp", "horneado_ligeros", "%s_%d_%d.blend" % (f.name, f["huella"], limite_caras))
    if os.path.exists(ruta):
        with bpy.data.libraries.load(ruta, link=False) as (de, a):
            a.objects = list(de.objects)
        o = a.objects[0]
        bpy.context.scene.collection.objects.link(o)
        return o
    o = cargar([f])[f.name]
    m = o.modifiers.new("d", "DECIMATE")
    m.ratio = limite_caras / len(o.data.polygons)
    H._aplicar(o)
    o.data.materials.clear()
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    tmp = "%s_%d.blend" % (ruta[:-6], os.getpid())  # dos procesos pueden calcular la misma a la vez
    bpy.data.libraries.write(tmp, {o}, fake_user=True)
    os.replace(tmp, ruta)
    return o


def memoria_gb():
    """Pico de memoria de este proceso (Windows)."""
    import ctypes
    from ctypes import wintypes

    class C(ctypes.Structure):
        _fields_ = [("cb", wintypes.DWORD), ("fallos", wintypes.DWORD)] + [
            (n, ctypes.c_size_t) for n in ("pico", "ws", "a", "b", "c", "d", "e", "f")]

    c = C()
    c.cb = ctypes.sizeof(C)
    k = ctypes.windll.kernel32
    k.GetCurrentProcess.restype = wintypes.HANDLE
    k.K32GetProcessMemoryInfo.argtypes = [wintypes.HANDLE, ctypes.c_void_p, wintypes.DWORD]
    k.K32GetProcessMemoryInfo(k.GetCurrentProcess(), ctypes.byref(c), c.cb)
    return c.pico / 1024 ** 3


def _casan(objetos, patrones):
    return [o for o in objetos if any(fnmatch.fnmatchcase(o.name, p) for p in patrones)]


def grupos(objetos):
    """Expande la tabla contra los objetos que hay. Lo que no salga en la tabla va a grupos 'resto_*'."""
    res, usados = [], set()
    for g in TABLA["grupos"]:
        for L in (("I", "D") if "{L}" in g["g"] else ("",)):
            def pats(k):
                return [p.replace("{L}", L) for p in g.get(k, [])]
            geo = [o for o in _casan(objetos, pats("o")) if o.name not in usados and not o.get("pelusa")]
            if not geo:
                continue
            det = _casan(objetos, pats("d"))
            usados.update(o.name for o in geo + det)
            parte = geo[0]["_parte"]
            extra = {"filtro": g.get("filtro"), "jaula": g.get("jaula")}
            res.append({"nombre": g["g"].replace("{L}", L), "geo": geo, "detalle": det, "tris": g["t"],
                        "atlas": g.get("a", TABLA["partes"][parte]), "peso": g.get("p", 1.0), "voxel": g.get("v"),
                        "tapa": _casan(objetos, pats("tapa")), "zona": geo[0].get("zona", parte),
                        "malla": g.get("malla"), "lado": L, **extra})
    for o in objetos:
        if o.name in usados or o.get("pelusa"):
            continue
        parte, zona = o["_parte"], o.get("zona", o["_parte"])
        nombre = "resto_%s_%s" % (parte, zona)
        g = next((r for r in res if r["nombre"] == nombre), None)
        if g is None:
            g = {"nombre": nombre, "geo": [], "detalle": [], "tris": 0, "atlas": TABLA["partes"][parte],
                 "peso": 1.0, "voxel": None, "tapa": [], "zona": zona, "malla": None, "lado": "", "filtro": None,
                 "jaula": None}
            res.append(g)
        g["geo"].append(o)
        g["tris"] += TABLA["resto"]["t"]
    huerfanas = [o.name for o in objetos if o.get("pelusa") and o.name not in usados]
    if huerfanas:
        print("AVISO pelusa sin grupo:", huerfanas)
    return res


def _bbox(o):
    c = np.array([o.matrix_world @ Vector(v) for v in o.bound_box])
    return c.min(0), c.max(0)


def vecinos(g, objetos):
    """Lo que se mueve con el grupo y está cerca: lo único que puede oscurecerle."""
    zonas = TABLA["vecinos_zona"].get(g["zona"], [g["zona"]])
    cajas = [(np.array(o["lo"]), np.array(o["hi"])) for o in g["geo"]]
    lo = np.min([c[0] for c in cajas], axis=0) - 0.04
    hi = np.max([c[1] for c in cajas], axis=0) + 0.04
    propios = {o.name for o in g["geo"] + g["detalle"]}
    res = []
    for o in objetos:
        if o.name in propios or o.get("pelusa") or o.get("zona") not in zonas:
            continue
        a, b = np.array(o["lo"]), np.array(o["hi"])
        if (a <= hi).all() and (b >= lo).all():
            res.append(o)
    return res


def _huella(o):
    me = o.data
    co = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    extra = 0
    for n in ("Col",):
        a = me.attributes.get(n)
        if a is not None and a.domain == "POINT":
            c = np.empty(len(a.data) * 4, np.float32)
            a.data.foreach_get("color", c)
            extra = zlib.crc32(c.tobytes())
    a = me.attributes.get("claro")
    if a is not None:
        c = np.empty(len(a.data), np.int32)
        a.data.foreach_get("value", c)
        extra = zlib.crc32(c.tobytes(), extra)
    mats = ",".join(s.material.name for s in o.material_slots if s.material)
    return zlib.crc32(co.tobytes() + mats.encode(), extra)


def clave(g, vec):
    anillos = _anillos(g)
    d = [VERSION, g["tris"], g["atlas"], g["peso"], g["voxel"], anillos, TABLA["atlas"][g["atlas"]]["densidad_horneo"],
         MARGEN_TAPADO]
    for k in ("filtro", "jaula"):
        if g[k]:
            d.append([k, g[k]])
    for k, lista in (("geo", g["geo"]), ("det", g["detalle"]), ("tapa", g["tapa"]), ("vec", vec)):
        d.append([k] + sorted("%s:%d" % (o.name, o["huella"]) for o in lista))
    return "%08x" % zlib.crc32(json.dumps(d).encode())


# ------------------------------------------------------------------ geometría de la baja
def _dedos():
    """Articulaciones de la mano izquierda, leídas de DEDOS y PULGAR de torso.py."""
    s = open(os.path.join(AQUI, "torso.py"), encoding="utf-8").read()
    dedos = ast.literal_eval(re.search(r"^DEDOS = (\{.*?^\})", s, re.M | re.S).group(1))
    pulgar = ast.literal_eval(re.search(r"^PULGAR = (\[.*?\])", s, re.M).group(1))
    res = []
    for pts, e in dedos.values():
        for i in range(3):
            eje = np.subtract(pts[i + 1], pts[max(i - 1, 0)])
            res.append({"c": list(pts[i]), "eje": [float(x) for x in eje], "r": (0.0110, 0.0095, 0.0088)[i] * e})
    for i, r in ((1, 0.013), (2, 0.0115)):
        res.append({"c": list(pulgar[i]), "eje": [float(x) for x in np.subtract(pulgar[i + 1], pulgar[i - 1])], "r": r})
    return res


def _anillos(g):
    res = []
    for k, lista in list(TABLA["anillos"].items()) + [("mano_{L}", _dedos())]:
        for L in (("I", "D") if "{L}" in k else ("",)):
            if k.replace("{L}", L) != g["nombre"]:
                continue
            for a in lista:
                c, e = list(a["c"]), list(a["eje"])
                if L == "D":
                    c[0], e[0] = -c[0], -e[0]
                res.append({"c": c, "eje": e, "r": a["r"]})
    return res


def anillos(ob, lista, paso=0.0042):
    """Tres anillos de aristas en cada articulación (corte por planos perpendiculares al eje) para que doble."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for a in lista:
        c, e = Vector(a["c"]), Vector(a["eje"]).normalized()
        k = min(paso, a["r"] * 0.45)
        for d in (-k, 0.0, k):
            p = c + e * d
            caras = []
            for f in bm.faces:
                v = f.calc_center_median() - p
                h = v.dot(e)
                if abs(h) < 0.03 and (v - e * h).length < a["r"]:
                    caras.append(f)
            geom = list(set(caras) | {ed for f in caras for ed in f.edges} | {vv for f in caras for vv in f.verts})
            if geom:
                bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=p, plane_no=e)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=2e-4)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.shade_smooth()


def _direcciones(n=64):
    i = np.arange(n) + 0.5
    z = 1 - 2 * i / n
    f = i * math.pi * (3 - 5 ** 0.5)
    r = np.sqrt(1 - z * z)
    return [Vector((float(a), float(b), float(c))) for a, b, c in zip(r * np.cos(f), r * np.sin(f), z)]


def visibilidad(ob, tapas):
    """Por cara: fracción de rayos (semiesfera exterior) que escapan, mirando lo que la cubre y ella misma."""
    V, F = H._tris_mundo([ob] + tapas)
    bvh = BVHTree.FromPolygons(V.tolist(), F.tolist())
    dirs = _direcciones()
    res = np.zeros(len(ob.data.polygons), np.float32)
    me = ob.data
    for i, p in enumerate(me.polygons):
        n = p.normal
        c = p.center
        puntos = [c] + [c.lerp(me.vertices[v].co, 0.75) for v in p.vertices]
        ds = [d for d in dirs if d.dot(n) > 0.15]
        libres = 0
        for j, d in enumerate(ds):
            o = puntos[j % len(puntos)] + n * 0.0006
            if bvh.ray_cast(o, d, 1.0)[0] is None:
                libres += 1
        res[i] = libres / max(len(ds), 1)
    return res


def quitar_tapadas(ob, tapas):
    """Borra las caras que ningún rayo ve, dejando MARGEN_TAPADO bajo cada borde de lo que se ve."""
    vis = visibilidad(ob, tapas)
    polis = ob.data.polygons
    visibles = [i for i in range(len(polis)) if vis[i] > 0.03]
    if not visibles or len(visibles) == len(polis):
        return 0
    kd = KDTree(len(visibles))
    for k, i in enumerate(visibles):
        kd.insert(polis[i].center, k)
    kd.balance()
    quitar = {i for i in range(len(polis)) if vis[i] <= 0.03 and kd.find(polis[i].center)[2] > MARGEN_TAPADO}
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in quitar], context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    return len(quitar)


def _filtrar(o, atributo):
    """Copia de o solo con las caras cuyo atributo por vértice vale 1 (los mechones principales del pelo)."""
    a = o.data.attributes.get(atributo)
    if a is None:
        return o
    v = np.empty(len(a.data), np.int32)
    a.data.foreach_get("value", v)
    V, F = H._tris_mundo([o])
    F = F[(v[F] > 0).all(axis=1)]
    if not len(F):
        return o
    usados, F = np.unique(F, return_inverse=True)
    return T._objeto(o.name + "_" + atributo, V[usados], F.reshape(-1, 3))


def construir_baja(g):
    t0 = time.time()
    origen = [_filtrar(o, g["filtro"]) for o in g["geo"]] if g["filtro"] else g["geo"]
    n0 = 0
    for o in origen:
        o.data.calc_loop_triangles()
        n0 += len(o.data.loop_triangles)
    quitadas = 0.0
    if g["tapa"]:
        media = H.reducir(origen, min(g["tris"] * 4, n0), g["nombre"] + "_m", voxel=g["voxel"])
        total = len(media.data.polygons)
        quitadas = quitar_tapadas(media, g["tapa"]) / max(total, 1)
        ob = H.reducir(media, g["tris"], g["nombre"])
        bpy.data.objects.remove(media)
    else:
        ob = H.reducir(origen, g["tris"], g["nombre"], voxel=g["voxel"])
    for o in origen:
        if o not in g["geo"]:
            bpy.data.objects.remove(o)
    if _anillos(g):
        anillos(ob, _anillos(g))
    ob["zona"] = g["zona"]
    ob["grupo"] = g["nombre"]
    if g["malla"]:
        ob["malla"] = g["malla"]
    print("GRUPO %s: %d -> %d tris, tapado quitado %.0f %%, %.1f s"
          % (g["nombre"], n0, len(ob.data.polygons), quitadas * 100, time.time() - t0), flush=True)
    return ob, quitadas


def desplegar_tesela(ob, g):
    """Cartas y empaquetado propio. Devuelve (lado de la tesela, unidades de UV por unidad de mundo)."""
    interior = np.ones(len(ob.data.polygons))
    if len(ob.data.polygons) < 12000:
        interior[visibilidad(ob, g["tapa"]) < 0.2] = 0.45  # forros y caras de dentro: menos texel
    while ob.data.uv_layers:
        ob.data.uv_layers.remove(ob.data.uv_layers[0])
    ob.data.uv_layers.new(name=H.UVN)
    H._cartas(ob, 70, list(interior))

    def area():
        t = H._uvs(ob).astype(np.float64).reshape(-1, 3, 2)
        a, b = t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
        return np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]).sum() / 2

    antes = area()  # en unidades de mundo (ya con el interior encogido)
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    lado = 512
    dens = TABLA["atlas"][g["atlas"]]["densidad_horneo"] * g["peso"]
    for _ in range(2):
        H._editar([ob])
        bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=3.0 / lado, shape_method="CONCAVE")
        bpy.ops.object.mode_set(mode="OBJECT")
        escala = math.sqrt(area() / antes)
        lado = int(np.clip(math.ceil(dens / escala / 64) * 64, 128, 2048))
    return lado, escala


def _mas_cercano(objetos, p, tope):
    """(punto, normal, distancia) de la superficie más próxima entre varios objetos sin transformación."""
    mejor = None
    for o in objetos:
        ok, loc, nor, _ = o.closest_point_on_mesh(p, distance=tope)
        if ok:
            d = (loc - p).length
            if mejor is None or d < mejor[2]:
                mejor = (loc, nor, d)
    return mejor


def medir_jaula(ob, altas):
    """Cuánto asoma la alta por fuera de la baja, mirando desde la baja hacia fuera (así los huecos de lo quitado
    no cuentan). Usa el árbol interno de Blender: las piezas van sin transformación."""
    me, d = ob.data, []
    muestras = [(p.center, p.normal) for p in me.polygons] + [(v.co, v.normal) for v in me.vertices]
    for c, n in muestras:
        mejor = None
        for o in altas:
            ok, loc, nor, _ = o.ray_cast(c + n * 1e-6, n, distance=0.008)
            if ok and (mejor is None or (loc - c).length < mejor[0]):
                mejor = ((loc - c).length, nor)
        if mejor is not None and mejor[1].dot(n) > 0:  # se sale de la alta: la alta está por fuera
            d.append(mejor[0])
    d = float(np.percentile(d, 98)) if d else 0.0
    return float(np.clip(d * 1.3 + 0.0006, 0.001, 0.006))


def hornear_grupo(g, todas, forzar=False):
    t0 = time.time()
    vec = vecinos(g, todas)
    k = clave(g, vec)
    rnpz = os.path.join(CACHE, g["nombre"] + ".npz")
    if not forzar and os.path.exists(rnpz):
        with np.load(rnpz) as z:
            if str(z["clave"]) == k:
                print("CACHE %s al día" % g["nombre"], flush=True)
                return
    T.nueva()
    propios = g["geo"] + g["detalle"]
    nombres = {f.name for f in propios}
    obs = {}
    if g["tapa"]:
        obs.update(cargar([f for f in g["tapa"] if f.name not in nombres], limite_caras=60000))
    obs.update(cargar(propios))
    g = dict(g, **{c: [obs[f.name] for f in g[c]] for c in ("geo", "detalle", "tapa")})
    ob, quitadas = construir_baja(g)
    lado, escala = desplegar_tesela(ob, g)
    resto = [f for f in vec if f.name not in obs]  # solo dan oclusión: con poca malla basta
    obs.update(cargar(resto, limite_caras=30000))
    vec = [obs[f.name] for f in vec]
    objetos = list(obs.values())

    fuentes = g["geo"] + g["detalle"]
    visibles = {o.name for o in fuentes + vec}
    for o in objetos:
        o.hide_render = o.name not in visibles
        o.hide_set(False)
    jaula = g["jaula"] or medir_jaula(ob, g["geo"])
    if g["detalle"]:
        hilos = [o for o in g["detalle"] if not o.get("pelusa")]
        if hilos:  # que la jaula pase por encima de puntadas y bordados
            V, _ = H._tris_mundo(hilos)
            d = []
            for p in V[::max(len(V) // 8000, 1)].tolist():
                p = Vector(p)
                c = _mas_cercano([ob], p, 0.008)
                if c and c[1].dot(p - c[0]) > 0:
                    d.append(c[2])
            if d:
                jaula = max(jaula, float(np.percentile(d, 99)) + 0.0006)
        if g["jaula"]:
            jaula = g["jaula"]
        if any(o.get("pelusa") for o in g["detalle"]):
            jaula = max(jaula, 0.004)

    T._preparar(32)
    sc = bpy.context.scene
    sc.render.use_persistent_data = False  # memoria antes que medio segundo
    sc.cycles.use_adaptive_sampling = False
    bk = sc.render.bake
    bk.use_selected_to_active, bk.use_clear, bk.margin, bk.use_cage = True, False, 0, False
    bk.normal_space = "TANGENT"
    sc.world.light_settings.distance = AO_DIST
    for r in ("visible_camera", "visible_diffuse", "visible_glossy", "visible_transmission", "visible_volume_scatter",
              "visible_shadow"):
        setattr(ob, r, False)
    mat = bpy.data.materials.new("_horneo")
    mat.use_nodes = True
    nodo = mat.node_tree.nodes.new("ShaderNodeTexImage")
    mat.node_tree.nodes.active = nodo
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    mats = list({s.material for a in fuentes + vec for s in a.material_slots if s.material})

    buf = {}
    for canal in CANALES:
        img = bpy.data.images.new("_h", lado, lado, alpha=True, float_buffer=True)
        img.colorspace_settings.name = "Non-Color"
        img.pixels.foreach_set(np.zeros(lado * lado * 4, np.float32))
        nodo.image = img
        deshacer = H._cablear(mats, canal) if canal in ("cobertura", "color", "emision", "rm") else []
        sc.cycles.samples = MUESTRAS[canal]
        tipo = {"ao": "AO", "normal": "NORMAL"}.get(canal, "EMIT")
        bpy.ops.object.select_all(action="DESELECT")
        for a in fuentes:
            a.select_set(True)
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.bake(type=tipo, use_selected_to_active=True, use_clear=False, margin=0, cage_extrusion=jaula,
                            max_ray_distance=jaula * 3.0)
        H._descablear(deshacer)
        d = np.empty(lado * lado * 4, np.float32)
        img.pixels.foreach_get(d)
        buf[canal] = d.reshape(lado, lado, 4)[:, :, :3].copy()
        bpy.data.images.remove(img)

    isla = H._raster([ob], lado) > 0
    acierto = buf["cobertura"][:, :, 0] > 0.5
    fallos = float((isla & ~acierto).sum()) / max(isla.sum(), 1)
    for c in ("color", "emision", "rm", "ao", "normal"):
        buf[c] = H._rellenar(buf[c], acierto)
    os.makedirs(CACHE, exist_ok=True)
    np.savez(rnpz, clave=k, lado=lado, escala=escala, jaula=jaula, fallos=fallos, quitadas=quitadas,
             color=buf["color"].astype(np.float16), emision=buf["emision"].astype(np.float16),
             rm=buf["rm"].astype(np.float16), ao=buf["ao"][:, :, 0].astype(np.float16),
             normal=buf["normal"].astype(np.float16))
    ob.data.materials.clear()
    bpy.data.libraries.write(os.path.join(CACHE, g["nombre"] + ".blend"), {ob}, compress=True)
    bpy.data.objects.remove(ob)
    bpy.data.materials.remove(mat)
    print("HORNEADO %s: tesela %d, jaula %.4f, sin acierto %.2f %%, %d vecinos, %.1f s"
          % (g["nombre"], lado, jaula, fallos * 100, len(vec), time.time() - t0), flush=True)
    print("MEMORIA pico %.2f GB" % memoria_gb(), flush=True)


def hornear(seleccion, forzar=False):
    objetos = fichas()
    gs = grupos(objetos)
    for g in seleccion(gs):
        try:
            hornear_grupo(g, objetos, forzar)
        except Exception as e:  # un grupo roto no tumba la tanda
            import traceback
            traceback.print_exc()
            print("Error en el grupo %s: %s" % (g["nombre"], e), flush=True)
            if bpy.context.object is not None and bpy.context.object.mode != "OBJECT":
                bpy.ops.object.mode_set(mode="OBJECT")


def al_dia(g, todas):
    r = os.path.join(CACHE, g["nombre"] + ".npz")
    if not (os.path.exists(r) and os.path.exists(r[:-4] + ".blend")):
        return False
    with np.load(r) as z:
        return str(z["clave"]) == clave(g, vecinos(g, todas))


def plan(colas=1, segundos=60, parte=None):
    """Reparte lo pendiente en tandas de alrededor de un minuto."""
    todas = fichas()
    pend = [g for g in grupos(todas) if (parte is None or g["geo"][0]["_parte"] == parte) and not al_dia(g, todas)]
    coste = {g["nombre"]: 12 + sum(o["caras"] for o in g["geo"] + g["detalle"] + vecinos(g, todas)) / 45000
             for g in pend}
    tandas, peso = [], []
    for n in sorted(coste, key=lambda n: -coste[n]):
        i = next((i for i in range(len(tandas)) if peso[i] + coste[n] <= segundos), None)
        if i is None:
            tandas.append([n])
            peso.append(coste[n])
        else:
            tandas[i].append(n)
            peso[i] += coste[n]
    for i, t in enumerate(tandas):
        print("PLAN %d %s" % (i % colas, ",".join(t)))
    print("PENDIENTES %d grupos en %d tandas" % (len(pend), len(tandas)))


def tanda(k, n):
    """Reparte los grupos en n montones de coste parecido (caras de origen)."""
    def sel(gs):
        coste = lambda g: sum(o["caras"] for o in g["geo"] + g["detalle"]) + 150000  # noqa: E731
        montones, peso = [[] for _ in range(n)], [0] * n
        for g in sorted(gs, key=lambda g: (-coste(g), g["nombre"])):
            i = peso.index(min(peso))
            montones[i].append(g)
            peso[i] += coste(g)
        return montones[k - 1]
    return sel


# ------------------------------------------------------------------ composición
def _muestrear(a, x, y):
    """Bilineal de a(h,w,c) en coordenadas de texel."""
    h, w = a.shape[:2]
    x = np.clip(x, 0, w - 1.001)
    y = np.clip(y, 0, h - 1.001)
    i, j = x.astype(int), y.astype(int)
    fx, fy = (x - i)[:, None], (y - j)[:, None]
    return ((a[j, i] * (1 - fx) + a[j, i + 1] * fx) * (1 - fy)
            + (a[j + 1, i] * (1 - fx) + a[j + 1, i + 1] * fx) * fy)


def _remuestrear(ob, viejo, npz, destino, hecho, lado, ganancia=None, mate=None, tono=None, engorda=0):
    """Pasa las teselas de un grupo al atlas, triángulo a triángulo."""
    tes = {k: npz[k].astype(np.float32) for k in ("color", "emision", "rm", "normal")}
    tes["ao"] = npz["ao"].astype(np.float32)[:, :, None]
    _retocar(tes, tono, engorda)
    if mate:  # pelo: el relieve de mechón sobre tiras finas salta en brillos grises
        tes["rm"][:, :, 1] = np.maximum(tes["rm"][:, :, 1], mate["rugosidad_min"])
        plano = np.array((0.5, 0.5, 1.0), np.float32)
        tes["normal"] = plano + (tes["normal"] - plano) * mate["normal"]
    if ganancia is not None:  # lo que emite (bordado, ojos) no se toca
        k = np.where(tes["emision"].max(axis=2, keepdims=True) > 0.01, 1.0, ganancia[None, None, :])
        tes["color"] = tes["color"] * k
    tl = tes["color"].shape[0]
    nuevo = H._uvs(ob).astype(np.float64).reshape(-1, 3, 2) * lado - 0.5
    viejo = viejo.astype(np.float64).reshape(-1, 3, 2) * tl - 0.5
    for t, v in zip(nuevo, viejo):
        a, b, c = t
        det = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(det) < 1e-9:
            continue
        x0, y0 = np.maximum(np.floor(t.min(0)).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(t.max(0)).astype(int), lado - 1)
        X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        u = ((X - a[0]) * (c[1] - a[1]) - (Y - a[1]) * (c[0] - a[0])) / det
        w = ((b[0] - a[0]) * (Y - a[1]) - (b[1] - a[1]) * (X - a[0])) / det
        m = (u >= -1e-6) & (w >= -1e-6) & (u + w <= 1 + 1e-6)
        if not m.any():
            continue
        u, w, X, Y = u[m], w[m], X[m], Y[m]
        p = v[0] + u[:, None] * (v[1] - v[0]) + w[:, None] * (v[2] - v[0])
        # giro de la isla: de la arista vieja a la nueva
        i = 0 if np.hypot(*(v[1] - v[0])) > np.hypot(*(v[2] - v[0])) else 1
        e0, e1 = v[i + 1] - v[0], t[i + 1] - t[0]
        fi = math.atan2(e1[1], e1[0]) - math.atan2(e0[1], e0[0])
        co, se = math.cos(fi), math.sin(fi)
        for k, img in tes.items():
            s = _muestrear(img, p[:, 0], p[:, 1])
            if k == "normal":
                n = s * 2 - 1
                s = np.stack([co * n[:, 0] - se * n[:, 1], se * n[:, 0] + co * n[:, 1], n[:, 2]], 1) * 0.5 + 0.5
            destino[k][Y, X] = s
        hecho[Y, X] = True


def _desenfocar(a, n):
    for _ in range(n):
        for eje in (0, 1):
            a = (np.roll(a, 1, eje) + 2 * a + np.roll(a, -1, eje)) * 0.25
    return a


def _retocar(tes, tono, engorda=0):
    """Sobre la tesela: color medio pedido (por material), menos grano, y lo que emite pasado al color."""
    emis = tes["emision"]
    brilla = emis.max(axis=2) > 0.01
    if tono:
        c = _desenfocar(tes["color"], tono.get("suaviza", 0))
        media = np.maximum(c[~brilla].mean(axis=0), 1e-4)
        meta = np.array(T.lineal(T.hex_rgb(tono["color"])), np.float32)[:3]
        c = np.clip((media + (c - media) * tono["contraste"]) * (meta / media), 0, 1)
        tes["color"] = np.where(brilla[:, :, None], tes["color"], c).astype(np.float32)
    if engorda:  # el bordado, un poco más grueso: a distancia de juego los trazos finos se apagan
        for _ in range(engorda):
            for eje in (0, 1):
                emis = np.maximum(np.maximum(emis, np.roll(emis, 1, eje)), np.roll(emis, -1, eje))
        brilla = emis.max(axis=2) > 0.05
    tes["color"] = np.where(brilla[:, :, None], np.maximum(tes["color"], np.minimum(emis * 1.6, 1.0)), tes["color"])


def _tono(g):
    m = next((x.split(".")[0] for o in g["geo"] for x in o["mats"]), "")
    return next((v for pat, v in TABLA.get("tono", {}).items() if fnmatch.fnmatchcase(m, pat)), None)


# ------------------------------------------------------------------ mechones: puntas finas sobre el pelo horneado
def _islas(n, aristas):
    et = np.arange(n)
    while True:
        antes = et.copy()
        m = np.minimum(et[aristas[:, 0]], et[aristas[:, 1]])
        np.minimum.at(et, aristas[:, 0], m)
        np.minimum.at(et, aristas[:, 1], m)
        et = et[et]
        if np.array_equal(et, antes):
            return et


def mechones(ficha, pide):
    """Tiras de 15 triángulos que siguen los pelos de la alta. UV en el cuadrado 0..1 (luego se llevan a la muestra de pelo)."""
    pide = pide if isinstance(pide, dict) else {"n": pide}
    cuantos, alarga, abre = pide["n"], pide.get("alarga", 0.3), pide.get("abre", 0.0)
    o = cargar([ficha])[ficha.name]
    me = o.data
    P = np.empty(len(me.vertices) * 3, np.float64)
    co = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    P = co.reshape(-1, 3).astype(np.float64)
    e = np.empty(len(me.edges) * 2, np.int32)
    me.edges.foreach_get("vertices", e)
    et = _islas(len(P), e.reshape(-1, 2))
    orden = np.argsort(et, kind="stable")
    cortes = np.nonzero(np.diff(et[orden]))[0] + 1
    tiras = []
    for ids in np.split(orden, cortes):
        if len(ids) < 8:
            continue
        q = P[ids]
        c = q.mean(0)
        _, vec = np.linalg.eigh(np.cov((q - c).T))
        eje = vec[:, -1]
        t = (q - c) @ eje
        largo = t.max() - t.min()
        if largo < pide.get("largo_min", 0.006):
            continue
        lim = np.linspace(t.min(), t.max(), 6)
        cs, rs = [], []
        for i in range(5):
            m = (t >= lim[i]) & (t <= lim[i + 1])
            if not m.any():
                break
            cc = q[m].mean(0)
            cs.append(cc)
            rs.append(np.linalg.norm(q[m] - cc - np.outer((q[m] - cc) @ eje, eje), axis=1).mean())
        if len(cs) < 5:
            continue
        if rs[0] < rs[-1]:  # la raíz es el extremo grueso
            cs, rs = cs[::-1], rs[::-1]
        ancho = float(np.clip(np.mean(rs[:3]) * 0.9, 0.0007, 0.0017))
        tiras.append((largo, np.array([cs[0], (cs[1] + cs[2]) / 2, cs[3], cs[4] + (cs[4] - cs[3]) * alarga]), ancho))
    bpy.data.objects.remove(o)
    r = np.random.RandomState(zlib.crc32(ficha.name.encode()) & 0x7fffffff)
    if len(tiras) > cuantos:
        w = np.array([x[0] for x in tiras])
        tiras = [tiras[i] for i in r.choice(len(tiras), cuantos, replace=False, p=w / w.sum())]
    V, F, U = [], [], []
    for _, c, ancho in tiras:
        if abre:  # puntas sueltas: cada pelo se despega un poco a su aire, hacia delante y arriba o abajo
            salto = np.array((r.normal(0, 0.5), -abs(r.normal(0, 0.5)), r.normal(0.35, 0.8))) * abre
            c = c + np.outer(np.array((0.0, 0.15, 0.5, 1.0)), salto)
        eje = c[-1] - c[0]
        eje /= max(np.linalg.norm(eje), 1e-9)
        x = np.cross(eje, (0.0, 1.0, 0.0) if abs(eje[1]) < 0.9 else (1.0, 0.0, 0.0))
        x /= np.linalg.norm(x)
        y = np.cross(eje, x)
        b = len(V)
        for i, f in enumerate((1.0, 0.75, 0.45)):
            for k in range(3):
                a = 2 * math.pi * k / 3
                V.append(c[i] + (x * math.cos(a) + y * math.sin(a)) * ancho * f)
        V.append(c[3])
        u0 = r.uniform(0.0, 0.7)
        uu = lambda k, i: (u0 + 0.1 * k, i / 3.0)
        for i in range(2):
            for k in range(3):
                q = (b + i * 3 + k, b + i * 3 + (k + 1) % 3, b + (i + 1) * 3 + (k + 1) % 3, b + (i + 1) * 3 + k)
                uv = (uu(k, i), uu(k + 1, i), uu(k + 1, i + 1), uu(k, i + 1))
                F += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
                U += [(uv[0], uv[1], uv[2]), (uv[0], uv[2], uv[3])]
        for k in range(3):
            F.append((b + 6 + k, b + 6 + (k + 1) % 3, b + 9))
            U.append((uu(k, 2), uu(k + 1, 2), uu(k + 0.5, 3)))
    nm = bpy.data.meshes.new("mechones_" + ficha.name)
    nm.from_pydata([tuple(v) for v in V], [], F)
    nm.update()
    nm.shade_smooth()
    nm.uv_layers.new(name=H.UVN).uv.foreach_set("vector", np.array(U, np.float32).ravel())
    ob = bpy.data.objects.new(nm.name, nm)
    ob["zona"] = "cabeza"
    ob.vertex_groups.new(name="pieza:" + ficha.name).add(list(range(len(V))), 1.0, "REPLACE")
    print("MECHONES %s: %d pelos, %d tris" % (ficha.name, len(tiras), len(F)), flush=True)
    return ob


def _cuadro(lado_u):
    """Cuadrado que reserva en el atlas el sitio de la muestra de pelo."""
    q = T._objeto("muestra_pelo", np.array([(0, 0, 0), (lado_u, 0, 0), (lado_u, 0, lado_u), (0, 0, lado_u)], np.float32),
                  np.array([(0, 1, 2), (0, 2, 3)]))
    while q.data.uv_layers:
        q.data.uv_layers.remove(q.data.uv_layers[0])
    q.data.uv_layers.new(name=H.UVN).uv.foreach_set("vector", np.array(
        [0, 0, lado_u, 0, lado_u, lado_u, 0, 0, lado_u, lado_u, 0, lado_u], np.float32))
    return q


def _pintar_muestra(q, destino, hecho, lado):
    """Pinta la muestra (vetas a lo largo de v, puntas algo más claras) y devuelve su marco (origen, eje u, eje v)."""
    uv = H._uvs(q).astype(np.float64)
    o, eu, ev = uv[0], uv[1] - uv[0], uv[5] - uv[0]
    x0, y0 = np.floor(uv.min(0) * lado).astype(int)
    x1, y1 = np.ceil(uv.max(0) * lado).astype(int)
    X, Y = np.meshgrid(np.arange(max(x0, 0), min(x1, lado)), np.arange(max(y0, 0), min(y1, lado)))
    d = np.stack([(X + 0.5) / lado - o[0], (Y + 0.5) / lado - o[1]], -1)
    u = d @ eu / (eu @ eu)
    v = d @ ev / (ev @ ev)
    r = np.random.RandomState(3)
    vetas = np.interp(u, np.linspace(0, 1, 40), r.uniform(0.5, 2.4, 40))
    base = np.array(T.lineal(T.hex_rgb(TABLA["tono"]["pelo_*"]["color"])), np.float32)[:3]
    col = base * (vetas * (0.75 + 0.6 * np.clip(v, 0, 1) ** 2))[..., None]
    for k, val in (("color", col), ("emision", 0.0), ("ao", 1.0), ("normal", (0.5, 0.5, 1.0)), ("rm", (0.0, 0.8, 0.0))):
        destino[k][Y, X] = val
    hecho[Y, X] = True
    return o, eu, ev


def _area3d(ob):
    return sum(p.area for p in ob.data.polygons)


def _ganancia(g):
    """Factor de color del grupo (compensa lo que glTF pierde), según el material de su primera pieza."""
    m = next((x.split(".")[0] for o in g["geo"] for x in o["mats"]), "")
    for pat, k in TABLA["compensa"].items():
        if fnmatch.fnmatchcase(m, pat):
            return np.array(k, np.float32)
    return None


def _marcar_piezas(ob, arboles):
    """Grupos de vértices pieza:<nombre original>, por islas (cada isla cosida va entera a su pieza)."""
    me = ob.data
    padre = list(range(len(me.vertices)))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i

    for e in me.edges:
        a, b = raiz(e.vertices[0]), raiz(e.vertices[1])
        padre[a] = b
    islas = {}
    for v in me.vertices:
        islas.setdefault(raiz(v.index), []).append(v.index)
    por = {}
    for vs in islas.values():
        if len(arboles) == 1:
            nombre = arboles[0][0]
        else:
            votos = np.zeros(len(arboles))
            for i in vs[::max(len(vs) // 40, 1)]:
                votos[int(np.argmin([t.find_nearest(me.vertices[i].co)[3] for _, t in arboles]))] += 1
            nombre = arboles[int(votos.argmax())][0]
        por.setdefault(nombre, []).extend(vs)
    for nombre, vs in por.items():
        ob.vertex_groups.new(name="pieza:" + nombre).add(vs, 1.0, "REPLACE")


def componer(salida=H.JUEGO):
    t0 = time.time()
    objetos = fichas()
    gs = grupos(objetos)
    ganancia = {g["nombre"]: _ganancia(g) for g in gs}
    tonos = {g["nombre"]: _tono(g) for g in gs}
    arboles = {}
    for g in gs:  # solo los grupos de varias piezas necesitan sus originales para saber de quién es cada isla
        if len(g["geo"]) == 1:
            arboles[g["nombre"]] = [(g["geo"][0].name, None)]
        else:
            T.nueva()
            obs = cargar(g["geo"], limite_caras=30000)
            arboles[g["nombre"]] = [(n, BVHTree.FromPolygons(*[x.tolist() for x in H._tris_mundo([o])]))
                                    for n, o in obs.items()]
    T.nueva()
    col = T.coleccion("cuerpo")
    bajas, datos = {}, {}
    for g in gs:
        rb, rn = os.path.join(CACHE, g["nombre"] + ".blend"), os.path.join(CACHE, g["nombre"] + ".npz")
        if not (os.path.exists(rb) and os.path.exists(rn)):
            print("AVISO sin hornear:", g["nombre"])
            continue
        with bpy.data.libraries.load(rb, link=False) as (de, a):
            a.objects = [g["nombre"]]
        ob = a.objects[0]
        col.objects.link(ob)
        for r in ("visible_camera", "visible_diffuse", "visible_glossy", "visible_transmission",
                  "visible_volume_scatter", "visible_shadow"):
            setattr(ob, r, True)
        _marcar_piezas(ob, arboles[g["nombre"]])
        bajas.setdefault(g["atlas"], []).append(ob)
        datos[ob.name] = np.load(rn)
    bpy.context.view_layer.update()

    tex = os.path.join(salida, "tex")
    os.makedirs(tex, exist_ok=True)
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    mechas, sueltas = [], []
    for atlas, obs in bajas.items():
        lado = TABLA["atlas"][atlas]["lado"]
        viejos = {o.name: H._uvs(o).copy() for o in obs}
        for o in obs:  # a unidades de mundo (con su peso), y a empaquetar todo junto
            z = datos[o.name]
            peso = next(g["peso"] for g in gs if g["nombre"] == o.name)
            o.data.uv_layers[H.UVN].uv.foreach_set("vector",
                                                   (viejos[o.name] / float(z["escala"]) * peso).astype(np.float32).ravel())
        cuadro = None
        if atlas == "piel_pelo":
            cuadro = _cuadro(0.05)
            col.objects.link(cuadro) if cuadro.name not in col.objects else None
        H._editar(obs + ([cuadro] if cuadro else []))
        bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=4.0 / lado, shape_method="CONCAVE")
        bpy.ops.object.mode_set(mode="OBJECT")
        cubierto = H._raster(obs, lado)
        destino = {k: np.zeros((lado, lado, 1 if k == "ao" else 3), np.float32)
                   for k in ("color", "emision", "rm", "normal", "ao")}
        hecho = np.zeros((lado, lado), bool)
        for o in obs:
            m = TABLA.get("mate")
            _remuestrear(o, viejos[o.name], datos[o.name], destino, hecho, lado, ganancia[o.name],
                         m if m and any(fnmatch.fnmatchcase(o.name, q) for q in m["g"]) else None, tonos[o.name],
                         TABLA.get("engorda", {}).get(o.name, 0))
        sombra = TABLA.get("sombra", {}).get(atlas, 0.0)
        if sombra:  # sombra suave pintada en el color: en el juego el ambiente aplana los pliegues
            sin_luz = destino["emision"].max(axis=2) <= 0.01
            destino["color"][sin_luz] *= 1 - sombra * (1 - np.clip(destino["ao"][sin_luz], 0, 1))
        if cuadro:
            o0, eu, ev = _pintar_muestra(cuadro, destino, hecho, lado)
            bpy.data.objects.remove(cuadro)
            por_nombre = {f.name: f for f in objetos}
            for nombre, n in TABLA.get("mechones", {}).items():
                ob = mechones(por_nombre[nombre], n)
                col.objects.link(ob)
                uv = H._uvs(ob).astype(np.float64) * 0.9 + 0.05
                ob.data.uv_layers[H.UVN].uv.foreach_set("vector", (o0 + uv[:, :1] * eu + uv[:, 1:] * ev).astype(np.float32).ravel())
                mechas.append(ob)
        for k in destino:
            destino[k] = H._rellenar(destino[k], hecho)
        obs_atlas = obs + mechas
        mechas = []
        fuerza = float(np.percentile(destino["emision"], 99.99))
        emite = fuerza > 0.005
        fuerza = max(fuerza, 1.0)
        orm = destino["rm"].copy()
        orm[:, :, 0] = 1 - 0.5 * (1 - np.clip(destino["ao"][:, :, 0], 0, 1))
        n = destino["normal"] * 2 - 1
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
        rutas = {k: os.path.join(tex, "%s_%s" % (atlas, v)) for k, v in
                 (("color", "color.jpg"), ("normal", "normal.png"), ("orm", "orm.png"), ("emision", "emision.jpg"))}
        H._guardar_img(rutas["color"], H._srgb(destino["color"]))
        H._guardar_img(rutas["normal"], (n * 0.5 + 0.5).astype(np.float32))
        H._guardar_img(rutas["orm"], np.clip(orm, 0, 1))
        if emite:
            H._guardar_img(rutas["emision"], H._srgb(destino["emision"] / fuerza), 95)
        else:
            del rutas["emision"]
        rutas["emision_fuerza"] = fuerza if emite else 0.0
        del rutas["orm"]
        mat = H.material_atlas(atlas, rutas, TABLA["atlas"][atlas]["doble_cara"])
        sueltas += obs_atlas[len(obs):]
        for o in obs_atlas:
            o.data.materials.clear()
            o.data.materials.append(mat)
        # densidad conseguida: texels por unidad de mundo, sin contar el peso
        t = [H._uvs(o).astype(np.float64).reshape(-1, 3, 2) for o in obs]
        auv = sum(np.abs((x[:, 1, 0] - x[:, 0, 0]) * (x[:, 2, 1] - x[:, 0, 1])
                         - (x[:, 1, 1] - x[:, 0, 1]) * (x[:, 2, 0] - x[:, 0, 0])).sum() / 2 for x in t)
        aw = sum(_area3d(o) * next(g["peso"] for g in gs if g["nombre"] == o.name) ** 2 for o in obs)
        print("ATLAS %s %d: %d grupos, ocupado %.0f %%, solapados %d, densidad %.0f px/unidad (%.1f px/mm a 1,7 m), "
              "área %.2f u2" % (atlas, lado, len(obs), (cubierto > 0).mean() * 100, int((cubierto > 1).sum()),
                               math.sqrt(auv * lado * lado / aw), math.sqrt(auv * lado * lado / aw) / 1726, aw),
              flush=True)

    # una malla por zona (y los mangos aparte)
    por = {}
    for o in [x for obs in bajas.values() for x in obs] + sueltas:
        por.setdefault(o.get("malla") or o["zona"], []).append(o)
    total = 0
    mallas = []
    for nombre, obs in sorted(por.items()):
        for o in obs:  # la zona de cada pieza queda como grupo de vértices
            vg = o.vertex_groups.new(name="zona:" + o["zona"])
            vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
        zona = obs[0]["zona"]
        ob = T.juntar(nombre, obs)
        if ob.data.validate(verbose=False):
            print("AVISO malla %s corregida por validate()" % nombre, flush=True)
        ob["zona"] = zona
        for k in ("grupo", "malla"):
            if k in ob:
                del ob[k]
        ob.data.calc_loop_triangles()
        total += len(ob.data.loop_triangles)
        mallas.append(ob)
        print("MALLA %-12s zona %-9s %6d tris, %d material(es), %s" %
              (ob.name, zona, len(ob.data.loop_triangles), len(ob.data.materials),
               " ".join(v.name[6:] for v in ob.vertex_groups if v.name.startswith("pieza:"))), flush=True)
    print("TOTAL %d tris en %d mallas" % (total, len(mallas)))
    os.makedirs(salida, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    ruta = os.path.join(salida, "cuerpo_bajo.blend")
    bpy.ops.wm.save_as_mainfile(filepath=ruta, copy=True, compress=True)
    glb = os.path.join(salida, "cuerpo_bajo_prueba.glb")
    bpy.ops.object.select_all(action="DESELECT")
    for o in mallas:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_tangents=True,
                              export_extras=True, export_animations=False)
    with open(glb, "rb") as f:
        b = f.read(20)
        j = json.loads(f.read(int.from_bytes(b[12:16], "little")))
    print("GLB %.1f MB, materiales %s" % (os.path.getsize(glb) / 1e6,
                                          {m["name"]: m.get("doubleSided", False) for m in j["materials"]}))
    print("BLEND %s (%.1f MB). Componer: %.1f s" % (ruta, os.path.getsize(ruta) / 1e6, time.time() - t0), flush=True)


# ------------------------------------------------------------------ comparación
# nombre: (objetivo, alto, ancho, vistas)
VISTAS = {
    "cara": ((0, -0.08, 0.80), 0.17, 0.19, ((0, 0), (35, 5))),
    "cuerpo": ((0, 0.0, 0.47), 0.98, 0.62, ((0, 5), (40, 12), (90, 5), (180, 5))),
    "torso": ((0, 0.0, 0.57), 0.34, 0.42, ((0, 5), (40, 15), (180, 10))),
    "cadera": ((0, 0.0, 0.40), 0.28, 0.32, ((0, 5), (45, 10), (180, 5))),
    "pies": ((0, 0.0, 0.12), 0.24, 0.40, ((0, 10), (40, 20), (180, 10))),
    "mano": ((0.20, -0.02, 0.37), 0.20, 0.17, ((0, 0), (90, 0), (-60, 0))),
    "cabeza": ((0, -0.04, 0.82), 0.32, 0.40, ((0, 0), (40, 10), (90, 0), (180, 5))),
}


def _medios(img, fondo=None):
    """Color medio de lo que no es fondo."""
    f = T.hex_rgb(fondo or T.FONDO)
    m = np.abs(img - f).max(axis=2) > 0.04
    return img[m].mean(axis=0) if m.any() else f


def render_juego(objetivo, azimut, elevacion, alto, w, h, muestras=24):
    """Luz como la del juego (sol ffdaa0 1,87; ambiente bccdd3 0,44; tonemap fílmico de Godot 0,98)."""
    T._preparar(muestras)
    sc = bpy.context.scene
    sc.world.node_tree.nodes["Background"].inputs["Color"].default_value = T._lin4("#bccdd3")
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.44
    for o in sc.collection.objects:
        if o.name.startswith("_sol_"):
            o.hide_render = True
    sol = bpy.data.objects.get("_juego")
    if sol is None:
        sol = bpy.data.objects.new("_juego", bpy.data.lights.new("_juego", "SUN"))
        sc.collection.objects.link(sol)
    sol.hide_render = False
    sol.data.energy, sol.data.color = 1.87 * math.pi, tuple(T.lineal(T.hex_rgb("#ffdaa0")))
    sol.data.angle = math.radians(1)
    sol.rotation_euler = (math.radians(90 - 48), 0, math.radians(azimut - 40))
    cam = bpy.data.objects.get("_camj")
    if cam is None:
        cam = bpy.data.objects.new("_camj", bpy.data.cameras.new("_camj"))
        sc.collection.objects.link(cam)
    a, e = math.radians(azimut), math.radians(elevacion)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.data.type, cam.data.ortho_scale, cam.data.sensor_fit = "ORTHO", alto * w / h, "HORIZONTAL"
    cam.location = Vector(objetivo) + d * 5
    cam.rotation_euler = (math.radians(90 - elevacion), 0, a)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.image_settings.file_format = "OPEN_EXR"
    sc.render.image_settings.color_depth = "16"
    ruta = os.path.join(T.CAPTURAS, "_juego_%d.exr" % os.getpid())
    sc.render.filepath = ruta
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(ruta)
    px = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(px)
    bpy.data.images.remove(im)
    os.remove(ruta)
    px = px.reshape(h, w, 4)[::-1]

    def curva(c):  # fílmico de Godot 4
        A, B, C, D, E, F = 0.88, 0.60, 0.10, 0.20, 0.01, 0.30
        return (c * (A * c + C * B) + D * E) / (c * (A * c + B) + D * F) - E / F

    al = np.clip(px[:, :, 3:4], 0, 1)
    c = px[:, :, :3] / np.maximum(al, 1e-4)
    c = H._srgb(curva(c * 0.98) / curva(1.0))
    return (c * al + T.hex_rgb("#8d9a86") * (1 - al)).astype(np.float32)


def comparar(cuales=None, juego=False):
    lista = fichas()
    T.nueva()
    altas = []
    for f in lista:  # de una en una y con sus materiales (las aligeradas de _ligera no los llevan)
        o = cargar([f])[f.name]
        if f["caras"] > 120000 and not f["pelusa"]:
            m = o.modifiers.new("d", "DECIMATE")
            m.ratio = 120000 / len(o.data.polygons)
            H._aplicar(o)
        altas.append(o)
    print("MEMORIA altas %.2f GB" % memoria_gb(), flush=True)
    ruta = os.path.join(H.JUEGO, "cuerpo_bajo.blend")
    with bpy.data.libraries.load(ruta, link=False) as (de, a):
        a.objects = list(de.objects)
    bajas = []
    for o in a.objects:
        if o and o.type == "MESH" and "_parte" not in o:
            bpy.context.scene.collection.objects.link(o)
            bajas.append(o)
    bpy.context.view_layer.update()
    todos = altas + bajas
    for nombre, (obj, alto, ancho, vistas) in VISTAS.items():
        if cuales and nombre not in cuales:
            continue
        imgs, medias = [], []
        h = 1000
        w = int(h * ancho / alto)
        for az, el in vistas:
            par = []
            for grupo in (altas, bajas):
                for o in todos:
                    o.hide_render = o not in grupo
                if juego:  # la cámara del juego mira a 30 grados sobre el suelo
                    img = render_juego(obj, az, 30, alto, w, h)
                else:
                    img = T.render_libre(obj, az, el, ancho, w, h, muestras=16)
                par.append(_medios(img, "#8d9a86" if juego else None))
                imgs += [img, np.full((h, 4, 3), 0.7, np.float32)]
            imgs[-1] = np.full((h, 14, 3), 0.15, np.float32)
            medias.append(par[1] / np.maximum(par[0], 1e-3))
        r = T._ruta("horneado_cuerpo_%s%s" % (nombre, "_juego" if juego else ""))
        T.guardar(r, np.concatenate(imgs[:-1], axis=1))
        print("COMPARA %s: color baja/alta RGB %s -> %s" % (nombre, np.round(np.mean(medias, 0), 3).tolist(), r),
              flush=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    forzar = "forzar" in args
    if "lista" in args:
        objetos = fichas()
        for g in grupos(objetos):
            print("LISTA %-22s %-9s %-9s %5d tris  geo %s  det %s  vecinos %d" %
                  (g["nombre"], g["zona"], g["atlas"], g["tris"], [o.name for o in g["geo"]],
                   [o.name for o in g["detalle"]], len(vecinos(g, objetos))))
    if "plan" in args:
        i = args.index("plan") + 1
        plan(parte=args[i] if i < len(args) and args[i] in TABLA["partes"] else None)
    if "tanda" in args:
        k, n = [int(x) for x in args[args.index("tanda") + 1].split("/")]
        hornear(tanda(k, n), forzar)
    if "grupos" in args:
        q = args[args.index("grupos") + 1].split(",")
        hornear(lambda gs: [g for g in gs if g["nombre"] in q], forzar)
    if "componer" in args:
        componer()
    if "comparar" in args:
        i = args.index("comparar") + 1
        comparar(args[i].split(",") if i < len(args) else None, "juego" in args)
