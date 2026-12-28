# -*- coding: utf-8 -*-
"""Horneado del loberno: de la escultura de alta (partes/*.blend, ~2,5 M de triángulos) a la malla de juego.
    lanzar.ps1 herramientas\\blender\\loberno\\hornear.py                         todo: malla, texturas, GLB y capturas
    lanzar.ps1 herramientas\\blender\\loberno\\hornear.py -Argumentos "sincomparar"   sin las capturas alta | baja
    lanzar.ps1 herramientas\\blender\\loberno\\hornear.py -Argumentos "comparar"      solo rehace las capturas
    lanzar.ps1 herramientas\\blender\\loberno\\hornear.py -Argumentos "borrador"      atlas de 1024 y pocas muestras (prueba)
Entrada: output/loberno/partes/{cuerpo,cabeza,cola}.blend (se leen de una copia: los escultores pueden guardar mientras).
Salida:  output/loberno/juego/loberno_bajo.blend (objeto «Loberno», sin esqueleto, misma posición y escala que la alta),
         loberno_color.png (sRGB, con pelo fino y oclusión), loberno_normal.png (tangente, OpenGL), loberno_estatico.glb,
         loberno_bajo.json (cifras) y output/loberno/capturas/horneado_*.png.
Cómo se hace:
- PIEL (objetos sin atributo «mechon_i»: Cuerpo, Cabeza_base, Cola_nucleo, Garras, ojos): se alisa el relieve del pelo
  corto, se reduce por colapso guardando más malla en articulaciones, zarpas y cara, y se hornean color y normal de su
  propia alta (los mechones no se imprimen en la piel).
- MECHONES (objetos con «mechon_i»): TODOS siguen siendo geometría. Cada hebra de la alta es una rejilla de anillos; de
  ella se toman unos pocos anillos (los que mejor guardan la curva y el ancho) y unos pocos vértices por anillo (los
  salientes: bordes, lomo y panza), más la raíz y la punta. Queda cerrada y por dentro de la alta. Para hornear, cada
  hebra (alta y baja juntas) se lleva a una casilla aparte, así ninguna recibe el dibujo de la vecina que la monta.
- BOCA ABRIBLE: Cabeza_mandibula (pieza cerrada aparte) y Cabeza_boca (dientes y lengua) se reducen cada una por su
  cuenta y no se sueldan con la cabeza; junto a los labios la malla queda fina. Todo va al mismo atlas y al material
  «Loberno». El atributo «mandibula» dice cuánto gira cada vértice. Captura de comprobación: horneado_boca_*.png
  (-Argumentos "comparar boca"). La malla se guarda SIEMPRE con la boca cerrada.
- OCLUSIÓN: se hornea sobre la propia malla de juego ya montada (qué capa tapa a cuál) y se multiplica en el color.
- Atributos para el esqueleto (por vértice): ver ATRIBUTOS más abajo.
"""
import os
import sys
import json
import math
import time
import shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import bmesh  # noqa: E402
import numpy as np  # noqa: E402
from mathutils.kdtree import KDTree  # noqa: E402
import taller as T  # noqa: E402
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
BORRADOR = "borrador" in ARGS
JUEGO = os.path.join(T.SALIDA, "juego")
ORIGEN = os.path.join(JUEGO, "_origen")
PARTES = ["cuerpo", "cabeza", "cola"]
LADO = 1024 if BORRADOR else 2048
MARGEN = 3                      # píxeles entre islas
UVN = "UVMap"
FUERZA_AO = 0.5                 # cuánto de la oclusión entre capas entra en el color. El material de la alta la pinta
                                # con EEVEE, mucho más floja que la de Cycles con que se hornea; y el juego ya ilumina
AO_DENTRO = 1.0                 # la cara de dentro de los mechones no baja de aquí (si no, tiñe de negro los cantos)
MUESTRAS = {"cobertura": 1, "color": 4 if BORRADOR else 12, "normal": 4 if BORRADOR else 8, "ao": 8 if BORRADOR else 32}
# --- piel: triángulos de cada objeto y densidad de textura (1 = normal)
PIEL = {
    "Cuerpo": {"tris": 14000, "peso": 1.2, "alisar": 5},
    "Cabeza_base": {"tris": 11000, "peso": 1.8, "alisar": 2},       # con el paladar vaciado y el labio de arriba
    "Cabeza_mandibula": {"tris": 3200, "peso": 1.8, "alisar": 2},   # labio de abajo, mentón, rama y garganta
    "Cabeza_boca": {"tris": 1600, "peso": 3.0},                     # dientes y lengua (material «Boca» de la alta)
    "Cola_nucleo": {"tris": 1800, "peso": 0.45},     # casi todo tapado por mechones
    "Garras": {"tris": 1500, "peso": 1.0},
    "Cabeza_ojos": {"tris": 600, "peso": 5.0},
}
PIEL_OTRA = {"tris": 2000, "peso": 1.0}              # objeto de piel que no esté en la tabla
# --- boca abrible: la mandíbula es una pieza cerrada aparte que cierra contra la cabeza por la línea de la boca.
#     Las piezas NUNCA se sueldan entre sí (cada una se reduce sola y al unir no se limpian dobles).
BOCA_PIEZAS = ("Cabeza_base", "Cabeza_mandibula", "Cabeza_boca")
BOCA_ARISTA = 0.013     # arista de la malla junto a los labios: el labio mide 16 mm de grueso y no puede hundirse
BOCA_RADIO = 0.018      # hasta esta distancia de la otra pieza de piel se considera «junto a la boca» (los labios)
BOCA_GRADOS = (0, 15, 30)   # aperturas de la captura de comprobación
AO_GRADOS = 30.0        # la oclusión se hornea con la boca abierta: cerrada, el interior saldría negro y la junta, rayada
FINO = 1.8      # las zonas importantes (articulaciones, zarpas, cara) quedan con ~FINO veces más triángulos por área
# --- mechones: lados de la sección, anillos (mín, máx) y tolerancia de forma, por capa
#     sección: ángulos (0 = borde, 90 = lomo de la cara de fuera, 180 = otro borde, 270 = panza de dentro)
SECCION = {6: (0, 55, 125, 180, 235, 305), 5: (0, 55, 125, 180, 270), 4: (0, 90, 180, 270), 3: (0, 90, 180)}
MECHON = {
    "silueta": {"lados": 5, "anillos": (4, 6), "tol": 0.006, "pelillo_lados": 3, "pelillo_anillos": (2, 3)},
    "relieve": {"lados": 4, "anillos": (4, 5), "tol": 0.008, "pelillo_lados": 3, "pelillo_anillos": (2, 2)},
}
# Si los escultores añaden mechones y la cuenta pasa de TOPE_MECHONES, se prueba el siguiente nivel de ahorro (cada
# uno se suma al anterior) hasta que quepa. None en pelillo_lados = esos pelillos no se hacen.
TOPE_MECHONES = 72000           # con la piel (~27 mil) deja el total cerca de 100 mil: el detalle de silueta manda
ENGORDE_MAX = 1.6               # tope del ensanche que compensa la superficie perdida al quitar anillos
AHORRO = [
    {},
    {"relieve": {"pelillo_lados": None}},                                   # pelillos de los mechones acostados
    {"relieve": {"anillos": (3, 4)}, "silueta": {"pelillo_anillos": (2, 2)}},
    {"silueta": {"anillos": (4, 5)}},
    {"relieve": {"anillos": (3, 3)}, "silueta": {"lados": 4}},
    {"silueta": {"anillos": (4, 4)}},
    {"silueta": {"pelillo_lados": None}},
    {"silueta": {"anillos": (3, 4)}},
]
PESO_MECHON = {"cabeza": 1.1, "cuerpo": 1.0, "cola": 0.75}          # densidad de textura de la cara de fuera
PESO_DENTRO = 0.4                                                   # la cara de dentro, más estrecha en el atlas
PESO_PELILLO = 0.6
# el pelo fino corre a lo largo del mechón: la isla se encoge a lo largo y se ensancha a lo ancho, que es donde hay dibujo
UV_LARGO, UV_ANCHO = 0.45, 2.0
# --- ATRIBUTOS que lleva la malla de juego (dominio vértice)
#   zona      INT           índice en ZONAS (también hay un grupo de vértices «zona_<nombre>» por zona)
#   capa      INT           índice en CAPAS: de qué está hecho el vértice
#   mechon_id INT           -1 en la piel; si no, número de mechón (todas sus hebras y pelillos comparten número)
#   raiz      FLOAT_VECTOR  mechones: punto donde nace el mechón (igual en todos sus vértices); piel: su propia posición
#   mechon_t  FLOAT         0 en la raíz … 1 en la punta del mechón (0 en la piel)
#   mandibula FLOAT         0-1: cuánto gira el vértice con el hueso de la mandíbula (eje X por la articulación
#                           «mandibula» de contrato.json). Labio de abajo, mentón, dientes de abajo y lengua 1; baja a
#                           0 hacia la garganta; cabeza, labio de arriba y dientes de arriba 0. La piel lo toma del
#                           vértice más cercano de SU pieza de alta (nunca de la otra); los mechones, de su raíz.
#                           También va como grupo de vértices «mandibula».
ZONAS = ["cabeza", "oreja_i", "oreja_d", "melena", "pechera", "cuerpo", "pata_di", "pata_dd", "pata_ti", "pata_td", "cola"]
CAPAS = ["piel", "mechon_silueta", "mechon_relieve", "garras", "ojos", "boca"]     # boca = dientes y lengua
Z = {n: i for i, n in enumerate(ZONAS)}
VISTAS = ["lado", "tres_cuartos_detras", "tres_cuartos_delante", "frente", "juego", "juego_detras"]



def _unit(v):
    v = np.asarray(v, np.float64)
    return v / max(float(np.linalg.norm(v)), 1e-12)



