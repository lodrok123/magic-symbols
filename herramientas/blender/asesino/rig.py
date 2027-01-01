# -*- coding: utf-8 -*-
"""Esqueleto del goblin asesino nuevo: 65 huesos mixamorig (los del asesino actual), pesos por zona y GLB sin clips.

    powershell -ExecutionPolicy Bypass -File herramientas\\blender\\asesino\\lanzar.ps1 herramientas\\blender\\asesino\\rig.py -Argumentos "<accion...>"

Acciones (en este orden si se juntan):
  prov            malla de juego PROVISIONAL (decimando partes/*.blend) -> partes/tmp/rig/cuerpo_bajo_prov.blend
  rig             pesos + esqueleto -> juego/asesino.glb y partes/tmp/rig/rigado.blend
  poses:<a,b,..>  láminas de poses sobre rigado.blend -> capturas/rig_pose_<nombre>.png  (poses:todas)

Entrada de `rig`: juego/cuerpo_bajo.blend si existe; si no, la provisional. `prov` en los argumentos de `rig` la fuerza.
Zona de cada vértice: grupo de vértices «zona:<nombre>» si lo hay; si no, la propiedad `zona` del objeto.
Los pesos son función de la posición (contrato de medidas de PLAN_AGENTES.md), no copia de un donante. Del asesino actual
(arte/modelos/goblin_asesino.glb, solo lectura) se toman nombres, jerarquía y ejes de reposo.
"""
import ast
import os
import sys
import math
import glob
import numpy as np
import bpy
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
SAL = os.path.join(RAIZ, "output", "asesino")
PARTES = os.path.join(SAL, "partes")
TMP = os.path.join(PARTES, "tmp", "rig")
CAPT = os.path.join(SAL, "capturas")
FINAL = os.path.join(SAL, "juego", "cuerpo_bajo.blend")
PROV = os.path.join(TMP, "cuerpo_bajo_prov.blend")
RIGADO = os.path.join(TMP, "rigado.blend")
GLB = os.path.join(SAL, "juego", "asesino.glb")
DONANTE = os.path.join(RAIZ, "arte", "modelos", "goblin_asesino.glb")
PRE = "mixamorig:"
TRIS_PROV = 90000
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

