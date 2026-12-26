# -*- coding: utf-8 -*-
"""Biblioteca común para esculpir el asesino por código (Blender 5.2). Ver docs/conceptos/asesino_sumicio/PLAN_AGENTES.md.

Uso desde una parte:
    import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import taller as T
    T.nueva(); T.coleccion("cabeza"); ...; T.guardar_parte("cabeza")
Borrador rápido: T.CALIDAD = 2.0 (vóxel doble) y comparar(..., escala=2, muestras=8). Final: CALIDAD = 1.0.
"""
import os
import sys
import math
import time
import contextlib
import bpy
import numpy as np
import openvdb as vdb
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

_AQUI = os.path.dirname(os.path.abspath(__file__))
if _AQUI not in sys.path:
    sys.path.insert(0, _AQUI)
import recortes  # noqa: E402
from recortes import cargar, guardar, escalar, VISTAS  # noqa: E402,F401

# Multiplica el vóxel de malla_sdf: 1.0 = final, 2.0 = borrador.
CALIDAD = 1.0

# ------------------------------------------------------------------ medidas
K = 0.00125
RAIZ = recortes.RAIZ
SALIDA = os.path.join(RAIZ, "output", "asesino")
PARTES = os.path.join(SALIDA, "partes")
CAPTURAS = os.path.join(SALIDA, "capturas")


def frente(px, py):
    return ((px - 294) * K, (860 - py) * K)


def lado(px, py):
    return ((px - 712) * K, (860 - py) * K)


def espalda(px, py):
    return (-(px - 1137) * K, (860 - py) * K)


# ------------------------------------------------------------------ colores
def hex_rgb(h):
    """'#rrggbb' (o tupla 0-1) -> np sRGB 0-1."""
    if isinstance(h, str):
        h = h.lstrip("#")
        return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)
    return np.array(h[:3], np.float32)


def rgb_hex(c):
    return "#%02x%02x%02x" % tuple(int(round(float(v) * 255)) for v in np.clip(c[:3], 0, 1))


def lineal(c):
    c = np.asarray(c, np.float32)
    return np.where(c <= 0.04045, c / 12.92, ((np.maximum(c, 0) + 0.055) / 1.055) ** 2.4).astype(np.float32)


# Zonas de la lámina (px x0,y0,x1,y1) de donde sale cada color (mediana).
ZONAS_COLOR = {
    "piel_clara": (261, 207, 268, 218), "piel_sombra": (264, 238, 270, 247), "nariz": (313, 222, 321, 234),
    "oreja_interior": (184, 200, 200, 208), "pelo": (239, 215, 249, 235), "lana_capa": (226, 341, 256, 355),
    "lana_gorro": (222, 105, 236, 120), "camisa": (262, 390, 288, 408), "faja": (257, 435, 290, 446),
    "pantalon": (252, 545, 272, 575), "venda": (198, 704, 224, 714), "piel_oliva": (158, 436, 168, 446), "zapato": (173, 836, 196, 848),
    "ojo": (279, 197, 284, 201), "diente": (296, 243, 300, 246), "veneno": (1491, 386, 1497, 395),
}
_LAMINA = None


def lamina():
    """Lámina completa, RGB sRGB 0-1, fila 0 arriba."""
    global _LAMINA
    if _LAMINA is None:
        _LAMINA = cargar(recortes.LAMINA)[:, :, :3].copy()
    return _LAMINA


COLORES = {"oliva": "#5b572b", "verde": "#334138", "granate": "#7a3535", "cuero": "#6a462a",
           "lino": "#bc9972", "cian": "#4faf9e"}
for _n, (_a, _b, _c, _d) in ZONAS_COLOR.items():
    COLORES[_n] = rgb_hex(np.median(lamina()[_b:_d, _a:_c].reshape(-1, 3), axis=0))


@contextlib.contextmanager
def cronometro(texto):
    t = time.time()
    yield
    print("TIEMPO %s: %.2f s" % (texto, time.time() - t), flush=True)


# ------------------------------------------------------------------ distancias (SDF)
def _v(x):
    return np.asarray(x, np.float32)


def _norma(q):
    return np.sqrt(np.einsum("ij,ij->i", q, q))


def matriz_euler(rot):
    """Euler XYZ en grados (como en Blender) -> matriz 3x3."""
    rx, ry, rz = [math.radians(a) for a in rot]
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return (Z @ Y @ X).astype(np.float32)


def _local(p, c, rot):
    q = p - _v(c)
    return q if rot is None else q @ matriz_euler(rot)


def esfera(p, c, r):
    return _norma(p - _v(c)) - r


def elipsoide(p, c, radios, rot=None):
    q = _local(p, c, rot)
    r = _v(radios)
    k0 = _norma(q / r)
    k1 = _norma(q / (r * r))
    return np.where(k1 > 1e-6, k0 * (k0 - 1.0) / np.maximum(k1, 1e-6), -r.min()).astype(np.float32)


def capsula(p, a, b, ra, rb):
    """Cono redondeado exacto entre a (radio ra) y b (radio rb)."""
    a, b = _v(a), _v(b)
    ba = b - a
    l2 = float(ba @ ba)
    rr = float(ra - rb)
    a2 = l2 - rr * rr
    if a2 <= 1e-12:  # una esfera contiene a la otra
        return np.minimum(esfera(p, a, ra), esfera(p, b, rb))
    il2 = 1.0 / l2
    pa = p - a
    y = pa @ ba
    z = y - l2
    w = pa * l2 - ba[None, :] * y[:, None]
    x2 = np.einsum("ij,ij->i", w, w)
    y2 = y * y * l2
    z2 = z * z * l2
    k = np.sign(rr) * rr * rr * x2
    medio = (np.sqrt(np.maximum(x2 * a2 * il2, 0)) + y * rr) * il2 - ra
    d = np.where(np.sign(y) * a2 * y2 < k, np.sqrt(x2 + y2) * il2 - ra, medio)
    return np.where(np.sign(z) * a2 * z2 > k, np.sqrt(x2 + z2) * il2 - rb, d).astype(np.float32)


def caja(p, c, medios, r=0.0, rot=None):
    q = np.abs(_local(p, c, rot)) - (_v(medios) - r)
    return (_norma(np.maximum(q, 0)) + np.minimum(q.max(axis=1), 0) - r).astype(np.float32)


def toro(p, c, R, r, rot=None):
    """Eje del toro = Z local."""
    q = _local(p, c, rot)
    a = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2) - R
    return (np.sqrt(a * a + q[:, 2] ** 2) - r).astype(np.float32)


def plano(p, punto, normal):
    n = _v(normal)
    n = n / np.linalg.norm(n)
    return (p - _v(punto)) @ n


def catmull(puntos, seg=8, valores=None):
    """Catmull-Rom centrípeta. Devuelve (pts, valores interpolados o None)."""
    P = np.asarray(puntos, np.float64)
    n = len(P)
    if valores is None:
        V = None
    else:
        V = np.atleast_1d(np.asarray(valores, np.float64))
        if len(V) != n:  # un solo radio o lista corta: repartir a lo largo
            V = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(V)), V)
    if seg <= 1 or n < 3:
        t = np.linspace(0, n - 1, (n - 1) * max(seg, 1) + 1)
        i = np.minimum(t.astype(int), n - 2)
        f = (t - i)[:, None]
        return (P[i] * (1 - f) + P[i + 1] * f), (None if V is None else np.interp(t, np.arange(n), V))
    E = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out, par = [], []
    for i in range(n - 1):
        p0, p1, p2, p3 = E[i], E[i + 1], E[i + 2], E[i + 3]
        t0 = 0.0
        t1 = t0 + max(np.linalg.norm(p1 - p0), 1e-9) ** 0.5
        t2 = t1 + max(np.linalg.norm(p2 - p1), 1e-9) ** 0.5
        t3 = t2 + max(np.linalg.norm(p3 - p2), 1e-9) ** 0.5
        for s in range(seg):
            t = t1 + (t2 - t1) * s / seg
            a1 = (t1 - t) / (t1 - t0) * p0 + (t - t0) / (t1 - t0) * p1
            a2 = (t2 - t) / (t2 - t1) * p1 + (t - t1) / (t2 - t1) * p2
            a3 = (t3 - t) / (t3 - t2) * p2 + (t - t2) / (t3 - t2) * p3
            b1 = (t2 - t) / (t2 - t0) * a1 + (t - t0) / (t2 - t0) * a2
            b2 = (t3 - t) / (t3 - t1) * a2 + (t - t1) / (t3 - t1) * a3
            out.append((t2 - t) / (t2 - t1) * b1 + (t - t1) / (t2 - t1) * b2)
            par.append(i + s / seg)
    out.append(P[-1])
    par.append(n - 1)
    return np.array(out), (None if V is None else np.interp(par, np.arange(n), V))


