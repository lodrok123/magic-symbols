# -*- coding: utf-8 -*-
"""Construye la víbora en reposo: estirada, cabeza hacia -Y, +Z arriba, vientre en z=0.

TODAS las medidas están en píxeles de la vista LATERAL del concepto (recorte ref/lateral.png),
salvo los semianchos, que salen de la CENITAL. u = distancia a lo largo (x del recorte),
h = altura sobre el suelo (SUELO_Y - y del recorte), v = desplazamiento lateral.
"""
import math
import os
import sys
import bpy
import numpy as np
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util

LARGO = 3.45                 # unidades de Blender = unidades del juego
U0, U1 = 8.0, 524.0          # morro y punta de la cola (px lateral)
SUELO_Y = 81.0               # fila del suelo en el recorte lateral
K = LARGO / (U1 - U0)        # unidades por píxel

NJ = 48                      # lados del anillo (j=0 espina, j=24 centro del vientre)
J1 = 11                      # frontera alta: teja / costado (cabeza: borde superior del labio)
J2 = 17                      # frontera baja: costado / vientre (cabeza: línea de la boca)
U_COMISURA = 72.0            # fin de la boca (bisagra)
PLIEGUE = 82.0               # grados de plegado de los colmillos con la boca cerrada


def mundo(u, v, h):
    """px -> Blender. v>0 es el lado +X (el que mira la cámara lateral)."""
    return Vector((v * K, -LARGO / 2 + (u - U0) * K, h * K))


def pchip(tabla):
    """Interpolación cúbica monótona de una lista de (x, y)."""
    x = np.array([p[0] for p in tabla], float)
    y = np.array([p[1] for p in tabla], float)
    d = np.diff(y) / np.diff(x)
    m = np.zeros_like(y)
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(y) - 1):
        if d[i - 1] * d[i] > 0:
            w1 = 2 * (x[i + 1] - x[i]) + (x[i] - x[i - 1])
            w2 = (x[i + 1] - x[i]) + 2 * (x[i] - x[i - 1])
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(t):
        t = min(max(t, x[0]), x[-1])
        i = min(max(int(np.searchsorted(x, t, "right")) - 1, 0), len(x) - 2)
        hh = x[i + 1] - x[i]
        s = (t - x[i]) / hh
        return float((2 * s ** 3 - 3 * s ** 2 + 1) * y[i] + (s ** 3 - 2 * s ** 2 + s) * hh * m[i]
                     + (-2 * s ** 3 + 3 * s ** 2) * y[i + 1] + (s ** 3 - s ** 2) * hh * m[i + 1])
    return f


# ---------------------------------------------------------------- PERFILES (y del recorte)
TECHO = pchip([  # LATERAL: borde superior (sin cejas ni cuerno)
    (8, 57), (9, 54.5), (11, 52), (14, 49.5), (20, 46.5), (27, 45), (35, 43), (45, 40), (55, 36.5),
    (65, 33.5), (75, 30), (85, 29), (95, 30.8), (105, 34.5), (115, 36), (130, 31.5), (145, 26),
    (160, 23), (178, 22), (195, 23), (215, 26), (235, 28), (270, 28.3), (300, 31.3), (325, 34),
    (360, 34.6), (400, 38), (425, 40.5), (450, 45), (480, 51), (500, 55.5), (515, 59), (524, 61.6)])
BASE = pchip([  # LATERAL: borde inferior
    (8, 62), (9, 64.3), (11, 66), (14, 67.4), (20, 69.6), (30, 73), (40, 76), (55, 79.4),
    (70, 81.4), (115, 81.7), (230, 81.6), (300, 81), (425, 80.8), (445, 80.7), (465, 79), (482, 76.6), (500, 72.8), (515, 67.5), (524, 63)])
