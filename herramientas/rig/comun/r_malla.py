# -*- coding: utf-8 -*-
"""Lo que se sabe de un GLB antes de riggearlo: cargar, separar los modelos que trae, orientación, tipo y simetría.

Convenio de la casa (Blender): Z arriba, el personaje mira a -Y, pies en z = 0, el lado izquierdo del personaje es +X.
"""
import os
import math

import bpy
import bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.kdtree import KDTree

import taller as T


class ErrorRig(Exception):
    """Error que se enseña tal cual al que lanza la herramienta, sin traza."""


def cargar(ruta):
    """Escena limpia con TODAS las mallas del GLB unidas en un objeto (en reposo, sin esqueleto). -> (objeto, info)."""
    if not os.path.isfile(ruta):
        raise ErrorRig("No existe el archivo %s" % ruta)
    if os.path.splitext(ruta)[1].lower() not in (".glb", ".gltf"):
        raise ErrorRig("Solo .glb o .gltf, y es %s" % ruta)
    T.nueva()
    bpy.ops.import_scene.gltf(filepath=ruta)
    esqueletos = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    formas = {pb.custom_shape for a in esqueletos for pb in a.pose.bones if pb.custom_shape}
    for a in esqueletos:
        a.data.pose_position = "REST"
    bpy.context.view_layer.update()
    mallas = [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in formas]
    if not mallas:
        raise ErrorRig("El GLB no trae ninguna malla: %s" % ruta)
    info = {"mallas": len(mallas), "huesos": [len(a.data.bones) for a in esqueletos],
            "clips": sorted(a.name for a in bpy.data.actions),
            "texturas": sorted("%s %dx%d" % (i.name, i.size[0], i.size[1]) for i in bpy.data.images if i.size[0])}
    for o in mallas:
        mundo = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mundo
        for m in list(o.modifiers):
            o.modifiers.remove(m)
    for o in list(bpy.context.scene.objects):
        if o not in mallas:
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in mallas:
        o.select_set(True)
        if o.data.users > 1:
            o.data = o.data.copy()
    bpy.context.view_layer.objects.active = mallas[0]
    if len(mallas) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.vertex_groups.clear()
    return obj, info


def vertices(obj):
    a = np.empty(len(obj.data.vertices) * 3, np.float64)
    obj.data.vertices.foreach_get("co", a)
    return a.reshape(-1, 3)


def poner_vertices(obj, P):
    obj.data.vertices.foreach_set("co", np.ascontiguousarray(P, np.float32).ravel())
    obj.data.update()


def triangulos(obj):
    obj.data.calc_loop_triangles()
    a = np.empty(len(obj.data.loop_triangles) * 3, np.int64)
    obj.data.loop_triangles.foreach_get("vertices", a)
    return a.reshape(-1, 3)


