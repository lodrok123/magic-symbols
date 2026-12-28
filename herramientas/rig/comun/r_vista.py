# -*- coding: utf-8 -*-
"""Imágenes con rejilla y huesos, hoja de posturas extremas y auditoría de pesos. Usa el taller de herramientas/blender/comun."""
import math
import os

import bpy
import numpy as np
from mathutils import Vector, Matrix

import taller as T
import r_malla as M
from r_malla import ErrorRig

FRENTE, LADO, ESPALDA, PLANTA = (0, 0), (90, 0), (180, 0), (0, 90)


def linea(img, a, b, color, grosor=2):
    h, w = img.shape[:2]
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) + 1
    xs = np.linspace(a[0], b[0], n)
    ys = np.linspace(a[1], b[1], n)
    for dx in range(grosor):
        for dy in range(grosor):
            px = np.round(xs + dx - grosor / 2).astype(int)
            py = np.round(ys + dy - grosor / 2).astype(int)
            m = (px >= 0) & (px < w) & (py >= 0) & (py < h)
            img[py[m], px[m]] = color


class Vista:
    """Ortográfica con proyección conocida: sirve para pintar encima (rejilla, huesos, aristas)."""

    def __init__(self, az, el, centro, ancho, w, h):
        self.az, self.el, self.c, self.ancho, self.w, self.h = az, el, np.array(centro, float), ancho, w, h
        _, self.r, self.u = T._base(az, el)

    def px(self, p):
        q = np.array(p, float) - self.c
        k = self.w / self.ancho
        return (self.w / 2 + float(q @ self.r) * k, self.h / 2 - float(q @ self.u) * k)

    def render(self):
        return np.array(T.render_libre(tuple(self.c), self.az, self.el, self.ancho, self.w, self.h, muestras=8))

    def rejilla(self, img, paso, color=(0.62, 0.62, 0.68)):
        """Líneas cada `paso` unidades en los dos ejes del plano de la vista, con su número."""
        for k, (eje, vertical) in enumerate(((self.r, True), (self.u, False))):
            i = int(np.argmax(np.abs(eje)))
            centro = float(self.c[i])
            medio = (self.w if vertical else self.h) / 2 / self.w * self.ancho
            v = math.ceil((centro - medio) / paso) * paso
            while v <= centro + medio:
                p = self.c.copy()
                p[i] = v
                x, y = self.px(p)
                fuerte = abs(v) < 1e-9
                col = (0.25, 0.25, 0.75) if fuerte else color
                txt = "%s=%g" % ("xyz"[i], round(v, 3))
                if vertical:
                    linea(img, (x, 0), (x, self.h), col, 2 if fuerte else 1)
                    T.texto(img, x + 2, self.h - 12 - (10 if int(round(v / paso)) % 2 else 0), "%g" % round(v, 3), escala=1, fondo=None)
                else:
                    linea(img, (0, y), (self.w, y), col, 2 if fuerte else 1)
                    T.texto(img, 2, y - 10, txt, escala=1, fondo=None)
                v += paso


def paso_de(alto):
    for p in (0.05, 0.1, 0.25, 0.5, 1.0, 5.0, 25.0, 100.0):
        if alto / p <= 22:
            return p
    return alto / 10


def rotulada(img, texto):
    return np.concatenate([T._rotulo([texto], img.shape[1]), img], axis=0).astype(np.float32)


def juntar(ims, columnas):
    alto = max(i.shape[0] for i in ims)
    ancho = max(i.shape[1] for i in ims)
    celdas = []
    for i in ims:
        c = np.full((alto, ancho, 3), 1.0, np.float32)
        c[:i.shape[0], :i.shape[1]] = i
        celdas.append(c)
    while len(celdas) % columnas:
        celdas.append(np.full((alto, ancho, 3), 1.0, np.float32))
    filas = []
    for k in range(0, len(celdas), columnas):
        piezas = []
        for c in celdas[k:k + columnas]:
            piezas += [c, np.full((alto, 8, 3), 0.25, np.float32)]
        filas.append(np.concatenate(piezas[:-1], axis=1))
    return T.apilar(filas)


