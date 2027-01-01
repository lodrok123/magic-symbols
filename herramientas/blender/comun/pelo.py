# -*- coding: utf-8 -*-
"""Pelo, mechones y plumas. NO se importa solo: `import taller as T` ya trae todo lo de aquí (T.sembrar_plumas, ...).
Grupos: mechones (mechon_curva, crear_mechon, mechones, fundir, sembrar_curva, sembrar_superficie, muestrear_superficie,
circulo) · plumas y mechón blando (pluma_curva, crear_pluma, sembrar_plumas, sembrar_plumas_curva, a_mano, BLANDO) ·
color por mechón (pintar_mechones, por_mechon, raices) · pelo corto (relieve_pelo, peinar, subdividir) · mechon, pelusa.
El color por defecto es "base" (ponlo en la ficha o pásalo)."""
import math
import sys
import time

sys.dont_write_bytecode = True
if "taller" not in sys.modules:
    raise ImportError("Importa «taller», no «pelo»: import taller as T")

import bpy
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import taller as _T
from taller import (_BVH, _arbol, _barrido, _marcos, _objeto, _verts, _volumen, atributo, caja, catmull, celdas, coleccion, hex_rgb, lineal, malla_sdf, pintar, plano, poner, rayo, reflejar, suave, superficie, surcos)

__all__ = ["mechon_curva", "crear_mechon", "mechones", "fundir", "union_s_v", "mechones_sdf", "limites", "reflejar_mechones", "circulo", "sembrar_curva", "muestrear_superficie", "sembrar_superficie", "pluma_curva", "crear_pluma", "sembrar_plumas", "sembrar_plumas_curva", "a_mano", "indice_mechon", "por_mechon", "raices", "puntas_de", "tono_pluma", "pintar_mechones", "peinar", "subdividir", "relieve_pelo", "tono_mechon", "mechon", "pelusa", "BLANDO"]


# ------------------------------------------------------------------ mechones
# Un mechón es un dict: P (n,3) eje; U (n,3) normal de la cara plana; L (n,3) lateral; a (n,) semiancho;
# b (n,) semigrosor; surco (0-1); id (0-1, para variar el tono).
_NS = 11  # muestras a lo largo del eje


def _unit(v):
    v = np.asarray(v, np.float64)
    n = np.linalg.norm(v)
    return v / n if n > 1e-12 else np.array((0.0, 0.0, 1.0))


def _perfil(t):
    """(ancho, grosor) relativos a lo largo del mechón: raíz algo estrecha, panza a un tercio, punta roma-aguda."""
    subida = 0.60 + 0.40 * np.sin(np.clip(t / 0.35, 0, 1) * math.pi / 2)
    cola = np.clip(1.0 - np.clip((t - 0.30) / 0.70, 0, 1) ** 1.7, 0, 1)
    return np.maximum(subida * cola ** 0.85, 0.07), np.maximum(subida * cola ** 0.55, 0.12)


def mechon_curva(puntos, ancho, grosor, arriba=(0, 0, 1), surco=0.55, id_=0.5):
    """Mechón a lo largo de una curva dada (raíz -> punta). ancho y grosor totales en la panza.
    `arriba` = hacia dónde mira la cara con el surco."""
    P, _ = catmull(puntos, 10)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    t = np.linspace(0, 1, _NS)
    P = np.stack([np.interp(t * s[-1], s, P[:, c]) for c in range(3)], axis=1)
    T_ = np.gradient(P, axis=0)
    T_ /= np.maximum(np.linalg.norm(T_, axis=1), 1e-12)[:, None]
    n = _unit(arriba)
    U = n[None, :] - T_ * (T_ @ n)[:, None]
    U /= np.maximum(np.linalg.norm(U, axis=1), 1e-9)[:, None]
    L = np.cross(T_, U)
    fa, fb = _perfil(t)
    return {"P": P.astype(np.float32), "U": U.astype(np.float32), "L": L.astype(np.float32),
            "a": (fa * ancho * 0.5).astype(np.float32), "b": (fb * grosor * 0.5).astype(np.float32),
            "surco": float(surco), "id": float(id_)}


def crear_mechon(raiz, direccion, normal, largo, ancho, grosor, inclinacion=12.0, curva=0.0, lateral=0.0,
                 surco=0.55, hundir=0.35, id_=0.5):
    """Mechón que nace en `raiz` sobre una superficie de normal `normal` y crece hacia `direccion`.
    inclinacion: grados que se despega de la superficie. curva: >0 la punta se levanta, <0 se pega (fracción del
    largo). lateral: la punta se va hacia un lado (fracción). hundir: la raíz entra hundir*grosor bajo la piel."""
    n = _unit(normal)
    d = np.asarray(direccion, np.float64)
    d = d - n * float(d @ n)
    d = _unit(d) if np.linalg.norm(d) > 1e-6 else _unit(np.cross(n, (1, 0, 0)))
    s = np.cross(n, d)
    a = math.radians(inclinacion)
    d0 = d * math.cos(a) + n * math.sin(a)
    t = np.array((0.0, 0.25, 0.5, 0.75, 1.0))
    P = (np.asarray(raiz, np.float64) - n * grosor * hundir + d0[None, :] * (largo * t)[:, None]
         + n[None, :] * (curva * largo * t ** 2)[:, None] + s[None, :] * (lateral * largo * t ** 2)[:, None])
    return mechon_curva(P, ancho, grosor, n, surco, id_)


# sección del mechón: (u a lo ancho, alto relativo) recorriendo la cara de arriba de +1 a -1 y la de abajo de vuelta.
# Más puntos en el centro para que el surco quede marcado.
_U_ARRIBA = (0.93, 0.78, 0.55, 0.32, 0.15, 0.0, -0.15, -0.32, -0.55, -0.78, -0.93)
_U_ABAJO = (-1.0, -0.6, 0.0, 0.6, 1.0)


def mechones(nombre, lista, color="base", coleccion=None):
    """Convierte la lista en UNA malla directa (rápida y nítida; cada mechón es cerrado). ~350 triángulos por mechón.
    Atributo 'mechon' = (t a lo largo, u de -1 a 1 a lo ancho, id); pintar() lo usa para oscurecer surco y raíz
    y aclarar la punta."""
    if not lista:
        return None
    if any("hebras" in m for m in lista):   # plumas (o mezcla): malla de hebras con estrías
        return _malla_plumas(nombre, lista, color, coleccion)
    u = np.array(_U_ARRIBA + _U_ABAJO, np.float64)
    arriba = np.arange(len(u)) < len(_U_ARRIBA)
    lados = len(u)
    n, N = len(lista), _NS
    P = np.stack([m["P"] for m in lista])
    U = np.stack([m["U"] for m in lista])
    L = np.stack([m["L"] for m in lista])
    A = np.stack([m["a"] for m in lista])
    B = np.stack([m["b"] for m in lista])
    sur = np.array([m["surco"] for m in lista], np.float32)[:, None]
    # surco central hondo entre dos lomos; cara de abajo casi plana
    domo = np.sqrt(np.clip(1.0 - u ** 2, 0, 1))
    alt = np.where(arriba, (domo * 1.15)[None, :] * (1.0 - sur * 1.35 * np.exp(-(u / 0.22) ** 2)[None, :]),
                   -0.55 * domo[None, :])
    V = (P[:, :, None, :] + L[:, :, None, :] * (u[None, None, :] * A[:, :, None])[..., None]
         + U[:, :, None, :] * (alt[:, None, :] * B[:, :, None])[..., None])  # (n,N,lados,3)
    V = V.reshape(n, N * lados, 3)
    d0 = P[:, 0] - P[:, 1]
    d0 /= np.maximum(np.linalg.norm(d0, axis=1), 1e-12)[:, None]
    d1 = P[:, -1] - P[:, -2]
    d1 /= np.maximum(np.linalg.norm(d1, axis=1), 1e-12)[:, None]
    c0 = P[:, 0] + d0 * B[:, :1]
    c1 = P[:, -1] + d1 * A[:, -1:] * 1.6
    V = np.concatenate([V, c0[:, None], c1[:, None]], axis=1)  # (n, M, 3)
    M = V.shape[1]
    i = np.arange(N - 1)[:, None] * lados
    j = np.arange(lados)[None, :]
    j2 = (j + 1) % lados
    quads = np.stack([i + j, i + j2, i + lados + j2, i + lados + j], axis=-1).reshape(-1, 4)
    jj = np.arange(lados)
    jj2 = (jj + 1) % lados
    fin = (N - 1) * lados
    tris = np.concatenate([np.stack([jj2, jj, np.full(lados, N * lados)], axis=1),
                           np.stack([fin + jj, fin + jj2, np.full(lados, N * lados + 1)], axis=1)])
    if _volumen(V[0], [quads, tris]) < 0:
        quads, tris = quads[:, ::-1], tris[:, ::-1]
    base = (np.arange(n) * M)[:, None, None]
    Q = (quads[None] + base).reshape(-1, 4)
    Tr = (tris[None] + base).reshape(-1, 3)
    ob = _objeto(nombre, V.reshape(-1, 3), [Q, Tr], coleccion)
    atr = np.zeros((n, M, 3), np.float32)
    atr[:, :N * lados, 0] = np.repeat(np.linspace(0, 1, N), lados)[None, :]
    atr[:, :N * lados, 1] = np.tile(u, N)[None, :]
    atr[:, N * lados + 1, 0] = 1.0
    atr[:, :, 2] = np.array([m["id"] for m in lista], np.float32)[:, None]
    at = ob.data.attributes.new("mechon", "FLOAT_VECTOR", "POINT")
    at.data.foreach_set("vector", atr.ravel())
    ai = ob.data.attributes.new("mechon_i", "INT", "POINT")
    ai.data.foreach_set("value", np.repeat(np.arange(n, dtype=np.int32), M))
    pintar(ob, color)
    return ob


