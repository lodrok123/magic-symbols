# -*- coding: utf-8 -*-
"""Cuadrúpedo: el método de herramientas/rig/rigar_jabali.py hecho general. Esqueleto «Wolf» de emberheart.glb con sus
clips; cada hueso se recoloca en la anatomía nueva conservando dirección y giro; pesos propios por distancia.

Las medidas anatómicas (y0, y1, ydel, ytra, grupa, barriga, lomo, patas, orejas) van en la ficha y se pueden corregir;
los cortes del cuerpo a lo largo de Y se miden de la malla al vuelo.
"""
import os

import bpy
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

import r_malla as M
from r_malla import ErrorRig

NO_DEFORMAN = ("Body", "PoleTarget", "IK", "FF")
PATAS = ("FrontShoulder", "FrontUpperLeg", "FrontLowerLeg", "BackShoulder", "BackLeg", "BackUpperLeg",
         "BackLowerLeg", "IKFrontLeg", "IKBackLeg", "FF.", "FFB.", "PoleTarget")
CLAVES_PATA = ("delL", "delR", "traL", "traR")
ESCALARES = ("y0", "y1", "ydel", "ytra", "grupa", "barriga", "lomo")


def estadisticas(V):
    """Medidas de un cuadrúpedo que mira a -Y con Z arriba. V: array (N,3)."""
    x, y, z = V[:, 0], V[:, 1], V[:, 2]
    suelo, techo = float(z.min()), float(z.max())
    y0, y1 = float(y.min()), float(y.max())
    cx = float(x.min() + x.max()) / 2
    largo, alto = y1 - y0, techo - suelo
    ymed = (y0 + y1) / 2
    centro = (np.abs(x - cx) < 0.08 * largo) & (np.abs(y - ymed) < 0.12 * largo)
    if not centro.any():
        raise ErrorRig("No encuentro la barriga: ¿el cuerpo mira a -Y? (revisa \"giro_z\")")
    barriga = float(z[centro].min())
    bajos = V[z < suelo + 0.6 * (barriga - suelo)]
    if len(bajos) < 40:
        raise ErrorRig("No encuentro las patas por debajo de la barriga")
    ymb = float(np.median(bajos[:, 1]))
    patas = {}
    for lado, sx in (("L", 1), ("R", -1)):
        for tren, sy in (("del", -1), ("tra", 1)):
            g = bajos[((bajos[:, 0] - cx) * sx > 0) & ((bajos[:, 1] - ymb) * sy > 0)]
            if not len(g):
                raise ErrorRig("No encuentro la pata %s%s" % (tren, lado))
            patas[tren + lado] = [float(np.median(g[:, 0])), float(np.median(g[:, 1]))]
    N = 48
    cortes = []
    arriba = V[z > barriga]
    for i in range(N):
        a, b = y0 + largo * i / N, y0 + largo * (i + 1) / N
        s = arriba[(arriba[:, 1] >= a) & (arriba[:, 1] < b)]
        if len(s) < 4:
            cortes.append(None)
            continue
        zmn, zmx = float(s[:, 2].min()), float(s[:, 2].max())
        cortes.append(((a + b) / 2, (zmn + zmx) / 2, max((zmx - zmn) / 2, 1e-4),
                       max(float(s[:, 0].max() - s[:, 0].min()) / 2, 1e-4), zmx))
    for i in range(N):
        if cortes[i] is None:
            j = next((k for k in range(i, N) if cortes[k]), None)
            k = next((k for k in range(i, -1, -1) if cortes[k]), None)
            cortes[i] = ((y0 + largo * (i + 0.5) / N),) + (cortes[j] if j is not None else cortes[k])[1:]
    lis = []
    for i in range(N):
        vec = cortes[max(0, i - 1):i + 2]
        lis.append(tuple([cortes[i][0]] + [sum(c[t] for c in vec) / len(vec) for t in range(1, 5)]))
    amax = max(c[3] for c in lis)
    grupa = next(c[0] for c in reversed(lis) if c[3] > 0.5 * amax)
    ydel = (patas["delL"][1] + patas["delR"][1]) / 2
    ytra = (patas["traL"][1] + patas["traR"][1]) / 2
    lomo = max((c[4] for c in lis if ydel <= c[0] <= ytra), default=techo)
    grupa = float(np.clip(grupa, ytra + 0.03 * largo, y1 - 0.03 * largo))
    return dict(suelo=suelo, techo=techo, y0=y0, y1=y1, cx=cx, barriga=barriga, patas=patas, cortes=lis,
                grupa=grupa, ydel=ydel, ytra=ytra, lomo=lomo, alto=alto, largo=largo)


