# -*- coding: utf-8 -*-
"""Esqueleto del loberno nuevo: huesos «Wolf» (51) recolocados, 17 clips readaptados, pesos propios y GLB.

    powershell -ExecutionPolicy Bypass -File herramientas\\blender\\loberno\\lanzar.ps1 herramientas\\blender\\loberno\\rig.py -Argumentos "<acciones>"

Acciones (se pueden juntar):
  prov            malla PROVISIONAL (~80 mil tri) desde montado.blend -> juego/tmp/prov.blend
  rig             esqueleto + clips + pesos -> juego/loberno.glb y juego/tmp/rigado.blend
  medir           tabla de medidas de los 17 clips sobre rigado.blend
  laminas[:A,B]   láminas por clip -> capturas/rig_<clip>.png
  glb             reimporta el GLB y comprueba huesos, clips y duraciones

Entrada de `rig`: juego/loberno_bajo.blend si existe; si no (o con `prov` en los argumentos), la provisional.

Lo que espera de la malla: materiales «Loberno» y «Ojos»; atributos por vértice de hornear.py
  zona (INT, índice de hornear.ZONAS), raiz (VECTOR: raíz del mechón; la propia posición en la piel),
  mechon_t (FLOAT: 0 en la raíz, 1 en la punta). La provisional trae solo «parte» (0 cuerpo, 1 cabeza, 2 cola).

Idea: ningún hueso cambia de orientación en reposo (misma dirección y roll), solo de sitio y de largo; así las
curvas de rotación significan lo mismo. Las traslaciones se escalan por la razón de largos de pata (K) y después
las patas se corrigen con IK para que las zarpas sigan el recorrido original escalado, y la cola se levanta lo
justo para no hundirse ni meterse en las patas traseras.
"""
import os
import sys
import math
import numpy as np
import bpy
from mathutils import Vector, Matrix, Quaternion

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import taller as T  # noqa: E402

RAIZ = T.RAIZ
JUEGO = os.path.join(T.SALIDA, "juego")
TMP = os.path.join(JUEGO, "tmp")
MONTADO = os.path.join(T.SALIDA, "montado.blend")
FINAL = os.path.join(JUEGO, "loberno_bajo.blend")
PROV = os.path.join(TMP, "prov.blend")
RIGADO = os.path.join(TMP, "rigado.blend")
GLB = os.path.join(JUEGO, "loberno.glb")
DONANTE = os.path.join(RAIZ, "arte", "modelos", "emberheart.glb")
TRIS_PROV = 80000
PARTES = ("cuerpo", "cabeza", "cola")
NO_DEFORMAN = ("Body", "PoleTarget", "IK", "FF")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

# Cola levantada de más (grados en Tail1, Tail2..Tail4) en los clips de carrera: corriendo va tendida, no colgando.
LEVANTE_COLA = {"Gallop": (15, 10, 8, 5), "Gallop_Jump": (15, 10, 8, 5), "Run_Alt": (13, 9, 7, 4),
                "Jump_ToIdle": (15, 10, 8, 5), "Attack": (8, 6, 5, 3)}
# Clips retargeteados en octubre (DIARIO 61) que en el original ya traen zarpas en el aire o hundidas: aquí se plantan.
# "todas": las cuatro zarpas en el suelo siempre; "ciclo": cada una toca el suelo en su punto más bajo del ciclo.
PLANTAR = {"Idle_Alt": "todas", "Sit": "todas", "Creep": "ciclo", "Walk_Alt": "ciclo", "Gallop": "ciclo"}
PLIEGUE_DEL = 0.64              # la pata delantera no se pliega más que esto (fracción de su largo): el hombro se abollaba
ATRAS_DEL = 15                  # grados hacia atrás a partir de los cuales se frena la pata delantera
S_REPOSO = (-34, -52, -50, -40, -22, 0, 22, 34)      # cola en S: base caída, punta levantada
S_PASO = (-26, -42, -42, -32, -16, 4, 24, 36)
S_CARRERA = (-8, -22, -24, -14, 4, 20, 31, 36)
BAJAR = {"Walk_Alt": 0.16}       # el cuerpo de estos clips, más bajo: si no, las delanteras no llegan al suelo


def a(nombre, der=False):
    return Vector([float(v) for v in T.artic(nombre, der)])