# ------------------------------------------------------------------ entrada
def copiar_partes():
    """Copia estable de las partes (si un escultor está guardando, espera). Devuelve {parte: (ruta, fecha)}."""
    os.makedirs(ORIGEN, exist_ok=True)
    res = {}
    for p in PARTES:
        fuente = os.path.join(T.PARTES, p + ".blend")
        if not os.path.exists(fuente):
            print("AVISO falta la parte", fuente, flush=True)
            continue
        copia = os.path.join(ORIGEN, p + ".blend")
        for _ in range(40):
            a = os.stat(fuente)
            try:
                shutil.copy2(fuente, copia)
            except OSError:
                time.sleep(3)
                continue
            b = os.stat(fuente)
            if (a.st_size, a.st_mtime_ns) == (b.st_size, b.st_mtime_ns) and time.time() - b.st_mtime > 2.0:
                break
            time.sleep(3)
        else:
            raise RuntimeError("%s.blend no para de cambiar" % p)
        res[p] = (copia, time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(os.stat(copia).st_mtime)))
        print("FUENTE %s guardada %s" % (p, res[p][1]), flush=True)
    return res



def cargar_altas(copias):
    """Escena nueva con las partes de alta. Devuelve [(objeto, parte)]."""
    T.nueva()
    res = []
    for p, (ruta, _) in copias.items():
        with bpy.data.libraries.load(ruta, link=False) as (de, a):
            a.collections = [c for c in de.collections if c == p] or list(de.collections)
        for c in a.collections:
            bpy.context.scene.collection.children.link(c)
            res += [(o, p) for o in c.all_objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    return res



def _clase(ob):
    """'silueta' / 'relieve' (mechones), 'ojos', 'boca' (dientes y lengua), 'garras' o 'piel'."""
    if "mechon_i" in ob.data.attributes:
        return "relieve" if "relieve" in ob.name.lower() else "silueta"
    if any(s.material and s.material.name.startswith("Ojos") for s in ob.material_slots):
        return "ojos"
    if any(s.material and s.material.name.startswith("Boca") for s in ob.material_slots):
        return "boca"
    if "garra" in ob.name.lower():
        return "garras"
    return "piel"



def _tris(ob):
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)



# ------------------------------------------------------------------ zonas
def _dist_seg(p, a, b):
    ab = b - a
    h = np.clip(((p - a) @ ab) / max(float(ab @ ab), 1e-12), 0, 1)
    return np.linalg.norm(p - a - h[:, None] * ab, axis=1), h



def _dist_cadena(p, pts):
    d = np.full(len(p), 1e9)
    for a, b in zip(pts[:-1], pts[1:]):
        d = np.minimum(d, _dist_seg(p, np.asarray(a, np.float64), np.asarray(b, np.float64))[0])
    return d



def _patas():
    """{zona: cadena de articulaciones} de las cuatro patas (izquierda = +X)."""
    res = {}
    for der, suf in ((False, "i"), (True, "d")):
        h, c = T.artic("hombro", der).astype(np.float64), T.artic("codo", der).astype(np.float64)
        res["pata_d" + suf] = [(h + c) / 2, c, T.artic("carpo", der), T.artic("zarpa_del", der)]
        k, r = T.artic("cadera", der).astype(np.float64), T.artic("rodilla", der).astype(np.float64)
        res["pata_t" + suf] = [(k + r) / 2, r, T.artic("corvejon", der), T.artic("zarpa_tra", der)]
    return res



def zona_piel(parte, co):
    """Zona (índice en ZONAS) de cada punto de la piel de una parte."""
    co = np.asarray(co, np.float64)
    if parte == "cola":
        return np.full(len(co), Z["cola"], np.int32)
    if parte == "cabeza":
        bc = T.artic("base_craneo").astype(np.float64)
        d = _unit(T.artic("base_cuello") - T.artic("base_craneo"))
        z = np.where((co - bc) @ d < 0.05, Z["cabeza"], Z["melena"]).astype(np.int32)
        for der, n in ((False, "oreja_i"), (True, "oreja_d")):
            a, b = T.artic("oreja_base", der).astype(np.float64), T.artic("oreja_punta", der).astype(np.float64)
            dist, h = _dist_seg(co, a, b + (b - a) * 0.3)
            z[(dist < 0.30) & (h > 0.10) & ((co[:, 0] < 0) == der)] = Z[n]
        return z
    z = np.full(len(co), Z["cuerpo"], np.int32)
    torso = _dist_cadena(co, [T.artic(n) for n in ("base_cuello", "espina_pecho", "espina_media", "espina_grupa", "cola_0")])
    mejor = torso / 0.55
    for n, cadena in _patas().items():
        d = _dist_cadena(co, cadena) / 0.24
        m = (d < mejor) & ((co[:, 0] < 0) == n.endswith("d")) & (co[:, 2] < cadena[0][2] + 0.1)
        z[m] = Z[n]
        mejor = np.where(m, d, mejor)
    return z



def importancia(parte, co):
    """0-1: dónde hay que guardar más malla (se va a doblar o se mira de cerca)."""
    co = np.asarray(co, np.float64)
    w = np.zeros(len(co))
    if parte == "cuerpo":
        for der in (False, True):
            for n, r in (("codo", 0.26), ("carpo", 0.22), ("rodilla", 0.28), ("corvejon", 0.24), ("hombro", 0.22),
                         ("cadera", 0.22)):
                d = np.linalg.norm(co - T.artic(n, der).astype(np.float64), axis=1)
                w = np.maximum(w, np.exp(-(d / r) ** 2) * (0.6 if n in ("hombro", "cadera") else 1.0))
        w = np.maximum(w, T.suave(co[:, 2], 0.42, 0.26))                 # zarpas y dedos
    elif parte == "cabeza":
        w = np.maximum(w, T.suave(co[:, 1], -2.05, -2.28))               # cara: ojos, ceño, hocico, boca
        w = np.maximum(w, 0.7 * T.suave(co[:, 2], 2.62, 2.78))           # orejas
        w = np.maximum(w, 0.45)                                          # cuello: se dobla
    return np.clip(w, 0, 1).astype(np.float32)



