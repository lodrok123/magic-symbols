# -*- coding: utf-8 -*-
"""Gorro y pelo del asesino.

  lanzar.ps1 herramientas\\blender\\asesino\\gorro.py -Argumentos "<etapas>"
Etapas: gorro remiendos borla pelusa pelo (esculpen y guardan en partes/tmp/gorro), montar (partes/gorro.blend),
ver:<vista,...>, todo. Opciones: q2 (borrador), m16 (muestras), torso (carga también el torso para las vistas), solo (sin cabeza).

Coordenadas «px»: x desde el centro (izquierda del personaje = +), y = px de la vista de lado, py = px de alto de la lámina.
"""
import os
import sys
import math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Vector  # noqa: E402
import taller as T  # noqa: E402
import cabeza as C  # noqa: E402

K = T.K
TMP = os.path.join(T.PARTES, "tmp", "gorro")
suave, mezcla = C.suave, C.mezcla


def mundo(p):
    """(x, y, py) -> mundo."""
    p = np.asarray(p, np.float64)
    return np.stack([p[..., 0] * K, (p[..., 1] - 712) * K, (860 - p[..., 2]) * K], axis=-1)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


# ------------------------------------------------------------------ gorro: secciones medidas en el perfil
# U = contorno de arriba/delante (y, py); L = contorno de abajo/detrás; W = semiancho en x; cx = centro en x
# La lámina se contradice: el perfil corona en py 94, la espalda en 89 y el frente en 70. Va a medio camino (80), y la caída se abre
# hacia la derecha del personaje para que el arco y la borla se vean también de frente.
SEC = [
    ((618, 150), (756, 208), 60.5, 0), ((621, 140), (760, 197), 61.5, 0), ((631, 128), (763, 187), 61, 0),
    ((645, 116), (765.5, 179), 59.5, -2), ((661, 105.5), (768, 173), 57.5, -5), ((679, 96), (770.5, 168.5), 55, -10),
    ((698, 88.5), (773, 165), 52, -17), ((718, 83), (777, 162.5), 47.5, -24), ((738, 80), (782, 161), 43, -33),
    # de aquí a la punta cae casi a plomo por detrás de la oreja, más fina
    ((758, 80), (788, 159.5), 36, -47), ((779, 85), (794, 158), 30.5, -61), ((799, 95.5), (800, 162), 26.5, -73),
    ((816, 109.5), (807, 166), 23.5, -82.5), ((830, 125.5), (813.5, 171), 21, -89.5), ((840.5, 142), (819, 178), 18.5, -95),
    ((848, 161), (823, 187), 16, -99.5), ((851, 182), (826, 198), 13.5, -104), ((850, 203), (828.5, 211), 11, -109),
    ((848, 222), (831, 224.5), 8, -114), ((846, 238), (833.5, 239), 5.8, -118.5), ((843.5, 249), (835.5, 249.5), 4, -122),
    ((842.5, 259.5), (836.5, 259.5), 3.4, -124),
]
BORLA = (-124.0, 840.0, 271.5)
BORLA_R = 17.5

# pliegues: (posición en secciones, hondura px, anchura del valle, fuerza arriba, a los lados, debajo, sesgo del lado derecho, sesgo diagonal)
PLIEGUES = [(3.3, 2.2, 1.0, 0.45, 0.35, 0.5, 0.45, 0.3), (4.7, 4.4, 1.25, 0.60, 0.65, 0.8, 0.45, 0.5), (6.6, 6.4, 1.5, 0.62, 0.95, 1.2, 0.25, -0.2),
            (8.3, 3.8, 0.8, 0.45, 0.85, 0.7, 0.2, 0.5), (10.3, 7.0, 1.6, 0.66, 1.0, 1.2, 0.0, 0.15), (12.0, 3.8, 0.8, 0.5, 0.9, 0.8, 0.0, -0.4),
            (13.7, 5.4, 1.3, 0.75, 1.0, 1.1, 0.0, 0.2), (15.7, 3.8, 1.0, 0.75, 1.0, 1.0, 0.0, -0.25), (17.4, 2.6, 0.8, 0.85, 1.0, 1.0, 0.0, 0.1),
            (18.9, 1.4, 0.5, 1.0, 1.0, 1.0, 0.0, 0.0)]


def boca_dz(th):
    """Cuánto sube la boca del gorro (px) respecto a su plano, por ángulo: salva la raíz de la oreja."""
    a = np.degrees(np.arccos(np.cos(th)))  # 0 delante, 180 detrás
    return 9.0 * np.exp(-((a - 101) / 17.0) ** 2) + 1.5 * np.sin(3 * th + 0.6) * np.sin(th) ** 2


_S = None


def secciones(t):
    """Interpola la tabla en t (posición en secciones)."""
    global _S
    if _S is None:
        filas = np.array([(u[0], u[1], b[0], b[1], w, cx) for u, b, w, cx in SEC], float)
        fina = np.linspace(0, len(SEC) - 1, 1200)
        i = np.clip(fina.astype(int), 0, len(SEC) - 2)
        f = (fina - i)[:, None]
        m = np.gradient(filas, axis=0)
        h = (2 * f ** 3 - 3 * f ** 2 + 1) * filas[i] + (f ** 3 - 2 * f ** 2 + f) * m[i] + (-2 * f ** 3 + 3 * f ** 2) * filas[i + 1] + (f ** 3 - f ** 2) * m[i + 1]
        _S = (fina, h)
    return np.stack([np.interp(t, _S[0], _S[1][:, k]) for k in range(6)], axis=-1)


def envolvente(t, th):
    """Superficie sin pliegues. t (n,), th (m,) -> (n, m, 3) en (x, y, py)."""
    s = secciones(t)
    U = np.stack([s[:, 5], s[:, 0], s[:, 1]], axis=1)
    B = np.stack([s[:, 5], s[:, 2], s[:, 3]], axis=1)
    cen = (U + B) / 2
    r = (U - B) / 2
    e = 0.05
    a, b = secciones(np.maximum(t - e, 0)), secciones(np.minimum(t + e, len(SEC) - 1))
    mid = lambda q: np.stack([q[:, 5], (q[:, 0] + q[:, 2]) / 2, (q[:, 1] + q[:, 3]) / 2], axis=1)  # noqa: E731
    tg = unit(mid(b) - mid(a))
    lat = unit(np.cross(r, tg))
    lat *= np.sign(lat[:, :1])
    # en la copa, el eje lateral es x puro; en la punta sigue el giro del tubo
    w = suave(t, 5, 10)[:, None]
    lat = unit(np.array((1.0, 0, 0)) * (1 - w) + lat * w)
    c, sn = np.cos(th), np.sin(th)
    P = cen[:, None] + r[:, None] * c[None, :, None] + lat[:, None] * (s[:, 4:5, None] * sn[None, :, None])
    P[:, :, 2] -= boca_dz(th)[None] * (1 - suave(t, 0, 4.2))[:, None]
    return P


def normales(P, cerrada=True):
    """Normal hacia fuera de una rejilla (n, m, 3) con m cerrada."""
    dt = np.gradient(P, axis=0)
    dth = (np.roll(P, -1, 1) - np.roll(P, 1, 1)) if cerrada else np.gradient(P, axis=1)
    n = unit(np.cross(dt, dth))
    c = P.mean(axis=1, keepdims=True)
    if ((P - c) * n).sum() < 0:
        n = -n
    return n