def tubo_curva(p, puntos, radios, aplastado=None, arriba=None):
    """SDF de una curva suavizada con radio variable. aplastado = grosor/ancho de la sección según `arriba`."""
    P, R = catmull(puntos, 6, radios)
    P, R = P.astype(np.float32), R.astype(np.float32)
    d = np.full(len(p), 1e9, np.float32)
    up0 = _v(arriba if arriba is not None else (0, 0, 1))
    for i in range(len(P) - 1):
        a, ba = P[i], P[i + 1] - P[i]
        l2 = float(ba @ ba)
        if l2 < 1e-14:
            continue
        pa = p - a
        h = np.clip((pa @ ba) / l2, 0, 1)
        q = pa - ba[None, :] * h[:, None]
        r = R[i] + (R[i + 1] - R[i]) * h
        if aplastado is None or aplastado == 1.0:
            di = _norma(q) - r
        else:
            t = ba / math.sqrt(l2)
            up = up0 - t * float(up0 @ t)
            if np.linalg.norm(up) < 1e-4:
                up = np.cross(t, (1, 0, 0))
            up = (up / np.linalg.norm(up)).astype(np.float32)
            lat = np.cross(t, up).astype(np.float32)
            qu, qs, qt = q @ up, q @ lat, q @ t
            rr = np.maximum(r, 1e-6)
            ru = rr * aplastado
            k0 = np.sqrt((qs / rr) ** 2 + (qt / rr) ** 2 + (qu / ru) ** 2)
            k1 = np.sqrt((qs / rr ** 2) ** 2 + (qt / rr ** 2) ** 2 + (qu / ru ** 2) ** 2)
            di = np.where(k1 > 1e-9, k0 * (k0 - 1) / np.maximum(k1, 1e-9), -rr * min(1.0, aplastado))
        np.minimum(d, di, out=d)
    return d


def union(*ds):
    d = ds[0]
    for o in ds[1:]:
        d = np.minimum(d, o)
    return d