SEMIANCHO = pchip([  # CENITAL
    (8, 6), (9, 9.5), (11, 13), (14, 16), (20, 19), (27, 21.3), (33, 23.3), (45, 28.6), (55, 32),
    (63, 36), (75, 39.8), (85, 40.3), (93, 38), (99, 35.5), (108, 32.3), (117, 31.5), (125, 32.8),
    (137, 36.5), (150, 39), (171, 40.5), (189, 39.8), (207, 36.3), (231, 31.8), (270, 31),
    (300, 28.5), (321, 26), (363, 25.5), (399, 21.8), (435, 19.1), (465, 15), (495, 9.4),
    (515, 3.8), (524, 0.9)])
BOCA = pchip([  # línea de la boca: casi recta, con una onda suave; en la comisura baja un poco
    (8, 61.0), (12, 62.2), (18, 62.0), (24, 61.7), (30, 62.1), (38, 63.6), (46, 65.6), (54, 66.6),
    (60, 66.8), (66, 67.5), (72, 69.0), (78, 70.0), (84, 71)])
LABIO = pchip([  # frontera teja / arena en la cara
    (8, 57.8), (14, 57.5), (25, 56.8), (34, 57.2), (41, 57.3), (48, 58.6), (54, 57.8), (59, 55.3),
    (64, 55.8), (70, 54.0), (76, 55.2), (81, 58.0), (85, 61.5), (96, 63), (108, 63)])


def mezcla(a, b, t):
    t = min(max(t, 0.0), 1.0)
    t = t * t * (3 - 2 * t)
    return a * (1 - t) + b * t


def alturas(u):
    """Alturas h de techo, base, frontera alta y frontera baja en u."""
    ht = SUELO_Y - TECHO(u)
    hb = SUELO_Y - BASE(u)
    cuerpo1 = hb + 0.60 * (ht - hb)
    cuerpo2 = hb + 0.30 * (ht - hb)
    cara1 = SUELO_Y - LABIO(u)
    cara2 = SUELO_Y - BOCA(u)
    h1 = mezcla(cara1, cuerpo1, (u - 88) / 32)
    h2 = mezcla(cara2, cuerpo2, (u - 84) / 34)
    return ht, hb, h1, h2


# Lomo "a dos aguas" del cuerpo: (fracción del semiancho, fracción de la subida desde el punto más
# ancho hasta la espina). Es un punto medio: con costados rectos las vistas lateral y cenital cuadran
# mejor, pero en tres cuartos (la cámara del juego) las calaveras pierden las cuencas.
TEJADO = [(0.0, 1.0), (0.20, 0.965), (0.40, 0.865), (0.60, 0.69), (0.78, 0.465), (0.91, 0.25),
          (0.98, 0.11), (1.0, 0.0)]


def _curva(pts, n):
    """Catmull-Rom por los puntos, con simetría en la cumbrera y tangente vertical en el flanco."""
    p = np.array(pts, float)
    p = np.vstack([[-p[1, 0], p[1, 1]], p, [p[-1, 0] - 0.005, p[-1, 1] - 0.10]])
    res = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        s = np.linspace(0, 1, 40, endpoint=False)[:, None]
        res.append(0.5 * (2 * b + (c - a) * s + (2 * a - 5 * b + 4 * c - d) * s * s
                          + (3 * b - a - 3 * c + d) * s ** 3))
    q = np.vstack(res + [p[-2:-1]])
    return _reparto(q[:, 0], q[:, 1], n)


def _reparto(x, y, n):
    """n puntos a distancias iguales a lo largo de la curva."""
    largo = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(y)))])
    s = np.linspace(0, largo[-1], n)
    return np.interp(s, largo, x), np.interp(s, largo, y)


_TEJADO_X, _TEJADO_Y = _curva(TEJADO, 300)