def importar_donante(ruta):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=ruta)
    nuevos = [o for o in bpy.data.objects if o not in antes]
    arms = [o for o in nuevos if o.type == "ARMATURE"]
    if not arms:
        raise ErrorRig("El donante %s no trae esqueleto" % ruta)
    arm = arms[0]
    formas = {pb.custom_shape for pb in arm.pose.bones if pb.custom_shape}
    mallas = [o for o in nuevos if o.type == "MESH" and o not in formas]
    malla = max(mallas, key=lambda o: len(o.data.vertices))
    faltan = [n for n in ("Body", "Head", "Ear1.L", "FrontUpperLeg.L", "BackLeg.L") if n not in arm.data.bones]
    if faltan:
        raise ErrorRig("El donante no es el esqueleto «Wolf»: le faltan %s" % ", ".join(faltan))
    return arm, malla, nuevos


def verts_mundo(o):
    m = np.array(o.matrix_world)
    V = M.vertices(o)
    return V @ m[:3, :3].T + m[:3, 3]


def estimar(obj, donante):
    """obj ya girado y centrado. -> (ficha parcial, factor de escala, avisos). La malla queda a la talla del lobo."""
    V = M.vertices(obj)
    antes = set(bpy.data.objects)
    arm, malla, nuevos = importar_donante(donante)
    lobo = estadisticas(verts_mundo(malla))
    for o in [o for o in bpy.data.objects if o not in antes]:
        bpy.data.objects.remove(o, do_unlink=True)
    st0 = estadisticas(V)
    k = (lobo["ytra"] - lobo["ydel"]) / (st0["ytra"] - st0["ydel"])
    d = colocar(V, st0, k, (lobo["ytra"] + lobo["ydel"]) / 2)
    M.poner_vertices(obj, d)
    st = estadisticas(d)
    red = lambda v: round(float(v), 4)
    orejas, avisos = {}, []
    for lado, sx in (("L", 1), ("R", -1)):
        medio = suave(st, st["ydel"] - 0.11 * st["largo"])[2]
        c = d[(d[:, 1] < st["ydel"] - 0.04 * st["largo"]) & (d[:, 0] * sx > 0.3 * medio)]
        if not len(c):
            avisos.append("oreja %s sin encontrar: queda donde cae el cuerpo" % lado)
            continue
        orejas[lado] = {"punta": [red(v) for v in c[np.argmax(c[:, 2])]], "largo": red(0.11 * st["alto"])}
    par = {"medidas": {n: red(st[n]) for n in ESCALARES},
           "patas": {n: [red(v) for v in p] for n, p in st["patas"].items()},
           "orejas": orejas}
    return par, float(k), avisos


def colocar(V, st0, k, ymed_lobo):
    """x = 0 en el plano de simetría, suelo en z = 0 y la mitad entre patas donde la del lobo."""
    ymed = (st0["ytra"] + st0["ydel"]) / 2
    return (V - np.array([st0["cx"], ymed, st0["suelo"]])) * k + np.array([0.0, ymed_lobo, 0.0])


