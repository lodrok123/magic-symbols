# -*- coding: utf-8 -*-
"""Esqueleto del guerrero de la tapadera: los 28 huesos de goblin_warrior_chibi (mismos nombres, jerarquía y ejes de reposo)
colocados en la anatomía nueva, más dedos; pesos como función de la posición; los 13 clips traducidos.

    lanzar.ps1 herramientas\\blender\\guerrero_tapadera\\rig.py -Argumentos "rig [borrador]"
    lanzar.ps1 herramientas\\blender\\guerrero_tapadera\\rig.py -Argumentos "poses [borrador]"   (o poses:idle,die)

Entrada: juego/cuerpo_bajo.blend (de hornear.py) y arte/modelos/goblin_warrior_chibi.glb (solo lectura).
Salida: juego/goblin_tapadero.glb y juego/hojas/postura_<nombre>.png.
"""
import fnmatch
import json
import math
import os
import sys

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.path.insert(0, os.path.join(AQUI, "..", "comun"))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Euler, Matrix, Vector, Quaternion  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
from mathutils.interpolate import poly_3d_calc  # noqa: E402
from bulto import ART, F, EX  # noqa: E402
import brazos as B  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
BORRADOR = "borrador" in ARGS
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
JUEGO = os.path.join(RAIZ, "output", "guerrero_tapadera", "juego")
if BORRADOR:
    JUEGO = os.path.join(JUEGO, "_borrador")
HOJAS = os.path.join(JUEGO, "hojas")
RIGADO = os.path.join(JUEGO, "_cache", "rigado.blend")
GLB = os.path.join(JUEGO, "goblin_tapadero.glb")
DONANTE = os.path.join(RAIZ, "arte", "modelos", "goblin_warrior_chibi.glb")
PRE = "mixamorig:"
FPS = 30
DEDOS = {"Index": "indice", "Middle": "medio", "Ring": "anular"}
# puño cerrado: pulgar derecho (grados XYZ de Thumb1..3, buscados con la guarda delante: se cierra sobre los dedos, bajo el
# disco) y cuánto sube la espada por su eje para que la mano quede hacia el pomo
PUNO_PULGAR = ((22.8, 64.2, -69.1), (-28.3, 70.0, 59.6), (-35.6, -33.2, 28.4))
ESPADA_SUBE = -0.0016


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


def coords(ob):
    co = np.empty(len(ob.data.vertices) * 3, np.float32)
    ob.data.vertices.foreach_get("co", co)
    return co.reshape(-1, 3).astype(np.float64)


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


# ================================================================== articulaciones (lado izquierdo, +X)
def centro_seccion(P, c, eje, radio, tope=0.035, nombre=""):
    """Lleva el punto c al centro de la sección de la malla P perpendicular a `eje`."""
    c, t = V(c), unit(V(eje))
    r = P - c
    h = r @ t
    lat = np.linalg.norm(r - t[None] * h[:, None], axis=1)
    corte = r[(np.abs(h) < 0.008) & (lat < radio)]
    if len(corte) < 10:
        print("AVISO %s sin sección en la malla: se queda en la medida de la ficha" % nombre)
        return c
    e1 = unit(np.cross(t, (0.0, 1.0, 0.0)))
    e2 = np.cross(t, e1)
    off = np.zeros(3)
    for e in (e1, e2):
        q = corte @ e
        off += e * (np.percentile(q, 3) + np.percentile(q, 97)) / 2
    n = np.linalg.norm(off)
    if n > tope:
        off *= tope / n
    print("ART medida %-8s corrección %.4f -> %s" % (nombre, np.linalg.norm(off), np.round(c + off, 4).tolist()))
    return c + off


def camino_dedo(clave):
    puntos = (B.DEDOS[clave][0] if clave in B.DEDOS else B.PULGAR[0])
    return [V(B.P(*q)) for q in puntos]


def articulaciones(mallas):
    """Posición de cada hueso (lado izquierdo y eje). `mallas`: {nombre: vértices}."""
    brazo = np.vstack([co for n, co in mallas.items() if n.startswith("bra_")])
    brazo = brazo[brazo[:, 0] > 0]
    pierna = np.vstack([co for n, co in mallas.items() if n == "pie_piel" or n.startswith(("pie_venda", "pie_cuero", "pie_tira"))])
    pierna = pierna[pierna[:, 0] > 0]
    hombro, codo = V(ART["hombro"]), V(ART["codo"])
    muneca = V(B.P(200.75, 471.75, -0.036))  # corte de abajo de la segunda venda
    muneca = centro_seccion(brazo, muneca, muneca - codo, 0.085, nombre="muñeca")
    codo = centro_seccion(brazo, codo, unit(codo - hombro) + unit(muneca - codo), 0.11, nombre="codo")
    # fijos desde el 28/12/2026: el centro medido cambia con lo que lleven las vendas por dentro, y 2 mm en el codo meten la hoja en el cuello al dar el tajo
    codo, muneca = V((0.37112, 0.0098, 0.91194)), V((0.4924, -0.03634, 0.77291))
    muslo, rodilla, tobillo = V(ART["muslo"]), V(ART["rodilla"]), V(ART["tobillo"])
    rodilla = centro_seccion(pierna, rodilla, tobillo - muslo, 0.14, nombre="rodilla")
    tobillo = centro_seccion(pierna, tobillo, (0.0, 0.0, 1.0), 0.14, nombre="tobillo")
    zc = muslo[2] + 0.06
    zn = 1.140
    p = {
        "Hips": V((0, 0.0, zc)), "Spine": V((0, 0.0, zc + 0.27 * (zn - zc))), "Spine1": V((0, 0.0, zc + 0.54 * (zn - zc))),
        "Spine2": V((0, 0.0, zc + 0.81 * (zn - zc))), "Neck": V((0, 0.0, zn)), "Head": V((0, -0.005, 1.215)),
        "HeadTop_End": V((0, -0.005, 1.690)), "headfront": V((0, -0.235, 1.300)),
        "Shoulder": V((0.075, hombro[1], hombro[2] - 0.01)), "Arm": hombro, "ForeArm": codo, "Hand": muneca,
        "UpLeg": muslo, "Leg": rodilla, "Foot": tobillo,
        "ToeBase": V(F(1030, 768, -0.105)), "Toe_End": V(F(1048, 776, -0.215)),
    }
    # punta de la mano (Middle4 del original): la punta del dedo medio
    p["HandMiddle4"] = camino_dedo("medio")[-1]
    for hueso, clave in list(DEDOS.items()) + [("Thumb", "pulgar")]:
        c = camino_dedo(clave)
        p["Hand%s1" % hueso], p["Hand%s2" % hueso], p["Hand%s3" % hueso] = c[0], c[1], c[2]
        p["Tip" + hueso] = c[4]
    return p


