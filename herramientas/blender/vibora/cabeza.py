# -*- coding: utf-8 -*-
"""La cabeza: placas encajadas, labios, cejas, sien, ojos, narinas, cuerno, boca, colmillos y lengua.

Las placas se calcan de las ampliaciones x12 de ref/cenital.png y ref/lateral.png y se levantan como
piezas sobre la superficie "desenrollada" de la cabeza: (u, a), con u a lo largo (px lateral) y
a = longitud de arco de la sección medida desde la línea media de arriba (signo = lado).
El color de las piezas va en color de vértice (atributo "Col"), con los mismos albedos que la piel.
"""
import math
import os
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import util
import forma
import piel

A = 12.0                                  # ampliación de los calcos
PX_CEN = 516.0 / 509.0
EJE_CEN = 515.0                           # fila del eje en el calco cenital


def _cen(x, y):
    """Calco cenital -> (u, 'v', semiancho). La mitad de arriba del dibujo se refleja en la otra."""
    return (forma.U0 + (x / A - 9.0) * PX_CEN, "v", (EJE_CEN - y) / A * PX_CEN)


def _lat(x, y):
    """Calco lateral -> (u, 'h', altura)."""
    return (x / A, "h", forma.SUELO_Y - y / A)


# ---------------------------------------------------------------- CALCOS
# Centrales (simétricas): solo la mitad de v>=0, de la punta delantera a la trasera por el borde.
CEN_CENTRO = {
    "frontal": [(540, 515), (556, 445), (615, 378), (700, 368), (775, 400), (838, 462), (852, 515)],
    "larga": [(858, 515), (895, 458), (965, 428), (1070, 425), (1165, 398), (1255, 368), (1318, 385),
              (1362, 448), (1400, 515)],
}
CEN_LADO = {
    "sup3": [(848, 168), (948, 168), (1005, 222), (1095, 345), (1108, 400), (1035, 432), (962, 420),
             (905, 335), (848, 245)],
    "sup4": [(1005, 132), (1078, 108), (1165, 195), (1268, 292), (1272, 342), (1200, 392), (1122, 388),
             (1062, 292), (1002, 205)],
}
def _uh(pts):
    return [(u, "h", h) for u, h in pts]


# costado, directamente en (u, altura): pocas placas y grandes
LAT_TEJA = {
    "tras1": _uh([(55, 39), (62, 43), (72, 43.5), (79, 40), (78, 35), (66, 33.5), (56, 34.5)]),
    "tras2": _uh([(56, 33), (66, 32), (78, 33.5), (80, 28), (76, 25.5), (66, 28), (57, 27)]),
    # morro: cinco placas por lado; "canto" es el filo recto que va de la nariz a la ceja
    "morro_canto": _uh([(13, 29.5), (23, 32.5), (37, 36.5), (37, 33), (24, 29.5), (14, 27)]),
    "morro_punta": _uh([(10, 26.5), (15, 27), (16, 22), (11, 21)]),
    "morro_a": _uh([(24, 28.5), (32, 31), (33, 25.5), (25, 24)]),
    "morro_b": _uh([(33, 31.5), (39, 32.5), (40, 26.5), (34, 25.5)]),
    "morro_c": _uh([(16, 23), (24, 23.5), (31, 24.5), (30, 22), (17, 21)]),
}
# Labio de arriba: una banda continua. Juntas (u) de las placas largas y bajas de delante; detrás van dos
# lóbulos grandes y redondos que suben por la mejilla.
JUNTAS_SUP = [19.0, 29.0, 40.0, 50.0]
U_BANDA = (9.0, 54.0)
# juntas del labio de abajo (u), de delante atrás
JUNTAS_INF = [17.0, 26.0, 36.0, 47.0, 57.0]
LOBULO = [(48.0, 20.5), (50.5, 24.6), (55.5, 27.0), (61.5, 26.8), (65.5, 23.5), (66.5, 18.0), (63.0, 12.2),
          (56.0, 11.9), (49.0, 13.8)]
MEJILLA = [(62.5, 25.0), (68.0, 27.6), (74.5, 26.9), (79.5, 22.8), (80.0, 16.5), (75.5, 12.6), (69.0, 11.4),
           (63.0, 12.2), (64.0, 19.0)]
# la placa de la mandíbula que envuelve el final de la boca (gira con la mandíbula y se mete bajo la mejilla)
CARRILLO = [(50.0, 9.0), (53.0, 13.8), (60.0, 15.2), (65.0, 14.6), (73.0, 14.6), (78.5, 11.8), (79.0, 7.0), (74.0, 2.8),
            (65.0, 2.2), (57.0, 4.6)]
# la gran placa de la sien: punta de flecha hacia atrás, a la altura del ojo, montada sobre el cuello
FINAL = [(72, 43.5), (80, 43), (88, 40), (99.5, 34.5), (93, 28.5), (87, 22.5), (81.5, 17), (79, 19), (79.5, 28),
         (76.5, 37)]

OJO_U, OJO_H = 47.4, 31.6
OJO_R = (5.8, 7.8, 6.7)                    # fondo, largo, alto (px); lo usa también esqueleto.py
OJO_F = (0.80, -0.53, 0.38)                # hacia dónde mira (lado derecho); algo hacia arriba


# ---------------------------------------------------------------- superficie desenrollada
_secciones = {}


def seccion(u):
    k = round(u * 4) / 4
    if k not in _secciones:
        v, h, largo = forma.curva_seccion(k, 400)
        _secciones[k] = (v, h, largo, int(np.argmax(v)))
    return _secciones[k]


def arco(u, clase, x):
    """Longitud de arco (>=0) de un punto dado por semiancho 'v' o altura 'h'."""
    v, h, largo, i = seccion(u)
    if clase == "v":
        x = abs(x)
        if x <= v[i] * 0.97:
            return float(np.interp(x, v[:i + 1], largo[:i + 1]))
        return float(np.interp(v[i] * 0.97, v[:i + 1], largo[:i + 1])) + (x - v[i] * 0.97)
    return float(np.interp(-x, -h, largo))


def punto(u, a):
    v, h, largo, _ = seccion(u)
    s = 1.0 if a >= 0 else -1.0
    return np.array([s * float(np.interp(abs(a), largo, v)), u, float(np.interp(abs(a), largo, h))])


def normal(u, a):
    du = punto(u + 1.2, a) - punto(u - 1.2, a)
    da = punto(u, a + 1.2) - punto(u, a - 1.2)
    n = np.cross(du, da)                       # (v, u, h)
    n /= max(np.linalg.norm(n), 1e-6)
    ref = punto(u, a) - np.array([0.0, u + 4.0, 22.0])
    return n if np.dot(n, ref) > 0 else -n


def a_mundo(p):
    return forma.mundo(p[1], p[0], p[2])


class Superficie:
    def __init__(self, ob):
        me = ob.data
        org = ob.location
        self.bvh = BVHTree.FromPolygons([v.co + org for v in me.vertices],
                                        [list(p.vertices) for p in me.polygons if p.material_index < 3])

    def poner(self, u, a, alto):
        """Punto de la superficie en (u, a) levantado 'alto' px."""
        q = a_mundo(punto(u, a))
        loc = self.bvh.find_nearest(q)[0]
        n = normal(u, a)
        n = Vector((n[0], n[1], n[2]))
        return loc + n * (alto * forma.K), n


class SuperficieFuera(Superficie):
    """Como Superficie, pero sobre la envolvente: rayo desde fuera hacia el eje."""

    def poner(self, u, a, alto):
        q = a_mundo(punto(u, a))
        n = normal(u, a)
        n = Vector((n[0], n[1], n[2]))
        lejos = 9.0 * forma.K
        loc = self.bvh.ray_cast(q + n * lejos, -n, 2 * lejos)[0]
        if loc is None:
            loc = self.bvh.find_nearest(q)[0]
        return loc + n * (alto * forma.K), n


# ---------------------------------------------------------------- polígonos
def poli_ua(pts, lado):
    """[(u, clase, x)] -> [(u, a)] del lado pedido."""
    return [(u, lado * arco(u, c, x)) for u, c, x in pts]


def contorno(poli, n, hueco):
    """Curva redondeada del polígono, repartida en n puntos y metida 'hueco' px hacia dentro."""
    q = np.array(piel.redondear(poli, 6))
    # redondeo suave: mezcla con el polígono recto para que no se hinchen las esquinas
    r = []
    m = len(poli)
    for i in range(m):
        a, b = np.array(poli[i], float), np.array(poli[(i + 1) % m], float)
        for k in range(6):
            r.append(a + (b - a) * k / 6)
    q = 0.55 * q + 0.45 * np.array(r)
    q = np.vstack([q, q[:1]])
    largo = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q, axis=0).T))])
    s = np.linspace(0, largo[-1], n, endpoint=False)
    p = np.stack([np.interp(s, largo, q[:, 0]), np.interp(s, largo, q[:, 1])], axis=1)
    c = p.mean(axis=0)
    d = p - c
    d_n = np.linalg.norm(d, axis=1, keepdims=True)
    p = c + d * (1 - np.minimum(hueco / np.maximum(d_n, 1e-3), 0.3))
    return p, c