def vistas_de(P, cuales, lado_px=900, marcas=(), textos=None):
    """Una imagen por vista, con rejilla. P: vértices (para encuadrar). marcas: función(vista, img) por vista."""
    lo, hi = P.min(axis=0), P.max(axis=0)
    c = (lo + hi) / 2
    ext = hi - lo
    paso = paso_de(float(max(ext)))
    salida = []
    for nombre, (az, el) in cuales:
        ancho_v = ext[1] if az in (90, 270) else ext[0]
        alto_v = ext[1] if el == 90 else ext[2]
        ancho_u = max(ancho_v * 1.15, ext.max() * 0.35)
        alto_u = alto_v * 1.12
        ppu = lado_px / max(ancho_u, alto_u)
        w, h = max(360, int(ancho_u * ppu)), max(360, int(alto_u * ppu))
        v = Vista(az, el, c, w / ppu, w, h)
        img = v.render()
        v.rejilla(img, paso)
        for fn in marcas:
            fn(v, img)
        salida.append(rotulada(img, nombre))
    return salida


def dibujar_huesos(huesos, rotulos=True):
    """huesos: [(nombre, cabeza, cola_o_None, lado)] -> función que los pinta."""
    def fn(v, img):
        img[:] = img * 0.55 + 0.45
        v.rejilla(img, paso_de(float(img.shape[0]) / img.shape[1] * v.ancho))
        usados = []
        for nombre, a, b, lado in huesos:
            col = {1: (0.85, 0.1, 0.1), -1: (0.05, 0.35, 0.9), 0: (0.05, 0.5, 0.15)}[lado]
            pa = v.px(a)
            if b is not None:
                linea(img, pa, v.px(b), col, 3)
            x, y = int(pa[0]), int(pa[1])
            img[max(y - 4, 0):y + 4, max(x - 4, 0):x + 4] = (0, 0, 0)
            img[max(y - 2, 0):y + 2, max(x - 2, 0):x + 2] = col
        if not rotulos:
            return
        for nombre, a, b, lado in huesos:
            if not nombre or (lado == -1 and abs(v.az) % 180 == 0) or (lado == -1 and v.az == 90):
                continue
            x, y = v.px(a)
            x += 7 if x >= v.w / 2 else -7 - T.ancho_texto(nombre, 1)
            y -= 5
            while any(abs(y - q) < 10 and abs(x - p) < 60 for p, q in usados):
                y += 10
            usados.append((x, y))
            T.texto(img, x, y, nombre, escala=1, fondo=(1, 1, 1))
    return fn


# ------------------------------------------------------------------ un GLB ya riggeado
def abrir_rig(ruta):
    """-> (armadura, [mallas con piel]), en reposo y sin animación."""
    if not os.path.isfile(ruta):
        raise ErrorRig("No existe %s (¿falta `rigear`?)" % ruta)
    T.nueva()
    bpy.ops.import_scene.gltf(filepath=ruta)
    arms = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    if not arms:
        raise ErrorRig("%s no tiene esqueleto" % ruta)
    arm = arms[0]
    formas = {pb.custom_shape for pb in arm.pose.bones if pb.custom_shape}
    for o in formas:
        o.hide_render = True
    mallas = [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in formas
              and any(m.type == "ARMATURE" for m in o.modifiers)]
    if not mallas:
        raise ErrorRig("%s no tiene ninguna malla con piel" % ruta)
    reposar(arm)
    return arm, mallas


def reposar(arm):
    ad = arm.animation_data
    if ad:
        ad.action = None
        ad.use_nla = False
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix()
    bpy.context.view_layer.update()