def posicion(art, n):
    """Posición 3D del hueso `n` (sin prefijo), con los dos lados."""
    for lado, s in (("Left", 1), ("Right", -1)):
        if n.startswith(lado):
            q = art[n[len(lado):]].copy()
            q[0] *= s
            return q
    return art[n].copy()


# ================================================================== donante y esqueleto
def leer_donante():
    bpy.context.scene.render.fps = FPS
    antes = set(bpy.data.objects)
    acciones_antes = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=DONANTE, bone_heuristic="BLENDER")
    nuevos = [o for o in bpy.data.objects if o not in antes]
    ao = next(o for o in nuevos if o.type == "ARMATURE")
    M = ao.matrix_world
    huesos = [(b.name, b.parent.name if b.parent else None, (M @ b.head_local).copy(), (M @ b.matrix_local).to_3x3().normalized())
              for b in ao.data.bones]
    assert len(huesos) == 28, "el donante tiene %d huesos" % len(huesos)
    acciones = sorted(set(bpy.data.actions) - acciones_antes, key=lambda a: a.name)
    return ao, nuevos, huesos, acciones


def base(y, z):
    """Matriz con Y = y y Z lo más cerca posible de z (girar en +X lleva Y hacia Z: el dedo cierra hacia z)."""
    y = Vector(y).normalized()
    z = Vector(z)
    z = (z - y * z.dot(y)).normalized()
    return Matrix((y.cross(z), y, z)).transposed()


def crear_armadura(huesos, art):
    arm = bpy.data.armatures.new("goblin_tapadero_Armature")
    ao = bpy.data.objects.new("goblin_tapadero_Armature", arm)
    bpy.context.scene.collection.objects.link(ao)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = ao
    ao.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    padres = {}

    def hueso(nombre, cabeza, R, largo):
        b = arm.edit_bones.new(nombre)
        b.head = Vector(cabeza)
        b.tail = Vector(cabeza) + R.col[1].normalized() * largo
        b.align_roll(R.col[2])
        return b

    for nombre, padre, _, R in huesos:
        n = nombre.split(":")[-1]
        largo = {"Hips": 0.09, "Head": 0.3, "Neck": 0.07, "Arm": 0.2, "ForeArm": 0.19, "UpLeg": 0.22, "Leg": 0.22}
        hueso(nombre, posicion(art, n), R, largo.get(n.replace("Left", "").replace("Right", ""), 0.06))
        padres[nombre] = padre
    for lado, s in (("Left", 1), ("Right", -1)):
        for d in ("Index", "Middle", "Ring", "Thumb"):
            for i in (1, 2, 3):
                a = posicion(art, "%sHand%s%d" % (lado, d, i))
                sig = posicion(art, "%sHand%s%d" % (lado, d, i + 1) if i < 3 else lado + "Tip" + d)
                if d == "Thumb":  # el pulgar cierra hacia los otros dedos
                    palma = posicion(art, lado + "HandIndex2") - a
                else:  # la palma mira al muslo y un poco atrás (brazos.py)
                    palma = V((-0.80 * s, 0.60, 0.0))
                nombre = PRE + "%sHand%s%d" % (lado, d, i)
                hueso(nombre, a, base(sig - a, palma), max(float(np.linalg.norm(sig - a)), 0.012))
                padres[nombre] = PRE + (lado + "Hand" if i == 1 else "%sHand%s%d" % (lado, d, i - 1))
    for n, p in padres.items():
        if p:
            arm.edit_bones[n].parent = arm.edit_bones[p]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ao


# ================================================================== pesos
class Pesos:
    def __init__(self, n, nombres):
        self.i = {x: k for k, x in enumerate(nombres)}
        self.W = np.zeros((n, len(nombres)))

    def pon(self, idx, hueso, w):
        self.W[idx, self.i[hueso]] += w


ART_H = {}  # se rellena al medir


def lados(P):
    """(signo, nombre, máscara) de cada lado."""
    return ((1, "Left", P[:, 0] >= 0), (-1, "Right", P[:, 0] < 0))


def pt(n, s):
    q = ART_H[n].copy()
    q[0] *= s
    return q


def tronco_z(z):
    zc, zn = ART_H["Hips"][2], ART_H["Neck"][2]
    a = suave(z, 0.790, 0.990)  # por debajo de la cuerda, todo cadera
    b = suave(z, zc + 0.54 * (zn - zc) - 0.05, zc + 0.54 * (zn - zc) + 0.11)
    c = suave(z, zc + 0.81 * (zn - zc) - 0.04, zc + 0.81 * (zn - zc) + 0.09)
    return {"Hips": 1 - a, "Spine": a * (1 - b), "Spine1": b * (1 - c), "Spine2": c}


def pon_tronco(pw, idx, P, fac):
    for n, w in tronco_z(P[:, 2]).items():
        pw.pon(idx, n, fac * w)


def cadena_brazo(pw, idx, P, s, fac, lado):
    """Reparte `fac` entre tronco, hombro, brazo, antebrazo y mano según por dónde cae cada punto a lo largo del brazo."""
    S, E, W = pt("Arm", s), pt("ForeArm", s), pt("Hand", s)
    d1, d2 = unit(E - S), unit(W - E)
    h = (P - S) @ d1
    arm = suave(h, -0.065, 0.095)
    # la rampa del codo queda por encima de la primera venda, que va rígida con el antebrazo
    codo = suave((P - E) @ unit(d1 + d2), -0.070, 0.028)
    mano = suave((P - W) @ d2, -0.008, 0.028)
    pw.pon(idx, lado + "Shoulder", fac * (1 - arm) * 0.65)
    pw.pon(idx, "Spine2", fac * (1 - arm) * 0.35)
    pw.pon(idx, lado + "Arm", fac * arm * (1 - codo))
    pw.pon(idx, lado + "ForeArm", fac * arm * codo * (1 - mano))
    pw.pon(idx, lado + "Hand", fac * arm * codo * mano)