# ------------------------------------------------------------------ piel de baja
def _aplicar(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    vieja = ob.data
    ob.modifiers.clear()
    ob.data = me
    bpy.data.meshes.remove(vieja)



def _decimar(ob, tris, grupo=None, factor=1.0):
    n = _tris(ob)
    if n <= tris:
        return
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = tris / n
    m.use_collapse_triangulate = True
    if grupo:
        m.vertex_group = grupo
        m.vertex_group_factor = factor
    bpy.context.view_layer.update()
    _aplicar(ob)



def _co(ob):
    v = np.empty(len(ob.data.vertices) * 3, np.float32)
    ob.data.vertices.foreach_get("co", v)
    return v.reshape(-1, 3)



def _taubin(ob, pasos):
    """Alisa sin encoger: quita el relieve del pelo corto, que va al mapa de normales."""
    me = ob.data
    v = _co(ob).astype(np.float64)
    e = np.empty(len(me.edges) * 2, np.int64)
    me.edges.foreach_get("vertices", e)
    a, b = e[0::2], e[1::2]
    n = len(v)
    grado = np.maximum(np.bincount(a, minlength=n) + np.bincount(b, minlength=n), 1)[:, None]
    for _ in range(pasos):
        for lam in (0.55, -0.57):
            suma = np.stack([np.bincount(a, v[b, c], n) + np.bincount(b, v[a, c], n) for c in range(3)], axis=1)
            v = v + lam * (suma / grado - v)
    me.vertices.foreach_set("co", v.astype(np.float32).ravel())
    me.update()



_EJE = []


def eje_mandibula():
    """Punto por el que pasa el eje (X) de la mandíbula: el del contrato."""
    if not _EJE:
        p = (0.0, -2.44, 2.09)
        try:
            with open(os.path.join(T.SALIDA, "contrato.json"), encoding="utf-8") as f:
                p = json.load(f)["articulaciones"]["mandibula"]["blender"]
        except (OSError, KeyError, ValueError) as ex:
            print("AVISO sin articulación «mandibula» en contrato.json (%s): se usa %s" % (ex, p), flush=True)
        _EJE.append(np.array(p, np.float64))
    return _EJE[0]


def abrir_boca(ob, grados, reposo=None):
    """Gira los vértices grados × «mandibula» alrededor del eje. Devuelve las posiciones de reposo (pásalas de vuelta)."""
    w = T._atr_float(ob, "mandibula")
    if reposo is None:
        reposo = _co(ob).copy()
    if w is None:
        return reposo
    e = eje_mandibula()
    c = reposo.astype(np.float64).copy()
    a = np.radians(grados) * w
    ry, rz = c[:, 1] - e[1], c[:, 2] - e[2]
    c[:, 1] = e[1] + ry * np.cos(a) - rz * np.sin(a)
    c[:, 2] = e[2] + ry * np.sin(a) + rz * np.cos(a)
    ob.data.vertices.foreach_set("co", c.astype(np.float32).ravel())
    ob.data.update()
    return reposo


_KD = {}


def _kd(ob, paso=1):
    """Árbol de los vértices de un objeto de alta (uno de cada `paso`)."""
    clave = (ob.name, paso)
    if clave not in _KD:
        co = _co(ob)[::paso]
        kd = KDTree(len(co))
        for i, p in enumerate(co.tolist()):
            kd.insert(p, i * paso)
        kd.balance()
        _KD[clave] = kd
    return _KD[clave]


def junto_a_boca(co, otras):
    """(V,) bool: vértices a menos de BOCA_RADIO de las otras piezas de la boca y por delante de la articulación."""
    m = np.zeros(len(co), bool)
    if not otras:
        return m
    cand = np.nonzero(co[:, 1] < eje_mandibula()[1] + 0.05)[0]
    for o in otras:
        kd = _kd(o, 3)
        for i in cand.tolist():
            if not m[i] and kd.find(co[i].tolist())[2] < BOCA_RADIO:
                m[i] = True
    return m


def _grupo(ob, pesos):
    g = ob.vertex_groups.new(name="_simplificar")
    for i, x in enumerate(np.asarray(pesos, np.float64).tolist()):
        g.add([i], x, "REPLACE")
    return g.name


def normales_de_alta(baja, alta):
    """Las normales a medida del filo del labio (las de la cabeza entera, que tapan la junta con la boca cerrada)
    pasan a la baja: donde la alta las lleva distintas de las de su malla, la baja toma las de la alta."""
    if not alta.data.has_custom_normals:
        return 0
    me = alta.data
    nl = len(me.loops)
    cn = np.empty(nl * 3, np.float32)
    me.corner_normals.foreach_get("vector", cn)
    li = np.empty(nl, np.int32)
    me.loops.foreach_get("vertex_index", li)
    nv = len(me.vertices)
    medida = np.stack([np.bincount(li, cn.reshape(-1, 3)[:, c], nv) for c in range(3)], axis=1)
    medida /= np.maximum(np.linalg.norm(medida, axis=1, keepdims=True), 1e-9)
    geo = np.empty(nv * 3, np.float32)
    me.vertex_normals.foreach_get("vector", geo)
    dif = np.linalg.norm(medida - geo.reshape(-1, 3), axis=1)
    kd = _kd(alta)
    bm_ = baja.data
    propia = np.empty(len(bm_.vertices) * 3, np.float32)
    bm_.vertex_normals.foreach_get("vector", propia)
    propia = propia.reshape(-1, 3).astype(np.float64)
    cerca = np.array([kd.find(p)[1] for p in _co(baja).tolist()], np.int64)
    k = np.clip(dif[cerca] / 0.15, 0.0, 1.0)[:, None]
    if float(k.max()) < 0.05:       # la alta no trae normales distintas de las de su malla: no hay nada que pasar
        return 0
    n = propia * (1 - k) + medida[cerca] * k
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    bm_.normals_split_custom_set_from_vertices(n.astype(np.float32).tolist())
    return int((k[:, 0] > 0.5).sum())


def reducir_piel(ob, parte, tris, con_importancia=True, alisar=4, boca=None):
    """Copia reducida de un objeto de piel: triangulada, sin atributos, sombreado suave.
    boca: las otras piezas de la boca (alta). Junto a ellas la malla queda fina (BOCA_ARISTA) y sin alisar."""
    t0 = time.time()
    n0 = _tris(ob)
    baja = bpy.data.objects.new("baja_" + ob.name, ob.data.copy())
    bpy.context.scene.collection.objects.link(baja)
    baja.data.materials.clear()
    relieve = "relieve" in ob.data.attributes
    if relieve:
        _decimar(baja, max(tris * 8, 90000))
        antes = _co(baja).copy()
        _taubin(baja, alisar)
        if boca:        # el filo del labio no se alisa: cierra contra la otra pieza con 1,5 mm de solape
            m = junto_a_boca(antes, boca)
            co = _co(baja)
            co[m] = antes[m]
            baja.data.vertices.foreach_set("co", co.ravel())
            baja.data.update()
    if boca:
        ar = np.empty(len(baja.data.polygons), np.float32)
        baja.data.polygons.foreach_get("area", ar)
        _decimar(baja, max(int(float(ar.sum()) / (0.433 * BOCA_ARISTA ** 2)), int(tris * FINO)))
        m = junto_a_boca(_co(baja), boca)
        _decimar(baja, int(tris * FINO), _grupo(baja, np.where(m, 0.0, 1.0)), 30.0)
        baja.vertex_groups.clear()
    else:
        _decimar(baja, int(tris * FINO))
    w = importancia(parte, _co(baja)) if con_importancia else np.zeros(1, np.float32)
    if float(w.max()) > 0.05:
        # el modificador encarece las aristas de peso bajo: peso = 1 - importancia deja para el final lo importante
        if boca:
            w = np.maximum(w, junto_a_boca(_co(baja), boca))
        _decimar(baja, tris, _grupo(baja, 1.0 - w), 2.0 if boca else 1.0)
        baja.vertex_groups.clear()
        if _tris(baja) > tris * 1.1:        # lo protegido no dejaba llegar: un último paso sin pesos (guarda los filos)
            _decimar(baja, tris)
    else:
        _decimar(baja, tris)
    bm = bmesh.new()
    bm.from_mesh(baja.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    # (dentro de la misma pieza: la cabeza y la mandíbula son objetos distintos y aquí no pueden soldarse)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=3e-5 if boca else 1e-6)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    abiertas = [e for e in bm.edges if e.is_boundary]
    if abiertas:        # una pieza de la boca con un agujero se vería al abrirla
        bmesh.ops.holes_fill(bm, edges=abiertas, sides=0)
    borde = sum(1 for e in bm.edges if e.is_boundary)
    multiples = sum(1 for e in bm.edges if len(e.link_faces) > 2)
    if borde or multiples:
        print("AVISO %s: %d aristas de borde (agujero) y %d con más de dos caras (pellizco, no se ve)"
              % (ob.name, borde, multiples), flush=True)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(baja.data)
    bm.free()
    for a in [a.name for a in baja.data.attributes if not a.is_required and not a.name.startswith(".")]:
        try:
            baja.data.attributes.remove(baja.data.attributes[a])
        except (KeyError, RuntimeError):
            pass
    while baja.data.uv_layers:
        baja.data.uv_layers.remove(baja.data.uv_layers[0])
    baja.data.shade_smooth()
    # comprobación de densidad: arista media en lo importante y en el resto
    co = _co(baja)
    e = np.empty(len(baja.data.edges) * 2, np.int64)
    baja.data.edges.foreach_get("vertices", e)
    le = np.linalg.norm(co[e[0::2]] - co[e[1::2]], axis=1)
    wi = importancia(parte, co)
    we = np.minimum(wi[e[0::2]], wi[e[1::2]])
    fino = float(le[we > 0.6].mean()) if (we > 0.6).any() else 0.0
    resto = float(le[we < 0.2].mean()) if (we < 0.2).any() else 0.0
    ab, inv, vol = T.revisar(baja, False)
    print("PIEL %s: %d -> %d tris (arista media: fino %.3f, resto %.3f; abiertas %d, invertidas %d) %.1f s"
          % (ob.name, n0, _tris(baja), fino, resto, ab, inv, time.time() - t0), flush=True)
    return baja



# ------------------------------------------------------------------ mechones de baja
def _componentes(me):
    """Hebras = trozos sueltos de la malla, que van en tramos seguidos de vértices. Devuelve (inicio, fin, grado)."""
    nv = len(me.vertices)
    e = np.empty(len(me.edges) * 2, np.int64)
    me.edges.foreach_get("vertices", e)
    a, b = e[0::2], e[1::2]
    mx = np.arange(nv)
    np.maximum.at(mx, a, b)
    np.maximum.at(mx, b, a)
    fin = np.nonzero(np.maximum.accumulate(mx) == np.arange(nv))[0] + 1
    ini = np.concatenate([[0], fin[:-1]])
    return ini, fin, np.bincount(e, minlength=nv)



def _elegir_anillos(X, minimo, maximo, tol):
    """Índices de los anillos que mejor guardan la polilínea X (N,D): siempre el primero y el último."""
    n = len(X)
    sel = [0, n - 1]
    while len(sel) < min(maximo, n):
        sel.sort()
        mejor, cual = -1.0, None
        for a, b in zip(sel[:-1], sel[1:]):
            if b - a < 2:
                continue
            seg = X[b] - X[a]
            q = X[a + 1:b] - X[a]
            h = np.clip((q @ seg) / max(float(seg @ seg), 1e-18), 0, 1)
            d = np.linalg.norm(q - h[:, None] * seg, axis=1)
            i = int(np.argmax(d))
            if d[i] > mejor:
                mejor, cual = float(d[i]), a + 1 + i
        if cual is None or (len(sel) >= minimo and mejor < tol):
            break
        sel.append(cual)
    return sorted(sel)



def _hebra(co, mech, s, K, N, lados, anillos, tol):
    """Versión de pocos lados de una hebra (anillos N×K + raíz + punta desde el vértice s).
    Devuelve dict con V, F (triángulos), UVd (F,3,2) de la cara de fuera/dentro sin colocar, dentro (F,) bool, t, etc."""
    V = co[s:s + N * K].reshape(N, K, 3)
    u = mech[s:s + N * K, 1].reshape(N, K)
    cap0, cap1 = co[s + N * K], co[s + N * K + 1]
    C = V.mean(axis=1)
    kp, km = int(np.argmax(u[N // 2])), int(np.argmin(u[N // 2]))
    W = np.linalg.norm(V[:, kp] - V[:, km], axis=1)
    r0 = int(np.argmax(W))
    w0 = max(float(W[r0]), 1e-9)
    lat = (V[r0, kp] - V[r0, km]) / w0
    med = (V[r0, kp] + V[r0, km]) * 0.5
    tan = _unit(C[min(r0 + 1, N - 1)] - C[max(r0 - 1, 0)])
    up = _unit(np.cross(tan, lat))
    rel = V[r0] - med
    if float((rel @ up).mean()) < 0:      # la cara de fuera lleva muchos más vértices: la media cae de su lado
        up = -up
    x = (rel @ lat) / (w0 * 0.5)
    y = (rel @ up) / max(float(np.abs(rel @ up).max()), 1e-9)
    elegidos = {}
    for ang in SECCION[lados]:
        a = math.radians(ang)
        k = kp if ang == 0 else km if ang == 180 else int(np.argmax(x * math.cos(a) + y * math.sin(a)))
        if k not in elegidos:
            elegidos[k] = 0.0 if k == kp else math.pi if k == km else float(np.arctan2(y[k], x[k]) % (2 * math.pi))
    if len(elegidos) < 3:
        return None
    sec = sorted(elegidos, key=lambda k: elegidos[k])
    n_fuera = sum(1 for k in sec if 0.0 < elegidos[k] < math.pi)     # vértices entre los dos bordes, por fuera
    S = len(sec)
    ia = _elegir_anillos(np.hstack([C, W[:, None] * 0.5]), anillos[0], anillos[1], tol)
    R = len(ia)
    Vb = V[ia][:, sec]                                               # (R,S,3)
    # Con pocos anillos la hoja redondeada se queda en rombo y pierde superficie (la cola adelgazaba a ojos vista):
    # se ensanchan los anillos elegidos lo justo para que el perfil de anchos encierre la misma área que en la alta.
    d0c, d1c = float(np.linalg.norm(cap0 - C[0])), float(np.linalg.norm(cap1 - C[-1]))
    sl = np.concatenate([[-d0c], np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))])])
    sl = np.concatenate([sl, [sl[-1] + d1c]])
    wl = np.concatenate([[0.0], W, [0.0]])
    sel = [0] + [i + 1 for i in ia] + [N + 1]
    area_alta = float(np.sum((wl[1:] + wl[:-1]) * np.diff(sl)))
    area_baja = float(np.sum((wl[sel][1:] + wl[sel][:-1]) * np.diff(sl[sel])))
    engorde = min(max(area_alta / max(area_baja, 1e-12), 1.0), ENGORDE_MAX)
    Cs = V[ia].mean(axis=1)[:, None, :]
    Vb = Cs + (Vb - Cs) * engorde
    verts = np.vstack([Vb.reshape(-1, 3), cap0[None], cap1[None]])
    i0, i1 = R * S, R * S + 1
    # UV: una isla rectangular por hebra: largo a lo largo y cuerda de la sección a lo ancho, con la cara de dentro
    # encogida (apenas se ve). La costura va por un canto.
    Cb = Vb.mean(axis=1)
    U = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(Cb, axis=0), axis=1))])
    ancho = V[r0][sec]
    cuerda = np.linalg.norm(np.roll(ancho, -1, axis=0) - ancho, axis=1)   # cuerda j: de sec[j] a sec[j+1]
    vj = np.zeros((S, 2))                                             # (v en j, v en j+1) de cada cuerda
    acc = 0.0
    for j in range(S):
        ch = cuerda[j] * (PESO_DENTRO if j > n_fuera else 1.0)
        vj[j] = (acc, acc + ch)
        acc += ch
    d0 = max(float(np.linalg.norm(cap0 - Cb[0])), 0.25 * w0)
    d1 = max(float(np.linalg.norm(cap1 - Cb[-1])), 0.25 * w0)
    F, UV, DEN = [], [], []
    for j in range(S):
        j2 = (j + 1) % S
        den = j > n_fuera
        va, vb = vj[j]
        for r in range(R - 1):
            a, b, c, d = r * S + j, r * S + j2, (r + 1) * S + j2, (r + 1) * S + j
            F += [(a, b, c), (a, c, d)]
            UV += [((U[r], va), (U[r], vb), (U[r + 1], vb)), ((U[r], va), (U[r + 1], vb), (U[r + 1], va))]
            DEN += [den, den]
        F.append((j2, j, i0))
        UV.append(((U[0], vb), (U[0], va), (U[0] - d0, (va + vb) * 0.5)))
        a, b = (R - 1) * S + j, (R - 1) * S + j2
        F.append((a, b, i1))
        UV.append(((U[-1], va), (U[-1], vb), (U[-1] + d1, (va + vb) * 0.5)))
        DEN += [den, den]
    F = np.array(F, np.int64)
    if T._volumen(verts, F) < 0:
        F = F[:, ::-1]
        UV = [t[::-1] for t in UV]
    t = np.concatenate([mech[s:s + N * K, 0].reshape(N, K)[ia][:, sec].ravel(), [0.0, 1.0]])
    UV = np.array(UV, np.float64) * (UV_LARGO, UV_ANCHO)
    return {"V": verts, "F": F, "UV": UV, "dentro": np.array(DEN, bool), "t": t,
            "raiz": C[0].copy(), "ancho": w0, "pelillo": K <= 8, "engorde": engorde}