def deformados(mallas):
    dg = bpy.context.evaluated_depsgraph_get()
    out = []
    for o in mallas:
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        a = np.empty(len(me.vertices) * 3, np.float64)
        me.vertices.foreach_get("co", a)
        m = np.array(ev.matrix_world)
        out.append(a.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3])
        ev.to_mesh_clear()
    return np.concatenate(out)


def aristas(mallas):
    out, base = [], 0
    for o in mallas:
        a = np.empty(len(o.data.edges) * 2, np.int64)
        o.data.edges.foreach_get("vertices", a)
        out.append(a.reshape(-1, 2) + base)
        base += len(o.data.vertices)
    return np.concatenate(out)


def pesos_de(mallas):
    W = []
    for o in mallas:
        nombres = [g.name for g in o.vertex_groups]
        W += [{nombres[g.group]: g.weight for g in v.groups if g.weight > 1e-4} for v in o.data.vertices]
    return W


def corto(n):
    return n.replace("mixamorig:", "").replace("mixamorig_", "")


class Posador:
    def __init__(self, arm):
        self.arm = arm
        nombres = arm.pose.bones.keys()
        self.pre = next((p for p in ("mixamorig:", "mixamorig_") if any(n.startswith(p) for n in nombres)), "")
        self.inv = arm.matrix_world.to_3x3().normalized().inverted()

    def pb(self, n):
        return self.arm.pose.bones.get(self.pre + n)

    def _rotar(self, pb, q):
        h = pb.head.copy()
        pb.matrix = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ pb.matrix
        bpy.context.view_layer.update()

    def apuntar(self, hueso, hijo, direccion):
        """Lleva el tramo hueso->hijo a una dirección del MUNDO (así no importa el roll de cada rig)."""
        a, b = self.pb(hueso), self.pb(hijo)
        if a and b:
            self._rotar(a, (b.head - a.head).rotation_difference(self.inv @ Vector(direccion).normalized()))

    def girar(self, hueso, eje, grados):
        a = self.pb(hueso)
        if a:
            from mathutils import Quaternion
            self._rotar(a, Quaternion(self.inv @ Vector(eje), math.radians(grados)))


def posturas_bipedo(p):
    def brazos(dir_x, dir_y, dir_z, codo=None):
        for lado, s in (("Left", 1), ("Right", -1)):
            p.apuntar(lado + "Arm", lado + "ForeArm", (dir_x * s, dir_y, dir_z))
            d = codo or (dir_x, dir_y, dir_z)
            p.apuntar(lado + "ForeArm", lado + "Hand", (d[0] * s, d[1], d[2]))

    def pierna(lado, muslo, espinilla):
        p.apuntar(lado + "UpLeg", lado + "Leg", muslo)
        p.apuntar(lado + "Leg", lado + "Foot", espinilla)

    def zancada():
        pierna("Left", (0.05, -0.7, -0.7), (0, -0.1, -1))
        pierna("Right", (-0.05, 0.6, -0.8), (0, 0.9, -0.45))
        brazos(0.35, 0.0, -0.9)
        p.apuntar("LeftArm", "LeftForeArm", (0.3, 0.6, -0.7))
        p.apuntar("RightArm", "RightForeArm", (-0.3, -0.6, -0.7))

    def sentadilla():
        p.girar("Spine", (1, 0, 0), 18)
        pierna("Left", (0.3, -1, -0.1), (0, 0.55, -0.85))
        pierna("Right", (-0.3, -1, -0.1), (0, 0.55, -0.85))
        brazos(0.3, -0.9, -0.2)

    def cintura():
        for n in ("Spine", "Spine1", "Spine2"):
            p.girar(n, (0, 0, 1), 20)

    def cabeza():
        p.girar("Neck", (0, 0, 1), 20)
        p.girar("Head", (0, 0, 1), 35)
        p.girar("Head", (1, 0, 0), 22)

    return [("reposo", lambda: None), ("brazos arriba", lambda: brazos(0.3, 0.0, 1.0)),
            ("brazos a los lados", lambda: brazos(1.0, 0.0, 0.0)), ("zancada", zancada), ("sentadilla", sentadilla),
            ("giro de cintura", cintura), ("cabeza girada", cabeza)]