def p_cuello(pw, idx, P):
    """Cuello y escote (las dos piezas usan lo mismo: no hay juntura al moverse)."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    cab = suave(z, 1.165, 1.235)
    cab = np.maximum(cab, suave(-y, 0.10, 0.15) * suave(z, 1.150, 1.185))  # barbilla
    cab = np.maximum(cab, suave(np.abs(x), 0.17, 0.23) * suave(z, 1.20, 1.23))  # raíz de las orejas
    bajo = (1 - suave(z, 1.090, 1.150)) * (1 - cab)
    pw.pon(idx, "Head", cab)
    pw.pon(idx, "Spine2", bajo)
    pw.pon(idx, "Neck", np.clip(1 - cab - bajo, 0, 1))


def p_chaleco(pw, idx, P):
    x, z = P[:, 0], P[:, 2]
    resto = np.ones(len(P))
    for s, lado, _ in lados(P):
        S = pt("Arm", s)
        d1 = unit(pt("ForeArm", s) - S)
        h = (P - S) @ d1
        d = np.linalg.norm(P - S - d1[None] * np.clip(h, 0, 0.2)[:, None], axis=1)
        m = (x * s) > 0
        hom = 0.40 * suave(x * s, 0.11, 0.23) * suave(z, 0.99, 1.09) * m
        arm = 0.08 * (1 - suave(d, 0.07, 0.15)) * suave(x * s, 0.17, 0.25) * m
        pw.pon(idx, lado + "Shoulder", hom * (1 - arm))
        pw.pon(idx, lado + "Arm", arm)
        resto -= hom * (1 - arm) + arm
    pon_tronco(pw, idx, P, np.clip(resto, 0, 1))


def p_camisa(pw, idx, P):
    x = P[:, 0]
    for s, lado, m in lados(P):
        Q, j = P[m], idx[m]
        S = pt("Arm", s)
        d1 = unit(pt("ForeArm", s) - S)
        h = (Q - S) @ d1
        d = np.linalg.norm(Q - S - d1[None] * np.clip(h, 0, 0.2)[:, None], axis=1)
        manga = suave(x[m] * s, 0.175, 0.265) * (1 - suave(d, 0.082, 0.125))  # solo lo que envuelve el brazo, no el costado
        cadena_brazo(pw, j, Q, s, manga, lado)
        hom = (1 - manga) * 0.5 * suave(x[m] * s, 0.11, 0.21) * suave(Q[:, 2], 0.99, 1.09)
        pw.pon(j, lado + "Shoulder", hom)
        pon_tronco(pw, j, Q, np.clip(1 - manga - hom, 0, 1))


def p_brazo(pw, idx, P, dedos=True):
    for s, lado, m in lados(P):
        Q, j = P[m], idx[m]
        if not len(Q):
            continue
        W, E = pt("Hand", s), pt("ForeArm", s)
        d2 = unit(W - E)
        h = (Q - W) @ d2
        en_mano = (h > 0.040) | (Q[:, 2] < W[2] - 0.040)  # el pulgar vuelve hacia dentro: casi no avanza por el antebrazo
        cadena_brazo(pw, j[~en_mano], Q[~en_mano], s, np.ones(int((~en_mano).sum())), lado)
        _p_mano(pw, j[en_mano], Q[en_mano], s, lado)


def _p_mano(pw, idx, P, s, lado):
    if not len(P):
        return
    W = pt("Hand", s)
    Q = P.copy()
    Q[:, 0] *= s  # se calcula como mano izquierda
    Wi = ART_H["Hand"]
    claves, D = [], []
    for d, clave in list(DEDOS.items()) + [("Thumb", "pulgar")]:
        c = camino_dedo(clave)
        radios = [B.u(r) for r in (B.DEDOS[clave][1] if clave in B.DEDOS else B.PULGAR[1])]
        if d != "Thumb":
            claves.append("")
            D.append(dist_seg(Q, Wi, Wi + (c[0] - Wi) * 0.9)[0] - 0.040)
        dist = np.min([dist_seg(Q, c[i], c[i + 1])[0] - radios[i] for i in range(4)], axis=0)
        claves.append(d)
        D.append(dist)
    D = np.stack(D)
    gana = np.argmin(D, 0)
    dedo = np.array([claves[g] for g in gana])
    pw.pon(idx[dedo == ""], lado + "Hand", 1.0)
    for d, clave in list(DEDOS.items()) + [("Thumb", "pulgar")]:
        k = dedo == d
        if not k.any():
            continue
        c = camino_dedo(clave)
        q = Q[k]
        t1, t2, t3 = unit(c[1] - c[0]), unit(c[2] - c[1]), unit(c[4] - c[2])
        a = suave((q - c[0]) @ t1, -0.028, 0.026)
        b = suave((q - c[1]) @ unit(t1 + t2), -0.018, 0.018)
        cc = suave((q - c[2]) @ unit(t2 + t3), -0.014, 0.014)
        pre = lado + "Hand" + d
        pw.pon(idx[k], lado + "Hand", 1 - a)
        pw.pon(idx[k], pre + "1", a * (1 - b))
        pw.pon(idx[k], pre + "2", a * b * (1 - cc))
        pw.pon(idx[k], pre + "3", a * b * cc)


def p_antebrazo(pw, idx, P):
    for s, lado, m in lados(P):
        pw.pon(idx[m], lado + "ForeArm", 1.0)


def frac_muslo(P):
    """Cuánto del pantalón (y de la piel de debajo) va con el muslo; el resto, cadera."""
    x, z = P[:, 0], P[:, 2]
    leg = 1 - suave(z, 0.500, 0.640)  # por debajo de la ingle, todo muslo
    leg = leg * (1 - 0.35 * suave(P[:, 1], 0.0, 0.18) * suave(z, 0.40, 0.60))  # el trasero cede a la cadera
    centro = 0.45 + 0.55 * suave(np.abs(x), 0.0, 0.075)
    return leg * (1 - (1 - centro) * suave(z, 0.455, 0.500))


def p_pantalon(pw, idx, P):
    izq = suave(P[:, 0], -0.035, 0.035)
    leg = frac_muslo(P)
    pw.pon(idx, "Hips", 1 - leg)
    for s, lado, peso in ((1, "Left", izq), (-1, "Right", 1 - izq)):
        H, K, T_ = pt("UpLeg", s), pt("Leg", s), pt("Foot", s)
        pw.pon(idx, lado + "UpLeg", leg * peso)  # la pernera entera va con el muslo: el bajo lo envuelve como en reposo


def p_pierna(pw, idx, P):
    """Piel de la pierna y del pie, correas y suela."""
    for s, lado, m in lados(P):
        Q, j = P[m], idx[m]
        H, K, T_ = pt("UpLeg", s), pt("Leg", s), pt("Foot", s)
        leg = frac_muslo(Q)
        # la rampa de la rodilla queda por encima de las vendas, que van rígidas con la espinilla
        baja = suave((Q - K) @ unit(unit(K - H) + unit(T_ - K)), -0.045, 0.025)
        pie = 1 - suave(Q[:, 2], 0.095, 0.150)
        Bz, Fz = pt("ToeBase", s), pt("Toe_End", s)
        d = Fz - Bz
        d[2] = 0
        punta = suave((Q - Bz) @ unit(d), -0.030, 0.030)
        pie = np.maximum(pie, punta)
        arriba = (1 - baja) * (1 - pie)
        pw.pon(j, "Hips", arriba * (1 - leg))
        pw.pon(j, lado + "UpLeg", arriba * leg)
        pw.pon(j, lado + "Leg", baja * (1 - pie))
        pw.pon(j, lado + "Foot", pie * (1 - punta))
        pw.pon(j, lado + "ToeBase", pie * punta)


def p_vendas_pierna(pw, idx, P, comp):
    """Cada venda de la espinilla es rígida con ella; las que bajan al pie, como la piel."""
    for c in np.unique(comp):
        k = comp == c
        if P[k][:, 2].min() > 0.10:
            for s, lado, m in lados(P[k].mean(0, keepdims=True)):
                if m.any():
                    pw.pon(idx[k], lado + "Leg", 1.0)
        else:
            p_pierna(pw, idx[k], P[k])


def p_faldon(pw, idx, P):
    z = P[:, 2]
    # cede por encima de la pernera: al menos tanto como el pantalón que tapa, y algo más arriba
    w = 0.90 * (1 - suave(z, 0.540, 0.740))
    w = w * (1 - 0.55 * suave(P[:, 1], -0.02, 0.12))  # por detrás cuelga más de la cadera
    izq = suave(P[:, 0], -0.07, 0.07)
    pw.pon(idx, "LeftUpLeg", w * izq)
    pw.pon(idx, "RightUpLeg", w * (1 - izq))
    pon_tronco(pw, idx, P, 1 - w)


def p_colgante(pw, idx, P):
    """Cabos y borlas: cuelgan de la cadera y ceden con el muslo."""
    w = 0.45 * (1 - suave(P[:, 2], 0.600, 0.780))
    izq = suave(P[:, 0], -0.05, 0.05)
    pw.pon(idx, "Hips", 1 - w)
    pw.pon(idx, "LeftUpLeg", w * izq)
    pw.pon(idx, "RightUpLeg", w * (1 - izq))


# patrón de pieza -> cómo se pesa. "copia" = toma el peso de la tela o piel que tiene debajo (segunda vuelta)
REGLAS = [
    ("cab_piel", "cuello"), ("cab_*", "cabeza"),
    ("tor_camisa", "camisa"), ("tor_chaleco", "chaleco"), ("tor_pano", "chaleco"), ("tor_solapa*", "chaleco"),
    ("tor_cuello", "chaleco"), ("tor_piel*", "cuello"), ("tor_faldon*", "faldon"), ("tor_cuerda*", "cadera"),
    ("tor_nudo*", "cadera"), ("tor_cabo*", "colgante"), ("tor_borla*", "colgante"),
    ("bra_piel*", "brazo"), ("bra_venda*", "antebrazo"), ("bra_cuero*", "antebrazo"),
    ("pie_pantalon", "pantalon"), ("pie_piel", "pierna"), ("pie_venda*", "vendas"), ("pie_tira*", "vendas"), ("pie_talonera", "pierna"), ("pie_cuero", "pierna"),
    ("pie_suela", "pierna"), ("pie_unas*", "pierna"),
    ("*", "copia"),
]
FUNCIONES = {
    "cabeza": lambda pw, i, P, c: pw.pon(i, "Head", 1.0),
    "cadera": lambda pw, i, P, c: pw.pon(i, "Hips", 1.0),
    "cuello": lambda pw, i, P, c: p_cuello(pw, i, P),
    "camisa": lambda pw, i, P, c: p_camisa(pw, i, P),
    "chaleco": lambda pw, i, P, c: p_chaleco(pw, i, P),
    "faldon": lambda pw, i, P, c: p_faldon(pw, i, P),
    "colgante": lambda pw, i, P, c: p_colgante(pw, i, P),
    "brazo": lambda pw, i, P, c: p_brazo(pw, i, P),
    "antebrazo": lambda pw, i, P, c: p_antebrazo(pw, i, P),
    "pantalon": lambda pw, i, P, c: p_pantalon(pw, i, P),
    "pierna": lambda pw, i, P, c: p_pierna(pw, i, P),
    "vendas": lambda pw, i, P, c: p_vendas_pierna(pw, i, P, c),
}
BASES_COPIA = ("tor_camisa", "tor_chaleco", "tor_pano", "tor_solapa*", "tor_faldon*", "pie_pantalon", "tor_cuerda")


def regla(nombre):
    return next(r for p, r in REGLAS if fnmatch.fnmatch(nombre, p))


def suavizar_pesos(W, e, co, pasos):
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
        A /= np.maximum(cuenta, 1)[:, None]
        W = (0.5 * S + 0.5 * np.where(cuenta[:, None] > 0, A, S))[sold]
    return W


def calcular(objs, nombres):
    datos = []
    for ob in objs:
        co = coords(ob)
        e = aristas(ob.data)
        pw = Pesos(len(co), nombres)
        r = regla(ob.name)
        if r != "copia":
            FUNCIONES[r](pw, np.arange(len(co)), co, componentes(len(co), e))
        datos.append({"ob": ob, "co": co, "e": e, "W": pw.W, "regla": r})
    # parches, puntadas, botón, grapas y piezas nuevas: el peso exacto del punto de tela sobre el que van
    bases = [d for d in datos if any(fnmatch.fnmatch(d["ob"].name, p) for p in BASES_COPIA)]
    todas = [d for d in datos if d["regla"] != "copia"]

    def arbol(ds):
        vs, tris, W, n0 = [], [], [], 0
        for d in ds:
            me = d["ob"].data
            me.calc_loop_triangles()
            t = np.empty(len(me.loop_triangles) * 3, np.int32)
            me.loop_triangles.foreach_get("vertices", t)
            vs.append(d["co"])
            W.append(d["W"])
            tris.append(t.reshape(-1, 3) + n0)
            n0 += len(d["co"])
        vs, tris = np.vstack(vs), np.vstack(tris)
        return BVHTree.FromPolygons(vs.tolist(), tris.tolist(), all_triangles=True), vs, tris, np.vstack(W)

    ab, at = arbol(bases), arbol(todas)
    for d in datos:
        if d["regla"] != "copia":
            continue
        comp = componentes(len(d["co"]), d["e"])
        for i, p in enumerate(d["co"]):
            for bvh, vs, tris, W in (ab, at):
                q, _, cara, dist = bvh.find_nearest(Vector(p))
                if dist < 0.035:
                    break
            t = tris[cara]
            f = poly_3d_calc([Vector(vs[k]) for k in t], q)
            d["W"][i] = sum(max(x, 0.0) * W[k] for k, x in zip(t, f))
        # el botón y cada puntada se mueven en bloque: no se estiran
        for c in np.unique(comp):
            k = comp == c
            if k.sum() and np.ptp(d["co"][k], axis=0).max() < 0.09:
                d["W"][k] = d["W"][k].mean(0)
        print("PIEZA %-22s copia el peso de la tela de debajo" % d["ob"].name)
    for d in datos:
        if d["regla"] in ("camisa", "chaleco", "brazo", "cuello", "pantalon", "pierna"):
            d["W"] = suavizar_pesos(d["W"], d["e"], d["co"], 6 if d["regla"] == "camisa" else 2)  # axila sin muesca
    return datos


def aplicar(d, ao, nombres):
    ob, W = d["ob"], d["W"]
    orden = np.argsort(-W, axis=1)[:, :4]
    top = np.take_along_axis(W, orden, 1)
    top[top < 0.01] = 0
    tot = top.sum(1)
    if (tot <= 1e-6).any():
        raise ValueError("%s: %d vértices sin peso" % (ob.name, int((tot <= 1e-6).sum())))
    top = top / tot[:, None]
    ob.vertex_groups.clear()
    for j, n in enumerate(nombres):
        m = (orden == j) & (top > 0)
        if not m.any():
            continue
        g = ob.vertex_groups.new(name=n if n == "headfront" else PRE + n)
        filas, cols = np.nonzero(m)
        for i, w in zip(filas.tolist(), top[filas, cols].tolist()):
            g.add([i], w, "REPLACE")


# ================================================================== cinemática (para medir pies y estiramientos)
class Piel:
    def __init__(self, ao, malla):
        self.ao = ao
        self.huesos = [b.name for b in ao.data.bones]
        ij = {n: k for k, n in enumerate(self.huesos)}
        self.co = coords(malla)
        self.W = np.zeros((len(self.co), len(self.huesos)))
        nombres_g = [g.name for g in malla.vertex_groups]
        for v in malla.data.vertices:
            for g in v.groups:
                self.W[v.index, ij[nombres_g[g.group]]] = g.weight
        self.inv = [b.matrix_local.inverted() for b in ao.data.bones]

    def deformar(self, idx=None):
        co = self.co if idx is None else self.co[idx]
        W = self.W if idx is None else self.W[idx]
        r = np.zeros_like(co)
        for k, n in enumerate(self.huesos):
            m = W[:, k] > 0
            if not m.any():
                continue
            M = np.array(self.ao.pose.bones[n].matrix @ self.inv[k])
            r[m] += W[m, k][:, None] * (co[m] @ M[:3, :3].T + M[:3, 3])
        return r


def reposo(ao):
    for pb in ao.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
        pb.scale = (1, 1, 1)


def poner_accion(ao, accion):
    ad = ao.animation_data or ao.animation_data_create()
    for t in ad.nla_tracks:
        t.mute = True
    ad.action = accion
    if accion is not None and hasattr(ad, "action_slot") and accion.slots:
        ad.action_slot = accion.slots[0]


def muestrear(donante, accion):
    """Por fotograma: {hueso: cuaternión de pose} y la posición de la cadera (espacio del hueso)."""
    poner_accion(donante, accion)
    a, b = (int(round(x)) for x in accion.frame_range)
    sc = bpy.context.scene
    fr, lejos = [], {}
    for f in range(a, b + 1):
        sc.frame_set(f)
        giros = {pb.name: pb.matrix_basis.to_quaternion() for pb in donante.pose.bones}
        cadera = donante.pose.bones[PRE + "Hips"].matrix_basis.to_translation()
        for pb in donante.pose.bones:
            if pb.name != PRE + "Hips":
                lejos[pb.name] = max(lejos.get(pb.name, 0), pb.matrix_basis.to_translation().length)
        fr.append((giros, cadera.copy()))
    peor = max(lejos.items(), key=lambda x: x[1])
    return fr, peor


def alzas(ao, piel, fr, escala, base):
    """Cuánto hay que subir la cadera en cada fotograma para que nada se hunda (gestos, golpes y caída), suavizado."""
    cabeza = piel.W[:, piel.huesos.index(PRE + "Head")] > 0.5  # las orejas tumbadas pueden rozar el suelo
    idx = np.where(~cabeza)[0][::3]
    z = suelo(ao, piel, idx, fr, escala) + base
    a = np.maximum(-z - 0.008, 0)
    n = len(a)
    a = np.array([a[max(i - 3, 0):i + 4].max() for i in range(n)])
    return np.array([a[max(i - 3, 0):i + 4].mean() for i in range(n)])


def escribir_accion(ao, nombre, fr, escala, subir, extra=None):
    ac = bpy.data.actions.new(nombre)
    ao.animation_data.action = ac
    R = ao.data.bones[PRE + "Hips"].matrix_local.to_3x3().inverted()
    delta = R @ Vector((0, 0, subir))
    previo = {}
    for f, (giros, cadera) in enumerate(fr):
        for n, q in giros.items():
            pb = ao.pose.bones[n]
            q = q.copy()
            if n in previo:
                q.make_compatible(previo[n])
            previo[n] = q
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=f, group=n)
        pb = ao.pose.bones[PRE + "Hips"]
        pb.location = cadera * escala + delta + (R @ Vector((0, 0, float(extra[f]))) if extra is not None else Vector())
        pb.keyframe_insert("location", frame=f, group=pb.name)
    return ac


def suelo(ao, piel, pies, fr, escala):
    """Altura del punto más bajo de los pies en cada fotograma con la cadera ya escalada."""
    res = []
    for giros, cadera in fr:
        reposo(ao)
        for n, q in giros.items():
            ao.pose.bones[n].rotation_quaternion = q
        ao.pose.bones[PRE + "Hips"].location = cadera * escala
        bpy.context.view_layer.update()
        res.append(float(piel.deformar(pies)[:, 2].min()))
    return np.array(res)


# ================================================================== rig
def hacer_rig():
    bpy.ops.wm.open_mainfile(filepath=os.path.join(JUEGO, "cuerpo_bajo.blend"))
    objs = sorted([o for o in bpy.data.objects if o.type == "MESH"], key=lambda o: o.name)
    for o in objs:
        o.parent = None
        o.modifiers.clear()
    ART_H.update(articulaciones({o.name: coords(o) for o in objs}))
    donante, del_donante, huesos, acciones = leer_donante()
    ao = crear_armadura(huesos, ART_H)
    nombres = [b.name.split(":")[-1] for b in ao.data.bones]
    largos = {n.split(":")[-1] for n, _, _, _ in huesos}
    print("HUESOS %d (%d del original + %d de dedos)" % (len(nombres), len(largos), len(nombres) - len(largos)))
    for n in ["Hips", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "LeftUpLeg", "LeftLeg", "LeftFoot"]:
        viejo = next(h for m, _, h, _ in huesos if m.split(":")[-1] == n)
        print("ART %-14s nuevo %s   original %s" % (n, np.round(posicion(ART_H, n), 3).tolist(), [round(v, 3) for v in viejo]))

    datos = calcular(objs, nombres)
    for d in datos:
        aplicar(d, ao, nombres)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = next(o for o in objs if o.name == "cab_piel")
    bpy.ops.object.join()
    cuerpo = bpy.context.view_layer.objects.active
    cuerpo.name = cuerpo.data.name = "goblin_tapadero_Mesh"
    cuerpo.parent = ao
    cuerpo.matrix_parent_inverse = Matrix.Identity(4)
    cuerpo.modifiers.new("Armature", "ARMATURE").object = ao

    # clips
    zc_viejo = next(h for m, _, h, _ in huesos if m.endswith("Hips")).z
    escala = float(ART_H["Hips"][2] / zc_viejo)
    print("CADERA original %.3f nueva %.3f -> escala %.3f" % (zc_viejo, ART_H["Hips"][2], escala))
    for pb in ao.pose.bones:
        pb.rotation_mode = "QUATERNION"
    piel = Piel(ao, cuerpo)
    pies = np.where(piel.co[:, 2] < 0.12)[0]
    ao.animation_data_create()
    bpy.context.view_layer.update()
    muestras = {}
    for ac in acciones:
        nombre = ac.name.replace("_goblin_warrior_chibi_Armature", "").split("_goblin")[0]
        muestras[nombre], peor = muestrear(donante, ac)
        if peor[1] > 0.02:
            print("AVISO %s: %s se desplaza %.3f en el original (no se traduce)" % (nombre, peor[0], peor[1]))
        ac.name = "don_" + nombre
    for o in del_donante:
        bpy.data.objects.remove(o, do_unlink=True)
    for ac in acciones:
        bpy.data.actions.remove(ac)
    subidas, antes = {}, {}
    for n in ("Idle", "Walk002", "Walking", "Running"):
        z = suelo(ao, piel, pies, muestras[n], escala)
        antes[n] = z
        # siempre hay un pie apoyado salvo en el vuelo de la carrera: se apoya la altura más baja habitual
        subidas[n] = -float(np.percentile(z, {"Idle": 50, "Walk002": 35, "Walking": 35, "Running": 15}[n]))
    for n, fr in muestras.items():
        sub = subidas.get(n, subidas["Idle"])
        if n in antes:
            z = antes[n] + sub
            print("PIES %-8s antes min/med/max %.3f %.3f %.3f; subida %.3f -> %.3f %.3f %.3f" % (
                n, antes[n].min(), np.median(antes[n]), antes[n].max(), sub, z.min(), np.median(z), z.max()))
        extra = None
        if n not in antes:
            extra = alzas(ao, piel, fr, escala, sub)
            print("PIES %-24s alza por fotograma hasta %.3f (final %.3f)" % (n, extra.max(), extra[-1]))
        reposo(ao)
        ac = escribir_accion(ao, n, fr, escala, sub, extra)
        pista = ao.animation_data.nla_tracks.new()
        pista.name = n
        tira = pista.strips.new(n, 0, ac)
        tira.name = n
        if hasattr(tira, "action_slot") and ac.slots:
            tira.action_slot = ac.slots[0]
        pista.mute = True
        ao.animation_data.action = None
        print("CLIP %-24s %d fotogramas (%.2f s)" % (n, len(fr), (len(fr) - 1) / FPS))
    reposo(ao)
    bpy.context.view_layer.update()

    # mano derecha: dónde cae el puño, para colocar la espada en el juego
    info_punyo(ao)
    guardar_puno(ao)
    for o in list(bpy.data.objects):
        if o not in (ao, cuerpo):
            bpy.data.objects.remove(o)
    for t in ao.animation_data.nla_tracks:
        t.mute = False
    bpy.ops.object.select_all(action="DESELECT")
    ao.select_set(True)
    cuerpo.select_set(True)
    bpy.context.view_layer.objects.active = ao
    bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", use_selection=True, export_yup=True, export_tangents=True,
                              export_normals=True, export_skins=True, export_animations=True,
                              export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=False,
                              export_def_bones=False, export_rest_position_armature=True)
    for t in ao.animation_data.nla_tracks:
        t.mute = True
    reposo(ao)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=RIGADO, compress=True)
    print("GLB %s %.2f MB" % (GLB, os.path.getsize(GLB) / 1e6))
    revisar()


def puno(s):
    """Centro y eje del puño cerrado (mundo, reposo): el mango va del anular al índice, por delante de la palma."""
    nud = [pt("Hand%s1" % d, s) for d in ("Index", "Middle", "Ring")]
    med = pt("HandMiddle2", s)
    palma = V((-0.80 * s, 0.60, 0.0))
    centro = (nud[1] + med) / 2 + unit(palma) * 0.030
    eje = unit(nud[0] - nud[2])
    if s < 0:  # la de la espada
        centro = centro + eje * ESPADA_SUBE
    return centro, eje


def colocar_espada():
    """Matriz (mundo, reposo) de la espada en la mano derecha: coordenadas de Blender de la espada -> mundo."""
    c, eje = puno(-1)
    z = Vector(eje).normalized()
    x = Vector((0, -1, 0))
    x = (x - z * x.dot(z)).normalized()
    M = Matrix((x, z.cross(x), z)).transposed().to_4x4()
    M.translation = Vector(c)
    return M


def guardar_puno(ao):
    """juego/puno_cerrado.json: los giros del puño (dedos y pulgar, las dos manos) y la espada respecto a RightHand."""
    reposo(ao)
    cerrar_manos(ao)
    def xyzw(q):
        return [round(v, 6) for v in (q.x, q.y, q.z, q.w)]
    huesos = {}
    for lado in ("Left", "Right"):
        for d in ("Index", "Middle", "Ring", "Thumb"):
            for i in (1, 2, 3):
                pb = ao.pose.bones[PRE + "%sHand%s%d" % (lado, d, i)]
                base_local = (pb.parent.bone.matrix_local.inverted() @ pb.bone.matrix_local).to_quaternion()
                huesos[pb.name] = xyzw((base_local @ pb.rotation_quaternion).normalized())
    reposo(ao)
    C = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))  # Blender -> glTF / Godot (Y arriba)
    M = ao.data.bones[PRE + "RightHand"].matrix_local.inverted() @ colocar_espada() @ C.inverted()
    datos = {"formato": "cuaterniones [x, y, z, w]; giro LOCAL completo del hueso (reposo incluido), como en el GLB",
             "huesos": huesos,
             "espada": {"hueso": PRE + "RightHand", "posicion": [round(v, 6) for v in M.translation],
                        "giro": xyzw(M.to_quaternion())}}
    with open(os.path.join(JUEGO, "puno_cerrado.json"), "w", encoding="utf-8") as f:
        json.dump(datos, f, indent=1)
    print("PUNO %d huesos; espada en RightHand: posicion %s giro %s" % (len(huesos), datos["espada"]["posicion"], datos["espada"]["giro"]))


def info_punyo(ao):
    for lado, s in (("Right", -1), ("Left", 1)):
        c, e = puno(s)
        M = ao.data.bones[PRE + lado + "Hand"].matrix_local.inverted()
        cl = M @ Vector(c)
        el = M.to_3x3() @ Vector(e)
        print("MANO %s: centro del puño en el hueso %sHand (ejes del hueso) %s; eje del mango hacia la hoja %s" % (
            lado, lado, [round(v, 4) for v in cl], [round(v, 3) for v in el]))


def revisar():
    """Vuelve a abrir el GLB en una escena vacía y cuenta."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for ruta in (GLB, os.path.join(JUEGO, "espada_mellada.glb")):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = FPS
        bpy.ops.import_scene.gltf(filepath=ruta, bone_heuristic="BLENDER")
        mallas = [o for o in bpy.data.objects if o.type == "MESH" and o.name != "Icosphere"]
        arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
        tris, pts = 0, []
        for o in mallas:
            o.data.calc_loop_triangles()
            tris += len(o.data.loop_triangles)
            M = np.array(o.matrix_world)
            pts.append(coords(o) @ M[:3, :3].T + M[:3, 3])
        P = np.vstack(pts)
        print("REIMPORT %s: %d tris, %d huesos, %d clips, materiales %s, texturas %s, min %s max %s, %.2f MB" % (
            os.path.basename(ruta), tris, sum(len(a.data.bones) for a in arms), len(bpy.data.actions),
            sorted({s.material.name for o in mallas for s in o.material_slots}),
            sorted("%dx%d" % tuple(i.size) for i in bpy.data.images if i.size[0]), np.round(P.min(0), 3).tolist(),
            np.round(P.max(0), 3).tolist(), os.path.getsize(ruta) / 1e6))
        if arms:
            print("REIMPORT clips: " + ", ".join(sorted(a.name for a in bpy.data.actions)))