def curva_seccion(u, n=600):
    """Media sección (v>=0) de techo a base: arrays v, h, longitud de arco."""
    ht, hb, _, _ = alturas(u)
    w = SEMIANCHO(u)
    cabeza = 1 - min(max((u - 80) / 40, 0), 1)
    cuello = min(max((u - 88) / 34, 0.0), 1.0)
    cuello = cuello * cuello * (3 - 2 * cuello)           # 0 cabeza, 1 cuerpo (lomo a dos aguas)
    f = (0.45 - 0.03 * cabeza) * (1 - cuello) + 0.40 * cuello   # altura relativa del punto más ancho
    zm = hb + f * (ht - hb)
    n_top = 2.15 + 0.6 * cabeza
    n_bot = 2.9 - 0.3 * cabeza
    m = n // 2
    t = np.linspace(0, math.pi / 2, m)
    ex, ey = _reparto(np.sin(t) ** (2 / n_top), np.abs(np.cos(t)) ** (2 / n_top), 300)
    x = ex * (1 - cuello) + _TEJADO_X * cuello
    y = ey * (1 - cuello) + _TEJADO_Y * cuello
    v_alto, h_alto = w * x, zm + (ht - zm) * y
    t = np.linspace(math.pi / 2, math.pi, m)[1:]
    v_bajo = w * np.abs(np.sin(t)) ** (2 / n_bot)
    h_bajo = zm - (zm - hb) * np.abs(np.cos(t)) ** (2 / n_bot)
    v = np.concatenate([v_alto, v_bajo])
    h = np.concatenate([h_alto, h_bajo])
    largo = np.concatenate([[0], np.cumsum(np.hypot(np.diff(v), np.diff(h)))])
    return v, h, largo


def punto_superficie(u, h):
    """Semiancho de la superficie a la altura h."""
    v, hh, _ = curva_seccion(u)
    return float(np.interp(h, hh[::-1], v[::-1]))