def bajar_mechones(altas):
    """Prueba niveles de ahorro hasta que los mechones caben en TOPE_MECHONES."""
    cfg = {k: dict(v) for k, v in MECHON.items()}
    for nivel, cambio in enumerate(AHORRO):
        for capa, c in cambio.items():
            cfg[capa].update(c)
        hebras, n = _bajar_mechones(altas, cfg)
        tris = sum(len(h["F"]) for h in hebras)
        if tris <= TOPE_MECHONES:
            break
    print("MECHONES nivel de ahorro %d de %d (%d triángulos, tope %d): %s" % (nivel, len(AHORRO) - 1, tris, TOPE_MECHONES, cfg),
          flush=True)
    return hebras, n, nivel


def _bajar_mechones(altas, MECHON):
    """altas: [(objeto, parte, capa)]. Devuelve (hebras, n_mechones): lista de dicts de _hebra con 'mechon' (número
    global), 'parte', 'capa', 'alta' (objeto) y 'tramo' (inicio, fin de sus vértices en la alta)."""
    t0 = time.time()
    hebras, claves, raros = [], {}, 0
    for ob, parte, capa in altas:
        me = ob.data
        co = _co(ob).astype(np.float64)
        mech = T.atributo(ob, "mechon").astype(np.float64)
        mi = T._atr_float(ob, "mechon_i", np.int32)
        mand = T._atr_float(ob, "mandibula")
        ini, fin, grado = _componentes(me)
        cfg = MECHON[capa]
        for s, e in zip(ini.tolist(), fin.tolist()):
            M = e - s
            K = int(grado[e - 1])
            N = (M - 2) // K if K >= 3 else 0
            if N < 2 or N * K + 2 != M or int(grado[e - 2]) != K:
                raros += 1
                continue
            if K <= 8 and cfg["pelillo_lados"] is None:
                continue
            if K <= 8:
                h = _hebra(co, mech, s, K, N, cfg["pelillo_lados"], cfg["pelillo_anillos"], cfg["tol"])
            else:
                h = _hebra(co, mech, s, K, N, cfg["lados"], cfg["anillos"], cfg["tol"])
            if h is None:
                raros += 1
                continue
            clave = (ob.name, int(mi[s]), int(round(float(mech[s, 2]) * 1e6)))
            h.update(mechon=claves.setdefault(clave, len(claves)), parte=parte, capa=capa, alta=ob, tramo=(s, e),
                     mandibula=0.0 if mand is None else float(mand[s + N * K]))
            hebras.append(h)
    # la raíz del mechón es la de su hebra más ancha (los pelillos nacen del canto, no de la piel)
    ancha = {}
    for h in hebras:
        if h["mechon"] not in ancha or (ancha[h["mechon"]]["pelillo"], -ancha[h["mechon"]]["ancho"]) > (h["pelillo"], -h["ancho"]):
            ancha[h["mechon"]] = h
    for h in hebras:
        h["raiz"] = ancha[h["mechon"]]["raiz"]
        h["mandibula"] = ancha[h["mechon"]]["mandibula"]     # el mechón entero gira lo que gire su raíz
    np_ = sum(1 for h in hebras if h["pelillo"])
    print("MECHONES: %d mechones, %d hebras (%d pelillos), %d triángulos; hebras sin leer %d; %.1f s"
          % (len(claves), len(hebras), np_, sum(len(h["F"]) for h in hebras), raros, time.time() - t0), flush=True)
    for parte in PARTES:
        for capa in MECHON:
            g = [h["engorde"] for h in hebras if h["parte"] == parte and h["capa"] == capa and not h["pelillo"]]
            if g:
                print("   engorde %s/%s: medio %.2f, máximo %.2f, al tope %d de %d"
                      % (parte, capa, np.mean(g), np.max(g), sum(1 for x in g if x >= ENGORDE_MAX), len(g)), flush=True)
    if raros:
        print("AVISO: %d hebras no tienen forma de rejilla de anillos y se han quedado fuera" % raros, flush=True)
    return hebras, len(claves)



def _atr(me, nombre, tipo, valores):
    if nombre in me.attributes:
        me.attributes.remove(me.attributes[nombre])
    a = me.attributes.new(nombre, tipo, "POINT")
    if tipo == "FLOAT_VECTOR":
        a.data.foreach_set("vector", np.ascontiguousarray(valores, np.float32).ravel())
    else:
        a.data.foreach_set("value", np.ascontiguousarray(valores, np.int32 if tipo == "INT" else np.float32))



def _leer(me, nombre, tipo):
    a = me.attributes[nombre]
    if tipo == "FLOAT_VECTOR":
        v = np.empty(len(a.data) * 3, np.float32)
        a.data.foreach_get("vector", v)
        return v.reshape(-1, 3)
    v = np.empty(len(a.data), np.int32 if tipo == "INT" else np.float32)
    a.data.foreach_get("value", v)
    return v