def difumina(h, sv, su):
    """Desenfoque gaussiano de una rejilla (n, m) con m cerrada; sv, su en celdas."""
    for eje, sg in ((0, sv), (1, su)):
        k = int(sg * 3) + 1
        g = np.exp(-0.5 * (np.arange(-k, k + 1) / sg) ** 2)
        g /= g.sum()
        b = np.pad(h, [(k, k), (0, 0)] if eje == 0 else [(0, 0), (k, k)], mode="edge" if eje == 0 else "wrap")
        out = np.zeros_like(h)
        for i, w in enumerate(g):
            out += w * (b[i:i + h.shape[0]] if eje == 0 else b[:, i:i + h.shape[1]])
        h = out
    return h


def hondura(t, th):
    """Pliegues de paño grueso (n, m): <= 0, 0 en lo alto del rollo. Valles redondos, de anchos distintos, que se apagan a trechos."""
    TT, TH = np.meshgrid(t, th, indexing="ij")
    p = np.stack([np.cos(TH) * 0.9, np.sin(TH) * 0.9, TT * 0.18], axis=-1).reshape(-1, 3).astype(np.float32)
    n1 = T.ruido(p, 1.3, 2, 3).reshape(TT.shape)
    n2 = T.ruido(p, 2.7, 2, 8).reshape(TT.shape)
    tt = TT + 0.70 * n1 + 0.14 * n2 + 0.40 * np.sin(TH) * suave(TT, 2, 6) * (1 - suave(TT, 11, 14))
    h = np.zeros_like(TT)
    arriba, abajo = np.maximum(np.cos(TH), 0) ** 1.3, np.maximum(-np.cos(TH), 0) ** 1.3
    lados = 1 - arriba - abajo
    # px de tela por unidad de t: donde la tela se aprieta (la cara de abajo de la curva) el pliegue no puede ser tan hondo
    e = 0.15
    tela = np.linalg.norm(envolvente(t + e, th) - envolvente(np.maximum(t - e, 0), th), axis=2) / (2 * e)
    for i, (c, prof, an, fa, fl, fb, der, sesgo) in enumerate(PLIEGUES):
        x = (tt - c - sesgo * np.sin(TH + i * 1.7)) / an
        perfil = np.exp(-(np.abs(x) / 0.36) ** 1.5)
        fuerza = fa * arriba + fl * lados + fb * abajo + der * np.maximum(-np.sin(TH), 0) * (0.4 + 0.6 * lados) + 0.35 * np.maximum(np.sin(TH), 0) * lados * suave(c, 4, 6)
        q = np.stack([np.cos(TH), np.sin(TH), np.full_like(TH, i * 3.1)], axis=-1).reshape(-1, 3).astype(np.float32)
        fuerza = fuerza * np.clip(0.88 + 1.1 * T.ruido(q, 1.1, 1, 5).reshape(TT.shape), 0.25, 1.25)
        hondo = np.minimum(1.75 * prof * np.maximum(fuerza, 0), 0.62 * tela * an)
        h = h + hondo * perfil
    return -h


def rejilla(nombre, P, cerrada_u=True, cerrada_v=False, col=None, tapas=False):
    """Malla directa de (n, m, 3) en mundo. u = segundo eje."""
    n, m = P.shape[:2]
    i = np.arange(n if cerrada_v else n - 1)[:, None]
    j = np.arange(m if cerrada_u else m - 1)[None, :]
    i2, j2 = (i + 1) % n, (j + 1) % m
    Q = np.stack([i * m + j, i * m + j2, i2 * m + j2, i2 * m + j], axis=-1).reshape(-1, 4)
    v = P.reshape(-1, 3)
    if T._volumen(v, Q) < 0:
        Q = Q[:, ::-1]
    if tapas:  # abanicos sobre el primer anillo y el último, con el sentido de sus aristas
        a = np.arange(m)
        b = (a + 1) % m
        directo = bool((Q[0, 1] - Q[0, 0]) in (1, 1 - m))
        if not directo:
            a, b = b, a
        u = (n - 1) * m
        v = np.vstack([v, P[0].mean(axis=0), P[-1].mean(axis=0)])
        Q = [Q, np.stack([b, a, np.full(m, n * m)], axis=1), np.stack([a + u, b + u, np.full(m, n * m + 1)], axis=1)]
    return T._objeto(nombre, v, Q, col)


def gorro_puntos(n, m):
    t = np.linspace(0, len(SEC) - 1, 3000)
    P = envolvente(t, np.array([0.0, math.pi / 2, math.pi]))
    paso = np.linalg.norm(np.diff(P, axis=0), axis=2).max(axis=1)
    s = np.concatenate([[0], np.cumsum(paso)])
    t = np.interp(np.linspace(0, s[-1], n), s, t)
    th = np.linspace(0, 2 * math.pi, m, endpoint=False)
    E = envolvente(t, th)
    N = normales(E)
    h = difumina(hondura(t, th), 2.4 / T.CALIDAD, 4.0 / T.CALIDAD)
    h = h - 0.55 * difumina(h, 13 / T.CALIDAD, 12 / T.CALIDAD)  # entre valle y valle la tela se abomba: rollos, no rayas
    w = mundo(E).reshape(-1, 3).astype(np.float32)
    bulto = T.ruido(w, 13, 2, 4).reshape(h.shape) * 2.2 + T.ruido(w, 34, 3, 9).reshape(h.shape) * 0.9 + T.ruido(w, 90, 2, 5).reshape(h.shape) * 0.25
    arruga = T.surcos(w * np.array((1, 1, 1.6), np.float32), 24, 12).reshape(h.shape) * 0.7
    esc = (np.interp(t, [0, 12, 17, 20], [1, 1, 0.55, 0.25]))[:, None]
    # banda delantera, algo levantada, entre los dos remiendos del frente
    TT, TH = np.meshgrid(t, th, indexing="ij")
    b = banda(TT, TH)
    P = E + N * (h + (bulto - arruga) * esc + 1.3 * b)[:, :, None]
    return t, th, P, h, N


def _ang(TH):
    return (np.degrees(TH) + 180) % 360 - 180


def banda(TT, TH):
    a = _ang(TH)
    borde = 0.10 * np.sin(a * 0.21) + 0.06 * np.sin(a * 0.53 + 1)
    return suave(TT, 0.2, 0.5) * suave(-(TT + borde), -2.85, -2.6) * suave(a, -62, -58) * suave(-a, -50, -46)


VERDE, VERDE_CAL = "#3f422d", "#4c4a28"  # los de la capa (torso.py)


def verde_capa(co, semilla=0):
    """El mismo verde que _color_lana de torso.py, con manchas algo más grandes."""
    r1 = T.ruido(co, 16, 3, 4 + semilla)[:, None]
    r2 = T.ruido(co, 60, 3, 9 + semilla)[:, None]
    c = T.hex_rgb(VERDE) * (1 + 0.20 * r1 + 0.06 * r2)
    m = np.clip(T.ruido(co, 26, 3, 21 + semilla) * 2.2 - 0.55, 0, 1)[:, None] * 0.40
    return c * (1 - m) + T.hex_rgb(VERDE_CAL) * m