def _sdf_uno(p, m):
    """(distancia, t del punto más próximo) de un mechón."""
    P, U, L, A, B = m["P"], m["U"], m["L"], m["a"], m["b"]
    n = len(P)
    d = np.full(len(p), 1e9, np.float32)
    tt = np.zeros(len(p), np.float32)
    for i in range(n - 1):
        a0, ba = P[i], P[i + 1] - P[i]
        l = float(np.sqrt(ba @ ba))
        if l < 1e-7:
            continue
        t = ba / l
        rel = p - a0
        s = rel @ t
        h = np.clip(s / l, 0, 1)
        q = rel - t[None, :] * (h * l)[:, None]
        lat = q @ L[i]
        up = q @ U[i]
        sobra = q @ t
        a = A[i] + (A[i + 1] - A[i]) * h
        b = B[i] + (B[i + 1] - B[i]) * h
        u = lat / a
        surco = m["surco"] * (np.exp(-(u / 0.30) ** 2) + 0.35 * np.exp(-((np.abs(u) - 0.62) / 0.13) ** 2))
        b = b * np.where(up > 0, 1.0 - np.minimum(surco, 0.85), 0.8)
        b = np.maximum(b, 1e-4)
        k0 = np.sqrt(u * u + (up / b) ** 2 + (sobra / a) ** 2)
        k1 = np.sqrt((lat / (a * a)) ** 2 + (up / (b * b)) ** 2 + (sobra / (a * a)) ** 2)
        di = np.where(k1 > 1e-6, k0 * (k0 - 1) / np.maximum(k1, 1e-6), -b)
        mejor = di < d
        d = np.where(mejor, di, d)
        tt = np.where(mejor, (i + h) / (n - 1), tt)
    return d, tt


def fundir(p, d_base, lista, k=0.05, suelta=2.0):
    """SDF: d_base + mechones, fundidos con radio k en la raíz y sin fundir en la punta (k·(1-t)^suelta).
    Úsalo dentro de la función de malla_sdf. Entre mechones la unión es viva (se ven las capas)."""
    d = np.array(d_base, np.float32)
    if not lista or len(p) == 0:
        return d
    # los puntos de malla_sdf llegan en bloques de 512 contiguos: se descarta por bloque, que es barato
    C = 512
    ini = np.arange(0, len(p), C)
    tam = np.diff(np.append(ini, len(p)))
    cmin = np.minimum.reduceat(p, ini, axis=0)
    cmax = np.maximum.reduceat(p, ini, axis=0)
    base = d.copy()
    margen = k + 0.06
    for m in lista:
        P = m["P"]
        r = float(max(m["a"].max(), m["b"].max()))
        lo, hi = P.min(axis=0) - r, P.max(axis=0) + r
        gap = np.maximum(np.maximum(lo - cmax, cmin - hi), 0)
        lejos = np.sqrt(np.einsum("ij,ij->i", gap, gap))
        cerca_b = lejos < margen
        # fuera de los bloques cercanos basta una cota inferior de la distancia
        np.minimum(d, np.repeat(np.where(cerca_b, 1e9, lejos).astype(np.float32), tam), out=d)
        if not cerca_b.any():
            continue
        ids = np.nonzero(np.repeat(cerca_b, tam))[0]
        q = p[ids]
        fuera = np.maximum(np.maximum(lo - q, q - hi), 0)
        caja_d = np.sqrt(np.einsum("ij,ij->i", fuera, fuera))
        dentro = caja_d < margen
        d[ids[~dentro]] = np.minimum(d[ids[~dentro]], caja_d[~dentro])
        ids = ids[dentro]
        if len(ids) == 0:
            continue
        dm, t = _sdf_uno(p[ids], m)
        kk = np.maximum(k * (1 - t) ** suelta, 1e-5)
        # fundido solo contra el cuerpo base; entre mechones, unión viva
        d[ids] = np.minimum(d[ids], union_s_v(base[ids], dm, kk))
    return d


def union_s_v(a, b, k):
    """Unión suave con radio por punto."""
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def mechones_sdf(p, lista):
    """Solo los mechones (sin cuerpo)."""
    return fundir(p, np.full(len(p), 1e9, np.float32), lista, k=1e-5)


def limites(lista, margen=0.05):
    """(minimo, maximo) de la caja que envuelve los mechones."""
    lo = np.min([m["P"].min(axis=0) - m["a"].max() for m in lista], axis=0)
    hi = np.max([m["P"].max(axis=0) + m["a"].max() for m in lista], axis=0)
    return lo - margen, hi + margen


def reflejar_mechones(lista):
    """Copia especular en X."""
    s = np.array((-1, 1, 1), np.float32)
    out = []
    for m in lista:
        r = dict(m, P=m["P"] * s, U=m["U"] * s, L=-m["L"] * s)
        if "hebras" in m:
            r["hebras"] = [dict(h, P=h["P"] * s, U=h["U"] * s, L=-h["L"] * s) for h in m["hebras"]]
        out.append(r)
    return out


def circulo(centro, eje, radio, desde=0.0, hasta=360.0, n=24, arriba=(0, 0, 1)):
    """Puntos de un arco alrededor de `eje` (0° = hacia `arriba`). radio: número o (radio_arriba, radio_lado)."""
    e = _unit(eje)
    u = np.asarray(arriba, np.float64)
    u = _unit(u - e * float(u @ e))
    s = np.cross(e, u)
    ru, rs = (radio, radio) if np.isscalar(radio) else radio
    a = np.radians(np.linspace(desde, hasta, n))
    return np.asarray(centro) + u[None, :] * (np.cos(a) * ru)[:, None] + s[None, :] * (np.sin(a) * rs)[:, None]


def _val(v, s):
    """Número, (inicio, fin) o función de s∈[0,1]."""
    if callable(v):
        return float(v(s))
    if isinstance(v, (tuple, list)):
        return float(v[0] + (v[1] - v[0]) * s)
    return float(v)


def sembrar_curva(camino, paso, direccion, normal, largo, ancho, grosor, inclinacion=12.0, curva=0.0,
                  azar=0.18, filas=1, sep_filas=None, surco=0.55, semilla=0, hundir=0.35):
    """Mechones repartidos a lo largo de `camino` (raíces). direccion/normal: vector o función (punto, s)->vector.
    largo/ancho/grosor/inclinacion: número, (inicio, fin) o función de s. filas: capas paralelas desplazadas
    `sep_filas` hacia la dirección de crecimiento (por defecto medio largo), al tresbolillo (capas solapadas).
    azar: variación relativa de tamaño, posición y ángulo. Devuelve lista para mechones() o fundir()."""
    rnd = np.random.RandomState(semilla)
    P, _ = catmull(camino, 12)
    arco = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    total = max(arco[-1], 1e-9)
    out = []
    for f in range(filas):
        x = paso * (0.5 if f % 2 == 0 else 1.0)
        while x < total:
            s = x / total
            q = np.array([np.interp(x, arco, P[:, c]) for c in range(3)])
            d = np.asarray(direccion(q, s) if callable(direccion) else direccion, np.float64)
            n = np.asarray(normal(q, s) if callable(normal) else normal, np.float64)
            d, n = _unit(d), _unit(n)
            lg = _val(largo, s)
            sf = (lg * 0.5 if sep_filas is None else sep_filas) * f
            esc = 1 + rnd.uniform(-azar, azar)
            q = q + d * sf + rnd.uniform(-1, 1, 3) * azar * paso * 0.5
            d2 = d + rnd.uniform(-1, 1, 3) * azar * 0.8
            out.append(crear_mechon(q, d2, n, lg * esc, _val(ancho, s) * (1 + rnd.uniform(-azar, azar)),
                                    _val(grosor, s), _val(inclinacion, s) + rnd.uniform(-1, 1) * azar * 30,
                                    curva, rnd.uniform(-azar, azar) * 0.4, surco, hundir, rnd.rand()))
            x += paso * (1 + rnd.uniform(-azar, azar) * 0.6)
    return out


def muestrear_superficie(objeto, separacion, donde=None, semilla=0):
    """Puntos repartidos (disco de Poisson) sobre la malla. donde(co, no)->bool o peso 0-1. Devuelve (P, N)."""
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
    n = int(min(area.sum() / (separacion * separacion) * 8 + 16, 400000))
    k = rnd.choice(len(tri), n, p=area / area.sum())
    r1, r2 = np.sqrt(rnd.rand(n))[:, None], rnd.rand(n)[:, None]
    P = a[k] * (1 - r1) + b[k] * r1 * (1 - r2) + c[k] * r1 * r2
    N = cr[k] / np.maximum(np.linalg.norm(cr[k], axis=1), 1e-12)[:, None]
    if donde is not None:
        w = np.asarray(donde(P.astype(np.float32), N.astype(np.float32)), np.float32)
        ok = rnd.rand(n) < w
        P, N = P[ok], N[ok]
    rejilla, elegidos = {}, []
    for i in range(len(P)):
        key = tuple(np.floor(P[i] / separacion).astype(int))
        libre = True
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    for j in rejilla.get((key[0] + dx, key[1] + dy, key[2] + dz), ()):
                        if ((P[i] - P[j]) ** 2).sum() < separacion * separacion:
                            libre = False
                            break
                    if not libre:
                        break
                if not libre:
                    break
            if not libre:
                break
        if libre:
            rejilla.setdefault(key, []).append(i)
            elegidos.append(i)
    return P[elegidos], N[elegidos]