def posturas_cuadrupedo(p, clips):
    X = (1, 0, 0)     # +grados: la pata va hacia atrás; el morro baja

    def patas(del_l, del_r, tra_l, tra_r, rod_del=0, rod_tra=0):
        for lado, a, b in (("L", del_l, tra_l), ("R", del_r, tra_r)):
            p.girar("FrontShoulder." + lado, X, a * 0.35)
            p.girar("FrontUpperLeg." + lado, X, a * 0.65)
            p.girar("FrontLowerLeg." + lado, X, rod_del)
            p.girar("BackShoulder." + lado, X, b * 0.35)
            p.girar("BackLeg." + lado, X, b * 0.65)
            p.girar("BackUpperLeg." + lado, X, rod_tra)
            p.girar("BackLowerLeg." + lado, X, -rod_tra)

    def sentado():
        p.girar("Back", X, -22)
        for lado in "LR":
            p.girar("FrontShoulder." + lado, X, 22)
            p.girar("BackShoulder." + lado, X, -20)
            p.girar("BackLeg." + lado, X, -40)
            p.girar("BackUpperLeg." + lado, X, 75)
            p.girar("BackLowerLeg." + lado, X, -55)

    def cabeza_abajo():
        # sin girar Head: en el Wolf las orejas cuelgan de Neck3 y en una pose a mano se quedarían atrás
        for n in ("Neck1", "Neck2", "Neck3"):
            p.girar(n, X, 22)

    def clip(nombre):
        def fn():
            a = next(x for x in bpy.data.actions if x.name == nombre or x.name.startswith(nombre + "_"))
            ad = p.arm.animation_data or p.arm.animation_data_create()
            ad.action = a
            if len(a.slots):
                ad.action_slot = a.slots[0]
            bpy.context.scene.frame_set(int(sum(a.frame_range) / 2))
            bpy.context.view_layer.update()
        return fn

    lista = [("reposo", lambda: None),
             ("zancada", lambda: patas(-35, 35, 30, -30, rod_del=15, rod_tra=15)),
             ("sentado", sentado), ("cabeza abajo", cabeza_abajo),
             ("salto", lambda: patas(-55, -55, 50, 50, rod_del=50, rod_tra=25))]
    for n in ("Gallop", "Eating"):
        if n in clips:
            lista.append(("clip " + n, clip(n)))
    return lista


def posturas_rigido(arm, piezas):
    lista = [("reposo", lambda: None)]
    p = Posador(arm)
    for q in piezas:
        if q.get("padre"):
            lista.append(("%s a %g grados" % (q["nombre"], q.get("angulo", 90)),
                          lambda q=q: p.girar(q["nombre"], q.get("eje", (1, 0, 0)), q.get("angulo", 90))))
    return lista