# ---------------------------------------------------------------- color y material
def material_piezas(nombre="PielPiezas", rugosidad=0.92, especular=0.08, doble=False):
    m = bpy.data.materials.get(nombre)
    if m:
        return m
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rugosidad
    b.inputs["Specular IOR Level"].default_value = especular
    at = nt.nodes.new("ShaderNodeVertexColor")
    at.layer_name = "Col"
    nt.links.new(at.outputs["Color"], b.inputs["Base Color"])
    m.use_backface_culling = not doble
    return m


def pintar_vertices(ob, rgb):
    """rgb: array (nverts, 3) en sRGB."""
    me = ob.data
    col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    ids = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", ids)
    datos = np.ones((len(ids), 4), np.float32)
    datos[:, :3] = np.clip(rgb[ids], 0, 1)
    col.data.foreach_set("color_srgb", datos.ravel())


def moteado(P, fuerza=1.0, semilla=0):
    """Manchas de pincel sobre puntos (N,3) en px."""
    P = np.array(P, np.float32)
    return 1 + fuerza * (0.17 * (piel.ruido3(P, 7.0, 11 + semilla) - 0.5)
                         + 0.09 * (piel.ruido3(P, 2.8, 12 + semilla) - 0.5))


def px_de(q):
    """Blender -> px (v, u, h)."""
    return (q.x / forma.K, forma.U0 + (q.y + forma.LARGO / 2) / forma.K, q.z / forma.K)


def crear(nombre, col, mat, verts, caras, rgb=None, origen=None, padre=None, suave=True):
    origen = origen if origen is not None else Vector((0, 0, 0))
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([Vector(v) - origen for v in verts], [], caras)
    me.update()
    me.materials.append(mat)
    if suave:
        for p in me.polygons:
            p.use_smooth = True
    ob = bpy.data.objects.new(nombre, me)
    ob.location = origen
    col.objects.link(ob)
    forma.malla_simple(ob)
    if rgb is not None:
        pintar_vertices(ob, np.array(rgb, np.float32))
    if padre is not None:
        ob.parent = padre
        ob.location = origen - padre.location
    return ob


class Lote:
    """Acumula muchas placas en una sola malla."""

    def __init__(self):
        self.v, self.f, self.c = [], [], []

    def placa(self, sup, poli, grosor, color, hueco=0.55, n=22, cola=0.35, semilla=0, tono=None, hecho=None,
              canto=(0.78, 0.86), suelta=False, acento=False, denso=False):
        """poli: [(u, a)]. 'cola' engorda el borde de atrás (teja que monta sobre la siguiente)."""
        if hecho is None:
            cont, centro = contorno(poli, n, hueco)
        else:
            cont, centro, n = hecho, hecho.mean(axis=0), len(hecho)
        u0, u1 = cont[:, 0].min(), cont[:, 0].max()
        base = len(self.v)
        if tono is None:
            tono = 1 + 0.15 * ((math.sin(semilla * 12.9898 + 4.1) * 43758.5453) % 1.0 - 0.5)
        #          fracción, alto, oscurecido
        anillos = [(1.01, -1.2, canto[0]), (1.0, 0.52, canto[1]), (0.90, 0.98, 1.03), (0.55, 1.0, 1.0)]
        puntos = []
        if denso:                                            # aros intermedios: no asoma la piel de debajo
            anillos = anillos[:3] + [(0.75, 0.99, 1.02), (0.55, 1.0, 1.0), (0.28, 1.0, 1.0)]
        for fr, alt, osc in anillos + [(0.0, 1.01, 1.0)]:
            aros = [centro] if fr == 0.0 else centro + (cont - centro) * fr
            for u, a in aros:
                t = (u - u0) / max(u1 - u0, 1)
                al = alt * grosor * (1 - cola / 2 + cola * t) if alt > 0 else alt
                if al > 0 and not suelta:                    # las de la nuca se pegan al cuello
                    al *= 1 - 0.8 * min(max((u - 90) / 16, 0.0), 1.0)
                if al > 0:                                   # cráneo abombado detrás de los ojos
                    al += 1.5 * math.exp(-((u - 76.0) / 11.0) ** 2) * min(max((46 - abs(a)) / 24, 0.0), 1.0)
                q, nn = sup.poner(float(u), float(a), al)
                self.v.append(q)
                puntos.append((px_de(q), osc, nn[2], float(a)))
        P = [p[0] for p in puntos]
        mo = moteado(P)
        # pintado: canto de arriba claro, abajo oscuro; algunas placas teja tiran a naranja
        hs = np.array([p[2] for p in P])
        h0, h1 = hs.min(), max(hs.max(), hs.min() + 3.0)
        mo = mo * (0.95 + 0.09 * ((hs - h0) / (h1 - h0)))
        if acento:
            color = [color[0] * 1.12, color[1] * 1.26, color[2] * 1.08]
        for (p, osc, nz, a), m in zip(puntos, mo):
            # arriba más anaranjada, hacia abajo más granate
            alto_ = min(max((nz - 0.15) / 0.75, 0.0), 1.0)
            matiz = [0.89 + 0.06 * alto_, 0.82 + 0.10 * alto_, 0.89 + 0.04 * alto_] if color[0] > 1.6 * color[1] else [0.95 + 0.07 * alto_] * 3
            self.c.append([c * tono * osc * m * k for c, k in zip(color, matiz)])
        nk = len(anillos)
        for k in range(nk - 1):
            for j in range(n):
                j1 = (j + 1) % n
                self.f.append([base + k * n + j, base + k * n + j1, base + (k + 1) * n + j1, base + (k + 1) * n + j])
        c = base + nk * n
        for j in range(n):
            self.f.append([base + (nk - 1) * n + j, base + (nk - 1) * n + (j + 1) % n, c])

    def objeto(self, nombre, col, padre=None):
        # normales: cada placa es abierta por debajo, así que se orientan hacia fuera a mano
        me = bpy.data.meshes.new(nombre)
        me.from_pydata(self.v, [], self.f)
        me.update()
        centro_u = {}
        malas = []
        for p in me.polygons:
            c = p.center
            fuera = c - Vector((0, c.y + 6 * forma.K, 22 * forma.K))
            if p.normal.dot(fuera) < 0:
                malas.append(p.index)
        # por islas: se decide el giro de cada placa entera
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        malas = set(malas)
        vistas = set()
        for f in bm.faces:
            if f.index in vistas:
                continue
            isla, pila = [f], [f]
            vistas.add(f.index)
            while pila:
                g = pila.pop()
                for e in g.edges:
                    for h in e.link_faces:
                        if h.index not in vistas:
                            vistas.add(h.index)
                            isla.append(h)
                            pila.append(h)
            bmesh.ops.recalc_face_normals(bm, faces=isla)
            bm.normal_update()
            signo = 0.0
            for g in isla:
                c = g.calc_center_median()
                signo += g.normal.dot(c - Vector((0, c.y + 6 * forma.K, 22 * forma.K))) * g.calc_area()
            if signo < 0:
                bmesh.ops.reverse_faces(bm, faces=isla)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(material_piezas())
        for p in me.polygons:
            p.use_smooth = True
        ob = bpy.data.objects.new(nombre, me)
        col.objects.link(ob)
        pintar_vertices(ob, np.array(self.c, np.float32))
        if padre is not None:
            ob.parent = padre
            me.transform(__import__("mathutils").Matrix.Translation(-padre.location))
        return ob


# ---------------------------------------------------------------- lista de placas (también para la piel)
def _labio_h(u):
    return forma.SUELO_Y - forma.LABIO(u)


def _boca_h(u):
    """La línea de la boca con el gesto del dibujo: sube suave por delante y cae hacia la comisura."""
    gesto = 1.7 * math.exp(-((u - 25.0) / 10.0) ** 2) - 1.3 * math.exp(-((u - 53.0) / 13.0) ** 2)
    return forma.SUELO_Y - forma.BOCA(u) + gesto


def borde_labio(u):
    """Borde de arriba del labio (frontera teja / crema): en el morro la teja baja casi hasta la boca y la
    crema nace fina bajo la narina; cada placa dibuja su onda."""
    alto = float(np.interp(u, [9, 14, 19, 26, 34, 42, 50], [0.5, 0.9, 1.9, 3.9, 5.4, 6.2, 6.6]))
    cortes = [9.0] + JUNTAS_SUP + [62.0]
    k = min(max(int(np.searchsorted(cortes, u)) - 1, 0), len(cortes) - 2)
    f = min(max((u - cortes[k]) / (cortes[k + 1] - cortes[k]), 0.0), 1.0)
    onda = 0.75 * math.sin(math.pi * f) ** 0.6 * min(max((u - 14) / 10, 0.0), 1.0)
    return _boca_h(u) + alto + onda - 0.3


def _base_h(u):
    return forma.SUELO_Y - forma.BASE(u)