def sembrar_superficie(objeto, separacion, flujo, largo, ancho, grosor, donde=None, inclinacion=10.0,
                       curva=-0.05, azar=0.18, surco=0.55, semilla=0, hundir=0.3):
    """Capa de mechones sobre `objeto`. flujo: vector o función(puntos (N,3))->(N,3) = hacia dónde van las puntas.
    largo/ancho/grosor: número o función(puntos)->(N,). donde(co, no)->bool/peso: zona.
    Para que solapen como tejas: separacion ≈ 0,5-0,7 × largo."""
    P, N = muestrear_superficie(objeto, separacion, donde, semilla)
    if len(P) == 0:
        return []
    rnd = np.random.RandomState(semilla + 1)
    Pf = P.astype(np.float32)
    D = np.asarray(flujo(Pf), np.float64) if callable(flujo) else np.tile(np.asarray(flujo, np.float64), (len(P), 1))

    def vals(v):
        return np.asarray(v(Pf), np.float64) if callable(v) else np.full(len(P), float(v))

    lg, an, gr = vals(largo), vals(ancho), vals(grosor)
    out = []
    for i in range(len(P)):
        esc = 1 + rnd.uniform(-azar, azar)
        d = _unit(D[i]) + rnd.uniform(-1, 1, 3) * azar * 0.7
        out.append(crear_mechon(P[i], d, N[i], lg[i] * esc, an[i] * (1 + rnd.uniform(-azar, azar)), gr[i],
                                inclinacion + rnd.uniform(-1, 1) * azar * 25, curva,
                                rnd.uniform(-azar, azar) * 0.35, surco, hundir, rnd.rand()))
    return out


# ------------------------------------------------------------------ plumas (el pelo de la lámina)
# Una «pluma» es un mechón largo y esbelto hecho de 1-3 hebras que nacen juntas y se separan hacia la punta (punta
# partida). Cada hebra es una hoja cerrada con panza a un tercio, punta fina y varias estrías de pelo en la cara de
# fuera. Es un dict como el de los mechones (P, U, L, a, b, id: la envolvente, para fundir/limites/reflejar) más
# 'hebras'. mechones() las reconoce solas. El muestreo a lo largo se adapta al largo y a la curva: no tocar _NS.
# T.DETALLE (en taller) multiplica la densidad de malla de las plumas.


def _perfil_pluma(t, panza=0.36, raiz=0.5, afilado=1.9):
    """Ancho relativo: raíz estrecha, máximo en `panza`, caída hasta punta fina (afilado<1.3 punta muy larga,
    >2 punta roma)."""
    t = np.asarray(t, np.float64)
    sube = raiz + (1.0 - raiz) * np.sin(np.clip(t / max(panza, 1e-3), 0, 1) * math.pi / 2)
    cae = 1.0 - np.clip((t - panza) / max(1.0 - panza, 1e-6), 0, 1) ** afilado
    return sube * cae


def _girar(v, eje, ang):
    """Rodrigues por filas: v (n,3) alrededor de eje (n,3) unitario, ang (n,) en radianes."""
    c, s = np.cos(ang)[:, None], np.sin(ang)[:, None]
    return v * c + np.cross(eje, v) * s + eje * np.einsum("ij,ij->i", eje, v)[:, None] * (1 - c)


def _rg(v, rnd):
    """Número = valor fijo; (a, b) = al azar entre a y b."""
    if isinstance(v, (tuple, list)):
        return float(rnd.uniform(v[0], v[1]))
    return float(v)


def _filas_unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=1), 1e-12)[:, None]


def _pluma(Pc, Uref, ancho, grosor=None, torsion=0.0, puntas=2, abrir=0.35, estrias=0.35, afilado=1.9, panza=0.36,
           id_=None, rnd=None, azar=0.15, pelo_fino=0, fondo_estria=0.08, canto=1.0, flecos=0, raiz_ancha=0.38):
    """Pluma sobre el eje Pc (m,3) ya denso, con normal de referencia Uref (3,) o (m,3).
    pelo_fino>0: mechón blando (un solo cuerpo gordo de canto redondo con pelo fino somero y pelillos)."""
    Pc = np.asarray(Pc, np.float64)
    if rnd is None:
        rnd = np.random.RandomState(int(abs(float(Pc[0] @ np.array((12.9898, 78.233, 37.719)))) * 1e4) % 2147483647)
    blando = int(pelo_fino) > 0
    if grosor is None:
        grosor = ancho * (0.55 if blando else 0.42)
    seg = np.diff(Pc, axis=0)
    ls = np.linalg.norm(seg, axis=1)
    s = np.concatenate([[0], np.cumsum(ls)])
    largo = max(float(s[-1]), 1e-9)
    ts = seg / np.maximum(ls, 1e-12)[:, None]
    giro = float(np.degrees(np.arccos(np.clip(np.einsum("ij,ij->i", ts[:-1], ts[1:]), -1, 1))).sum()) if len(ts) > 1 else 0.0
    if blando:
        N = int(np.clip(round((9 + 2.0 * largo / max(ancho, 1e-6) + giro / 9.0) * _T.DETALLE), 10, 48))
    else:
        N = int(np.clip(round((7 + 1.6 * largo / max(ancho, 1e-6) + giro / 14.0) * _T.DETALLE), 8, 44))
    tf = np.linspace(0, 1, 2 * N + 1)
    Pf = np.stack([np.interp(tf * largo, s, Pc[:, c]) for c in range(3)], axis=1)
    Tf = _filas_unit(np.gradient(Pf, axis=0))
    Ur = np.asarray(Uref, np.float64)
    if Ur.ndim == 2:
        Ur = np.stack([np.interp(tf * largo, s, Ur[:, c]) for c in range(3)], axis=1)
    else:
        Ur = np.tile(Ur, (len(tf), 1))
    Uf = Ur - Tf * np.einsum("ij,ij->i", Tf, Ur)[:, None]
    malos = np.linalg.norm(Uf, axis=1) < 1e-5
    if malos.any():
        Uf[malos] = np.cross(Tf[malos], (1.0, 0.0, 0.0)) + 1e-6
    Uf = _filas_unit(Uf)
    if torsion:
        Uf = _girar(Uf, Tf, math.radians(torsion) * tf)
    Lf = np.cross(Tf, Uf)
    A = ancho * 0.5

    def en(t, X):
        return np.stack([np.interp(t, tf, X[:, c]) for c in range(3)], axis=1)

    hebras = []
    if blando:
        N = max(10, int(round(N / 2.0)) * 2)
        tp = 1.0 - (1.0 - np.linspace(0, 1, N)) ** 1.25          # más anillos hacia la punta
        af = afilado * (1 + rnd.uniform(-azar, azar) * 0.5)
        a = A * np.maximum(_perfil_pluma(tp, panza, raiz_ancha, af), 0.018)
        b = grosor * 0.5 * np.maximum(_perfil_pluma(tp, panza, min(raiz_ancha + 0.07, 1.0), af) ** 0.62, 0.05)
        nf = max(4, int(round(pelo_fino * _T.DETALLE)))
        hebras.append({"P": en(tp, Pf).astype(np.float32), "U": _filas_unit(en(tp, Uf)).astype(np.float32),
                       "L": _filas_unit(en(tp, Lf)).astype(np.float32), "a": a.astype(np.float32),
                       "b": b.astype(np.float32), "t": tp.astype(np.float32), "c": 0.0, "w": 1.0,
                       "tipo": "blando", "nf": nf, "fondo": float(fondo_estria), "canto": float(canto),
                       "sem": int(rnd.randint(0, 2 ** 30))})
        nfl = int(rnd.randint(int(flecos[0]), int(flecos[1]) + 1)) if isinstance(flecos, (tuple, list)) else int(flecos)
        Tfin = Tf[-1]
        for q in range(nfl):      # pelillos: puntas menores que se sueltan del canto hacia delante
            t0 = rnd.uniform(0.30, 0.62)
            lf = rnd.uniform(0.55, 0.85) * (0.97 - t0)
            sg = 1.0 if (q + int(rnd.rand() < 0.3)) % 2 == 0 else -1.0
            tau = np.linspace(0, 1, 8)
            t = t0 + tau * lf
            tc = np.minimum(t, 1.0)
            P, U, L = en(tc, Pf), _filas_unit(en(tc, Uf)), _filas_unit(en(tc, Lf))
            P = P + Tfin[None, :] * (np.maximum(t - 1.0, 0) * largo)[:, None]
            a0 = float(A * _perfil_pluma(t0, panza, 0.55, af))
            b0 = float(grosor * 0.5 * max(_perfil_pluma(t0, panza, 0.72, af) ** 0.62, 0.05))
            ap = ancho * rnd.uniform(0.16, 0.26)
            # nace metido en el cuerpo y asoma porque el mechón se estrecha y él abre unos grados
            off = sg * (a0 * (0.50 + 0.10 * tau) + tau * lf * largo * math.tan(math.radians(rnd.uniform(3, 11))))
            bl = grosor * 0.5 * np.maximum(_perfil_pluma(tc, panza, 0.72, af) ** 0.62, 0.05)
            P = P + L * off[:, None] - U * (bl * 0.35)[:, None]
            pa = ap * np.maximum(_perfil_pluma(tau, 0.35, 0.6, 1.5), 0.04)
            hebras.append({"P": P.astype(np.float32), "U": U.astype(np.float32), "L": L.astype(np.float32),
                           "a": pa.astype(np.float32), "b": (pa * np.clip(b0 / max(ap, 1e-9), 0.5, 1.2) * 0.8).astype(np.float32),
                           "t": tc.astype(np.float32), "c": float(sg * 0.9), "w": 0.1, "tipo": "pelillo"})
    else:
        k = int(rnd.randint(int(puntas[0]), int(puntas[1]) + 1)) if isinstance(puntas, (tuple, list)) else int(puntas)
        if k <= 1:
            conf = [(0.0, 1.0, 1.0, 0.0)]
        elif k == 2:
            sg = float(rnd.choice((-1.0, 1.0)))
            conf = [(-0.24 * sg, 1.0, 0.78, 0.15), (0.34 * sg, rnd.uniform(0.70, 0.90), 0.66, 0.0)]
        else:
            conf = [(0.0, 1.0, 0.66, 0.22), (-0.44, rnd.uniform(0.66, 0.90), 0.56, 0.0), (0.44, rnd.uniform(0.66, 0.90), 0.56, 0.0)]
        for c, f, w, alza in conf:
            Nk = max(8, int(round(N * (0.45 + 0.55 * f) / 2.0)) * 2)
            tp = np.linspace(0, 1, Nk)
            t = tp * f
            P, U, L, T_ = en(t, Pf), _filas_unit(en(t, Uf)), _filas_unit(en(t, Lf)), _filas_unit(en(t, Tf))
            pin = 0.45 + 0.55 * np.sin(np.clip(t / max(panza, 1e-3), 0, 1) * math.pi / 2)
            abre = 1.0 + abrir * np.clip((t - 0.40) / 0.60, 0, 1) ** 1.5 * (1 + rnd.uniform(-azar, azar))
            ro = math.radians(15.0) * c / 0.44
            Uk = _filas_unit(U * math.cos(ro) + L * math.sin(ro))
            Lk = np.cross(T_, Uk)
            Pk = P + L * (c * A * pin * abre)[:, None] + U * (alza * grosor * 0.5 * pin)[:, None]
            af = afilado * (1 + rnd.uniform(-azar, azar))
            a = A * w * np.maximum(_perfil_pluma(tp, min(panza / f, 0.5), 0.5, af), 0.035)
            b = grosor * 0.5 * np.maximum(_perfil_pluma(tp, min(panza / f, 0.5), 0.6, af) ** 0.55, 0.09)
            hebras.append({"P": Pk.astype(np.float32), "U": Uk.astype(np.float32), "L": Lk.astype(np.float32),
                           "a": a.astype(np.float32), "b": b.astype(np.float32), "t": t.astype(np.float32),
                           "c": float(c), "w": float(w)})
    te = np.linspace(0, 1, N)
    return {"P": en(te, Pf).astype(np.float32), "U": en(te, Uf).astype(np.float32), "L": en(te, Lf).astype(np.float32),
            "a": (A * np.maximum(_perfil_pluma(te, panza, 0.5, afilado), 0.05)).astype(np.float32),
            "b": (grosor * 0.5 * np.maximum(_perfil_pluma(te, panza, 0.6, afilado) ** 0.55, 0.09)).astype(np.float32),
            "surco": 0.0, "id": float(rnd.rand() if id_ is None else id_), "estrias": float(estrias),
            "hebras": hebras, "largo": largo, "ancho": float(ancho)}