def separar(hebras):
    """Lleva cada hebra a una casilla propia: mueve los vértices de la ALTA (y guarda su sitio en «pos0») y devuelve el
    desplazamiento de cada hebra."""
    diag = max(float(np.linalg.norm(h["V"].max(0) - h["V"].min(0))) for h in hebras)
    paso = diag + 0.6
    G = int(math.ceil(math.sqrt(len(hebras))))
    por_alta = {}
    for i, h in enumerate(hebras):
        centro = (h["V"].max(0) + h["V"].min(0)) * 0.5
        h["salto"] = np.array(((i % G) * paso, (i // G) * paso + 20.0, 0.0)) - centro * np.array((1.0, 1.0, 0.0))
        por_alta.setdefault(h["alta"].name, []).append(h)
    for nombre, hs in por_alta.items():
        ob = bpy.data.objects[nombre]
        co = _co(ob)
        nuevo = co + np.array((0.0, 0.0, -50.0), np.float32)      # las hebras no leídas, lejos de todo
        for h in hs:
            s, e = h["tramo"]
            nuevo[s:e] = co[s:e] + h["salto"].astype(np.float32)
        ob.data.vertices.foreach_set("co", nuevo.ravel())
        ob.data.update()
    print("SEPARAR: %d hebras en casillas de %.2f (%d por fila)" % (len(hebras), paso, G), flush=True)



def objeto_mechones(hebras, zona_de_raiz):
    """Un objeto con todas las hebras de baja, ya separadas (atributo «_salto» para devolverlas a su sitio)."""
    V, F, UV, DEN, base = [], [], [], [], 0
    zona, capa, mid, raiz, tt, salto, mand = [], [], [], [], [], [], []
    for h in hebras:
        n = len(h["V"])
        V.append(h["V"] + h["salto"])
        F.append(h["F"] + base)
        DEN.append(h["dentro"])
        base += n
        k = PESO_MECHON.get(h["parte"], 1.0) * (0.8 if h["capa"] == "relieve" else 1.0)
        UV.append(h["UV"] * (k * (PESO_PELILLO if h["pelillo"] else 1.0)))
        zona.append(np.full(n, zona_de_raiz[h["mechon"]], np.int32))
        capa.append(np.full(n, CAPAS.index("mechon_" + h["capa"]), np.int32))
        mid.append(np.full(n, h["mechon"], np.int32))
        raiz.append(np.tile(h["raiz"], (n, 1)))
        tt.append(h["t"])
        salto.append(np.tile(h["salto"], (n, 1)))
        mand.append(np.full(n, h["mandibula"], np.float32))
    ob = T._objeto("baja_mechones", np.vstack(V), np.vstack(F), bpy.context.scene.collection)
    me = ob.data
    me.uv_layers.new(name=UVN)
    me.uv_layers[UVN].uv.foreach_set("vector", np.vstack(UV).astype(np.float32).ravel())
    _atr(me, "zona", "INT", np.concatenate(zona))
    _atr(me, "capa", "INT", np.concatenate(capa))
    _atr(me, "mechon_id", "INT", np.concatenate(mid))
    _atr(me, "raiz", "FLOAT_VECTOR", np.vstack(raiz))
    _atr(me, "mechon_t", "FLOAT", np.concatenate(tt))
    _atr(me, "mandibula", "FLOAT", np.concatenate(mand))
    _atr(me, "_salto", "FLOAT_VECTOR", np.vstack(salto))
    a = me.attributes.new("_dentro", "INT", "FACE")
    a.data.foreach_set("value", np.concatenate(DEN).astype(np.int32))
    return ob



def juntar_hebras(ob):
    """Devuelve las hebras de baja a su sitio."""
    co = _co(ob) - _leer(ob.data, "_salto", "FLOAT_VECTOR")
    ob.data.vertices.foreach_set("co", co.ravel())
    ob.data.attributes.remove(ob.data.attributes["_salto"])
    ob.data.update()



def zonas_mechones(hebras, n, pieles):
    """Zona de cada mechón: la de la piel donde nace; en la cabeza, los crema del cuello y de bajo la barbilla son
    pechera. pieles: [(objeto de baja, parte)] ya con su atributo «zona»."""
    P, Zp = [], []
    for ob, parte in pieles:
        if ob.data.attributes.get("capa") is not None and int(_leer(ob.data, "capa", "INT")[0]) != 0:
            continue
        P.append(_co(ob))
        Zp.append(_leer(ob.data, "zona", "INT"))
    P, Zp = np.vstack(P), np.concatenate(Zp)
    kd = KDTree(len(P))
    for i, p in enumerate(P.tolist()):
        kd.insert(p, i)
    kd.balance()
    res = np.zeros(n, np.int32)
    visto = set()
    for h in hebras:
        m = h["mechon"]
        if m in visto or h["pelillo"]:
            continue
        visto.add(m)
        if h["parte"] == "cola":
            res[m] = Z["cola"]
            continue
        # se busca entre las pieles de su parte primero (la melena nace del cuello aunque roce el lomo)
        z = int(Zp[kd.find(h["raiz"].tolist())[1]])
        if h["parte"] == "cabeza":
            if z not in (Z["cabeza"], Z["oreja_i"], Z["oreja_d"], Z["melena"]):
                z = Z["melena"]
            s, e = h["tramo"]
            if h["alta"].name not in _COL:
                col = np.empty(len(h["alta"].data.vertices) * 4, np.float32)
                h["alta"].data.attributes["Col"].data.foreach_get("color", col)
                _COL[h["alta"].name] = col.reshape(-1, 4)
            c = _COL[h["alta"].name][s:e, :3].mean(axis=0)
            crema = c[1] > 0.4 * c[0]
            if crema and (z == Z["melena"] or h["raiz"][2] < 1.95):
                z = Z["pechera"]
        elif z in (Z["cabeza"], Z["oreja_i"], Z["oreja_d"], Z["melena"], Z["cola"]):
            z = Z["cuerpo"]
        res[m] = z
    return res



_COL = {}



# ------------------------------------------------------------------ UV
def _area2(uv):
    a, b = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    return float(np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]).sum() * 0.5)




def _uvs(ob):
    d = np.empty(len(ob.data.loops) * 2, np.float32)
    ob.data.uv_layers[UVN].uv.foreach_get("vector", d)
    return d.reshape(-1, 2)



def _editar(objetos):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objetos:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = objetos[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")



def desplegar_piel(ob, peso):
    """Proyección por grupos de caras (sin dobleces) y escala a unidades de mundo × peso."""
    while ob.data.uv_layers:
        ob.data.uv_layers.remove(ob.data.uv_layers[0])
    ob.data.uv_layers.new(name=UVN)
    _editar([ob])
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=True,
                             scale_to_bounds=False)
    # La proyección deja algún pliegue (caras montadas en la misma isla: de ahí las motas negras del ceño y la boca).
    # Las caras montadas se vuelven a proyectar aparte, con ángulo más cerrado, hasta que no quede ninguna.
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    for angulo in (35, 20, 10):
        try:
            bpy.ops.mesh.select_all(action="DESELECT")
            bpy.ops.uv.select_overlap()
        except RuntimeError as ex:
            print("AVISO no se pudieron buscar pliegues de UV en %s: %s" % (ob.name, ex), flush=True)
            break
        bpy.ops.object.mode_set(mode="OBJECT")
        sel = np.zeros(len(ob.data.polygons), bool)
        ob.data.polygons.foreach_get("select", sel)
        bpy.ops.object.mode_set(mode="EDIT")
        print("PLIEGUES %s: %d caras montadas" % (ob.name, int(sel.sum())), flush=True)
        if not sel.any():
            break
        bpy.ops.uv.smart_project(angle_limit=math.radians(angulo), island_margin=0.0, area_weight=0.0, correct_aspect=True,
                                 scale_to_bounds=False)
        # las islas nuevas caen encima de las viejas: se apartan para que la vuelta siguiente no las cuente como pliegue
        bpy.ops.object.mode_set(mode="OBJECT")
        uv = _uvs(ob).reshape(-1, 3, 2)
        uv[sel] += (0.0, 3.0 * angulo)
        ob.data.uv_layers[UVN].uv.foreach_set("vector", uv.astype(np.float32).ravel())
        bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = _uvs(ob).astype(np.float64).reshape(-1, 3, 2)
    a2 = _area2(uv)
    a3 = np.empty(len(ob.data.polygons), np.float32)
    ob.data.polygons.foreach_get("area", a3)
    k = math.sqrt(float(a3.sum()) / max(float(a2), 1e-12)) * peso
    ob.data.uv_layers[UVN].uv.foreach_set("vector", (uv.reshape(-1, 2) * k).astype(np.float32).ravel())



def empaquetar(objetos):
    t0 = time.time()
    bpy.context.scene.tool_settings.use_uv_select_sync = True
    _editar(objetos)
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=MARGEN / LADO, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    # densidad conseguida
    uv = np.vstack([_uvs(o) for o in objetos]).astype(np.float64).reshape(-1, 3, 2)
    a2 = _area2(uv)
    a3 = 0.0
    for o in objetos:
        ar = np.empty(len(o.data.polygons), np.float32)
        o.data.polygons.foreach_get("area", ar)
        a3 += float(ar.sum())
    print("ATLAS %d: ocupado %.0f %%, densidad media %.0f px por unidad, caja UV %s - %s, %.1f s" % (
        LADO, a2 * 100, math.sqrt(a2 / a3) * LADO, np.round(uv.reshape(-1, 2).min(0), 3).tolist(), np.round(uv.reshape(-1, 2).max(0), 3).tolist(),
        time.time() - t0), flush=True)



def _raster(uv, lado):
    """Cuántos triángulos cubren cada texel (fila 0 = v=0). uv: (F,3,2)."""
    n = np.zeros((lado, lado), np.int16)
    t = uv.astype(np.float64) * lado - 0.5
    for a, b, c in t:
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int)
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, lado - 1), min(y1, lado - 1)
        det = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if x1 < x0 or y1 < y0 or abs(det) < 1e-12:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        u = ((X - a[0]) * (c[1] - a[1]) - (Y - a[1]) * (c[0] - a[0])) / det
        v = ((b[0] - a[0]) * (Y - a[1]) - (b[1] - a[1]) * (X - a[0])) / det
        n[y0:y1 + 1, x0:x1 + 1] += ((u > 1e-6) & (v > 1e-6) & (u + v < 1 - 1e-6))
    return n



# ------------------------------------------------------------------ horneado
def _cycles():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.use_adaptive_sampling = False
    sc.cycles.use_denoising = False
    sc.cycles.device = "CPU"
    try:
        pr = bpy.context.preferences.addons["cycles"].preferences
        for tipo in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
            try:
                pr.compute_device_type = tipo
            except TypeError:
                continue
            pr.get_devices()
            ds = [d for d in pr.devices if d.type == tipo]
            if ds:
                for d in pr.devices:
                    d.use = d.type == tipo
                sc.cycles.device = "GPU"
                print("CYCLES en GPU (%s: %s)" % (tipo, ", ".join(d.name for d in ds)), flush=True)
                break
        else:
            print("CYCLES en CPU", flush=True)
    except Exception as ex:  # sin GPU utilizable: CPU
        print("CYCLES en CPU (%s)" % ex, flush=True)
    bk = sc.render.bake
    bk.use_selected_to_active = True
    bk.use_clear = False
    bk.margin = 0
    bk.use_cage = False
    bk.normal_space = "TANGENT"
    bk.normal_r, bk.normal_g, bk.normal_b = "POS_X", "POS_Y", "POS_Z"     # OpenGL
    bk.target = "IMAGE_TEXTURES"