def validar(f):
    mal = []
    m, p = f.get("medidas"), f.get("patas")
    if not isinstance(m, dict) or not isinstance(p, dict):
        raise ErrorRig("Ficha mala: un cuadrúpedo necesita los bloques \"medidas\" y \"patas\"")
    mal += ["en \"medidas\" falta %s" % n for n in ESCALARES if not isinstance(m.get(n), (int, float))]
    mal += ["en \"patas\" falta %s ([x, y])" % n for n in CLAVES_PATA if not (isinstance(p.get(n), list) and len(p[n]) == 2)]
    if mal:
        raise ErrorRig("Ficha mala: " + "; ".join(mal))
    orden = ("y0", "ydel", "ytra", "grupa", "y1")
    for a, b in zip(orden, orden[1:]):
        if m[b] <= m[a]:
            mal.append("medidas: %s (%s) tiene que ser mayor que %s (%s); la cabeza mira a -Y" % (b, m[b], a, m[a]))
    if not 0 < m["barriga"] < m["lomo"]:
        mal.append("medidas: hace falta 0 < barriga < lomo")
    for n in CLAVES_PATA:
        if (p[n][0] > 0) != n.endswith("L"):
            mal.append("patas.%s: x=%s; las L van en +X y las R en -X" % (n, p[n][0]))
    if mal:
        raise ErrorRig("Ficha mala: " + "; ".join(mal))


def interp(x, xs, ys):
    """Lineal a trozos con extrapolación por los extremos."""
    if x <= xs[0]:
        i = 0
    elif x >= xs[-1]:
        i = len(xs) - 2
    else:
        i = next(j for j in range(len(xs) - 1) if xs[j] <= x <= xs[j + 1])
    t = (x - xs[i]) / (xs[i + 1] - xs[i])
    return ys[i] + t * (ys[i + 1] - ys[i])


def suave(st, y, radio=5):
    c = st["cortes"]
    n = len(c)
    i = min(max(int((y - st["y0"]) / st["largo"] * n), 0), n - 1)
    vec = c[max(0, i - radio):min(n, i + radio + 1)]
    return tuple(sum(q[t] for q in vec) / len(vec) for t in (1, 2, 3))


def lomo_en(st, y):
    ys = [q[0] for q in st["cortes"]]
    return interp(min(max(y, ys[0]), ys[-1]), ys, [q[4] for q in st["cortes"]])


def rampa(y, a, b):
    return min(max((y - a) / (b - a), 0.0), 1.0)


class Mapa:
    """Lleva un punto de la anatomía del lobo (l) a la del modelo nuevo (j)."""

    def __init__(self, lobo, nuevo):
        self.l, self.j = lobo, nuevo
        self.KL = [lobo[n] for n in ("y0", "ydel", "ytra", "grupa", "y1")]
        self.KJ = [nuevo[n] for n in ("y0", "ydel", "ytra", "grupa", "y1")]

    def cuerpo(self, p):
        l, j = self.l, self.j
        y = interp(p.y, self.KL, self.KJ)
        z = j["barriga"] + (p.z - l["barriga"]) * (j["lomo"] - j["barriga"]) / (l["lomo"] - l["barriga"])
        peso = max(rampa(-p.y, -l["ydel"], -l["ydel"] + 0.11 * l["largo"]),
                   rampa(p.y, l["grupa"] - 0.04 * l["largo"], l["grupa"] + 0.055 * l["largo"]))
        if peso > 0:
            cz_l, gz_l, _ = suave(l, p.y)
            cz_j, gz_j, _ = suave(j, y)
            z = z * (1 - peso) + (cz_j + (p.z - cz_l) * gz_j / gz_l) * peso
        return Vector((p.x * suave(j, y)[2] / suave(l, p.y)[2], y, z))

    def pata(self, p, clave):
        l, j = self.l, self.j
        pl, pj = l["patas"][clave], j["patas"][clave]
        sy = (j["ytra"] - j["ydel"]) / (l["ytra"] - l["ydel"])
        sx = suave(j, pj[1])[2] / suave(l, pl[1])[2]
        kz_l = [l["suelo"], l["barriga"], lomo_en(l, pl[1])]
        kz_j = [0.0, j["barriga"], max(lomo_en(j, pj[1]), j["barriga"] + 1e-3)]
        return Vector((pj[0] + (p.x - pl[0]) * sx, pj[1] + (p.y - pl[1]) * sy, interp(p.z, kz_l, kz_j)))

    def __call__(self, nombre, p):
        if any(q in nombre for q in PATAS):
            clave = ("tra" if "Back" in nombre or nombre.startswith("FFB") else "del") + ("L" if nombre.endswith(".L") else "R")
            return self.pata(p, clave)
        return self.cuerpo(p)