def muestras(P, Tr, n=150000):
    """Puntos repartidos por la SUPERFICIE (por área): las medidas no dependen de dónde haya más vértices."""
    a, b, c = P[Tr[:, 0]], P[Tr[:, 1]], P[Tr[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    if area.sum() <= 0:
        return P.copy()
    rng = np.random.RandomState(7)
    i = rng.choice(len(Tr), n, p=area / area.sum())
    u, v = rng.rand(n), rng.rand(n)
    fuera = u + v > 1
    u[fuera], v[fuera] = 1 - u[fuera], 1 - v[fuera]
    return a[i] + (b[i] - a[i]) * u[:, None] + (c[i] - a[i]) * v[:, None]


def piezas_sueltas(P, Tr):
    """Componentes conexas soldando por posición (las costuras de UV no separan). -> etiqueta por vértice."""
    esc = max(float(np.ptp(P, axis=0).max()), 1e-9)
    _, sold = np.unique(np.round(P / esc * 20000).astype(np.int64), axis=0, return_inverse=True)
    sold = sold.ravel()
    padre = list(range(int(sold.max()) + 1))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i

    for t in sold[Tr].tolist():
        a = raiz(t[0])
        for k in t[1:]:
            b = raiz(k)
            if b != a:
                padre[b] = a
    et = np.array([raiz(i) for i in range(len(padre))])[sold]
    return np.unique(et, return_inverse=True)[1].ravel()


def modelos(P, Tr, S):
    """Cuántos MODELOS separados hay (las láminas de vistas de Meshy traen varios en una malla): inundación de una
    rejilla fina de ocupación; lo que abulta menos del 8 % (mechones, hebillas) se pega al grande más cercano.
    -> etiqueta por vértice, numeradas de izquierda a derecha (x) y de delante a atrás (y)."""
    todo = np.concatenate([S, P])
    lo = todo.min(axis=0)
    celda = float(np.ptp(todo, axis=0).max()) / 260.0
    C = np.floor((todo - lo) / celda).astype(np.int64) + 1
    base = int(C.max()) + 3
    claves = (C[:, 0] * base + C[:, 1]) * base + C[:, 2]
    unicas, inversa, cuenta = np.unique(claves, return_inverse=True, return_counts=True)
    inversa = inversa.ravel()
    pos = {int(k): i for i, k in enumerate(unicas)}
    saltos = [(dx * base + dy) * base + dz for dx in (-1, 0, 1) for dy in (-1, 0, 1) for dz in (-1, 0, 1)
              if dx or dy or dz]
    et = [-1] * len(unicas)
    n = 0
    lista = unicas.tolist()
    for s in range(len(lista)):
        if et[s] >= 0:
            continue
        et[s] = n
        pila = [lista[s]]
        while pila:
            k = pila.pop()
            for d in saltos:
                j = pos.get(k + d)
                if j is not None and et[j] < 0:
                    et[j] = n
                    pila.append(k + d)
        n += 1
    et = np.array(et)
    punto = et[inversa]
    peso = np.bincount(punto, minlength=n).astype(float)
    cajas = [(todo[punto == i].min(axis=0), todo[punto == i].max(axis=0)) for i in range(n)]
    grandes = [i for i in range(n) if peso[i] >= 0.08 * peso.max()]
    destino = {}
    for i in range(n):
        if i in grandes:
            destino[i] = i
            continue
        c = (cajas[i][0] + cajas[i][1]) / 2
        destino[i] = min(grandes, key=lambda g: np.linalg.norm(np.maximum(0, np.maximum(cajas[g][0] - c, c - cajas[g][1]))))
    orden = sorted(grandes, key=lambda g: (round(float(cajas[g][0][0] + cajas[g][1][0]) / 2 / (celda * 8)),
                                           float(cajas[g][0][1] + cajas[g][1][1])))
    numero = {g: i for i, g in enumerate(orden)}
    mapa = np.array([numero[destino[i]] for i in range(n)])
    return mapa[punto[len(S):]]


def girar(P, grados):
    a = math.radians(grados)
    c, s = round(math.cos(a), 9), round(math.sin(a), 9)
    Q = P.copy()
    Q[:, 0] = c * P[:, 0] - s * P[:, 1]
    Q[:, 1] = s * P[:, 0] + c * P[:, 1]
    return Q


def centrar(P):
    """Caja centrada en x e y, pies en z = 0."""
    lo, hi = P.min(axis=0), P.max(axis=0)
    return P - np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]])


def tipo_de(S):
    """Cuadrúpedo = los apoyos del suelo se separan en delante/detrás Y en izquierda/derecha."""
    Q = centrar(S)
    alto = Q[:, 2].max()
    suelo = Q[Q[:, 2] < alto * 0.08]

    def hueco(eje):
        v = np.sort(suelo[:, eje])
        if len(v) < 20:
            return 0.0
        d = np.diff(v)
        dentro = (np.arange(len(d)) > len(d) * 0.15) & (np.arange(len(d)) < len(d) * 0.85)
        return float(d[dentro].max()) / alto if dentro.any() else 0.0

    ext = np.ptp(Q, axis=0)
    largo = max(ext[0], ext[1])
    corto = max(min(ext[0], ext[1]), 1e-9)
    if hueco(0) > 0.04 and hueco(1) > 0.04 and largo > 0.8 * alto:
        return "cuadrupedo", "cuatro apoyos separados"
    if largo / corto > 1.35 and largo > 1.1 * alto and hueco(0 if ext[0] > ext[1] else 1) > 0.15:
        return "cuadrupedo", "más largo que alto y apoyos delante y detrás"
    return "bipedo", "apoyos en un solo eje"