def _jaula(baja, alta):
    """Cuánto hay que hinchar la baja para envolver su alta (percentil alto de lo que asoma por fuera)."""
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    B = _co(baja).astype(np.float64)
    tri = np.empty(len(baja.data.polygons) * 3, np.int32)
    baja.data.polygons.foreach_get("vertices", tri)
    bvh = BVHTree.FromPolygons(B.tolist(), tri.reshape(-1, 3).tolist())
    V = _co(alta)
    d = []
    for p in V[::max(len(V) // 20000, 1)].tolist():
        loc, nor, _, dist = bvh.find_nearest(p)
        if nor.dot(Vector(p) - loc) > 0:
            d.append(dist)
    # corta: una jaula larga corre el dibujo de sitio en ceño, párpados y boca; lo que no se alcanza se rellena
    j = float(np.clip((np.percentile(d, 97) if d else 0.0) * 1.2 + 0.001, 0.003, 0.012))
    print("JAULA %s: %.4f" % (baja.name, j), flush=True)
    return j




def _fuente_color(mat):
    """(enchufe del color sin la oclusión, parámetros de la oclusión del material o None)."""
    nt = mat.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    s = b.inputs["Base Color"]
    if not s.is_linked:
        return tuple(s.default_value), None
    src = s.links[0].from_socket
    n = src.node
    if n.type == "VECT_MATH" and n.operation == "SCALE" and n.inputs[3].is_linked and n.inputs[0].is_linked:
        mr = n.inputs[3].links[0].from_node
        if mr.type == "MAP_RANGE" and mr.inputs[0].is_linked and mr.inputs[0].links[0].from_node.type == "AMBIENT_OCCLUSION":
            ao = mr.inputs[0].links[0].from_node
            return n.inputs[0].links[0].from_socket, (float(ao.inputs["Distance"].default_value),
                                                      [float(mr.inputs[i].default_value) for i in (1, 2, 3, 4)])
    return src, None



def _usar_pos0(mat):
    """El grano del material va en coordenadas de objeto: que lea el sitio original («pos0»), no la casilla."""
    nt = mat.node_tree
    for n in [n for n in nt.nodes if n.type == "TEX_COORD"]:
        for ln in list(n.outputs["Object"].links):
            at = nt.nodes.new("ShaderNodeAttribute")
            at.attribute_name = "pos0"
            nt.links.new(at.outputs["Vector"], ln.to_socket)



def _cablear(mats, canal):
    hecho = []
    for m in mats:
        nt = m.node_tree
        sal = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output)
        antes = sal.inputs["Surface"].links[0].from_socket if sal.inputs["Surface"].is_linked else None
        em = nt.nodes.new("ShaderNodeEmission")
        em.inputs["Strength"].default_value = 1.0
        if canal == "color":
            v, _ = _fuente_color(m)
            if isinstance(v, bpy.types.NodeSocket):
                nt.links.new(v, em.inputs["Color"])
            else:
                em.inputs["Color"].default_value = v
        else:
            em.inputs["Color"].default_value = (1, 1, 1, 1)
        nt.links.new(em.outputs[0], sal.inputs["Surface"])
        hecho.append((nt, sal, antes, em))
    return hecho



def _descablear(hecho):
    for nt, sal, antes, em in hecho:
        nt.nodes.remove(em)
        if antes is not None:
            nt.links.new(antes, sal.inputs["Surface"])



def _rellenar(a, valido):
    """Rellena lo no válido desde los vecinos (pirámide): sangrado de sobra para los mipmaps."""
    lado = a.shape[0]
    w = valido.astype(np.float32)[:, :, None]
    niveles = [(a * w, w)]
    while niveles[-1][0].shape[0] > 1:
        c, p = niveles[-1]
        h = c.shape[0] // 2
        c = c.reshape(h, 2, h, 2, -1).sum((1, 3))
        p = p.reshape(h, 2, h, 2, 1).sum((1, 3))
        k = np.minimum(p, 1) / np.maximum(p, 1e-8)
        niveles.append((c * k, np.minimum(p, 1)))
    out = niveles[-1][0] / np.maximum(niveles[-1][1], 1e-8)
    for c, p in niveles[-2::-1]:
        out = c + out.repeat(2, 0).repeat(2, 1) * (1 - p)
    return out[:lado, :lado].astype(np.float32)



def _dilatar(a, valido, isla, pasos=8):
    """Los texels de isla sin acierto del rayo toman el color de sus vecinos con acierto (casi siempre de su misma
    isla: las demás quedan a MARGEN píxeles)."""
    a, valido = a.copy(), valido.copy()
    for _ in range(pasos):
        falta = isla & ~valido
        if not falta.any():
            break
        suma = np.zeros_like(a)
        n = np.zeros(valido.shape, np.float32)
        for eje, d in ((0, 1), (0, -1), (1, 1), (1, -1)):
            v = np.roll(valido, d, axis=eje)
            suma += np.roll(a, d, axis=eje) * v[:, :, None]
            n += v
        pon = falta & (n > 0)
        a[pon] = suma[pon] / n[pon][:, None]
        valido |= pon
    return a, valido


def _srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - 0.055).astype(np.float32)



def _guardar_img(ruta, rgb):
    """rgb (lado,lado,3) ya codificado, fila 0 = v=0."""
    h, w = rgb.shape[:2]
    im = bpy.data.images.new("_t", w, h, alpha=False)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.dstack([rgb, np.ones((h, w), np.float32)]).astype(np.float32).ravel())
    im.file_format = "PNG"
    im.filepath_raw = ruta
    im.save()
    bpy.data.images.remove(im)



def _imagen(nombre):
    img = bpy.data.images.new(nombre, LADO, LADO, alpha=True, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.zeros(LADO * LADO * 4, np.float32))
    return img



def _pixeles(img):
    d = np.empty(LADO * LADO * 4, np.float32)
    img.pixels.foreach_get(d)
    return d.reshape(LADO, LADO, 4)[:, :, :3].copy()



def hornear_de_alta(pares):
    """pares: [(altas, baja, extrusión, distancia máxima)]. Devuelve {'cobertura','color','normal'} (lado,lado,3)."""
    sc = bpy.context.scene
    mat = bpy.data.materials.new("_horneo")
    mat.use_nodes = True
    nodo = mat.node_tree.nodes.new("ShaderNodeTexImage")
    mat.node_tree.nodes.active = nodo
    todos = [o for o in sc.objects if o.type == "MESH"]
    for _, b, _, _ in pares:
        b.data.materials.clear()
        b.data.materials.append(mat)
    mats = list({s.material for al, _, _, _ in pares for a in al for s in a.material_slots if s.material})
    buf = {}
    for canal in ("cobertura", "color", "normal"):
        t0 = time.time()
        img = _imagen("_h_" + canal)
        nodo.image = img
        deshacer = _cablear(mats, canal) if canal != "normal" else []
        sc.cycles.samples = MUESTRAS[canal]
        for al, b, ext, dist in pares:
            for o in todos:
                o.hide_render = not (o in al or o is b)
            bpy.ops.object.select_all(action="DESELECT")
            for a in al:
                a.select_set(True)
            b.select_set(True)
            bpy.context.view_layer.objects.active = b
            bpy.ops.object.bake(type="NORMAL" if canal == "normal" else "EMIT", use_selected_to_active=True,
                                use_clear=False, margin=0, cage_extrusion=ext, max_ray_distance=dist)
        _descablear(deshacer)
        buf[canal] = _pixeles(img)
        bpy.data.images.remove(img)
        print("HORNEADO %s %.1f s" % (canal, time.time() - t0), flush=True)
    for o in todos:
        o.hide_render = False
    bpy.data.materials.remove(mat)
    return buf



def hornear_oclusion(ob, ao, caras_ojos):
    """Oclusión de la malla de juego sobre sí misma, con la misma medida que el material de la alta."""
    t0 = time.time()
    sc = bpy.context.scene
    dist, (a, b, c, d) = ao if ao else (0.22, [0.2, 0.95, 0.45, 1.0])
    img = _imagen("_h_ao")
    mats = []
    for nombre, blanco in (("_ao", False), ("_ao_blanco", True)):
        m = bpy.data.materials.new(nombre)
        m.use_nodes = True
        nt = m.node_tree
        for n in list(nt.nodes):
            if n.type != "OUTPUT_MATERIAL":
                nt.nodes.remove(n)
        sal = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        em = nt.nodes.new("ShaderNodeEmission")
        if blanco:
            em.inputs["Color"].default_value = (1, 1, 1, 1)
        else:
            oc = nt.nodes.new("ShaderNodeAmbientOcclusion")
            oc.samples = 16
            oc.inputs["Distance"].default_value = dist
            mr = nt.nodes.new("ShaderNodeMapRange")
            mr.clamp = True
            nt.links.new(oc.outputs["AO"], mr.inputs[0])
            for i, v in zip((1, 2, 3, 4), (a, b, 0.0, 1.0)):
                mr.inputs[i].default_value = v
            nt.links.new(mr.outputs[0], em.inputs["Color"])
        nt.links.new(em.outputs[0], sal.inputs["Surface"])
        tx = nt.nodes.new("ShaderNodeTexImage")
        tx.image = img
        nt.nodes.active = tx
        mats.append(m)
    previos = [s.material for s in ob.material_slots]
    previo_idx = np.empty(len(ob.data.polygons), np.int32)
    ob.data.polygons.foreach_get("material_index", previo_idx)
    ob.data.materials.clear()
    for m in mats:
        ob.data.materials.append(m)
    ob.data.polygons.foreach_set("material_index", caras_ojos.astype(np.int32))
    for o in sc.objects:
        if o.type == "MESH":
            o.hide_render = o is not ob
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    sc.cycles.samples = MUESTRAS["ao"]
    bpy.ops.object.bake(type="EMIT", use_selected_to_active=False, use_clear=False, margin=0)
    d = np.empty(LADO * LADO * 4, np.float32)
    img.pixels.foreach_get(d)
    d = d.reshape(LADO, LADO, 4)
    res, hecho = d[:, :, 0].copy(), d[:, :, 3] > 0.5       # hecho: texels que el horneado ha escrito de verdad
    bpy.data.images.remove(img)
    ob.data.materials.clear()
    for m in previos:
        ob.data.materials.append(m)
    ob.data.polygons.foreach_set("material_index", previo_idx)
    for m in mats:
        bpy.data.materials.remove(m)
    print("HORNEADO oclusión %.1f s" % (time.time() - t0), flush=True)
    return res, c, hecho      # c = valor más oscuro del material (1 - ao)