# ================================================================== láminas de posturas
def giro_mundo(ao, nombre, eje, grados):
    pb = ao.pose.bones[PRE + nombre]
    R = pb.bone.matrix_local.to_quaternion()
    pb.rotation_quaternion = (R.inverted() @ Quaternion(eje, math.radians(grados)) @ R) @ pb.rotation_quaternion


def cerrar_manos(ao, g=42, lados_=("Left", "Right")):
    for lado in lados_:
        for d in ("Index", "Middle", "Ring"):
            for i in (1, 2, 3):
                pb = ao.pose.bones[PRE + "%sHand%s%d" % (lado, d, i)]
                pb.rotation_quaternion = Quaternion((1, 0, 0), math.radians(g))
        for i, grados in enumerate(PUNO_PULGAR):
            q = Euler([math.radians(a) for a in grados], "XYZ").to_quaternion()
            if lado == "Left":  # el espejo
                q = Quaternion((q.w, q.x, -q.y, -q.z))
            ao.pose.bones[PRE + "%sHandThumb%d" % (lado, i + 1)].rotation_quaternion = q


X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)


def pose_cuello(ao):
    """Cabeza girada y levantada: la junta del cuello no debe verse."""
    giro_mundo(ao, "Neck", Z, 22)
    giro_mundo(ao, "Head", Z, 35)
    giro_mundo(ao, "Head", X, -16)