def etapa_gorro():
    k = 1 / T.CALIDAD
    n, m = int(600 * k), int(680 * k)
    t, th, P, h, N = gorro_puntos(n, m)
    # cara de dentro, lisa, para que tenga grueso en la boca
    ti = t[:int(n * 0.45)][::5]
    dentro = envolvente(ti, th)
    dentro = (dentro - normales(dentro) * (4.0 - hondura(ti, th))[:, :, None])[::-1]
    # los dos extremos se cierran con un anillo que se junta en un punto
    dentro = np.concatenate([dentro[:1] * 0.02 + dentro[:1].mean(axis=1, keepdims=True) * 0.98, dentro])
    ob = rejilla("Gorro", mundo(np.concatenate([dentro, P])), tapas=True)
    TT, TH = np.meshgrid(t, th, indexing="ij")
    nd = dentro.shape[0]
    H = np.append(np.concatenate([np.zeros_like(dentro[:, :, 0]), h]).ravel(), (0, 0))
    B = np.append(np.concatenate([np.zeros_like(dentro[:, :, 0]), banda(TT, TH)]).ravel(), (0, 0))
    es_dentro = np.append(np.repeat(np.arange(nd + n) < nd, m), (True, False))
    tv = np.append(np.concatenate([np.zeros(nd), t]).repeat(m), (0, len(SEC)))

    def fn(co, no):
        c = verde_capa(co, 1) * 1.26
        c = mezcla(c, "#4a3b26", B * 0.85)
        hueco, canto = suave(-H, 0.8, 6.0)[:, None], (suave(H, 0.0, 2.4) * suave(no[:, 2], -0.3, 0.7))[:, None]
        c = c * (1 - hueco * (1 - np.array((0.42, 0.44, 0.38)))) * (1 + 0.30 * canto * (1 - hueco))
        c = c * (0.80 + 0.20 * suave(no[:, 2], -0.8, 0.3))[:, None]
        c = mezcla(c, "#14160d", es_dentro * 0.8)
        return c
    T.pintar(ob, fn)
    T.poner(ob, T.material("lana_gorro", "lana", VERDE, atributo="Col", relieve=0.8))
    ob["zona"] = "cabeza"
    # guía basta para pegar cosas encima
    g = rejilla("_guia", mundo(P[::3, ::2]))
    g["guia"] = 1

    # ribete: rollo grueso de sección aplastada
    nt, nc = int(900 * k), int(72 * k)
    th = np.linspace(0, 2 * math.pi, nt, endpoint=False)
    tt = np.array([0.0, 0.25, 0.5])
    E = envolvente(tt, th)
    baja = unit(E[0] - E[2])
    fuera = normales(E)[0]
    fuera = unit(fuera - baja * (fuera * baja).sum(axis=1, keepdims=True))
    cen = E[0] - baja * 1.5 + fuera * 1.6
    w = mundo(cen).astype(np.float32)
    na, nb, nc2 = T.ruido(w, 16, 2, 21), T.ruido(w, 30, 2, 22), T.ruido(w, 11, 2, 23)
    alto, grueso = 7.6 * (1 + 0.20 * na), 4.4 * (1 + 0.28 * nb)
    cen = cen + baja * (1.6 * nc2)[:, None] + fuera * (0.8 * na)[:, None]
    f = np.linspace(0, 2 * math.pi, nc, endpoint=False)
    sq = lambda v, e: np.sign(v) * np.abs(v) ** e  # noqa: E731
    P2 = cen[:, None] + baja[:, None] * (sq(np.sin(f), 0.85)[None, :] * alto[:, None])[:, :, None] \
        + fuera[:, None] * (sq(np.cos(f), 0.85)[None, :] * grueso[:, None])[:, :, None]
    q = mundo(P2).reshape(-1, 3).astype(np.float32)
    NN = unit(P2 - cen[:, None])
    d = T.ruido(q, 34, 3, 31).reshape(P2.shape[:2]) * 1.0 + T.ruido(q, 90, 2, 32).reshape(P2.shape[:2]) * 0.4
    # fruncidos del dobladillo: rayas cortas que cruzan el rollo
    cru = np.stack([np.cos(th) * 1.0, np.sin(th) * 1.0, np.zeros_like(th)], axis=1).astype(np.float32)
    fr = T.surcos(cru, 7.5, 5)[:, None] * (0.35 + 0.65 * np.maximum(-np.sin(f), 0))[None, :]
    P2 = P2 + NN * (d - fr * 2.0)[:, :, None]
    rb = rejilla("Ribete_gorro", mundo(P2), True, True)
    FR = np.repeat(fr, 1, axis=0).ravel()

    def fr_col(co, no):
        c = verde_capa(co, 3) * 1.12
        c = mezcla(c, "#54492c", 0.45 + 0.35 * suave(T.ruido(co, 14, 3, 41), -0.2, 0.6))
        c = mezcla(c, "#1f2114", suave(FR, 0.2, 0.9) * 0.7)
        return c * (0.86 + 0.24 * suave(no[:, 2], -0.4, 0.8))[:, None]
    T.pintar(rb, fr_col)
    T.poner(rb, T.material("lana_ribete", "lana", "#514e2c", atributo="Col", relieve=0.8))
    rb["zona"] = "cabeza"
    # camino de las puntadas del ribete (borde de arriba, por fuera)
    np.save(os.path.join(TMP, "ribete.npy"), np.stack([mundo(P2[:, int(nc * k2)]) for k2 in (0.80, 0.0)]))


# ------------------------------------------------------------------ remiendos y puntadas
def rayo(ob, o, d):
    """Primer punto de la superficie desde o (mundo) hacia d."""
    bvh = T._arbol(ob)
    loc, nor, _, _ = bvh.ray_cast(Vector(o), Vector(d))
    if loc is None:
        loc, nor, _, _ = bvh.find_nearest(Vector(o))
    return np.array(loc), np.array(nor)


# (nombre, esquinas, azimut de la mirada, semilla). Esquinas en (h, py): h = px a la derecha de la imagen mirando desde ese azimut
REMIENDOS = [
    ("I", [(661.5, 141.5), (690, 123.5), (719, 147), (697, 167.5)], 90, 3),
    ("frente_D", [(-57, 147), (-20, 122), (-17, 143), (-53, 166)], -14, 5),
    ("frente_I", [(5, 119), (20, 120), (29, 142), (12, 142)], 0, 7),
]