def anillo(u):
    """NJ puntos (v, h); las fronteras de color caen en los índices J1 y J2."""
    v, h, largo = curva_seccion(u)
    _, _, h1, h2 = alturas(u)
    total = largo[-1]
    l1 = float(np.interp(-h1, -h, largo))
    l2 = float(np.interp(-h2, -h, largo))
    l1 = min(max(l1, total * 0.20), total * 0.70)
    l2 = min(max(l2, l1 + total * 0.08), total * 0.90)
    medio = []
    for j in range(NJ // 2 + 1):
        lj = np.interp(j, [0, J1, J2, NJ // 2], [0, l1, l2, total])
        medio.append((float(np.interp(lj, largo, v)), float(np.interp(lj, largo, h))))
    medio[0] = (0.0, medio[0][1])
    medio[-1] = (0.0, medio[-1][1])
    return medio + [(-p[0], p[1]) for p in medio[-2:0:-1]]


def posiciones_u():
    cabeza = [8, 8.7, 9.8, 11.3, 13, 15, 17, 19.2, 21.5, 24, 26.5, 29, 31.5, 34, 36.5, 39, 41.3,
              43.5, 45.7, 48, 50.3, 52.7, 55, 57.5, 60, 62.5, 65, 67.5, 69.8, U_COMISURA, 74.7, 77, 79.3,
              81.7, 84, 86.5, 89, 92, 95, 98, 101.5, 105, 109]
    resto = list(np.linspace(113, 505, 88)) + [509, 513, 517, 520.5, 524]
    return cabeza + [float(a) for a in resto]


# ---------------------------------------------------------------- esculpido de la cabeza
OJO_U, OJO_H = 47.4, 32.6


def esculpir(u, v, h, j):
    """Desplaza un vértice (px) de la cabeza: cuencas, narinas, labio, surco del cráneo."""
    lado = 1.0 if v > 0 else (-1.0 if v < 0 else 0.0)
    # la piel de la cabeza se hunde un poco: encima van las placas
    jj = j if j <= NJ // 2 else NJ - j
    peso = 1 - mezcla(0, 1, (u - 84) / 24)
    if jj < J1:
        v -= lado * 1.0 * peso
        h -= 1.0 * peso * (1 - 0.6 * jj / J1)
    # cuenca del ojo
    d = math.hypot((u - OJO_U) / 10.0, (h - OJO_H) / 8.0)
    if d < 1.4:
        v -= lado * 5.0 * math.exp(-d * d * 1.3)
    # narina
    d = math.hypot((u - 19) / 4.0, (h - 27) / 3.0)
    if d < 1.8:
        v -= lado * 1.2 * math.exp(-d * d)
    # el labio superior vuela sobre la mandíbula
    if u < 82:
        peso = 1 - mezcla(0, 1, (u - 64) / 14)
        ancho = min(max((u - 11) / 10, 0.0), 1.0)
        v += lado * peso * ancho * {14: 0.2, 15: 0.5, 16: 0.9, 17: 0.2, 18: -0.7, 19: -0.4}.get(jj, 0.0)
    # carrillo abultado bajo y detrás del ojo
    if 40 < u < 100 and 9 <= jj <= 17:
        v += lado * 1.6 * math.exp(-((u - 72) / 14.0) ** 2) * math.sin(math.pi * (jj - 8) / 10)
    return u, v, h


# ---------------------------------------------------------------- malla
class Constructor:
    def __init__(self):
        self.co, self.s, self.ang, self.idx = [], [], [], {}
        self.caras, self.mats, self.uvs = [], [], []

    def vert(self, p, s, ang, clave=None):
        if clave is not None and clave in self.idx:
            return self.idx[clave]
        self.co.append(p)
        self.s.append(s)
        self.ang.append(ang)
        if clave is not None:
            self.idx[clave] = len(self.co) - 1
        return len(self.co) - 1

    def cara(self, ids, mat, uv=None):
        self.caras.append(ids)
        self.mats.append(mat)
        if uv is None:
            uv = [(self.s[i], 0.5 + self.ang[i] / (2 * math.pi)) for i in ids]
        self.uvs.append(uv)

    def objeto(self, nombre, materiales, col, origen=None):
        origen = origen or Vector((0, 0, 0))
        me = bpy.data.meshes.new(nombre)
        me.from_pydata([p - origen for p in self.co], [], self.caras)
        me.update()
        for m in materiales:
            me.materials.append(m)
        uvl = me.uv_layers.new(name="UVMap")
        for poly, mat, uv in zip(me.polygons, self.mats, self.uvs):
            poly.material_index = mat
            poly.use_smooth = True
            for li, c in zip(poly.loop_indices, uv):
                uvl.data[li].uv = c
        for nom, datos in (("s", self.s), ("ang", self.ang)):
            a = me.attributes.new(nom, "FLOAT", "POINT")
            a.data.foreach_set("value", np.array(datos, np.float32))
        ob = bpy.data.objects.new(nombre, me)
        ob.location = origen
        col.objects.link(ob)
        return ob


def material(nombre, rgb, rugosidad=0.85):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb]
    b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Roughness"].default_value = rugosidad
    b.inputs["Specular IOR Level"].default_value = 0.15
    m.diffuse_color = (*lin, 1)
    return m


def muestras():
    """Colores de las cinco muestras de la lámina (teja, marrón, arena, hueso, verde)."""
    img = util.cargar(util.CONCEPTO)[:, :, :3]
    H, W = img.shape[:2]
    res = []
    for cx in (600, 655, 710, 764, 818):
        x, y = int(cx * W / 855), int(526 * H / 582)
        res.append([float(c) for c in np.median(img[y - 8:y + 8, x - 8:x + 8].reshape(-1, 3), axis=0)])
    return res


def materiales():
    teja, marron, arena, hueso, verde = muestras()
    esc = lambda c, k: [min(1, a * k) for a in c]
    return {
        "teja": material("Teja", esc(teja, 0.93)),
        "costado": material("Costado", esc(marron, 0.97)),
        "vientre": material("Vientre", esc(arena, 0.95)),
        "hueso": material("Hueso", esc(hueso, 0.93), 0.7),
        "ojo": material("Ojo", esc(verde, 1.03), 0.3),
        "pupila": material("Pupila", [0.09, 0.08, 0.05], 0.3),
        "boca": material("Boca", [0.45, 0.13, 0.11], 0.6),
        "lengua": material("Lengua", [0.66, 0.24, 0.18], 0.5),
        "oscuro": material("Oscuro", [0.17, 0.08, 0.05], 0.9),
    }


def malla_principal(M, col):
    us = posiciones_u()
    i_c = us.index(U_COMISURA)
    anillos = []
    for i, u in enumerate(us):
        pts = []
        for j in range(NJ):
            v, h = anillo(u)[j]
            pts.append(esculpir(u, v, h, j))
        anillos.append(pts)

    def ang(j):
        a = 2 * math.pi * j / NJ
        return a if j <= NJ // 2 else a - 2 * math.pi

    def s_de(u):
        return (u - U0) / (U1 - U0)

    def uv4(i0, i1, j):
        v0 = 0.5 + ang(j) / (2 * math.pi)
        v1 = v0 + 1.0 / NJ
        if j == NJ // 2:                       # costura en el centro del vientre
            v0, v1 = 0.0, 1.0 / NJ
        a, b = s_de(us[i0]), s_de(us[i1])
        return [(a, v0), (a, v1), (b, v1), (b, v0)]

    cuerpo, jaw = Constructor(), Constructor()

    def vr(c, i, j):
        j %= NJ
        return c.vert(mundo(*anillos[i][j]), s_de(us[i]), ang(j), (i, j))

    for i in range(len(us) - 1):
        u_med = (us[i] + us[i + 1]) / 2
        for j in range(NJ):
            jj = j if j < NJ // 2 else NJ - 1 - j       # banda simétrica 0..23
            es_mand = i < i_c and jj >= J2
            c = jaw if es_mand else cuerpo
            if es_mand:
                mat = 2
            elif jj < J1:
                mat = 0
            elif us[i] < 82:
                mat = 2
            else:
                mat = 1 if jj < J2 else 2
            c.cara([vr(c, i, j), vr(c, i, j + 1), vr(c, i + 1, j + 1), vr(c, i + 1, j)], mat, uv4(i, i + 1, j))

    # punta de la cola
    ult = len(us) - 1
    punta = cuerpo.vert(mundo(U1 + 1.5, 0, SUELO_Y - 62.2), 1.0, 0.0, "punta")
    for j in range(NJ):
        jj = j if j < NJ // 2 else NJ - 1 - j
        q = uv4(ult - 1, ult, j)
        cuerpo.cara([vr(cuerpo, ult, j + 1), punta, vr(cuerpo, ult, j)], 0 if jj < J1 else (1 if jj < J2 else 2),
                    [(0.9985, q[2][1]), (0.9999, (q[2][1] + q[3][1]) / 2), (0.9985, q[3][1])])

    # morro (tapa superior) y barbilla (tapa de la mandíbula)
    hm = SUELO_Y - BOCA(U0)
    nariz = cuerpo.vert(mundo(U0 + 0.6, 0, (SUELO_Y - TECHO(U0) + hm) / 2), 0.0, 0.0, "nariz")
    menton = jaw.vert(mundo(U0 + 0.6, 0, (SUELO_Y - BASE(U0) + hm) / 2), 0.0, math.pi, "menton")
    for j in range(NJ):
        jj = j if j < NJ // 2 else NJ - 1 - j
        if jj >= J2:
            jaw.cara([vr(jaw, 0, j), menton, vr(jaw, 0, j + 1)], 2)
        else:
            cuerpo.cara([vr(cuerpo, 0, j), nariz, vr(cuerpo, 0, j + 1)], 0 if jj < J1 else 2)
    der, izq = J2, NJ - J2

    # paladar (en el cuerpo) y suelo de la boca (en la mandíbula)
    NC = 10

    def techo_suelo(c, flecha, clave):
        filas = []
        for i in range(i_c + 1):
            a, b = anillos[i][der], anillos[i][izq]
            fila = [vr(c, i, der)]
            prof = flecha * min(1.0, (us[i] - U0) / 25)
            for n in range(1, NC):
                t = float(np.interp(n, [0, 1, NC - 1, NC], [0, 0.07, 0.93, 1]))
                p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t,
                     a[2] + (prof * math.sin(math.pi * t) ** 0.6 if 1 < n < NC - 1 else 0.6 * min(1.0, (us[i] - U0) / 6)))
                fila.append(c.vert(mundo(*p), s_de(us[i]), math.pi, (clave, i, n)))
            fila.append(vr(c, i, izq))
            filas.append(fila)
        for i in range(i_c):
            for n in range(NC):
                q = [filas[i][n], filas[i + 1][n], filas[i + 1][n + 1], filas[i][n + 1]]
                # 4 = borde interior del labio: fuera del atlas de piel (sus UV pisan las del cuerpo)
                c.cara(q if clave == "paladar" else q[::-1], 4 if n in (0, NC - 1) else 3)
        return filas

    fil_p = techo_suelo(cuerpo, 8.0, "paladar")
    fil_s = techo_suelo(jaw, -4.6, "suelo")

    # garganta (cierra por detrás de la comisura)
    hc = SUELO_Y - BOCA(U_COMISURA)
    g1 = cuerpo.vert(mundo(U_COMISURA + 7, 0, hc - 3), s_de(U_COMISURA), math.pi, "garganta")
    g2 = jaw.vert(mundo(U_COMISURA + 1, 0, hc - 5), s_de(U_COMISURA), math.pi, "garganta")
    def copia(c, j):
        return c.vert(mundo(*anillos[i_c][j % NJ]), s_de(us[i_c]), ang(j % NJ), ("garg", j % NJ))

    for j in range(der, izq):
        cuerpo.cara([copia(cuerpo, j), g1, copia(cuerpo, j + 1)], 3)
        jaw.cara([copia(jaw, j + 1), g2, copia(jaw, j)], 3)
    for n in range(NC):                        # cierra paladar y suelo con la nariz y la garganta
        cuerpo.cara([fil_p[0][n], fil_p[0][n + 1], nariz], 4)
        jaw.cara([fil_s[0][n + 1], fil_s[0][n], menton], 4)
        cuerpo.cara([fil_p[i_c][n + 1], fil_p[i_c][n], g1], 3)
        jaw.cara([fil_s[i_c][n], fil_s[i_c][n + 1], g2], 3)

    mats = [M["teja"], M["costado"], M["vientre"], M["boca"], M["vientre"]]
    ob = cuerpo.objeto("Cuerpo", mats, col)
    # bisagra en la comisura: girar +X abre la boca
    mand = jaw.objeto("Mandibula", mats, col, origen=mundo(U_COMISURA, 0, hc))
    for o in (ob, mand):
        malla_simple(o)                        # normales hacia fuera (Godot descarta caras traseras)
    return ob, mand


# ---------------------------------------------------------------- piezas
def barrido(nombre, col, mat, puntos, radios_a, radios_b, lado, lados=20, n=28, exp=2.0, origen=None):
    """Tubo de sección (super)elíptica a lo largo de una curva de puntos px (u, v, h).
    lado: eje de referencia del radio_b; radio_a va perpendicular a la curva y a 'lado'."""
    pts = [np.array(mundo(*p)) for p in puntos]
    pts = [2 * pts[0] - pts[1]] + pts + [2 * pts[-1] - pts[-2]]
    ejes = []
    nseg = len(pts) - 3
    for i in range(n + 1):
        x = i / n * nseg
        k = min(int(x), nseg - 1)
        t = x - k
        p0, p1, p2, p3 = pts[k:k + 4]
        p = 0.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                   + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)
        tg = 0.5 * ((-p0 + p2) + 2 * (2 * p0 - 5 * p1 + 4 * p2 - p3) * t
                    + 3 * (-p0 + 3 * p1 - 3 * p2 + p3) * t * t)
        fr = i / n * (len(radios_a) - 1)
        ra = float(np.interp(fr, range(len(radios_a)), radios_a)) * K
        rb = float(np.interp(fr, range(len(radios_b)), radios_b)) * K
        ejes.append((Vector(p), Vector(tg).normalized(), ra, rb))
    c = Constructor()
    for i, (p, tg, ra, rb) in enumerate(ejes):
        b = Vector(lado)
        b = (b - tg * b.dot(tg)).normalized()
        a = b.cross(tg).normalized()
        for j in range(lados):
            th = 2 * math.pi * j / lados
            cs, sn = math.cos(th), math.sin(th)
            x = math.copysign(abs(cs) ** (2 / exp), cs)
            y = math.copysign(abs(sn) ** (2 / exp), sn)
            c.vert(p + a * (x * ra) + b * (y * rb), i / n, th if th <= math.pi else th - 2 * math.pi)
    for i in range(n):
        for j in range(lados):
            j1 = (j + 1) % lados
            c.cara([i * lados + j, i * lados + j1, (i + 1) * lados + j1, (i + 1) * lados + j], 0,
                   [(i / n, j / lados), (i / n, (j + 1) / lados), ((i + 1) / n, (j + 1) / lados), ((i + 1) / n, j / lados)])
    c.cara([j for j in range(lados)][::-1], 0)
    c.cara([n * lados + j for j in range(lados)], 0)
    return c.objeto(nombre, [mat], col, origen)