def pose_arriba(ao):
    for lado, s in (("Left", 1), ("Right", -1)):
        giro_mundo(ao, lado + "Shoulder", Y, -15 * s)
        giro_mundo(ao, lado + "Arm", Y, -105 * s)


def pose_sentadilla(ao):
    for lado in ("Left", "Right"):
        giro_mundo(ao, lado + "UpLeg", X, -75)
        giro_mundo(ao, lado + "Leg", X, 95)
        giro_mundo(ao, lado + "Foot", X, -20)
        giro_mundo(ao, lado + "Arm", X, -45)
        giro_mundo(ao, lado + "ForeArm", X, -50)
    giro_mundo(ao, "Spine", X, 10)
    giro_mundo(ao, "Spine2", X, 8)
    ao.pose.bones[PRE + "Hips"].location = ao.data.bones[PRE + "Hips"].matrix_local.to_3x3().inverted() @ Vector((0, 0, -0.17))


# nombre -> (clip o función, fracción del clip)
POSTURAS = [
    ("reposo", None, 0), ("idle", "Idle", 0.3), ("walk_a", "Walk002", 0.0), ("walk_b", "Walk002", 0.3),
    ("run_a", "Running", 0.1), ("run_b", "Running", 0.6), ("slash_a", "LeftSlash", 0.25), ("slash_b", "LeftSlash", 0.45),
    ("slash_c", "LeftSlash", 0.65), ("parry", "SwordParryBackward001", 0.4), ("hit", "HitReaction", 0.35),
    ("die", "Die", 1.0), ("brazos_arriba", pose_arriba, 0), ("sentadilla", pose_sentadilla, 0), ("puno", cerrar_manos, 0),
    ("cuello", pose_cuello, 0),
]