def etapa_remiendos():
    carga(["gorro"])
    guia, rib = bpy.data.objects["_guia"], bpy.data.objects["Ribete_gorro"]
    k = 1 / T.CALIDAD
    hilo = T.material("hilo_ocre", "hilo", "#d6a06c", escala=1.0)
    hilo2 = T.material("hilo_ribete", "hilo", "#c0a15c", escala=1.0)
    todas = []
    for nombre, esq, az, sem in REMIENDOS:
        a = math.radians(az)
        d = np.array((-math.sin(a), math.cos(a), -0.0))     # hacia dentro
        der = np.array((math.cos(a), math.sin(a), 0.0))     # derecha de la imagen
        rnd = np.random.RandomState(sem)
        nu = int(110 * k)
        u = np.linspace(0, 1, nu)
        V, Uu = np.meshgrid(u, u, indexing="ij")
        e = np.array(esq, float)
        S = (e[0] * ((1 - Uu) * (1 - V))[..., None] + e[1] * (Uu * (1 - V))[..., None]
             + e[2] * (Uu * V)[..., None] + e[3] * ((1 - Uu) * V)[..., None])
        cen = e.mean(axis=0)
        # bordes deshilachados: ondula según el ángulo
        r = S - cen
        g = np.arctan2(r[..., 1], r[..., 0])
        f = np.zeros_like(g)
        for m in (3, 5, 8, 13, 29, 47):
            f += rnd.uniform(0.3, 1.0) * np.sin(m * g + rnd.uniform(0, 6.28)) / m ** 0.75
        S = cen + r * (1 + 0.040 * f)[..., None]
        base = (712 if az == 90 else 0)
        orig = der * ((S[..., 0] - base) * K)[..., None]
        orig[..., 2] = (860 - S[..., 1]) * K
        orig = orig - d * 0.35
        if az != 90:
            orig = orig + np.array((0, (690 - 712) * K, 0))
        paso = 4
        Pb = np.empty(orig.shape)
        Nb = np.empty(orig.shape)
        idx = sorted(set(list(range(0, nu, paso)) + [nu - 1]))
        G = np.empty((len(idx), len(idx), 6))
        for i, ii in enumerate(idx):
            for j, jj in enumerate(idx):
                p, n = rayo(guia, orig[ii, jj], d)
                G[i, j, :3], G[i, j, 3:] = p, n
        G2 = np.apply_along_axis(lambda c: np.interp(np.arange(nu), idx, c), 0, G)
        G2 = np.apply_along_axis(lambda c: np.interp(np.arange(nu), idx, c), 1, G2)
        Pb, Nb = G2[..., :3], unit(G2[..., 3:])
        borde = np.minimum(np.minimum(Uu, 1 - Uu), np.minimum(V, 1 - V))
        w = Pb.reshape(-1, 3).astype(np.float32)
        alza = 0.7 + 1.9 * suave(borde, 0.0, 0.09) + 0.7 * T.ruido(w, 45, 3, sem).reshape(borde.shape)
        alza += 0.35 * np.sin(V * 95 + 3 * T.ruido(w, 40, 2, sem + 2).reshape(borde.shape))  # canalé de la tela
        X = Pb + Nb * (alza * K)[..., None]
        Y = Pb - Nb * (1.6 * K)
        ob = cerrada("Remiendo_gorro_" + nombre, X, Y)
        nn = nu * nu
        bb = np.concatenate([borde.ravel(), borde.ravel()])[:2 * nn]
        vv = np.concatenate([V.ravel(), V.ravel()])

        def fn(co, no):
            c = np.repeat(T.hex_rgb("#8c423c")[None, :], len(co), axis=0)
            r1, r2 = T.ruido(co, 40, 3, 61), T.ruido(co * np.array((1, 1, 5), np.float32), 60, 3, 62)
            c = mezcla(c, "#68292b", suave(r1, -0.1, 0.7) * 0.6)
            c = mezcla(c, "#a9564e", suave(r2, 0.0, 0.6) * 0.5)
            c = mezcla(c, "#5a2226", suave(np.sin(vv * 95), 0.2, 1.0) * 0.35)
            c = mezcla(c, "#47191c", suave(-bb, -0.06, 0.0) * 0.6)
            return c
        T.pintar(ob, fn)
        T.poner(ob, T.material("remiendo_gorro", "lino", "#7c3336", atributo="Col", relieve=0.7))
        ob["zona"] = "cabeza"
        # puntadas que cruzan el borde
        m = [0.0, 0.5, 1.0]
        cerco = np.concatenate([X[0, :], X[1:, -1], X[-1, -2::-1], X[-2:0:-1, 0]])
        largo = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.vstack([cerco, cerco[:1]]), axis=0), axis=1))]) / K
        hebras, s = [], 2.0
        grande = nombre != "frente_I"
        nc = np.concatenate([Nb[0, :], Nb[1:, -1], Nb[-1, -2::-1], Nb[-2:0:-1, 0]])
        while s < largo[-1] - 2.5:
            i = int(np.searchsorted(largo, s)) % len(cerco)
            c0, n0 = cerco[i], nc[i]
            tg = unit(cerco[(i + 3) % len(cerco)] - cerco[i - 3])
            br = np.cross(n0, tg)
            ang = rnd.normal(0, 0.42)
            dd = br * math.cos(ang) + tg * math.sin(ang)
            L = rnd.uniform(4.2, 8.2) * (1 if grande else 0.8) * 0.5
            xs = np.array([-1, -0.55, 0, 0.55, 1.0])
            pts, ns = T.adherir([c0 + dd * L * K * x for x in xs], guia)
            alto = np.array([0.2, 1.9, 2.6, 2.2, 0.2]) if grande else np.array([0.2, 1.9, 2.4, 2.1, 0.2])
            hebras.append(T.tubo("h", pts + ns * (alto * K)[:, None], np.array([0.8, 1.0, 1.05, 1.0, 0.8]) * rnd.uniform(0.50, 0.74) * K,
                                 lados=8, seg=5, arriba=tuple(n0)))
            s += rnd.uniform(5.0, 11.5)
        todas += hebras
    pr = T.juntar("Puntadas_remiendos", todas)
    T.poner(pr, hilo)
    # ribete: puntadas cortas y desiguales a caballo del borde de arriba
    cam, fue = np.load(os.path.join(TMP, "ribete.npy"))
    rnd = np.random.RandomState(4)
    largo = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(cam, axis=0), axis=1))]) / K
    hebras, s = [], 3.0
    while s < largo[-1] - 3:
        i = int(np.searchsorted(largo, s))
        c0 = cam[i]
        tg = unit(cam[(i + 4) % len(cam)] - cam[i - 4])
        ab = unit(fue[i] - cam[i])
        ang = rnd.normal(0.45, 0.5)
        dd = ab * math.cos(ang) + tg * math.sin(ang)
        L = rnd.uniform(2.6, 5.0) * K
        pts, ns = T.adherir([c0 - dd * L * 0.9, c0 - dd * L * 0.3, c0 + dd * L * 0.4, c0 + dd * L * 1.1], rib)
        hebras.append(T.tubo("h", pts + ns * (np.array([-0.2, 1.3, 1.2, -0.4]) * K)[:, None],
                             np.array([0.7, 1, 1, 0.6]) * rnd.uniform(0.62, 0.95) * K, lados=7, seg=4, arriba=tuple(ns[1])))
        s += rnd.uniform(5.0, 19.0)
    pb = T.juntar("Puntadas_ribete", hebras)
    T.poner(pb, hilo2)
    # borde de arriba de la banda
    th = np.radians(np.linspace(-24, 1, 5))
    hebras = []
    for x in th:
        q = envolvente(np.array([2.45 + rnd.uniform(-0.1, 0.1), 3.0]), np.array([x + rnd.uniform(-0.03, 0.03)]))[:, 0]
        pts, ns = T.adherir([mundo(q[0] * (1 - f) + q[1] * f) for f in (0, 0.35, 0.7, 1.0)], guia)
        hebras.append(T.tubo("h", pts + ns * (np.array([-0.2, 1.4, 1.4, -0.2]) * K)[:, None], np.array([0.7, 1, 1, 0.7]) * 0.55 * K, lados=7, seg=4))
    bb = T.juntar("Puntadas_banda", hebras)
    T.poner(bb, hilo)
    ob = T.juntar("Puntadas_gorro", [pr, pb, bb])
    ob["zona"] = "cabeza"
    for n in ("Gorro", "_guia", "Ribete_gorro"):
        bpy.data.objects.remove(bpy.data.objects[n])


def cerrada(nombre, X, Y):
    """Placa con cara de arriba X, de abajo Y (n, m, 3) y cantos cerrados."""
    n, m = X.shape[:2]
    i, j = np.arange(n - 1)[:, None] * m, np.arange(m - 1)[None, :]
    Q = np.stack([i + j, i + j + 1, i + m + j + 1, i + m + j], axis=-1).reshape(-1, 4)
    N = n * m
    c = np.concatenate([np.arange(m), np.arange(1, n) * m + m - 1, (n - 1) * m + np.arange(m - 2, -1, -1), np.arange(n - 2, 0, -1) * m])
    c2 = np.roll(c, -1)
    L = np.stack([c2, c, c + N, c2 + N], axis=1)
    Q = np.vstack([Q, Q[:, ::-1] + N, L])
    V = np.vstack([X.reshape(-1, 3), Y.reshape(-1, 3)])
    if T._volumen(V, Q) < 0:
        Q = Q[:, ::-1]
    return T._objeto(nombre, V, Q)