def labios():
    """Los dos lóbulos de la mejilla: [(polígono (u,a), grosor px, 'arena')]"""
    res = []
    for lado in (1, -1):
        res.append((poli_ua(_uh(LOBULO), lado), 0.95, "arena"))
        res.append((poli_ua(_uh(MEJILLA), lado), 1.25, "arena"))
    return res


def placas_teja():
    """[(polígono (u,a), grosor px)] tal como están calcadas; teselar() las encaja entre sí."""
    res = []
    for nom, pts in LAT_TEJA.items():
        for lado in (1, -1):
            res.append((poli_ua(pts, lado), 1.5))
    for nom, pts in CEN_CENTRO.items():
        m = [_cen(x, y) for x, y in pts]
        der = poli_ua(m, 1)
        izq = [(u, -a) for u, a in der[1:-1]][::-1]
        res.append((der + izq, 2.1 if nom == "larga" else 1.8))
    for nom, pts in CEN_LADO.items():
        for lado in (1, -1):
            res.append((poli_ua([_cen(x, y) for x, y in pts], lado), 1.7))
    return res


def _huella_ceja(lado):
    arriba = [(u, "v", vi) for u, _, _, _, vi, _ in CEJA]
    abajo = [(u, "h", ho) for u, _, _, ho, _, _ in CEJA][::-1]
    return poli_ua(arriba + abajo, lado)


PASO = 0.4
_teselas = []


def teselar():
    """Reparte la teja de la cabeza entre las placas calcadas, para que encajen con surcos estrechos.

    Cada punto de una rejilla (u, a) es de la placa a menor distancia con signo; la ceja, el ojo,
    el cuerno, el labio y el morro quedan fuera. Devuelve [(contorno (N,2), grosor)]."""
    if _teselas:
        return _teselas
    us = np.arange(12.0, 119.0, PASO)
    As = np.arange(-74.0, 74.0, PASO)
    U, Ag = np.meshgrid(us, As, indexing="ij")
    V, H = np.zeros_like(U), np.zeros_like(U)
    for i, u in enumerate(us):
        v, h, largo, _ = seccion(u)
        V[i] = np.interp(np.abs(As), largo, v)
        H[i] = np.interp(np.abs(As), largo, h)
    x, y = U.ravel().astype(np.float32), Ag.ravel().astype(np.float32)
    libre = H > np.array([_labio_h(u) + 0.2 for u in us])[:, None]
    libre &= ((U - 25.5) / 11.0) ** 2 + (V / 10.5) ** 2 > 1                  # cuerno
    libre &= ((U - OJO_U) / 9.8) ** 2 + ((H - OJO_H) / 7.8) ** 2 > 1         # ojo
    libre &= (U > 15.5) | (H > 29)                                           # morro
    for lado in (1, -1):
        libre &= (piel.sd_poligono(x, y, _huella_ceja(lado)) > 0.3).reshape(U.shape)
        libre &= (piel.sd_poligono(x, y, poli_ua(_uh(FINAL), lado)) > 0.6).reshape(U.shape)
    polis = placas_teja()
    D = np.stack([piel.sd_poligono(x, y, p) for p, _ in polis])
    vivos = np.ones(len(polis), bool)
    for _ in range(3):
        d = np.where(vivos[:, None], D, 1e3)
        L = np.argmin(d, axis=0)
        L[(d.min(axis=0) > 9.0) | ~libre.ravel()] = -1
        area = np.bincount(L[L >= 0], minlength=len(polis)) * PASO * PASO
        chicas = vivos & (area < 60.0)                       # menores que la narina y su cerco: fuera
        if not chicas.any():
            break
        vivos &= ~chicas
    L = L.reshape(U.shape)
    n = 28
    for k in np.nonzero(vivos)[0]:
        iu, ia = np.nonzero(L == k)
        if not len(iu):
            continue
        ci, cj = iu.mean(), ia.mean()
        q = np.argmin((iu - ci) ** 2 + (ia - cj) ** 2)
        if L[int(round(ci)), int(round(cj))] != k:
            ci, cj = iu[q], ia[q]
        radios = []
        for t in np.arange(n) * 2 * np.pi / n:
            r = 0.0
            while True:
                i, j = int(round(ci + (r + 1) * np.cos(t))), int(round(cj + (r + 1) * np.sin(t)))
                if not (0 <= i < L.shape[0] and 0 <= j < L.shape[1]) or L[i, j] != k:
                    break
                r += 1
            radios.append(r * PASO)
        radios = np.array(radios)
        radios = np.minimum(radios, 0.5 * radios + 0.5 * np.maximum(np.roll(radios, 2), np.roll(radios, -2)))
        radios = 0.6 * radios + 0.2 * (np.roll(radios, 1) + np.roll(radios, -1))
        radios = np.maximum(radios - 0.05, 0.5)
        t = np.arange(n) * 2 * np.pi / n
        cont = np.stack([us[0] + ci * PASO + radios * np.cos(t), As[0] + cj * PASO + radios * np.sin(t)], axis=1)
        _teselas.append((cont, polis[k][1]))
    return _teselas


def placas():
    """Todo lo que la piel debe oscurecer por debajo: [(polígono (u,a), grosor, clase, hueco)]."""
    res = [(c.tolist(), g, "teja", 0.0) for c, g in teselar()]
    res += [(p, g, c, 0.0) for p, g, c in labios()]
    res += [(poli_ua(_uh(FINAL), lado), 3.0, "teja", 0.0) for lado in (1, -1)]
    return res


def surcos(u, a, arriba_labio):
    """Distancia con signo (px) de los texeles (u, a) a la placa más cercana."""
    res = np.full(u.shape, 1e3, np.float32)
    for poli, _, _, _ in placas():
        p = np.array(poli)
        ids = np.nonzero((u > p[:, 0].min() - 3) & (u < p[:, 0].max() + 3)
                         & (a > p[:, 1].min() - 3) & (a < p[:, 1].max() + 3))[0]
        if len(ids):
            res[ids] = np.minimum(res[ids], piel.sd_poligono(u[ids], a[ids], poli))
    return res


def arcos_de(u, v, h):
    """(u, v, h) de muchos texeles -> a con signo."""
    a = np.zeros(u.shape, np.float32)
    k = np.round(u * 2).astype(np.int32)
    for x in np.unique(k):
        ids = np.nonzero(k == x)[0]
        vv, hh, largo, _ = seccion(x / 2)
        d = (np.abs(v[ids])[:, None] - vv[None, :]) ** 2 + (h[ids][:, None] - hh[None, :]) ** 2
        a[ids] = largo[np.argmin(d, axis=1)]
    return np.where(v < 0, -a, a)


# ---------------------------------------------------------------- CEJA
# (u, alto del canto de dentro, alto de la arista de fuera, alto del borde de abajo, v dentro, v fuera)
CEJA = [(35.0, 36.0, 34.2, 29.6, 17.0, 25.4),
        (40.0, 38.6, 36.4, 30.2, 15.0, 26.8),
        (47.0, 41.8, 39.8, 32.4, 14.0, 28.0),
        (53.0, 44.4, 42.6, 34.8, 14.0, 29.2),
        (59.0, 46.6, 45.0, 37.4, 16.0, 30.6),
        (64.0, 48.0, 46.8, 39.6, 18.0, 32.0),
        (68.0, 48.6, 47.6, 41.4, 20.0, 32.6)]


def ceja(col, lado, color):
    """Una sola placa gruesa en forma de hoja: punta caída hacia el morro y talón redondo atrás."""
    tabla = np.array(CEJA)

    def en(u):
        return [float(np.interp(u, tabla[:, 0], tabla[:, k])) for k in range(1, 6)]

    nom = "D" if lado > 0 else "I"
    u0, u1 = 34.5, 68.0
    t = np.linspace(0, math.pi, 34)
    us = sorted(list((u0 + u1) / 2 - (u1 - u0) / 2 * np.cos(t)) + [50.2, 51.0, 51.8])
    verts, datos = [], []
    for u in us:
        hi, hf, ho, vi, vf = en(u)
        ini = 0.66 + 0.34 * math.sqrt(max(1 - max(1 - (u - u0) / 4.0, 0.0) ** 2, 0.0))
        fin = math.sqrt(max(1 - max((u - (u1 - 2.5)) / 2.5, 0.0) ** 2 * 0.75, 0.0))
        if u <= u0 + 0.01:
            ini = 0.3
        m = max(min(ini, fin), 0.14 if u < 50 else 0.5)
        g = hf - ho                                    # grueso del canto
        perfil = [(vi - 0.5, hi - 5.0, 0.70), (vi, hi - 2.2, 0.85), (vi + 1.0, hi - 0.6, 0.96),
                  (vi + 2.8, hi + 0.3, 1.02), ((vi + vf) / 2, (hi + hf) / 2 + 0.3, 1.05),
                  (vf - 3.0, hf + 0.25, 1.08), (vf - 0.9, hf + 0.15, 1.19), (vf - 0.1, hf - 0.5, 1.17),
                  (vf + 0.35, hf - g * 0.45, 0.93), (vf - 0.1, ho + 1.1, 0.80), (vf - 1.3, ho + 0.05, 0.68),
                  (vf - 3.2, ho - 0.1, 0.55), (vf - 5.5, ho + 0.7, 0.45), (vi + 3.0, ho + 2.4, 0.50)]
        cv = sum(p[0] for p in perfil) / len(perfil)
        ch = sum(p[1] for p in perfil) / len(perfil)
        for v, h, osc in perfil:
            v2, h2 = cv + (v - cv) * m, ch + (h - ch) * m
            sesgo = (v2 - 22.0) * 0.28 * max(0.0, 1.0 - abs(u - 50.5) / 14.0)
            verts.append(forma.mundo(u + sesgo, lado * v2, h2))
            junta = 1 - 0.08 * math.exp(-((u - 51.0) / 0.7) ** 2)         # junta apenas marcada
            datos.append(((v2, u, h2), osc * junta * (0.96 + 0.08 * (u - u0) / (u1 - u0))))
    n = len(verts) // len(us)
    caras = []
    for i in range(len(us) - 1):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            caras.append([a, b, b + n, a + n])
    caras.append(list(range(n))[::-1])
    caras.append([(len(us) - 1) * n + j for j in range(n)])
    mo = moteado([d[0] for d in datos], 0.9, 3)
    rgb = [[c * o * k for c in color] for (_, o), k in zip(datos, mo)]
    ob = crear("Ceja_%s" % nom, col, material_piezas(), verts, caras, rgb)
    _afilar(ob, 55)