def union_s(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def inter_s(a, b, k):
    return -union_s(-a, -b, k)


def resta_s(a, b, k):
    """a menos b."""
    return -union_s(-a, b, k)


def cascara(d, grosor):
    """Lámina de grosor total `grosor` centrada en la superficie d=0."""
    return np.abs(d) - grosor * 0.5


def espejo(p):
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    return q


# ------------------------------------------------------------------ ruido
_PERM = np.random.RandomState(1234).permutation(256).astype(np.int64)
_PERM = np.concatenate([_PERM, _PERM])
_GRAD = np.array([(1, 1, 0), (-1, 1, 0), (1, -1, 0), (-1, -1, 0), (1, 0, 1), (-1, 0, 1), (1, 0, -1), (-1, 0, -1),
                  (0, 1, 1), (0, -1, 1), (0, 1, -1), (0, -1, -1), (1, 1, 0), (-1, 1, 0), (0, -1, 1), (0, -1, -1)],
                 np.float32)


def _perlin(q):
    fl = np.floor(q)
    i = fl.astype(np.int64) & 255
    f = (q - fl).astype(np.float32)
    u = f * f * f * (f * (f * 6 - 15) + 10)
    x, y, z = i[:, 0], i[:, 1], i[:, 2]
    res = []
    for dx in (0, 1):
        a = _PERM[x + dx]
        for dy in (0, 1):
            b = _PERM[a + y + dy]
            for dz in (0, 1):
                g = _GRAD[_PERM[b + z + dz] & 15]
                res.append(g[:, 0] * (f[:, 0] - dx) + g[:, 1] * (f[:, 1] - dy) + g[:, 2] * (f[:, 2] - dz))
    ux, uy, uz = u[:, 0], u[:, 1], u[:, 2]
    v = [res[j] + (res[j + 1] - res[j]) * uz for j in (0, 2, 4, 6)]
    w = [v[j] + (v[j + 1] - v[j]) * uy for j in (0, 2)]
    return w[0] + (w[1] - w[0]) * ux


def ruido(p, escala, octavas=3, semilla=0):
    """Ruido de gradiente fractal ~[-1,1]. escala = frecuencia (celdas por unidad)."""
    q = p * np.float32(escala) + np.float32(semilla * 17.317 + 0.137)
    s = np.zeros(len(p), np.float32)
    amp, tot = 1.0, 0.0
    for _ in range(octavas):
        s += amp * _perlin(q)
        tot += amp
        q = q * np.float32(2.03) + np.float32(11.7)
        amp *= 0.5
    return np.clip(s / tot * 1.3, -1, 1)


def surcos(p, escala, semilla=0):
    """[0,1]: 1 en la línea de la arruga, 0 lejos. d += surcos(...)*prof talla surcos; d -= ... hace crestas."""
    n = ruido(p, escala, 2, semilla)
    return np.clip(1.0 - np.abs(n) * 3.0, 0, 1) ** 2


def celdas(p, escala, semilla=0):
    """Voronoi: (F1, F2-F1), en unidades de celda."""
    q = p * np.float32(escala)
    fl = np.floor(q)
    i = fl.astype(np.int64)
    f = (q - fl).astype(np.float32)
    f1 = np.full(len(p), 9.0, np.float32)
    f2 = np.full(len(p), 9.0, np.float32)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                h = _PERM[_PERM[_PERM[(i[:, 0] + dx + semilla * 31) & 255] + ((i[:, 1] + dy) & 255)] + ((i[:, 2] + dz) & 255)]
                ox = dx + _PERM[h + 1] / 255.0 - f[:, 0]
                oy = dy + _PERM[h + 71] / 255.0 - f[:, 1]
                oz = dz + _PERM[h + 133] / 255.0 - f[:, 2]
                d = (ox * ox + oy * oy + oz * oz).astype(np.float32)
                m = d < f1
                f2 = np.where(m, f1, np.minimum(f2, d))
                f1 = np.where(m, d, f1)
    f1, f2 = np.sqrt(f1), np.sqrt(f2)
    return f1, f2 - f1


# ------------------------------------------------------------------ mallado
_COL_ACTUAL = None
_BVH = {}


def coleccion(nombre):
    """Crea (o recupera) la colección y la deja como destino de los objetos nuevos."""
    global _COL_ACTUAL
    c = bpy.data.collections.get(nombre)
    if c is None:
        c = bpy.data.collections.new(nombre)
    raiz = bpy.context.scene.collection
    if c.name not in raiz.children:
        raiz.children.link(c)
    _COL_ACTUAL = c.name
    return c


def _destino(col):
    if col is None:
        col = bpy.data.collections.get(_COL_ACTUAL) if _COL_ACTUAL else None
    if isinstance(col, str):
        col = coleccion(col)
    return col or bpy.context.scene.collection


def _objeto(nombre, verts, caras, col=None, suave=True):
    """caras: array (M,k) o lista de arrays [(M3,3),(M4,4)]."""
    bloques = caras if isinstance(caras, list) else [caras]
    bloques = [np.asarray(b, np.int32) for b in bloques if len(b)]
    verts = np.ascontiguousarray(verts, np.float32)
    me = bpy.data.meshes.new(nombre)
    if bloques:
        me.vertices.add(len(verts))
        me.vertices.foreach_set("co", verts.ravel())
        loops = np.concatenate([b.ravel() for b in bloques]).astype(np.int32)
        tam = np.concatenate([np.full(len(b), b.shape[1], np.int32) for b in bloques])
        inicio = np.concatenate([[0], np.cumsum(tam)[:-1]]).astype(np.int32)
        me.loops.add(len(loops))
        me.loops.foreach_set("vertex_index", loops)
        me.polygons.add(len(tam))
        me.polygons.foreach_set("loop_start", inicio)
        me.update(calc_edges=True)
        if suave:
            me.shade_smooth()
        else:
            me.shade_flat()
    ob = bpy.data.objects.new(nombre, me)
    _destino(col).objects.link(ob)
    return ob


def _volumen(v, caras):
    s = 0.0
    v = v.astype(np.float64)
    for f in (caras if isinstance(caras, list) else [caras]):
        for k in range(1, f.shape[1] - 1 if len(f) else 0):
            s += np.einsum("ij,ij->", v[f[:, 0]], np.cross(v[f[:, k]], v[f[:, k + 1]])) / 6.0
    return s


def _suavizar(v, q, pasos):
    """Taubin: alisa el escalonado sin encoger."""
    a = q.ravel()
    b = np.roll(q, -1, axis=1).ravel()
    n = len(v)
    grado = np.maximum(np.bincount(a, minlength=n) + np.bincount(b, minlength=n), 1)[:, None]
    for _ in range(pasos):
        for lam in (0.55, -0.57):
            suma = np.stack([np.bincount(a, v[b, c], n) + np.bincount(b, v[a, c], n) for c in range(3)], axis=1)
            v = v + lam * (suma / grado - v)
    return v.astype(np.float32)


def malla_sdf(nombre, f, minimo, maximo, voxel=0.0015, suavizar=1, coleccion=None, margen=1.6):
    """Malla la superficie f=0 dentro de la caja. Disperso: bloques de 8³ cerca de la superficie, con seguimiento
    a los vecinos para no dejar agujeros. El vóxel real es voxel*CALIDAD.
    margen: súbelo si f tiene ruido fuerte y faltan islas sueltas."""
    t0 = time.time()
    voxel = voxel * CALIDAD
    B = 8
    minimo, maximo = _v(minimo), _v(maximo)
    nb = np.maximum(np.ceil((maximo - minimo) / (voxel * B)).astype(int), 1)
    fondo = float(voxel * 4)
    idx = np.stack(np.meshgrid(*[np.arange(n) for n in nb], indexing="ij"), axis=-1).reshape(-1, 3)
    centros = (minimo + (idx * B + (B - 1) * 0.5) * voxel).astype(np.float32)
    dc = np.concatenate([f(centros[i:i + 200000]) for i in range(0, len(centros), 200000)]).reshape(tuple(nb))
    radio = voxel * B * 0.5 * math.sqrt(3) * margen
    pendientes = [tuple(int(c) for c in x) for x in np.argwhere(np.abs(dc) <= radio)]
    visto = set(pendientes)
    loc = (np.stack(np.meshgrid(*[np.arange(B)] * 3, indexing="ij"), axis=-1).reshape(-1, 3) * voxel).astype(np.float32)
    grid = vdb.FloatGrid(fondo)
    tocado = False
    n_bloques = 0
    LOTE = 384  # ~200k puntos
    while pendientes:
        lote, pendientes = pendientes[:LOTE], pendientes[LOTE:]
        orig = (minimo + np.array(lote, np.float32) * (B * voxel)).astype(np.float32)
        pts = (orig[:, None, :] + loc[None, :, :]).reshape(-1, 3)
        d = np.asarray(f(pts), np.float32).reshape(len(lote), B, B, B)
        for k, bl in enumerate(lote):
            a = np.clip(d[k], -fondo, fondo)
            for eje in range(3):  # cerrar en los bordes de la caja
                for extremo, cara in ((0, 0), (nb[eje] - 1, B - 1)):
                    if bl[eje] == extremo:
                        s = [slice(None)] * 3
                        s[eje] = cara
                        if (a[tuple(s)] < 0).any():
                            tocado = True
                            a[tuple(s)] = np.maximum(a[tuple(s)], voxel * 0.5)
            grid.copyFromArray(np.ascontiguousarray(a), ijk=(bl[0] * B, bl[1] * B, bl[2] * B))
            n_bloques += 1
            # seguimiento: si una cara del bloque toca la superficie, evaluar el vecino
            for eje in range(3):
                for paso, cara in ((-1, 0), (1, B - 1)):
                    vec = list(bl)
                    vec[eje] += paso
                    vec = tuple(vec)
                    if vec in visto or not (0 <= vec[eje] < nb[eje]):
                        continue
                    c = np.take(d[k], cara, axis=eje)
                    if c.min() <= voxel * 1.5 and c.max() >= -voxel * 1.5:
                        visto.add(vec)
                        pendientes.append(vec)
    for bl in np.argwhere(dc < 0):  # bloques interiores sin evaluar: macizos
        if tuple(int(c) for c in bl) not in visto:
            o = [int(c) * B for c in bl]
            grid.fill(tuple(o), tuple(x + B - 1 for x in o), -fondo, True)
    if tocado:
        print("AVISO %s: la superficie toca el borde de la caja (queda cortada)" % nombre)
    pts, quads = grid.convertToQuads(0.0)
    del grid
    if len(quads) == 0:
        print("AVISO %s: malla vacía" % nombre)
        return _objeto(nombre, np.zeros((0, 3)), [], coleccion)
    v = pts.astype(np.float32) * np.float32(voxel) + minimo
    q = quads.astype(np.int64)
    if _volumen(v, q) < 0:
        q = q[:, ::-1]
    if suavizar:
        v = _suavizar(v, q, int(suavizar))
    ob = _objeto(nombre, v, q, coleccion)
    print("MALLA %s: %d caras, %d bloques, voxel %.4f, %.2f s" % (nombre, len(q), n_bloques, voxel, time.time() - t0),
          flush=True)
    return ob


# ------------------------------------------------------------------ mallas directas
def _marcos(P, arriba):
    """Tangentes y marcos de transporte paralelo (up, lat)."""
    T = np.gradient(P, axis=0)
    T /= np.maximum(np.linalg.norm(T, axis=1), 1e-12)[:, None]
    u = np.asarray(arriba, np.float64)
    u = u - T[0] * (u @ T[0])
    if np.linalg.norm(u) < 1e-4:
        u = np.cross(T[0], (1, 0, 0)) if abs(T[0][0]) < 0.9 else np.cross(T[0], (0, 1, 0))
    u /= np.linalg.norm(u)
    U = [u]
    for i in range(1, len(P)):
        a, b = T[i - 1], T[i]
        eje = np.cross(a, b)
        s = np.linalg.norm(eje)
        if s > 1e-9:
            u = np.array(Matrix.Rotation(math.atan2(s, a @ b), 3, Vector(eje / s)) @ Vector(u))
        u = u - b * (u @ b)
        u /= np.linalg.norm(u)
        U.append(u)
    U = np.array(U)
    return T, U, np.cross(T, U)


def _barrido(nombre, P, ancho, alto, U, L, lados, tapas, suave, col=None, ondas=None, radio_ref=None):
    """Sección elíptica barrida. ancho/alto: semiejes por anillo. Guarda el atributo 'tubo' (cos, sin, largo/radio)."""
    n = len(P)
    th = np.linspace(0, 2 * math.pi, lados, endpoint=False)
    largo = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    ref = radio_ref or max(float(np.mean(ancho)), 1e-5)
    mod = np.ones((n, lados)) if ondas is None else ondas(th, largo / ref)
    c, s = np.cos(th), np.sin(th)
    V = P[:, None, :] + L[:, None, :] * (c[None, :] * ancho[:, None] * mod)[:, :, None] \
        + U[:, None, :] * (s[None, :] * alto[:, None] * mod)[:, :, None]
    V = V.reshape(-1, 3)
    atr = np.stack([np.tile(c, n), np.tile(s, n), np.repeat(largo / ref, lados)], axis=1)
    i = np.arange(n - 1)[:, None] * lados
    j = np.arange(lados)[None, :]
    j2 = (j + 1) % lados
    quads = np.stack([i + j, i + j2, i + lados + j2, i + lados + j], axis=-1).reshape(-1, 4)
    tris = []
    if tapas:
        extra_v, extra_a = [], []
        for anillo, centro, sentido in ((0, P[0], -1), (n - 1, P[-1], 1)):
            d = P[1] - P[0] if anillo == 0 else P[-1] - P[-2]
            d = d / max(np.linalg.norm(d), 1e-12) * sentido
            k = len(V) + len(extra_v)
            extra_v.append(centro + d * min(ancho[anillo], alto[anillo]) * 0.55)
            extra_a.append((0, 0, largo[anillo] / ref))
            base = anillo * lados + np.arange(lados)
            sig = anillo * lados + (np.arange(lados) + 1) % lados
            a, b = (sig, base) if sentido < 0 else (base, sig)
            tris.append(np.stack([a, b, np.full(lados, k)], axis=1))
        V = np.vstack([V, extra_v])
        atr = np.vstack([atr, extra_a])
    caras = [quads] + tris
    if _volumen(V, caras) < 0:
        caras = [f[:, ::-1] for f in caras]
    ob = _objeto(nombre, V, caras, col, suave)
    a = ob.data.attributes.new("tubo", "FLOAT_VECTOR", "POINT")
    a.data.foreach_set("vector", np.ascontiguousarray(atr, np.float32).ravel())
    return ob


def tubo(nombre, puntos, radios, lados=10, tapas=True, aplastado=1.0, arriba=(0, 0, 1), suave=True, seg=8,
         coleccion=None, torcido=0.0):
    """Tubo por Catmull-Rom. radios: número o lista. aplastado: semieje según `arriba` = radio*aplastado.
    suave=False: polilínea sin redondear. tapas: extremos redondeados.
    torcido (0-0.4): surco helicoidal en la geometría, a juego con el material 'hilo' (usar lados>=14)."""
    P, R = catmull(puntos, seg if suave else 1, radios)
    ref = max(float(np.mean(R)), 1e-5)
    if torcido > 0:  # muestreo fino para que la hélice salga limpia
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        t = np.linspace(0, s[-1], max(int(s[-1] / (ref * 0.17)) + 1, len(P)))
        P = np.stack([np.interp(t, s, P[:, c]) for c in range(3)], axis=1)
        R = np.interp(t, s, R)
    if tapas:  # casquetes
        a = np.radians([80, 58, 30])
        d0, d1 = P[0] - P[1], P[-1] - P[-2]
        d0, d1 = d0 / max(np.linalg.norm(d0), 1e-12), d1 / max(np.linalg.norm(d1), 1e-12)
        P = np.vstack([P[0] + d0 * (R[0] * np.sin(a))[:, None], P, P[-1] + d1 * (R[-1] * np.sin(a[::-1]))[:, None]])
        R = np.concatenate([R[0] * np.cos(a), R, R[-1] * np.cos(a[::-1])])
    _, U, L = _marcos(P, arriba)
    ondas = None
    if torcido > 0:
        def ondas(th, sn):
            return 1 - torcido + torcido * 1.5 * np.abs(np.sin((th[None, :] + 8.0 * sn[:, None]) * 0.5)) ** 0.6
    return _barrido(nombre, P, R, R * aplastado, U, L, lados, tapas, True, coleccion, ondas, ref)


def mechon(nombre, puntos, ancho, grosor, surcos=5, lados=28, seg=10, arriba=(0, -1, 0.3), semilla=0, coleccion=None):
    """Mechón plano acabado en punta, con surcos a lo largo. ancho y grosor son totales, en la zona más gruesa.
    `arriba` = hacia dónde mira la cara plana (normal exterior)."""
    P, _ = catmull(puntos, seg)
    _, U, L = _marcos(P, arriba)
    t = np.linspace(0, 1, len(P))
    perfil = (0.72 + 0.28 * np.sin(np.clip(t / 0.45, 0, 1) * math.pi / 2)) * np.clip(1 - t ** 2.0, 0, 1) ** 0.75
    perfil = np.maximum(perfil, 0.035)
    rnd = np.random.RandomState(semilla)
    fase = rnd.uniform(0, 6.28, 3)

    def ondas(th, sn):
        a = 1 + 0.16 * np.cos(th * surcos * 2 + fase[0])[None, :] + 0.08 * np.cos(th * (surcos * 2 + 3) + fase[1])[None, :]
        return np.repeat(a, len(t), axis=0) * (1 + 0.05 * np.sin(t * 9 + fase[2]))[:, None]

    # raíz abombada en vez de corte plano
    a = np.radians([78, 55, 28])
    d0 = P[0] - P[1]
    d0 /= max(np.linalg.norm(d0), 1e-12)
    P = np.vstack([P[0] + d0 * (perfil[0] * grosor * 0.5 * np.sin(a))[:, None], P])
    perfil = np.concatenate([perfil[0] * np.cos(a), perfil])
    U = np.vstack([np.repeat(U[:1], 3, axis=0), U])
    L = np.vstack([np.repeat(L[:1], 3, axis=0), L])
    t = np.concatenate([np.zeros(3), t])
    return _barrido(nombre, P, perfil * ancho * 0.5, perfil * grosor * 0.5, U, L, lados, True, True, coleccion,
                    ondas, ancho * 0.5)


def superficie(nombre, f_uv, nu, nv, cerrada_u=False, grosor=0.0, coleccion=None):
    """f_uv(U,V) (arrays planos en [0,1]) -> (N,3). Normal = dP/du x dP/dv. Con grosor, se engorda hacia -normal.
    OJO: dP/du x dP/dv debe mirar hacia FUERA; si mira hacia dentro, la cara visible queda a `grosor` de f y lo
    que se cosa (adherir/puntadas) sobre los puntos de f acaba en la cara de dentro. Arreglo: invertir u."""
    u = np.linspace(0, 1, nu, endpoint=not cerrada_u)
    v = np.linspace(0, 1, nv)
    Um, Vm = np.meshgrid(u, v, indexing="xy")  # (nv,nu)
    P = np.asarray(f_uv(Um.ravel(), Vm.ravel()), np.float64)
    cu = nu if cerrada_u else nu - 1
    i = np.arange(cu)[None, :]
    i2 = (i + 1) % nu
    j = np.arange(nv - 1)[:, None] * nu
    Q = np.stack([j + i, j + i2, j + nu + i2, j + nu + i], axis=-1).reshape(-1, 4)
    atr_uv = np.stack([Um.ravel(), Vm.ravel(), np.zeros(Um.size)], axis=1)
    if grosor > 0:
        n = np.zeros_like(P)
        fn = np.cross(P[Q[:, 2]] - P[Q[:, 0]], P[Q[:, 3]] - P[Q[:, 1]])
        for k in range(4):
            np.add.at(n, Q[:, k], fn)
        n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
        N = len(P)
        P = np.vstack([P, P - n * grosor])
        atr_uv = np.vstack([atr_uv, atr_uv])
        # bordes abiertos: aristas usadas una sola vez
        e = np.stack([Q, np.roll(Q, -1, axis=1)], axis=-1).reshape(-1, 2)
        clave = np.minimum(e[:, 0], e[:, 1]) * (N + 1) + np.maximum(e[:, 0], e[:, 1])
        _, inv, cnt = np.unique(clave, return_inverse=True, return_counts=True)
        b = e[cnt[inv.ravel()] == 1]
        lados_q = np.stack([b[:, 1], b[:, 0], b[:, 0] + N, b[:, 1] + N], axis=1)
        Q = np.vstack([Q, Q[:, ::-1] + N, lados_q])
        if _volumen(P, Q) < 0:
            Q = Q[:, ::-1]
    ob = _objeto(nombre, P, Q, coleccion)
    a = ob.data.attributes.new("uv_sup", "FLOAT_VECTOR", "POINT")
    a.data.foreach_set("vector", np.ascontiguousarray(atr_uv, np.float32).ravel())
    return ob


def _verts(ob):
    """Vértices y normales en mundo."""
    me = ob.data
    n = len(me.vertices)
    co = np.empty(n * 3, np.float32)
    me.vertices.foreach_get("co", co)
    no = np.empty(n * 3, np.float32)
    me.vertex_normals.foreach_get("vector", no)
    co, no = co.reshape(-1, 3), no.reshape(-1, 3)
    bpy.context.view_layer.update()
    M = np.array(ob.matrix_world, np.float32)
    co = co @ M[:3, :3].T + M[:3, 3]
    no = no @ np.linalg.inv(M[:3, :3])
    no /= np.maximum(np.linalg.norm(no, axis=1), 1e-12)[:, None]
    return co, no.astype(np.float32)


def revisar(objeto, avisar=True):
    """Devuelve (aristas abiertas o no-manifold, aristas con caras de sentido opuesto, volumen con signo).
    Una pieza cerrada y bien orientada da (0, 0, >0). Las piezas unidas con juntar() cuentan igual."""
    me = objeto.data
    co, _ = _verts(objeto)
    loops = np.empty(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", loops)
    ini = np.empty(len(me.polygons), np.int64)
    me.polygons.foreach_get("loop_start", ini)
    tam = np.diff(np.append(ini, len(loops)))
    sig = np.arange(len(loops)) + 1
    sig[ini + tam - 1] = ini
    a, b = loops, loops[sig]
    n = len(co) + 1
    clave = np.minimum(a, b) * n + np.maximum(a, b)
    orden = np.argsort(clave)
    _, primero, cuenta = np.unique(clave[orden], return_index=True, return_counts=True)
    abiertas = int((cuenta != 2).sum())
    dos = primero[cuenta == 2]
    vueltas = int((a[orden][dos] == a[orden][dos + 1]).sum())
    vol = 0.0
    c = co.astype(np.float64)
    for k in np.unique(tam):
        f = loops[ini[tam == k][:, None] + np.arange(k)]
        vol += _volumen(c, f)
    if avisar and (abiertas or vueltas or vol <= 0):
        print("AVISO revisar %s: %d abiertas, %d invertidas, volumen %.2e" % (objeto.name, abiertas, vueltas, vol))
    return abiertas, vueltas, vol


def juntar(nombre, objetos):
    """Une objetos en uno (conserva materiales y atributos). Los originales desaparecen."""
    objetos = [o for o in objetos if o is not None]
    if any("Col" in o.data.attributes for o in objetos):
        for o in objetos:
            if "Col" not in o.data.attributes:
                a = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
                a.data.foreach_set("color", np.ones(len(o.data.vertices) * 4, np.float32))
    base = objetos[0]
    if len(objetos) > 1:
        bpy.context.view_layer.update()
        with bpy.context.temp_override(active_object=base, object=base, selected_objects=objetos,
                                       selected_editable_objects=objetos):
            bpy.ops.object.join()
    base.name = nombre
    base.data.name = nombre
    return base


def _arbol(ob):
    clave = (ob.as_pointer(), len(ob.data.vertices), len(ob.data.polygons))
    if clave not in _BVH:
        co, _ = _verts(ob)
        caras = [tuple(p.vertices) for p in ob.data.polygons]
        _BVH[clave] = BVHTree.FromPolygons(co.tolist(), caras)
    return _BVH[clave]


def adherir(puntos, objeto, separacion=0.0):
    """Proyecta puntos a la superficie más próxima. Devuelve (puntos + normal*separacion, normales)."""
    bvh = _arbol(objeto)
    P = np.empty((len(puntos), 3))
    N = np.empty((len(puntos), 3))
    for i, p in enumerate(puntos):
        loc, nor, _, _ = bvh.find_nearest(Vector((float(p[0]), float(p[1]), float(p[2]))))
        P[i] = loc + nor * separacion
        N[i] = nor
    return P, N


def remuestrear(camino, paso):
    """Puntos cada `paso` de longitud a lo largo del camino suavizado."""
    P, _ = catmull(camino, 12)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    t = np.arange(paso * 0.5, s[-1], paso)
    return np.stack([np.interp(t, s, P[:, c]) for c in range(3)], axis=1)


def puntadas(nombre, camino, objeto, paso, largo, radio, estilo="cruz", giro=0.0, azar=0.25, semilla=0,
             lados=7, material=None, coleccion=None, separacion=0.0):
    """Puntadas de hilo a lo largo de `camino` pegadas a `objeto`.
    estilo: 'cruz' (X), 'barra' (travesaño perpendicular, como en la tela), 'punto' (pespunte a lo largo).
    largo = longitud de cada hebra; radio = radio del hilo; giro en grados.
    separacion: cuánto levantarlas; sobre una tela con pelusa(), ~0.0015."""
    rnd = np.random.RandomState(semilla)
    C = remuestrear(camino, paso)
    if len(C) == 0:
        return None
    C2 = remuestrear(camino, paso * 0.1)
    C, N = adherir(C, objeto)
    angs = {"cruz": (45, -45), "barra": (90,), "punto": (0,)}[estilo]
    hebras = []
    for c, n in zip(C, N):
        k = int(np.argmin(((C2 - c) ** 2).sum(axis=1)))
        t = C2[min(k + 1, len(C2) - 1)] - C2[max(k - 1, 0)]
        t = t - n * (t @ n)
        t /= max(np.linalg.norm(t), 1e-12)
        b = np.cross(n, t)
        j = rnd.uniform(-azar, azar, 3)
        for m, a in enumerate(angs):
            a = math.radians(a + giro + j[0] * 40)
            d = t * math.cos(a) + b * math.sin(a)
            h = largo * (1 + j[1] * 0.6) * 0.5
            base = [c - d * h, c - d * h * 0.55, c, c + d * h * 0.55, c + d * h]
            alt = [-0.6, 0.9, 1.15 + m * 0.7, 0.9, -0.6]
            S, Ns = adherir(base, objeto)
            pts = S + Ns * (np.array(alt)[:, None] * radio + separacion)
            hebras.append(tubo("%s_h" % nombre, pts, [radio * 0.8, radio, radio, radio, radio * 0.8], lados=lados,
                               seg=4, arriba=tuple(n), coleccion=coleccion))
    ob = juntar(nombre, hebras)
    if material:
        poner(ob, material)
    return ob


def pelusa(nombre, objeto, color, densidad=250000, largo=0.006, radio=0.0004, alzado=0.25, semilla=0,
           coleccion=None):
    """Hebras sueltas y rizadas sobre `objeto` (fieltro). densidad = hebras por unidad² (tope 60000 hebras).
    color '#rrggbb' base; cada hebra varía de tono. alzado: cuánto se separan de la superficie (0-1)."""
    rnd = np.random.RandomState(semilla)
    co, _ = _verts(objeto)
    me = objeto.data
    me.calc_loop_triangles()
    tri = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get("vertices", tri)
    tri = tri.reshape(-1, 3)
    a, b, c = co[tri[:, 0]], co[tri[:, 1]], co[tri[:, 2]]
    cr = np.cross(b - a, c - a).astype(np.float64)
    area = np.linalg.norm(cr, axis=1) * 0.5
    n = int(min(area.sum() * densidad, 60000))
    if n < 1:
        return None
    k = rnd.choice(len(tri), n, p=area / area.sum())
    r1, r2 = np.sqrt(rnd.rand(n))[:, None], rnd.rand(n)[:, None]
    p = a[k] * (1 - r1) + b[k] * r1 * (1 - r2) + c[k] * r1 * r2
    nor = cr[k] / np.maximum(np.linalg.norm(cr[k], axis=1), 1e-12)[:, None]

    def unit(v):
        return v / np.maximum(np.linalg.norm(v, axis=1), 1e-12)[:, None]

    t = unit(np.cross(nor, rnd.normal(size=(n, 3))))
    s = np.cross(nor, t)
    NA, NL = 5, 3
    u = np.linspace(0, 1, NA)
    lg = largo * rnd.uniform(0.6, 1.4, (n, 1))
    curva = rnd.uniform(-0.35, 0.35, (n, 1))
    eje = (p[:, None, :] + t[:, None, :] * (lg * (u - 0.5)[None, :])[:, :, None]
           + s[:, None, :] * (lg * curva * np.sin(u * math.pi * 1.6)[None, :])[:, :, None]
           + nor[:, None, :] * (lg * alzado * u[None, :] ** 1.5 * rnd.uniform(0.2, 1.4, (n, 1))
                                + radio * 0.5)[:, :, None])  # (n,NA,3)
    th = np.linspace(0, 2 * math.pi, NL, endpoint=False)
    rad = radio * (1 - 0.6 * u)
    off = (s[:, None, :] * np.cos(th)[None, :, None] + nor[:, None, :] * np.sin(th)[None, :, None])  # (n,NL,3)
    V = (eje[:, :, None, :] + off[:, None, :, :] * rad[None, :, None, None]).reshape(-1, 3)
    i = np.arange(NA - 1)[:, None] * NL
    j = np.arange(NL)[None, :]
    j2 = (j + 1) % NL
    q1 = np.stack([i + j, i + j2, i + NL + j2, i + NL + j], axis=-1).reshape(-1, 4)
    Q = (q1[None, :, :] + (np.arange(n) * NA * NL)[:, None, None]).reshape(-1, 4)
    if _volumen(V[:NA * NL], q1) < 0:
        Q = Q[:, ::-1]
    ob = _objeto(nombre, V, Q, coleccion)
    tono = np.clip(rnd.lognormal(0.12, 0.4, (n, 1)), 0.45, 2.4)
    col = np.clip(hex_rgb(color)[None, :] * tono + rnd.uniform(-0.02, 0.02, (n, 3)), 0, 1)
    col = np.repeat(lineal(col), NA * NL, axis=0)
    at = ob.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.hstack([col, np.ones((len(col), 1), np.float32)]).astype(np.float32).ravel())
    m = bpy.data.materials.get("_pelusa")
    if m is None:
        m = bpy.data.materials.new("_pelusa")
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        an = m.node_tree.nodes.new("ShaderNodeAttribute")
        an.attribute_name = "Col"
        m.node_tree.links.new(an.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.95
        bsdf.inputs["Specular IOR Level"].default_value = 0.05
    return poner(ob, m)


def reflejar(objeto, nombre, coleccion=None):
    """Copia espejada en X, con normales hacia fuera."""
    bpy.context.view_layer.update()
    me = objeto.data.copy()
    me.name = nombre
    me.transform(Matrix.Scale(-1, 4, (1, 0, 0)) @ objeto.matrix_world)
    me.flip_normals()
    ob = bpy.data.objects.new(nombre, me)
    col = _destino(coleccion) if coleccion else (objeto.users_collection[0] if objeto.users_collection else _destino(None))
    col.objects.link(ob)
    return ob


# ------------------------------------------------------------------ color y materiales
def pintar(objeto, fn, capa="Col"):
    """fn(coords, normales) -> (N,3) sRGB 0-1. Se guarda lineal, por vértice."""
    co, no = _verts(objeto)
    c = lineal(np.clip(np.asarray(fn(co, no), np.float32), 0, 1))
    me = objeto.data
    if capa in me.attributes:
        me.attributes.remove(me.attributes[capa])
    a = me.color_attributes.new(capa, "FLOAT_COLOR", "POINT")
    a.data.foreach_set("color", np.hstack([c, np.ones((len(c), 1), np.float32)]).astype(np.float32).ravel())
    return objeto


class _Nodos:
    """Atajos para montar un árbol de nodos."""

    def __init__(self, nt):
        self.nt = nt
        nt.nodes.clear()
        self.n_x = 0

    def nodo(self, tipo, **props):
        n = self.nt.nodes.new(tipo)
        for k, v in props.items():
            setattr(n, k, v)
        self.n_x += 1
        n.location = (self.n_x * 60, -(self.n_x % 7) * 160)
        return n

    def pon(self, sock, v):
        if isinstance(v, bpy.types.NodeSocket):
            self.nt.links.new(v, sock)
        else:
            sock.default_value = v

    def math(self, op, a, b=0.0, c=None, clamp=False):
        n = self.nodo("ShaderNodeMath", operation=op, use_clamp=clamp)
        self.pon(n.inputs[0], a)
        self.pon(n.inputs[1], b)
        if c is not None:
            self.pon(n.inputs[2], c)
        return n.outputs[0]

    def rango(self, x, a, b, c=0.0, d=1.0, suave=True):
        n = self.nodo("ShaderNodeMapRange", clamp=True, interpolation_type="SMOOTHSTEP" if suave else "LINEAR")
        for i, v in enumerate((x, a, b, c, d)):
            self.pon(n.inputs[i], v)
        return n.outputs[0]

    def mezcla(self, a, b, f, modo="MIX"):
        n = self.nodo("ShaderNodeMix", data_type="RGBA", blend_type=modo)
        self.pon(n.inputs[0], f)
        self.pon(n.inputs[6], a)
        self.pon(n.inputs[7], b)
        return n.outputs[2]

    def por(self, color, escalar_):
        """color * factor escalar."""
        n = self.nodo("ShaderNodeVectorMath", operation="SCALE")
        self.pon(n.inputs[0], color)
        self.pon(n.inputs[3], escalar_)
        return n.outputs[0]

    def vec(self, v, escala=(1, 1, 1), mas=(0, 0, 0)):
        n = self.nodo("ShaderNodeVectorMath", operation="MULTIPLY_ADD")
        self.pon(n.inputs[0], v)
        self.pon(n.inputs[1], escala)
        self.pon(n.inputs[2], mas)
        return n.outputs[0]

    def ruido(self, v, escala, detalle=2.0, rugos=0.5, distorsion=0.0):
        n = self.nodo("ShaderNodeTexNoise")
        self.pon(n.inputs["Vector"], v)
        self.pon(n.inputs["Scale"], escala)
        self.pon(n.inputs["Detail"], detalle)
        self.pon(n.inputs["Roughness"], rugos)
        self.pon(n.inputs["Distortion"], distorsion)
        return n.outputs[0]

    def voronoi(self, v, escala, rasgo="F1"):
        n = self.nodo("ShaderNodeTexVoronoi", feature=rasgo)
        self.pon(n.inputs["Vector"], v)
        self.pon(n.inputs["Scale"], escala)
        return n.outputs["Distance"]

    def relieve(self, altura, distancia, normal=None, fuerza=1.0):
        n = self.nodo("ShaderNodeBump")
        self.pon(n.inputs["Height"], altura)
        self.pon(n.inputs["Distance"], distancia)
        self.pon(n.inputs["Strength"], fuerza)
        if normal is not None:
            self.pon(n.inputs["Normal"], normal)
        return n.outputs[0]


def _lin4(h):
    return tuple(float(x) for x in lineal(hex_rgb(h))) + (1.0,)


def material(nombre, tipo, color, color2=None, atributo=None, escala=1.0, relieve=1.0, rugosidad=None, emision=None):
    """Material pintado de Cycles. tipo: piel lana lino cuero metal madera hilo pelo liso. Colores '#rrggbb' sRGB.
    Coordenadas de objeto (objetos sin escala). escala multiplica la frecuencia del grano; relieve, el bulto."""
    m = bpy.data.materials.get(nombre) or bpy.data.materials.new(nombre)
    m.use_nodes = True
    N = _Nodos(m.node_tree)
    sal = N.nodo("ShaderNodeOutputMaterial")
    bsdf = N.nodo("ShaderNodeBsdfPrincipled")
    N.nt.links.new(bsdf.outputs[0], sal.inputs["Surface"])
    co = N.nodo("ShaderNodeTexCoord").outputs["Object"]
    p = N.vec(co, (escala,) * 3)
    geo = N.nodo("ShaderNodeNewGeometry")

    c_srgb = hex_rgb(color)
    if atributo:
        base = N.nodo("ShaderNodeAttribute", attribute_name=atributo).outputs["Color"]
    else:
        base = _lin4(color)

    def tono(mult, calido=0.0):
        t = np.clip(c_srgb * mult + np.array((calido, calido * 0.4, -calido * 0.5), np.float32), 0, 1)
        return rgb_hex(t)

    def con_color2(b, mascara, defecto):
        """Mezcla hacia color2 (o hacia una variante de la base)."""
        if color2:
            return N.mezcla(b, _lin4(color2), mascara)
        if atributo:
            return N.mezcla(b, N.por(b, float(defecto[0]) ** 2.2), mascara)
        return N.mezcla(b, _lin4(tono(*defecto)), mascara)

    rug, espec, sheen = 0.8, 0.25, 0.0
    rug_tex = None
    normal = None
    R = relieve
    aoi_dist, ao_min, arista_k, arista_col = 0.025 / escala, 0.42, 0.35, 1.45

    if tipo == "piel":
        rug, espec = 0.52, 0.35
        col = con_color2(base, N.rango(N.ruido(p, 28, 3, 0.6), 0.44, 0.72, 0.0, 0.4), (0.78, 0.0))
        rojo = N.rango(N.ruido(N.vec(p, mas=(7, 3, 1)), 22, 2), 0.52, 0.72, 0.0, 0.28)
        col = N.mezcla(col, N.mezcla(col, (1.0, 0.45, 0.28, 1), 0.55, "MULTIPLY"), rojo)
        col = N.por(col, N.rango(N.ruido(p, 120, 3, 0.65), 0.32, 0.68, 0.86, 1.12))
        pecas = N.rango(N.voronoi(p, 190), 0.12, 0.3, 1.0, 0.0)
        pecas = N.math("MULTIPLY", pecas, N.rango(N.ruido(p, 45), 0.5, 0.62))
        col = N.por(col, N.math("SUBTRACT", 1.0, N.math("MULTIPLY", pecas, 0.38)))
        poros = N.voronoi(p, 420)
        arrugas = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", N.ruido(N.vec(p, (1, 1, 2.6)), 38, 2, 0.5, 0.4), 0.5)),
                          0.0, 0.05, 0.0, 1.0)
        col = N.por(col, N.rango(arrugas, 0.0, 1.0, 0.92, 1.0))
        normal = N.relieve(arrugas, 0.0009 * R, None, 0.35)
        normal = N.relieve(poros, 0.0008 * R, normal, 0.6)
        arista_k, ao_min = 0.18, 0.48
    elif tipo == "lana":
        rug, espec, sheen = 0.95, 0.06, 0.12
        col = con_color2(base, N.rango(N.ruido(p, 14, 3, 0.6), 0.45, 0.66), (0.74, 0.012))
        grumo = N.ruido(p, 120, 2, 0.55)
        col = N.por(col, N.rango(grumo, 0.32, 0.68, 0.62, 1.02))
        # hebras rizadas: líneas de nivel de ruido distorsionado, cortadas en trazos cortos
        hebras = None
        for esc, des in ((105, 0), (135, 5.3), (170, 11.9)):
            n = N.ruido(N.vec(p, mas=(des, des * 1.7, des * 0.6)), esc, 0.0, 0.4, 1.6)
            linea = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", n, 0.5)), 0.012, 0.042, 1.0, 0.0)
            corte = N.rango(N.ruido(N.vec(p, mas=(des, 0, 0)), esc * 0.6), 0.46, 0.56)
            linea = N.math("MULTIPLY", linea, corte)
            hebras = linea if hebras is None else N.math("MAXIMUM", hebras, linea)
        claro = N.mezcla(N.por(col, 2.4), (0.16, 0.16, 0.07, 1), 0.2)
        col = N.mezcla(col, claro, N.math("MULTIPLY", hebras, 0.85))
        motas = N.rango(N.voronoi(p, 130), 0.07, 0.18, 1.0, 0.0)
        motas = N.math("MULTIPLY", motas, N.rango(N.ruido(p, 30), 0.55, 0.65))
        col = N.mezcla(col, N.por(col, 3.0), N.math("MULTIPLY", motas, 0.6))
        normal = N.relieve(grumo, 0.0022 * R, None, 0.6)
        normal = N.relieve(hebras, 0.0018 * R, normal, 0.8)
        arista_k, ao_min, arista_col = 0.3, 0.38, 1.7
    elif tipo == "lino":
        rug, espec, sheen = 0.9, 0.12, 0.1
        col = con_color2(base, N.rango(N.ruido(p, 22, 4, 0.65), 0.46, 0.7), (0.78, 0.02))
        h1 = N.ruido(N.vec(p, (1, 1, 7)), 62, 1.5)
        h2 = N.ruido(N.vec(p, (6, 6, 1)), 70, 1.5)
        trama = N.math("ADD", h1, h2)
        col = N.por(col, N.rango(trama, 0.75, 1.25, 0.76, 1.18))
        col = N.por(col, N.rango(N.ruido(p, 300, 1), 0.35, 0.65, 0.88, 1.1))
        normal = N.relieve(trama, 0.0012 * R, None, 0.8)
        normal = N.relieve(N.ruido(p, 40, 2), 0.004 * R, normal, 0.45)
    elif tipo == "cuero":
        rug, espec = 0.5, 0.35
        col = con_color2(base, N.rango(N.ruido(p, 26, 4, 0.65), 0.42, 0.66), (0.62, 0.0))
        gast = N.rango(N.ruido(N.vec(p, mas=(3, 9, 2)), 34, 5, 0.72), 0.55, 0.72)
        claro = N.mezcla(N.por(col, 2.0), (0.32, 0.19, 0.08, 1), 0.3)
        col = N.mezcla(col, claro, N.math("MULTIPLY", gast, 0.7))
        col = N.por(col, N.rango(N.ruido(p, 170, 3, 0.7), 0.3, 0.7, 0.78, 1.2))
        # arrugas sueltas (líneas cortas, no celdas)
        grietas = N.ruido(N.vec(p, (1, 1, 2.2)), 60, 2, 0.5, 0.9)
        grietas = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", grietas, 0.5)), 0.0, 0.03, 1.0, 0.0)
        grietas = N.math("MULTIPLY", grietas, N.rango(N.ruido(p, 45), 0.48, 0.62))
        col = N.por(col, N.math("SUBTRACT", 1.0, N.math("MULTIPLY", grietas, 0.35)))
        normal = N.relieve(N.ruido(p, 55, 3), 0.0035 * R, None, 0.5)
        normal = N.relieve(N.math("SUBTRACT", N.ruido(p, 260, 2), grietas), 0.0009 * R, normal, 0.8)
        rug_tex = N.rango(N.ruido(p, 40, 3), 0.35, 0.65, 0.38, 0.68)
        arista_k, arista_col = 0.85, 2.6
    elif tipo == "metal":
        rug, espec = 0.42, 0.5
        col = con_color2(base, N.rango(N.ruido(p, 40, 4, 0.7), 0.44, 0.66), (0.6, 0.0))
        oxido = N.rango(N.ruido(N.vec(p, mas=(5, 1, 8)), 32, 5, 0.7), 0.54, 0.68)
        col = N.mezcla(col, _lin4("#54331d"), N.math("MULTIPLY", oxido, 0.85))
        ray = N.ruido(N.vec(p, (1, 6, 1)), 90, 1, 0.4, 1.5)
        ray = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", ray, 0.5)), 0.0, 0.015, 1.0, 0.0)
        ray = N.math("MULTIPLY", ray, N.rango(N.ruido(p, 55), 0.48, 0.6))
        col = N.mezcla(col, N.por(col, 3.2), N.math("MULTIPLY", ray, 0.8))
        col = N.por(col, N.rango(N.ruido(p, 260, 2), 0.3, 0.7, 0.8, 1.2))
        N.pon(bsdf.inputs["Metallic"], N.rango(oxido, 0, 1, 0.75, 0.1))
        rug_tex = N.rango(N.ruido(p, 70, 3), 0.35, 0.65, 0.3, 0.6)
        normal = N.relieve(N.ruido(p, 130, 3), 0.0012 * R, None, 0.6)
        normal = N.relieve(N.math("SUBTRACT", 0.0, ray), 0.0005 * R, normal, 0.6)
        arista_k, arista_col = 0.9, 3.5
    elif tipo == "madera":
        rug, espec = 0.6, 0.25
        ancha = N.ruido(N.vec(p, (1, 1, 0.06)), 60, 1, 0.4)
        col = con_color2(base, N.rango(ancha, 0.42, 0.6), (0.72, 0.0))
        fina = N.ruido(N.vec(p, (1, 1, 0.035), (3, 1, 2)), 260, 1, 0.4)
        lineas = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", fina, 0.5)), 0.0, 0.07, 1.0, 0.0)
        col = N.por(col, N.math("SUBTRACT", 1.0, N.math("MULTIPLY", lineas, 0.45)))
        col = N.por(col, N.rango(N.ruido(p, 30, 4), 0.3, 0.7, 0.86, 1.14))
        normal = N.relieve(N.math("SUBTRACT", ancha, lineas), 0.0012 * R, None, 0.6)
        arista_k, arista_col = 0.6, 2.0
    elif tipo in ("hilo", "pelo"):
        at = N.nodo("ShaderNodeAttribute", attribute_name="tubo").outputs["Vector"]
        sep = N.nodo("ShaderNodeSeparateXYZ")
        N.pon(sep.inputs[0], at)
        cx, sy, s = sep.outputs
        if tipo == "hilo":
            rug, espec, sheen = 0.62, 0.3, 0.15
            th = N.math("ARCTAN2", sy, cx)
            # cordón torcido: dos cabos en hélice
            fase = N.math("ADD", th, N.math("MULTIPLY", s, 8.0))
            cabo = N.math("ABSOLUTE", N.math("SINE", N.math("MULTIPLY", fase, 0.5)))
            col = con_color2(base, N.rango(N.ruido(p, 90, 2), 0.45, 0.65), (0.75, 0.0))
            col = N.por(col, N.rango(cabo, 0.0, 0.75, 0.42, 1.2))
            col = N.por(col, N.rango(N.ruido(p, 600, 1), 0.35, 0.65, 0.85, 1.18))
            normal = N.relieve(N.math("POWER", cabo, 0.5), 0.0012 * R, None, 1.0)
            ao_min, arista_k = 0.55, 0.0
        else:
            rug, espec = 0.38, 0.3
            comb = N.nodo("ShaderNodeCombineXYZ")
            N.pon(comb.inputs[0], N.math("MULTIPLY", cx, 3.0))
            N.pon(comb.inputs[1], N.math("MULTIPLY", sy, 3.0))
            N.pon(comb.inputs[2], N.math("MULTIPLY", s, 0.12))
            vetas = N.ruido(N.vec(comb.outputs[0], (escala,) * 3), 3.0, 2.0, 0.65)
            finas = N.ruido(N.vec(comb.outputs[0], (escala,) * 3, (4, 4, 4)), 8.0, 1.0)
            col = con_color2(base, N.rango(finas, 0.5, 0.7), (0.6, 0.0))
            brillo = N.rango(vetas, 0.53, 0.7)
            azul = N.mezcla(N.por(col, 4.0), (0.09, 0.11, 0.16, 1), 0.5)
            col = N.mezcla(col, azul, N.math("MULTIPLY", brillo, 0.8))
            normal = N.relieve(N.math("ADD", vetas, finas), 0.0025 * R, None, 0.7)
            ao_min, arista_k = 0.35, 0.0
    else:  # liso
        rug, espec = 0.55, 0.3
        col = con_color2(base, N.rango(N.ruido(p, 24, 3), 0.45, 0.68), (0.86, 0.0))
        col = N.por(col, N.rango(N.ruido(p, 140, 2), 0.3, 0.7, 0.93, 1.07))
        normal = N.relieve(N.ruido(p, 90, 2), 0.0008 * R, None, 0.5)
        arista_k, ao_min = 0.2, 0.5

    # huecos oscuros (AO con tinte cálido) y aristas aclaradas (Bevel)
    ao = N.nodo("ShaderNodeAmbientOcclusion", samples=6)
    N.pon(ao.inputs["Distance"], aoi_dist)
    f_ao = N.rango(ao.outputs["AO"], 0.15, 0.95, 0.0, 1.0, False)
    sombra = N.mezcla(col, (ao_min * 0.85, ao_min * 0.62, ao_min * 0.55, 1), 1.0, "MULTIPLY")
    col = N.mezcla(sombra, col, f_ao)
    if arista_k > 0:
        bev = N.nodo("ShaderNodeBevel", samples=4)
        N.pon(bev.inputs["Radius"], 0.0035 / escala)
        dot = N.nodo("ShaderNodeVectorMath", operation="DOT_PRODUCT")
        N.pon(dot.inputs[0], bev.outputs[0])
        N.pon(dot.inputs[1], geo.outputs["Normal"])
        borde = N.rango(N.math("SUBTRACT", 1.0, dot.outputs["Value"]), 0.008, 0.09, 0.0, arista_k)
        borde = N.math("MULTIPLY", borde, N.rango(f_ao, 0.5, 0.95))
        borde = N.math("MULTIPLY", borde, N.rango(N.ruido(p, 110, 3, 0.7), 0.36, 0.62, 0.25, 1.0))
        col = N.mezcla(col, N.mezcla(N.por(col, arista_col), (0.35, 0.24, 0.13, 1), 0.12), borde)

    N.pon(bsdf.inputs["Base Color"], col)
    if rugosidad is not None:
        N.pon(bsdf.inputs["Roughness"], rugosidad)
    else:
        N.pon(bsdf.inputs["Roughness"], rug_tex if rug_tex is not None else rug)
    N.pon(bsdf.inputs["Specular IOR Level"], espec)
    if sheen:
        N.pon(bsdf.inputs["Sheen Weight"], sheen)
        N.pon(bsdf.inputs["Sheen Roughness"], 0.5)
        N.pon(bsdf.inputs["Sheen Tint"], _lin4(tono(1.8, 0.05)))
    if tipo == "piel":
        N.pon(bsdf.inputs["Subsurface Weight"], 0.15)
        N.pon(bsdf.inputs["Subsurface Scale"], 0.008)
        N.pon(bsdf.inputs["Subsurface Radius"], (1.0, 0.6, 0.35))
    if normal is not None:
        N.pon(bsdf.inputs["Normal"], normal)
    if emision:
        N.pon(bsdf.inputs["Emission Color"], col)
        N.pon(bsdf.inputs["Emission Strength"], float(emision))
    m.diffuse_color = _lin4(color)
    return m


def poner(objeto, mat):
    objeto.data.materials.clear()
    objeto.data.materials.append(mat)
    return objeto


# ------------------------------------------------------------------ cámaras y comparación
FONDO = "#fdf1e0"
MUESTRAS = 32


def _preparar(muestras=None):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    pref = bpy.context.preferences.addons["cycles"].preferences
    try:
        pref.compute_device_type = "OPTIX"
        pref.get_devices()
        for d in pref.devices:
            d.use = d.type == "OPTIX"
        sc.cycles.device = "GPU"
    except Exception as e:
        print("AVISO sin OPTIX:", e)
    c = sc.cycles
    c.samples = int(muestras or MUESTRAS)
    c.use_adaptive_sampling = True
    c.adaptive_threshold = 0.02
    c.use_denoising = True
    try:
        c.denoiser = "OPTIX"
    except Exception:
        c.denoiser = "OPENIMAGEDENOISE"
    c.max_bounces = 5
    c.diffuse_bounces = 2
    c.glossy_bounces = 2
    c.transparent_max_bounces = 4
    sc.render.film_transparent = True
    sc.render.use_persistent_data = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.view_settings.exposure = 0.0
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    w = sc.world or bpy.data.worlds.new("mundo")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = _lin4("#efe8dc")
    bg.inputs["Strength"].default_value = 0.48


def _luces(azimut):
    """Soles que giran con la cámara: principal cálida arriba-izquierda, relleno y contra."""
    defs = (("_sol_principal", -38, 42, 2.6, (1.0, 0.95, 0.87), 25),
            ("_sol_relleno", 55, 12, 0.7, (0.86, 0.9, 1.0), 60),
            ("_sol_contra", 155, 35, 1.7, (1.0, 0.93, 0.83), 20))
    for n, az, el, fuerza, color, ang in defs:
        ob = bpy.data.objects.get(n)
        if ob is None:
            li = bpy.data.lights.new(n, "SUN")
            ob = bpy.data.objects.new(n, li)
        if ob.name not in bpy.context.scene.collection.objects:
            bpy.context.scene.collection.objects.link(ob)
        ob.data.energy, ob.data.color, ob.data.angle = fuerza, color, math.radians(ang)
        ob.rotation_euler = (math.radians(90 - el), 0, math.radians(azimut + az))


def _render(cam_pos, azimut, elevacion, w, h, ortho=None, lente=None, muestras=None):
    _preparar(muestras)
    _luces(azimut)
    sc = bpy.context.scene
    cam = bpy.data.objects.get("_camara")
    if cam is None:
        cam = bpy.data.objects.new("_camara", bpy.data.cameras.new("_camara"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    cd = cam.data
    cd.sensor_fit = "HORIZONTAL"
    cd.sensor_width = 36
    cd.clip_start, cd.clip_end = 0.01, 100
    if ortho:
        cd.type, cd.ortho_scale = "ORTHO", ortho
    else:
        cd.type, cd.lens = "PERSP", lente
    cam.location = tuple(float(x) for x in cam_pos)
    cam.rotation_euler = (math.radians(90 - elevacion), 0, math.radians(azimut))
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = int(w), int(h), 100
    os.makedirs(CAPTURAS, exist_ok=True)
    tmp = os.path.join(CAPTURAS, "_render_%d.png" % os.getpid())
    sc.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    a = cargar(tmp).copy()
    os.remove(tmp)
    return a


def _sobre_crema(a):
    al = a[:, :, 3:4]
    return (a[:, :, :3] * al + hex_rgb(FONDO) * (1 - al)).astype(np.float32)


def _ruta(salida):
    r = salida if os.path.isabs(salida) else os.path.join(CAPTURAS, salida)
    if not r.lower().endswith(".png"):
        r += ".png"
    os.makedirs(os.path.dirname(r), exist_ok=True)
    return r


def vista_de(recorte):
    if recorte == "espalda" or recorte == "nuca" or recorte.endswith("_espalda"):
        return "espalda"
    if recorte == "lado" or recorte.endswith("_lado"):
        return "lado"
    return "frente"


def _rgba_orto(vista, caja_px, escala, muestras=None):
    x0, y0, x1, y1 = caja_px
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    if vista == "frente":
        X, Z = frente(cx, cy)
        pos, az = (X, -5, Z), 0
    elif vista == "lado":
        Y, Z = lado(cx, cy)
        pos, az = (5, Y, Z), 90
    else:
        X, Z = espalda(cx, cy)
        pos, az = (X, 5, Z), 180
    w, h = round((x1 - x0) * escala), round((y1 - y0) * escala)
    # ortho_scale es el ancho visible (sensor horizontal)
    return _render(pos, az, 0, w, h, ortho=(x1 - x0) * K, muestras=muestras)


def render_orto(vista, recorte=None, escala=3, salida=None, muestras=None):
    """Render en el mismo encuadre que el recorte de la lámina (clave de VISTAS o caja px).
    Devuelve RGB sobre crema (h,w,3)."""
    if recorte is None:
        recorte = vista
    caja_px = VISTAS[recorte] if isinstance(recorte, str) else recorte
    img = _sobre_crema(_rgba_orto(vista, caja_px, escala, muestras))
    if salida:
        guardar(_ruta(salida), img)
    return img


def render_libre(objetivo, azimut=0, elevacion=10, ancho=1.1, w=800, h=1000, salida=None, perspectiva=False,
                 escala=1.0, muestras=None):
    """Vista libre hacia `objetivo`; ancho = ancho visible en unidades. azimut 0 = de frente, 90 = desde +X."""
    a, e = math.radians(azimut), math.radians(elevacion)
    d = np.array((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    w, h = round(w * escala), round(h * escala)
    if perspectiva:
        rgba = _render(np.array(objetivo) + d * (ancho * 85 / 36), azimut, elevacion, w, h, lente=85, muestras=muestras)
    else:
        rgba = _render(np.array(objetivo) + d * 5, azimut, elevacion, w, h, ortho=ancho, muestras=muestras)
    img = _sobre_crema(rgba)
    if salida:
        guardar(_ruta(salida), img)
    return img


def silueta_lamina(caja_px):
    """Máscara (1x) del dibujo dentro de la caja: lo que difiere del crema, sin las líneas grises horizontales."""
    L = lamina()
    x0, y0, x1, y1 = caja_px
    fondo = np.median(L[20:200, 20:80].reshape(-1, 3), axis=0)
    margen = 4
    ya, yb = max(y0 - margen, 0), min(y1 + margen, L.shape[0])
    m = np.abs(L[ya:yb, x0:x1] - fondo).max(axis=2) > 0.085
    # líneas: filas que difieren del fondo en el margen izquierdo de la lámina
    linea = np.abs(L[:, 20:80] - fondo).max(axis=2).mean(axis=1) > 0.04
    linea = linea | np.roll(linea, 1) | np.roll(linea, -1)
    for y in range(ya, yb):
        if linea[y]:
            a = y
            while a > ya and linea[a]:
                a -= 1
            b = y
            while b < yb - 1 and linea[b]:
                b += 1
            m[y - ya] = m[a - ya] & m[b - ya]

    def morf(m, op):
        r = m.copy()
        r[1:] = op(r[1:], m[:-1])
        r[:-1] = op(r[:-1], m[1:])
        r[:, 1:] = op(r[:, 1:], m[:, :-1])
        r[:, :-1] = op(r[:, :-1], m[:, 1:])
        return r

    m = morf(morf(m, np.logical_or), np.logical_and)
    m[:max(69 - ya, 0), max(424 - x0, 0):] = False  # el título de la lámina no es el personaje
    return m[y0 - ya:y0 - ya + (y1 - y0)]


def comparar(recorte, salida=None, escala=3, muestras=None):
    """PNG [lámina | modelo | contorno de la lámina en rojo sobre el modelo]. Devuelve el IoU de siluetas."""
    caja_px = VISTAS[recorte] if isinstance(recorte, str) else recorte
    vista = vista_de(recorte) if isinstance(recorte, str) else "frente"
    x0, y0, x1, y1 = caja_px
    w, h = round((x1 - x0) * escala), round((y1 - y0) * escala)
    ref = escalar(lamina()[y0:y1, x0:x1], w, h)
    rgba = _rgba_orto(vista, caja_px, escala, muestras)
    mod = _sobre_crema(rgba)
    ml = escalar(silueta_lamina(caja_px).astype(np.float32)[:, :, None], w, h)[:, :, 0] > 0.5
    mm = rgba[:, :, 3] > 0.5
    iou = float((ml & mm).sum()) / max(float((ml | mm).sum()), 1.0)
    dentro = ml.copy()
    for d in (1, 2):
        dentro &= np.roll(ml, d, 0) & np.roll(ml, -d, 0) & np.roll(ml, d, 1) & np.roll(ml, -d, 1)
    sup = mod.copy()
    sup[ml & ~dentro] = (1.0, 0.05, 0.05)
    sep = np.full((h, 8, 3), 0.25, np.float32)
    ruta = _ruta(salida or "cmp_%s" % (recorte if isinstance(recorte, str) else "caja"))
    guardar(ruta, np.concatenate([ref, sep, mod, sep, sup], axis=1).astype(np.float32))
    print("IOU %s %.3f -> %s" % (recorte, iou, ruta), flush=True)
    return iou


def hoja(salida, objetivo, ancho, vistas=((0, 5), (40, 10), (90, 5), (180, 5)), w=600, h=750, perspectiva=False,
         escala=1.0, muestras=None):
    """Varias vistas (azimut, elevación) en una fila."""
    imgs = []
    for az, el in vistas:
        img = render_libre(objetivo, az, el, ancho, w, h, perspectiva=perspectiva, escala=escala, muestras=muestras)
        imgs.append(img)
        imgs.append(np.full((img.shape[0], 6, 3), 0.25, np.float32))
    ruta = _ruta(salida)
    guardar(ruta, np.concatenate(imgs[:-1], axis=1))
    print("HOJA ->", ruta, flush=True)
    return ruta


# ------------------------------------------------------------------ escenas
def nueva():
    """Escena vacía lista para esculpir y renderizar."""
    global _COL_ACTUAL
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _COL_ACTUAL = None
    _BVH.clear()
    _preparar()


def guardar_parte(nombre):
    """Guarda PARTES/<nombre>.blend con la colección <nombre> (si no existe, mete ahí todos los objetos)."""
    col = bpy.data.collections.get(nombre)
    if col is None:
        col = coleccion(nombre)
        for o in list(bpy.context.scene.collection.objects):
            if not o.name.startswith("_"):
                col.objects.link(o)
                bpy.context.scene.collection.objects.unlink(o)
    os.makedirs(PARTES, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0  # sin copias .blend1
    ruta = os.path.join(PARTES, nombre + ".blend")
    bpy.ops.wm.save_as_mainfile(filepath=ruta, copy=True, compress=True)
    print("PARTE ->", ruta, "(%d objetos)" % len(col.all_objects), flush=True)
    return ruta


def cargar_partes(lista):
    """Añade las colecciones de PARTES/<n>.blend a la escena. Devuelve las que ha cargado."""
    hechas = []
    for n in lista:
        ruta = os.path.join(PARTES, n + ".blend")
        if not os.path.exists(ruta):
            print("AVISO falta la parte", ruta)
            continue
        with bpy.data.libraries.load(ruta, link=False) as (de, a):
            a.collections = [c for c in de.collections if c == n] or list(de.collections)
        for c in a.collections:
            bpy.context.scene.collection.children.link(c)
            hechas.append(c)
    return hechas