# ------------------------------------------------------------------ borla
def etapa_borla():
    rnd = np.random.RandomState(9)
    c = np.array(BORLA)
    cw = mundo(c)
    R = BORLA_R

    def f(p):
        return T.esfera(p, cw, (R - 2.6) * K) + T.ruido(p, 60, 2, 3) * 1.5 * K
    nucleo = T.malla_sdf("n", f, cw - 0.03, cw + 0.03, voxel=0.0012)
    piezas = [nucleo]
    # hebras gruesas de lana: nacen del cuello y rodean la bola hasta abajo
    for i in range(620):
        a = rnd.uniform(0, 2 * math.pi)
        ini = rnd.uniform(0.02, 0.5) if i < 330 else rnd.uniform(0.3, 1.6)
        fin = ini + rnd.uniform(1.1, 2.3)
        fin = min(fin, rnd.uniform(2.6, 3.05))
        gir = rnd.normal(0, 0.7)
        fi = np.linspace(ini, fin, 7)
        rr = R - 2.0 + 1.8 * np.sin(np.linspace(0.15, 0.85, 7) * math.pi) + rnd.uniform(-0.7, 0.9)
        rr[-1] += rnd.uniform(-0.5, 2.6)
        az = a + gir * np.linspace(0, 1, 7) + 0.08 * np.sin(np.linspace(0, 6, 7) + a)
        P = np.stack([c[0] + rr * np.sin(fi) * np.cos(az), c[1] + rr * np.sin(fi) * np.sin(az), c[2] - rr * np.cos(fi) * 0.98], axis=1)
        r = rnd.uniform(0.5, 0.95)
        piezas.append(T.tubo("h", mundo(P), np.array([0.5, 0.9, 1, 1, 1, 0.8, 0.3]) * r * K, lados=5, seg=3))
    # rabillos por abajo
    for i in range(7):
        x, y = rnd.uniform(-3, 3, 2)
        P = [(c[0] + x, c[1] + y, c[2] + R - 3), (c[0] + x * 1.2, c[1] + y * 1.2, c[2] + R + 1), (c[0] + x * 1.7, c[1] + y, c[2] + R + rnd.uniform(2, 5))]
        piezas.append(T.tubo("h", mundo(P), np.array([1.0, 0.8, 0.25]) * K, lados=7, seg=4))
    # atadura del cuello
    for dz, r in ((-19.5, 4.3), (-18.0, 4.6), (-16.6, 4.4)):
        a = np.linspace(0, 2 * math.pi, 17)
        P = np.stack([c[0] + r * np.cos(a), c[1] + r * np.sin(a), c[2] + dz + 0.5 * np.sin(a * 2 + dz)], axis=1)
        piezas.append(T.tubo("h", mundo(P), 1.15 * K, lados=8, seg=3))
    ob = T.juntar("Borla", piezas)

    def fn(co, no):
        q = np.stack([co[:, 0] / K - c[0], co[:, 1] / K + 712 - c[1], c[2] - (860 - co[:, 2] / K)], axis=1)
        r = np.linalg.norm(q, axis=1)
        k = verde_capa(co, 6) * 1.45
        k = mezcla(k, "#5b5a38", suave(T.ruido(co, 70, 2, 5), 0.0, 0.6) * 0.5)
        k = mezcla(k, "#14170e", suave(-r, -(R - 0.2), -(R - 3.2)) * 0.85)
        return k
    T.pintar(ob, fn)
    T.poner(ob, T.material("lana_borla", "lana", "#454a2a", atributo="Col", relieve=0.5))
    ob["zona"] = "cabeza"


# ------------------------------------------------------------------ pelusa
def tenir(pel, ob, k):
    """Cada hebra toma el color de la lana de debajo (así se leen los pliegues y la banda), con su propia variación."""
    n = len(pel.data.vertices)
    co, _ = T._verts(pel)
    raiz = co.reshape(-1, 15, 3)[:, 0]
    a = np.empty(n * 4, np.float32)
    pel.data.attributes["Col"].data.foreach_get("color", a)
    a = a.reshape(-1, 15, 4)
    luz = a[:, 0, :3].mean(axis=1) / float(T.lineal(np.array([0.5]))[0])
    b = np.empty(len(ob.data.vertices) * 4, np.float32)
    ob.data.attributes["Col"].data.foreach_get("color", b)
    b = b.reshape(-1, 4)
    bvh = T._arbol(ob)
    ini = np.empty(len(ob.data.loops), np.int32)
    ob.data.loops.foreach_get("vertex_index", ini)
    com = np.empty(len(ob.data.polygons), np.int32)
    ob.data.polygons.foreach_get("loop_start", com)
    v = ini[com[[bvh.find_nearest(Vector(p.tolist()))[2] for p in raiz]]]
    c = b[v, :3] * (k * np.clip(luz, 0.5, 2.0))[:, None]
    a[:, :, :3] = np.clip(c, 0, 1)[:, None]
    pel.data.attributes["Col"].data.foreach_set("color", a.ravel())
    return pel


def etapa_pelusa():
    carga(["gorro", "borla"])
    g, r, b = [bpy.data.objects[n] for n in ("Gorro", "Ribete_gorro", "Borla")]
    ps = [tenir(T.pelusa("p", g, "#808080", densidad=120000, largo=0.0034, radio=0.00018, alzado=0.10, semilla=1), g, 1.10),
          tenir(T.pelusa("p", g, "#808080", densidad=7000, largo=0.0070, radio=0.00018, alzado=0.10, semilla=2), g, 1.5),
          tenir(T.pelusa("p", r, "#808080", densidad=150000, largo=0.0030, radio=0.00016, alzado=0.14, semilla=3), r, 1.10),
          T.pelusa("p", b, "#565636", densidad=16000, largo=0.005, radio=0.00018, alzado=0.35, semilla=4)]
    for p in ps:  # el taller decide el sentido con la primera hebra, que es un tubo abierto: aquí se mira de verdad
        co = T._verts(p)[0].reshape(-1, 5, 3, 3)
        cara = np.array([tuple(q.vertices) for q in p.data.polygons[:12]])
        v = co.reshape(-1, 15, 3)
        n = np.cross(v[:, cara[:, 2]] - v[:, cara[:, 0]], v[:, cara[:, 3]] - v[:, cara[:, 1]])
        eje = np.repeat(co.mean(axis=2), 3, axis=1).reshape(-1, 15, 3)
        if (n * (v - eje)[:, cara].mean(axis=2)).sum() < 0:
            p.data.flip_normals()
    ob = T.juntar("Pelusa_gorro", ps)
    ob["zona"], ob["pelusa"] = "cabeza", 1
    for n in ("Gorro", "_guia", "Ribete_gorro", "Borla"):
        bpy.data.objects.remove(bpy.data.objects[n])


# ------------------------------------------------------------------ pelo
_GP, _GO, _GD = None, np.array((0, 556, 860 - 304), np.float32), 2.0


def piel(q0):
    """Distancia a la piel (px), leída de una rejilla: se consulta decenas de miles de veces."""
    global _GP
    if _GP is None:
        n = (56, 126, 90)
        i = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing="ij"), axis=-1).reshape(-1, 3)
        _GP = C.macizo((_GO + i * _GD).astype(np.float32)).reshape(n)
    q = np.array(q0, np.float32)
    q[:, 0] = np.abs(q[:, 0])
    g = (q - _GO) / _GD
    lim = np.array(_GP.shape) - 1.001
    c = np.clip(g, 0, lim)
    resto = np.linalg.norm(g - c, axis=1) * _GD
    i = c.astype(np.int32)
    f = c - i
    d = np.zeros(len(q), np.float32)
    for k in range(8):
        o = np.array((k & 1, k >> 1 & 1, k >> 2 & 1))
        j = i + o
        d += np.prod(np.where(o, f, 1 - f), axis=1) * _GP[j[:, 0], j[:, 1], j[:, 2]]
    return (d + resto).astype(np.float32)