def hoja_poses(ruta_glb, salida, tipo, piezas=None):
    """Hoja de posturas extremas; en rojo las aristas que se estiran más del 60 %. Devuelve las líneas de la tabla."""
    arm, mallas = abrir_rig(ruta_glb)
    R = deformados(mallas)
    E = aristas(mallas)
    W = pesos_de(mallas)
    dom = [corto(max(w, key=w.get)) if w else "(sin peso)" for w in W]
    alto = float(np.ptp(R[:, 2]))
    largo0 = np.linalg.norm(R[E[:, 0]] - R[E[:, 1]], axis=1)
    if tipo == "rigido":
        posturas = posturas_rigido(arm, piezas)
    elif tipo == "cuadrupedo":
        posturas = posturas_cuadrupedo(Posador(arm), {a.name for a in bpy.data.actions})
    else:
        posturas = posturas_bipedo(Posador(arm))
    celdas, tabla = [], []
    for nombre, fn in posturas:
        reposar(arm)
        fn()
        P = deformados(mallas)
        largo = np.linalg.norm(P[E[:, 0]] - P[E[:, 1]], axis=1)
        razon = largo / np.maximum(largo0, 1e-9)
        mal = np.where((razon > 1.6) & (largo - largo0 > 0.006 * alto))[0]
        zonas = {}
        for i in mal:
            a, b = E[i]
            z = dom[a] if dom[a] == dom[b] else " / ".join(sorted((dom[a], dom[b])))
            n, m = zonas.get(z, (0, 0.0))
            zonas[z] = (n + 1, max(m, float(razon[i])))
        tabla.append("%-20s %5d aristas estiradas (%.2f %%)" % (nombre, len(mal), 100.0 * len(mal) / len(E)))
        for z, (n, m) in sorted(zonas.items(), key=lambda t: -t[1][0])[:5]:
            tabla.append("      %5d  x%-5.1f %s" % (n, m, z))
        lo, hi = P.min(axis=0), P.max(axis=0)
        c = (lo + hi) / 2
        ambos = []
        for az, el in ((35, 10), (90, 0)):
            _, r, u = T._base(az, el)
            lado = max(float(np.ptp(P @ r)), float(np.ptp(P @ u))) * 1.1
            v = Vista(az, el, c, lado, 420, 420)
            img = v.render()
            for i in mal:
                linea(img, v.px(P[E[i, 0]]), v.px(P[E[i, 1]]), (1.0, 0.0, 0.0), 2)
            ambos.append(img)
        fila = np.concatenate([ambos[0], np.full((420, 4, 3), 0.6, np.float32), ambos[1]], axis=1)
        celdas.append(rotulada(fila, "%s | %d estiradas" % (nombre, len(mal))))
    reposar(arm)
    T.guardar(salida, juntar(celdas, 2))
    return tabla