# ------------------------------------------------------------------ malla provisional
def hacer_prov():
    bpy.ops.wm.open_mainfile(filepath=MONTADO)
    escena = bpy.context.scene
    bpy.context.view_layer.update()
    objetos = []
    for i, parte in enumerate(PARTES):
        col = next((c for c in escena.collection.children if c.name == parte), None)
        for o in list(col.all_objects) if col else []:
            if o.type == "MESH":
                objetos.append((i, o))
    total = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for _, o in objetos)
    razon = TRIS_PROV / total
    mats = {}
    for nombre in ("Loberno", "Ojos"):
        m = bpy.data.materials.new(nombre)
        m.use_nodes = True
        nodos = m.node_tree.nodes
        col = nodos.new("ShaderNodeAttribute")
        col.attribute_name = "Col"
        m.node_tree.links.new(col.outputs["Color"], nodos["Principled BSDF"].inputs["Base Color"])
        nodos["Principled BSDF"].inputs["Roughness"].default_value = 0.85
        mats[nombre] = m
    hechos = []
    for i, o in objetos:
        ojos = "ojos" in o.name.lower()
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        mod = o.modifiers.new("dec", "DECIMATE")
        mod.ratio = max(razon, min(1.0, 3000 / max(1, len(o.data.polygons) * 2))) if ojos else razon
        bpy.ops.object.modifier_apply(modifier=mod.name)
        o.data.transform(o.matrix_world)
        o.matrix_world = Matrix()
        for at in [x.name for x in o.data.attributes if x.name in ("relieve", "mechon", "pelo", "mechon_i")]:
            o.data.attributes.remove(o.data.attributes[at])
        at = o.data.attributes.new("parte", "INT", "POINT")
        at.data.foreach_set("value", np.full(len(o.data.vertices), i, np.int32))
        o.data.materials.clear()
        o.data.materials.append(mats["Ojos" if ojos else "Loberno"])
        hechos.append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in hechos:
        o.select_set(True)
    bpy.context.view_layer.objects.active = hechos[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = ob.data.name = "Wolf"
    for o in list(bpy.data.objects):
        if o != ob:
            bpy.data.objects.remove(o, do_unlink=True)
    ob.parent = None
    os.makedirs(TMP, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=PROV, compress=True)
    print("PROV ->", PROV, sum(len(p.vertices) - 2 for p in ob.data.polygons), "tri", len(ob.data.vertices), "v")


# ------------------------------------------------------------------ utilidades
def coords(me):
    v = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", v)
    return v.reshape(-1, 3).astype(np.float64)


def aristas(me):
    e = np.empty(len(me.edges) * 2, np.int32)
    me.edges.foreach_get("vertices", e)
    return e.reshape(-1, 2)


def curvas(acc):
    for capa in acc.layers:
        for tira in capa.strips:
            for bolsa in tira.channelbags:
                return bolsa
    return None


class Esqueleto:
    """FK en numpy de los huesos en el espacio del armature (que está en identidad)."""

    def __init__(self, arm):
        self.nombres = []
        pendientes = list(arm.data.bones)
        while pendientes:
            for b in list(pendientes):
                if b.parent is None or b.parent.name in self.nombres:
                    self.nombres.append(b.name)
                    pendientes.remove(b)
        if MANDIBULA in self.nombres:        # al final: los 51 de «Wolf» conservan su índice
            self.nombres.remove(MANDIBULA)
            self.nombres.append(MANDIBULA)
        self.i = {n: k for k, n in enumerate(self.nombres)}
        bs = [arm.data.bones[n] for n in self.nombres]
        self.padre = [self.i[b.parent.name] if b.parent else -1 for b in bs]
        self.R = np.array([np.array(b.matrix_local) for b in bs])
        self.Ri = np.linalg.inv(self.R)
        self.rel = np.array([self.R[k] if p < 0 else self.Ri[p] @ self.R[k] for k, p in enumerate(self.padre)])
        self.hijos = [[] for _ in bs]
        for k, p in enumerate(self.padre):
            if p >= 0:
                self.hijos[p].append(k)

    def pose(self, base):
        P = np.empty((len(self.nombres), 4, 4))
        for k, p in enumerate(self.padre):
            m = self.rel[k] @ base[k]
            P[k] = m if p < 0 else P[p] @ m
        return P

    def rotar(self, P, base, k, q, pivote):
        """Giro `q` (mathutils, espacio armature) del hueso k alrededor de `pivote`: cambia su base y rehace sus hijos."""
        M = np.eye(4)
        M[:3, :3] = np.array(q.to_matrix())
        M[:3, 3] = pivote - M[:3, :3] @ pivote
        P[k] = M @ P[k]
        p = self.padre[k]
        marco = self.rel[k] if p < 0 else P[p] @ self.rel[k]
        base[k] = np.linalg.inv(marco) @ P[k]
        pila = list(self.hijos[k])
        while pila:
            h = pila.pop()
            P[h] = P[self.padre[h]] @ self.rel[h] @ base[h]
            pila += self.hijos[h]


def leer_clip(acc, esq):
    """Tiempos de clave y base local (loc + cuaternión) de cada hueso en cada uno."""
    bolsa = curvas(acc)
    fc = {}
    for c in bolsa.fcurves:
        if c.data_path.startswith("pose.bones"):
            fc[(c.data_path.split('"')[1], c.data_path.rsplit(".", 1)[1], c.array_index)] = c
    tiempos = sorted({round(k.co.x, 4) for c in fc.values() for k in c.keyframe_points})
    n = len(esq.nombres)
    loc = np.zeros((len(tiempos), n, 3))
    rot = np.zeros((len(tiempos), n, 4))
    rot[:, :, 0] = 1
    for k, nom in enumerate(esq.nombres):
        for i in range(3):
            c = fc.get((nom, "location", i))
            if c:
                loc[:, k, i] = [c.evaluate(t) for t in tiempos]
        for i in range(4):
            c = fc.get((nom, "rotation_quaternion", i))
            if c:
                rot[:, k, i] = [c.evaluate(t) for t in tiempos]
    claves = {(n_, p) for n_, p, _ in fc}
    return tiempos, loc, rot, claves


def matriz_base(loc, q):
    return np.array(Matrix.LocRotScale(Vector(loc), Quaternion(q).normalized(), None))


def bases(loc, rot):
    return np.array([matriz_base(l, q) for l, q in zip(loc, rot)])


def aplicar(S, V, idx, w):
    """Piel lineal: S (n_huesos,4,4), idx y w (n,4)."""
    Vh = np.concatenate([V, np.ones((len(V), 1))], axis=1)
    sal = np.zeros((len(V), 3))
    for j in range(idx.shape[1]):
        m = S[idx[:, j]]
        sal += w[:, j:j + 1] * np.einsum("nij,nj->ni", m[:, :3, :], Vh)
    return sal


def mover(S, V):
    return V @ S[:3, :3].T + S[:3, 3]


def pesos_de(ob, esq, n=4):
    idx = np.zeros((len(ob.data.vertices), n), np.int32)
    w = np.zeros((len(ob.data.vertices), n))
    grupo = [esq.i.get(g.name, 0) for g in ob.vertex_groups]
    for v in ob.data.vertices:
        gs = sorted(((g.weight, grupo[g.group]) for g in v.groups), reverse=True)[:n]
        for j, (peso, h) in enumerate(gs):
            idx[v.index, j], w[v.index, j] = h, peso
    w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    return idx, w


# ------------------------------------------------------------------ anatomía nueva
def lerp(p, q, t):
    return p + (q - p) * t


def anatomia(vieja):
    """vieja: nombre -> (cabeza, cola) en reposo. Devuelve cabezas y largos nuevos, segmentos para los pesos y K."""
    V = {n: h for n, (h, t) in vieja.items()}
    k_del = a("hombro").z / V["FrontUpperLeg.L"].z
    k_tra = a("cadera").z / V["BackLeg.L"].z
    K = (k_del + k_tra) / 2
    N = {}
    N["Body"] = Vector((0, V["Body"].y, V["Body"].z * K))
    N["Back"] = a("espina_grupa")
    N["Torso"] = a("espina_media")
    N["Torso3"] = a("espina_pecho")
    t = (V["Torso"].y - V["Torso2"].y) / (V["Torso"].y - V["Torso3"].y)
    N["Torso2"] = lerp(N["Torso"], N["Torso3"], t)
    N["Neck1"] = a("base_cuello")
    N["Head"] = a("base_craneo")
    largos = [(V[q] - V[p]).length for p, q in (("Neck1", "Neck2"), ("Neck2", "Neck3"), ("Neck3", "Head"))]
    N["Neck2"] = lerp(N["Neck1"], N["Head"], largos[0] / sum(largos))
    N["Neck3"] = lerp(N["Neck1"], N["Head"], (largos[0] + largos[1]) / sum(largos))
    orejas = {}
    cola = [a("cola_%d" % i) for i in range(5)]
    tramos = [(q - p).length for p, q in zip(cola, cola[1:])]
    total = sum(tramos)

    def en_cola(s):
        s *= total
        for j, l in enumerate(tramos):
            if s <= l or j == len(tramos) - 1:
                return lerp(cola[j], cola[j + 1], s / l)
            s -= l

    for i in range(8):
        N["Tail%d" % (i + 1)] = en_cola(i / 8)
    punta_cola = cola[-1]
    for lado, sx, der in (("L", 1, False), ("R", -1, True)):
        base, punta = a("oreja_base", der), a("oreja_punta", der)
        orejas[lado] = (base, punta)
        cad = [vieja["Ear%d.%s" % (i, lado)][0] for i in range(1, 5)] + [vieja["Ear4." + lado][1]]
        acum = [0]
        for p, q in zip(cad, cad[1:]):
            acum.append(acum[-1] + (q - p).length)
        for i in range(4):
            N["Ear%d.%s" % (i + 1, lado)] = lerp(base, punta, acum[i] / acum[-1])
        hombro, cadera = a("hombro", der), a("cadera", der)
        N["FrontUpperLeg." + lado] = hombro
        N["FrontShoulder." + lado] = hombro + (V["FrontShoulder." + lado] - V["FrontUpperLeg." + lado]) * K
        N["FrontLowerLeg." + lado] = a("codo", der)
        N["BackLeg." + lado] = cadera
        N["BackShoulder." + lado] = cadera + (V["BackShoulder." + lado] - V["BackLeg." + lado]) * K
        N["BackUpperLeg." + lado] = a("rodilla", der)
        N["BackLowerLeg." + lado] = a("corvejon", der)
        for ik, ff, zarpa in (("IKFrontLeg.", "FF.", "zarpa_del"), ("IKBackLeg.", "FFB.", "zarpa_tra")):
            z = a(zarpa, der)
            N[ik + lado] = Vector((z.x, z.y, V[ik + lado].z * K))
            N[ff + lado] = N[ik + lado] + (V[ff + lado] - V[ik + lado]) * K
        for n in ("PoleTarget.", "PoleTargetBack."):
            N[n + lado] = V[n + lado] * K

    # segmentos anatómicos (para pesos y colisiones): no coinciden con la orientación del hueso, que no cambia
    seg = {}
    cadena = ["Back", "Torso", "Torso2", "Torso3", "Neck1", "Neck2", "Neck3", "Head"]
    seg["Back"] = (a("cola_0"), N["Back"])
    seg["Back2"] = (N["Back"], N["Torso"])
    for p, q in zip(cadena[1:], cadena[2:]):
        seg[p] = (N[p], N[q])
    seg["Head"] = (N["Head"], a("hocico"))
    for i in range(1, 9):
        seg["Tail%d" % i] = (N["Tail%d" % i], N["Tail%d" % (i + 1)] if i < 8 else punta_cola)
    for lado, der in (("L", False), ("R", True)):
        base, punta = orejas[lado]
        for i in range(1, 5):
            seg["Ear%d.%s" % (i, lado)] = (N["Ear%d.%s" % (i, lado)],
                                          N["Ear%d.%s" % (i + 1, lado)] if i < 4 else punta)
        for p, q in (("FrontShoulder.", "FrontUpperLeg."), ("FrontUpperLeg.", "FrontLowerLeg."),
                     ("BackShoulder.", "BackLeg."), ("BackLeg.", "BackUpperLeg."),
                     ("BackUpperLeg.", "BackLowerLeg.")):
            seg[p + lado] = (N[p + lado], N[q + lado])
        seg["FrontLowerLeg." + lado] = (N["FrontLowerLeg." + lado], a("zarpa_del", der))
        seg["BackLowerLeg." + lado] = (N["BackLowerLeg." + lado], a("zarpa_tra", der))

    largo = {}
    for n, (h, t_) in vieja.items():
        if n.startswith("Tail"):
            f = total / 1.607
        elif n == "Head":
            f = 1.45
        elif n.startswith("Ear"):
            f = 1.5
        else:
            f = K
        largo[n] = (t_ - h).length * f
    return N, largo, seg, orejas, K


# ------------------------------------------------------------------ pesos
def dist_seg(P, p, q):
    ab = np.array(q - p)
    ap = P - np.array(p)
    t = np.clip(ap @ ab / max(ab @ ab, 1e-9), 0, 1)
    return np.linalg.norm(ap - t[:, None] * ab, axis=1), t


def suave(x, a, b):
    """0 en `a`, 1 en `b`, con entrada y salida suaves (a puede ser mayor que b)."""
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


MANDIBULA = "Jaw"               # el hueso 52, hijo de Head; no existe en el esqueleto «Wolf» de origen


def apertura(clip, u):
    """Grados que abre la mandíbula en cada clip (u = 0..1). Lo que no sale aquí, boca cerrada."""
    if clip == "Attack":        # abre al recogerse, aguanta en la estocada, cierra de golpe (2-3 fotogramas) y rebota
        abierta = float(suave(u, 0.10, 0.27) * (1 - suave(u, 0.425, 0.485)))
        return 30.0 * abierta + 6.0 * campana(u, 0.50, 0.555, 0.63)
    if clip == "Death":
        return 11.0 * float(suave(u, 0.2, 0.6))
    if clip.startswith("Idle_HitReact"):
        return 13.0 * campana(u, 0.04, 0.2, 0.55)
    return 0.0


def poner_mandibula(arm, mallas_ob):
    """Crea «Jaw» con la cabeza en el eje de giro y la cola en el mentón (del objeto horneado y del contrato)."""
    eje = mallas_ob.get("eje_mandibula")
    import json
    with open(os.path.join(T.SALIDA, "contrato.json"), encoding="utf-8") as f:
        art = json.load(f)["articulaciones"]
    eje = Vector([float(v) for v in (eje if eje is not None else art["mandibula"]["blender"])])
    menton = Vector([float(v) for v in art["menton"]["blender"]])
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones.new(MANDIBULA)
    eb.head, eb.tail = eje, menton
    eb.parent = arm.data.edit_bones["Head"]
    eb.use_connect = False
    eb.align_roll(Vector((1.0, 0, 0)).cross((menton - eje).normalized()))   # así su X local es la X del mundo
    bpy.ops.object.mode_set(mode="OBJECT")
    arm.data.bones[MANDIBULA].use_deform = True
    print("MANDIBULA eje", [round(v, 3) for v in eje], "menton", [round(v, 3) for v in menton])


def campana(u, a, c, b):
    """0 antes de `a`, 1 en `c`, 0 desde `b`, con entradas suaves."""
    return float(suave(u, a, c) * (1 - suave(u, c, b)))


def mordisco(esq, P, base, u):
    """No hay mandíbula ni boca abierta: el golpe se lee con la cabeza. Se recoge, levanta el hocico y lo cierra
    de golpe hacia delante y abajo. Devuelve cuánto avanza y baja el cuerpo."""
    recoge, alza, cierra = campana(u, 0.02, 0.16, 0.30), campana(u, 0.14, 0.33, 0.49), campana(u, 0.40, 0.50, 0.76)
    for hueso, ang in (("Neck1", -9 * recoge - 5 * alza + 13 * cierra), ("Head", -8 * recoge - 30 * alza + 24 * cierra)):
        k = esq.i[hueso]
        esq.rotar(P, base, k, Quaternion((1, 0, 0), math.radians(ang)), P[k][:3, 3].copy())   # + = hocico abajo


def avance_mordisco(u):
    """(adelante, abajo) del cuerpo durante el mordisco."""
    recoge, cierra = campana(u, 0.02, 0.16, 0.32), campana(u, 0.28, 0.47, 0.76)
    return 0.34 * cierra - 0.10 * recoge, 0.13 * cierra


def tienda(x, centros):
    """Reparto lineal entre centros crecientes: (n, len(centros)), cada fila suma 1."""
    c = np.asarray(centros, np.float64)
    x = np.clip(x, c[0], c[-1])
    k = np.clip(np.searchsorted(c, x, side="right") - 1, 0, len(c) - 2)
    f = (x - c[k]) / (c[k + 1] - c[k])
    W = np.zeros((len(x), len(c)))
    W[np.arange(len(x)), k] = 1 - f
    W[np.arange(len(x)), k + 1] = f
    return W


def pesos_en(P, parte, zona, esq, seg, orejas):
    """Pesos (n, n_huesos) en los puntos P. Campo continuo sobre la posición: la piel no necesita suavizado y un
    mechón recibe exactamente lo que la piel tiene en su raíz."""
    n = len(P)
    W = np.zeros((n, len(esq.nombres)))
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    h = esq.i

    # ---- tronco, cuello y cabeza: reparto a lo largo del animal
    columna = ["Head", "Neck3", "Neck2", "Neck1", "Torso3", "Torso2", "Torso", "Back"]
    centros = [-2.10, -1.88, -1.70, -1.46, -1.05, -0.50, 0.12, 0.80]
    C = tienda(y, centros)
    for k, nom in enumerate(columna):
        W[:, h[nom]] = C[:, k]

    # ---- patas: cuánto de cada punto es pata (ventana alrededor del eje) y, dentro, qué hueso según la altura
    bajo = z < 0.9
    for lado, sx in (("L", 1), ("R", -1)):
        for tren in ("del", "tra"):
            if tren == "del":
                eje_y = np.interp(z, [0.13, 0.42, 1.22, 1.77, 2.3], [-1.33, -1.17, -0.99, -1.20, -1.10])
                alto = suave(z, 2.05, 1.15)
                ancho = 1 - suave(np.abs(y - eje_y), 0.20, 0.95 - 0.30 * suave(z, 1.2, 1.9))
            else:
                eje_y = np.interp(z, [0.13, 0.86, 1.40, 2.05, 2.4], [1.13, 1.40, 0.85, 1.05, 1.05])
                alto = suave(z, 2.30, 1.30)
                ancho = 1 - suave(np.abs(y - eje_y), 0.28, 0.95)
            L = alto * ancho * suave(x * sx, 0.06, 0.40)
            zarpa = bajo & (x * sx > 0) & ((y < 0) == (tren == "del"))
            L = np.where(zarpa, 1.0, L)
            L = L * np.where(parte == 1, 0.6, 1.0) * (parte != 2)
            if tren == "del":
                hombro = suave(z, 1.55, 2.15)
                baja = 1 - suave(z, 1.05, 1.45)
                partes = (("FrontShoulder.", hombro), ("FrontLowerLeg.", baja), ("FrontUpperLeg.", 1 - hombro - baja))
            else:
                hombro = suave(z, 1.90, 2.35)
                muslo = suave(z, 1.20, 1.65)
                baja = 1 - suave(z, 0.72, 1.02)
                partes = (("BackShoulder.", hombro), ("BackLeg.", muslo - hombro), ("BackUpperLeg.", 1 - muslo - baja),
                          ("BackLowerLeg.", baja))
            W *= (1 - L)[:, None]
            for nom, f in partes:
                W[:, h[nom + lado]] += L * np.clip(f, 0, 1)

    # ---- la grupa que rodea el nacimiento de la cola la acompaña un poco
    c0 = np.array(seg["Tail1"][0])
    g = 0.18 * (1 - suave(np.linalg.norm(P - c0, axis=1), 0.2, 0.75)) * (parte == 0)
    W *= (1 - g)[:, None]
    W[:, h["Tail1"]] += g

    # ---- orejas: de la cabeza a su cadena, por la altura sobre el eje de la oreja
    if zona is not None:
        for nz, lado in ((1, "L"), (2, "R")):
            sel = zona == nz
            if not sel.any():
                continue
            base, punta = (np.array(v) for v in orejas[lado])
            eje = punta - base
            u = (P[sel] - base) @ eje / (eje @ eje)
            e = suave(u, 0.02, 0.35)
            T_ = tienda(u, [0.2, 0.45, 0.65, 0.85])
            M = np.zeros((sel.sum(), len(esq.nombres)))
            M[:, h["Head"]] = 1 - e
            for k in range(4):
                M[:, h["Ear%d.%s" % (k + 1, lado)]] += e * T_[:, k]
            W[sel] = M

    # ---- cola: por la longitud de la curva; el arranque pasa poco a poco de la grupa a Tail1
    sel = parte == 2
    if sel.any():
        Q = P[sel]
        dist = np.stack([dist_seg(Q, *seg["Tail%d" % i])[0] for i in range(1, 9)], 1)
        ts = np.stack([dist_seg(Q, *seg["Tail%d" % i])[1] for i in range(1, 9)], 1)
        k = dist.argmin(1)
        sv = k + ts[np.arange(len(Q)), k]                       # 0..8
        a_, b_ = (np.array(v) for v in seg["Tail1"])
        delante = (Q - a_) @ (b_ - a_) / ((b_ - a_) @ (b_ - a_))
        sv = np.where((k == 0) & (delante < 0), delante, sv)    # lo metido en la grupa: negativo
        T_ = tienda(sv, [i + 0.5 for i in range(8)])
        atras = 1 - suave(sv, -0.3, 1.7)
        M = np.zeros((len(Q), len(esq.nombres)))
        for i in range(8):
            M[:, h["Tail%d" % (i + 1)]] = T_[:, i] * (1 - atras)
        M[:, h["Back"]] += atras
        W[sel] = M
    return W


def adaptar_horneada(me):
    """La malla de hornear.py trae zona/raiz/mechon_t: de ahí salen «parte» y «pelo»."""
    if "parte" in me.attributes or "zona" not in me.attributes:
        return
    n = len(me.vertices)
    zona = np.zeros(n, np.int32)
    me.attributes["zona"].data.foreach_get("value", zona)
    # cabeza, orejas, melena, pechera -> 1; cuerpo y patas -> 0; cola -> 2 (orden de hornear.ZONAS)
    parte = np.array([1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 2], np.int32)[zona]
    me.attributes.new("parte", "INT", "POINT").data.foreach_set("value", parte)
    t = np.zeros(n, np.float32)
    me.attributes["mechon_t"].data.foreach_get("value", t)
    me.attributes.new("pelo", "FLOAT", "POINT").data.foreach_set("value", t)


def pesar(ob, esq, seg, orejas):
    me = ob.data
    V = coords(me)
    n = len(V)
    parte = np.zeros(n, np.int32)
    me.attributes["parte"].data.foreach_get("value", parte)
    zona = None
    if "zona" in me.attributes:
        zona = np.zeros(n, np.int32)
        me.attributes["zona"].data.foreach_get("value", zona)
    ojos_mat = [i for i, m in enumerate(me.materials) if m and m.name.startswith("Ojos")]
    ojos = np.zeros(n, bool)
    for p in me.polygons:
        if p.material_index in ojos_mat:
            ojos[list(p.vertices)] = True
    P, pelo = V, None
    if "raiz" in me.attributes and "pelo" in me.attributes:
        P = np.empty(n * 3, np.float32)
        me.attributes["raiz"].data.foreach_get("vector", P)
        P = P.reshape(-1, 3).astype(np.float64)
        pelo = np.empty(n, np.float32)
        me.attributes["pelo"].data.foreach_get("value", pelo)
    else:
        print("PESOS provisionales: la malla no trae raiz/pelo")
    W = pesos_en(P, parte, zona, esq, seg, orejas)     # cada mechón, entero con lo que la piel tiene en su raíz
    if pelo is not None:                               # los largos de cola y melena: la punta se acomoda un poco
        Wv = pesos_en(V, parte, zona, esq, seg, orejas)
        largo = np.linalg.norm(V - P, axis=1)
        m = np.where(parte == 0, 0.0, 0.35 * pelo * np.clip((largo - 0.3) / 0.4, 0, 1))[:, None]
        W = W * (1 - m) + Wv * m
    cab = np.zeros(W.shape[1])
    cab[esq.i["Head"]] = 1
    W[ojos] = cab
    j = esq.i[MANDIBULA]
    mand = np.zeros(n, np.float32)
    if "mandibula" in me.attributes:
        me.attributes["mandibula"].data.foreach_get("value", mand)
    else:
        print("AVISO la malla no trae «mandibula»: la boca no se abrirá")
    mand = np.clip(mand.astype(np.float64), 0, 1)
    resto = np.argsort(-W, axis=1)[:, 3:]              # tres huesos de piel más la mandíbula: su peso queda exacto
    np.put_along_axis(W, resto, 0.0, axis=1)
    W *= ((1 - mand) / W.sum(1))[:, None]
    W[:, j] = mand
    orden = np.argsort(-W, axis=1)[:, :4]
    ws = np.take_along_axis(W, orden, 1)
    ws[(ws < 0.005) & (orden != j)] = 0
    ws /= ws.sum(1, keepdims=True)
    ob.vertex_groups.clear()
    grupos = [ob.vertex_groups.new(name=nom) for nom in esq.nombres if not nom.startswith(NO_DEFORMAN)]
    por_nombre = {g.name: g for g in grupos}
    ws = np.round(ws, 3)
    for h, nom in enumerate(esq.nombres):
        if nom not in por_nombre:
            continue
        m = (orden == h) & (ws > 0)
        filas = np.nonzero(m.any(1))[0]
        valores = (ws * m).sum(1)[filas]
        for val in np.unique(valores):
            por_nombre[nom].add([int(i) for i in filas[valores == val]], float(val), "REPLACE")


# ------------------------------------------------------------------ adaptación de los clips
def v3(x):
    return Vector((float(x[0]), float(x[1]), float(x[2])))


def giro(u, v):
    return v3(u).rotation_difference(v3(v))


def dos_huesos(esq, P, base, k1, k2, punta, objetivo, minimo=0.0):
    """IK de dos huesos (k1, k2) para llevar `punta` (pegada a k2) a `objetivo`, conservando el lado del codo."""
    A, B = P[k1][:3, 3].copy(), P[k2][:3, 3].copy()
    L1, L2 = np.linalg.norm(B - A), np.linalg.norm(punta - B)
    d = objetivo - A
    dist = np.clip(np.linalg.norm(d), max(abs(L1 - L2) + 1e-3, minimo * (L1 + L2)), (L1 + L2) * 0.999)
    d /= max(np.linalg.norm(d), 1e-9)
    u = punta - A
    u /= max(np.linalg.norm(u), 1e-9)
    codo = (B - A) - u * ((B - A) @ u)
    codo = np.array(giro(u, d) @ v3(codo))
    codo -= d * (codo @ d)
    codo /= max(np.linalg.norm(codo), 1e-9)
    cos = np.clip((L1 * L1 + dist * dist - L2 * L2) / (2 * L1 * dist), -1, 1)
    Bn = A + L1 * (cos * d + math.sqrt(1 - cos * cos) * codo)
    q1 = giro(B - A, Bn - A)
    punta = A + np.array(q1 @ v3(punta - A))
    esq.rotar(P, base, k1, q1, A)
    Bn = P[k2][:3, 3].copy()
    q2 = giro(punta - Bn, objetivo - Bn)
    esq.rotar(P, base, k2, q2, Bn)


class Pata:
    def __init__(self, esq, nombre, suela_vieja, pies_viejos, suela, pies):
        self.tra = nombre.startswith("Back")
        lado = nombre[-1]
        if self.tra:
            self.cad = [esq.i[n + lado] for n in ("BackShoulder.", "BackLeg.", "BackUpperLeg.", "BackLowerLeg.")]
        else:
            self.cad = [esq.i[n + lado] for n in ("FrontShoulder.", "FrontUpperLeg.", "FrontLowerLeg.")]
        self.ult = self.cad[-1]
        self.suela_vieja, self.pies_viejos, self.suela, self.pies = suela_vieja, pies_viejos, suela, pies

    def resolver(self, esq, P, base, objetivo):
        sh, k1, k2 = self.cad[0], self.cad[1], self.cad[2]
        punta = mover(P[self.ult] @ esq.Ri[self.ult], self.suela[None])[0]
        if np.linalg.norm(punta - objetivo) < 1e-4:
            return
        if not self.tra:
            A = P[k1][:3, 3]
            alcance = np.linalg.norm(P[k2][:3, 3] - A) + np.linalg.norm(punta - P[k2][:3, 3])
            if np.linalg.norm(objetivo - A) > alcance * 0.99:      # el hombro ayuda (hasta 20 grados)
                S = P[sh][:3, 3].copy()
                q = giro(A - S, objetivo - S)
                ang = min(q.angle, math.radians(20))
                if q.angle > 1e-4:
                    q = Quaternion(q.axis, ang * min(1.0, (np.linalg.norm(objetivo - A) - alcance * 0.99) * 4))
                    punta = S + np.array(q @ v3(punta - S))
                    esq.rotar(P, base, sh, q, S)
            dos_huesos(esq, P, base, k1, k2, punta, objetivo, PLIEGUE_DEL)
            return
        k3 = self.cad[3]
        A, B, C = (P[k][:3, 3].copy() for k in (k1, k2, k3))
        L1, L2 = np.linalg.norm(B - A), np.linalg.norm(C - B)
        v = punta - C
        lv = np.linalg.norm(v)
        H = objetivo - v
        for _ in range(8):                       # si el corvejón no llega, la caña gira hacia la cadera
            d = np.linalg.norm(H - A)
            lim = np.clip(d, abs(L1 - L2) + 0.02, (L1 + L2) * 0.985)
            if abs(lim - d) < 1e-3:
                break
            H = A + (H - A) / max(d, 1e-9) * lim
            v = objetivo - H
            v *= lv / max(np.linalg.norm(v), 1e-9)
            H = objetivo - v
        dos_huesos(esq, P, base, k1, k2, C, H)
        C = P[k3][:3, 3].copy()
        punta = mover(P[k3] @ esq.Ri[k3], self.suela[None])[0]
        esq.rotar(P, base, k3, giro(punta - C, v), C)
        C = P[k3][:3, 3].copy()
        punta = mover(P[k3] @ esq.Ri[k3], self.suela[None])[0]
        esq.rotar(P, base, k3, giro(punta - C, objetivo - C), C)

    def ajustar(self, esq, P, base, P0, Ri0, K, plantar=None, piso=0.0):
        """P0: pose del clip original en el esqueleto viejo. Lleva la suela al recorrido original escalado."""
        S0 = P0[self.ult] @ Ri0[self.ult]
        h0 = mover(S0, self.pies_viejos)[:, 2].min()
        objetivo = self.suela + (mover(S0, self.suela_vieja[None])[0] - self.suela_vieja) * K
        if plantar == "todas":
            alto = 0.0
        elif plantar == "ciclo":
            h0 = h0 - max(piso, 0.0)
            alto = 0.0 if h0 < 0.05 else h0 * K
        else:
            alto = 0.0 if h0 < 0.05 else h0 * K
        if not self.tra:            # la delantera no se echa tan atrás: el codo asomaría por encima del lomo
            A = P[self.cad[1]][:3, 3]
            d = objetivo - A
            largo = math.hypot(d[1], d[2])
            ang = math.degrees(math.atan2(d[1], -d[2]))
            if ang > ATRAS_DEL:
                nuevo = math.radians(ATRAS_DEL + 18 * math.tanh((ang - ATRAS_DEL) / 18))
                z = A[2] - largo * math.cos(nuevo)
                alto = max(0.0, alto + z - objetivo[2])
                objetivo = np.array((objetivo[0], A[1] + largo * math.sin(nuevo), z))
        for _ in range(4):
            self.resolver(esq, P, base, objetivo)
            m = mover(P[self.ult] @ esq.Ri[self.ult], self.pies)[:, 2].min()
            if abs(m - alto) < 0.008:
                break
            objetivo = objetivo + np.array((0, 0, alto - m))
        for _ in range(30):              # pata tan plegada que la IK no llega: la caña se abre hasta sacar la zarpa
            V = mover(P[self.ult] @ esq.Ri[self.ult], self.pies)
            i = V[:, 2].argmin()
            if V[i, 2] >= -0.022:
                break
            C = P[self.ult][:3, 3].copy()
            esq.rotar(P, base, self.ult, giro_lateral(V[i] - C, math.radians(3)), C)


def giro_lateral(cuerda, ang):
    eje = np.cross(cuerda, (0, 0, 1.0))
    if np.linalg.norm(eje) < 0.15 * np.linalg.norm(cuerda):
        eje = np.array((1.0, 0, 0))
    return Quaternion(v3(eje / np.linalg.norm(eje)), ang)


class Cola:
    def __init__(self, esq, seg, Vcola, patas_seg):
        self.h = [esq.i["Tail%d" % i] for i in range(1, 9)]
        self.punta = np.array(seg["Tail8"][1])
        juntas = [np.array(seg["Tail%d" % i][1]) for i in range(1, 9)]
        self.espalda = esq.i["Back"]
        self.caida = []
        for i in range(1, 9):
            d = seg["Tail%d" % i][1] - seg["Tail%d" % i][0]
            self.caida.append(math.degrees(math.atan2(d.z, d.y)) - 8.0)
        self.suelo = []
        self.radio = []
        for p in juntas:
            cerca = Vcola[np.abs(Vcola[:, 1] - p[1]) < 0.22]
            abajo = np.percentile(cerca[:, 2], 0.5) if len(cerca) else p[2] - 0.2
            self.suelo.append(min(p[2], p[2] - abajo))
            self.radio.append(float(np.percentile(np.abs(cerca[:, 0]), 90)) if len(cerca) else 0.2)
        # márgenes contra las patas traseras: los del reposo, sin pedir más de lo que hay allí
        self.patas = []
        for lado in "LR":
            for nom, r in (("BackLeg.", 0.32), ("BackUpperLeg.", 0.23), ("BackLowerLeg.", 0.18)):
                p, q = seg[nom + lado]
                minimos = []
                for j, junta in enumerate(juntas):
                    rest = dist_seg(junta[None], p, q)[0][0]
                    minimos.append(min(rest * 0.97, self.radio[j] * 0.9 + r))
                fin = mover(patas_seg[esq.i[nom + lado]][0], np.array(q)[None])[0]
                self.patas.append((esq.i[nom + lado], np.array(p), fin, minimos))

    def junta(self, esq, P, j):
        if j < 7:
            return P[self.h[j + 1]][:3, 3]
        return mover(P[self.h[7]] @ esq.Ri[self.h[7]], self.punta[None])[0]

    def perfil(self, esq, P, base, nombre, u, s):
        """Forma de la cola dictada por el clip: una S (grados sobre la horizontal del mundo, hueso a hueso) y una
        onda lateral y vertical que viaja hacia la punta. La fase da una vuelta por clip: el bucle cierra exacto."""
        ola = lambda k, desfase=0.0: math.sin(2 * math.pi * u - 0.6 * k + desfase)
        if nombre == "Death":                                  # cae y queda tendida
            peso = suave(u, 0.2, 0.65)
            if peso <= 0.01:
                return
        for j in range(8):
            piv = P[self.h[j]][:3, 3].copy()
            d = self.junta(esq, P, j) - piv
            r = np.linalg.norm(d)
            fuerza = 1.0
            giro_y = float(np.clip(math.atan2(d[0], abs(d[1]) + 1e-9), -0.3, 0.3)) * 0.3
            if nombre == "Death":
                meta = self.radio[j] * 0.9 + 0.02
                e = math.degrees(math.asin(np.clip((meta - piv[2]) / r, -1, 1)))
                e, ay, fuerza = min(max(e, -65.0), 8.0), 0.0, peso
                giro_y = math.radians(2.5 * j)
            elif nombre == "Creep":                            # acecho: baja, tendida y rozando el suelo
                if j == 0:
                    e = -8.0
                else:
                    e = math.degrees(math.asin(np.clip((self.suelo[j] + 0.10 - piv[2]) / r, -1, 1)))
                    e = min(max(e, -30.0), 3.0)
                e += (0, 0, 0, 0, 0, 2, 8, 13)[j] + 1.5 * ola(j)
                ay = 2.5 + 0.8 * j
            elif nombre in ("Gallop", "Gallop_Jump", "Run_Alt"):
                e = S_CARRERA[j] + (4.0 + 0.8 * j) * ola(j)
                ay = 2.0 + 0.6 * j
            elif nombre == "Jump_ToIdle":                      # enlaza con el salto y se va posando
                e = s * (S_CARRERA[j] + (4.0 + 0.8 * j) * ola(j)) + (1 - s) * (S_REPOSO[j] + (0.8 + 0.35 * j) * ola(j, 1.3))
                ay = s * (2.0 + 0.6 * j) + (1 - s) * (2.5 + j)
            elif nombre.startswith("Walk"):
                e = S_PASO[j] + (1.5 + 0.5 * j) * ola(j, 1.3)
                ay = 3.0 + 1.2 * j
            elif nombre in ("Sit", "Idle_Alt"):
                return
            else:                                              # reposo, comer, golpes y mordisco
                e = S_REPOSO[j] + (0.8 + 0.35 * j) * ola(j, 1.3)
                ay = 2.5 + 1.0 * j
                if nombre == "Attack":
                    e += (30, 40, 36, 26, 14, 4, 0, 0)[j] * campana(u, 0.02, 0.40, 0.95)
                elif nombre == "Eating":                       # las patas traseras se mueven: menos caída
                    e += (16, 24, 22, 16, 8, 0, 0, 0)[j]
            giro_y += math.radians(ay) * ola(j)
            e = math.radians(e)
            quiero = np.array((math.sin(giro_y) * math.cos(e), math.cos(giro_y) * math.cos(e), math.sin(e)))
            q = giro(d, quiero)
            if fuerza < 1.0:
                q = Quaternion((1, 0, 0, 0)).slerp(q, fuerza)
            esq.rotar(P, base, self.h[j], q, piv)

    def ajustar(self, esq, P, base, Vm, idx, w, levante, clip=("", 0.0, 1.0)):
        for j, ang in enumerate(levante):
            if ang:
                q = Quaternion((1, 0, 0), math.radians(ang))
                # alrededor del eje lateral del animal
                esq.rotar(P, base, self.h[j], q, P[self.h[j]][:3, 3].copy())
        cajas = []
        for k, p, q, minimos in self.patas:
            S = P[k] @ esq.Ri[k]
            cajas.append((v3(mover(S, p[None])[0]), v3(mover(S, q[None])[0]), minimos))
        # el reposo nuevo ya cuelga: un clip que la baje no puede enroscarla bajo la barriga
        b = self.espalda
        G = P[b][:3, :3] @ esq.R[b][:3, :3].T
        lateral = v3(G @ (1.0, 0, 0))
        derecho = float(np.clip((G @ np.array((0.0, 0, 1)))[2], 0, 1))     # 1 en pie, 0 tumbado
        for j in range(8 if derecho > 0.6 else 0):
            piv = P[self.h[j]][:3, 3].copy()
            d = G.T @ (self.junta(esq, P, j) - piv)
            phi = math.degrees(math.atan2(d[2], d[1]))
            if phi > 150:
                phi -= 360
            quiero = min(max(phi, self.caida[j]), 115.0)
            if abs(quiero - phi) > 0.05 and math.hypot(d[1], d[2]) > 0.5 * np.linalg.norm(d):
                esq.rotar(P, base, self.h[j], Quaternion(lateral, math.radians(quiero - phi)), piv)
        self.perfil(esq, P, base, *clip)
        muerta = suave(clip[1], 0.2, 0.65) if clip[0] == "Death" else 0.0
        derecho = min(derecho, 1 - muerta)
        for j in range(8):
            piv = P[self.h[j]][:3, 3].copy()
            fin = self.junta(esq, P, j)
            r = np.linalg.norm(fin - piv)
            minimo = self.radio[j] + 0.06 * (1 - derecho) + (self.suelo[j] - self.radio[j]) * derecho
            tumbado = float(np.clip((0.7 - derecho) / 0.4, 0, 1))
            if tumbado and fin[2] > minimo:                      # muerta, la cola no se queda en el aire
                d = fin - piv
                actual = math.atan2(d[2], math.hypot(d[0], d[1]))
                quiero = math.asin(np.clip((minimo - piv[2]) / r, -1, 1))
                if quiero < actual:
                    esq.rotar(P, base, self.h[j], giro_lateral(d, (quiero - actual) * tumbado), piv)
                    fin = self.junta(esq, P, j)
            if fin[2] < minimo:
                d = fin - piv
                horiz = math.hypot(d[0], d[1])
                actual = math.atan2(d[2], horiz)
                quiero = math.asin(np.clip((minimo - piv[2]) / r, -1, 1))
                if quiero > actual:
                    esq.rotar(P, base, self.h[j], giro_lateral(d, quiero - actual), piv)
            for _ in range(12 if muerta < 0.5 else 0):         # fuera de las patas: se levanta a pasos
                fin = self.junta(esq, P, j)
                if all(dist_seg(fin[None], p, q)[0][0] >= m[j] for p, q, m in cajas):
                    break
                esq.rotar(P, base, self.h[j], giro_lateral(fin - piv, math.radians(4)), piv)
        for _ in range(40):                                    # comprobación con la malla de la cola
            S = P @ esq.Ri
            V = aplicar(S, Vm, idx, w)
            i = V[:, 2].argmin()
            if V[i, 2] > (-0.002 if muerta else -0.02):
                break
            principal = idx[i, 0]
            j = self.h.index(principal) if principal in self.h else 0
            j = max(0, j - 1)
            piv = P[self.h[j]][:3, 3].copy()
            esq.rotar(P, base, self.h[j], giro_lateral(self.junta(esq, P, j) - piv, math.radians(2.5)), piv)


def escribir(acc, bolsa_datos, tiempos, huesos, loc, rot):
    """Sustituye las curvas de rotación de `huesos` y escribe las traslaciones de `loc`."""
    bolsa = curvas(acc)
    n = len(tiempos)

    def poner(hueso, canal, i, valores):
        ruta = 'pose.bones["%s"].%s' % (hueso, canal)
        fc = bolsa.fcurves.find(ruta, index=i)
        if fc:
            bolsa.fcurves.remove(fc)
        fc = bolsa.fcurves.new(ruta, index=i, group_name=hueso)
        fc.keyframe_points.add(n)
        co = np.empty(n * 2)
        co[0::2], co[1::2] = tiempos, valores
        fc.keyframe_points.foreach_set("co", co)
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
        fc.update()

    for hueso, k in huesos:
        for i in range(4):
            poner(hueso, "rotation_quaternion", i, rot[:, k, i])
    for hueso, k in loc[1]:
        for i in range(3):
            poner(hueso, "location", i, loc[0][:, k, i])


def alzar_cuerpo(esq, loc, rot, Vt, idx, w, planta):
    """`planta`: además, hombros y caderas a una altura en la que las patas puedan doblarse (clips plantados)."""
    """Cuánto subir «Body» en cada fotograma para que el tronco y la cabeza no se hundan (suavizado)."""
    alza = np.zeros(len(loc))
    for f in range(len(loc)):
        S = esq.pose(bases(loc[f], rot[f])) @ esq.Ri
        alza[f] = max(0.0, -0.015 - aplicar(S, Vt, idx, w)[:, 2].min())
        if planta:
            for n in ("FrontUpperLeg.L", "FrontUpperLeg.R", "BackLeg.L", "BackLeg.R"):
                k = esq.i[n]
                alza[f] = max(alza[f], 0.85 - (S[k] @ esq.R[k])[2, 3])
    if alza.max() == 0:
        return alza
    ancho = 3
    ext = np.pad(alza, 2 * ancho, mode="edge")
    maxi = np.array([ext[i:i + 2 * ancho + 1].max() for i in range(len(alza) + 2 * ancho)])
    liso = np.convolve(maxi, np.ones(2 * ancho + 1) / (2 * ancho + 1), mode="valid")
    return np.maximum(alza, liso[:len(alza)])


def alzar_cabeza(esq, P, base, Vc, idx, w):
    """La cabeza que se hunde se levanta con el cuello, sin mover el cuerpo."""
    h = esq.i["Neck1"]
    lateral = None
    for _ in range(30):
        V = aplicar(P @ esq.Ri, Vc, idx, w)
        i = V[:, 2].argmin()
        if V[i, 2] > -0.015:
            return
        piv = P[h][:3, 3].copy()
        d = V[i] - piv
        if math.hypot(d[0], d[1]) < 0.45 * np.linalg.norm(d):     # hocico a plomo: el morro, hacia delante y arriba
            q = Quaternion((1, 0, 0), math.radians(-3))
        else:
            q = giro_lateral(d, math.radians(3))
        esq.rotar(P, base, h, q, piv)


def adaptar_clips(arm, esq, viejo, patas, cola, Vcola, idxc, wc, K, Vt, idxt, wt, Vc, idxh, wh, Vm, idxm, wm):
    informe = {}
    for acc in bpy.data.actions:
        tiempos, loc, rot, claves = leer_clip(acc, esq)       # «Jaw» no trae curvas: sale en reposo
        jaw = esq.i[MANDIBULA]
        lado = 1.0 if esq.R[jaw][0, 0] > 0 else -1.0
        for f in range(len(tiempos)):
            medio = math.radians(apertura(acc.name, f / max(1, len(tiempos) - 1))) / 2
            rot[f, jaw] = (math.cos(medio), lado * math.sin(medio), 0.0, 0.0)
        nloc = loc * K
        nrot = rot.copy()
        cambia = [n for p in patas for n in (esq.nombres[k] for k in p.cad)] + ["Tail%d" % i for i in range(1, 9)]
        cambia += ["Neck1", MANDIBULA]
        if acc.name == "Attack":
            cambia.append("Head")
        lev = LEVANTE_COLA.get(acc.name, (0, 0, 0, 0))
        cuerpo = esq.i["Body"]
        alza = alzar_cuerpo(esq, nloc, rot, Vt, idxt, wt, PLANTAR.get(acc.name) == "todas")
        arriba = esq.R[cuerpo][:3, :3].T @ (0, 0, 1.0)
        nloc[:, cuerpo] += (alza - BAJAR.get(acc.name, 0.0))[:, None] * arriba[None]
        claves.add(("Body", "location"))
        if acc.name == "Attack":
            delante = esq.R[cuerpo][:3, :3].T @ (0, -1.0, 0)
            for f in range(len(tiempos)):
                av, baja = avance_mordisco(f / max(1, len(tiempos) - 1))
                nloc[f, cuerpo] += av * delante - baja * arriba
        plantar = PLANTAR.get(acc.name)
        pisos = [0.0] * len(patas)
        if plantar == "ciclo":
            for j, p in enumerate(patas):
                pisos[j] = min(mover(viejo.pose(bases(loc[f], rot[f]))[p.ult] @ viejo.Ri[p.ult], p.pies_viejos)[:, 2].min()
                               for f in range(len(tiempos)))
        for f in range(len(tiempos)):
            B0 = bases(loc[f], rot[f])
            P0 = viejo.pose(B0)
            s = 1.0
            if acc.name == "Jump_ToIdle":              # se va posando
                s = 1.0 - min(1.0, max(0.0, (f / max(1, len(tiempos) - 1) - 0.45) / 0.55))
            for intento in range(4):
                base = bases(nloc[f], rot[f])
                P = esq.pose(base)
                if acc.name == "Attack":
                    mordisco(esq, P, base, f / max(1, len(tiempos) - 1))
                alzar_cabeza(esq, P, base, Vc, idxh, wh)
                for p, piso in zip(patas, pisos):
                    p.ajustar(esq, P, base, P0, viejo.Ri, K, plantar, piso)
                cola.ajustar(esq, P, base, Vcola, idxc, wc, [v * s for v in lev],
                             (acc.name, f / max(1, len(tiempos) - 1), s))
                hondo = aplicar(P @ esq.Ri, Vm, idxm, wm)[:, 2].min()
                if hondo >= -0.024 or intento == 3:
                    break
                nloc[f, cuerpo] += (-0.012 - hondo) * arriba
            for n in cambia:
                k = esq.i[n]
                q = Matrix(base[k][:3, :3].tolist()).to_quaternion()
                ref = Quaternion(nrot[f - 1, k]) if f else Quaternion(rot[0, k])
                q.make_compatible(ref)
                nrot[f, k] = q
        con_loc = [(n, esq.i[n]) for n, p in claves if p == "location"]
        escribir(acc, None, tiempos, [(n, esq.i[n]) for n in cambia], (nloc, con_loc), nrot)
        giros = 0.0
        for n in cambia:
            k = esq.i[n]
            if len(tiempos) > 1:
                d = np.abs(np.sum(nrot[1:, k] * nrot[:-1, k], 1))
                d0 = np.abs(np.sum(rot[1:, k] * rot[:-1, k], 1))
                extra = np.degrees(2 * np.arccos(np.clip(d, -1, 1))) - np.degrees(2 * np.arccos(np.clip(d0, -1, 1)))
                giros = max(giros, float(extra.max()))
        informe[acc.name] = giros
        print("CLIP %-16s claves %4d  salto extra máx %.1f°  cuerpo subido %.2f" % (
            acc.name, len(tiempos), giros, alza.max()), flush=True)
    return informe


# ------------------------------------------------------------------ rig
def importar_donante():
    bpy.ops.import_scene.gltf(filepath=DONANTE)
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    malla = next(o for o in bpy.context.scene.objects if o.type == "MESH" and o.find_armature() == arm)
    for o in list(bpy.context.scene.objects):
        if o not in (arm, malla):
            bpy.data.objects.remove(o, do_unlink=True)
    return arm, malla


def suelas(esq, V, idx, w, centros):
    """Vértices de cada zarpa (peso dominante en la pata baja, cerca del suelo) y el centro de su suela."""
    sal = {}
    for n, c in centros.items():
        k = esq.i[n]
        m = ((w * (idx == k)).sum(1) > 0.5) & (V[:, 2] < 0.3)
        if m.sum() < 10:
            m = (np.linalg.norm(V[:, :2] - np.array(c)[:2], axis=1) < 0.25) & (V[:, 2] < 0.25)
        pies = V[m]
        lo, hi = pies.min(0), pies.max(0)
        suela = np.array(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, 0.0))
        if len(pies) > 250:
            orden = np.argsort(pies[:, 2])
            pies = np.concatenate([pies[orden[:100]], pies[orden[100::max(1, len(orden) // 150)]]])
        sal[n] = (suela, pies)
    return sal


PATAS = ("FrontLowerLeg.L", "FrontLowerLeg.R", "BackLowerLeg.L", "BackLowerLeg.R")


def rigar():
    entrada = PROV if "prov" in ARGS or not os.path.exists(FINAL) else FINAL
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arm, lobo = importar_donante()
    viejo = Esqueleto(arm)
    V0 = coords(lobo.data)
    idx0, w0 = pesos_de(lobo, viejo)
    vieja = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
    ejes_z = {b.name: b.matrix_local.to_3x3().col[2].copy() for b in arm.data.bones}
    piel_vieja = bpy.data.objects
    medidas_viejas = medir_original(arm, viejo, V0, idx0, w0, aristas(lobo.data))
    bpy.data.objects.remove(lobo, do_unlink=True)

    N, largo, seg, orejas, K = anatomia(vieja)
    print("K (razón de patas) = %.4f" % K)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    if arm.animation_data:
        arm.animation_data.action = None
    bpy.ops.object.mode_set(mode="EDIT")
    ebs = arm.data.edit_bones
    for eb in ebs:
        eb.use_connect = False
    for eb in ebs:
        h, t = vieja[eb.name]
        eb.head = N[eb.name]
        eb.tail = N[eb.name] + (t - h).normalized() * largo[eb.name]
        eb.align_roll(ejes_z[eb.name])
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in arm.data.bones:
        b.use_deform = not b.name.startswith(NO_DEFORMAN)
    esq = Esqueleto(arm)
    desvio = max(float(np.abs(esq.R[esq.i[n]][:3, :3] - viejo.R[viejo.i[n]][:3, :3]).max()) for n in esq.nombres)
    print("ORIENTACIÓN de reposo: desvío máximo %.5f" % desvio)
    for n in esq.nombres:
        d = (N[n] - vieja[n][0]).length
        print("HUESO %-17s %s -> %s  mueve %.2f  largo %.2f->%.2f" % (
            n, tuple(round(c, 2) for c in vieja[n][0]), tuple(round(c, 2) for c in N[n]), d,
            (vieja[n][1] - vieja[n][0]).length, largo[n]))

    # malla nueva
    with bpy.data.libraries.load(entrada, link=False) as (de, al):
        al.objects = list(de.objects)
    mallas = [o for o in al.objects if o and o.type == "MESH"]
    for o in mallas:
        bpy.context.scene.collection.objects.link(o)
    if len(mallas) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        for o in mallas:
            o.select_set(True)
        bpy.context.view_layer.objects.active = mallas[0]
        bpy.ops.object.join()
    ob = mallas[0]
    ob.name, ob.data.name = "Wolf", "Lobo"          # como en emberheart.glb
    ob.data.transform(ob.matrix_world)
    ob.matrix_world = Matrix()
    adaptar_horneada(ob.data)
    if "parte" not in ob.data.attributes:
        raise RuntimeError("falta el atributo «parte» (0 cuerpo, 1 cabeza, 2 cola) en " + entrada)
    print("MALLA", entrada, len(ob.data.vertices), "v")
    for m in ob.data.materials:          # hornear los deja como «Ojos.001» si el nombre estaba cogido
        nombre = m.name.split(".")[0]
        if m.name != nombre:
            if nombre in bpy.data.materials:
                bpy.data.materials[nombre].name = "_" + nombre
            m.name = nombre
    poner_mandibula(arm, ob)
    esq = Esqueleto(arm)
    assert esq.nombres[:len(viejo.nombres)] == viejo.nombres and esq.nombres[-1] == MANDIBULA
    pesar(ob, esq, seg, orejas)
    ob.parent = arm
    ob.modifiers.new("armature", "ARMATURE").object = arm

    V = coords(ob.data)
    idx, w = pesos_de(ob, esq)
    parte = np.zeros(len(V), np.int32)
    ob.data.attributes["parte"].data.foreach_get("value", parte)

    centros_v = {n: vieja["IKBackLeg." + n[-1] if n.startswith("Back") else "IKFrontLeg." + n[-1]][0] for n in PATAS}
    centros_v = {n: Vector((c.x, c.y + (0.4 if n.startswith("Back") else -0.1), 0)) for n, c in centros_v.items()}
    centros_n = {n: a("zarpa_tra" if n.startswith("Back") else "zarpa_del", n.endswith("R")) for n in PATAS}
    s0 = suelas(viejo, V0, idx0, w0, centros_v)
    s1 = suelas(esq, V, idx, w, centros_n)
    for n in PATAS:
        print("SUELA %-16s vieja %s nueva %s" % (n, s0[n][0].round(2), s1[n][0].round(2)))
    patas = [Pata(esq, n, s0[n][0], s0[n][1], s1[n][0], s1[n][1]) for n in PATAS]

    mc = parte == 2
    Vcola, idxc, wc = V[mc], idx[mc], w[mc]
    identidad = {k: (np.eye(4),) for k in range(len(esq.nombres))}
    cola = Cola(esq, seg, Vcola, identidad)
    print("COLA suelo por junta", [round(float(x), 2) for x in cola.suelo], "radio", [round(x, 2) for x in cola.radio])
    paso = max(1, len(Vcola) // 2500)
    bajos = np.argsort(Vcola[:, 2])[:300]
    sel = np.unique(np.concatenate([np.arange(0, len(Vcola), paso), bajos]))
    # tronco y cabeza (sin patas ni cola) para no hundirlos
    fuera = [i for i, n in enumerate(esq.nombres) if "Leg" in n or n.startswith(("Tail", "Neck2", "Neck3", "Head", "Ear", MANDIBULA))]
    cabezas = [i for i, n in enumerate(esq.nombres) if n.startswith(("Neck2", "Neck3", "Head", "Ear", MANDIBULA))]
    tronco = np.nonzero((parte != 2) & ~np.isin(idx[:, 0], fuera))[0]
    tronco = tronco[::max(1, len(tronco) // 3000)]
    testa = np.nonzero(np.isin(idx[:, 0], cabezas))[0]
    testa = testa[::max(1, len(testa) // 2000)]
    adaptar_clips(arm, esq, viejo, patas, cola, Vcola[sel], idxc[sel], wc[sel], K, V[tronco], idx[tronco], w[tronco],
                  V[testa], idx[testa], w[testa], V, idx, w)

    arm["medidas_viejas"] = medidas_viejas
    arm["K"] = K
    os.makedirs(TMP, exist_ok=True)
    for pb in arm.pose.bones:
        pb.location, pb.rotation_quaternion, pb.scale = (0, 0, 0), (1, 0, 0, 0), (1, 1, 1)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=RIGADO, compress=True)
    for o in bpy.context.scene.objects:
        o.select_set(o in (arm, ob))
    bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_animations=True,
                              export_animation_mode="ACTIONS", export_skins=True, export_yup=True,
                              export_force_sampling=False, export_image_format="JPEG", export_image_quality=85,
                              export_attributes=False)
    aligerar(GLB)
    print("GLB ->", GLB, os.path.getsize(GLB))


def aligerar(ruta):
    """Las pistas que no cambian se quedan en dos claves y se reempaqueta el binario."""
    import json
    import struct
    datos = open(ruta, "rb").read()
    nj = struct.unpack_from("<I", datos, 12)[0]
    j = json.loads(datos[20:20 + nj])
    binario = datos[20 + nj + 8:]
    vistas = j["bufferViews"]
    trozos = [binario[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in vistas]
    anchos = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}
    j["meshes"][0]["name"] = "Lobo"                    # como en emberheart.glb (Blender le pone «Lobo.001»)
    nuevos = {}

    def accesor(valores, tipo, limites):
        clave = (valores.tobytes(), tipo)
        if clave not in nuevos:
            trozos.append(clave[0])
            vistas.append({"buffer": 0, "byteLength": len(clave[0])})
            a = {"bufferView": len(vistas) - 1, "componentType": 5126, "count": len(valores), "type": tipo}
            if limites:
                a["min"], a["max"] = [float(valores.min())], [float(valores.max())]
            j["accessors"].append(a)
            nuevos[clave] = len(j["accessors"]) - 1
        return nuevos[clave]

    def leer(i):
        a = j["accessors"][i]
        v = vistas[a["bufferView"]]
        assert a["componentType"] == 5126 and "byteStride" not in v
        x = np.frombuffer(trozos[a["bufferView"]], "<f4", a["count"] * anchos[a["type"]], a.get("byteOffset", 0))
        return x.reshape(a["count"], anchos[a["type"]]), a["type"]

    for anim in j.get("animations", []):
        for sm in anim["samplers"]:
            if sm.get("interpolation", "LINEAR") == "CUBICSPLINE":
                continue
            t, _ = leer(sm["input"])
            val, tipo = leer(sm["output"])
            if len(t) > 2 and np.abs(val - val[0]).max() < 2e-4:
                sm["input"] = accesor(np.array([t[0], t[-1]]), "SCALAR", True)
                sm["output"] = accesor(np.array([val[0], val[0]]), tipo, False)
    # fuera accesores y vistas que ya no usa nadie
    usados = set()
    for m in j["meshes"]:
        for pr in m["primitives"]:
            usados.update(pr["attributes"].values())
            usados.add(pr["indices"])
    for sk in j.get("skins", []):
        usados.add(sk["inverseBindMatrices"])
    for anim in j.get("animations", []):
        for sm in anim["samplers"]:
            usados.update((sm["input"], sm["output"]))
    orden = sorted(usados)
    mapa = {v: k for k, v in enumerate(orden)}
    j["accessors"] = [j["accessors"][i] for i in orden]
    for m in j["meshes"]:
        for pr in m["primitives"]:
            pr["attributes"] = {k: mapa[v] for k, v in pr["attributes"].items()}
            pr["indices"] = mapa[pr["indices"]]
    for sk in j.get("skins", []):
        sk["inverseBindMatrices"] = mapa[sk["inverseBindMatrices"]]
    for anim in j.get("animations", []):
        for sm in anim["samplers"]:
            sm["input"], sm["output"] = mapa[sm["input"]], mapa[sm["output"]]
    vivas = sorted({a["bufferView"] for a in j["accessors"]} | {im["bufferView"] for im in j.get("images", [])})
    mv = {v: k for k, v in enumerate(vivas)}
    salida = bytearray()
    nv = []
    for i in vivas:
        while len(salida) % 4:
            salida.append(0)
        v = dict(vistas[i], byteOffset=len(salida), byteLength=len(trozos[i]))
        salida += trozos[i]
        nv.append(v)
    while len(salida) % 4:
        salida.append(0)
    j["bufferViews"] = nv
    for a in j["accessors"]:
        a["bufferView"] = mv[a["bufferView"]]
    for im in j.get("images", []):
        im["bufferView"] = mv[im["bufferView"]]
    j["buffers"] = [{"byteLength": len(salida)}]
    texto = json.dumps(j, separators=(",", ":")).encode()
    texto += b" " * (-len(texto) % 4)
    with open(ruta, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(texto) + 8 + len(salida)))
        f.write(struct.pack("<I4s", len(texto), b"JSON") + texto)
        f.write(struct.pack("<I4s", len(salida), b"BIN\0") + bytes(salida))


# ------------------------------------------------------------------ medidas
def medir_original(arm, esq, V, idx, w, E):
    """Las mismas medidas sobre el loberno actual, para comparar: nombre -> [p99 de estirado, z mínima]."""
    L0 = np.linalg.norm(V[E[:, 0]] - V[E[:, 1]], axis=1)
    ok = L0 > 0.01
    sal = {}
    for acc in bpy.data.actions:
        tiempos, loc, rot, _ = leer_clip(acc, esq)
        p99, zmin = 0.0, 9.0
        for f in range(0, len(tiempos), max(1, len(tiempos) // 60)):
            Vp = aplicar(esq.pose(bases(loc[f], rot[f])) @ esq.Ri, V, idx, w)
            r = np.linalg.norm(Vp[E[ok, 0]] - Vp[E[ok, 1]], axis=1) / L0[ok]
            p99 = max(p99, float(np.percentile(r, 99)))
            zmin = min(zmin, float(Vp[:, 2].min()))
        sal[acc.name] = [p99, zmin]
    return sal


def abrir_rigado():
    bpy.ops.wm.open_mainfile(filepath=RIGADO)
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    ob = next(o for o in bpy.context.scene.objects if o.type == "MESH" and o.name == "Wolf")
    return arm, ob


def medir():
    arm, ob = abrir_rigado()
    esq = Esqueleto(arm)
    V = coords(ob.data)
    idx, w = pesos_de(ob, esq)
    E = aristas(ob.data)
    parte = np.zeros(len(V), np.int32)
    ob.data.attributes["parte"].data.foreach_get("value", parte)
    L0 = np.linalg.norm(V[E[:, 0]] - V[E[:, 1]], axis=1)
    ok = L0 > 0.01
    viejas = arm["medidas_viejas"].to_dict()
    pies = {}
    for n in PATAS:
        k = esq.i[n]
        pies[n] = ((w * (idx == k)).sum(1) > 0.5) & (V[:, 2] < 0.3)
    cola = parte == 2
    patas_segs = []
    for lado, der in (("L", False), ("R", True)):
        for h, p, q in (("BackLeg.", "cadera", "rodilla"), ("BackUpperLeg.", "rodilla", "corvejon"),
                        ("BackLowerLeg.", "corvejon", "zarpa_tra")):
            patas_segs.append((esq.i[h + lado], np.array(a(p, der)), np.array(a(q, der))))
    print("TABLA clip | fot | z min zarpas DI DD TI TD | apoyo máx |z| | z min cola | z min malla (actual) |"
          " vért. cola en pata | p99 estirado (actual) | pasa")
    for acc in sorted(bpy.data.actions, key=lambda x: x.name):
        tiempos, loc, rot, _ = leer_clip(acc, esq)
        zp = {n: 9.0 for n in PATAS}
        apoyo, zc, zm, dentro, p99 = 0.0, 9.0, 9.0, 0, 0.0
        malos = {}
        paso = max(1, len(tiempos) // 250)
        for f in range(0, len(tiempos), paso):
            P = esq.pose(bases(loc[f], rot[f]))
            S = P @ esq.Ri
            Vp = aplicar(S, V, idx, w)
            for n in PATAS:
                m = float(Vp[pies[n], 2].min())
                zp[n] = min(zp[n], m)
                if m < 0.05:
                    apoyo = max(apoyo, abs(m))
            zc = min(zc, float(Vp[cola, 2].min()))
            zm = min(zm, float(Vp[:, 2].min()))
            C = Vp[cola][::4]
            n_dentro = np.zeros(len(C), bool)
            for k, p, q in patas_segs:
                n_dentro |= dist_seg(C, v3(mover(S[k], p[None])[0]), v3(mover(S[k], q[None])[0]))[0] < 0.11
            dentro = max(dentro, int(n_dentro.sum()) * 4)
            r = np.linalg.norm(Vp[E[ok, 0]] - Vp[E[ok, 1]], axis=1) / L0[ok]
            p99 = max(p99, float(np.percentile(r, 99)))
        va = viejas.get(acc.name, [0, 0])
        pasa = min(zp.values()) >= -0.03 and zc >= -0.03 and zm >= -0.03 and dentro < 60 and p99 < max(1.5, va[0] * 1.15)
        print("TABLA %-16s %4d | %s | %.3f | %.3f | %.3f (%.3f) | %5d | %.2f (%.2f) | %s" % (
            acc.name, len(tiempos), " ".join("%+.3f" % zp[n] for n in PATAS), apoyo, zc, zm, va[1], dentro,
            p99, va[0], "SI" if pasa else "NO"), flush=True)


def medir_mandibula():
    """Mentón frente al suelo y a la pechera en el fotograma más abierto de cada clip que abre."""
    arm, ob = abrir_rigado()
    esq = Esqueleto(arm)
    V = coords(ob.data)
    idx, w = pesos_de(ob, esq)
    zona = np.zeros(len(V), np.int32)
    ob.data.attributes["zona"].data.foreach_get("value", zona)
    pm = (w * (idx == esq.i[MANDIBULA])).sum(1)
    boca = np.nonzero(pm > 0.9)[0][::3]
    pecho = np.nonzero((pm < 0.01) & np.isin(zona, (3, 4, 5)))[0][::6]
    for acc in sorted(bpy.data.actions, key=lambda x: x.name):
        tiempos, loc, rot, _ = leer_clip(acc, esq)
        grados = 2 * np.degrees(np.arcsin(np.clip(np.abs(rot[:, esq.i[MANDIBULA], 1]), 0, 1)))
        if grados.max() < 0.5:
            continue
        zmin, sep = 9.0, 9.0
        for f in np.nonzero(grados > 0.6 * grados.max())[0]:
            P = esq.pose(bases(loc[f], rot[f]))
            Vp = aplicar(P @ esq.Ri, V, idx, w)
            zmin = min(zmin, float(Vp[boca, 2].min()))
            A, B = Vp[boca][::4], Vp[pecho]
            sep = min(sep, float(np.sqrt(((A[:, None, :] - B[None]) ** 2).sum(2).min())))
        print("MANDIBULA %-16s máx %4.1f° | z mín boca %.3f | distancia mínima a melena/pecho %.3f" % (
            acc.name, grados.max(), zmin, sep), flush=True)


def laminas(cuales):
    arm, ob = abrir_rigado()
    sc = bpy.context.scene
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0.5, -0.03))
    suelo = bpy.context.object
    suelo.name = "_suelo"
    suelo.scale = (3.0, 9.0, 0.04)
    at = suelo.data.attributes.new("Col", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.tile([0.35, 0.3, 0.25, 1], len(suelo.data.vertices)))
    if arm.animation_data:
        for t in arm.animation_data.nla_tracks:
            t.mute = True
    else:
        arm.animation_data_create()
    arm.hide_render = True
    for acc in sorted(bpy.data.actions, key=lambda x: x.name):
        if cuales and acc.name not in cuales:
            continue
        arm.animation_data.action = acc
        if acc.slots:
            arm.animation_data.action_slot = acc.slots[0]
        t0, t1 = acc.frame_range
        imgs = []
        partes = (0.0, 0.22, 0.38, 0.52, 0.75) if acc.name == "Attack" else (0.0, 0.22, 0.44, 0.66, 0.88)
        momentos = [t0 + (t1 - t0) * f for f in partes]
        for t, az, el in [(m, 90, 0) for m in momentos] + [(momentos[2], 40, 16)]:
            sc.frame_set(int(t), subframe=t - int(t))
            imgs.append(T.render_libre((0, 0.55, 1.45), az, el, 8.4, 640, 440, motor="BLENDER_EEVEE", muestras=8))
        sep = np.full((440, 4, 3), 0.25, np.float32)
        filas = [np.concatenate([imgs[i], sep, imgs[i + 1], sep, imgs[i + 2]], 1) for i in (0, 3)]
        fila = np.concatenate([filas[0], np.full((4, filas[0].shape[1], 3), 0.25, np.float32), filas[1]], 0)
        if acc.name == "Attack":             # primeros planos: abierta de lado, abierta desde arriba, ya cerrada
            cerca = []
            for u, az, el in ((0.36, 90, 0), (0.36, 35, 50), (0.54, 90, 0)):
                t = t0 + (t1 - t0) * u
                sc.frame_set(int(t), subframe=t - int(t))
                bpy.context.view_layer.update()
                c = arm.matrix_world @ arm.pose.bones[MANDIBULA].tail
                cerca.append(T.render_libre((0, c.y + 0.25, c.z + 0.2), az, el, 2.2, 640, 440,
                                            motor="BLENDER_EEVEE", muestras=8))
            abajo = np.concatenate([cerca[0], sep, cerca[1], sep, cerca[2]], 1)
            fila = np.concatenate([fila, np.full((4, fila.shape[1], 3), 0.25, np.float32), abajo], 0)
        ruta = os.path.join(T.CAPTURAS, "rig_%s.png" % acc.name)
        T.guardar(ruta, fila.astype(np.float32))
        print("LAMINA", ruta, flush=True)


def comprobar_glb():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arm0, _ = importar_donante()
    ref = {b.name: (b.parent.name if b.parent else None) for b in arm0.data.bones}
    dur0 = {x.name: tuple(round(v, 1) for v in x.frame_range) for x in bpy.data.actions}
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=GLB)
    arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
    huesos = {b.name: (b.parent.name if b.parent else None) for b in arm.data.bones}
    dur = {x.name: tuple(round(v, 1) for v in x.frame_range) for x in bpy.data.actions}
    padre = huesos.pop(MANDIBULA, None)
    print("GLB huesos", len(huesos) + 1, "los 51 con la misma jerarquía:", huesos == ref, "| Jaw hijo de", padre)
    con = [x.name for x in bpy.data.actions
           if any(MANDIBULA in c.data_path for c in curvas(x).fcurves)]
    print("GLB clips con pista de Jaw:", len(con))
    print("GLB raíz", arm.name, list(arm.location), list(arm.rotation_quaternion), list(arm.scale))
    print("GLB clips", len(dur), "mismos nombres:", set(dur) == set(dur0),
          "duración distinta:", {n: (dur0[n], dur.get(n)) for n in dur0 if dur0[n] != dur.get(n)})
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and o.find_armature():
            print("GLB malla", o.name, len(o.data.vertices), [m.name for m in o.data.materials])


def main():
    if "prov" in ARGS and ("rig" not in ARGS or not os.path.exists(PROV) or "nueva" in ARGS):
        hacer_prov()
    if "rig" in ARGS:
        rigar()
    if "medir" in ARGS:
        medir()
        medir_mandibula()
    lam = [x for x in ARGS if x.startswith("laminas")]
    if lam:
        laminas(lam[0].split(":")[1].split(",") if ":" in lam[0] else [])
    if "glb" in ARGS:
        comprobar_glb()


main()