def ajustar_huesos(obj, f, donante):
    """obj ya preparado (talla del lobo). Recoloca los huesos del donante. -> (armadura, orejas, K, objetos a borrar)."""
    validar(f)
    arm, malla, nuevos = importar_donante(donante)
    lobo = estadisticas(verts_mundo(malla))
    st = estadisticas(M.vertices(obj))
    st.update(f["medidas"])
    st["patas"] = f["patas"]
    mapa = Mapa(lobo, st)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    ebs = arm.data.edit_bones
    mw = arm.matrix_world.copy()
    mwi = mw.inverted()
    datos = {e.name: (mw @ e.head, mw @ e.tail, e.z_axis.copy()) for e in ebs}
    for e in ebs:
        e.use_connect = False
    for e in ebs:
        h, t, z = datos[e.name]
        nh, nt = mapa(e.name, h), mapa(e.name, t)
        if (nt - nh).length < 1e-4:
            nt = nh + (t - h).normalized() * 0.01
        e.head, e.tail = mwi @ nh, mwi @ nt
        e.align_roll(z)
    orejas = {}
    for lado, o in (f.get("orejas") or {}).items():
        punta = Vector(o["punta"])
        h1, t4 = datos["Ear1." + lado][0], datos["Ear4." + lado][1]
        largo_l = (t4 - h1).length
        base = punta - (t4 - h1).normalized() * o["largo"]
        orejas[lado] = (base, punta)
        for n in range(1, 5):
            e = ebs["Ear%d.%s" % (n, lado)]
            h, t, z = datos[e.name]
            e.head = mwi @ (base + (punta - base) * ((h - h1).length / largo_l))
            e.tail = mwi @ (base + (punta - base) * ((t - h1).length / largo_l))
            e.align_roll(z)
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in arm.data.bones:
        b.use_deform = not any(b.name.startswith(q) for q in NO_DEFORMAN)
    K = (st["barriga"]) / (lobo["barriga"] - lobo["suelo"])
    basura = [o for o in nuevos if o is not arm]
    return arm, orejas, float(K), basura, st