# ------------------------------------------------------------------ auditoría (las ideas de medidas_pesos_rig.gd)
def revisar(ruta_glb):
    """-> [(ok, texto)]."""
    arm, mallas = abrir_rig(ruta_glb)
    P = deformados(mallas)
    W = pesos_de(mallas)
    E = aristas(mallas)
    H = float(np.ptp(P[:, 2]))
    suelo = float(P[:, 2].min())
    mw = arm.matrix_world
    cab = {b.name: np.array(mw @ b.head_local) for b in arm.data.bones}
    colas = {b.name: ([cab[c.name] for c in b.children] or [np.array(mw @ b.tail_local)]) for b in arm.data.bones}
    n = len(P)
    out = []

    def punto(ok, texto):
        out.append((bool(ok), texto))

    nombres = [corto(x) for x in cab]
    mixamo = any("mixamorig" in x for x in cab)
    wolf = "Ear1.L" in cab
    mas4 = sum(len(w) > 4 for w in W)
    punto(mas4 == 0, "influencias: %d vértices con más de 4 huesos" % mas4)
    sin = sum(not w for w in W)
    punto(sin == 0, "sin peso: %d vértices" % sin)
    malos = sum(1 for w in W if w and abs(sum(w.values()) - 1) > 0.02)
    punto(malos == 0, "suma de pesos: %d vértices que no suman 1" % malos)
    if not (mixamo or wolf):
        rig = sum(len(w) != 1 for w in W)
        punto(rig == 0, "piezas rígidas: %d vértices con más de un hueso" % rig)
        return out

    def lado_de(nombre):
        c = corto(nombre)
        if c.startswith("Left") or c.endswith(".L"):
            return 1
        if c.startswith("Right") or c.endswith(".R"):
            return -1
        return 0

    # el margen central (4 % del alto) deja fuera la ingle, donde la pelvis mezcla las dos piernas con razón
    cruz = 0
    for p, w in zip(P, W):
        if abs(p[0]) > 0.04 * H:
            s = 1 if p[0] > 0 else -1
            cruz += sum(v for k, v in w.items() if lado_de(k) == -s) >= 0.25
    punto(cruz <= 0.005 * n, "lado cruzado: %d vértices (%.2f %%) con 25 %% o más del otro lado" % (cruz, 100.0 * cruz / n))

    def dist(p, a, b):
        ab = b - a
        t = max(0.0, min(1.0, float((p - a) @ ab) / max(float(ab @ ab), 1e-12)))
        return float(np.linalg.norm(p - a - ab * t))

    # solo brazos, piernas y (en cuadrúpedos) las cañas: que gorro, capa, falda o pecho cuelguen lejos es normal
    lejos, donde = 0, {}
    for p, w in zip(P, W):
        if not w:
            continue
        k = max(w, key=w.get)
        if not any(q in k for q in (("LowerLeg",) if wolf else ("Arm", "Hand", "Leg", "Foot", "Toe", "Shoulder"))):
            continue
        if min(dist(p, cab[k], c) for c in colas[k]) >= 0.20 * H:
            lejos += 1
            donde[corto(k)] = donde.get(corto(k), 0) + 1
    detalle = ", ".join("%s %d" % t for t in sorted(donde.items(), key=lambda t: -t[1])[:3])
    punto(lejos <= 0.02 * n, "miembros lejos de su hueso (>= 20 %% del alto): %d vértices (%.2f %%) %s" % (lejos, 100.0 * lejos / n, detalle))

    def reparto(mascara, prohibido):
        total = malo = 0.0
        for i in np.where(mascara)[0]:
            for k, v in W[i].items():
                total += v
                if prohibido(corto(k)):
                    malo += v
        return malo / max(total, 1e-9)

    if mixamo:
        pre = next(p for p in ("mixamorig:", "mixamorig_") if any(x.startswith(p) for x in cab))
        for lado, s in (("Left", 1), ("Right", -1)):
            tob = cab[pre + lado + "Foot"]
            m = (P[:, 2] <= tob[2]) & (np.abs(P[:, 0] - tob[0]) <= abs(tob[0]) * 0.9 + 0.01 * H)
            f = reparto(m, lambda k: k == "Hips" or k.startswith("Spine"))
            punto(f <= 0.005, "pie %s: %.2f %% del peso bajo el tobillo es de cadera o columna" % (lado, 100 * f))
            mano = cab[pre + lado + "Hand"]
            fin = cab.get(pre + lado + "HandMiddle1", mano)
            m = np.array([dist(p, mano, fin) <= 0.06 * H for p in P])
            f = reparto(m, lambda k: k.endswith(("UpLeg", "Leg", "Foot", "ToeBase")) or k == "Hips")
            punto(f <= 0.005, "manga %s: %.2f %% del peso junto a la mano es de piernas o cadera" % (lado, 100 * f))
    else:
        for k in ("FrontLowerLeg.L", "FrontLowerLeg.R", "BackLowerLeg.L", "BackLowerLeg.R"):
            fin = colas[k][0]
            zona = (P[:, 2] < suelo + 0.08 * H) & (np.hypot(P[:, 0] - fin[0], P[:, 1] - fin[1]) < 0.10 * H)
            f = reparto(zona, lambda x: not any(q in x for q in PATAS_PIEL))
            punto(f <= 0.02, "zarpa %s: %.2f %% del peso es de algo que no es pata (%d vértices)" % (k, 100 * f, zona.sum()))
    rotas = 0
    for a, b in E:
        wa, wb = W[a], W[b]
        rotas += 1.0 - sum(min(v, wb[k]) for k, v in wa.items() if k in wb) >= 0.75
    # el pelo de placas sueltas de un cuadrúpedo ya da 0,6 % en el jabalí aprobado
    punto(rotas <= (0.01 if wolf else 0.003) * len(E), "desgarros: %d aristas (%.2f %%) cuyos extremos casi no comparten hueso" % (rotas, 100.0 * rotas / len(E)))
    return out


PATAS_PIEL = ("Shoulder", "Leg")