# ------------------------------------------------------------------ articulaciones (lado izquierdo, +X)
TRONCO = {
    "Hips": (0, 0.000, 0.400), "Spine": (0, -0.002, 0.450), "Spine1": (0, -0.005, 0.515), "Spine2": (0, -0.008, 0.590),
    "Neck": (0, -0.010, 0.690), "Head": (0, -0.020, 0.725), "HeadTop_End": (0, -0.030, 0.985),
}
MIEMBROS = {
    "Shoulder": (0.030, -0.005, 0.660), "Arm": (0.094, 0.000, 0.656), "ForeArm": (0.148, 0.005, 0.544), "Hand": (0.205, 0.000, 0.431),
    "UpLeg": (0.055, 0.000, 0.375), "Leg": (0.083, 0.008, 0.234), "Foot": (0.122, 0.016, 0.075),
    "ToeBase": (0.142, -0.072, 0.022), "Toe_End": (0.156, -0.130, 0.014),
}
# Semilla de los dedos (nudillo, media, distal, punta): se leen de torso.py, que es quien esculpe la mano, y se AFINAN
# midiendo sobre la malla.
def _semillas_dedos():
    with open(os.path.join(AQUI, "torso.py"), encoding="utf-8") as f:
        arbol = ast.parse(f.read())
    v = {n.targets[0].id: ast.literal_eval(n.value) for n in arbol.body
         if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") in ("DEDOS", "PULGAR")}
    d = {k: list(v["DEDOS"][c][0]) for k, c in (("Index", "indice"), ("Middle", "medio"), ("Ring", "anular"), ("Pinky", "menique"))}
    d["Thumb"] = list(v["PULGAR"])
    return d


DEDOS = _semillas_dedos()
RADIO_DEDO = {"Index": .0068, "Middle": .0071, "Ring": .0068, "Pinky": .0062, "Thumb": .0092}


def V(x):
    return np.array(x, np.float64)


def suave(x, a, b):
    t = np.clip((np.asarray(x, np.float64) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def dist_seg(p, a, b):
    ba = b - a
    h = np.clip(((p - a) @ ba) / max(float(ba @ ba), 1e-12), 0, 1)
    return np.linalg.norm(p - a - ba[None] * h[:, None], axis=1), h


# ================================================================== entrada
def mallas_escena():
    return [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.get("pelusa")]


def coords(ob):
    n = len(ob.data.vertices)
    co = np.empty(n * 3, np.float32)
    ob.data.vertices.foreach_get("co", co)
    M = np.array(ob.matrix_world, np.float64)
    return co.reshape(-1, 3).astype(np.float64) @ M[:3, :3].T + M[:3, 3]


def color_plano(nombre):
    n = nombre.lower()
    for clave, c in (("cian", (.36, .76, .68)), ("cordel", (.55, .38, .22)), ("cuero", (.30, .19, .13)), ("laton", (.62, .46, .23)),
                     ("oro", (.62, .45, .22)), ("lino", (.70, .60, .46)), ("fleco", (.46, .34, .18)), ("piel", (.56, .50, .25)),
                     ("boton", (.45, .34, .22)), ("lana", (.24, .26, .17))):
        if clave in n:
            return c
    return (.45, .34, .24)


def lineal(c):
    c = np.asarray(c, np.float64)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def hacer_prov():
    """Malla de juego provisional: las partes esculpidas, sin pelusa, decimadas, con color por vértice."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rutas = [os.path.join(PARTES, n + ".blend") for n in ("cabeza", "gorro", "piernas", "torso")]
    objs = []
    for r in rutas:
        if not os.path.exists(r):
            print("PROV falta", r)
            continue
        with bpy.data.libraries.load(r, link=False) as (de, a):
            a.objects = list(de.objects)
        for o in a.objects:
            if o and o.type == "MESH" and not o.get("pelusa") and not o.name.startswith("_"):
                bpy.context.scene.collection.objects.link(o)
                objs.append(o)
    total = sum(len(o.data.loop_triangles) if o.data.loop_triangles else len(o.data.polygons) * 2 for o in objs)
    mat = bpy.data.materials.new("prov")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    at = nt.nodes.new("ShaderNodeVertexColor")
    at.layer_name = "Col"
    nt.links.new(at.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    for o in objs:
        bpy.context.view_layer.objects.active = o
        o.data.calc_loop_triangles()
        n = len(o.data.loop_triangles)
        meta = max(int(n * TRIS_PROV / max(total, 1)), min(n, 450))
        if meta < n:
            m = o.modifiers.new("d", "DECIMATE")
            m.ratio = meta / n
            bpy.ops.object.modifier_apply(modifier=m.name)
        plano = color_plano(o.data.materials[0].name if o.data.materials else "")
        me = o.data
        nv = len(me.vertices)
        cols = None
        a = me.attributes.get("Col")
        if a and a.domain == "POINT" and a.data_type in ("FLOAT_COLOR", "BYTE_COLOR"):
            c = np.empty(nv * 4, np.float32)
            a.data.foreach_get("color", c)
            cols = c.reshape(-1, 4)
        for nombre in [x.name for x in me.color_attributes]:
            me.color_attributes.remove(me.color_attributes[nombre])
        if cols is None:
            cols = np.ones((nv, 4), np.float32)
            cols[:, :3] = lineal(plano)
        ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        ca.data.foreach_set("color", cols.astype(np.float32).ravel())
        me.color_attributes.active_color_index = 0
        me.color_attributes.render_color_index = 0
        me.materials.clear()
        me.materials.append(mat)
        for p in me.polygons:
            p.use_smooth = True
    os.makedirs(TMP, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=PROV, compress=False)
    print("PROV %d objetos, %d -> %d triángulos aprox" % (len(objs), total, sum(len(o.data.polygons) for o in objs)))


# ================================================================== medir muñeca y dedos
def medir_muneca(P):
    """P: vértices de brazo y mano izquierdos. Lleva la muñeca al centro de la sección de la malla (máx. 0,012)."""
    W, E = V(MIEMBROS["Hand"]), V(MIEMBROS["ForeArm"])
    t = unit(W - E)
    r = P - W
    h = r @ t
    corte = r[(np.abs(h) < 0.004) & (np.linalg.norm(r - t[None] * h[:, None], axis=1) < 0.032)]
    if len(corte) < 12:
        print("AVISO muñeca sin sección: se queda en el contrato")
        return
    e1 = unit(np.cross(t, (0.0, 1.0, 0.0)))
    e2 = np.cross(t, e1)
    off, anchos = np.zeros(3), []
    for e in (e1, e2):
        q = corte @ e
        a, b = np.percentile(q, 3), np.percentile(q, 97)
        off += e * (a + b) / 2
        anchos.append(b - a)
    n = np.linalg.norm(off)
    if n > 0.012:
        off *= 0.012 / n
    MIEMBROS["Hand"] = tuple(float(x) for x in W + off)
    print("MUÑECA medida %.4f %.4f %.4f (corrección %.4f; sección %.4f x %.4f, %d vértices)" % (
        *MIEMBROS["Hand"], np.linalg.norm(off), anchos[0], anchos[1], len(corte)))


def medir_dedos(P):
    """P: vértices de la mano izquierda. Lleva cada articulación al centro de la sección de la malla."""
    if len(P) < 200:
        print("AVISO sin malla de mano izquierda: dedos de la semilla")
        return {d: [V(p) for p in c] for d, c in DEDOS.items()}
    sem = {d: [V(p) for p in c] for d, c in DEDOS.items()}
    segs = [(d, sem[d][i], sem[d][i + 1]) for d in sem for i in range(3)]
    dist = np.stack([dist_seg(P, a, b)[0] - RADIO_DEDO[d] for d, a, b in segs])
    de = np.array([s[0] for s in segs])[np.argmin(dist, 0)]
    res, mayor = {}, 0.0
    for d, c in sem.items():
        Q = P[de == d]
        out = []
        for i in range(4):
            t = unit(c[min(i + 1, 3)] - c[max(i - 1, 0)])
            if i < 3:
                r = Q - c[i]
                h = r @ t
                lat = np.linalg.norm(r - t[None] * h[:, None], axis=1)
                corte = r[(np.abs(h) < 0.003) & (lat < RADIO_DEDO[d] * 1.6)]
                if len(corte) < 8:
                    out.append(c[i])
                    continue
                e1 = unit(np.cross(t, (1.0, 0.0, 0.0)))
                e2 = np.cross(t, e1)
                off = np.zeros(3)
                for e in (e1, e2):
                    s = corte @ e
                    off += e * (np.percentile(s, 4) + np.percentile(s, 96)) / 2
                n = np.linalg.norm(off)
                if n > 0.006:
                    off *= 0.006 / n
                if i == 0 and d != "Thumb":      # el nudillo se funde con la palma: la sección allí engaña a lo ancho
                    off *= 0.5
                out.append(c[i] + off)
                mayor = max(mayor, float(np.linalg.norm(off)))
            else:
                r = Q - out[2]
                t = unit(c[3] - c[2])
                h = r @ t
                cerca = np.linalg.norm(r - t[None] * h[:, None], axis=1) < RADIO_DEDO[d] * 1.6
                if cerca.sum() < 8:
                    out.append(c[3])
                    continue
                punta = Q[cerca][h[cerca] >= np.percentile(h[cerca], 97)].mean(0)
                out.append(punta)
                mayor = max(mayor, float(np.linalg.norm(punta - c[3])))
        res[d] = out
    print("DEDOS medidos sobre la malla (%d vértices); corrección máxima %.4f" % (len(P), mayor))
    return res


# ================================================================== esqueleto
def posiciones(dedos):
    pos = {n: Vector(p) for n, p in TRONCO.items()}
    for lado, s in (("Left", 1), ("Right", -1)):
        for n, (x, y, z) in MIEMBROS.items():
            pos[lado + n] = Vector((x * s, y, z))
        for d, c in dedos.items():
            for i in range(4):
                pos["%sHand%s%d" % (lado, d, i + 1)] = Vector((c[i][0] * s, c[i][1], c[i][2]))
    return pos


def leer_donante():
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=DONANTE)
    nuevos = [o for o in bpy.data.objects if o not in antes]
    ao = next(o for o in nuevos if o.type == "ARMATURE")
    M = ao.matrix_world
    huesos = {}
    for b in ao.data.bones:
        W = M @ b.matrix_local
        huesos[b.name] = (b.parent.name if b.parent else None, (M @ b.head_local).copy(), W.to_3x3().normalized())
    for o in nuevos:
        bpy.data.objects.remove(o, do_unlink=True)
    assert len(huesos) == 65, "el donante tiene %d huesos" % len(huesos)
    return huesos


SIGUIENTE = {"Hips": "Spine", "Spine": "Spine1", "Spine1": "Spine2", "Spine2": "Neck", "Neck": "Head", "Head": "HeadTop_End"}


def hijo_principal(n):
    if n in SIGUIENTE:
        return SIGUIENTE[n]
    for lado in ("Left", "Right"):
        if n.startswith(lado):
            r = n[len(lado):]
            m = {"Shoulder": "Arm", "Arm": "ForeArm", "ForeArm": "Hand", "Hand": "HandMiddle1", "UpLeg": "Leg", "Leg": "Foot",
                 "Foot": "ToeBase", "ToeBase": "Toe_End"}
            if r in m:
                return lado + m[r]
            if r.startswith("Hand") and r[-1] in "123":
                return lado + r[:-1] + str(int(r[-1]) + 1)
    return None


def base(y, x):
    y = Vector(y).normalized()
    x = Vector(x)
    x = (x - y * x.dot(y)).normalized()
    z = x.cross(y)
    return Matrix((x, y, z)).transposed()


def orientacion(n, pre_don, huesos, pos):
    """Ejes de reposo del hueso nuevo. Miembros y tronco: los del donante girados lo mínimo hasta la nueva dirección del hueso.
    Manos y dedos: Y a lo largo y +X de manera que girar en +X (lo que hace Pj3D.MANO_RELAJADA) cierre hacia la palma."""
    R = huesos[pre_don + n][2]
    h = hijo_principal(n)
    lado = "Left" if n.startswith("Left") else ("Right" if n.startswith("Right") else "")
    s = 1 if lado == "Left" else -1
    if lado and n[len(lado):].startswith("Hand"):
        r = n[len(lado):]
        if r == "Hand":
            y = pos[h] - pos[n]
        else:
            a, b = (n, h) if h else (n[:-1] + "3", n)
            y = pos[b] - pos[a]
        y = y.normalized()
        palma = Vector((-s, 0, 0))
        if "Thumb" in r:      # el pulgar cierra hacia los otros dedos
            palma = pos[lado + "HandMiddle2"] - pos[lado + "HandThumb2"]
        palma = (palma - y * palma.dot(y)).normalized()
        return base(y, y.cross(palma))
    if h:
        viejo = huesos[pre_don + h][1] - huesos[pre_don + n][1]
        nuevo = pos[h] - pos[n]
    else:       # puntas: como su padre
        p = huesos[pre_don + n][0]
        viejo = huesos[pre_don + n][1] - huesos[p][1]
        nuevo = pos[n] - pos[p[len(pre_don):]]
    return viejo.rotation_difference(nuevo).to_matrix() @ R


def crear_armadura(huesos, pos):
    pre_don = next(iter(huesos)).split(":")[0] + ":" if ":" in next(iter(huesos)) else next(iter(huesos)).split("_")[0] + "_"
    arm = bpy.data.armatures.new("EsqueletoGoblinAsesino")
    ao = bpy.data.objects.new("EsqueletoGoblinAsesino", arm)
    bpy.context.scene.collection.objects.link(ao)
    bpy.context.view_layer.objects.active = ao
    ao.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for completo, (padre, _, _) in huesos.items():
        n = completo[len(pre_don):]
        b = arm.edit_bones.new(PRE + n)
        R = orientacion(n, pre_don, huesos, pos)
        h = hijo_principal(n)
        L = (pos[h] - pos[n]).length if h else (0.03 if "Hand" not in n else 0.008)
        b.head = pos[n]
        b.tail = pos[n] + R.col[1].normalized() * max(L, 0.008)
        b.align_roll(R.col[2])
    for completo, (padre, _, _) in huesos.items():
        if padre:
            arm.edit_bones[PRE + completo[len(pre_don):]].parent = arm.edit_bones[PRE + padre[len(pre_don):]]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ao


# ================================================================== pesos
class Pesos:
    def __init__(self, n, nombres):
        self.i = {x: k for k, x in enumerate(nombres)}
        self.W = np.zeros((n, len(nombres)))

    def pon(self, idx, hueso, w):
        self.W[idx, self.i[hueso]] += w


def tronco_z(z):
    """Reparto por altura en la columna: Hips / Spine / Spine1 / Spine2."""
    a = suave(z, 0.435, 0.485)
    b = suave(z, 0.495, 0.545)
    c = suave(z, 0.560, 0.620)
    return {"Hips": 1 - a, "Spine": a * (1 - b), "Spine1": b * (1 - c), "Spine2": c}


def brazo(P, s):
    """Datos del brazo del lado s para los puntos P: distancia al eje, avance desde el hombro, paso por el codo y por la muñeca."""
    S, E, W = [V((MIEMBROS[n][0] * s, MIEMBROS[n][1], MIEMBROS[n][2])) for n in ("Arm", "ForeArm", "Hand")]
    d1, d2 = unit(E - S), unit(W - E)
    d = np.minimum(dist_seg(P, S, E)[0], dist_seg(P, E, W)[0])
    h = (P - S) @ d1
    codo = suave((P - E) @ unit(d1 + d2), -0.016, 0.022)
    muneca = suave((P - W) @ d2, -0.010, 0.012)
    return d, h, codo, muneca


def cadena_brazo(pw, idx, P, s, fac):
    """Reparte `fac` (por vértice) entre hombro, brazo, antebrazo y mano."""
    lado = "Left" if s > 0 else "Right"
    _, h, codo, mano = brazo(P, s)
    arm = suave(h, -0.022, 0.034)
    pw.pon(idx, lado + "Shoulder", fac * (1 - arm) * 0.75)
    pw.pon(idx, "Spine2", fac * (1 - arm) * 0.25)
    pw.pon(idx, lado + "Arm", fac * arm * (1 - codo))
    pw.pon(idx, lado + "ForeArm", fac * arm * codo * (1 - mano))
    pw.pon(idx, lado + "Hand", fac * arm * codo * mano)


def z_cabeza(pw, idx, P):
    y, z = P[:, 1], P[:, 2]
    cab = suave(z, 0.702, 0.742)
    delante = suave(-y, 0.055, 0.085) * suave(z, 0.688, 0.708)     # barbilla, perilla y dientes van con la cabeza
    cab = np.maximum(cab, delante)
    esp = (1 - suave(z, 0.668, 0.704)) * (1 - cab)
    pw.pon(idx, "Head", cab)
    pw.pon(idx, "Spine2", esp)
    pw.pon(idx, "Neck", np.clip(1 - cab - esp, 0, 1))


def z_tronco(pw, idx, P):
    """Camisa (con mangas), tirantes, botones."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    rx = np.interp(z, [.47, .515, .553, .61, .665, .69, .705], [.062, .064, .0835, .078, .068, .050, .036])
    cy = np.interp(z, [.47, .55, .61, .70], [-.028, -.027, -.018, 0])
    ry = np.interp(z, [.47, .553, .61, .665, .705], [.050, .0655, .061, .046, .033])
    k = np.sqrt((x / rx) ** 2 + ((y - cy) / ry) ** 2)
    d_cuerpo = (k - 1) * np.minimum(rx, ry)
    tz = tronco_z(z)
    resto = np.ones(len(P))
    for s in (1, -1):
        d, h, _, _ = brazo(P, s)
        a = suave(d_cuerpo - (d - 0.034), -0.018, 0.018) * suave(h, -0.030, 0.020) * suave(x * s, 0.035, 0.075)
        cadena_brazo(pw, idx, P, s, a)
        hombro = (1 - a) * suave(x * s, 0.035, 0.085) * suave(z, 0.610, 0.670) * 0.6
        pw.pon(idx, ("Left" if s > 0 else "Right") + "Shoulder", hombro)
        resto = resto - a - hombro
    for n, w in tz.items():
        pw.pon(idx, n, np.clip(resto, 0, 1) * w)


def z_brazo(pw, idx, P):
    for s in (1, -1):
        m = (P[:, 0] * s) > 0
        cadena_brazo(pw, idx[m], P[m], s, np.ones(int(m.sum())))


def z_capa(pw, idx, P):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    ax = np.abs(x)
    tz = tronco_z(z - 0.012)
    cuello = suave(z, 0.690, 0.735) * (1 - suave(ax, 0.05, 0.09)) * 0.35
    resto = 1 - cuello
    pw.pon(idx, "Neck", cuello)
    for s in (1, -1):
        lado = "Left" if s > 0 else "Right"
        d, h, _, _ = brazo(P, s)
        m = (x * s) > 0
        arm = 0.72 * (1 - suave(d, 0.030, 0.075)) * suave(h, -0.012, 0.055) * suave(x * s, 0.055, 0.105) * m
        hom = 0.65 * suave(x * s, 0.035, 0.100) * suave(z, 0.585, 0.660) * (1 - arm) * m
        pw.pon(idx, lado + "Arm", resto * arm)
        pw.pon(idx, lado + "Shoulder", resto * hom)
        resto = resto * (1 - arm - hom)
    for n, w in tz.items():
        pw.pon(idx, n, resto * w)


def piernas_abajo(pw, idx, P, s, fac):
    """Muslo / espinilla / pie a partir de la rodilla y el tobillo (lo comparten pantalón, vendas y zapato)."""
    lado = "Left" if s > 0 else "Right"
    H, K, T_ = [V((MIEMBROS[n][0] * s, MIEMBROS[n][1], MIEMBROS[n][2])) for n in ("UpLeg", "Leg", "Foot")]
    baja = suave((P - K) @ unit(unit(K - H) + unit(T_ - K)), -0.022, 0.022)
    pie = 1 - suave(P[:, 2], 0.058, 0.098)
    pw.pon(idx, lado + "UpLeg", fac * (1 - baja))
    pw.pon(idx, lado + "Leg", fac * baja * (1 - pie))
    pw.pon(idx, lado + "Foot", fac * baja * pie)


def muslo_frac(P):
    """Cuánto del pantalón a esta altura va con los muslos (el resto, Hips)."""
    x, z = P[:, 0], P[:, 2]
    leg = 1 - suave(z, 0.335, 0.435)
    centro = 0.45 + 0.55 * suave(np.abs(x), 0.004, 0.045)
    return leg * np.where(z > 0.33, centro, 1.0)


def z_pantalon(pw, idx, P, escala=1.0):
    izq = suave(P[:, 0], -0.016, 0.016)
    leg = muslo_frac(P) * escala
    pw.pon(idx, "Hips", 1 - leg)
    piernas_abajo(pw, idx, P, 1, leg * izq)
    piernas_abajo(pw, idx, P, -1, leg * (1 - izq))


def z_caida(pw, idx, P):
    """Caídas de la faja: de la pelvis, con algo del muslo para que no las atraviese."""
    izq = suave(P[:, 0], -0.030, 0.040)
    w = 0.60 * (1 - suave(P[:, 2], 0.310, 0.455))
    pw.pon(idx, "Hips", 1 - w)
    pw.pon(idx, "LeftUpLeg", w * izq)
    pw.pon(idx, "RightUpLeg", w * (1 - izq))


def z_caida_atras(pw, idx, P):
    """Caída trasera, ceñida: sigue un poco al muslo a la altura de la nalga y la cola cae con la pelvis, para que al
    agacharse no se meta entre las piernas."""
    z = P[:, 2]
    izq = suave(P[:, 0], -0.045, 0.045)
    w = 0.30 * suave(z, 0.270, 0.360) * (1 - suave(z, 0.385, 0.450))
    pw.pon(idx, "Hips", 1 - w)
    pw.pon(idx, "LeftUpLeg", w * izq)
    pw.pon(idx, "RightUpLeg", w * (1 - izq))


def z_cadera_rigida(pw, idx, P):
    pw.pon(idx, "Hips", np.ones(len(P)))


def z_pierna(pw, idx, P):
    for s in (1, -1):
        m = (P[:, 0] * s) > 0
        piernas_abajo(pw, idx[m], P[m], s, np.ones(int(m.sum())))


def z_pie(pw, idx, P):
    for s in (1, -1):
        m = (P[:, 0] * s) > 0
        Q, j = P[m], idx[m]
        lado = "Left" if s > 0 else "Right"
        B = V((MIEMBROS["ToeBase"][0] * s, MIEMBROS["ToeBase"][1], MIEMBROS["ToeBase"][2]))
        F = V((MIEMBROS["Toe_End"][0] * s, MIEMBROS["Toe_End"][1], B[2]))
        punta = suave((Q - B) @ unit(F - B), -0.014, 0.016)
        cana = suave(Q[:, 2], 0.058, 0.098)
        pw.pon(j, lado + "ToeBase", punta * (1 - cana))
        pw.pon(j, lado + "Foot", (1 - punta) * (1 - cana))
        pw.pon(j, lado + "Leg", cana)


def z_mano(pw, idx, P, dedos):
    for s in (1, -1):
        m = (P[:, 0] * s) > 0
        Q, j = P[m].copy(), idx[m]
        lado = "Left" if s > 0 else "Right"
        Q[:, 0] *= s                     # se calcula todo como mano izquierda
        W = V(MIEMBROS["Hand"])
        E = V(MIEMBROS["ForeArm"])
        etiquetas, D = [], []
        for d, c in dedos.items():
            if d != "Thumb":            # metacarpos = palma
                etiquetas.append(("", 0))
                D.append(dist_seg(Q, W, W + (c[0] - W) * 0.86)[0] - 0.0115)
            for i in range(3):
                etiquetas.append((d, i))
                D.append(dist_seg(Q, c[i], c[i + 1])[0] - RADIO_DEDO[d])
        gana = np.argmin(np.stack(D), 0) if len(Q) else np.zeros(0, int)
        dedo = np.array([etiquetas[g][0] for g in gana])
        antebrazo = 1 - suave((Q - W) @ unit(W - E), -0.010, 0.014)
        pw.pon(j, lado + "ForeArm", antebrazo)
        libre = 1 - antebrazo
        pw.pon(j[dedo == ""], lado + "Hand", libre[dedo == ""])
        for d, c in dedos.items():
            k = dedo == d
            if not k.any():
                continue
            q, f = Q[k], libre[k]
            t1, t2, t3 = unit(c[1] - c[0]), unit(c[2] - c[1]), unit(c[3] - c[2])
            r = (0.0085, 0.0062, 0.0052) if d != "Thumb" else (0.013, 0.008, 0.0065)
            a = suave((q - c[0]) @ t1, -r[0], r[0])
            b = suave((q - c[1]) @ unit(t1 + t2), -r[1], r[1])
            cc = suave((q - c[2]) @ unit(t2 + t3), -r[2], r[2])
            pre = lado + "Hand" + d
            pw.pon(j[k], lado + "Hand", f * (1 - a))
            pw.pon(j[k], pre + "1", f * a * (1 - b))
            pw.pon(j[k], pre + "2", f * a * b * (1 - cc))
            pw.pon(j[k], pre + "3", f * a * b * cc)


# ------------------------------------------------------------------ topología
def aristas(me):
    e = np.empty(len(me.edges) * 2, np.int32)
    me.edges.foreach_get("vertices", e)
    return e.reshape(-1, 2)


def componentes(n, e):
    r = np.arange(n)
    while True:
        m = r.copy()
        np.minimum.at(m, e[:, 0], r[e[:, 1]])
        np.minimum.at(m, e[:, 1], r[e[:, 0]])
        m = m[m]
        if (m == r).all():
            return r
        r = m


def suavizar_pesos(W, e, co, pasos, mascara):
    """Media con los vecinos (soldando por posición) solo donde `mascara`."""
    _, sold = np.unique(np.round(co, 5), axis=0, return_inverse=True)
    sold = sold.ravel()
    n = sold.max() + 1
    ee = sold[e]
    cuenta = np.bincount(np.concatenate([ee[:, 0], ee[:, 1]]), minlength=n).astype(float)
    rep = np.bincount(sold, minlength=n).astype(float)
    for _ in range(pasos):
        S = np.zeros((n, W.shape[1]))
        np.add.at(S, sold, W)
        S /= rep[:, None]
        A = np.zeros_like(S)
        np.add.at(A, ee[:, 0], S[ee[:, 1]])
        np.add.at(A, ee[:, 1], S[ee[:, 0]])
        A = A / np.maximum(cuenta, 1)[:, None]
        nuevo = 0.5 * S + 0.5 * np.where(cuenta[:, None] > 0, A, S)
        W = np.where(mascara[:, None], nuevo[sold], W)
    return W


def zona_base(z):
    z = z.lower()
    for k in ("cabeza", "gorro", "pelo", "oreja", "tronco", "capa", "brazo", "mano", "cadera", "pierna", "pie"):
        if z.startswith(k):
            return k
    raise ValueError("zona desconocida: " + z)


def zonas_de(ob):
    n = len(ob.data.vertices)
    grupos = {g.index: g.name[5:] for g in ob.vertex_groups if g.name.startswith("zona:")}
    z = np.array([ob.get("zona", "")] * n, dtype=object)
    if grupos:
        mejor = np.zeros(n)
        for v in ob.data.vertices:
            for g in v.groups:
                if g.group in grupos and g.weight > mejor[v.index]:
                    mejor[v.index], z[v.index] = g.weight, grupos[g.group]
    if (z == "").any():
        raise ValueError("%s: %d vértices sin zona" % (ob.name, int((z == "").sum())))
    return np.array([zona_base(x) for x in z])


PELO = ("pelo", "flequillo", "patillas", "melena", "borla", "gorro", "remiendo_gorro", "ribete_gorro")


def piezas_de(ob):
    """Nombre de la pieza esculpida de cada vértice, en minúsculas."""
    res = np.array([ob.name.lower()] * len(ob.data.vertices), dtype=object)
    grupos = {g.index: g.name[6:].lower() for g in ob.vertex_groups if g.name.startswith("pieza:")}
    if grupos:
        for v in ob.data.vertices:
            for g in v.groups:
                if g.group in grupos:
                    res[v.index] = grupos[g.group]
    return res


def tipo_cadera(nombre, co, comp):
    """Qué es cada isla de la zona cadera: por el nombre del objeto y, si no dice nada, por su forma."""
    n = nombre.lower()
    res = np.empty(len(co), dtype=object)
    for clave, tipo in (("pantalon", "pantalon"), ("caida_detras", "caida_atras"), ("hebras_detras", "caida_atras"),
                        ("caida", "caida"), ("hebras", "caida"), ("faldon", "faldon"),
                        ("funda", "rigida"), ("correa", "rigida"), ("faja", "rigida"), ("nudo", "rigida"), ("mango", "rigida")):
        if clave in n:
            res[:] = tipo
            return res
    for c in np.unique(comp):
        k = comp == c
        q = co[k]
        mn, mx = q.min(0), q.max(0)
        if mn[2] < 0.30 and max(abs(mn[0]), abs(mx[0])) > 0.09:
            res[k] = "pantalon"
        elif mn[2] < 0.33 and max(abs(mn[0]), abs(mx[0])) < 0.065:
            res[k] = "caida"
        elif mn[2] < 0.40 and mx[0] - mn[0] > 0.075:
            res[k] = "faldon"
        else:
            res[k] = "rigida"
    return res


def area_islas(me, co, comp):
    me.calc_loop_triangles()
    t = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get("vertices", t)
    t = t.reshape(-1, 3)
    a = 0.5 * np.linalg.norm(np.cross(co[t[:, 1]] - co[t[:, 0]], co[t[:, 2]] - co[t[:, 0]]), axis=1)
    tot = {}
    for c, x in zip(comp[t[:, 0]], a):
        tot[c] = tot.get(c, 0.0) + x
    return tot, t


def calcular(objs, huesos, dedos):
    datos = []
    for ob in objs:
        co = coords(ob)
        Z = zonas_de(ob)
        e = aristas(ob.data)
        comp = componentes(len(co), e)
        pw = Pesos(len(co), huesos)
        sub = Z.astype(object)
        piezas = piezas_de(ob)
        k = Z == "cadera"
        for pieza in set(piezas[k].tolist()):
            m = k & (piezas == pieza)
            sub[m] = tipo_cadera(pieza, co[m], comp[m])
        for pieza in set(piezas[Z == "cabeza"].tolist()):      # el pelo no se reparte con el cuello: rígido a Head
            if pieza.startswith(PELO):
                sub[(Z == "cabeza") & (piezas == pieza)] = "pelo"
        for z in set(sub.tolist()):
            idx = np.where(sub == z)[0]
            P = co[idx]
            if z in ("cabeza",):
                z_cabeza(pw, idx, P)
            elif z in ("gorro", "pelo", "oreja"):
                pw.pon(idx, "Head", 1.0)
            elif z == "tronco":
                z_tronco(pw, idx, P)
            elif z == "brazo":
                z_brazo(pw, idx, P)
            elif z == "mano":
                z_mano(pw, idx, P, dedos)
            elif z == "capa":
                z_capa(pw, idx, P)
            elif z == "pantalon":
                z_pantalon(pw, idx, P)
            elif z == "faldon":
                z_pantalon(pw, idx, P, 0.88)
            elif z == "caida":
                z_caida(pw, idx, P)
            elif z == "caida_atras":
                z_caida_atras(pw, idx, P)
            elif z == "rigida":
                z_cadera_rigida(pw, idx, P)
            elif z == "pierna":
                z_pierna(pw, idx, P)
            elif z == "pie":
                z_pie(pw, idx, P)
        if (Z == "mano").any():
            pw.W = suavizar_pesos(pw.W, e, co, 3, Z == "mano")
        datos.append({"ob": ob, "co": co, "Z": Z, "sub": sub, "comp": comp, "W": pw.W})
    todo = np.concatenate([d["sub"] for d in datos])
    print("REPARTO " + " ".join("%s=%d" % (z, int((todo == z).sum())) for z in sorted(set(todo.tolist()))))
    copiar_sobre_tela(datos)
    return datos


def copiar_sobre_tela(datos):
    """Bordados, remiendos, puntadas, broche, bolsillos...: copian el peso exacto del punto de tela sobre el que van."""
    for zonas, minimo in ((("capa",), 0.0040), (("faldon",), 0.0040)):
        vs, tris, W, grandes = [], [], [], []
        base_i = 0
        for d in datos:
            tot, t = area_islas(d["ob"].data, d["co"], d["comp"])
            es = np.isin(d["sub"], zonas)
            gr = {c for c, a in tot.items() if a >= minimo}
            g = es & np.isin(d["comp"], list(gr))
            grandes.append(g)
            m = g[t[:, 0]]
            if m.any():
                vs.append(d["co"])
                W.append(d["W"])
                tris.append(t[m] + base_i)
                base_i += len(d["co"])
        if not vs:
            continue
        vs, W, tris = np.vstack(vs), np.vstack(W), np.vstack(tris).tolist()
        bvh = BVHTree.FromPolygons([Vector(v) for v in vs], tris, all_triangles=True)
        copiados = 0
        for d, g in zip(datos, grandes):
            for i in np.where(np.isin(d["sub"], zonas) & ~g)[0]:
                p, _, cara, dist = bvh.find_nearest(Vector(d["co"][i]))
                if cara is None or dist > 0.012:
                    continue
                t = tris[cara]
                f = poly_3d_calc([Vector(vs[k]) for k in t], p)
                d["W"][i] = sum(max(x, 0.0) * W[k] for k, x in zip(t, f))
                copiados += 1
        print("COPIADOS sobre %s: %d vértices" % (zonas[0], copiados))


def aplicar(d, ao, huesos):
    ob, W = d["ob"], d["W"].copy()
    orden = np.argsort(-W, axis=1)[:, :4]
    top = np.take_along_axis(W, orden, 1)
    top[top < 0.008] = 0
    tot = top.sum(1)
    if (tot <= 1e-6).any():
        raise ValueError("%s: %d vértices sin peso" % (ob.name, int((tot <= 1e-6).sum())))
    top = top / tot[:, None]
    ob.vertex_groups.clear()
    grupos = {}
    for j, n in enumerate(huesos):
        m = (orden == j) & (top > 0)
        if not m.any():
            continue
        g = ob.vertex_groups.new(name=PRE + n)
        filas, cols = np.nonzero(m)
        for i, w in zip(filas.tolist(), top[filas, cols].tolist()):
            g.add([i], w, "REPLACE")
    ob.parent = ao
    ob.matrix_parent_inverse = Matrix.Identity(4)
    md = ob.modifiers.new("Armature", "ARMATURE")
    md.object = ao
    return int((top > 0).sum(1).max())


def juntar(obs, nombre):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    obs[0].name = obs[0].data.name = nombre
    if obs[0].data.validate(verbose=True):
        print("AVISO malla %s corregida por validate()" % nombre)
    ca = obs[0].data.color_attributes
    if "Col" in ca:
        ca.active_color_name = "Col"
        ca.render_color_index = ca.find("Col")
    return obs[0]


def hacer_rig():
    ruta = PROV if ("prov" in ARGS or not os.path.exists(FINAL)) else FINAL
    print("ENTRADA", ruta)
    bpy.ops.wm.open_mainfile(filepath=ruta)
    for o in list(bpy.data.objects):
        if o.type != "MESH" or o.get("pelusa"):
            bpy.data.objects.remove(o, do_unlink=True)
    objs = list(bpy.data.objects)
    for o in objs:
        if o.name not in bpy.context.scene.collection.all_objects:
            bpy.context.scene.collection.objects.link(o)
        o.hide_set(False)
        o.hide_render = False
        if o.data.users > 1:
            o.data = o.data.copy()
        M = o.matrix_world.copy()
        o.parent = None
        o.data.transform(M)
        o.matrix_world = Matrix.Identity(4)
        for m in list(o.modifiers):
            o.modifiers.remove(m)
    huesos_don = leer_donante()
    nombres = [n.split(":", 1)[-1] if ":" in n else n.split("_", 1)[1] for n in huesos_don]
    cos = [(coords(o), zonas_de(o)) for o in objs]
    brazos = np.vstack([co[np.isin(z, ("mano", "brazo"))] for co, z in cos])
    medir_muneca(brazos[brazos[:, 0] > 0])
    manos = np.vstack([co[z == "mano"] for co, z in cos])
    dedos = medir_dedos(manos[manos[:, 0] > 0])
    pos = posiciones(dedos)
    faltan = set(nombres) - set(pos)
    assert not faltan, "huesos sin posición: %s" % faltan
    datos = calcular(objs, nombres, dedos)
    ao = crear_armadura(huesos_don, pos)
    influencias = max(aplicar(d, ao, nombres) for d in datos)
    mangos = [o for o in objs if "mango" in o.name.lower()]
    cuerpo = [o for o in objs if o not in mangos]
    cuerpo = juntar(cuerpo, "GoblinAsesino")
    if mangos:
        juntar(mangos, "Mangos_funda")
    else:
        print("AVISO no hay mangos de funda separados")
    print("MALLA %d vértices, %d caras, influencias máx. %d, huesos %d" % (
        len(cuerpo.data.vertices), len(cuerpo.data.polygons), influencias, len(ao.data.bones)))
    for n in sorted(pos, key=lambda n: nombres.index(n)):
        if not n.startswith("Right"):
            print("ART %-18s %.4f %.4f %.4f" % (n, *pos[n]))
    os.makedirs(TMP, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=RIGADO, compress=False)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_animations=False, export_skins=True,
                              export_yup=True)
    print("GLB", GLB, "%.1f MB" % (os.path.getsize(GLB) / 1e6))


# ================================================================== poses
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def ambos(hueso, eje, g, espejo=False):
    return {"Left" + hueso: [(eje, g)], "Right" + hueso: [(eje, -g if espejo else g)]}


def dedos_cerrados(g=55, pulgar=30):
    p = {}
    for lado in ("Left", "Right"):
        for d in ("Index", "Middle", "Ring", "Pinky"):
            for i in (1, 2, 3):
                p["%sHand%s%d" % (lado, d, i)] = [("local", g)]
        for i in (2, 3):
            p["%sHandThumb%d" % (lado, i)] = [("local", pulgar)]
    return p


def poses():
    return {
        "reposo": ({}, 0.0),
        "puno": (dedos_cerrados(), 0.0),
        "puno40": (dedos_cerrados(40, 25), 0.0),
        "frente": ({**ambos("Arm", X, -80), **dedos_cerrados()}, 0.0),
        "arriba": ({"LeftArm": [(Y, -125)], "LeftShoulder": [(Y, -18)], "RightArm": [(X, -130)], "RightForeArm": [(X, -40)]}, 0.0),
        "codo": ({**ambos("Arm", X, -20), **ambos("ForeArm", X, -100)}, 0.0),
        "sentadilla": ({**ambos("UpLeg", X, -80), **ambos("Leg", X, 105), **ambos("Foot", X, -25), "Spine": [(X, 12)], "Spine2": [(X, 10)]}, -0.13),
        "zancada": ({"LeftUpLeg": [(X, -55)], "LeftLeg": [(X, 45)], "RightUpLeg": [(X, 35)], "RightLeg": [(X, 25)], "RightFoot": [(X, -30)],
                     "RightToeBase": [(X, -35)], "LeftArm": [(X, 35)], "RightArm": [(X, -45)]}, -0.035),
        "cabeza": ({"Neck": [(Z, 20), (X, -10)], "Head": [(Z, 45)]}, 0.0),
        "inclinado": ({"Spine": [(X, 18)], "Spine1": [(X, 16)], "Spine2": [(X, 14)], "Neck": [(X, -15)], "Head": [(X, -20)]}, 0.0),
    }


VISTAS = {"reposo": (0, 90, 40, 180), "cabeza": (0, 40, -40, 150), "sentadilla": (0, 90, 40, 180), "arriba": (0, 90, 40, 150)}


def posar(ao, pose, baja):
    for pb in ao.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    for n, giros in pose.items():
        pb = ao.pose.bones[PRE + n]
        R = pb.bone.matrix_local.to_quaternion()
        q = Quaternion()
        for eje, g in giros:
            if eje == "local":
                q = q @ Quaternion((1, 0, 0), math.radians(g))
            else:
                q = (R.inverted() @ Quaternion(eje, math.radians(g)) @ R) @ q
        pb.rotation_quaternion = q
    hips = ao.pose.bones[PRE + "Hips"]
    hips.location = hips.bone.matrix_local.to_3x3().inverted() @ Vector((0, 0, baja))
    bpy.context.view_layer.update()


def camara(objetivo, az, el, ancho, w, h):
    sc = bpy.context.scene
    cam = sc.camera
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = Vector(objetivo) + d * 4
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = ancho * max(1.0, h / w)
    sc.render.resolution_x, sc.render.resolution_y = w, h


def pintar_png(ruta, filas):
    tiras = [np.hstack(f) for f in filas[::-1]]
    ancho = max(t.shape[1] for t in tiras)
    img = np.vstack([np.pad(t, ((0, 0), (0, ancho - t.shape[1]), (0, 0)), constant_values=1.0) for t in tiras])
    h, w = img.shape[:2]
    b = bpy.data.images.new("hoja", w, h, alpha=True)
    b.pixels.foreach_set(img.astype(np.float32).ravel())
    b.filepath_raw, b.file_format = ruta, "PNG"
    b.save()


def foto():
    ruta = os.path.join(TMP, "_f%d.png" % os.getpid())
    bpy.context.scene.render.filepath = ruta
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(ruta, check_existing=False)
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    os.remove(ruta)
    return a.reshape(h, w, 4)


def hacer_poses(cuales):
    bpy.ops.wm.open_mainfile(filepath=RIGADO)
    ao = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    sc = bpy.context.scene
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light = "STUDIO"
    hay_tex = any(n.type == "TEX_IMAGE" for m in bpy.data.materials if m.node_tree for n in m.node_tree.nodes)
    sh.color_type = "TEXTURE" if hay_tex else "VERTEX"
    sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sc.render.film_transparent = False
    sc.world = sc.world or bpy.data.worlds.new("w")
    sh.background_type = "VIEWPORT"
    sh.background_color = (0.62, 0.62, 0.64)
    sc.view_settings.view_transform = "Standard"
    todas = poses()
    for n in (list(todas) if cuales == ["todas"] else cuales):
        pose, baja = todas[n]
        posar(ao, pose, baja)
        fila = []
        for az in VISTAS.get(n, (0, 90, 40)):
            camara((0, -0.02, 0.50 + baja / 2), az, 8, 1.06 if n != "arriba" else 1.16, 560, 760)
            fila.append(foto())
        filas = [fila]
        if n.startswith("puno") or n == "reposo":     # primeros planos de la mano izquierda
            manos = []
            for az, el in ((0, 5), (90, 5), (-90, 0), (-35, -25)):
                camara((0.205, -0.02, 0.37), az, el, 0.19, 420, 420)
                if az == -90:           # desde dentro: se esconde lo que tapa recortando la cámara justo por la mano
                    cam.data.clip_start = 4 - 0.075
                manos.append(foto())
                cam.data.clip_start = 0.1
            filas.append(manos)
        if n == "arriba":       # primer plano del hombro: ahí la capa puede abrir hueco
            hombros = []
            for az, el in ((0, 5), (45, 10), (90, 5), (150, 15)):
                camara((0.085, -0.01, 0.645), az, el, 0.30, 420, 420)
                hombros.append(foto())
            filas.append(hombros)
        pintar_png(os.path.join(CAPT, "rig_pose_%s.png" % n), filas)
        print("POSE", n)


# ================================================================== principal
os.makedirs(TMP, exist_ok=True)
if "prov" in ARGS and ("soloprov" in ARGS or not os.path.exists(PROV) or "rehacer" in ARGS):
    hacer_prov()
if "rig" in ARGS:
    if not os.path.exists(FINAL) and not os.path.exists(PROV):
        hacer_prov()
    hacer_rig()
for a in ARGS:
    if a.startswith("poses:"):
        hacer_poses(a[6:].split(","))