def dist_seg(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


def pesar(obj, arm, orejas, st):
    """4 huesos más cercanos con peso 1/d^4, un lado no agarra huesos del otro, 4 pasadas de suavizado (con las piezas
    sueltas cosidas por cercanía)."""
    segs = [(b.name, arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local) for b in arm.data.bones if b.use_deform]
    margen = 0.011 * st["largo"]

    def permitido(nombre, p):
        if (nombre.endswith(".L") and p.x < -margen) or (nombre.endswith(".R") and p.x > margen):
            return False
        if nombre.startswith("Ear") and nombre[-1] in orejas:
            base, punta = orejas[nombre[-1]]
            if p.z < base.z - 0.01 * st["alto"] or dist_seg(p, base, punta) > 0.55 * (punta - base).length:
                return False
        return True

    verts = obj.data.vertices
    cos = [v.co.copy() for v in verts]
    pesos = []
    for p in cos:
        ds = sorted((dist_seg(p, a, b), n) for n, a, b in segs if permitido(n, p))
        w = {n: 1.0 / max(d, 1e-3) ** 4 for d, n in ds[:4]}
        s = sum(w.values())
        pesos.append({n: v / s for n, v in w.items()})
    vec = [set() for _ in cos]
    for e in obj.data.edges:
        a, b = e.vertices
        vec[a].add(b)
        vec[b].add(a)
    arbol = KDTree(len(cos))
    for i, p in enumerate(cos):
        arbol.insert(p, i)
    arbol.balance()
    radio = 0.012 * st["largo"]
    for i, p in enumerate(cos):
        for _, j, _ in arbol.find_range(p, radio):
            if j != i:
                vec[i].add(j)
    for _ in range(4):
        nuevos = []
        for i, p in enumerate(cos):
            acc = dict(pesos[i])
            ok = {}
            for j in vec[i]:
                for n, v in pesos[j].items():
                    if n not in ok:
                        ok[n] = permitido(n, p)
                    if ok[n]:
                        acc[n] = acc.get(n, 0.0) + v
            top = sorted(acc.items(), key=lambda kv: -kv[1])[:4]
            s = sum(v for _, v in top)
            nuevos.append({n: v / s for n, v in top})
        pesos = nuevos
    obj.vertex_groups.clear()
    grupos = {n: obj.vertex_groups.new(name=n) for n, _, _ in segs}
    for i, w in enumerate(pesos):
        total = sum(v for v in w.values() if v >= 0.005)
        for n, v in w.items():
            if v >= 0.005:
                grupos[n].add([i], v / total, "REPLACE")


def escalar_traslaciones(K):
    """Las traslaciones de los clips, a la altura de patas del modelo nuevo."""
    for accion in bpy.data.actions:
        for capa in accion.layers:
            for tira in capa.strips:
                for bolsa in tira.channelbags:
                    for fc in bolsa.fcurves:
                        if fc.data_path.endswith(".location"):
                            for k in fc.keyframe_points:
                                k.co[1] *= K
                                k.handle_left[1] *= K
                                k.handle_right[1] *= K
                            fc.update()


def preparar(f, entrada):
    """Carga, elige modelo, gira, escala y coloca. -> objeto."""
    obj, _, _ = M.elegir(entrada, int(f.get("modelo", 1)))
    V = M.girar(M.vertices(obj), float(f.get("giro_z", 0)))
    st0 = estadisticas(V)
    ymed_lobo = float(f["ymed_patas"])
    M.poner_vertices(obj, colocar(V, st0, float(f["escala"]), ymed_lobo))
    obj.name = obj.data.name = "".join(p.capitalize() for p in f["nombre"].split("_"))
    return obj


def rigear(f, entrada, salida, raiz):
    donante = os.path.join(raiz, f.get("donante", "arte/modelos/emberheart.glb"))
    obj = preparar(f, entrada)
    arm, orejas, K, basura, st = ajustar_huesos(obj, f, donante)
    for o in basura:
        bpy.data.objects.remove(o, do_unlink=True)
    if arm.animation_data:
        arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.location, pb.rotation_quaternion, pb.scale = (0, 0, 0), (1, 0, 0, 0), (1, 1, 1)
    pesar(obj, arm, orejas, st)
    mundo = obj.matrix_world.copy()
    obj.parent = arm
    obj.matrix_world = mundo
    obj.modifiers.new("Armature", "ARMATURE").object = arm
    if f.get("escalar_traslaciones"):
        escalar_traslaciones(K)
        print("traslaciones de los clips escaladas a %.3f (alto de patas)" % K)
    for m in obj.data.materials:
        if m and m.use_nodes:
            for n in m.node_tree.nodes:
                if n.type == "TEX_IMAGE" and n.image and max(n.image.size) > f.get("textura_max", 1024):
                    n.image.scale(f.get("textura_max", 1024), f.get("textura_max", 1024))
    for o in bpy.context.scene.objects:
        o.select_set(o in (arm, obj))
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=salida, export_format="GLB", use_selection=True, export_animations=True,
                              export_animation_mode="ACTIONS", export_skins=True, export_yup=True,
                              export_image_format="JPEG", export_jpeg_quality=90)