def pluma_curva(puntos, ancho, grosor=None, arriba=(0, 0, 1), torsion=0.0, puntas=2, abrir=0.35, estrias=0.35,
                afilado=1.9, panza=0.36, id_=None, rnd=None, azar=0.15, pelo_fino=0, fondo_estria=0.08, canto=1.0, raiz_ancha=0.38,
                flecos=0):
    """Pluma a lo largo de una curva dada (raíz -> punta), como mechon_curva. ancho total en la panza; grosor por
    defecto 0,42 × ancho (0,55 en blando). arriba: hacia dónde mira la cara de fuera (vector, o uno por punto).
    puntas: 1, 2 o 3, o (mín, máx) al azar. abrir: cuánto se separan las puntas (0 = pegadas, 1 = muy abiertas).
    estrias: hondura de la veta (0-0.6). torsion: grados que gira la hoja de raíz a punta. rnd: RandomState.
    MECHÓN BLANDO (pelo_fino > 0; usar **T.BLANDO): un solo cuerpo gordo de sección redonda, sin hebras ni raquis.
    pelo_fino = nº de pelos finos marcados en la cara de fuera (12-18); fondo_estria = su hondura relativa
    (0,05-0,12: somera); canto = redondez del canto (1 elipse, 1.6 almohadilla más llena); raiz_ancha = ancho en la raíz respecto al máximo (0,38; 0,7 para tejas de cola con la raíz a la vista); flecos = nº de pelillos
    que se sueltan del canto hacia la punta (número o (mín, máx)). En blando no cuentan puntas, abrir ni estrias."""
    arr = np.asarray(arriba, np.float64)
    if arr.ndim == 2:
        n0 = len(arr)
        Pc, par = catmull(puntos, 10, np.arange(n0))
        arr = np.stack([np.interp(par, np.arange(n0), arr[:, c]) for c in range(3)], axis=1)
    else:
        Pc, _ = catmull(puntos, 10)
    return _pluma(Pc, arr, ancho, grosor, torsion, puntas, abrir, estrias, afilado, panza, id_, rnd, azar,
                  pelo_fino, fondo_estria, canto, flecos, raiz_ancha)


def crear_pluma(raiz, direccion, normal, largo, ancho, grosor=None, inclinacion=8.0, curva=0.0, arco=0.0, onda=0.0,
                torsion=0.0, puntas=2, abrir=0.35, estrias=0.35, hundir=0.4, afilado=1.9, panza=0.36, sobre=None,
                id_=None, rnd=None, azar=0.15, garfio=0.0, despegue=0.0, direccion_libre=False, pelo_fino=0,
                fondo_estria=0.08, canto=1.0, flecos=0, raiz_ancha=0.38):
    """Pluma que nace en `raiz` (normal `normal`) y crece hacia `direccion`. Ángulos en GRADOS:
    inclinacion = lo que se despega de la piel en la raíz; curva = lo que cambia esa inclinación hasta la punta
    (>0 la punta se levanta, <0 vuelve a pegarse); arco = giro lateral en arco de raíz a punta (signo = lado);
    garfio = giro lateral añadido solo en la mitad final (la punta en guadaña; mismo signo que arco);
    onda = amplitud de una ese suave; torsion = giro de la hoja sobre su eje.
    sobre = malla: la pluma se acuesta siguiendo esa superficie (imprescindible en cuello, lomo o cola cuando el
    largo no es pequeño frente al radio del cuerpo); la altura sobre la piel sigue siendo la de inclinacion+curva.
    despegue = grados que se suman a inclinacion (con o sin `sobre`). direccion_libre=True: además se respeta la
    componente de `direccion` normal a la piel (un mechón que apunta hacia fuera sale hacia fuera).
    hundir: la raíz entra hundir × grosor bajo la piel. Resto y mechón blando (pelo_fino…): ver pluma_curva()."""
    n = _unit(normal)
    d = np.asarray(direccion, np.float64)
    inc = float(inclinacion) + float(despegue)
    if direccion_libre and np.linalg.norm(d) > 1e-9:
        inc += math.degrees(math.asin(float(np.clip(_unit(d) @ n, -1, 1))))
    d = d - n * float(d @ n)
    d = _unit(d) if np.linalg.norm(d) > 1e-6 else _unit(np.cross(n, (1, 0, 0)))
    lat = np.cross(n, d)
    if grosor is None:
        grosor = ancho * (0.55 if int(pelo_fino) > 0 else 0.42)
    M = 25
    t = np.linspace(0, 1, M)
    al = np.radians(np.clip(inc + curva * t, -89, 89))
    be = np.radians(arco * t ** 1.4 + garfio * np.clip((t - 0.5) / 0.5, 0, 1) ** 2 + onda * np.sin(2 * math.pi * t))
    tan = (np.cos(al) * np.cos(be))[:, None] * d + (np.cos(al) * np.sin(be))[:, None] * lat + np.sin(al)[:, None] * n
    r0 = np.asarray(raiz, np.float64)
    Pc = r0 - n * grosor * hundir + np.vstack([np.zeros((1, 3)), np.cumsum((tan[:-1] + tan[1:]) * 0.5 * largo / (M - 1), axis=0)])
    Uref = n
    if sobre is not None:
        # se proyectan solo 9 puntos de control y se pasa una curva suave por ellos: el relieve fino de la piel
        # (relieve_pelo, vóxeles) no llega al mechón y no lo hace culebrear
        bvh = _arbol(sobre)
        ic = np.linspace(0, M - 1, 9).round().astype(int)
        Cc, h = Pc[ic].copy(), (Pc[ic] - r0) @ n
        Un = np.tile(n, (len(ic), 1))
        rv = max(ancho * 0.6, largo * 0.08)          # la normal se promedia en un corro de ese radio
        corro = [np.zeros(3)] + [rv * (math.cos(a) * d + math.sin(a) * lat) for a in np.radians((0, 60, 120, 180, 240, 300))]
        Lc = Cc.copy()
        for i in range(len(ic)):
            ns, l0 = np.zeros(3), None
            for q, o in enumerate(corro):
                c = Cc[i] + o
                loc, nor, _, _ = bvh.find_nearest(Vector((float(c[0]), float(c[1]), float(c[2]))))
                if loc is None:
                    continue
                if q == 0:
                    l0 = np.array(loc)
                ns += np.array(nor)
            if l0 is None or np.linalg.norm(ns) < 1e-6:
                continue
            Lc[i], Un[i] = l0, ns / np.linalg.norm(ns)
        for _ in range(2):
            Un[1:-1] = 0.25 * Un[:-2] + 0.5 * Un[1:-1] + 0.25 * Un[2:]
        Un = _filas_unit(Un)
        Cc = Lc + Un * h[:, None]
        Cc[1:-1] = 0.2 * Cc[:-2] + 0.6 * Cc[1:-1] + 0.2 * Cc[2:]
        Pc, par = catmull(Cc, 4, np.arange(len(ic)))
        Uref = np.stack([np.interp(par, np.arange(len(ic)), Un[:, c]) for c in range(3)], axis=1)
    return _pluma(Pc, Uref, ancho, grosor, torsion, puntas, abrir, estrias, afilado, panza, id_, rnd, azar,
                  pelo_fino, fondo_estria, canto, flecos, raiz_ancha)