def foto(ruta_tmp):
    bpy.context.scene.render.filepath = ruta_tmp
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(ruta_tmp, check_existing=False)
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    os.remove(ruta_tmp)
    return a.reshape(h, w, 4)


def guardar_png(ruta, img):
    h, w = img.shape[:2]
    b = bpy.data.images.new("hoja", w, h, alpha=True)
    b.pixels.foreach_set(img.astype(np.float32).ravel())
    b.filepath_raw, b.file_format = ruta, "PNG"
    b.save()
    bpy.data.images.remove(b)


def camara(cam, objetivo, az, el, alto, w, h):
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = Vector(objetivo) + d * 6
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = alto * max(1.0, w / h)
    bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = w, h


def hacer_poses(cuales):
    bpy.ops.wm.open_mainfile(filepath=RIGADO)
    ao = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    malla = next(o for o in bpy.data.objects if o.type == "MESH")
    ART_H.update(articulaciones_de(ao))
    piel = Piel(ao, malla)
    me = malla.data
    e = aristas(me)
    l0 = np.linalg.norm(piel.co[e[:, 0]] - piel.co[e[:, 1]], axis=1)
    rojo = bpy.data.materials.new("_rojo")
    rojo.diffuse_color = (1, 0.02, 0.02, 1)
    me.materials.append(rojo)
    i_rojo = len(me.materials) - 1
    mats0 = np.zeros(len(me.polygons), np.int32)
    me.polygons.foreach_get("material_index", mats0)
    caras = [list(p.vertices) for p in me.polygons]
    caras = np.array(caras, np.int32)
    # la espada, en la mano derecha
    grupo = bpy.data.node_groups.get("glTF Material Output")
    if grupo is not None:  # el de oclusión del material propio confunde al importador
        grupo.name = "_oclusion"
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(JUEGO, "espada_mellada.glb"))
    espada = next(o for o in set(bpy.data.objects) - antes if o.type == "MESH")
    bpy.context.view_layer.update()
    espada.data.transform(espada.matrix_world)
    espada.matrix_world = Matrix.Identity(4)
    colocar = colocar_espada()
    hueso = ao.data.bones[PRE + "RightHand"]
    sc = bpy.context.scene
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.color_type = "TEXTURE"
    sh.show_cavity = True
    sc.world = sc.world or bpy.data.worlds.new("w")
    sh.background_type = "VIEWPORT"
    sh.background_color = (0.62, 0.62, 0.64)
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = False
    ao.data.pose_position = "POSE"
    for nombre, que, frac in POSTURAS:
        if cuales and nombre not in cuales:
            continue
        poner_accion(ao, None)
        reposo(ao)
        if isinstance(que, str):
            ac = bpy.data.actions.get(que)
            poner_accion(ao, ac)
            a, b = ac.frame_range
            sc.frame_set(int(round(a + (b - a) * frac)))
        elif que is not None:
            que(ao)
        bpy.context.view_layer.update()
        cerradas = nombre not in ("reposo", "brazos_arriba")
        if cerradas:  # el puño sobre la espada y sobre el mango de la tapadera
            cerrar_manos(ao)
            bpy.context.view_layer.update()
        P = piel.deformar()
        k = np.linalg.norm(P[e[:, 0]] - P[e[:, 1]], axis=1) / np.maximum(l0, 1e-6)
        mal = (k > 1.6) & (l0 > 0.004)
        vm = np.zeros(len(P), bool)
        vm[e[mal].ravel()] = True
        fm = vm[caras].sum(1) >= 2
        me.polygons.foreach_set("material_index", np.where(fm & ("sinrojo" not in ARGS), i_rojo, mats0).astype(np.int32))
        me.update()
        print("ESTIRA %-14s aristas >60%%: %d (%.2f %%), máximo x%.1f, suelo %.3f" % (
            nombre, mal.sum(), 100 * mal.mean(), k[l0 > 0.004].max(), P[:, 2].min()))
        espada.matrix_world = (ao.pose.bones[PRE + "RightHand"].matrix @ hueso.matrix_local.inverted()) @ colocar
        espada.hide_render = not cerradas
        lo, hi = P.min(0), P.max(0)
        centro = (lo + hi) / 2
        fila = []
        ancho_total = float(max(2.0, (hi - lo).max() * 1.1))
        for az, el in ((0, 4), (90, 4), (30, 50)):
            camara(cam, centro, az, el, ancho_total, 700, 700)
            fila.append(foto(os.path.join(HOJAS, "_f%d.png" % os.getpid())))
        if nombre in ("puno", "brazos_arriba", "sentadilla", "slash_b", "cuello"):  # primeros planos
            fila2 = []
            mr = P[piel.W[:, piel.huesos.index(PRE + "RightHand")] > 0.5].mean(0)
            if nombre in ("puno", "slash_b"):
                objetivos = ((mr, -20, 10, 0.34), (mr, 60, 5, 0.34), (mr, -100, 0, 0.34))
            elif nombre == "cuello":
                q = V((0, 0, 1.17))
                objetivos = ((q, -30, -6, 0.55), (q, 55, 0, 0.55), (q, 150, 35, 0.55))
            elif nombre == "brazos_arriba":
                q = posicion(ART_H, "LeftArm")
                objetivos = ((q, 0, 5, 0.5), (q, 60, 20, 0.5), (q, 180, 30, 0.5))
            else:
                q = V((0, 0, centro[2] - 0.22))
                objetivos = ((q, 0, -5, 0.75), (q, 60, 10, 0.75), (q, 180, 20, 0.75))
            for o, az, el, alto in objetivos:
                camara(cam, o, az, el, alto, 700, 700)
                fila2.append(foto(os.path.join(HOJAS, "_f%d.png" % os.getpid())))
            filas = np.vstack([np.hstack(fila2), np.hstack(fila)])
        else:
            filas = np.hstack(fila)
        guardar_png(os.path.join(HOJAS, "postura_%s%s.png" % (nombre, "_limpia" if "sinrojo" in ARGS else "")), filas)
        print("POSE", nombre)


def articulaciones_de(ao):
    """Las posiciones de los huesos ya colocados (lado izquierdo)."""
    p = {}
    for b in ao.data.bones:
        n = b.name.split(":")[-1]
        if n.startswith("Right"):
            continue
        p[n[4:] if n.startswith("Left") else n] = V(b.head_local)
    for d, clave in list(DEDOS.items()) + [("Thumb", "pulgar")]:
        p["Tip" + d] = camino_dedo(clave)[4]
    return p


os.makedirs(HOJAS, exist_ok=True)
if "rig" in ARGS:
    hacer_rig()
if "poses" in ARGS:
    hacer_poses(None)
for a in ARGS:
    if a.startswith("poses:"):
        hacer_poses(a[6:].split(","))