def material_juego(nombre, rutas, rugosidad, emision=0.0):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    def tex(clave, color):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.get(os.path.basename(rutas[clave])) or bpy.data.images.load(rutas[clave])
        n.image.colorspace_settings.name = "sRGB" if color else "Non-Color"
        if not n.image.packed_file:
            n.image.pack()
        return n.outputs["Color"]
    col = tex("color", True)
    nt.links.new(col, b.inputs["Base Color"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.uv_map = UVN
    nt.links.new(tex("normal", False), nm.inputs["Color"])
    nt.links.new(nm.outputs[0], b.inputs["Normal"])
    b.inputs["Roughness"].default_value = rugosidad
    b.inputs["Metallic"].default_value = 0.0
    if emision > 0:
        nt.links.new(col, b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emision
    m.use_backface_culling = True
    return m



# ------------------------------------------------------------------ proceso
def hornear():
    t_total = time.time()
    tiempos = {}
    os.makedirs(JUEGO, exist_ok=True)
    copias = copiar_partes()
    t0 = time.time()
    altas = cargar_altas(copias)
    bpy.context.preferences.filepaths.save_version = 0
    tris_alta = sum(_tris(o) for o, _ in altas)
    print("ALTA: %d objetos, %d triángulos" % (len(altas), tris_alta), flush=True)
    for o, _ in altas:      # el grano del material, en el sitio original aunque la hebra se mueva
        _atr(o.data, "pos0", "FLOAT_VECTOR", _co(o))
    mats_alta = list({s.material for o, _ in altas for s in o.material_slots if s.material})
    ao = None
    rugosidad = {}
    for m in mats_alta:
        _usar_pos0(m)
        ao = ao or _fuente_color(m)[1]
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        if not m.name.startswith("Boca"):       # dientes y lengua van en el material «Loberno», con su rugosidad
            rugosidad["Ojos" if m.name.startswith("Ojos") else "Loberno"] = float(b.inputs["Roughness"].default_value)
    tiempos["cargar"] = time.time() - t0
    # --- piel
    t0 = time.time()
    pieles, pares = [], []
    for o, parte in altas:
        clase = _clase(o)
        if clase in ("silueta", "relieve"):
            continue
        cfg = PIEL.get(o.name, PIEL_OTRA)
        otras = [x for x, _ in altas if x.name in BOCA_PIEZAS[:2] and x is not o] if o.name in BOCA_PIEZAS[:2] else None
        b = reducir_piel(o, parte, cfg["tris"], clase == "piel", cfg.get("alisar", 4), otras)
        co = _co(b)
        mand = T._atr_float(o, "mandibula")
        if mand is None:
            mand = np.zeros(len(co), np.float32)
        else:           # del vértice más cercano de su propia pieza de alta
            kd = _kd(o)
            mand = mand[[kd.find(p)[1] for p in co.tolist()]]
        _atr(b.data, "mandibula", "FLOAT", mand)
        if o.name in BOCA_PIEZAS[:2]:
            print("NORMALES del labio %s: %d vértices con la normal de la alta" % (o.name, normales_de_alta(b, o)), flush=True)
        if clase == "garras":      # cada garra, con su pata
            zs = np.zeros(len(co), np.int32)
            dm = np.full(len(co), 1e9)
            for n, cadena in _patas().items():
                d = np.linalg.norm(co - np.asarray(cadena[-1], np.float32), axis=1)
                zs = np.where(d < dm, Z[n], zs)
                dm = np.minimum(d, dm)
        else:
            zs = zona_piel(parte, co)
        _atr(b.data, "zona", "INT", zs)
        _atr(b.data, "capa", "INT", np.full(len(co), CAPAS.index(clase), np.int32))
        _atr(b.data, "mechon_id", "INT", np.full(len(co), -1, np.int32))
        _atr(b.data, "raiz", "FLOAT_VECTOR", co)
        _atr(b.data, "mechon_t", "FLOAT", np.zeros(len(co), np.float32))
        desplegar_piel(b, cfg["peso"])
        pieles.append((b, parte, clase))
        j = _jaula(b, o)
        pares.append(([o], b, j, j * 3.0))
    tiempos["piel"] = time.time() - t0
    # --- mechones
    t0 = time.time()
    hebras, n_mech, nivel = bajar_mechones([(o, p, _clase(o)) for o, p in altas if _clase(o) in ("silueta", "relieve")])
    zm = zonas_mechones(hebras, n_mech, [(b, p) for b, p, _ in pieles])
    separar(hebras)
    bm_ = objeto_mechones(hebras, zm)
    altas_m = [o for o, _ in altas if _clase(o) in ("silueta", "relieve")]
    pares.append((altas_m, bm_, 0.07, 0.30))
    tiempos["mechones"] = time.time() - t0
    # --- atlas
    t0 = time.time()
    bajas = [b for b, _, _ in pieles] + [bm_]
    empaquetar(bajas)
    tiempos["atlas"] = time.time() - t0
    # --- color y normal desde la alta
    t0 = time.time()
    _cycles()
    buf = hornear_de_alta(pares)
    tiempos["hornear"] = time.time() - t0
    # --- montar la malla de juego
    t0 = time.time()
    for o, _ in altas:
        bpy.data.objects.remove(o)
    juntar_hebras(bm_)
    ojos = [b for b, _, c in pieles if c == "ojos"]
    marca = bpy.data.materials.new("_piel"), bpy.data.materials.new("_ojos")
    for b in bajas:
        b.data.materials.clear()
        b.data.materials.append(marca[1] if b in ojos else marca[0])
    bpy.ops.object.select_all(action="DESELECT")
    lob = T.juntar("Loberno", bajas)
    me = lob.data
    idx = np.empty(len(me.polygons), np.int32)
    me.polygons.foreach_get("material_index", idx)
    es_ojo = idx == [s.material for s in lob.material_slots].index(marca[1]) if ojos else np.zeros(len(idx), bool)
    uv = _uvs(lob).astype(np.float64).reshape(-1, 3, 2)
    cuenta = _raster(uv, LADO)
    isla = cuenta > 0
    solapes = int((cuenta > 1).sum())
    acierto = buf["cobertura"][:, :, 0] > 0.5
    fallos = int((isla & ~acierto).sum())
    print("ATLAS: %d texels en islas (%.0f %%), solapados %d, sin acierto del rayo %d (%.2f %%)"
          % (isla.sum(), isla.mean() * 100, solapes, fallos, 100.0 * fallos / max(isla.sum(), 1)), flush=True)
    reposo = abrir_boca(lob, AO_GRADOS)
    oc, minimo, oc_hecho = hornear_oclusion(lob, ao, es_ojo)
    abrir_boca(lob, 0.0, reposo)
    me.vertices.foreach_set("co", reposo.ravel())       # exactamente como estaba: se guarda con la boca cerrada
    me.update()
    tiempos["oclusion"] = time.time() - t0
    # --- texturas
    t0 = time.time()
    buf["color"], _ = _dilatar(buf["color"], acierto, isla)
    buf["normal"], acierto = _dilatar(buf["normal"], acierto, isla)
    # y un par de píxeles hacia fuera de cada isla con su propio color: las islas pequeñas (un triángulo suelto) se
    # leen casi enteras del borde, y el relleno general de después mezcla islas vecinas (salían esquirlas oscuras)
    todo = np.ones_like(isla)
    buf["color"], _ = _dilatar(buf["color"], acierto, todo, MARGEN - 1)
    buf["normal"], acierto = _dilatar(buf["normal"], acierto, todo, MARGEN - 1)
    color = _rellenar(buf["color"], acierto)
    den = np.empty(len(me.polygons), np.int32)
    me.attributes["_dentro"].data.foreach_get("value", den)
    dentro = _raster(uv[den > 0], LADO) > 0
    oc = np.where(dentro, np.maximum(oc, AO_DENTRO), oc)
    me.attributes.remove(me.attributes["_dentro"])
    oc, oc_hecho = _dilatar(oc[:, :, None], oc_hecho | dentro, isla)      # el borde de isla que el horneado no pisó
    oc, oc_hecho = _dilatar(oc, oc_hecho, todo, MARGEN - 1)
    oc = _rellenar(oc, oc_hecho)[:, :, 0]
    _guardar_img(os.path.join(ORIGEN, "depura_solapes.png"), np.dstack([(cuenta > 1), isla * 0.4, isla * 0.4]).astype(np.float32))
    _guardar_img(os.path.join(ORIGEN, "depura_oclusion.png"), np.repeat(np.clip(oc, 0, 1)[:, :, None], 3, axis=2))
    _guardar_img(os.path.join(ORIGEN, "depura_color_sin_oclusion.png"), _srgb(color))
    factor = minimo + (1.0 - minimo) * np.clip(oc, 0, 1)             # como el material de la alta
    color = color * (1.0 - FUERZA_AO * (1.0 - factor))[:, :, None]
    normal = _rellenar(buf["normal"], acierto) * 2 - 1
    normal /= np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-6)
    rutas = {"color": os.path.join(JUEGO, "loberno_color.png"), "normal": os.path.join(JUEGO, "loberno_normal.png")}
    for im in list(bpy.data.images):
        if im.name in (os.path.basename(rutas["color"]), os.path.basename(rutas["normal"])):
            bpy.data.images.remove(im)
    _guardar_img(rutas["color"], _srgb(color))
    _guardar_img(rutas["normal"], (normal * 0.5 + 0.5).astype(np.float32))
    m_lob = material_juego("Loberno", rutas, rugosidad.get("Loberno", 0.82))
    m_ojo = material_juego("Ojos", rutas, rugosidad.get("Ojos", 0.2), emision=0.15)
    me.materials.clear()
    me.materials.append(m_lob)
    me.materials.append(m_ojo)
    me.polygons.foreach_set("material_index", es_ojo.astype(np.int32))
    for m in marca:
        bpy.data.materials.remove(m)
    me.shade_smooth()
    # grupos de vértices por zona (lo mismo que el atributo, para verlo y pesarlo en Blender)
    zona = _leer(me, "zona", "INT")
    for i, n in enumerate(ZONAS):
        g = lob.vertex_groups.new(name="zona_" + n)
        g.add(np.nonzero(zona == i)[0].tolist(), 1.0, "REPLACE")
    mand = _leer(me, "mandibula", "FLOAT")
    g = lob.vertex_groups.new(name="mandibula")
    for i in np.nonzero(mand > 1e-4)[0].tolist():
        g.add([i], float(mand[i]), "REPLACE")
    lob["zonas"] = ",".join(ZONAS)
    lob["eje_mandibula"] = eje_mandibula().tolist()
    lob["capas"] = ",".join(CAPAS)
    tiempos["texturas"] = time.time() - t0
    # --- comprobaciones y cifras
    co = _co(lob).astype(np.float64)
    tri = np.empty(len(me.polygons) * 3, np.int32)
    me.polygons.foreach_get("vertices", tri)
    tri = tri.reshape(-1, 3)
    area = np.linalg.norm(np.cross(co[tri[:, 1]] - co[tri[:, 0]], co[tri[:, 2]] - co[tri[:, 0]]), axis=1) * 0.5
    capa = _leer(me, "capa", "INT")
    cifras = {"triangulos": int(len(tri)), "vertices": int(len(co)), "mechones": int(n_mech), "hebras": len(hebras),
              "triangulos_alta": int(tris_alta), "degenerados": int((area < 1e-9).sum()),
              "caja": [np.round(co.min(0), 3).tolist(), np.round(co.max(0), 3).tolist()],
              "por_zona": {n: int((zona[tri[:, 0]] == i).sum()) for i, n in enumerate(ZONAS)},
              "por_capa": {n: int((capa[tri[:, 0]] == i).sum()) for i, n in enumerate(CAPAS)},
              "texels_solapados": solapes, "texels_sin_acierto": fallos, "atlas": LADO,
              "ocupacion_atlas": round(float(isla.mean()), 3), "fuentes": {p: f for p, (_, f) in copias.items()},
              "zonas": ZONAS, "capas": CAPAS, "fuerza_ao": FUERZA_AO, "ahorro_mechones": nivel,
              "mandibula": {"vertices_a_1": int((mand > 0.99).sum()), "vertices_intermedios": int(((mand > 0.01) & (mand <= 0.99)).sum()),
                            "eje": eje_mandibula().tolist()}}
    print("BAJA: %d triángulos, %d vértices; degenerados %d; caja %s" % (len(tri), len(co), cifras["degenerados"],
                                                                         cifras["caja"]), flush=True)
    print("BAJA por capa: " + ", ".join("%s %d" % kv for kv in cifras["por_capa"].items()), flush=True)
    print("BAJA por zona: " + ", ".join("%s %d" % kv for kv in cifras["por_zona"].items()), flush=True)
    # --- guardar
    t0 = time.time()
    for o in list(bpy.data.objects):
        if o is not lob:
            bpy.data.objects.remove(o)
    for c in list(bpy.data.collections):
        bpy.data.collections.remove(c)
    if lob.name not in bpy.context.scene.collection.objects:
        bpy.context.scene.collection.objects.link(lob)
    for _ in range(3):
        bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)
    m_lob.name, m_ojo.name = "Loberno", "Ojos"      # ya no quedan los materiales de la alta con ese nombre
    bpy.context.scene.render.engine = "BLENDER_EEVEE"
    ruta_blend = os.path.join(JUEGO, "loberno_bajo.blend")
    bpy.ops.wm.save_as_mainfile(filepath=ruta_blend, copy=True, compress=True)
    ruta_glb = os.path.join(JUEGO, "loberno_estatico.glb")
    bpy.ops.object.select_all(action="DESELECT")
    lob.select_set(True)
    bpy.context.view_layer.objects.active = lob
    bpy.ops.export_scene.gltf(filepath=ruta_glb, export_format="GLB", use_selection=True, export_yup=True,
                              export_image_format="AUTO", export_tangents=True, export_normals=True,
                              export_materials="EXPORT", export_animations=False, export_apply=False,
                              export_skins=False)
    tiempos["guardar"] = time.time() - t0
    tiempos["total"] = time.time() - t_total
    cifras["tiempos"] = {k: round(v, 1) for k, v in tiempos.items()}
    cifras["glb_kb"] = int(os.path.getsize(ruta_glb) / 1024)
    with open(os.path.join(JUEGO, "loberno_bajo.json"), "w", encoding="utf-8") as f:
        json.dump(cifras, f, indent=1, ensure_ascii=False)
    print("GUARDADO %s y %s (%d KB)" % (ruta_blend, ruta_glb, cifras["glb_kb"]), flush=True)
    print("TIEMPOS " + ", ".join("%s %.0f s" % kv for kv in tiempos.items()), flush=True)
    revisar_glb(ruta_glb)
    return copias



def revisar_glb(ruta):
    """Reimporta el GLB en una escena nueva y cuenta lo que ha llegado."""
    T.nueva()
    bpy.ops.import_scene.gltf(filepath=ruta)
    mallas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    V = np.vstack([T._verts(o)[0] for o in mallas])
    print("GLB reimportado: %d malla(s), %d tris, materiales %s, texturas %s; caja %s - %s" % (
        len(mallas), sum(_tris(o) for o in mallas), sorted({s.material.name for o in mallas for s in o.material_slots if s.material}),
        ["%s %dx%d" % (i.name, i.size[0], i.size[1]) for i in bpy.data.images if i.size[0]],
        np.round(V.min(0), 3).tolist(), np.round(V.max(0), 3).tolist()), flush=True)



# ------------------------------------------------------------------ comparación
CERCA = {   # vistas ortográficas de cerca: (objetivo, azimut, elevación, ancho visible, píxeles)
    "cerca_melena": ((0.0, -1.7, 2.1), 70, 8, 2.6, (1100, 1000)),
    "cerca_cola": ((0.0, 2.9, 1.0), 110, 12, 2.9, (1100, 1000)),
    "cerca_zarpas": ((0.0, -1.35, 0.45), 60, 12, 1.5, (1100, 900)),
    "cerca_cara": ((0.0, -2.55, 2.35), 25, 5, 1.2, (1100, 1000)),
    "cerca_lomo": ((0.0, 0.2, 1.9), 90, 35, 3.0, (1300, 900)),
}



def comparar(copias=None, vistas=None):
    """Capturas alta | baja con las cámaras y luces del taller: horneado_<vista>.png."""
    copias = copias or {p: (os.path.join(ORIGEN, p + ".blend"), "") for p in PARTES if os.path.exists(os.path.join(ORIGEN, p + ".blend"))}
    altas = [o for o, _ in cargar_altas(copias)]
    with bpy.data.libraries.load(os.path.join(JUEGO, "loberno_bajo.blend"), link=False) as (de, a):
        a.objects = [n for n in de.objects if n == "Loberno"]
    baja = a.objects[0]
    baja.name = "_Loberno"           # el taller no retoca los objetos que empiezan por «_»
    bpy.context.scene.collection.objects.link(baja)
    arcilla = bpy.data.materials.new("_arcilla")
    arcilla.use_nodes = True
    next(n for n in arcilla.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.55, 0.55, 0.55, 1)
    mats = [s.material for s in baja.material_slots]
    def par(fn, salida, con_arcilla=False):
        imgs = []
        for cual in ("alta", "baja") + (("arcilla",) if con_arcilla else ()):
            for o in altas:
                o.hide_render = cual != "alta"
            baja.hide_render = cual == "alta"
            for i, m in enumerate(mats):
                baja.material_slots[i].material = arcilla if cual == "arcilla" else m
            imgs.append(fn())
            imgs.append(np.full((imgs[-1].shape[0], 8, 3), 0.25, np.float32))
        for i, m in enumerate(mats):
            baja.material_slots[i].material = m
        ruta = T._ruta(salida)
        T.guardar(ruta, np.concatenate(imgs[:-1], axis=1).astype(np.float32))
        print("COMPARA ->", ruta, flush=True)
    def boca():
        """La boca de la BAJA girada grados × «mandibula» (arriba la alta, abajo la baja): 0, 15 y 30 grados."""
        tomas = {"perfil": (90, 0), "34": (35, 4), "abajo": (25, -30)}
        filas = {k: {"alta": [], "baja": []} for k in tomas}
        rep_a, rep_b = {}, None
        for g in BOCA_GRADOS:
            for o in altas:
                if "mandibula" in o.data.attributes:
                    rep_a[o.name] = abrir_boca(o, g, rep_a.get(o.name))
            rep_b = abrir_boca(baja, g, rep_b)
            for cual in ("alta", "baja"):
                for o in altas:
                    o.hide_render = cual != "alta"
                baja.hide_render = cual == "alta"
                for k, (az, el) in tomas.items():
                    filas[k][cual].append(np.array(T.render_libre((0.0, -2.72, 2.03), az, el, 0.80, 620, 620))[:, :, :3])
        for o in altas:
            if o.name in rep_a:
                abrir_boca(o, 0, rep_a[o.name])
        abrir_boca(baja, 0, rep_b)
        for k, f in filas.items():
            ruta = T._ruta("horneado_boca_" + k)
            T.guardar(ruta, np.concatenate([np.concatenate(f["alta"], axis=1), np.concatenate(f["baja"], axis=1)], axis=0).astype(np.float32))
            print("COMPARA ->", ruta, flush=True)
        # la junta con la boca cerrada, de cerca
        par(lambda: T.render_libre((0.03, -2.80, 2.00), 25, -30, 0.30, 1100, 800), "horneado_boca_junta")
        par(lambda: T.render_libre((0.07, -2.64, 2.03), 90, 0, 0.22, 1100, 700), "horneado_boca_junta_lado")
    for v in (vistas or VISTAS + list(CERCA) + ["arcilla", "boca"]):
        with T.cronometro("captura " + v):
            if v == "boca":
                boca()
            elif v in VISTAS:
                esc = 2 if v in ("frente", "tres_cuartos_delante") else 3
                par(lambda: T._sobre_crema(T.render_vista(v, esc)), "horneado_" + v)
            elif v in CERCA:
                obj, az, el, an, (w, h) = CERCA[v]
                par(lambda: T.render_libre(obj, az, el, an, w, h), "horneado_" + v)
            elif v == "arcilla":
                par(lambda: T.render_libre((0, 0.5, 1.5), 90, 0, 7.6, 1500, 700), "horneado_arcilla_lado", True)
                par(lambda: T.render_libre((0, 0.5, 1.5), 40, 14, 7.6, 1500, 800), "horneado_arcilla_34", True)



if __name__ == "__main__":
    solo_vistas = [a for a in ARGS if a in VISTAS or a in CERCA or a in ("arcilla", "boca")]
    if "comparar" in ARGS:
        comparar(vistas=solo_vistas or None)
    else:
        c = hornear()
        if "sincomparar" not in ARGS:
            comparar(c, solo_vistas or None)