def _malla_plumas(nombre, lista, color="base", coleccion=None):
    """Malla de hebras. Atributos por vértice: 'mechon' (t del mechón, u del mechón, id), 'pelo' (0 cresta de la
    veta … 1 fondo de estría; 0.75 en la cara de dentro) y 'mechon_i' (índice del mechón en la lista)."""
    grupos = {}
    for i, m in enumerate(lista):
        if "hebras" in m:
            for h in m["hebras"]:
                tipo = h.get("tipo", "pluma")
                clave = (len(h["P"]), tipo, h.get("nf", 0))
                grupos.setdefault(clave, []).append((i, h, float(m.get("estrias", 0.35)), float(m["id"])))
        else:   # mechón clásico dentro de una lista de plumas: una hebra con su perfil
            h = dict(m, t=np.linspace(0, 1, len(m["P"]), dtype=np.float32), c=0.0, w=1.0)
            grupos.setdefault((len(h["P"]), "pluma", 0), []).append((i, h, float(m.get("surco", 0.5)) * 0.6, float(m["id"])))
    Vs, Qs, Ts, At, Pe, Ix = [], [], [], [], [], []
    base = 0
    for clave in sorted(grupos):
        N, tipo, nf = clave
        it = grupos[clave]
        n = len(it)
        P = np.stack([h["P"] for _, h, _, _ in it]).astype(np.float64)
        U = np.stack([h["U"] for _, h, _, _ in it]).astype(np.float64)
        L = np.stack([h["L"] for _, h, _, _ in it]).astype(np.float64)
        A = np.stack([h["a"] for _, h, _, _ in it]).astype(np.float64)
        B = np.stack([h["b"] for _, h, _, _ in it]).astype(np.float64)
        tl = np.stack([h["t"] for _, h, _, _ in it]).astype(np.float64)
        rg = np.random.RandomState(977 + N + 31 * nf)
        tp = np.linspace(0, 1, N)[None, :, None]
        if tipo == "blando":
            Kt = 2 * nf + 1
            th0 = np.radians(np.linspace(84.0, -84.0, Kt))
            th = th0[None, :] + rg.uniform(-0.32, 0.32, (n, Kt)) * (th0[0] - th0[1])
            th[:, 0], th[:, -1] = th0[0], th0[-1]
            ut = np.sin(th)
            canto = np.array([h.get("canto", 1.0) for _, h, _, _ in it])[:, None]
            domo = np.cos(th) ** (1.0 / np.maximum(canto, 0.2))
            impar = (np.arange(Kt) % 2)[None, :] == 1
            dep = np.where(impar, rg.uniform(0.35, 1.0, (n, Kt)), rg.uniform(0.0, 0.30, (n, Kt)))
            # dos o tres pelos más hondos, nunca en el centro (no es un raquis), que parten el mechón en mechas
            for _ in range(2):
                col = 1 + 2 * rg.randint(0, nf, n)
                lejos = np.abs(col - nf) > max(1, nf // 4)
                dep[np.arange(n)[lejos], col[lejos]] = rg.uniform(1.3, 2.0, int(lejos.sum()))
            fr, ph = rg.uniform(0.5, 2.2, (n, 1, Kt)), rg.uniform(0, 2 * math.pi, (n, 1, Kt))
            pelo_t = dep[:, None, :] * (0.65 + 0.35 * np.sin(2 * math.pi * tp * fr + ph)) * (0.3 + 0.7 * suave(tp, 0.0, 0.3))
            est = np.array([h.get("fondo", 0.08) for _, h, _, _ in it])[:, None, None]
            thb = np.radians((-100.0, -135.0, 180.0, 135.0, 100.0))
            ub = np.tile(np.sin(thb), (n, 1))
            altb = np.broadcast_to(np.cos(thb) * 0.5, (n, N, 5))
            peb = 0.75
        elif tipo == "pelillo":
            Kt = 5
            ut = np.tile((0.95, 0.6, 0.0, -0.6, -0.95), (n, 1))
            domo = np.tile((0.3, 0.8, 1.0, 0.8, 0.3), (n, 1))
            pelo_t = np.full((n, N, Kt), 0.25)
            est = np.zeros((n, 1, 1))
            ub = np.tile((-1.0, 0.0, 1.0), (n, 1))
            altb = np.broadcast_to(np.array((0.0, -0.6, 0.0)), (n, N, 3))
            peb = 0.6
        else:
            Kt = 2 * max(2, int(round(6 * _T.DETALLE))) + 1
            u0 = np.linspace(0.92, -0.92, Kt)
            ut = u0[None, :] + rg.uniform(-0.3, 0.3, (n, Kt)) * (u0[0] - u0[1])
            ut[:, 0], ut[:, -1] = u0[0], u0[-1]
            dep = np.where((np.arange(Kt) % 2)[None, :] == 1, rg.uniform(0.35, 1.0, (n, Kt)) ** 1.5, rg.uniform(0.0, 0.25, (n, Kt)))
            fr, ph = rg.uniform(0.4, 1.4, (n, 1, Kt)), rg.uniform(0, 2 * math.pi, (n, 1, Kt))
            pelo_t = dep[:, None, :] * (0.7 + 0.3 * np.sin(2 * math.pi * tp * fr + ph))            # (n,N,Kt)
            domo = np.sqrt(np.clip(1.0 - ut ** 2, 0, 1))
            est = np.array([e for _, _, e, _ in it])[:, None, None]
            ub = np.tile((-1.0, 0.0, 1.0), (n, 1))
            altb = np.broadcast_to(np.array((0.0, -0.45, 0.0)), (n, N, 3))
            peb = 0.75
        K = Kt + ub.shape[1]
        alt = np.concatenate([domo[:, None, :] * (1.0 - est * pelo_t), altb], axis=2)             # (n,N,K)
        u = np.concatenate([ut, ub], axis=1)                                                       # (n,K)
        V = (P[:, :, None, :] + L[:, :, None, :] * (u[:, None, :] * A[:, :, None])[..., None]
             + U[:, :, None, :] * (alt * B[:, :, None])[..., None]).reshape(n, N * K, 3)
        d0 = _filas_unit(P[:, 0] - P[:, 1])
        d1 = _filas_unit(P[:, -1] - P[:, -2])
        V = np.concatenate([V, (P[:, 0] + d0 * B[:, :1])[:, None], (P[:, -1] + d1 * A[:, -1:] * 2.5)[:, None]], axis=1)
        M = V.shape[1]
        i = np.arange(N - 1)[:, None] * K
        j = np.arange(K)[None, :]
        j2 = (j + 1) % K
        quads = np.stack([i + j, i + j2, i + K + j2, i + K + j], axis=-1).reshape(-1, 4)
        jj = np.arange(K)
        jj2 = (jj + 1) % K
        fin = (N - 1) * K
        tris = np.concatenate([np.stack([jj2, jj, np.full(K, N * K)], axis=1),
                               np.stack([fin + jj, fin + jj2, np.full(K, N * K + 1)], axis=1)])
        if _volumen(V[0], [quads, tris]) < 0:
            quads, tris = quads[:, ::-1], tris[:, ::-1]
        des = (base + np.arange(n) * M)[:, None, None]
        Qs.append((quads[None] + des).reshape(-1, 4))
        Ts.append((tris[None] + des).reshape(-1, 3))
        Vs.append(V.reshape(-1, 3))
        base += n * M
        cw = np.array([(h["c"], h["w"]) for _, h, _, _ in it])
        atr = np.zeros((n, M, 3), np.float32)
        atr[:, :N * K, 0] = np.repeat(tl, K, axis=1)
        atr[:, :N * K, 1] = np.tile(cw[:, :1] + u * cw[:, 1:], (1, N))
        atr[:, N * K + 1, 0] = tl[:, -1]
        atr[:, N * K + 1, 1] = cw[:, 0]
        atr[:, N * K, 1] = cw[:, 0]
        atr[:, :, 2] = np.array([d for _, _, _, d in it], np.float32)[:, None]
        pe = np.zeros((n, N, K), np.float32)
        pe[:, :, :Kt] = np.clip(pelo_t, 0, 1)
        if tipo == "pluma":
            pe[:, :, 0] = np.maximum(pe[:, :, 0], 0.5)
            pe[:, :, Kt - 1] = np.maximum(pe[:, :, Kt - 1], 0.5)
        pe[:, :, Kt:] = peb
        pe = np.concatenate([pe.reshape(n, N * K), np.ones((n, 1), np.float32), np.zeros((n, 1), np.float32)], axis=1)
        At.append(atr.reshape(-1, 3))
        Pe.append(pe.ravel())
        Ix.append(np.repeat(np.array([q for q, _, _, _ in it], np.int32), M))
    ob = _objeto(nombre, np.concatenate(Vs), [np.concatenate(Qs), np.concatenate(Ts)], coleccion)
    at = ob.data.attributes.new("mechon", "FLOAT_VECTOR", "POINT")
    at.data.foreach_set("vector", np.concatenate(At).astype(np.float32).ravel())
    ap = ob.data.attributes.new("pelo", "FLOAT", "POINT")
    ap.data.foreach_set("value", np.concatenate(Pe).astype(np.float32))
    ai = ob.data.attributes.new("mechon_i", "INT", "POINT")
    ai.data.foreach_set("value", np.concatenate(Ix).astype(np.int32))
    pintar(ob, color)
    return ob


# Parámetros del «mechón blando» de la lámina, para pasar con ** a crear_pluma / pluma_curva / sembrar_plumas[_curva]:
#   T.sembrar_plumas(piel, flujo, largo, ancho, **T.BLANDO)   o   **dict(T.BLANDO, flecos=1, afilado=2.0)
BLANDO = dict(pelo_fino=14, fondo_estria=0.08, canto=1.3, flecos=(2, 4), afilado=1.7, panza=0.40)


def _muestreo_variable(objeto, radio, donde=None, semilla=0):
    """Disco de Poisson con separación distinta en cada sitio: radio(puntos (N,3)) -> (N,). Devuelve (P, N)."""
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
    cen = ((a + b + c) / 3.0).astype(np.float32)
    w = area.copy()
    if donde is not None:
        nn = (cr / np.maximum(np.linalg.norm(cr, axis=1), 1e-12)[:, None]).astype(np.float32)
        w = w * np.clip(np.asarray(donde(cen, nn), np.float32), 0, 1)
    if w.sum() <= 0:
        return np.zeros((0, 3)), np.zeros((0, 3))
    rc = np.maximum(np.asarray(radio(cen), np.float64), 1e-4)
    n = int(min((w / rc ** 2).sum() * 7 + 16, 300000))
    k = rnd.choice(len(tri), n, p=(w / rc ** 2) / (w / rc ** 2).sum())
    r1, r2 = np.sqrt(rnd.rand(n))[:, None], rnd.rand(n)[:, None]
    P = a[k] * (1 - r1) + b[k] * r1 * (1 - r2) + c[k] * r1 * r2
    N = cr[k] / np.maximum(np.linalg.norm(cr[k], axis=1), 1e-12)[:, None]
    if donde is not None:
        ok = rnd.rand(n) < np.asarray(donde(P.astype(np.float32), N.astype(np.float32)), np.float32)
        P, N = P[ok], N[ok]
    if len(P) == 0:
        return P, N
    R = np.maximum(np.asarray(radio(P.astype(np.float32)), np.float64), 1e-4)
    cel = float(R.max())
    rej, eleg = {}, []
    for i in range(len(P)):
        key = tuple(np.floor(P[i] / cel).astype(int))
        libre = True
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    for j in rej.get((key[0] + dx, key[1] + dy, key[2] + dz), ()):
                        rr = 0.5 * (R[i] + R[j])
                        if ((P[i] - P[j]) ** 2).sum() < rr * rr:
                            libre = False
                            break
                    if not libre:
                        break
                if not libre:
                    break
            if not libre:
                break
        if libre:
            rej.setdefault(key, []).append(i)
            eleg.append(i)
    return P[eleg], N[eleg]


def sembrar_plumas(objeto, flujo, largo, ancho, donde=None, separacion=None, densidad=1.0, mezcla=0.4,
                   menor=(0.45, 0.7), azar=0.15, azar_ang=12.0, inclinacion=8.0, curva=0.0, arco=(-12.0, 12.0),
                   onda=(-5.0, 5.0), torsion=(-10.0, 10.0), puntas=(1, 3), acostar=True, semilla=0,
                   arco_por_lado=False, garfio=0.0, **pluma):
    """Capa de plumas apelmazadas sobre `objeto`, de tamaños mezclados. flujo: vector o función(puntos (N,3))->(N,3)
    (hacia dónde van las puntas). largo/ancho: número o función(puntos)->(N,). donde(co, no)->bool/peso.
    mezcla: proporción de mechones menores, que miden `menor` × el tamaño (entre medias de los grandes).
    azar: variación relativa de tamaño de los grandes; azar_ang: grados de desorden de orientación (10-15; más
    y se cruzan). inclinacion/curva/arco/garfio/onda/torsion/puntas: número fijo o (mín, máx) al azar por mechón;
    ver crear_pluma(). arco_por_lado=True: arco y garfio se dan para el costado +X y en el −X cambian de signo
    solos (una sola llamada para los dos costados). separacion: entre raíces; por defecto
    √(0,16·largo·ancho/densidad), que da 3-4 capas montadas (cada mechón monta sobre los que nacen flujo abajo);
    si largo o ancho son función, la separación se calcula en cada sitio. acostar: siguen la superficie.
    **pluma: grosor, abrir, estrias, hundir, afilado, panza, despegue, direccion_libre y los del mechón blando
    (pelo_fino, fondo_estria, canto, flecos; o **T.BLANDO)."""
    def vals(v, pts):
        return np.asarray(v(pts), np.float64) if callable(v) else np.full(len(pts), float(v))

    if separacion is None and (callable(largo) or callable(ancho)):
        P, Nn = _muestreo_variable(objeto, lambda q: np.sqrt(0.16 * np.maximum(vals(largo, q) * vals(ancho, q), 1e-8)
                                                             / max(densidad, 1e-3)), donde, semilla)
    else:
        if separacion is None:
            separacion = math.sqrt(0.16 * float(largo) * float(ancho) / max(densidad, 1e-3))
        P, Nn = muestrear_superficie(objeto, separacion, donde, semilla)
    if len(P) == 0:
        return []
    rnd = np.random.RandomState(semilla + 1)
    Pf = P.astype(np.float32)
    D = np.asarray(flujo(Pf), np.float64) if callable(flujo) else np.tile(np.asarray(flujo, np.float64), (len(P), 1))
    lg, an = vals(largo, Pf), vals(ancho, Pf)
    out = []
    for i in range(len(P)):
        n = _unit(Nn[i])
        d = D[i] - n * float(D[i] @ n)
        if np.linalg.norm(d) < 1e-6:
            continue
        d = _unit(d)
        g = math.radians(rnd.uniform(-azar_ang, azar_ang))
        d = d * math.cos(g) + np.cross(n, d) * math.sin(g)
        e = rnd.uniform(*menor) if rnd.rand() < mezcla else 1 + rnd.uniform(-azar, azar)
        kw = dict(pluma)
        if kw.get("grosor") is not None:
            kw["grosor"] = _rg(kw["grosor"], rnd) * e ** 0.85
        if "despegue" in kw:
            kw["despegue"] = _rg(kw["despegue"], rnd)
        sg = -1.0 if (arco_por_lado and P[i][0] < 0) else 1.0
        out.append(crear_pluma(P[i], d, n, lg[i] * e, an[i] * e ** 0.85 * (1 + rnd.uniform(-azar, azar)),
                               inclinacion=_rg(inclinacion, rnd), curva=_rg(curva, rnd), arco=sg * _rg(arco, rnd),
                               garfio=sg * _rg(garfio, rnd), onda=_rg(onda, rnd), torsion=_rg(torsion, rnd),
                               puntas=puntas, sobre=objeto if acostar else None, id_=rnd.rand(), rnd=rnd, azar=azar,
                               **kw))
    return out


def sembrar_plumas_curva(camino, paso, direccion, normal, largo, ancho, filas=1, sep_filas=None, mezcla=0.35,
                         menor=(0.5, 0.75), azar=0.15, azar_ang=10.0, inclinacion=10.0, curva=0.0,
                         arco=(-10.0, 10.0), onda=(-5.0, 5.0), torsion=(-10.0, 10.0), puntas=(1, 3), sobre=None,
                         semilla=0, **pluma):
    """Plumas con la raíz a lo largo de `camino` (flecos, pechera, cresta). Como sembrar_curva: direccion/normal
    vector o función(punto, s); largo/ancho número, (inicio, fin) o función de s∈[0,1]; `filas` hileras al
    tresbolillo desplazadas sep_filas (por defecto 0,35 × largo) hacia donde crecen: cada hilera monta sobre la
    siguiente. Lo demás, como sembrar_plumas()."""
    rnd = np.random.RandomState(semilla)
    Pm, _ = catmull(camino, 12)
    arcl = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Pm, axis=0), axis=1))])
    total = max(arcl[-1], 1e-9)
    out = []
    for f in range(filas):
        x = paso * (0.5 if f % 2 == 0 else 1.0)
        while x < total:
            s = x / total
            q = np.array([np.interp(x, arcl, Pm[:, c]) for c in range(3)])
            d = _unit(direccion(q, s) if callable(direccion) else direccion)
            n = _unit(normal(q, s) if callable(normal) else normal)
            d = _unit(d - n * float(d @ n))
            lg = _val(largo, s)
            q = q + d * (lg * 0.35 if sep_filas is None else sep_filas) * f + rnd.uniform(-1, 1, 3) * azar * paso * 0.4
            g = math.radians(rnd.uniform(-azar_ang, azar_ang))
            d2 = d * math.cos(g) + np.cross(n, d) * math.sin(g)
            e = rnd.uniform(*menor) if rnd.rand() < mezcla else 1 + rnd.uniform(-azar, azar)
            kw = dict(pluma)
            if kw.get("grosor") is not None:
                kw["grosor"] = _val(kw["grosor"], s) * e ** 0.85
            for c in ("garfio", "despegue"):
                if c in kw:
                    kw[c] = _rg(kw[c], rnd)
            out.append(crear_pluma(q, d2, n, lg * e, _val(ancho, s) * e ** 0.85 * (1 + rnd.uniform(-azar, azar)),
                                   inclinacion=_rg(inclinacion, rnd), curva=_rg(curva, rnd), arco=_rg(arco, rnd),
                                   onda=_rg(onda, rnd), torsion=_rg(torsion, rnd), puntas=puntas, sobre=sobre,
                                   id_=rnd.rand(), rnd=rnd, azar=azar, **kw))
            x += paso * (1 + rnd.uniform(-azar, azar) * 0.6)
    return out