def normal_piel(q):
    return C.normal(piel, np.array(q, np.float32))


def fuera(P, minimo):
    """Aparta de la piel los puntos (x, y, py) que estén a menos de `minimo` px."""
    q = np.array(P, np.float32)
    q[:, 2] = 860 - q[:, 2]
    m = np.broadcast_to(np.asarray(minimo, np.float32), (len(q),))
    for _ in range(5):
        d = piel(q)
        falta = np.maximum(m - d, 0)
        if falta.max() < 0.05:
            break
        q = q + normal_piel(q) * falta[:, None]
    q[:, 2] = 860 - q[:, 2]
    return q.astype(np.float64)


def salva_oreja(P, sentido):
    """Saca de la oreja los puntos (x, y, py): hacia delante (+1) o hacia atrás (-1) de su plano."""
    if not sentido:
        return P
    q = np.array(P, float)
    sg = np.sign(q[:, 0].sum()) or 1.0
    q[:, 0] *= sg
    q[:, 2] = 860 - q[:, 2]
    L = C.a_oreja(q.astype(np.float32))
    dentro = suave(L[:, 0], -14, -4) * suave(-L[:, 0], -160, -148) * suave(860 - L[:, 1], 172, 180) * suave(-(860 - L[:, 1]), -243, -236)
    falta = np.maximum(12.0 - L[:, 2], 0) if sentido > 0 else np.minimum(-19.0 - L[:, 2], 0)
    q += np.asarray(C.OR_W, float) * (falta * dentro)[:, None]
    q[:, 2] = 860 - q[:, 2]
    q[:, 0] *= sg
    return q


class Pelo:
    """Junta mechones: cada uno principal lleva hijos más finos que se abren en la punta y pelos sueltos."""

    def __init__(self, semilla):
        self.r = np.random.RandomState(semilla)
        self.p = []
        self.tono = 1.0
        self.n = 0

    def tinta(self, ob, k, claro=0):
        n = len(ob.data.vertices)
        t = np.linspace(0, 1, n)[:, None]
        c = T.hex_rgb("#2b2826")[None, :] * k * (0.62 + 0.38 * np.clip(t / 0.35, 0, 1))
        c = c + (T.hex_rgb("#30271f")[None, :] * k - c) * np.clip((t - 0.6) / 0.4, 0, 1) * 0.6
        T.pintar(ob, lambda co, no: c)
        ob.data.attributes.new("claro", "INT", "POINT").data.foreach_set("value", np.full(n, claro, np.int32))  # 1 = mechón principal
        self.p.append(ob)

    def tira(self, P, ancho, grosor, surcos=3, lados=20, seg=9, claro=0):
        q = np.array(P[:1], np.float32)
        q[:, 2] = 860 - q[:, 2]
        n = normal_piel(q)[0]
        self.tinta(T.mechon("m", mundo(P), ancho * K, grosor * K, surcos=surcos, lados=lados, seg=seg, arriba=tuple(n),
                            semilla=self.r.randint(1 << 30)), self.tono * self.r.uniform(0.7, 1.35), claro)

    def pelo(self, P, r):
        if abs(P[-1][0]) > 77 or P[-1][1] > 781:  # los que se salen de la silueta quedan como alambres
            self.r.uniform(0.9, 1.5)
            return
        self.tinta(T.tubo("m", mundo(P), np.interp(np.linspace(0, 1, len(P)), [0, 0.3, 0.7, 1], [0.8, 1, 0.75, 0.12]) * r * K, lados=4, seg=3),
                   self.tono * self.r.uniform(0.9, 1.5))

    def mechon(self, P, ancho, grosor=None, hijos=3, sueltos=3, abre=1.0, piel_min=(1.0, 2.5, 3.0, 2.5), oreja=0, onda=1.0, vuela=0.0):
        """Greña ondulada: hijos y pelos siguen la misma onda, van juntos y solo se abren en la punta.
        oreja: +1 pasa por delante de la oreja, -1 por detrás. vuela: cuánto se abre la punta hacia fuera (parte del largo)."""
        r = self.r
        NP = 10
        P, _ = T.catmull(P, 3)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        L = s[-1]
        P = np.stack([np.interp(np.linspace(0, L, NP), s, P[:, c]) for c in range(3)], axis=1)
        t = np.linspace(0, 1, NP)[:, None]
        mn = np.interp(t[:, 0], np.linspace(0, 1, len(piel_min)), piel_min)

        def libre(q):
            return salva_oreja(fuera(q, mn), oreja)
        eje = unit(P[-1] - P[0])
        q = np.array(P[4:5], np.float32)
        q[:, 2] = 860 - q[:, 2]
        n = normal_piel(q)[0] * np.array((1, 1, -1))
        lat = unit(np.cross(eje, n))
        ciclos, f1, A = L / r.uniform(62, 100), r.uniform(0, 6.28), onda * r.uniform(2.6, 4.8) * min(L / 55, 1.15)

        def ola(tt, df=0.0, k=1.0):
            a = 2 * math.pi * ciclos * tt + f1 + df
            env = suave(tt, 0.0, 0.45)
            return lat * (A * k * env * np.sin(a)) + n * (0.7 * A * k * env * np.sin(a + 1.4))
        punta = n * (vuela * L * suave(t, 0.45, 1.05) ** 1.5) - np.array((0, 0, 1.0)) * (0.35 * vuela * L * suave(t, 0.7, 1.05) ** 2)
        B = P + punta
        P = libre(B + ola(t))
        self.n += 1
        g = grosor or ancho * 0.42
        self.tira(P, ancho, g, surcos=max(2, int(ancho / 2.4)), lados=20, seg=5, claro=1)
        for i in range(hijos + sueltos):
            es = i < hijos
            lado, alto = r.uniform(-1, 1), r.uniform(-0.1, 0.9)
            junta = 1 - 0.55 * t ** 2
            sale = abre * L * (0.10 if es else 0.11) * suave(t, 0.5, 1.1) ** 1.6
            Q = B + ola(t, r.normal(0, 0.45), r.uniform(0.7, 1.35)) + lat * (lado * (ancho * 0.44 * junta + sale)) + n * (alto * g * 0.62 * junta + r.uniform(-0.2, 0.9) * sale)
            corte = r.uniform(0.62, 1.06) if es else r.uniform(0.62, 1.12)
            tq = t[:, 0] * min(corte, 1.0)
            Q = np.stack([np.interp(tq, t[:, 0], Q[:, c]) for c in range(3)], axis=1)
            if corte > 1:
                Q[-1] += (Q[-1] - Q[-2]) * (corte - 1) * 4
            Q = libre(Q)
            if es:
                a = ancho * r.uniform(0.22, 0.46)
                if abs(Q[-1][0]) > 82:  # púa suelta: se descarta sin mover el azar de los demás
                    r.randint(1 << 30), r.uniform(0.7, 1.35)
                    continue
                self.tira(Q, a, a * 0.5, surcos=2, lados=11, seg=4)
            else:
                self.pelo(Q, r.uniform(0.2, 0.4))

    def cierra(self, nombre, mat):
        ob = T.juntar(nombre, self.p)
        T.poner(ob, mat)
        ob["zona"] = "cabeza"
        print("PELO %s: %d mechones claros, %d piezas" % (nombre, self.n, len(self.p)))
        return ob


