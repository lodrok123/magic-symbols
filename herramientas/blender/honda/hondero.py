# -*- coding: utf-8 -*-
"""Goblin hondero: el GLB riggeado de Pablo + la honda con huesos en su mano + clips Idle, Walking, Running y DisparoHonda.
  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\honda\\hondero.py -Argumentos "<goblin.glb> [prueba]"
Antes: hornear.py (deja output/honda/juego/honda_baja.blend). Sale output/honda/juego/goblin_hondero.glb.

La honda va en el mismo esqueleto, colgada de mixamorig:RightHand: un solo clip mueve cuerpo, cuerda y piedra.
El cuerpo se anima aquí con claves y cinemática inversa; la honda se simula (cuerda de puntos) y se hornea a 60 por segundo.
Mira a -Y, Z arriba. El disparo sigue las seis viñetas de docs/conceptos/honda/disparo_storyboard.webp: P1 saca la piedra, P2 la carga, P3 tensa, gira,
P5 suelta y P6 recupera. En reposo la honda va vacía. Comparar con la lámina: comparar_disparo.py.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
SAL = os.path.join(RAIZ, "output", "honda", "juego")
FPS = 60
K = 0.68 / 414.0                  # px de la lámina -> unidades del goblin (1,30 de alto)
CX, CY = 426.5, 48.0
EI = math.radians(38.0)
BOCA = np.array([0.0, -math.sin(EI), math.cos(EI)])
P = "mixamorig:"

PASA, P1, COGE, METE, P3 = 0.20, 0.50, 0.54, 0.94, 1.28     # la honda pasa a la izquierda · mano en el zurrón · coge piedra · la pone · tensa
GIRO, SUELTA, FIN = 1.36, 141 / FPS, 3.30                  # empieza a girar · sale la piedra · acaba el clip
P5, P6 = SUELTA + 0.09, SUELTA + 0.42
VUELTAS = 2.75                                             # de delante a fuera, por encima de la cabeza y por detrás
ALZA, LIBRA, SUBE = 14.0, 25.0, 22.0                       # grados que se alza la honda al girar · de más sobre la cabeza y de menos por fuera · la salida apunta hacia arriba

# eje de la honda en la lámina (px): por ahí van los huesos
EJE = [(26, 47), (78, 47), (130, 49), (146, 50.5), (185, 53.5), (240, 55.6), (295, 50), (345, 43.5), (507, 42), (526, 43.8), (556, 47), (605, 52.4), (654, 52), (708, 48)]
HUESOS = [  # nombre, padre, px de la cabeza, px de la cola
    ("honda_lazo1", "honda_mano", 130, 78), ("honda_lazo2", "honda_lazo1", 78, 26),
    ("honda_a1", "honda_mano", 130, 185), ("honda_a2", "honda_a1", 185, 240), ("honda_a3", "honda_a2", 240, 295), ("honda_a4", "honda_a3", 295, 345),
    ("honda_bolsa", "honda_a4", 345, 507),
    ("honda_c1", "honda_bolsa", 507, 556), ("honda_c2", "honda_c1", 556, 605), ("honda_c3", "honda_c2", 605, 654), ("honda_c4", "honda_c3", 654, 708)]
# la bolsa se cierra como un taco al tirar de los cabos: dos alas que giran sobre su bisagra (px, en el marco de la bolsa: y a lo largo, z hacia la boca)
ALAS = {"honda_ala1": (np.array([0.0, 63 * K, -57 * K]), -1), "honda_ala2": (np.array([0.0, 99 * K, -57 * K]), 1)}
CIERRA = 38.0                                              # grados de cada ala, cerrada del todo
RECOGE = 0.8                                               # lo cerrada que va colgando de la mano


def norm(v):
    return v / max(np.linalg.norm(v), 1e-9)


def eje(px):
    X = [a for a, _ in EJE]
    return np.array([(px - CX) * K, 0.0, (CY - np.interp(px, X, [b for _, b in EJE])) * K])


def marco(o, direc, arriba):
    """Matriz de hueso: Y a lo largo, Z hacia `arriba`."""
    y = norm(np.asarray(direc, float))
    z = np.asarray(arriba, float) - y * np.dot(arriba, y)
    if np.linalg.norm(z) < 1e-4:
        z = np.cross(y, [1.0, 0.13, 0.0])
    z = norm(z)
    M = np.eye(4)
    M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = np.cross(y, z), y, z, o
    return M


def alinear(a, b):
    """Giro mínimo que lleva a sobre b."""
    a, b = norm(a), norm(b)
    v, c = np.cross(a, b), float(np.dot(a, b))
    if c < -0.9999:
        e = norm(np.cross(a, [1, 0, 0] if abs(a[0]) < 0.9 else [0, 1, 0]))
        return 2 * np.outer(e, e) - np.eye(3)
    S = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + S + S @ S / (1 + c)


def giro(eje_, grados):
    return np.array(Matrix.Rotation(math.radians(grados), 3, Vector(eje_)))


def suave(t, a, b):
    x = np.clip((t - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


class Claves:
    """Valores por tiempo, con curva suave (Hermite sin pasarse de las claves)."""

    def __init__(self, *kv):
        self.t = np.array([k for k, _ in kv], float)
        self.v = np.array([np.atleast_1d(v) for _, v in kv], float)
        d = np.diff(self.v, axis=0) / np.diff(self.t)[:, None]
        m = np.zeros_like(self.v)
        for i in range(1, len(self.t) - 1):
            a, b = d[i - 1], d[i]
            m[i] = np.where(a * b > 0, 2 * a * b / np.where(np.abs(a + b) < 1e-9, 1, a + b), 0)
        self.m = m

    def __call__(self, t):
        t = float(np.clip(t, self.t[0], self.t[-1]))
        i = min(int(np.searchsorted(self.t, t, "right")) - 1, len(self.t) - 2)
        h = self.t[i + 1] - self.t[i]
        x = (t - self.t[i]) / h
        r = (2 * x ** 3 - 3 * x ** 2 + 1) * self.v[i] + (x ** 3 - 2 * x ** 2 + x) * h * self.m[i] + (-2 * x ** 3 + 3 * x ** 2) * self.v[i + 1] + (x ** 3 - x ** 2) * h * self.m[i + 1]
        return r if len(r) > 1 else float(r[0])


# ------------------------------------------------------------------ montar
class Rig:
    def __init__(self, arm):
        self.arm = arm
        self.leer()

    def leer(self):
        b = self.arm.data.bones
        self.orden = [x.name for x in b if x.parent is None] + [x.name for x in b if x.parent is not None]
        self.orden = []

        def baja(x):
            self.orden.append(x.name)
            for h in x.children:
                baja(h)
        for x in b:
            if x.parent is None:
                baja(x)
        self.R = {x.name: np.array(x.matrix_local) for x in b}
        self.padre = {x.name: x.parent.name if x.parent else None for x in b}

    def cab(self, n):
        return self.R[n][:3, 3]


def montar(ruta):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=ruta)
    for o in list(bpy.data.objects):
        if o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    cuerpo = next(o for o in bpy.data.objects if o.type == "MESH")
    cuerpo.name = "Goblin"
    assert np.allclose(np.array(arm.matrix_world), np.eye(4), atol=1e-4), "el esqueleto no está en el origen"
    rig = Rig(arm)
    if arm.animation_data:
        arm.animation_data.action = None
    # el zurrón de piedras: centro y radio, en el espacio de su hueso
    gi = cuerpo.vertex_groups["Bone_011"].index
    vs = np.array([v.co for v in cuerpo.data.vertices if any(g.group == gi and g.weight > 0.5 for g in v.groups)])
    cen = (vs.min(0) + vs.max(0)) / 2
    rig.zurron = (np.linalg.inv(rig.R["Bone_011"]) @ np.append(cen, 1.0), float(np.median(np.linalg.norm(vs - cen, axis=1))))
    print("ZURRON centro", np.round(cen, 3), "radio %.3f" % rig.zurron[1], len(vs), "vertices")
    # la honda
    with bpy.data.libraries.load(os.path.join(SAL, "honda_baja.blend")) as (de, a):
        a.objects = [n for n in de.objects if not n.startswith(("piedra_1", "piedra_2", "piedra_3", "Cam", "Luz", "Sol", "Light"))]
    piezas = [o for o in a.objects if o is not None and o.type == "MESH"]
    for o in piezas:
        sc.collection.objects.link(o)
    piedra = next(o for o in piezas if o.name.startswith("piedra_bolsa"))
    resto = [o for o in piezas if o is not piedra]
    bpy.ops.object.select_all(action="DESELECT")
    for o in resto:
        o.select_set(True)
    bpy.context.view_layer.objects.active = resto[0]
    bpy.ops.object.join()
    honda = resto[0]
    honda.name = honda.data.name = "Honda"
    piedra.name = piedra.data.name = "PiedraHonda"
    # reposo: doblada y colgando de la mano
    sim = Cuerda(agarre_en(rig.R[P + "RightHand"], rig))
    for _ in range(FPS * 2):
        sim.paso(sim.G, 1.0)
    reposo = sim.marcos()
    atar = {n: marco(eje(a_), eje(b_) - eje(a_), BOCA) for n, _, a_, b_ in HUESOS}
    for x in ALAS:
        atar[x] = atar["honda_bolsa"] @ ala(x, 0.0)
    reposo["honda_mano"] = marco(sim.G, [0, 0, -1], [0, -1, 0])
    pc = np.array([426.0, 47.3, 6.0])                                     # centro de la piedra en la lámina
    cp = np.array([(pc[0] - CX) * K, pc[2] * K, (CY - pc[1]) * K])
    atar["honda_piedra"] = marco(cp, [1, 0, 0], BOCA)
    reposo["honda_piedra"] = reposo["honda_bolsa"] @ np.linalg.inv(atar["honda_bolsa"]) @ atar["honda_piedra"]
    rig.piedra_local = np.linalg.inv(reposo["honda_bolsa"]) @ reposo["honda_piedra"]
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones
    lista = [("honda_mano", P + "RightHand", 0, 30)] + HUESOS + [(x, "honda_bolsa", 0, 40) for x in ALAS] + [("honda_piedra", "honda_bolsa", 0, 40)]
    for n, padre, a_, b_ in lista:
        e = eb.new(n)
        e.head, e.tail = (0, 0, 0), (0, abs(b_ - a_) * K, 0)
        e.matrix = Matrix(reposo[n])
        e.parent = eb[padre]
        e.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.leer()
    # pesos y malla doblada
    for o in (honda, piedra):
        me = o.data
        n = len(me.vertices)
        co = np.empty(n * 3)
        me.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3) * 414.0 * K
        px = co[:, 0] / K + CX
        W = {"honda_piedra": np.ones(n)} if o is piedra else pesos(px)
        T_ = {b: reposo[b] @ np.linalg.inv(atar[b]) for b in W}
        fuera = np.zeros((n, 3))
        for b, w in W.items():
            fuera += w[:, None] * (co @ T_[b][:3, :3].T + T_[b][:3, 3])
        me.vertices.foreach_set("co", fuera.ravel())
        if me.has_custom_normals:
            bpy.context.view_layer.objects.active = o
            with bpy.context.temp_override(object=o, active_object=o):
                bpy.ops.mesh.customdata_custom_splitnormals_clear()
        me.update()
        for b, w in W.items():
            g = o.vertex_groups.new(name=b)
            for v in np.nonzero(w > 0.002)[0]:
                g.add([int(v)], float(w[v]), "REPLACE")
        o.parent = arm
        o.modifiers.new("Armature", "ARMATURE").object = arm
    return arm, cuerpo, honda, piedra, rig


def pesos(px):
    """Peso de cada hueso según la x en la lámina, con mezcla corta en cada articulación."""
    orden = ["honda_lazo2", "honda_lazo1", "honda_a1", "honda_a2", "honda_a3", "honda_a4", "honda_bolsa", "honda_c1", "honda_c2", "honda_c3", "honda_c4"]
    corte = [78, 130, 185, 240, 295, 345, 507, 556, 605, 654]
    ancho = [16, 9, 18, 18, 18, 11, 11, 18, 18, 18]
    pasa = [suave(px, c - a, c + a) for c, a in zip(corte, ancho)]
    W = {}
    for i, b in enumerate(orden):
        w = np.ones_like(px)
        if i > 0:
            w = w * pasa[i - 1]
        if i < len(corte):
            w = w * (1 - pasa[i])
        W[b] = w
    b = W["honda_bolsa"]
    a1, a2 = 1 - suave(px, 352, 424), suave(px, 428, 500)
    W.update(honda_bolsa=b * (1 - a1 - a2), honda_ala1=b * a1, honda_ala2=b * a2)
    tot = sum(W.values())
    return {b: w / tot for b, w in W.items()}


# ------------------------------------------------------------------ la mano
def agarre_local(rig):
    h = np.linalg.inv(rig.R[P + "RightHand"])
    return h @ np.array([-0.340, -0.030, 0.497, 1.0])


def agarre_izq(M, rig):
    """El hueco de la mano izquierda, donde lleva la honda o apoya la bolsa."""
    return (M[P + "LeftHand"] @ np.linalg.inv(rig.R[P + "LeftHand"]) @ np.array([0.335, -0.035, 0.492, 1.0]))[:3]


def agarre_en(Mmano, rig):
    if not hasattr(rig, "_ag"):
        rig._ag = agarre_local(rig)
    return (Mmano @ rig._ag)[:3]


# ------------------------------------------------------------------ la cuerda
def ala(n, pliega):
    """Transformación de un ala respecto a la bolsa."""
    o, s = ALAS[n]
    M = np.eye(4)
    M[:3, :3], M[:3, 3] = giro((1, 0, 0), s * CIERRA * pliega), o
    return M


def abierta(pliega):
    """Medio ancho y alto de los extremos de la bolsa respecto al centro de la piedra, según lo plegada que esté."""
    e = ala("honda_ala1", pliega) @ np.array([0.0, -63 * K, 57 * K, 1.0])           # el extremo L, que abierta está en el origen
    return 81 * K - e[1], 32 * K + e[2]


class Cuerda:
    """Puntos unidos por distancias (Verlet): G mano, A1-A3, L y R extremos de la bolsa, S la piedra, C1-C3 y N el nudo; D1, D2 el lazo."""
    N = ["G", "A1", "A2", "A3", "L", "S", "R", "C1", "C2", "C3", "N", "D1", "D2"]

    def __init__(self, G):
        self.G = np.array(G, float)
        n = {k: i for i, k in enumerate(self.N)}
        self.n = n
        s = 55 * K
        p = np.tile(self.G, (len(self.N), 1))
        w = 81 * K
        alto = math.sqrt((201 * K) ** 2 - w ** 2) * 0.98
        L, R = self.G + [0, w, -alto], self.G + [0, -w, -alto]
        for k, f in (("A1", .25), ("A2", .5), ("A3", .75)):
            p[n[k]] = self.G + (L - self.G) * f
        for k, f in (("C1", .25), ("C2", .5), ("C3", .75)):
            p[n[k]] = R + (self.G - R) * f
        p[n["L"]], p[n["R"]], p[n["S"]] = L, R, (L + R) / 2 - [0, 0, 32 * K]
        p[n["D1"]], p[n["D2"]] = self.G + [-0.03, 0, -0.06], self.G + [-0.04, 0, -0.14]
        self.p, self.v = p, np.zeros_like(p)
        d = math.hypot(81, 32) * K
        self.lig = [(n[a], n[b], l) for a, b, l in (("G", "A1", s), ("A1", "A2", s), ("A2", "A3", s), ("A3", "L", 50 * K), ("L", "R", 162 * K), ("L", "S", d), ("R", "S", d),
                                                    ("R", "C1", 49 * K), ("C1", "C2", 49 * K), ("C2", "C3", 49 * K), ("C3", "N", 54 * K), ("G", "D1", 52 * K), ("D1", "D2", 52 * K))]
        self.masa = np.ones(len(self.N))
        self.masa[n["S"]] = 7.0
        self.masa[n["L"]] = self.masa[n["R"]] = 1.6
        self.arriba = np.array([0, 0, 1.0])
        self.suelo = 0.03
        self.pliega = 0.0

    def paso(self, G, sujeta, piedra=True, manda=None, cuerpo=None, freno=1.6, peso=1.0, xmax=None, palma=None, tira=1.0, lazo=None, guia=None, dt=1.0 / FPS, sub=16):
        """Un fotograma. sujeta 0-1: cuánto tira la mano del nudo; manda: (centro S, dirección L-R, fuerza) mientras gira.
        tira 0-1: cuánto tira la mano del lazo; palma: (centro S, dirección L-R, arriba, fuerza) con la bolsa en la palma."""
        n, G0 = self.n, self.G.copy()
        S0 = self.p[n["S"]].copy()
        P0 = self.p.copy()
        juntos = self.lig + ([(n["G"], n["N"], 0.03)] if tira < 1 and sujeta < 1 and tira == sujeta else [])     # los dos cabos sueltos cuelgan a la par
        self.masa[n["S"]] = 7.0 if piedra else 1.2
        inv = 1 / self.masa
        w_, a_ = abierta(self.pliega)
        largos = {(n["L"], n["R"]): 2 * w_, (n["L"], n["S"]): math.hypot(w_, a_), (n["R"], n["S"]): math.hypot(w_, a_)}
        self.lig = [(a, b, largos.get((a, b), l)) for a, b, l in self.lig]
        blandos = [(tuple(map(float, c0)), tuple(map(float, r))) for c0, r in cuerpo] if cuerpo is not None else []
        h = dt / sub
        for k in range(sub):
            g = G0 + (np.asarray(G) - G0) * (k + 1) / sub
            q = self.p + self.v * h * math.exp(-freno * h)
            q[:, 2] -= 9.8 * 0.55 * peso * h * h
            q[n["G"]] = g if tira >= 1 else q[n["G"]] + (g - q[n["G"]]) * (1 - (1 - tira) ** (1.0 / sub))
            if manda is not None:
                S, LR, f = manda
                S = S0 + (S - S0) * (k + 1) / sub                          # repartido, para que llegue a la suelta con su velocidad
                a = 1 - (1 - f) ** (1.0 / sub) if f < 1 else 1.0
                q[n["S"]] += (S - q[n["S"]]) * a
                radial = norm(S - g)
                for e, sg in (("L", -1), ("R", 1)):
                    q[n[e]] += (S - radial * a_ + sg * LR * w_ - q[n[e]]) * a * 0.6
            fijos = []
            if palma is not None and palma[3] > 0:
                S, LR, up, f = palma
                for e, d in (("S", up * 0), ("L", up * a_ - LR * w_), ("R", up * a_ + LR * w_)):
                    if f >= 1:
                        q[n[e]] = P0[n[e]] + (S + d - P0[n[e]]) * (k + 1) / sub
                        fijos.append(n[e])
                    else:
                        q[n[e]] += (S + d - q[n[e]]) * (1 - (1 - f) ** (1.0 / sub))
            for e, d, f in guia or ():
                q[n[e]] += (np.asarray(d) - q[n[e]]) * (1 - (1 - f) ** (1.0 / sub))
            if lazo is not None and lazo[1] > 0:                          # hacia la muñeca, para que no ondee delante de la cara
                for e, l in (("D1", 52), ("D2", 104)):
                    q[n[e]] += (g + lazo[0] * l * K - q[n[e]]) * (1 - (1 - lazo[1]) ** (1.0 / sub))
            if sujeta > 0:
                q[n["N"]] += (g - q[n["N"]]) * (1 - (1 - min(sujeta, 0.9999)) ** (1.0 / sub) if sujeta < 1 else 1.0)
            fij = inv.copy()
            fij[fijos] = 0
            if tira >= 1:
                fij[n["G"]] = 0
            if sujeta >= 1:
                fij[n["N"]] = 0
            if manda is not None and manda[2] >= 1:
                fij[n["S"]] = 0
            # las distancias, con números sueltos: con numpy punto a punto tardaba minutos
            Q, F, S_, L_, R_ = q.tolist(), fij.tolist(), n["S"], n["L"], n["R"]
            for v_ in range(14):
                for a, b, l in juntos:
                    A, B = Q[a], Q[b]
                    x, y, z = B[0] - A[0], B[1] - A[1], B[2] - A[2]
                    fa, fb = F[a], F[b]
                    s_ = fa + fb
                    if s_ > 0:
                        m = math.sqrt(x * x + y * y + z * z) or 1e-9
                        c = (m - l) / (m * s_)
                        ca, cb = c * fa, c * fb
                        A[0] += x * ca; A[1] += y * ca; A[2] += z * ca
                        B[0] -= x * cb; B[1] -= y * cb; B[2] -= z * cb
                for A in Q:
                    if A[2] < self.suelo:
                        A[2] = self.suelo
                if xmax is not None:                                       # por fuera del zurrón, que cuelga del mismo lado
                    for e in (S_, L_, R_):
                        Q[e][0] = min(Q[e][0], xmax)
                # la honda no atraviesa el cuerpo (cada tres vueltas y en la última: basta y es lo caro)
                if cuerpo is not None and (v_ % 3 == 1):
                    for (cx, cy, cz), (rx, ry, rz) in blandos:
                        for e, A in enumerate(Q):
                            if F[e] > 0:
                                x, y, z = (A[0] - cx) / rx, (A[1] - cy) / ry, (A[2] - cz) / rz
                                m = x * x + y * y + z * z
                                if m < 1.0:
                                    m = max(math.sqrt(m), 1e-6)
                                    A[0], A[1], A[2] = cx + x / m * rx, cy + y / m * ry, cz + z / m * rz
            q = np.array(Q)
            self.v = np.clip((q - self.p) / h, -14, 14)
            if tira >= 1:
                self.v[n["G"]] = 0
            self.p = q
        self.G = np.array(G, float) if tira >= 1 else self.p[n["G"]].copy()

    def marcos(self):
        p, n = self.p, self.n
        L, R, S, G = p[n["L"]], p[n["R"]], p[n["S"]], p[n["G"]]
        arr = (L + R) / 2 - S
        b0 = marco(S, R - L, arr)
        b0[:3, 3] = S + b0[:3, 2] * 32 * K - b0[:3, 1] * 81 * K                     # el extremo L de la bolsa sin plegar
        r = {"honda_bolsa": b0}
        for x in ALAS:
            r[x] = b0 @ ala(x, self.pliega)
        ref = r["honda_bolsa"][:3, 2]
        # hacia la mano, sin torcer la cuerda más de la cuenta
        cad = [("honda_a4", "A3", "L"), ("honda_a3", "A2", "A3"), ("honda_a2", "A1", "A2"), ("honda_a1", "G", "A1")]
        y0, z0 = r["honda_bolsa"][:3, 1], ref
        for b, i, j in cad:
            d = norm(p[n[j]] - p[n[i]])
            z0 = alinear(y0, d) @ z0
            r[b], y0 = marco(p[n[i]], d, z0), d
        y0, z0 = r["honda_bolsa"][:3, 1], ref
        for b, i, j in [("honda_c1", "R", "C1"), ("honda_c2", "C1", "C2"), ("honda_c3", "C2", "C3"), ("honda_c4", "C3", "N")]:
            d = norm(p[n[j]] - p[n[i]])
            z0 = alinear(y0, d) @ z0
            r[b], y0 = marco(p[n[i]], d, z0), d
        z = np.array([0, -1.0, 0.2])
        r["honda_lazo1"] = marco(G, p[n["D1"]] - G, z)
        r["honda_lazo2"] = marco(p[n["D1"]], p[n["D2"]] - p[n["D1"]], z)
        return r


# ------------------------------------------------------------------ el cuerpo
DEDOS = ["HandMiddle", "HandIndex", "HandThumb"]                 # los tres dedos largos; el pulgar de este modelo lleva los huesos «Ring»


class Pose:
    def __init__(self, rig):
        self.rig, self.D, self.M = rig, {}, {}

    def hueso(self, b, D=None, pos=None):
        r, pa = self.rig, self.rig.padre[b]
        if D is None:
            D = self.D[pa] if pa else np.eye(3)
        if pos is None:
            pos = self.M[pa][:3, 3] + self.D[pa] @ (r.cab(b) - r.cab(pa)) if pa else r.cab(b)
        M = np.eye(4)
        M[:3, :3], M[:3, 3] = D @ r.R[b][:3, :3], pos
        self.D[b], self.M[b] = D, M

    def cadena(self, a, b, c, meta, polo):
        """Dos huesos (a, b) llevando c a `meta`; polo: hacia dónde dobla."""
        r = self.rig
        self.hueso(a)
        S = self.M[a][:3, 3]
        l1, l2 = np.linalg.norm(r.cab(b) - r.cab(a)), np.linalg.norm(r.cab(c) - r.cab(b))
        v = np.asarray(meta, float) - S
        d = np.clip(np.linalg.norm(v), abs(l1 - l2) + 0.01, (l1 + l2) * 0.995)
        u = norm(v)
        x = (l1 ** 2 - l2 ** 2 + d ** 2) / (2 * d)
        h = math.sqrt(max(l1 ** 2 - x ** 2, 0))
        w = norm(np.asarray(polo, float) - u * np.dot(polo, u))
        codo, fin = S + u * x + w * h, S + u * d
        Dp = self.D[r.padre[a]]
        D1 = alinear(Dp @ (r.cab(b) - r.cab(a)), codo - S) @ Dp
        self.hueso(a, D1, S)
        D2 = alinear(D1 @ (r.cab(c) - r.cab(b)), fin - codo) @ D1
        self.hueso(b, D2, codo)
        return fin, D2

    def puno(self, lado, cierre, muneca=None, orienta=None):
        r = self.rig
        m = P + lado + "Hand"
        D = self.D[r.padre[m]] if muneca is None else muneca @ self.D[r.padre[m]]
        if orienta is not None and orienta[0] > 0:
            # la palma mira a `n` y los dedos a `f`, en el mundo
            f0 = norm(r.cab(P + lado + "HandMiddle1") - r.cab(m))
            ej = norm(r.cab(P + lado + "HandThumb1") - r.cab(P + lado + "HandMiddle1"))
            n0 = giro(ej, (90 if lado == "Left" else -90)) @ f0
            A, B = marco([0, 0, 0], f0, n0)[:3, :3], marco([0, 0, 0], orienta[1:4], orienta[4:7])[:3, :3]
            D = np.array(Matrix(D).to_quaternion().slerp(Matrix(B @ A.T).to_quaternion(), float(orienta[0])).to_matrix())
        self.hueso(m, D)
        s = 1 if lado == "Left" else -1
        nudillos = norm(r.cab(P + lado + "HandThumb1") - r.cab(P + lado + "HandMiddle1"))
        for dedo in DEDOS + ["HandRing"]:
            ac = np.eye(3)
            for i in (1, 2, 3):
                b = P + lado + dedo + str(i)
                g = (62 if i == 1 else 78) if dedo != "HandRing" else (-30 if i == 1 else -34)
                ac = giro(nudillos, s * g * cierre) @ ac
                self.hueso(b, self.D[m] @ ac)


def cuerpo_en(rig, t, c):
    """Pose entera en el segundo t con el juego de claves c."""
    o = Pose(rig)
    h = c["cadera"](t)
    yaw, pit, rol = c["cadera_giro"](t)
    Dh = giro((0, 0, 1), yaw) @ giro((1, 0, 0), pit) @ giro((0, 1, 0), rol)
    o.hueso(P + "Hips", Dh, rig.cab(P + "Hips") + h)
    o.hueso("Bone_011", Dh @ giro((1, 0, 0), c["bolsa"](t)) if "bolsa" in c else None)
    sy, sp, sr = c["torso"](t)
    D = Dh
    for b in ("Spine", "Spine1", "Spine2"):
        D = giro((0, 0, 1), sy / 3) @ giro(tuple(giro((0, 0, 1), yaw + sy) @ [1, 0, 0]), sp / 3) @ giro((0, 1, 0), sr / 3) @ D
        o.hueso(P + b, D)
    cy, cp, cr = c["cabeza"](t)                                          # la cabeza se da en el mundo: mira al frente aunque el tronco gire
    Dc = giro((0, 0, 1), cy) @ giro((1, 0, 0), cp) @ giro((0, 1, 0), cr)
    Dcuello = np.array(Matrix(D).to_quaternion().slerp(Matrix(Dc).to_quaternion(), 0.5).to_matrix())
    o.hueso(P + "Neck", Dcuello)
    o.hueso(P + "Head", Dc)
    or_ = c["orejas"](t)
    atras = giro((1, 0, 0), -float(c["orejas_atras"](t))) if "orejas_atras" in c else np.eye(3)
    for b, s in (("Bone_049", 1), ("Bone_051", -1)):
        o.hueso(b, Dc @ atras @ giro((0, 0, 1), s * or_ * 0.6) @ giro((0, 1, 0), s * or_))
    o.hueso("Bone_048", o.D["Bone_049"] @ giro((0, 1, 0), or_ * 0.7))
    o.hueso("Bone_050", o.D["Bone_051"] @ giro((0, 1, 0), -or_ * 0.7))
    o.hueso("Bone_047", Dc @ giro((1, 0, 0), or_ * 0.25))
    o.hueso("Bone_046", Dc @ giro((1, 0, 0), or_ * 0.5))
    for lado, s in (("Left", 1), ("Right", -1)):
        k = "izq" if s > 0 else "der"
        o.hueso(P + lado + "Shoulder", o.D[P + "Spine2"] @ giro((0, 0, 1), -s * float(c["adelanta_" + k](t)) if "adelanta_" + k in c else 0.0) @ giro((0, 1, 0), -s * c["hombro_" + k](t)))
        meta = c["mano_" + k](t)
        if "iman_" + k in c:                                             # va a un sitio que se mueve: el zurrón o la otra mano
            for w, donde in c["iman_" + k]:
                w = float(w(t))
                if w > 0:
                    meta = meta * (1 - w) + donde(o) * w
        o.cadena(P + lado + "Arm", P + lado + "ForeArm", P + lado + "Hand", meta, c["codo_" + k](t))
        mu = c["muneca_" + k](t)
        o.puno(lado, c["puno_" + k](t), giro((1, 0, 0), mu[0]) @ giro((0, 1, 0), mu[1]) @ giro((0, 0, 1), mu[2]), c["orienta_" + k](t) if "orienta_" + k in c else None)
        pie = c["pie_" + k](t)                                           # x, y, z del tobillo respecto al reposo, giro y talón
        tob = rig.cab(P + lado + "Foot") + pie[:3] + [0, 0, 0.0]
        o.cadena(P + lado + "UpLeg", P + lado + "Leg", P + lado + "Foot", tob, giro((0, 0, 1), pie[3]) @ np.array([s * 0.25, -1.0, 0.0]))
        Dp = giro((0, 0, 1), pie[3]) @ giro((1, 0, 0), pie[4])
        o.hueso(P + lado + "Foot", Dp)
        o.hueso(P + lado + "ToeBase", giro((0, 0, 1), pie[3]) @ giro((1, 0, 0), min(pie[4], 0) if pie[4] < 0 else pie[4] * 0.2))
    return o


def cl(*kv):
    return Claves(*kv)


def fijo(v):
    return lambda t: np.array(v, float) if np.ndim(v) else float(v)


# guardia: de lado, agazapado, la honda colgando a su derecha
G_CAD, G_CADG, G_TOR, G_CAB = (0, 0.0, -0.030), (-14, 4, 0), (-6, 8, 0), (-4, 2, 0)
G_DER, G_IZQ = (-0.315, -0.075, 0.625), (0.250, -0.135, 0.615)
G_PD, G_PI = (-0.035, 0.050, 0, -26, 0), (0.030, -0.055, 0, 6, 0)


def claves_disparo(rig):
    s = SUELTA
    z_ = rig.zurron[0]
    en_zurron = lambda o: (o.M["Bone_011"] @ z_)[:3] + np.array([0.010, 0.012, 0.160])
    en_palma = lambda o: agarre_izq(o.M, rig) + np.array([-0.055, 0.050, 0.205])
    return {
        "cadera": cl((0, G_CAD), (PASA, (0, 0.0, -0.045)), (P1, (0.0, 0.030, -0.125)), (METE, (0.0, 0.0, -0.085)), (P3, (-0.010, 0.035, -0.080)), (GIRO + 0.20, (0.010, 0.040, -0.068)), (s - 0.20, (0.010, 0.045, -0.072)),
                     (s, (0.0, -0.030, -0.085)), (P5, (0.0, -0.095, -0.090)), (s + 0.20, (0.0, -0.100, -0.105)), (P6, (0.0, -0.030, -0.170)), (P6 + 0.12, (0.0, -0.025, -0.165)), (FIN, G_CAD)),
        "cadera_giro": cl((0, G_CADG), (P1, (-22, 8, 0)), (METE, (-20, 6, 0)), (P3, (-32, 2, 2)), (GIRO + 0.20, (-30, 0, 2)), (s - 0.20, (-34, -2, 3)), (s, (-8, 4, 0)), (P5, (2, 6, -2)), (s + 0.22, (4, 8, -2)), (P6, (-16, 12, 0)), (FIN, G_CADG)),
        "torso": cl((0, G_TOR), (P1, (-6, 40, 0)), (METE, (-4, 33, 0)), (P3, (-20, -2, 2)), (GIRO + 0.20, (-12, -6, 21)), (s - 0.20, (-18, -10, 22)), (s, (14, -2, 10)), (P5, (40, 0, 0)), (s + 0.22, (40, 10, 0)), (P6, (-4, 38, 0)), (P6 + 0.12, (-6, 36, 0)),
                    (FIN, G_TOR)),
        "cabeza": cl((0, G_CAB), (P1, (-28, 28, 4)), (METE, (-22, 20, 3)), (P3, (-4, 0, 0)), (GIRO + 0.20, (-2, 0, 19)), (s - 0.10, (-2, -2, 20)), (P5, (4, -8, 12)), (s + 0.2, (4, -4, 9)), (P6, (-4, 8, 0)), (P6 + 0.12, (-4, 6, 0)), (FIN, G_CAB)),
        "orejas": cl((0, 0), (P1, 4), (P3, 10), (GIRO + 0.16, 34), (s - 0.1, 34), (P5, 14), (s + 0.3, 4), (s + 0.55, 4), (FIN, 0)),
        "orejas_atras": cl((0, 0), (P1, 12), (METE, 14), (P3, 34), (GIRO + 0.2, 38), (s, 40), (P5, 42), (P6, 44), (P6 + 0.15, 40), (FIN, 0)),
        "bolsa": cl((0, 0), (P1 - 0.06, 0), (P1 + 0.06, 8), (P1 + 0.25, -4), (P1 + 0.45, 0), (s - 0.1, 5), (s + 0.12, -14), (s + 0.35, 8), (s + 0.6, -3), (FIN, 0)),
        "hombro_der": cl((0, 0), (P1, 8), (P3, 10), (GIRO + 0.18, 52), (s - 0.05, 52), (P5, 20), (P6, 2), (FIN, 0)),
        "adelanta_der": cl((0, 0), (s - 0.15, -8), (s, 20), (P5, 38), (s + 0.2, 34), (P6, 6), (FIN, 0)),
        "hombro_izq": cl((0, 0), (P1, 0), (P3, 8), (s, 2), (FIN, 0)),
        # las manos son la muñeca; el puño queda unos 9 cm más allá
        "mano_der": cl((0, G_DER), (PASA, (-0.080, -0.240, 0.560)), (P1 - 0.10, (-0.200, -0.060, 0.660)), (P1 + 0.10, (-0.180, -0.070, 0.640)), (METE, (-0.02, -0.18, 0.55)), (METE + 0.14, (-0.030, -0.200, 0.440)), (P3 - 0.08, (-0.180, 0.120, 0.720)),
                       (P3, (-0.190, 0.135, 0.730)), (GIRO - 0.02, (-0.195, 0.140, 0.740)), (GIRO + 0.18, (-0.185, 0.020, 1.100)), (s - 0.16, (-0.180, 0.040, 1.100)), (s, (-0.170, -0.260, 1.000)), (P5, (-0.120, -0.480, 0.900)),
                       (s + 0.20, (-0.170, -0.440, 0.740)), (P6 - 0.04, (-0.205, -0.120, 0.490)), (P6 + 0.12, (-0.210, -0.110, 0.495)), (FIN - 0.22, (-0.290, -0.090, 0.640)), (FIN, G_DER)),
        "iman_der": [(cl((0, 0), (P1 - 0.12, 0), (P1 - 0.02, 1), (P1 + 0.06, 1), (P1 + 0.16, 0), (FIN, 0)), en_zurron), (cl((0, 0), (METE - 0.16, 0), (METE - 0.03, 1), (METE + 0.02, 1), (METE + 0.10, 0), (FIN, 0)), en_palma)],
        "codo_der": cl((0, (-0.8, 0.6, -0.4)), (P1, (-0.6, 0.7, 0.6)), (METE, (-0.9, 0.5, 0.1)), (P3, (-0.5, 0.7, -0.5)), (GIRO + 0.2, (-0.8, 0.3, 0.0)), (s - 0.10, (-0.8, 0.4, 0.0)), (P5, (-0.7, 0.1, -0.7)), (P6, (-0.9, 0.5, 0.0)),
                       (FIN, (-0.8, 0.6, -0.4))),
        "muneca_der": cl((0, (0, 0, 0)), (GIRO, (0, 0, 0)), (s - 0.10, (-18, 0, 0)), (s + 0.04, (16, 0, 0)), (s + 0.3, (0, 0, 0)), (FIN, (0, 0, 0))),
        "orienta_der": cl((0, (0, 0, -0.7, -0.7, 0.5, 0.5, -0.5)), (P1 - 0.12, (0, 0, -0.3, -1, 0.3, 0.6, -0.4)), (P1, (0.9, 0.1, -0.35, -0.95, 0.3, 0.9, -0.3)), (P1 + 0.16, (0.7, 0.3, -0.6, -0.6, 0.5, 0.2, -0.8)),
                          (METE, (0.9, 0.5, -0.7, -0.5, 0.2, -0.3, -0.95)), (METE + 0.16, (0.5, 0.4, -0.6, -0.6, 0.5, 0.4, -0.7)), (P3, (0.8, 0.45, -0.85, 0.15, 0.85, 0.45, -0.1)), (GIRO + 0.18, (0.85, 0.05, 0.0, 1, 0.5, -0.8, 0)), (s - 0.12, (0.85, 0.05, 0.0, 1, 0.5, -0.8, 0)), (P5, (0.9, 0.0, -0.85, 0.5, 0.35, -0.45, -0.8)), (P6, (0.3, 0, -0.4, -0.9, 0.7, -0.6, 0.2)),
                          (FIN, (0, 0, -0.7, -0.7, 0.5, 0.5, -0.5))),
        "puno_der": cl((0, 1.0), (PASA, 0.9), (PASA + 0.08, 0.3), (P1 - 0.06, 0.15), (COGE, 0.42), (METE - 0.03, 0.42), (METE + 0.05, 0.25), (METE + 0.14, 0.3), (METE + 0.20, 1.0), (s, 1.0), (P5, 0.45), (s + 0.22, 0.6), (P6, 1.0), (FIN, 1.0)),
        "mano_izq": cl((0, G_IZQ), (PASA, (0.075, -0.235, 0.560)), (P1, (0.150, -0.320, 0.500)), (P1 + 0.12, (0.160, -0.270, 0.440)), (METE - 0.10, (0.130, -0.165, 0.400)), (METE, (0.130, -0.165, 0.395)), (P3 - 0.06, (0.090, -0.250, 0.580)),
                       (GIRO, (0.085, -0.265, 0.590)), (GIRO + 0.20, (0.160, -0.330, 0.680)), (s - 0.18, (0.150, -0.340, 0.690)), (P5, (0.150, 0.330, 0.560)), (s + 0.20, (0.160, 0.340, 0.550)), (P6, (0.160, -0.420, 0.440)),
                       (P6 + 0.12, (0.160, -0.415, 0.440)), (FIN, G_IZQ)),
        "codo_izq": cl((0, (0.8, 0.6, -0.4)), (P1, (0.9, 0.3, -0.1)), (METE, (0.8, 0.5, -0.6)), (P3, (0.6, 0.2, -0.8)), (GIRO + 0.2, (0.7, 0.3, -0.7)), (P5, (0.7, 0.4, 0.4)), (P6, (0.8, 0.5, 0.2)), (FIN, (0.8, 0.6, -0.4))),
        "muneca_izq": cl((0, (0, 0, 0)), (GIRO, (0, 0, 0)), (P5, (-10, 0, 0)), (P6, (0, 0, 0)), (FIN, (0, 0, 0))),
        # w, hacia dónde van los dedos, hacia dónde mira la palma
        "orienta_izq": cl((0, (0, 0.1, -0.8, -0.5, -0.6, 0.2, -0.5)), (P1 + 0.08, (0, -0.2, -0.95, -0.1, -0.6, 0.2, 0.2)), (P1 + 0.28, (1, -0.45, -0.85, 0.0, 0, 0, 1)), (METE, (1, -0.50, -0.85, 0.0, 0, 0, 1)), (P3, (1, -0.10, -0.99, 0.05, 0, 0.1, 1)),
                          (GIRO, (1, -0.10, -0.99, 0.05, 0, 0.1, 1)), (GIRO + 0.20, (0.9, 0.1, -0.95, 0.15, -0.35, -0.2, -0.9)), (s - 0.15, (0.9, 0.1, -0.95, 0.15, -0.35, -0.2, -0.9)), (P5, (0, 0.2, 0.7, -0.6, -0.3, 0, -0.9)), (P6, (0.85, 0.1, -0.9, -0.35, -0.2, 0.3, -0.9)), (FIN, (0, 0.1, -0.8, -0.5, -0.6, 0.2, -0.5))),
        "puno_izq": cl((0, 0.45), (PASA - 0.08, 0.2), (PASA + 0.04, 1.0), (P1 + 0.12, 1.0), (P1 + 0.24, 0.30), (GIRO, 0.30), (GIRO + 0.15, 0.05), (s - 0.1, 0.05), (P5, 0.15), (P6, 0.2), (FIN, 0.45)),
        "pie_der": cl((0, G_PD), (0.16, (-0.040, 0.080, 0.022, -30, 8)), (0.34, (-0.055, 0.095, 0, -36, 0)), (P3 - 0.20, (-0.055, 0.095, 0, -36, 0)), (P3 - 0.10, (-0.045, 0.165, 0.030, -40, 6)), (P3, (-0.045, 0.220, 0, -42, 0)),
                      (s - 0.12, (-0.045, 0.220, 0, -42, 2)), (P5, (-0.042, 0.215, 0.022, -28, 24)), (s + 0.20, (-0.040, 0.210, 0.030, -24, 30)), (P6 - 0.10, (-0.040, 0.180, 0.020, -30, 12)), (P6, (-0.040, 0.160, 0, -34, 0)),
                      (FIN - 0.40, (-0.040, 0.160, 0, -34, 0)), (FIN - 0.24, (-0.038, 0.100, 0.025, -30, 6)), (FIN - 0.08, G_PD), (FIN, G_PD)),
        "pie_izq": cl((0, G_PI), (0.22, G_PI), (0.32, (0.032, -0.080, 0.026, 4, -6)), (0.42, (0.036, -0.115, 0, 0, 0)), (P3 + 0.02, (0.036, -0.115, 0, 0, 0)), (P3 + 0.14, (0.030, -0.215, 0.030, 0, -8)), (P3 + 0.24, (0.028, -0.255, 0, 0, 0)),
                      (FIN - 0.58, (0.028, -0.255, 0, 0, 0)), (FIN - 0.45, (0.030, -0.150, 0.028, 4, -4)), (FIN - 0.32, G_PI), (FIN, G_PI)),
    }


def claves_quieto(dur):
    w = 2 * math.pi / dur

    def on(base, amp, fase=0.0, k=1):
        base, amp = np.array(base, float), np.array(amp, float)
        return lambda t: base + amp * math.sin(k * w * t + fase)

    def uno(base, amp, fase=0.0, k=1):
        return lambda t: base + amp * math.sin(k * w * t + fase)
    # todo pasa por la guardia en t = 0, para que el disparo empiece y acabe donde está el reposo
    return {"cadera": on(G_CAD, (0.006, 0, -0.007)), "cadera_giro": on(G_CADG, (1.5, 0, 0)), "torso": on(G_TOR, (1.5, -2.2, 0)), "cabeza": on(G_CAB, (2.5, 1.6, 1.0)),
            "orejas": uno(0, 2.5, 0, 2), "hombro_der": uno(0, 1.5), "hombro_izq": uno(0, 1.5), "mano_der": on(G_DER, (0.004, 0.012, 0.007)), "mano_izq": on(G_IZQ, (0.003, -0.008, 0.008)),
            "codo_der": fijo((-0.8, 0.6, -0.4)), "codo_izq": fijo((0.8, 0.6, -0.4)), "muneca_der": fijo((0, 0, 0)), "muneca_izq": fijo((0, 0, 0)), "puno_der": fijo(1.0), "puno_izq": uno(0.45, 0.04),
            "pie_der": fijo(G_PD), "pie_izq": fijo(G_PI)}


# ------------------------------------------------------------------ hornear clips
def volumen(M, rig):
    """Esferas aplastadas que ocupan tronco y cabeza, para que la honda no los cruce."""
    a = M[P + "Spine"][:3, 3]
    b = M[P + "Head"][:3, 3]
    v = [(np.array([a[0], a[1], 0.50]), np.array([0.215, 0.20, 0.30])), (np.array([b[0], b[1], 1.06]), np.array([0.27, 0.27, 0.27]))]
    for lado in ("Left", "Right"):
        ca, ro, to = (M[P + lado + x][:3, 3] for x in ("UpLeg", "Leg", "Foot"))
        v += [(c_, np.full(3, r)) for c_, r in ((ca * 0.5 + ro * 0.5, 0.105), (ro, 0.10), (ro * 0.5 + to * 0.5, 0.095), (to, 0.09))]
    v.append(((M["Bone_011"] @ rig.zurron[0])[:3], np.full(3, rig.zurron[1])))
    return v


def escribir(arm, rig, nombre, marcos, piedra, solo_honda=False, accion=None):
    """marcos: lista de {hueso: matriz 4x4 en el espacio del esqueleto}; piedra: escala (0 = no está) por fotograma."""
    if arm.animation_data is None:
        arm.animation_data_create()
    ac = accion or bpy.data.actions.new(nombre)
    arm.animation_data.action = ac
    if accion is not None and hasattr(ac, "slots") and len(ac.slots):
        arm.animation_data.action_slot = ac.slots[0]
    inv = {b: np.linalg.inv(rig.R[b]) for b in rig.orden}
    rel = {b: np.linalg.inv(inv[rig.padre[b]] @ rig.R[b]) if rig.padre[b] else inv[b] for b in rig.orden}
    prev = {}
    for f, M in enumerate(marcos):
        for b in rig.orden:
            if b not in M or (solo_honda and not b.startswith("honda") and "RightHand" not in b[len(P):] or (solo_honda and b == P + "RightHand")):
                continue
            pa = rig.padre[b]
            local = rel[b] @ (np.linalg.inv(M[pa]) @ M[b] if pa else M[b])
            pb = arm.pose.bones[b]
            pb.rotation_mode = "QUATERNION"
            m = Matrix(local)
            quat = m.to_quaternion()
            if b in prev and quat.dot(prev[b]) < 0:
                quat.negate()
            prev[b] = quat
            pb.rotation_quaternion = quat
            pb.location = m.to_translation()
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)
            if b == "honda_piedra":
                e = max(piedra[f], 0.001)
                pb.scale = (e, e, e)
                pb.keyframe_insert("scale", frame=f)
    if hasattr(ac, "use_fake_user"):
        ac.use_fake_user = True
    for pb in arm.pose.bones:
        pb.location, pb.rotation_quaternion, pb.scale = (0, 0, 0), (1, 0, 0, 0), (1, 1, 1)
    arm.animation_data.action = None
    return ac


def con_honda(M, sim, rig, piedra_en=None):
    M = dict(M)
    M["honda_mano"] = M[P + "RightHand"] @ np.linalg.inv(rig.R[P + "RightHand"]) @ rig.R["honda_mano"]
    M.update(sim.marcos())
    M["honda_piedra"] = M["honda_bolsa"] @ rig.piedra_local
    if piedra_en is not None:
        pos, w = piedra_en
        X = M["honda_piedra"].copy()
        X[:3, 3] = X[:3, 3] * (1 - w) + pos * w
        M["honda_piedra"] = X
    return M


def bucle(arm, rig, nombre, poses, accion=None, freno=1.6, peso=1.0, xmax=None):
    """Simula la honda tres vueltas sobre un ciclo y guarda la última, cosida para que no salte."""
    n = len(poses)
    G = [agarre_en(M[P + "RightHand"], rig) for M in poses]
    sim = Cuerda(G[0])
    sim.pliega = RECOGE
    for _ in range(FPS):
        sim.paso(G[0], 1.0, False, cuerpo=volumen(poses[0], rig), freno=freno, peso=peso, xmax=xmax)
    hist = []
    for v in range(8):
        for i in range(n):
            sim.paso(G[i], 1.0, False, cuerpo=volumen(poses[i], rig), freno=freno, peso=peso, xmax=xmax)
            hist.append(sim.p - G[i])
        if v >= 2 and np.abs(np.array(hist[-n:]) - np.array(hist[-2 * n:-n])).max() < 0.004:
            break
    ult, ant = np.array(hist[-n:]), np.array(hist[-2 * n:-n])
    res = []
    for i in range(n):
        w = i / n                                                            # al final del ciclo se parece al final del anterior, que es donde empezó
        sim.p = ult[i] * (1 - w) + ant[i] * w + G[i]
        sim.G = G[i]
        res.append(con_honda(poses[i], sim, rig))
    res.append(res[0])
    print("CLIP %-13s %.2f s | entre las dos últimas vueltas cambia %.4f" % (nombre, n / FPS, np.abs(ult - ant).max()), "| suelo %.3f" % min(h[:, 2].min() + g[2] for h, g in zip(hist[-n:], G)))
    return escribir(arm, rig, nombre, res, [0.0] * len(res), accion is not None, accion)


def quieto(arm, rig):
    d = 2.4
    c = claves_quieto(d)
    return bucle(arm, rig, "Idle", [cuerpo_en(rig, i / FPS, c).M for i in range(int(d * FPS))])


def marcha(arm, rig, viejo):
    """Clip de Meshy tal cual, con la honda colgando y la mano derecha cerrada."""
    ac = next(a for a in bpy.data.actions if a.name.split(".")[0].endswith(viejo))
    ac.name = viejo
    arm.animation_data.action = ac
    if hasattr(ac, "slots") and len(ac.slots):
        arm.animation_data.action_slot = ac.slots[0]
    a, b = ac.frame_range
    n = int(round(b - a))
    poses = []
    for i in range(n):
        x = a + (b - a) * i / n
        bpy.context.scene.frame_set(int(x), subframe=x - int(x))
        M = {pb.name: np.array(pb.matrix) for pb in arm.pose.bones if not pb.name.startswith("honda")}
        o = Pose(rig)
        fa = P + "RightForeArm"
        h = P + "RightHand"
        o.M[fa], o.D[fa] = M[fa], M[fa][:3, :3] @ rig.R[fa][:3, :3].T
        o.M[h], o.D[h] = M[h], M[h][:3, :3] @ rig.R[h][:3, :3].T
        muneca = o.D[h] @ o.D[fa].T
        o.puno("Right", 1.0, muneca)
        for k in o.M:
            if k.startswith(h) and k != h:
                M[k] = o.M[k]
        poses.append(M)
    return bucle(arm, rig, viejo, poses, ac, freno=9.0 if viejo == "Walking" else 16.0, peso=2.2 if viejo == "Walking" else 3.0, xmax=-0.31)       # con menos freno, la bolsa volaba a la altura de la cintura


def disparo(arm, rig):
    res, esc, info = _simular(rig, claves_disparo(rig), claves_quieto(2.4))
    o = cuerpo_en(rig, P1, claves_disparo(rig))
    print("ZURRON en P1", np.round((o.M["Bone_011"] @ rig.zurron[0])[:3], 3), "radio %.3f" % rig.zurron[1], "puño", np.round(agarre_en(o.M[P + "RightHand"], rig), 3), "muñeca", np.round(o.M[P + "RightHand"][:3, 3], 3),
          "hombro", np.round(o.M[P + "RightArm"][:3, 3], 3))
    for q, x in (("P4", GIRO + 0.69), ("P5", P5)):
        o = cuerpo_en(rig, x, claves_disparo(rig))
        print("BRAZO", q, "hombro", np.round(o.M[P + "RightArm"][:3, 3], 3), "muñeca", np.round(o.M[P + "RightHand"][:3, 3], 3), "puño", np.round(agarre_en(o.M[P + "RightHand"], rig), 3))
    print("SUELTA %.3f s de %.3f (fracción %.3f) | piedra en %s | sale hacia %s, a %.0f grados del suelo, %.1f u/s" % (
        SUELTA, FIN, SUELTA / FIN, np.round(info["piedra"], 3), np.round(norm(info["velocidad"]), 2), math.degrees(math.asin(norm(info["velocidad"])[2])), np.linalg.norm(info["velocidad"])))
    return escribir(arm, rig, "DisparoHonda", res, esc)


def _simular(rig, c, q_):
    n = int(round(FIN * FPS)) + 1
    G0 = agarre_en(cuerpo_en(rig, 0, q_).M[P + "RightHand"], rig)
    sim = Cuerda(G0)
    sim.pliega = RECOGE
    for _ in range(FPS * 2):
        sim.paso(G0, 1.0, False)
    pliegue = cl((0, RECOGE), (P1 + 0.05, RECOGE), (P1 + 0.26, 0.0), (METE + 0.06, 0.0), (P3 - 0.06, 0.7), (GIRO + 0.2, 1.0), (SUELTA, 1.0), (SUELTA + 0.06, 0.1), (P6, 0.25), (FIN - 0.45, 0.3), (FIN - 0.2, RECOGE), (FIN, RECOGE))
    res, esc, info = [], [], {}
    p0 = sim.p - G0
    r_ = lambda t, a, b: float(suave(t, a, b))
    lado = cl((0, (-0.42, 0.90, 0)), (METE, (-0.42, 0.90, 0)), (P3, (-0.80, 0.36, -0.45)), (FIN, (-0.80, 0.36, -0.45)))                # la bolsa en la palma, de L a R
    for f in range(n):
        t = f / FPS
        M = cuerpo_en(rig, t, c).M
        Gd, Gi = agarre_en(M[P + "RightHand"], rig), agarre_izq(M, rig)
        izq = r_(t, PASA - 0.05, PASA + 0.05) * (1 - r_(t, METE + 0.02, METE + 0.06))                                       # en qué mano están los cabos
        G = Gd * (1 - izq) + Gi * izq
        # la izquierda suelta los cabos y recoge la bolsa en la palma; luego la derecha coge los cabos
        libre = r_(t, P1 + 0.16, P1 + 0.26) * (1 - r_(t, METE + 0.08, METE + 0.20))
        tira = 1.0 if libre <= 0 else 1 - libre
        suj = tira if t <= SUELTA else 0.0 if t < FIN - 0.45 else min(r_(t, FIN - 0.45, FIN - 0.22) * 0.9, 1.0) if t < FIN - 0.22 else 1.0
        pa = r_(t, P1 + 0.10, P1 + 0.28) * (1 - r_(t, GIRO - 0.02, GIRO + 0.06))
        vuelca = r_(t, METE + 0.10, P3)
        eje_ = norm(lado(t))
        boca = np.array([-0.45 * vuelca, 0.0, 1.0])
        palma = (Gi + np.array([0, 0, 0.030]), eje_, norm(boca - eje_ * np.dot(boca, eje_)), 1.0 if pa > 0.995 else pa * 0.7) if pa > 0 else None
        sim.pliega = float(np.clip(pliegue(t), 0, 1))
        manda = None
        if GIRO <= t <= SUELTA:
            x = (t - GIRO) / (SUELTA - GIRO)
            fi = math.pi + 2 * math.pi * VUELTAS * (0.25 * x + 0.75 * x ** 2)                                               # acelera
            be, sale = math.radians(SUBE) * r_(t, SUELTA - 0.35, SUELTA), r_(t, SUELTA - 0.25, SUELTA)
            at = np.array([0.0, math.cos(be), -math.sin(be)])                                                               # atrás; delante es -at
            fu, ar = np.array([-1.0, 0.0, 0.0]), np.array([0.0, math.sin(be), math.cos(be)])                                # fuera; dentro pasa por encima de la cabeza

            def rumbo(a):
                e = math.radians((ALZA - LIBRA * math.sin(a)) * (1 - sale))
                return (at * math.cos(a) + fu * math.sin(a)) * math.cos(e) + ar * math.sin(e)
            r, tg = rumbo(fi), norm(rumbo(fi + 0.02) - rumbo(fi - 0.02))
            w = r_(t, GIRO, GIRO + 0.22)
            w_, a_ = abierta(sim.pliega)
            radio = math.sqrt((201 * K) ** 2 - w_ ** 2) + a_
            manda = (G + r * radio * 0.99, tg, 1.0 if w > 0.995 else w)
        lleva = METE <= t <= SUELTA
        cae, antes_ = r_(t, P5 + 0.10, P5 + 0.22), 1 - r_(t, P3 - 0.1, P3)     # freno y peso de más: que cuelgue y no baile
        va_ = 0.30 * r_(t, P5 + 0.14, P5 + 0.26) * (1 - r_(t, FIN - 0.5, FIN - 0.4))
        guia = [("S", (-0.150, -0.170, 0.05), va_), ("R", (-0.140, -0.290, 0.05), va_), ("N", (-0.100, -0.500, 0.03), va_)] if va_ > 0 else None
        antes = sim.p[sim.n["S"]].copy()
        sim.paso(G, suj, lleva, manda, volumen(M, rig) if manda is None and palma is None else None, 1.6 + 7.0 * cae + 9.0 * antes_, 1.0 + 2.5 * cae + 2.5 * antes_, palma=palma, tira=tira, guia=guia,
                 lazo=(norm(M[P + "RightForeArm"][:3, 3] - Gd), 0.95 * r_(t, P3 - 0.12, P3) * (1 - r_(t, P5 + 0.1, P6))))
        w = r_(t, FIN - 0.22, FIN)                                         # al final vuelve justo al reposo del que salió
        p = sim.p.copy()
        if w > 0:
            sim.p = p * (1 - w) + (p0 + G) * w
        va = 1 - r_(t, METE - 0.03, METE + 0.05)
        res.append(con_honda(M, sim, rig, (Gd + np.array([0.0, -0.005, -0.045]), va) if COGE - 0.05 < t < METE + 0.06 else None))
        sim.p = p
        esc.append(r_(t, COGE - 0.04, COGE) if t <= SUELTA else 0.0)
        if abs(t - SUELTA) < 0.5 / FPS:
            info.update(piedra=res[-1]["honda_piedra"][:3, 3], velocidad=(sim.p[sim.n["S"]] - antes) * FPS)
    return res, esc, info


# ------------------------------------------------------------------ ver
def escena_de_luz():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.eevee.taa_render_samples = 12
    w = bpy.data.worlds.new("mundo")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.58, 0.62, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    sc.world = w
    s = bpy.data.lights.new("sol", "SUN")
    s.energy = 3.0
    so = bpy.data.objects.new("sol", s)
    so.rotation_euler = (math.radians(42), 0, math.radians(-35))
    sc.collection.objects.link(so)
    bpy.ops.mesh.primitive_plane_add(size=12)
    m = bpy.data.materials.new("suelo")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.20, 0.27, 0.12, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
    bpy.context.object.data.materials.append(m)
    bpy.context.object.name = "suelo"
    sc.view_settings.view_transform = "Standard"
    c = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    c.data.type = "ORTHO"
    sc.collection.objects.link(c)
    sc.camera = c
    return c


def foto(cam, arm, ac, f, az, el, ancho, lado, centro=(0, 0, 0.72)):
    sc = bpy.context.scene
    arm.animation_data.action = ac
    if hasattr(ac, "slots") and len(ac.slots):
        arm.animation_data.action_slot = ac.slots[0]
    sc.frame_set(f)
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = Vector(centro) + d * 6
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = ancho
    sc.render.resolution_x = sc.render.resolution_y = lado
    sc.render.filepath = os.path.join(bpy.app.tempdir, "foto.png")
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(sc.render.filepath, check_existing=False)
    x = np.empty(lado * lado * 4, np.float32)
    img.pixels.foreach_get(x)
    bpy.data.images.remove(img)
    return x.reshape(lado, lado, 4)[::-1, :, :3]


def hoja(arm, nombre, tiempos, vistas, salida, lado=330, ancho=2.0):
    sys.path.insert(0, os.path.join(AQUI, "..", "comun"))
    from recortes import guardar, texto
    cam = bpy.data.objects.get("cam") or escena_de_luz()
    ac = bpy.data.actions[nombre]
    filas = []
    for az, el in vistas:
        fila = []
        for t in tiempos:
            im = np.ascontiguousarray(foto(cam, arm, ac, int(round(t * FPS)), az, el, ancho, lado))
            try:
                texto(im, 6, 6, "%.2f" % t, (0, 0, 0))
            except Exception:
                pass
            fila.append(im)
        filas.append(np.concatenate(fila, 1))
    ruta = os.path.join(RAIZ, "output", "honda", "hojas", salida + ".png")
    guardar(ruta, np.concatenate(filas, 0).astype(np.float32))
    print("HOJA ->", ruta)


if __name__ == "__main__":
    arg = sys.argv[sys.argv.index("--") + 1:]
    arm, cuerpo, honda, piedra, rig = montar(arg[0])
    if "prueba" in arg:                                                    # solo el disparo, para iterar con comparar_disparo.py
        disparo(arm, rig)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAL, "prueba_disparo.blend"))
        sys.exit(0)
    quieto(arm, rig)
    marcha(arm, rig, "Walking")
    marcha(arm, rig, "Running")
    disparo(arm, rig)
    bpy.context.scene.frame_set(0)
    arm.animation_data.action = bpy.data.actions["Idle"]
    ruta = os.path.join(SAL, "goblin_hondero.glb")
    bpy.ops.object.select_all(action="DESELECT")
    for o in (arm, cuerpo, honda, piedra):
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_yup=True, export_tangents=False, export_animations=True, export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_optimize_animation_size=True, export_vertex_color="NONE", export_attributes=False, export_skins=True, export_def_bones=False,
                              export_rest_position_armature=True)
    print("GLB", ruta, "%.1f MB" % (os.path.getsize(ruta) / 1e6), "huesos", len(arm.data.bones))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SAL, "goblin_hondero.blend"), compress=True)