# Vistas para colocar mechones a mano: (origen del rayo según (a, b), dirección del rayo, derecha y arriba de la imagen)
_VISTAS_MANO = {
    "frente": (lambda a, b: (a, -9.0, b), (0, 1, 0), (1, 0, 0), (0, 0, 1)),      # (x, z); cámara en −Y
    "detras": (lambda a, b: (-a, 9.0, b), (0, -1, 0), (-1, 0, 0), (0, 0, 1)),    # (−x, z); cámara en +Y
    "lado": (lambda a, b: (9.0, a, b), (-1, 0, 0), (0, 1, 0), (0, 0, 1)),        # (y, z); cámara en +X (su izquierda)
    "lado_der": (lambda a, b: (-9.0, -a, b), (1, 0, 0), (0, -1, 0), (0, 0, 1)),  # (−y, z); cámara en −X
    "arriba": (lambda a, b: (a, b, 9.0), (0, 0, -1), (1, 0, 0), (0, 1, 0)),      # (x, y); cámara cenital
}


def a_mano(objeto, vista, spec, px=False, simetrico=False, omitir=None, semilla=0, variar=1.0, **pluma):
    """Mechones colocados uno a uno mirando una vista. spec: filas (a, b, ángulo, largo, ancho[, fondo]).
    (a, b) = posición de la raíz en la imagen de la vista: 'frente' (x, z), 'lado' (y, z), 'arriba' (x, y),
    'detras', 'lado_der'; se lanza un rayo contra `objeto` y el mechón nace donde da.
    ángulo: hacia dónde va la punta EN LA IMAGEN (0° = derecha, 90° = arriba, −90° = abajo); fondo: cuánto se
    aleja además de la cámara (0 = en el plano de la imagen, 1 = 45° hacia el fondo, negativo = hacia la cámara).
    px=True: (a, b) son píxeles de la lámina en la vista orto de la ficha que se llama como `vista` (o px="nombre" de
    otra vista orto) y largo/ancho también van en píxeles de esa vista. simetrico=True: añade el reflejo en X de cada uno.
    omitir(punto)->bool: descarta raíces (p. ej. las que caen en la oreja). variar: escala del azar por mechón
    (±2° de inclinación, ±6° de arco…; 0 = exactamente lo pedido). **pluma: lo de crear_pluma (sobre=objeto para
    acostarlos, inclinacion, curva, garfio, direccion_libre… y **T.BLANDO). Devuelve la lista."""
    rnd = np.random.RandomState(semilla)
    origen, rayo_d, der, arr = _VISTAS_MANO[vista]
    der, arr, fon = np.array(der, np.float64), np.array(arr, np.float64), np.array(rayo_d, np.float64)
    out = []
    for fila in spec:
        a, b, ang, largo, ancho = [float(v) for v in fila[:5]]
        fondo = float(fila[5]) if len(fila) > 5 else 0.0
        if px:
            nv = vista if px is True else px
            fondo_px = {"frente": "y", "detras": "y", "lado": "x", "lado_der": "x", "arriba": "z"}[vista]
            p3 = _T.punto(nv, a, b, **{fondo_px: 0.0})
            a, b = {"frente": (p3[0], p3[2]), "detras": (-p3[0], p3[2]), "lado": (p3[1], p3[2]),
                    "lado_der": (-p3[1], p3[2]), "arriba": (p3[0], p3[1])}[vista]
            escala_px = _T.vista(nv)["px_por_unidad"]
            largo, ancho = largo / escala_px, ancho / escala_px
        p, n = rayo(objeto, origen(a, b), rayo_d)
        if p is None or (omitir is not None and omitir(p)):
            continue
        g = math.radians(ang)
        d = der * math.cos(g) + arr * math.sin(g) + fon * fondo
        kw = dict(inclinacion=10.0, curva=4.0)
        kw.update(pluma)
        kw["inclinacion"] = _rg(kw["inclinacion"], rnd) + rnd.uniform(-2, 2) * variar
        kw["arco"] = _rg(kw.get("arco", 0.0), rnd) + rnd.uniform(-6, 6) * variar
        kw["torsion"] = _rg(kw.get("torsion", 0.0), rnd) + rnd.uniform(-5, 5) * variar
        for c in ("curva", "garfio", "onda"):
            if c in kw:
                kw[c] = _rg(kw[c], rnd)
        kw.setdefault("id_", rnd.rand())
        out.append(crear_pluma(p, d, n, largo, ancho, rnd=rnd, **kw))
    if simetrico:
        out = out + reflejar_mechones(out)
    return out