FLEQUILLO = [  # raíz x, medio (x, py), punta (x, py), ancho, vuelo
    (-27, (-41, 172), (-47, 203), 9.5, 5), (-20, (-35, 167), (-43, 190), 9, 8), (-15, (-24, 163), (-36, 176), 6.5, 10),
    (-4, (-13, 163), (-20, 184), 7, 8), (-8, (-9, 168), (-4, 192), 8.5, 6), (-1, (1, 166), (7, 196), 8.5, 8),
    (4, (7, 162), (14, 178), 6, 11), (10, (19, 164), (23, 185), 7, 8), (15, (27, 163), (38, 175), 6.5, 10),
    (20, (37, 168), (45, 192), 9, 7), (27, (42, 172), (48, 205), 9.5, 5),
]


def patillas(mat, sg, semilla):
    """Greñas que salen de la sien, se despegan de la cara y dejan ver la mejilla."""
    p = Pelo(semilla)
    r = p.r
    # (raíz y, raíz py, medio y, punta y, punta py, separación a media altura, x de la punta, ancho)
    M = [
        (690, 184, 694, 692, 272, 5, 48, 11), (678, 178, 686, 684, 262, 6, 52, 11), (668, 172, 680, 682, 246, 7, 56, 10),  # masa de dentro
        (697, 187, 700, 703, 256, 9, 64, 10), (686, 182, 692, 690, 243, 11, 67, 10), (674, 176, 684, 680, 268, 9, 58, 9),
        (663, 168, 674, 679, 228, 8, 60, 9), (656, 164, 667, 672, 212, 7, 55, 8.5),                                       # sien
        (693, 186, 697, 700, 236, 14, 77, 9), (682, 180, 689, 687, 224, 13, 71, 8), (699, 188, 703, 707, 246, 13, 74, 8.5),  # puntas abiertas
        (670, 174, 681, 686, 252, 13, 66, 8), (688, 184, 693, 688, 264, 11, 61, 8),
    ]
    for i, (y0, py0, y1, yt, pt, sep, xt, w) in enumerate(M):
        p.tono = 0.7 if i < 3 else (0.95 if i < 8 else 1.2)
        pt = pt + r.uniform(-7, 7)
        yt, xt = yt + r.uniform(-4, 4), xt + r.uniform(-3, 3)
        d = pt - py0
        q = np.array([(46, y0, py0), (52, (y0 + y1) / 2, py0 + d * 0.25), (52, y1, py0 + d * 0.62), (xt, yt, pt)], float)
        q[:3] = pega(q[:3], (1.5, 3 + sep * 0.5, 3 + sep))
        q[:, 0] *= sg
        p.mechon(q, w * r.uniform(0.9, 1.12), hijos=5, sueltos=9, abre=1.0, piel_min=(1.0, 2.0, 2.5, 2.5), oreja=1, onda=1.45, vuela=r.uniform(0.03, 0.12))
    return p.cierra("Patillas_" + ("I" if sg > 0 else "D"), mat)


def pega(q, sep):
    """Coloca cada punto a `sep` px de la piel, moviéndolo por la normal."""
    p = np.array(q, np.float32)
    p[:, 2] = 860 - p[:, 2]
    s = np.asarray(sep, np.float32)
    for _ in range(6):
        p = p + normal_piel(p) * (s - piel(p))[:, None]
    p[:, 2] = 860 - p[:, 2]
    return p.astype(np.float64)


def etapa_pelo():
    mat = T.material("pelo_asesino", "pelo", "#26262a", atributo="Col", relieve=0.8)
    for n in mat.node_tree.nodes:  # reflejos fríos más claros y más anchos que los del taller
        if n.type == "MIX" and abs(n.inputs[7].default_value[2] - 0.16) < 1e-3:
            n.inputs[7].default_value = (0.13, 0.145, 0.175, 1)
        if n.type == "MAP_RANGE" and abs(n.inputs[1].default_value - 0.53) < 1e-3:
            n.inputs[1].default_value, n.inputs[2].default_value = 0.47, 0.68

    def base(p):
        q = C.a_px(p)
        q[:, 0] = np.abs(q[:, 0])
        d = C.macizo(q) - 4.0
        d = d + 16.0 * np.exp(-(((q[:, 1] - 708) / 13) ** 2 + ((860 - q[:, 2] - 209) / 15) ** 2) ** 2)  # el hueco de la oreja, libre
        py = 860 - q[:, 2]
        # línea del pelo: frente alta, sien, patilla hasta la mandíbula, nuca
        g = np.interp(py, [150, 165, 178, 195, 215, 230, 244, 262], [600, 628, 652, 670, 683, 694, 716, 726])
        d = T.inter_s(d, (g - q[:, 1]).astype(np.float32) * 0.8, 4)
        fin = np.interp(q[:, 1], [640, 690, 700, 715, 760], [250, 250, 240, 268, 272])
        d = T.inter_s(d, (py - fin).astype(np.float32) * 0.8, 6)
        d = T.inter_s(d, (138 - py).astype(np.float32), 4)
        a = np.arctan2(q[:, 0], q[:, 1] - 690)
        d = d + 0.8 * np.sin(a * 46 + 3 * T.ruido(p, 20, 2, 3)) * suave(-np.abs(d), -4, 0)
        return (d * K).astype(np.float32)
    ob = T.malla_sdf("Pelo_base", base, (-0.085, -0.14, 0.72), (0.085, 0.08, 0.91), voxel=0.0013)
    T.poner(ob, T.material("pelo_base", "liso", "#0f0d0d", relieve=1.0, rugosidad=0.7))
    ob["zona"] = "cabeza"
    # flequillo
    p = Pelo(21)
    r = p.r
    for x0, (x1, p1), (x2, p2), w, vuelo in FLEQUILLO:
        q = np.array([(x0, 640, 147), (x0 * 0.6 + x1 * 0.4, 636, 147 + (p1 - 147) * 0.45), (x1, 632, p1), (x2, 630, p2)], float)
        q = proyecta(q, (3.0, vuelo, vuelo * 1.0, vuelo * 0.7 + r.uniform(0, 4)))
        p.mechon(q, w, hijos=4, sueltos=5, abre=1.0, piel_min=(1, 2.5, 2.5, 2), onda=0.8, vuela=r.uniform(0.0, 0.10))
    for x0, x1, pt, sal in ((-6, -10, 172, 22), (5, 9, 176, 19), (-18, -26, 173, 17), (13, 12, 194, 12), (-2, 2, 196, 11), (20, 28, 172, 16)):
        q = proyecta(np.array([(x0, 640, 148), (x0 * 0.7 + x1 * 0.3, 630, 157), (x1, 625, (pt + 157) / 2), (x1 * 1.1, 620, pt)], float),
                     (3, 6, sal * 0.6, sal))
        p.mechon(q, 3.0, hijos=1, sueltos=3, abre=1.6, onda=0.6)
        p.n -= 1
    p.cierra("Flequillo", mat)
    patillas(mat, 1, 31)
    patillas(mat, -1, 57)
    # melena: por ángulo alrededor de la nuca (0 = detrás; +-1 = junto a la oreja)
    p = Pelo(77)
    r = p.r
    for capa, (n, largo, vuelo, w) in enumerate(((11, 1.0, 3, 15), (12, 0.84, 8, 12.5), (10, 0.68, 13, 9.5))):
        p.tono = (0.6, 0.9, 1.2)[capa]
        for i in range(n):
            a = ((i + 0.5) / n * 2 - 1) + r.uniform(-0.04, 0.04)
            f = a * math.radians(74)
            sx, cy = math.sin(f), math.cos(f)
            py0 = 200 - 10 * abs(a) ** 2 - capa
            tip = (282 - 18 * abs(a) ** 1.5) if capa == 0 else 277 - 14 * abs(a)
            pt = py0 + (tip - py0) * largo + r.uniform(-13, 9)
            R = np.array([50, 54 + vuelo * 0.6, 55 + vuelo * 1.0, 60 + vuelo * 1.3 + r.uniform(-4, 7)])
            giro = np.array([0, 0, r.uniform(-0.10, 0.10), r.uniform(-0.30, 0.30)])
            q = np.stack([R * np.sin(f + giro) * 1.0, 693 + R * np.cos(f + giro) * 1.02,
                          [py0, py0 + (pt - py0) * 0.36, py0 + (pt - py0) * 0.72, pt]], axis=1)
            q[2, 2] += 3
            p.mechon(q, w * r.uniform(0.85, 1.15), hijos=4, sueltos=6, abre=1.0, oreja=-1, piel_min=(1, 3, 3, 3), onda=1.1, vuela=r.uniform(0.04, 0.20) if capa else 0.03)
    # silueta: mechones que asoman por debajo y detrás de las orejas
    for sg in (1, -1):
        for xt, yt, pt, y0 in ((72, 729, 244, 722), (64, 734, 258, 726), (66, 743, 236, 732), (54, 750, 264, 736), (50, 762, 240, 742), (36, 768, 252, 748)):
            x0 = 47 * math.sqrt(max(1 - ((y0 - 690) / 62) ** 2, 0))
            q = np.array([(x0, y0, 200), (x0 + (xt - x0) * 0.35, y0 + (yt - y0) * 0.4, 214 + (pt - 214) * 0.3),
                          (x0 + (xt - x0) * 0.68, y0 + (yt - y0) * 0.75, 214 + (pt - 214) * 0.78), (xt, yt, pt)], float)
            q[1:, :2] += r.uniform(-3, 3, (3, 2))
            q[1:, 2] += r.uniform(-4, 4, 3)
            q[:, 0] *= sg
            p.mechon(q, 8.5, hijos=4, sueltos=6, abre=1.1, oreja=-1, onda=1.1, vuela=r.uniform(0.05, 0.18))
    p.cierra("Melena", mat)