def elipsoide(nombre, col, mat, centro, radios, frente=(1, 0, 0), seg=32, anillos=20):
    """radios (frente, horizontal, vertical) en unidades; frente = dirección a la que mira."""
    f = Vector(frente).normalized()
    der = Vector((0, 0, 1)).cross(f).normalized()
    arr = f.cross(der)
    c = Constructor()
    for i in range(anillos + 1):
        fi = math.pi * i / anillos
        for j in range(seg):
            th = 2 * math.pi * j / seg
            x = math.sin(fi) * math.cos(th)
            z = math.sin(fi) * math.sin(th)
            y = math.cos(fi)
            c.vert(centro + f * (x * radios[0]) + der * (y * radios[1]) + arr * (z * radios[2]), 0, 0)
    for i in range(anillos):
        for j in range(seg):
            j1 = (j + 1) % seg
            c.cara([i * seg + j, i * seg + j1, (i + 1) * seg + j1, (i + 1) * seg + j], 0)
    return c.objeto(nombre, [mat], col)


def pupila(nombre, col, mat, centro, R, frente, alto=0.80, ancho=0.17):
    f = Vector(frente).normalized()
    der = Vector((0, 0, 1)).cross(f).normalized()
    arr = f.cross(der)
    c = Constructor()
    n, m = 24, 6
    for i in range(n + 1):
        t = -1 + 2 * i / n
        for j in range(m + 1):
            w = -1 + 2 * j / m
            z = alto * t
            y = ancho * max(1 - t * t, 0.02) ** 0.6 * w
            x = math.sqrt(max(1 - y * y - z * z, 0.0))
            c.vert(centro + (f * (x * R[0]) + der * (y * R[1]) + arr * (z * R[2])) * 1.015, 0, 0)
    for i in range(n):
        for j in range(m):
            q = i * (m + 1) + j
            c.cara([q, q + 1, q + m + 2, q + m + 1], 0)
    return c.objeto(nombre, [mat], col)


def malla_simple(ob_bm):
    """Normales hacia fuera."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob_bm.data)
    if ob_bm.name.startswith(("Ojo", "Narina", "Parpado")):
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob_bm.data)
    bm.free()


def construir():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    col = bpy.data.collections.new("Vibora")
    bpy.context.scene.collection.children.link(col)
    M = materiales()
    cuerpo, mand = malla_principal(M, col)
    import cabeza
    cabeza.piezas(M, col, cuerpo, mand, muestras())
    otras = [o for o in col.objects if o not in (cuerpo, mand)]
    raiz = bpy.data.objects.new("ViboraRaiz", None)
    col.objects.link(raiz)
    for ob in [cuerpo, mand] + otras:
        if ob.parent is None:
            ob.parent = raiz
    cuerpo["largo"] = LARGO
    cuerpo["unidades_por_px"] = K
    bpy.context.view_layer.update()
    tris = sum(len(p.vertices) - 2 for ob in col.objects if ob.type == "MESH" for p in ob.data.polygons)
    print("TRIANGULOS", tris)
    return tris