# ------------------------------------------------------------------ color por mechón
def _atr_float(objeto, nombre, tipo=np.float32):
    a = objeto.data.attributes.get(nombre)
    if a is None:
        return None
    v = np.empty(len(a.data), tipo)
    a.data.foreach_get("value", v)
    return v


def indice_mechon(objeto):
    """(V,) int: a qué mechón de la lista pertenece cada vértice de una malla de mechones()."""
    return _atr_float(objeto, "mechon_i", np.int32)


def por_mechon(objeto, valores):
    """Reparte a los vértices un valor por mechón: valores (n,) o (n,k) -> (V,) o (V,k)."""
    return np.asarray(valores)[indice_mechon(objeto)]


def raices(lista):
    """(P, N): punto de raíz y normal de cada mechón de la lista, (n,3) cada uno (lista vacía -> (0,3))."""
    if not lista:
        return np.zeros((0, 3), np.float32), np.zeros((0, 3), np.float32)
    return (np.stack([m["P"][0] for m in lista]).astype(np.float32),
            np.stack([m["U"][0] for m in lista]).astype(np.float32))


def puntas_de(lista):
    """(n,3): la punta de cada mechón (lista vacía -> (0,3))."""
    if not lista:
        return np.zeros((0, 3), np.float32)
    return np.stack([m["P"][-1] for m in lista]).astype(np.float32)


def tono_pluma(atr, pelo, sombra_raiz=0.40, sombra_estria=0.22, punta_clara=0.08, tono=0.08, veta=0.14, lomo=0.10):
    """Factor de tono (V,) de una malla de plumas: raíz oscura (sombra bajo la capa de encima), fondo de las
    estrías y cara de dentro oscuros, punta algo clara, un tono distinto por mechón (±tono), pelos finos más
    claros y más oscuros a lo largo, que van y vienen (±veta), y el lomo del mechón más claro que sus flancos
    (lomo)."""
    t, u, i = atr[:, 0], atr[:, 1], atr[:, 2]
    col = u * 37.71 + i * 91.37
    h1 = np.mod(np.sin(col) * 43758.5453, 1.0)
    h2 = np.mod(np.sin(col * 1.7 + 3.1) * 24634.6345, 1.0)
    hilo = (h1 * 2.0 - 1.0) * (0.6 + 0.4 * np.sin(2 * math.pi * (t * (1.0 + 2.5 * h2) + h2)))
    f = (1.0 - sombra_raiz * (1.0 - suave(t, 0.0, 0.55))) * (1.0 + punta_clara * suave(t, 0.5, 1.0))
    f = f * (1.0 - sombra_estria * np.clip(pelo, 0, 1)) * (1.0 + tono * (i * 2.0 - 1.0)) * (1.0 + veta * hilo)
    f = f * (1.0 + lomo * (0.45 - 1.45 * np.clip(np.abs(u), 0, 1) ** 2))
    return f.astype(np.float32)


def _color_mechones(v, lista, n, clave):
    if v is None and lista is not None and any(clave in m for m in lista):
        return np.stack([hex_rgb(m.get(clave, "base")) for m in lista]).astype(np.float32)
    if v is None:
        return None
    if callable(v):
        P, N = raices(lista)
        return np.asarray(v(P, N), np.float32)
    if isinstance(v, np.ndarray) and v.ndim == 2:
        return v.astype(np.float32)
    return np.tile(hex_rgb(v), (n, 1))


def pintar_mechones(objeto, lista=None, raiz=None, punta=None, mezcla=(0.3, 0.9), sobre=None, sombra_raiz=0.40,
                    sombra_estria=0.22, punta_clara=0.08, tono=0.08, veta=0.14, lomo=0.10):
    """Color de una malla de mechones() dando UN color de raíz y UNO de punta por mechón (no depende de cuántos
    vértices tenga cada uno). raiz/punta: nombre o '#hex' (todos igual), array (n,3) sRGB, o función
    (P_raiz (n,3), N_raiz (n,3)) -> (n,3) (necesita `lista`); si se omiten, se leen m['color_raiz'] y
    m['color_punta'] de cada mechón (y si no hay, base). punta=None: como la raíz.
    mezcla: tramo de t (0 raíz, 1 punta) donde se pasa de un color al otro.
    sobre(co, no, c) -> c: retoque por vértice (manchas estampadas, degradados) antes del sombreado.
    sombra_raiz, sombra_estria, punta_clara, tono, veta, lomo: ver tono_pluma(). Vale también para mechones clásicos."""
    if objeto is None or len(objeto.data.vertices) == 0:      # mechones([]) devuelve None
        return objeto
    idx = indice_mechon(objeto)
    n = int(idx.max()) + 1 if lista is None else len(lista)
    cr = _color_mechones(raiz, lista, n, "color_raiz")
    if cr is None:
        cr = np.tile(hex_rgb("base"), (n, 1))
    cp = _color_mechones(punta, lista, n, "color_punta")
    if cp is None:
        cp = cr
    atr = atributo(objeto, "mechon")
    g = suave(atr[:, 0], mezcla[0], mezcla[1])[:, None]

    def fn(co, no):
        c = cr[idx] * (1 - g) + cp[idx] * g
        return c if sobre is None else np.asarray(sobre(co, no, c), np.float32)

    kw = dict(sombra_raiz=sombra_raiz, sombra_estria=sombra_estria, punta_clara=punta_clara, tono=tono, veta=veta, lomo=lomo)
    if _atr_float(objeto, "pelo") is None:      # mechones clásicos: su sombreado de siempre
        return pintar(objeto, fn)
    return pintar(objeto, fn, tono=kw)


# ------------------------------------------------------------------ pelo corto en relieve
def peinar(objeto, co, flujo, largo=0.05):
    """Posiciones de los vértices de `objeto` corridas contra el flujo según la altura del pelo que dejó
    relieve_pelo(): cada mechoncito toma el color de su raíz. Evaluar en ellas las manchas y las fronteras de
    color (en vez de en co) deja el borde deshilachado en mechoncitos, como en la lámina.
    flujo: como en relieve_pelo. largo: cuánto se corre la punta (≈ medio mechoncito)."""
    rel = atributo(objeto, "relieve")
    if rel is None:
        return co
    F = np.asarray(flujo(co), np.float32) if callable(flujo) else np.tile(np.asarray(flujo, np.float32), (len(co), 1))
    F = F / np.maximum(np.linalg.norm(F, axis=1), 1e-9)[:, None]
    return (co - F * (rel[:, 0] * rel[:, 2] * largo)[:, None]).astype(np.float32)


def subdividir(objeto, niveles=1):
    """Parte cada cara en 4 (por nivel) sin cambiar la forma, para que relieve_pelo() tenga dónde tallar."""
    mod = objeto.modifiers.new("_sub", "SUBSURF")
    mod.subdivision_type = "SIMPLE"
    mod.levels = mod.render_levels = int(niveles)
    bpy.context.view_layer.update()
    with bpy.context.temp_override(active_object=objeto, object=objeto, selected_objects=[objeto]):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return objeto