def _afilar(ob, grados):
    """Aristas vivas donde el ángulo es grande; el resto suave."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for e in bm.edges:
        e.smooth = len(e.link_faces) != 2 or e.calc_face_angle(0) < math.radians(grados)
    bm.to_mesh(ob.data)
    bm.free()


def _orientar(ob, lado):
    me = ob.data
    s = 0.0
    for p in me.polygons:
        c = p.center + ob.location
        s += p.normal.dot(c - Vector((0, c.y, 22 * forma.K))) * p.area
    if s < 0:
        me.flip_normals()


# ---------------------------------------------------------------- tubos y bolas
def tubo(nombre, col, mat, puntos, radios, color, lados=10, cerrado=True, origen=None, padre=None):
    """Tubo redondo por puntos Blender; radios en px, color(i, j) o fijo."""
    n = len(puntos)
    verts, caras, rgb = [], [], []
    for i, p in enumerate(puntos):
        a = puntos[(i - 1) % n] if (cerrado or i > 0) else p
        b = puntos[(i + 1) % n] if (cerrado or i < n - 1) else p
        t = (b - a).normalized()
        x = t.orthogonal() if i == 0 else prev - t * prev.dot(t)
        if x.length < 0.2:                                   # el marco anterior queda paralelo al giro
            x = t.orthogonal()
        x.normalize()
        prev = x
        y = t.cross(x)
        r = radios[i % len(radios)] * forma.K
        for j in range(lados):
            th = 2 * math.pi * j / lados
            v = p + (x * math.cos(th) + y * math.sin(th)) * r
            verts.append(v)
            rgb.append(color(i, v) if callable(color) else color)
    total = n if cerrado else n - 1
    for i in range(total):
        i1 = (i + 1) % n
        for j in range(lados):
            j1 = (j + 1) % lados
            caras.append([i * lados + j, i * lados + j1, i1 * lados + j1, i1 * lados + j])
    if not cerrado:
        caras.append(list(range(lados))[::-1])
        caras.append([(n - 1) * lados + j for j in range(lados)])
    return crear(nombre, col, mat, verts, caras, rgb, origen, padre)


def bola(nombre, col, mat, centro, ejes, color, seg=28, anillos=18, padre=None):
    """Elipsoide: ejes = (frente, derecha, arriba) ya escalados (Blender)."""
    f, d, a = ejes
    verts, caras, rgb = [], [], []
    for i in range(anillos + 1):
        fi = math.pi * i / anillos
        for j in range(seg):
            th = 2 * math.pi * j / seg
            x, y, z = math.cos(fi), math.sin(fi) * math.cos(th), math.sin(fi) * math.sin(th)
            v = centro + f * x + d * y + a * z
            verts.append(v)
            rgb.append(color(x, y, z) if callable(color) else color)
    for i in range(anillos):
        for j in range(seg):
            j1 = (j + 1) % seg
            caras.append([i * seg + j, i * seg + j1, (i + 1) * seg + j1, (i + 1) * seg + j])
    return crear(nombre, col, mat, verts, caras, rgb, None, padre)


# ---------------------------------------------------------------- OJO
def ojo(sup, col, lado, verde):
    nom = "D" if lado > 0 else "I"
    K = forma.K
    f = Vector((lado * OJO_F[0], OJO_F[1], OJO_F[2])).normalized()
    der = Vector((0, 0, 1)).cross(f).normalized()      # hacia la cola o el morro según el lado
    if der.y * 1 < 0:
        der = -der                                     # siempre hacia la cola
    arr = f.cross(der)
    if arr.z < 0:
        arr = -arr
    a = arco(OJO_U, "h", OJO_H) * lado
    sobre = sup.poner(OJO_U, a, 0.0)[0]
    centro = sobre + f * (0.1 * K)
    R = tuple(r * K for r in OJO_R)

    def c_ojo(x, y, z):
        claro = 1.0 + 0.20 * math.exp(-((z - 0.22) / 0.32) ** 2 - (y / 0.6) ** 2)
        k = claro - 0.34 * min((y * y + z * z) / 0.62, 1.0) ** 2 - 0.40 * float(piel.suave((z - 0.30) / 0.34)) - 0.05 * max(-z, 0)
        return [min(1, c * k) for c in (verde[0] * 0.99, verde[1] * 1.0, verde[2] * 0.96)]

    mat_ojo = material_piezas("OjoVivo", 0.28, 0.35)
    bola("Ojo_" + nom, col, mat_ojo, centro, (f * R[0], der * R[1], arr * R[2]), c_ojo, 26, 16)

    def en_globo(y, z, sale=1.03):
        x = math.sqrt(max(1 - y * y - z * z, 0.02))
        return centro + (f * (x * R[0]) + der * (y * R[1]) + arr * (z * R[2])) * sale

    # pupila: rendija vertical fina
    verts, caras = [], []
    n, m = 18, 4
    for i in range(n + 1):
        t = -1 + 2 * i / n
        for j in range(m + 1):
            w = -1 + 2 * j / m
            y = -0.06 + 0.11 * max(1 - t * t, 0.01) ** 0.8 * w
            verts.append(en_globo(y, 0.71 * t - 0.03, 1.025))
    for i in range(n):
        for j in range(m):
            q = i * (m + 1) + j
            caras.append([q, q + 1, q + m + 2, q + m + 1])
    ob = crear("Pupila_" + nom, col, material_piezas("Pupila2", 0.3, 0.3), verts, caras,
               [[0.10, 0.08, 0.04]] * len(verts))
    if ob.data.polygons[len(ob.data.polygons) // 2].normal.dot(f) < 0:
        ob.data.flip_normals()
    # brillo
    b = en_globo(-0.30, 0.16, 1.045)
    bola("Brillo_" + nom, col, material_piezas("Brillo", 0.2, 0.5), b,
         (f * 0.3 * K, der * 0.75 * K, arr * 0.65 * K), [1.0, 0.98, 0.90], 10, 8)

    # párpados: almendra con el lagrimal (delante) más bajo
    def almendra(t, ey, ez):
        y = math.cos(t) * ey
        z = math.sin(t) * ez * (1 - 0.16 * math.cos(t) ** 2)
        z += 0.13 * y                                   # sube hacia atrás
        return y, z

    pts = []
    for i in range(32):
        y, z = almendra(2 * math.pi * i / 32, 0.87, 0.75)
        pts.append(en_globo(y, z, 1.035))
    tubo("Parpado_" + nom, col, material_piezas(), pts, [0.55], [0.20, 0.11, 0.05], 6)
    teja = piel.ALBEDO["teja"]
    pts, radios = [], []
    for i in range(32):
        t = 2 * math.pi * i / 32
        y, z = almendra(t, 1.03, 0.93)
        pts.append(en_globo(y, z, 1.0))
        radios.append(1.45 if math.sin(t) > 0 else 1.7)
    tubo("Orbita_" + nom, col, material_piezas(), pts, radios,
         lambda i, v: [c * (0.82 + 0.04 * math.sin(i * 1.3)) for c in teja], 8)


def cojin(nombre, col, centro, radios, color, exp=2.4, padre=None, techo=1e3, piso=-1e3):
    """Superelipsoide en px: centro (u, h) sobre el eje y semiejes (u, v, h). Hace el morro romo."""
    uc, hc = centro
    ru, rv, rh = radios
    seg, ani = 32, 18
    verts, caras, datos = [], [], []
    pot = lambda t: math.copysign(abs(t) ** (2 / exp), t)
    for i in range(ani + 1):
        fi = -math.pi / 2 + math.pi * i / ani
        for j in range(seg):
            th = 2 * math.pi * j / seg
            u = uc + ru * pot(math.cos(fi)) * pot(math.cos(th))
            v = rv * pot(math.cos(fi)) * pot(math.sin(th))
            h = max(min(hc + rh * pot(math.sin(fi)), techo), piso)   # que no asome dentro de la boca
            verts.append(forma.mundo(u, v, h))
            datos.append(((v, u, h), 0.86 + 0.19 * min(max((math.sin(fi) + 0.8) / 1.4, 0), 1)))
    for i in range(ani):
        for j in range(seg):
            j1 = (j + 1) % seg
            caras.append([i * seg + j, i * seg + j1, (i + 1) * seg + j1, (i + 1) * seg + j])
    mo = moteado([d[0] for d in datos], 0.8, 9)
    rgb = [[c * o * m for c in color] for (_, o), m in zip(datos, mo)]
    ob = crear(nombre, col, material_piezas(), verts, caras, rgb, None, padre)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(ob.data)
    bm.free()


def carrillo(lote, cuerpo, mand, color):
    """Placas de la mandíbula (rígidas, giran con ella): la redonda detrás de la comisura y las del costado."""
    vs, fs = [], []
    for ob in (cuerpo, mand):
        base = len(vs)
        vs += [v.co + ob.location for v in ob.data.vertices]
        fs += [[base + i for i in p.vertices] for p in ob.data.polygons if p.material_index < 3]
    sup = SuperficieFuera.__new__(SuperficieFuera)
    sup.bvh = BVHTree.FromPolygons(vs, fs)
    for lado in (1, -1):
        poli = poli_ua(_uh(CARRILLO), lado)
        cont, _ = contorno(poli, 30, 0.0)
        lote.placa(sup, poli, 0.95, color, n=30, cola=0.0, semilla=11, tono=1.0, hecho=cont, canto=(0.92, 0.95), denso=True)


def con_peso(ob, peso):
    """Guarda lo que necesita el esqueleto (grupos) y la vista previa (peso_mand, reposo)."""
    a = ob.data.attributes.new("peso_mand", "FLOAT", "POINT")
    a.data.foreach_set("value", np.array(peso, np.float32))
    r = ob.data.attributes.new("reposo", "FLOAT_VECTOR", "POINT")
    r.data.foreach_set("vector", np.array([c for v in ob.data.vertices for c in v.co], np.float32))
    for grupo, fn in (("cabeza", lambda w: 1 - w), ("mandibula", lambda w: w)):
        g = ob.vertex_groups.new(name=grupo)
        for i, w in enumerate(peso):
            g.add([i], fn(w), "REPLACE")


# ---------------------------------------------------------------- MANDÍBULA
U_PUNTA = 14.2
BAJO_MAND = forma.pchip([(14.2, 11.6), (17, 10.2), (22, 8.6), (28, 6.6), (40, 3.2), (55, 0.4), (64, -0.3),
                         (72, -0.5)])


def _menton(u, bajo):
    """Cuánto se retrasa (px) un punto de la punta de la mandíbula; bajo: 0 en la boca, 1 abajo del todo."""
    return (0.2 + 5.3 * min(max(bajo, 0.0), 1.0) ** 2) * max(1 - (u - U_PUNTA) / 11.0, 0.0)


def _perfil_mand(u):
    """(semiancho del borde, altura del borde, altura de abajo, cierre de la punta) en u."""
    k = math.sqrt(max(1 - (1 - min(max((u - U_PUNTA) / 9.5, 0.0), 1.0)) ** 2, 0.0))
    hr, hb = _boca_h(u) - 0.3, BAJO_MAND(u)
    w = forma.punto_superficie(u, hr) - 0.3
    w = max(w, forma.SEMIANCHO(u) * 0.90) * (0.45 + 0.55 * k)
    medio = hb + 0.55 * (hr - hb)
    return w, hr - (hr - medio) * (1 - k) * 0.12, medio + (hb - medio) * k ** 0.45, k


def mandibula(mand):
    """Sustituye la malla de la mandíbula por una pieza maciza acabada en cuchara.

    Mismos huecos de material (0 teja, 1 costado, 2 vientre, 3 boca, 4 borde) y el mismo atlas de
    piel que la de forma.py: V = 0,5 + ángulo, entre las líneas de la boca J2 y NJ-J2."""
    us = [U_PUNTA + d for d in (0.0, 0.15, 0.5, 1.1, 2.0, 3.2, 4.8, 6.8, 9.0)]
    us += list(np.linspace(22.0, 66.0, 20)) + [69.0, forma.U_COMISURA]
    s_de = lambda u: (u - forma.U0) / (forma.U1 - forma.U0)
    n_fuera, n_suelo = 24, 14
    mundo_o = mand.location.copy()
    verts, caras, mats, uvs = [], [], [], []

    def v_uv(t):                                   # t en [-1, 1] alrededor: +1 línea de boca derecha
        jf = 24 - t * (24 - forma.J2)
        return jf / forma.NJ + 0.5 if jf <= 24 else jf / forma.NJ - 0.5

    anillos, suelos = [], []
    for u in us:
        w, hr, hb, k = _perfil_mand(u)
        # vuelta de fuera: del borde derecho, por abajo, al izquierdo
        orig = forma.anillo(u)[forma.J2:forma.NJ - forma.J2 + 1]
        ov = np.array([p[0] for p in orig])
        oh = np.array([p[1] for p in orig])
        mezcla_ = float(piel.suave((u - 62.0) / 10.0))       # atrás se funde con el cuello
        fila = []
        for i in range(n_fuera + 1):
            t = 1 - 2 * i / n_fuera
            th = (1 - abs(t)) * math.pi / 2
            v = w * abs(math.cos(th)) ** (2 / 2.7) * (1 + 0.045 * math.sin(2 * th))
            h = hr - (hr - hb) * abs(math.sin(th)) ** (2 / 2.5)
            v = math.copysign(v, t) if t else 0.0
            if mezcla_ > 0:
                idx = i / n_fuera * (len(orig) - 1)
                v = v * (1 - mezcla_) + float(np.interp(idx, range(len(orig)), ov)) * mezcla_
                h = h * (1 - mezcla_) + float(np.interp(idx, range(len(orig)), oh)) * mezcla_
                v *= 1 - 0.035 * mezcla_
            fila.append(len(verts))
            verts.append(forma.mundo(u + _menton(u, math.sin(th)), v, h))
        anillos.append(fila)
        # borde grueso y suelo de la boca, por dentro
        borde_v, borde_h = abs(verts[fila[0]].x / forma.K), verts[fila[0]].z / forma.K
        hondo = 3.8 * min(1.0, max(u - U_PUNTA - 2, 0) / 20)
        dentro = max(borde_v - 2.9 * min(1.0, 0.4 + 0.6 * k), borde_v * 0.5)
        puntos = [(borde_v - 1.2, borde_h - 0.55)]
        for i in range(n_suelo + 1):
            t = 1 - 2 * i / n_suelo
            puntos.append((dentro * t, max(borde_h - 0.1 * k - hondo * max(1 - t * t, 0.0) ** 0.45,
                                       min(hb + 1.0, borde_h - 0.6))))    # el suelo no atraviesa la barbilla
        puntos.append((-(borde_v - 1.2), borde_h - 0.55))
        suelo = [fila[0]]
        for v, h in puntos:
            suelo.append(len(verts))
            verts.append(forma.mundo(u, v, h))
        suelo.append(fila[-1])
        suelos.append(suelo)

    def cara(ids, mat, uv):
        caras.append(ids)
        mats.append(mat)
        uvs.append(uv)

    for i in range(len(us) - 1):
        a, b = s_de(us[i]), s_de(us[i + 1])
        for j in range(n_fuera):
            v0 = v_uv(1 - 2 * j / n_fuera)
            v1 = v_uv(1 - 2 * (j + 1) / n_fuera)
            if v1 < v0:
                v1 += 1.0                          # costura del vientre
                v0, v1 = 0.0, 1.0 / forma.NJ
            cara([anillos[i][j], anillos[i][j + 1], anillos[i + 1][j + 1], anillos[i + 1][j]], 2,
                 [(a, v0), (a, v1), (b, v1), (b, v0)])
        n = len(suelos[i]) - 1
        for j in range(n):
            mat = 4 if j in (0, n - 1) else 3
            cara([suelos[i][j], suelos[i + 1][j], suelos[i + 1][j + 1], suelos[i][j + 1]], mat, [(0.5, 0.5)] * 4)
    # tapas: punta (roma) y garganta
    w, hr, hb, k = _perfil_mand(U_PUNTA)
    punta = len(verts)
    verts.append(forma.mundo(U_PUNTA + 0.3, 0, (hr + hb) / 2))
    for j in range(n_fuera):
        cara([anillos[0][j], punta, anillos[0][j + 1]], 2, [(0.001, v_uv(0.1))] * 3)
    for j in range(len(suelos[0]) - 1):
        cara([suelos[0][j + 1], punta, suelos[0][j]], 4, [(0.001, v_uv(0.1))] * 3)
    fondo = len(verts)
    verts.append(forma.mundo(forma.U_COMISURA + 1, 0, _boca_h(forma.U_COMISURA) - 5))
    for fila in (anillos[-1], suelos[-1]):
        for j in range(len(fila) - 1):
            ids = [fila[j], fila[j + 1], fondo] if fila is anillos[-1] else [fila[j + 1], fila[j], fondo]
            cara(ids[::-1], 3, [(0.5, 0.5)] * 3)

    me = bpy.data.meshes.new("Mandibula_nueva")
    me.from_pydata([p - mundo_o for p in verts], [], caras)
    me.update()
    for m in mand.data.materials:
        me.materials.append(m)
    uvl = me.uv_layers.new(name="UVMap")
    for poly, mat, uv in zip(me.polygons, mats, uvs):
        poly.material_index = mat
        poly.use_smooth = True
        for li, c in zip(poly.loop_indices, uv):
            uvl.data[li].uv = c
    viejo = mand.data
    mand.data = me
    bpy.data.meshes.remove(viejo)
    me.name = "Mandibula"
    forma.malla_simple(mand)
    # la punta retrasada puede engañar a recalc_face_normals: el volumen tiene que salir positivo
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(mand.data)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(mand.data)
    bm.free()


def _junta(u, juntas):
    """1 en el centro de una juntura. La rejilla de la banda se tuerce en arco (_torcer), así que la juntura
    es una columna suya y sale curva y sin dientes."""
    return max(math.exp(-((u - c) / 0.5) ** 2) for c in juntas)


def _torcer(u, f, curva):
    return u + curva * math.sin(math.pi * min(max(f, 0.0), 1.0) * 0.8)


def _malla_banda(nombre, col, columnas, color, padre=None):
    """columnas: [[(punto Blender, oscurecido)]] con el mismo número de filas cada una."""
    verts, caras, datos = [], [], []
    for c in columnas:
        for q, osc in c:
            verts.append(q)
            datos.append((px_de(q), osc))
    m = len(columnas[0])
    for i in range(len(columnas) - 1):
        for j in range(m - 1):
            a = i * m + j
            caras.append([a, a + m, a + m + 1, a + 1])
    mo = moteado([d[0] for d in datos], 0.55, 17)
    rgb = [[c * o * k for c in color] for (_, o), k in zip(datos, mo)]
    ob = crear(nombre, col, material_piezas(), verts, caras, rgb)
    _orientar_banda(ob)
    if padre is not None:
        ob.parent = padre
        ob.data.transform(__import__("mathutils").Matrix.Translation(-padre.location))
    return ob


def _orientar_banda(ob):
    me = ob.data
    s = 0.0
    for p in me.polygons:
        c = p.center
        s += p.normal.dot(c - Vector((0, c.y + 4 * forma.K, 19 * forma.K))) * p.area
    if s < 0:
        me.flip_normals()


def labio_superior(sup, col, color):
    """Banda continua y lisa del labio de arriba, con junturas finas pintadas, y la línea de la boca."""
    us = sorted(set([round(float(x), 2) for x in np.linspace(*U_BANDA, 64)]
                    + [round(c + d, 2) for c in JUNTAS_SUP for d in (-0.5, 0.0, 0.5, 1.0, 1.5)]))
    for lado, nom in ((1, "D"), (-1, "I")):
        columnas, linea = [], []
        for u in us:
            fino = min(max((u - U_BANDA[0]) / 9.0, 0.0), 1.0)
            bajo_lobulo = float(piel.suave((u - 45.0) / 7.0))        # se mete bajo el lóbulo de la mejilla
            j = _junta(u, JUNTAS_SUP)
            fila = []
            # (fracción de altura, px que sobresale, oscurecido): de dentro de la boca hacia arriba
            for f, sale, osc in ((0.0, -1.6, 0.6), (-0.04, 0.45, 0.78), (0.14, 0.95, 0.95), (0.4, 1.2, 1.02),
                                 (0.68, 1.1, 1.05), (0.9, 0.75, 1.02), (1.0, 0.35, 0.84), (1.02, -0.8, 0.8)):
                ue = _torcer(u, f, 1.5)
                bajo, alto = _boca_h(ue), borde_labio(ue)
                h = bajo + (alto - bajo) * f
                if f == 1.02:
                    h = alto + 0.25
                s = sale * (0.45 + 0.55 * fino) * (1 - 0.75 * bajo_lobulo) if sale > 0 else sale
                q = sup.poner(ue, lado * arco(ue, "h", h), s - 0.22 * j * (sale > 0))[0]
                fila.append((q, osc * (1 - 0.24 * j)))
            columnas.append(fila)
            bajo = _boca_h(u)
            linea.append(sup.poner(u, lado * arco(u, "h", bajo), 0.75 * (0.45 + 0.55 * fino))[0])
        # por delante, bajo el morro, solo un filo de crema: tapa la punta de la piel y cierra la línea
        punta, punta_linea = [], []
        for k in range(12):
            th = math.radians(84) * k / 11
            u, v = 14.0 - 6.1 * math.cos(th), lado * 13.0 * math.sin(th)
            h = _boca_h(max(u, 9.0))
            meter = 1 - 0.10 * float(piel.suave((k - 8) / 3.0))       # las puntas se meten bajo la banda
            punta.append([(forma.mundo(u + du, v * meter * fv, h + dh), o) for du, fv, dh, o in
                          ((1.6, 0.86, -0.1, 0.6), (0.25, 0.98, -0.45, 0.8), (-0.05, 1.0, 0.15, 0.97),
                           (0.0, 0.995, 0.65, 1.02), (0.15, 0.985, 0.95, 1.0), (0.4, 0.97, 1.15, 0.95),
                           (0.8, 0.95, 1.25, 0.85), (1.8, 0.86, 1.2, 0.8))])
            punta_linea.append(forma.mundo(u + 0.45, v * meter * 0.99, h + 0.05))
        _malla_banda("LabioMorro_" + nom, col, punta, color)
        unir = [q for q, u in zip(linea, us) if u > 15.5]
        linea = punta_linea + unir
        _malla_banda("LabioSup_" + nom, col, columnas, color)
        for _ in range(8):
            linea = [linea[0]] + [(a + b * 2 + c) / 4 for a, b, c in zip(linea, linea[1:], linea[2:])] + [linea[-1]]
        # una sola línea fina y marrón, de la punta a la comisura
        radios = [0.14 + 0.16 * min(k / 8.0, 1.0) for k in range(11, -1, -1)] + [0.18 + 0.24 * max(math.sin(math.pi * (u - 7) / 57.0), 0.0) ** 0.5 for u in us if u > 15.5]
        tubo("LineaBoca_" + nom, col, material_piezas(), linea, radios, [0.40, 0.21, 0.12], 4, cerrado=False)


def labio_inferior(col, mand, color):
    """El labio de abajo y la mandíbula son una sola superficie llena: sigue la sección de la mandíbula y
    se funde con ella por abajo."""
    def punto_m(u, th, sale, sube=0.0, ancho=None):
        w, hr, hb, k = _perfil_mand(u)
        hr += 0.3
        c, s = abs(math.cos(th)) ** (2 / 2.7), abs(math.sin(th)) ** (2 / 2.5)
        v = w * c * (1 + 0.045 * math.sin(2 * th))
        h = hr - (hr - 0.3 - hb) * s
        nv, nh = math.cos(th) / max(w, 1), -math.sin(th) / max(hr - hb, 1)
        l = math.hypot(nv, nh)
        return v + sale * nv / l, h + sale * nh / l + sube

    # (ángulo en la sección, px que sobresale, subida, oscurecido): del interior de la boca hacia abajo
    perfil = [(0.0, -1.9, -0.5, 0.7), (0.0, 0.3, 0.05, 0.80), (0.10, 1.25, 0.0, 0.99), (0.26, 1.6, 0.0, 1.05),
              (0.46, 1.5, 0.0, 1.02), (0.68, 1.3, 0.0, 0.97), (0.95, 0.9, 0.0, 0.92), (1.25, 0.1, 0.0, 0.88),
              (1.36, -0.7, 0.0, 0.86)]
    us = sorted(set([round(float(x), 2) for x in np.linspace(15.6, 62.0, 52)]
                    + [U_PUNTA + 0.1, U_PUNTA + 0.4, U_PUNTA + 0.8]
                    + [round(c + d, 2) for c in JUNTAS_INF for d in (-0.5, 0.0, 0.5, 1.0, 1.5)]))

    def columna(u, lado, cierre=1.0, u_real=None):
        fila = []
        fin = 1 - piel.suave((u - 47.0) / 9.0)           # se mete bajo la placa redonda
        j = _junta(u, JUNTAS_INF)
        for i, (th, sale, sube, osc) in enumerate(perfil):
            s = sale if sale < 0 else sale * float(fin) - 0.35 * (1 - float(fin))
            ue = _torcer(u, th / 1.36, 2.2) if u_real is None else u
            v, h = punto_m(ue, th, s - 0.2 * j * (s > 0), sube)
            uu = ue if u_real is None else u_real
            uu += _menton(u if u_real is None else U_PUNTA, th / 1.36)
            fila.append((forma.mundo(uu, lado * v * cierre, h), osc * (1 - 0.23 * j)))
        return fila

    columnas = [columna(u, 1) for u in us[::-1]]
    for i in range(1, 8):                                   # vuelta redonda por la punta
        th = math.pi / 2 * i / 7
        columnas.append(columna(us[0], 1, math.cos(th), us[0] - 1.0 * math.sin(th)))
    for i in range(6, 0, -1):
        th = math.pi / 2 * i / 7
        columnas.append(columna(us[0], -1, math.cos(th), us[0] - 1.0 * math.sin(th)))
    columnas += [columna(u, -1) for u in us]
    _malla_banda("LabioInf", col, columnas, color, padre=mand)


# ---------------------------------------------------------------- NARINA
def narina(sup, col, lado):
    """Rendija alargada en diagonal, con un cerco bajo y ancho."""
    nom = "D" if lado > 0 else "I"
    teja = piel.ALBEDO["teja"]
    giro = math.radians(34)
    u0, h0 = 19.6, 27.0
    c, s = math.cos(giro), math.sin(giro)

    def q(x, y, alto):
        u, h = u0 + x * c - y * s, h0 + x * s + y * c
        return sup.poner(u, lado * arco(u, "h", h), alto)[0]

    verts, caras, rgb = [], [], []
    n = 20
    for r, alto, osc in ((1.0, 1.05, 1.15), (0.65, 1.1, 0.85), (0.0, 1.15, 0.7)):
        for i in range(1 if r == 0 else n):
            t = 2 * math.pi * i / n
            ancho = 0.68 * (1 + 0.25 * math.cos(t))
            verts.append(q(2.45 * r * math.cos(t), ancho * r * math.sin(t), alto))
            rgb.append([0.24 * osc, 0.085 * osc, 0.05 * osc])
    for i in range(n):
        j = (i + 1) % n
        caras.append([i, j, n + j, n + i])
        caras.append([n + i, n + j, 2 * n])
    ob = crear("Narina_" + nom, col, material_piezas(), verts, caras, rgb)
    _orientar(ob, lado)
    cerco = [q(2.8 * math.cos(t), 1.0 * math.sin(t), 0.8) for t in np.linspace(0, 2 * math.pi, 32, endpoint=False)]
    tubo("Narina_reborde_" + nom, col, material_piezas(), cerco,
         [0.38 + 0.12 * max(math.sin(2 * math.pi * i / 32), 0) for i in range(32)],
         [k * 0.98 for k in teja], 8)


# ---------------------------------------------------------------- CUERNO
def textura_cuerno(hueso, atras=0.5):
    """Textura pintada: base más oscura, anillos suaves, grietas en celdas, motas."""
    ancho, alto = 512, 512                               # x = alrededor, y = base->punta
    x, y = np.meshgrid((np.arange(ancho) + 0.5) / ancho, (np.arange(alto) + 0.5) / alto)
    x, y = x.ravel().astype(np.float32), y.ravel().astype(np.float32)
    # sobre un cilindro, para que no haya costura (px aproximados del cuerno)
    r = 12.0 * (1 - 0.8 * y)
    P = np.stack([np.cos(x * 2 * np.pi) * 11, np.sin(x * 2 * np.pi) * 11, y * 58], axis=1).astype(np.float32)
    col = np.array(hueso, np.float32)[None, :] * np.ones((len(x), 3), np.float32)
    base = np.clip(1 - y / 0.62, 0, 1) ** 1.4
    col *= (1 - base[:, None] * np.array([0.11, 0.19, 0.28], np.float32))
    espalda = np.clip(np.cos((x - atras) * 2 * np.pi), 0, 1) ** 1.5 * (1 - 0.6 * y)
    col *= (1 - espalda[:, None] * np.array([0.10, 0.15, 0.20], np.float32))
    col *= (1 + 0.14 * (piel.ruido3(P, 6.0, 21) - 0.5) + 0.08 * (piel.ruido3(P, 2.0, 22) - 0.5))[:, None]
    col *= (1 + 0.07 * piel.suave((y - 0.6) / 0.4))[:, None]
    # corteza de hueso: placas irregulares (celdas de Voronoi), más menudas y marcadas en la base
    rng = np.random.default_rng(7)

    def cilindro(ang, alt):
        rad = 11.0 * (1 - 0.78 * alt)
        return np.stack([np.cos(ang) * rad, np.sin(ang) * rad, alt * 62], axis=-1)

    ns = 230
    alt = rng.random(ns) ** 1.5
    S = cilindro(rng.random(ns) * 2 * np.pi, alt).astype(np.float32)
    tiembla = np.stack([piel.ruido3(P, 3.2, 40 + k) - 0.5 for k in range(3)], axis=1) * 1.1
    Q = cilindro(x * 2 * np.pi, y).astype(np.float32) + tiembla.astype(np.float32)
    f1 = np.full(len(x), 1e9, np.float32)
    f2 = f1.copy()
    cual = np.zeros(len(x), np.int32)
    for k in range(ns):
        d = np.sqrt((((Q - S[k]) * np.array([1.0, 1.0, 0.42], np.float32)) ** 2).sum(axis=1))
        cerca = d < f1
        f2 = np.where(cerca, f1, np.minimum(f2, d))
        cual = np.where(cerca, k, cual)
        f1 = np.where(cerca, d, f1)
    filo = f2 - f1
    # solo quedan trozos sueltos de las grietas que van a lo largo (~30 %)
    fuerza = np.clip(0.95 - y * 0.9, 0.1, 1) * piel.suave((piel.ruido3(P * np.array([1.0, 1.0, 0.6], np.float32),
                                                                      3.6, 25) - 0.59) / 0.10)
    grieta = np.exp(-(filo / 0.30) ** 2) * fuerza
    col *= (1 - grieta[:, None] * np.array([0.22, 0.29, 0.36], np.float32))
    col *= (1 + 0.06 * np.exp(-((filo - 0.9) / 0.4) ** 2) * fuerza)[:, None]
    tono = (rng.random(ns) - 0.5).astype(np.float32)
    col *= (1 + 0.07 * tono[cual])[:, None]
    motas = piel.suave((piel.ruido3(P, 1.3, 26) - 0.80) / 0.08) * np.clip(1.1 - y, 0, 1)
    col *= (1 - 0.14 * motas)[:, None]
    img = np.clip(col, 0, 1).reshape(alto, ancho, 3)
    os.makedirs(piel.MAPAS, exist_ok=True)
    ruta = os.path.join(piel.MAPAS, "cuerno.png")
    util.guardar(ruta, img[::-1])
    return ruta


def cuerno(col, hueso):
    mat = bpy.data.materials.new("Cuerno")
    mat.use_nodes = True
    nt = mat.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.72
    b.inputs["Specular IOR Level"].default_value = 0.15
    ob = forma.barrido(
        "Cuerno", col, mat,
        [(25.5, 0, 28), (21, 0, 39), (18, 0, 49), (17.4, 0, 59), (19.3, 0, 68), (24.6, 0, 76.6)],
        [13.5, 12.6, 11.2, 8.8, 5.8, 0.7], [12.6, 11.4, 9.6, 7.4, 4.8, 0.7], (1, 0, 0), lados=32, n=36)
    # UV: x = alrededor, y = base -> punta (barrido las da al revés)
    uvl = ob.data.uv_layers["UVMap"].data
    for d in uvl:
        d.uv = (d.uv[1], d.uv[0])
    forma.malla_simple(ob)
    # ángulo (u de la textura) de la cara que mira hacia la cola, para oscurecerla
    me = ob.data
    mejor = max(me.polygons, key=lambda p: p.normal.y - abs(p.normal.x))
    atras = float(np.mean([me.uv_layers["UVMap"].data[li].uv[0] for li in mejor.loop_indices]))
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(textura_cuerno([c * 0.95 for c in hueso], atras), check_existing=False)
    t.image.name = "vibora_cuerno"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])


# ---------------------------------------------------------------- BOCA
def colorear_boca(cuerpo, mand):
    """Color de vértice del interior: rojo que se hunde hasta casi negro en la garganta."""
    cerca = np.array([0.55, 0.20, 0.135], np.float32)
    fondo = np.array([0.17, 0.042, 0.030], np.float32)
    for ob in (cuerpo, mand):
        me = ob.data
        col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        datos = np.ones((len(me.loops), 4), np.float32)
        for p in me.polygons:
            if p.material_index == 4:                 # el borde de dentro también es boca: sin rayas crema
                p.material_index = 3
            if p.material_index != 3:
                continue
            for li in p.loop_indices:
                q = me.vertices[me.loops[li].vertex_index].co + ob.location
                v, u, h = px_de(q)
                t = piel.suave((u - 40) / 30.0)
                lado = min(abs(v) / max(forma.SEMIANCHO(min(u, 90)), 1), 1)
                c = cerca * (1 - t) + fondo * t
                c = c * (1.0 + 0.20 * piel.suave((lado - 0.55) / 0.35) * (1 - t))     # encía junto al labio
                if ob is cuerpo and u < 10.5:                                          # la punta del morro es teja
                    c = np.array(piel.ALBEDO["teja"], np.float32)
                if ob is cuerpo:
                    c = c * (1 - 0.18 * math.exp(-(v / 3.0) ** 2))                     # surco del paladar
                m = 1 + 0.12 * (float(piel.ruido3(np.array([[v, u, h]], np.float32), 6.0, 31)[0]) - 0.5)
                datos[li, :3] = np.clip(c * m, 0, 1)
        col.data.foreach_set("color_srgb", datos.ravel())
    m = bpy.data.materials["Boca"]
    nt = m.node_tree
    at = nt.nodes.new("ShaderNodeVertexColor")
    at.layer_name = "Col"
    b = nt.nodes["Principled BSDF"]
    nt.links.new(at.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.85
    b.inputs["Specular IOR Level"].default_value = 0.04


def membrana(col, lado, mand):
    """Piel de la comisura: fila de arriba en el cráneo, fila de abajo en la mandíbula (peso_mand)."""
    nom = "D" if lado > 0 else "I"
    nu, nw = 8, 8
    uc = forma.U_COMISURA
    verts, caras, rgb, peso = [], [], [], []
    for j in range(nw + 1):
        w = j / nw
        ini = uc - 29 + 13.0 * math.sin(math.pi * w)            # borde delantero cóncavo
        for i in range(nu + 1):
            t = i / nu
            u = ini + (uc + 1.0 - ini) * t
            h = _boca_h(u) + 1.2 - 2.4 * w
            v = forma.punto_superficie(u, _boca_h(u)) - 1.5 - 0.8 * math.sin(math.pi * w)
            verts.append(forma.mundo(u, lado * v, h))
            k = 1.0 - 0.45 * t - 0.12 * math.sin(math.pi * w) + (0.12 if i == 0 else 0)
            rgb.append([0.55 * k, 0.19 * k, 0.15 * k])
            peso.append(w)
    for j in range(nw):
        for i in range(nu):
            a = j * (nu + 1) + i
            caras.append([a, a + 1, a + nu + 2, a + nu + 1])
    ob = crear("Membrana_" + nom, col, material_piezas("Membrana", 0.7, 0.1, doble=True), verts, caras, rgb)
    con_peso(ob, peso)


def colmillos(col, hueso, mand):
    encia = [0.62, 0.22, 0.18]
    K = forma.K
    for lado, nom in ((1, "D"), (-1, "I")):
        mat = material_piezas("Colmillo", 0.5, 0.2)

        def hueso_c(i, n):
            t = i / n
            return [min(1, c * (0.84 + 0.20 * min(t * 2.2, 1))) for c in (hueso[0], hueso[1] * 0.97, hueso[2] * 0.93)]

        # COLMILLOS de arriba: plegables. Con rotación X = 0 desplegados; con PLIEGUE, dentro de la boca.
        ob = forma.barrido(
            "Colmillo_" + nom, col, mat,
            [(21.5, lado * 11.0, 23.5), (18.2, lado * 12.0, 18.5), (17.4, lado * 12.0, 14.0), (19.2, lado * 11.4, 9.8)],
            [3.1, 2.4, 1.5, 0.12], [2.7, 2.1, 1.3, 0.12], (1, 0, 0), lados=14, n=18,
            origen=forma.mundo(21.5, lado * 10.0, 22))
        forma.malla_simple(ob)
        rgb = []
        for v in ob.data.vertices:
            h = (v.co.z + ob.location.z) / K
            rgb.append(hueso_c(max(23.5 - h, 0), 13.7))
        pintar_vertices(ob, np.array(rgb, np.float32))
        # la encía va con el colmillo
        g = bola("Encia_" + nom, col, material_piezas(), forma.mundo(20.6, lado * 10.2, 20.6),
                 (Vector((0, 1, 0)) * 3.2 * K, Vector((1, 0, 0)) * 2.8 * K, Vector((0, 0, 1)) * 2.4 * K),
                 encia, 14, 10)
        bpy.context.view_layer.update()
        g.parent = ob
        g.matrix_parent_inverse.identity()
        for v in g.data.vertices:
            v.co += g.location - ob.location
        g.location = (0, 0, 0)
        ob.rotation_euler = (math.radians(forma.PLIEGUE), 0, 0)
        # colmillitos de abajo, con la mandíbula
        inf = forma.barrido(
            "ColmilloInf_" + nom, col, mat,
            [(17.5, lado * 9.0, 16.0), (17.0, lado * 9.0, 18.6), (18.0, lado * 9.0, 21.0)],
            [1.5, 1.0, 0.12], [1.35, 0.9, 0.12], (1, 0, 0), lados=10, n=10, origen=mand.location.copy())
        forma.malla_simple(inf)
        rgb = [hueso_c(max((v.co.z + inf.location.z) / K - 16.0, 0), 5.0) for v in inf.data.vertices]
        pintar_vertices(inf, np.array(rgb, np.float32))
        inf.parent = mand
        inf.location = (0, 0, 0)


def lengua(col, mand):
    pts = [(64, 0, 8.6), (52, 0, 10.4), (38, 0, 12.8), (21, 0, 15.6)]
    ob = forma.barrido("Lengua", col, material_piezas("Lengua2", 0.8, 0.05), pts,
                       [3.8, 5.6, 4.6, 1.5], [15.0, 16.5, 12.5, 5.5], (1, 0, 0), lados=28, n=24,
                       origen=mand.location.copy())
    forma.malla_simple(ob)
    rgb = []
    for v in ob.data.vertices:
        x, u, h = px_de(v.co + ob.location)
        surco = math.exp(-(x / 1.7) ** 2)
        v.co.z -= 1.5 * surco * forma.K
        t = piel.suave((u - 38) / 32.0)
        k = (1 - 0.28 * surco) * (1 - 0.46 * t)
        rgb.append([0.64 * k, 0.235 * k, 0.165 * k])
    pintar_vertices(ob, np.array(rgb, np.float32))
    ob.parent = mand
    ob.location = (0, 0, 0)


# ---------------------------------------------------------------- todo
def piezas(M, col, cuerpo, mand, muestras):
    teja_m, _, arena_m, hueso_m, verde_m = muestras
    _secciones.clear()
    _teselas.clear()
    mandibula(mand)
    bpy.context.view_layer.update()
    sup = Superficie(cuerpo)
    teja = [c * 0.955 for c in piel.ALBEDO["teja"]]
    arena = [min(1, c * k) for c, k in zip(piel.ALBEDO["vientre"], (1.09, 1.10, 1.10))]
    lote, bajo = Lote(), Lote()
    dist, acento = [], []
    for i, (cont, grosor) in enumerate(teselar()):
        cu, ca = cont[:, 0].mean(), cont[:, 1].mean()
        dist.append((abs(cu - 84) + abs(ca - 12), i))
        acento.append(cont)
    nuca = min(dist)[1]                                  # el único acento naranja: una placa de la nuca
    for i, (cont, grosor) in enumerate(teselar()):
        lado = i if abs(cont[:, 1].mean()) < 3 else i // 2
        lote.placa(sup, None, grosor * 0.55, teja, semilla=lado, hecho=cont, acento=(i == nuca))
    for i, (poli, grosor, clase) in enumerate(labios()):
        lote.placa(sup, poli, grosor, arena, 0.15, n=28, cola=0.1, semilla=3, tono=1.0, canto=(0.80, 0.86))
    carrillo(bajo, cuerpo, mand, arena)
    for lado in (1, -1):
        p = poli_ua(_uh(FINAL), lado)
        borde, _ = contorno(p, 36, 0.0)
        lote.placa(sup, None, 2.4, teja, cola=0.7, tono=0.97, hecho=borde, suelta=True)
    lote.objeto("Placas", col)
    bajo.objeto("PlacasMandibula", col, padre=mand)
    # morro romo: el labio teja cae por delante
    cojin("Morro", col, (16.2, 23.4), (7.5, 15.4, 5.3), teja, 2.15, piso=20.4)
    labio_superior(sup, col, arena)
    labio_inferior(col, mand, arena)
    for lado in (1, -1):
        ceja(col, lado, teja)
        ojo(sup, col, lado, verde_m)
        narina(sup, col, lado)
        membrana(col, lado, mand)
    cuerno(col, [hueso_m[0] * 0.99, hueso_m[1] * 0.955, hueso_m[2] * 0.90])
    colmillos(col, hueso_m, mand)
    lengua(col, mand)
    colorear_boca(cuerpo, mand)