def giro_bipedo(S):
    """Grados a girar en Z para que mire a -Y: los hombros en X y las puntas de los pies hacia -Y."""
    Q = centrar(S)
    ext = np.ptp(Q, axis=0)
    giro = 90 if ext[0] < ext[1] * 0.8 else 0
    Q = centrar(girar(Q, giro))
    H = Q[:, 2].max()
    # la puntera sobresale de la caña más que el talón. La caña se mide BAJO el bajo de faldas y capas y junto a cada pie
    voto = 0.0
    for s in (1, -1):
        pie = Q[(Q[:, 2] < 0.05 * H) & (Q[:, 0] * s > 0)]
        if len(pie) < 20:
            continue
        x = np.median(pie[:, 0])
        cana = Q[(Q[:, 2] > 0.075 * H) & (Q[:, 2] < 0.11 * H) & (np.abs(Q[:, 0] - x) < 0.07 * H)]
        if len(cana) > 20:
            voto += (pie[:, 1].min() + pie[:, 1].max()) / 2 - (np.percentile(cana[:, 1], 3) + np.percentile(cana[:, 1], 97)) / 2
    if voto > 0:
        giro += 180
    return giro % 360


def giro_cuadrupedo(S):
    """El largo en Y y la cabeza (el extremo con más superficie que la cola) hacia -Y."""
    Q = centrar(S)
    ext = np.ptp(Q, axis=0)
    giro = 90 if ext[0] > ext[1] else 0
    Q = centrar(girar(Q, giro))
    y0, y1 = Q[:, 1].min(), Q[:, 1].max()
    corte = (y1 - y0) * 0.2
    if (Q[:, 1] > y1 - corte).sum() > (Q[:, 1] < y0 + corte).sum():
        giro += 180
    return giro % 360


def simetria(P):
    """Distancia media de cada vértice a su espejo en X, en % del alto. < 1 % es simétrico."""
    Q = centrar(P)
    arbol = KDTree(len(Q))
    for i, p in enumerate(Q.tolist()):
        arbol.insert(p, i)
    arbol.balance()
    paso = max(1, len(Q) // 4000)
    d = [arbol.find((-p[0], p[1], p[2]))[2] for p in Q[::paso].tolist()]
    return 100.0 * float(np.mean(d)) / max(float(np.ptp(Q[:, 2])), 1e-9)


def quedarse_con(obj, mascara):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not mascara[v.index]], context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()


def elegir(ruta, numero):
    """Carga el GLB y deja solo el modelo `numero` (1..N). -> (objeto, info, n_modelos)."""
    """numero 0 = todo lo que haya (objetos: un cofre y su tapa son piezas, no dos modelos)."""
    obj, info = cargar(ruta)
    if numero == 0:
        return obj, info, 1
    P, Tr = vertices(obj), triangulos(obj)
    et = modelos(P, Tr, muestras(P, Tr))
    n = int(et.max()) + 1
    if not 1 <= numero <= n:
        raise ErrorRig("El GLB trae %d modelo(s) y se pide el %d" % (n, numero))
    if n > 1:
        quedarse_con(obj, et == numero - 1)
    return obj, info, n


def exportar_malla(obj, ruta):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    if not obj.data.materials or obj.data.materials[0] is None:
        m = bpy.data.materials.new("sin_material")
        m.use_nodes = True
        obj.data.materials.clear()
        obj.data.materials.append(m)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_animations=False,
                              export_image_format="AUTO")