def relieve_pelo(objeto, flujo, tam=0.10, ancho=None, profundidad=0.010, donde=None, veta=0.35, densidad=1.0,
                 azar=0.35, azar_ang=12.0, oscurecer=0.22, tono=0.06, semilla=0):
    """Pelo corto sobre una malla densa ya esculpida: mechoncitos en gota, solapados como tejas, que siguen el
    flujo, con veta fina; desplaza los vértices según la normal y deja el atributo 'relieve' (altura 0-1, id,
    peso) con el que pintar() oscurece los fondos y varía el tono (si ya hay color 'Col', lo retoca al momento).
    flujo: vector o función(co (N,3))->(N,3). tam: largo del mechoncito (número o función(co)->(N,)); ancho: por
    defecto 0,38 × tam. Lo más pequeño que se lee es ancho ≈ 4 aristas de la malla (subdividir() si hace falta).
    profundidad: relieve total en unidades (número o función(co)->(N,)): 0,003 casi liso (cara, patas),
    0,008 corto (lomo), 0,014-0,02 mullido (costado, muslo, cruz). donde(co, no) -> peso 0-1 (gradúa el relieve).
    veta: hondura relativa de las estrías dentro de cada mechoncito. densidad: capas (1 ≈ 3 solapes).
    azar: variación de tamaño; azar_ang: grados de desorden. Vectorizado: ~700 000 triángulos en pocos segundos."""
    t0 = time.time()
    me = objeto.data
    co, no = _verts(objeto)
    nv = len(co)
    w = np.ones(nv, np.float32) if donde is None else np.clip(np.asarray(donde(co, no), np.float32), 0, 1)
    act = np.nonzero(w > 0.01)[0]
    if len(act) == 0:
        return objeto
    rnd = np.random.RandomState(semilla)

    def vals(v, pts):
        return np.asarray(v(pts), np.float64) if callable(v) else np.full(len(pts), float(v))

    ca = co[act]
    tam_m = float(np.median(vals(tam, ca[::max(1, len(ca) // 5000)])))
    anc_rel = 0.38 if ancho is None else None
    anc_m = tam_m * 0.38 if ancho is None else float(np.median(vals(ancho, ca[::max(1, len(ca) // 5000)])))
    sep = math.sqrt(0.2 * tam_m * anc_m / max(densidad, 1e-3))
    # semillas: un vértice al azar por celda de lado sep
    per = rnd.permutation(len(act))
    cel = np.floor((ca[per] - ca.min(axis=0)) / sep).astype(np.int64)
    clave = cel[:, 0] + 4096 * (cel[:, 1] + 4096 * cel[:, 2])
    _, pri = np.unique(clave, return_index=True)
    sv = act[per[pri]]
    S, Ns = co[sv].astype(np.float64), no[sv].astype(np.float64)
    m = len(S)
    F = np.asarray(flujo(co[sv]), np.float64) if callable(flujo) else np.tile(np.asarray(flujo, np.float64), (m, 1))
    F = F - Ns * np.einsum("ij,ij->i", F, Ns)[:, None]
    F = _filas_unit(F + 1e-9)
    g = np.radians(rnd.uniform(-azar_ang, azar_ang, m))
    F = _filas_unit(F * np.cos(g)[:, None] + np.cross(Ns, F) * np.sin(g)[:, None])
    Lt = np.cross(Ns, F)
    e = 1 + rnd.uniform(-azar, azar, m)
    Lg = vals(tam, co[sv]) * e
    Wd = (Lg * anc_rel if anc_rel else vals(ancho, co[sv]) * e) * (1 + rnd.uniform(-0.2, 0.2, m)) * 0.5
    S = S - F * (Lg * 0.25)[:, None]          # la semilla queda hacia el primer cuarto del mechoncito
    fase = rnd.rand(m)
    nvet = rnd.uniform(1.0, 1.8, m)
    ident = rnd.randint(0, 1024, m).astype(np.float64)
    # rejilla de vértices activos
    NK = 4                                     # tramos del eje de cada mechoncito; celdas a su medida
    c = 2.05 * float(np.sqrt((Lg / (2 * NK)) ** 2 + Wd ** 2).max())
    lo = ca.min(axis=0) - 2 * c
    dim = np.ceil((ca.max(axis=0) + 2 * c - lo) / c).astype(np.int64) + 1
    ijk = np.floor((ca - lo) / c).astype(np.int64)
    kv = ijk[:, 0] + dim[0] * (ijk[:, 1] + dim[1] * ijk[:, 2])
    orden = np.argsort(kv, kind="stable")
    kvo = kv[orden]
    fr = (np.arange(NK) + 0.5) / NK
    cen = S[:, None, :] + F[:, None, :] * (Lg[:, None] * fr[None, :])[..., None]       # (m,NK,3)
    b0 = np.floor((cen - lo) / c - 0.5).astype(np.int64)
    acc = np.zeros(nv, np.float64)
    co64, no64 = co.astype(np.float64), no.astype(np.float64)
    desp = np.array([(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)], np.int64)
    pares = 0
    LOTE = max(50, int(4.0e6 / max(14.0 * len(ca) / max(len(np.unique(kv)), 1), 1.0)))
    for a0 in range(0, m, LOTE):
        sl = slice(a0, min(a0 + LOTE, m))
        cel = b0[sl, :, None, :] + desp[None, None, :, :]              # (k,NK,8,3)
        kk = np.sort((cel[..., 0] + dim[0] * (cel[..., 1] + dim[1] * cel[..., 2])).reshape(-1, NK * 8), axis=1)
        rep_c = np.concatenate([np.zeros((len(kk), 1), bool), kk[:, 1:] == kk[:, :-1]], axis=1).ravel()
        kk = kk.ravel()
        ini = np.searchsorted(kvo, kk, "left")
        cnt = np.where(rep_c, 0, np.searchsorted(kvo, kk, "right") - ini)
        tot = int(cnt.sum())
        if tot == 0:
            continue
        rep = np.repeat(np.arange(len(kk)), cnt)
        pos = np.arange(tot) - np.repeat(np.cumsum(cnt) - cnt, cnt) + ini[rep]
        vi = act[orden[pos]]
        si = a0 + rep // (NK * 8)
        d = co64[vi] - S[si]
        s = np.einsum("ij,ij->i", d, F[si]) / Lg[si]
        ok = (s > 0) & (s < 1)
        vi, si, d, s = vi[ok], si[ok], d[ok], s[ok]
        lw = np.einsum("ij,ij->i", d, Lt[si])
        l = lw / (Wd[si] * np.maximum(_perfil_pluma(s, 0.35, 0.45, 1.6), 1e-3))
        ok = (np.abs(l) < 1) & (np.einsum("ij,ij->i", no64[vi], Ns[si]) > 0.25) \
            & (np.abs(np.einsum("ij,ij->i", d, Ns[si])) < Lg[si] * 0.6)
        vi, si, s, l, lw = vi[ok], si[ok], s[ok], l[ok], lw[ok]
        pares += len(vi)
        h = (0.22 + 0.78 * s ** 0.75) * (1.0 - np.abs(l) ** 2.4) ** 0.55
        if veta > 0:
            h = h * (1.0 - veta * (0.5 + 0.5 * np.cos(2 * math.pi * (lw / Wd[si] * nvet[si] + fase[si]))) * (0.4 + 0.6 * s))
        np.maximum.at(acc, vi, np.floor(h * 4000.0) * 1024.0 + ident[si])
    h = (np.floor(acc / 1024.0) / 4000.0).astype(np.float32)
    idn = (np.mod(acc, 1024.0) / 1023.0).astype(np.float32)
    media = float((h[act] * w[act]).sum() / max(float(w[act].sum()), 1e-6))
    prof = np.asarray(profundidad(co), np.float32) if callable(profundidad) else np.float32(profundidad)
    dz = (h - media) * prof * w
    nuevo = co + no * dz[:, None]
    M = np.array(objeto.matrix_world, np.float64)
    loc = (nuevo.astype(np.float64) - M[:3, 3]) @ np.linalg.inv(M[:3, :3]).T
    me.vertices.foreach_set("co", np.ascontiguousarray(loc, np.float32).ravel())
    me.update()
    _BVH.clear()
    previo = atributo(objeto, "relieve")
    rel = np.stack([h, idn, w], axis=1)
    if previo is not None:      # llamadas sucesivas por zonas: manda la de más peso
        rel = np.where((previo[:, 2] > w)[:, None], previo, rel)
        me.attributes.remove(me.attributes["relieve"])
    ar = me.attributes.new("relieve", "FLOAT_VECTOR", "POINT")
    ar.data.foreach_set("vector", np.ascontiguousarray(rel, np.float32).ravel())
    objeto["pelo_oscurecer"], objeto["pelo_tono"] = float(oscurecer), float(tono)
    cap = me.attributes.get("Col")
    if cap is not None:
        col = np.empty(nv * 4, np.float32)
        cap.data.foreach_get("color", col)
        col = col.reshape(-1, 4)
        f = (1.0 - oscurecer * w * (1.0 - h) ** 1.5) * (1.0 + tono * w * (idn * 2 - 1))
        col[:, :3] *= (f[:, None] ** 2.2)
        cap.data.foreach_set("color", col.ravel())
    print("RELIEVE %s: %d vértices, %d mechoncitos (largo %.3f, ancho %.3f), %d pares, %.2f s"
          % (objeto.name, len(act), m, tam_m, anc_m, pares, time.time() - t0), flush=True)
    return objeto


# ------------------------------------------------------------------ tono de un mechón
def tono_mechon(atr):
    """Factor de tono (N,) a partir del atributo 'mechon' (t, u, id)."""
    t, u, i = atr[:, 0], np.abs(atr[:, 1]), atr[:, 2]
    f = 0.80 + 0.32 * suave(t, 0.0, 0.85)                           # raíz oscura -> punta clara
    f = f * (1.0 - 0.24 * np.exp(-(u / 0.16) ** 2) * suave(t, 0.95, 0.55))   # surco
    f = f * (1.0 + 0.07 * np.exp(-((u - 0.45) / 0.18) ** 2))         # lomos a los lados
    return (f * (0.92 + 0.16 * i)).astype(np.float32)                # cada mechón, su tono


# ------------------------------------------------------------------ mechón plano con surcos y pelusa de fieltro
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