def proyecta(q, sep):
    """Puntos del flequillo: a `sep` px por delante de la piel, mirando de frente."""
    s = C.proy(piel, x=np.clip(q[:, 0], -40, 40).astype(np.float32), py=q[:, 2])  # más afuera el rayo ya no toca la cara
    out = np.array(q, float)
    out[:, 1] = s[:, 1] - np.asarray(sep, float)
    return out


# ------------------------------------------------------------------ guardar, cargar, ver
ETAPAS = {"gorro": etapa_gorro, "remiendos": etapa_remiendos, "borla": etapa_borla, "pelusa": etapa_pelusa, "pelo": etapa_pelo}
OBJ = (-0.01, 0.01, 0.83)


def guarda(nombre):
    bpy.data.libraries.write(os.path.join(TMP, nombre + ".blend"), {bpy.data.collections["tmp_" + nombre]}, compress=False)


def carga(etapas, col=None, guia=True):
    for n in etapas:
        ruta = os.path.join(TMP, n + ".blend")
        if not os.path.exists(ruta):
            print("AVISO falta", ruta)
            continue
        with bpy.data.libraries.load(ruta, link=False) as (de, a):
            a.objects = [o for o in de.objects if guia or not o.startswith("_")]
        for o in a.objects:
            (col or bpy.context.scene.collection).objects.link(o)


def ver(vistas, muestras, pref="gorro_"):
    for v in vistas:
        if v in T.VISTAS:
            T.comparar(v, pref + v, escala=3 if v in ("cara", "cara_lado", "nuca") else 2, muestras=muestras)
        elif v == "hoja":
            T.hoja(pref + "hoja", OBJ, 0.44, ((-40, 5), (40, 5), (140, 15)), 640, 640, muestras=muestras)
        elif v == "juego":
            T.hoja(pref + "juego", OBJ, 0.44, ((40, 40), (-40, 40), (-140, 30)), 640, 640, muestras=muestras)
        elif v == "dibujo":  # la lámina de frente está girada unos 18 grados
            c = T.VISTAS["cara"]
            ref = T.escalar(T.lamina()[c[1]:c[3], c[0]:c[2]], 930, 750)
            X, Z = T.frente((c[0] + c[2]) / 2 - 3, (c[1] + c[3]) / 2)
            mod = T.render_libre((X, -0.03, Z), -18, 0, 310 * K, 930, 750, muestras=muestras)
            T.guardar(T._ruta(pref + "dibujo"), np.concatenate([ref, mod], axis=1))
        elif v == "color":
            for rec, cajas in (("cara_lado", dict(copa=(680, 130, 710, 150), alto=(730, 105, 770, 125), cola=(826, 180, 842, 205), borla=(830, 235, 848, 252), remiendo=(682, 138, 700, 155), melena=(715, 238, 745, 260), patilla=(674, 200, 690, 240), capucha=(700, 283, 740, 302))),):
                c = T.VISTAS[rec]
                m = T.render_orto(T.vista_de(rec), rec, 1, muestras=muestras)
                for n, (a, b, a2, b2) in cajas.items():
                    x = [i.reshape(-1, 3) for i in (T.lamina()[b:b2, a:a2], m[b - c[1]:b2 - c[1], a - c[0]:a2 - c[0]])]
                    print("COLOR %s lamina %s %.3f modelo %s %.3f" % (n, T.rgb_hex(x[0].mean(0)), x[0].std(), T.rgb_hex(x[1].mean(0)), x[1].std()))
        else:  # az_el_ancho[_z]
            n = [float(k) for k in v.split("_")]
            o = (OBJ[0], OBJ[1], n[3]) if len(n) > 3 else OBJ
            T.render_libre(o, n[0], n[1], n[2], 900, 900, salida=pref + "libre_%s" % v, muestras=muestras)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["todo"]
    os.makedirs(TMP, exist_ok=True)
    if "q2" in args:
        T.CALIDAD = 2.0
    muestras = next((int(a[1:]) for a in args if a[0] == "m" and a[1:].isdigit()), 32)
    for e in [e for e in ETAPAS if e in args or "todo" in args]:
        T.nueva()
        T.coleccion("tmp_" + e)
        with T.cronometro("etapa " + e):
            ETAPAS[e]()
        guarda(e)
    vistas = [v for a in args if a.startswith("ver:") for v in a[4:].split(",")]
    monta = "montar" in args or "todo" in args
    if vistas or monta:
        T.nueva()
        hay = [e for e in ETAPAS if not ("sinpelusa" in args and e == "pelusa")]
        carga(hay, T.coleccion("gorro"), guia=False)
        if monta:
            tri = 0
            for o in bpy.data.objects:
                o.data.calc_loop_triangles()
                n = len(o.data.loop_triangles)
                tri += n
                print("PIEZA %s: %d triángulos, zona %s, revisar %s" % (o.name, n, o.get("zona"), T.revisar(o, False)))
            print("PIEZA total: %d triángulos" % tri)
            T.guardar_parte("gorro")
        if vistas:
            T.cargar_partes(([] if "solo" in args else ["cabeza"]) + (["torso"] if "torso" in args else []))
            with T.cronometro("ver"):
                ver(vistas, muestras, "gorro_t_" if "torso" in args else "gorro_")
