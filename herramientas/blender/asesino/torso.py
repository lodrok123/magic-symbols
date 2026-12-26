# -*- coding: utf-8 -*-
"""Torso y brazos del asesino: capa, capucha, camisa, faja, antebrazos, manos y brazales.
  powershell -ExecutionPolicy Bypass -File herramientas\\blender\\asesino\\lanzar.ps1 herramientas\\blender\\asesino\\torso.py -Argumentos "capa"
Trozos: capa capucha camisa faja brazos (cada uno se guarda en partes/tmp/torso/). Luego:
  montar                   junta los trozos en partes/torso.blend
  ver <v1,v2..> [todo]     capturas: torso torso_lado torso_espalda cadera cadera_espalda tela 34i 34d 34t alto alto_t mano
  "rapido" = borrador (vóxel doble, pocas muestras). "solo=capa,capucha" limita lo que se ve."""
import os
import sys
import math
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T  # noqa: E402
import bpy  # noqa: E402

C = T.COLORES
QUE = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RAPIDO = "rapido" in QUE
if RAPIDO:
    T.CALIDAD = 2.0
TMP = os.path.join(T.PARTES, "tmp", "torso")
TROZOS = ["capa", "capucha", "camisa", "faja", "brazos"]

VERDE, VERDE_OSC, VERDE_CAL = "#3f422d", "#2b3120", "#4c4a28"
OCRE, OCRE_CLARO = "#7d5a2c", "#9a6a38"
GRANATE = "#723738"


# ================================================================== utilidades
def h2(c):
    return T.hex_rgb(c)


def suave(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def color_vert(ob, cols):
    """Color sRGB por vértice (N,3) en el atributo Col."""
    me = ob.data
    if "Col" in me.attributes:
        me.attributes.remove(me.attributes["Col"])
    a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    c = T.lineal(np.clip(cols, 0, 1))
    a.data.foreach_set("color", np.hstack([c, np.ones((len(c), 1), np.float32)]).astype(np.float32).ravel())
    return ob


def relieve_pintado(f, co, no, c, d=0.004, sombra=(0.50, 0.42, 0.40), luz=0.16):
    """Pinta huecos oscuros y cálidos y cantos claros midiendo la propia distancia a `d` de la superficie."""
    fuera = np.clip(f((co + no * d).astype(np.float32)) / d, 0, 1.0)
    dentro = np.clip(-f((co - no * d).astype(np.float32)) / d, 0, 1.0)
    h = suave(1 - fuera, 0.04, 0.60)[:, None]
    k = suave(1 - dentro, 0.05, 0.50)[:, None]
    s = np.array(sombra, np.float32)
    return c * (1 - h * (1 - s)) * (1 + luz * k * (1 - h))


def zona(ob, z, pelusa=False):
    ob["zona"] = z
    if pelusa:
        ob["pelusa"] = 1
    return ob


def onda1(x, semilla, frec):
    """Ruido 1D [-1,1] (periodo largo)."""
    x = np.asarray(x, np.float64) * frec
    i = np.floor(x).astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    r = np.random.RandomState(semilla).uniform(-1, 1, 4096)
    return r[i % 4096] * (1 - f) + r[(i + 1) % 4096] * f


def hebras(nombre, ejes, radios, lados=5, colores=None, plano=None, canto=0.3):
    """Muchas hebras en una malla. ejes (n,NA,3); radios (n,NA) o (NA,); colores (n,3) sRGB.
    plano (n,3): normales; si se da, cada hebra es una tirita de tela de grosor canto*ancho."""
    ejes = np.asarray(ejes, np.float64)
    n, NA, _ = ejes.shape
    radios = np.broadcast_to(np.asarray(radios, np.float64), (n, NA))
    tg = unit(np.gradient(ejes, axis=1))
    ref = np.array((0.31, 0.83, 0.46)) if plano is None else np.asarray(plano, float)[:, None, :]
    s1 = unit(np.cross(tg, ref))
    s2 = np.cross(tg, s1) * (1.0 if plano is None else canto)
    th = np.linspace(0, 2 * math.pi, lados, endpoint=False)
    V = (ejes[:, :, None, :] + (s1[:, :, None, :] * np.cos(th)[None, None, :, None]
                                + s2[:, :, None, :] * np.sin(th)[None, None, :, None]) * radios[:, :, None, None])
    V = V.reshape(-1, 3)
    i = np.arange(NA - 1)[:, None] * lados
    j = np.arange(lados)[None, :]
    j2 = (j + 1) % lados
    q = np.stack([i + j, i + j2, i + lados + j2, i + lados + j], axis=-1).reshape(-1, 4)
    base = (np.arange(n) * NA * lados)[:, None, None]
    Q = (q[None] + base).reshape(-1, 4)
    k = np.arange(1, lados - 1)
    t0 = np.stack([np.zeros_like(k), k + 1, k], axis=1)
    t1 = np.stack([np.zeros_like(k), k, k + 1], axis=1) + (NA - 1) * lados
    tris = (np.vstack([t0, t1])[None] + base).reshape(-1, 3)
    if T._volumen(V[:NA * lados], [q, np.vstack([t0, t1])]) < 0:
        Q, tris = Q[:, ::-1], tris[:, ::-1]
    ob = T._objeto(nombre, V, [Q, tris])
    # atributo para el material de hilo
    largo = np.concatenate([np.zeros((n, 1)), np.cumsum(np.linalg.norm(np.diff(ejes, axis=1), axis=2), axis=1)], axis=1)
    ref_r = np.maximum(radios.max(axis=1, keepdims=True), 1e-6)
    atr = np.stack([np.tile(np.cos(th), n * NA), np.tile(np.sin(th), n * NA), np.repeat((largo / ref_r).ravel(), lados)], 1)
    a = ob.data.attributes.new("tubo", "FLOAT_VECTOR", "POINT")
    a.data.foreach_set("vector", np.ascontiguousarray(atr, np.float32).ravel())
    if colores is not None:
        color_vert(ob, np.repeat(np.asarray(colores, np.float32), NA * lados, axis=0))
    return ob


def correa(nombre, P, N, ancho, grosor, cerrada=False, lados=16):
    """Tira de cuero de sección rectangular redondeada; P eje, N normal hacia fuera."""
    P, N = np.asarray(P, np.float64), unit(np.asarray(N, np.float64))
    n = len(P)
    if cerrada:
        tg = np.roll(P, -1, 0) - np.roll(P, 1, 0)
    else:
        tg = np.gradient(P, axis=0)
    tg = unit(tg)
    N = unit(N - tg * (N * tg).sum(1, keepdims=True))
    B = np.cross(tg, N)
    ancho = np.broadcast_to(np.asarray(ancho, np.float64), (n,))
    th = np.linspace(0, 2 * math.pi, lados, endpoint=False) + 1e-3
    c, s = np.cos(th), np.sin(th)
    cc, ss = np.sign(c) * np.abs(c) ** 0.35, np.sign(s) * np.abs(s) ** 0.5
    V = (P[:, None] + B[:, None] * (cc[None] * ancho[:, None] * 0.5)[..., None] + N[:, None] * (ss * grosor * 0.5)[None, :, None])
    V = V.reshape(-1, 3)
    m = n if cerrada else n - 1
    i = np.arange(m)[:, None] * lados
    i2 = ((np.arange(m) + 1) % n)[:, None] * lados
    j = np.arange(lados)[None]
    j2 = (j + 1) % lados
    Q = np.stack([i + j, i + j2, i2 + j2, i2 + j], -1).reshape(-1, 4)
    caras = [Q]
    if not cerrada:
        k = np.arange(1, lados - 1)
        t0 = np.stack([np.zeros_like(k), k + 1, k], 1)
        t1 = np.stack([np.zeros_like(k), k, k + 1], 1) + (n - 1) * lados
        caras.append(np.vstack([t0, t1]))
    if T._volumen(V, caras) < 0:
        caras = [f[:, ::-1] for f in caras]
    return T._objeto(nombre, V, caras)


def dist_curva(p, puntos, seg=5):
    """Distancia a una curva suavizada y posición 0-1 a lo largo."""
    P, _ = T.catmull(puntos, seg)
    P = P.astype(np.float32)
    lon = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    lon = (lon / lon[-1]).astype(np.float32)
    d2 = np.full(len(p), 1e9, np.float32)
    s = np.zeros(len(p), np.float32)
    for i in range(len(P) - 1):
        ba = P[i + 1] - P[i]
        pa = p - P[i]
        h = np.clip((pa @ ba) / max(float(ba @ ba), 1e-14), 0, 1)
        q = pa - ba[None] * h[:, None]
        e = np.einsum("ij,ij->i", q, q)
        m = e < d2
        d2 = np.where(m, e, d2)
        s = np.where(m, lon[i] + (lon[i + 1] - lon[i]) * h, s)
    return np.sqrt(d2), s


def cresta(p, puntos, ancho, alto, afila=True):
    """Arruga en relieve: restar a la distancia. Se apaga en los extremos."""
    d, s = dist_curva(p, puntos, 4)
    a = np.sin(np.clip(s, 0.02, 0.98) * math.pi) ** 0.6 if afila else 1.0
    return alto * a * np.exp(-(d / ancho) ** 2)


def tubo_s(p, puntos, radios, fuera, seg=6):
    """Tubo que además da s (0-1) y el ángulo de la sección (0 = hacia `fuera(P)`)."""
    P, R = T.catmull(puntos, seg, radios)
    P, R = P.astype(np.float32), R.astype(np.float32)
    lon = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]).astype(np.float32)
    best = np.full(len(p), 1e9, np.float32)
    s = np.zeros(len(p), np.float32)
    qx, qy = np.zeros(len(p), np.float32), np.ones(len(p), np.float32)
    for i in range(len(P) - 1):
        ba = P[i + 1] - P[i]
        l2 = float(ba @ ba)
        pa = p - P[i]
        h = np.clip((pa @ ba) / l2, 0, 1)
        q = pa - ba[None] * h[:, None]
        d = np.sqrt(np.einsum("ij,ij->i", q, q)) - (R[i] + (R[i + 1] - R[i]) * h)
        m = d < best
        best = np.where(m, d, best)
        s = np.where(m, lon[i] + (lon[i + 1] - lon[i]) * h, s)
        t = ba / math.sqrt(l2)
        o = np.asarray(fuera((P[i] + P[i + 1]) / 2), np.float32)
        o = o - t * float(o @ t)
        o /= np.linalg.norm(o)
        b = np.cross(t, o).astype(np.float32)
        qx, qy = np.where(m, q @ o, qx), np.where(m, q @ b, qy)
    return best, s, np.arctan2(qy, qx)


def marco(a, b, lateral=(0, 1, 0)):
    """Ejes de un miembro: (e1 lateral, e2, eje)."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = unit(b - a)
    e1 = np.asarray(lateral, float)
    e1 = unit(e1 - t * (e1 @ t))
    return np.stack([e1, np.cross(t, e1), t]).astype(np.float32), a.astype(np.float32)


def interp(x, xs, ys):
    """Interpolación suave (cúbica monótona barata) de una tabla."""
    xs, ys = np.asarray(xs, float), np.asarray(ys, float)
    m = np.gradient(ys, xs)
    i = np.clip(np.searchsorted(xs, x) - 1, 0, len(xs) - 2)
    h = xs[i + 1] - xs[i]
    t = np.clip((x - xs[i]) / h, 0, 1)
    return ((2 * t ** 3 - 3 * t ** 2 + 1) * ys[i] + (t ** 3 - 2 * t ** 2 + t) * h * m[i]
            + (-2 * t ** 3 + 3 * t ** 2) * ys[i + 1] + (t ** 3 - t ** 2) * h * m[i + 1]).astype(np.float32)


# ================================================================== materiales
def mats():
    return {
        "lana": T.material("lana_capa", "lana", VERDE, atributo="Col", relieve=0.5),
        "lana_g": T.material("lana_granate", "lana", GRANATE, atributo="Col", relieve=0.4, escala=1.5),
        "faja": T.material("tela_faja", "lino", GRANATE, atributo="Col", relieve=0.5, escala=2.8, rugosidad=0.95),
        "lino": T.material("lino_camisa", "liso", C["camisa"], atributo="Col", relieve=2.0, rugosidad=0.95),
        "cuero": T.material("cuero_oscuro", "cuero", "#4d3022", atributo="Col"),
        "remiendo": T.material("cuero_remiendo", "lana", "#80502c", atributo="Col", relieve=0.7),
        "piel": T.material("piel_brazo", "piel", C["piel_oliva"], atributo="Col", relieve=0.55, rugosidad=0.70),
        "cian_fino": T.material("hilo_cian_fino", "liso", "#63c4ae", emision=0.30, rugosidad=0.6),
        "cian": T.material("hilo_cian", "hilo", "#5cc7ae", emision=0.25),
        "cordel": T.material("cordel", "liso", "#94683a", rugosidad=0.8),
        "fleco": T.material("fleco", "liso", OCRE, atributo="Col", rugosidad=0.95),
        "laton": T.material("laton", "metal", "#84602f", rugosidad=0.55),
        "boton": T.material("boton", "liso", "#6b4e34"),
    }


# ================================================================== CAPA
# columnas: del borde delantero (0) al centro de la espalda (9). Filas: bajo la capucha, hombro, media, borde.
_A = [(.004, -.072, .660), (.022, -.068, .672), (.042, -.054, .684), (.054, -.032, .694), (.060, -.004, .699),
      (.056, .024, .700), (.046, .042, .699), (.032, .054, .698), (.016, .061, .696), (0, .063, .695)]
_B = [(.009, -.081, .645), (.038, -.080, .650), (.073, -.065, .665), (.099, -.036, .679), (.109, -.002, .685),
      (.102, .030, .682), (.084, .054, .673), (.060, .070, .662), (.031, .0785, .652), (0, .081, .648)]
_C = [(.022, -.092, .618), (.056, -.088, .617), (.095, -.068, .630), (.126, -.035, .646), (.137, .000, .652),
      (.129, .032, .645), (.108, .057, .630), (.079, .073, .607), (.041, .0825, .575), (0, .085, .548)]
_H = [(.038, -.102, .594), (.072, -.094, .589), (.112, -.070, .601), (.147, -.032, .616), (.161, .004, .622),
      (.151, .035, .612), (.127, .058, .588), (.094, .076, .552), (.049, .085, .500), (0, .080, .447)]


def _tabla_capa():
    izq = np.array([_A, _B, _C, _H], np.float64)  # (4,10,3)
    der = izq[:, :9][:, ::-1] * np.array((-1, 1, 1))
    t = np.concatenate([izq, der], axis=1)  # 19 columnas: 0 = borde izq (+X), 18 = borde der
    t[3, 18] += (0.012, 0, 0.002)
    t[2, 18] += (0.004, 0, 0)
    t[3, 17] += (0.004, 0, -0.005)
    t[3, 16] += (0, 0, -0.004)
    return t


_TC = _tabla_capa()


def _pesos(f):
    f2, f3 = f * f, f * f * f
    return np.stack([-0.5 * f + f2 - 0.5 * f3, 1 - 2.5 * f2 + 1.5 * f3, 0.5 * f + 2 * f2 - 1.5 * f3, -0.5 * f2 + 0.5 * f3])


def capa_base(u, v):
    """u 0 = borde delantero izquierdo (+X), 0.5 = espalda, 1 = borde derecho; v 0 = cuello, 1 = borde."""
    R, N = _TC.shape[:2]
    E = np.concatenate([2 * _TC[:1] - _TC[1:2], _TC, 2 * _TC[-1:] - _TC[-2:-1]], 0)
    E = np.concatenate([2 * E[:, :1] - E[:, 1:2], E, 2 * E[:, -1:] - E[:, -2:-1]], 1)
    s, t = np.asarray(u, float) * (N - 1), np.asarray(v, float) * (R - 1)
    i = np.clip(np.floor(s).astype(int), 0, N - 2)
    j = np.clip(np.floor(t).astype(int), 0, R - 2)
    ws, wt = _pesos(s - i), _pesos(t - j)
    P = np.zeros((len(s), 3))
    for a in range(4):
        for b in range(4):
            P += (wt[a] * ws[b])[:, None] * E[j + a, i + b]
    return P


def _normal(f, u, v, e=2e-3):
    du = f(u + e, v) - f(u - e, v)
    dv = f(u, v + e) - f(u, v - e)
    return unit(np.cross(dv, du))


def _pliegues(u, v):
    """Pliegues grandes: crecen hacia el borde; la espalda, más lisa donde va el ojo."""
    w = 2 * math.pi
    c = (0.55 * np.cos(w * (10.5 * u + 0.08 + 0.10 * v)) + 0.35 * np.cos(w * (17 * u + 0.35 - 0.12 * v))
         + 0.25 * np.cos(w * (6 * u + 0.6)))
    c = np.sign(c) * np.abs(c) ** 0.85
    espalda = np.exp(-((u - 0.5) / 0.10) ** 2)
    amp = 0.0088 * suave(v, 0.22, 1.0) * (1 - 0.75 * espalda * (1 - suave(v, 0.75, 1.0)))
    ancho = 0.0025 * np.cos(w * (4 * u + 0.3)) * v
    return amp * c + ancho


def capa_pos(u, v):
    u, v = np.asarray(u, float), np.asarray(v, float)
    P = capa_base(u, v)
    n = _normal(capa_base, u, v)
    b = T.ruido(P.astype(np.float32), 24, 2, 3) * 0.0018 + T.ruido(P.astype(np.float32), 75, 2, 8) * 0.0009
    return P + n * (_pliegues(u, v) + b)[:, None]


def capa_norm(u, v):
    return _normal(capa_pos, np.asarray(u, float), np.asarray(v, float), 3e-3)


def _roto(u):
    """Cuánto se alarga (+) o acorta (-) el borde deshilachado, en unidades: jirones triangulares de tela."""
    r = 0.0035 * onda1(u, 1, 55) + 0.0012 * onda1(u, 3, 420)
    for n, alto, sem in ((62, .0085, 5), (140, .0055, 6)):
        x = np.asarray(u, float) * n
        i = np.floor(x).astype(int)
        rnd = np.random.RandomState(sem)
        pico, al = rnd.uniform(.25, .75, n + 3), rnd.uniform(-.35, 1.0, n + 3)
        f, c = x - i, pico[i]
        diente = np.where(f < c, f / c, (1 - f) / (1 - c)) ** 1.15
        r = r + alto * np.maximum(al[i], 0) * diente
    for c, w, al in ((.4990, .0085, .013), (.4800, .0070, .010), (.5185, .0075, .011), (.5370, .0060, .007), (.4620, .0060, .007)):  # la punta, en jirones
        r = r + al * np.clip(1.25 * (1 - np.abs(np.asarray(u, float) - c) / w), 0, 1) ** .8
    return r + np.maximum(onda1(u, 5, 38) - 0.35, 0) * -0.014  # mordiscos


def capa_borde(u, v):
    P = capa_pos(u, v)
    d = unit(capa_pos(u, np.full_like(u, 0.97)) - capa_pos(u, np.full_like(u, 0.90)))
    return P + d * (_roto(u) * suave(v, 0.72, 1.0))[:, None]


def capa_local(u0, v0, off, sep=0.0, giro=0.0):
    """Puntos a `off` (N,2: hacia +X visto desde fuera a la derecha, abajo) de (u0,v0), sobre la capa. Devuelve P, N."""
    a = np.array([u0]), np.array([v0])
    e = 2e-3
    Pu = ((capa_pos(a[0] + e, a[1]) - capa_pos(a[0] - e, a[1])) / (2 * e))[0]
    Pv = ((capa_pos(a[0], a[1] + e) - capa_pos(a[0], a[1] - e)) / (2 * e))[0]
    n = capa_norm(*a)[0]
    e1 = unit(np.cross((0, 0, 1.0), n))  # horizontal, a la derecha del que mira desde fuera
    e2 = np.cross(e1, n)
    e2 = e2 if e2[2] < 0 else -e2
    g = math.radians(giro)
    ea, eb = e1 * math.cos(g) + e2 * math.sin(g), -e1 * math.sin(g) + e2 * math.cos(g)
    off = np.atleast_2d(off)
    # Newton: el punto cuya proyección sobre el plano tangente es la pedida
    P0 = capa_pos(*a)[0]
    G = np.array([[Pu @ ea, Pv @ ea], [Pu @ eb, Pv @ eb]])
    sol = np.linalg.solve(G, off.T)
    uu, vv = u0 + sol[0], v0 + sol[1]
    for _ in range(8):
        vv = np.clip(vv, 0.0, 1.05)
        D = capa_pos(uu, vv) - P0
        dif = off - np.stack([D @ ea, D @ eb], 1)
        ju = (capa_pos(uu + e, vv) - capa_pos(uu - e, vv)) / (2 * e)
        jv = (capa_pos(uu, vv + e) - capa_pos(uu, vv - e)) / (2 * e)
        a11, a12, a21, a22 = ju @ ea, jv @ ea, ju @ eb, jv @ eb
        det = a11 * a22 - a12 * a21
        det = np.where(np.abs(det) < 1e-5, 1e-5, det)
        uu = uu + np.clip((a22 * dif[:, 0] - a12 * dif[:, 1]) / det, -.03, .03) * 0.8
        vv = vv + np.clip((a11 * dif[:, 1] - a21 * dif[:, 0]) / det, -.15, .15) * 0.8
    vv = np.clip(vv, 0.0, 1.05)
    P, N = capa_pos(uu, vv), capa_norm(uu, vv)
    return P + N * sep, N


def ojo_cosido(u0, v0, ancho, caida, radio, pestanas, giro=0.0, semilla=0, torcido=0.0, lados=8, sep=0.0012, colas=(0, 0)):
    """Ojo cerrado: arco colgado y pestañas hacia abajo. Devuelve la lista de tubos.
    colas: cuánto sigue el hilo más allá de cada extremo (para enlazar con el ojo vecino)."""
    rnd = np.random.RandomState(semilla)
    t = np.linspace(-1, 1, 13)
    fino = torcido == 0
    temblor = rnd.uniform(-1, 1, (13, 2)) * radio * (0.55 if fino else 0)
    off = np.stack([t * ancho / 2, caida * (1 - t ** 2) - caida * 0.5], 1) + temblor
    for lado_, l in zip((0, 1), colas):
        if l:
            s = np.linspace(0, 1, 4)[1:]
            sg = 1 if lado_ else -1
            e = off[-1 if lado_ else 0]
            ex = np.stack([e[0] + sg * l * s, e[1] + l * (-.30 * np.sin(s * 2.6) + rnd.uniform(-.05, .45) * s ** 2)], 1)
            off = np.vstack([off, ex]) if lado_ else np.vstack([ex[::-1], off])
    alt = radio * 0.55 + sep
    P, _ = capa_local(u0, v0, off, alt, giro)
    r = radio * (rnd.uniform(.72, 1.22, len(P)) if fino else 1.0)
    obs = [T.tubo("arco", P, r, lados=lados, seg=4, torcido=torcido)]
    for i, q in enumerate(pestanas):
        x, ang, l = q
        x0 = x * ancho / 2
        y0 = caida * (1 - x ** 2) - caida * 0.5
        a = math.radians(ang)
        s = np.linspace(0, 1, 5)
        curva = rnd.uniform(-0.45, 0.45) * fino
        off = np.stack([x0 + (np.sin(a) * s + curva * s ** 2) * l, y0 + np.cos(a) * s * l], 1)
        Q, _ = capa_local(u0, v0, off, radio * 0.6 + sep, giro)
        rr = radio * rnd.uniform(.65, 1.1, 5) if fino else radio * .92
        obs.append(T.tubo("pest", Q, rr, lados=lados, seg=4, torcido=torcido))
        if fino and rnd.rand() < 0.40:  # cabo doblado o remate en nudito
            g = rnd.choice((-1, 1)) * rnd.uniform(.5, 1.1)
            of2 = np.stack([off[-1, 0] + np.sin(a + g) * np.array((0, .5, 1)) * l * .35, off[-1, 1] + np.cos(a + g) * np.array((0, .5, 1)) * l * .35], 1)
            Q, _ = capa_local(u0, v0, of2, radio * 0.6 + sep, giro)
            obs.append(T.tubo("cabo", Q, radio * .75, lados=lados, seg=2))
        elif fino and rnd.rand() < 0.3:
            obs.append(T.tubo("nudo", [Q[-1], Q[-1] + (0, 0, -radio * 0.5)], radio * 1.3, lados=lados, seg=2))
    return obs


def aplastar(ob, base, k):
    """Achata contra `base` lo que sobresale de ella: la altura sobre la tela se multiplica por k."""
    co, _ = T._verts(ob)
    P, N = T.adherir(co, base)
    h = ((co - P) * N).sum(1)
    co = co - N * (np.maximum(h, 0) * (1 - k))[:, None]
    ob.data.vertices.foreach_set("co", co.astype(np.float32).ravel())
    ob.data.update()
    return ob


def puntadas_param(nombre, puntos_uv, largo, radio, mat, semilla=0, azar=12, sep=0.002, fn=None):
    """Travesaños de cordel: puntos_uv = lista de (u, v, ángulo en grados)."""
    rnd = np.random.RandomState(semilla)
    ejes = []
    for u, v, ang in puntos_uv:
        a = math.radians(ang + rnd.uniform(-azar, azar))
        l = largo * rnd.uniform(0.75, 1.3) / 2
        t = np.array([-1.0, -0.8, -0.35, 0.35, 0.8, 1.0])
        alt = np.array([-1.6, 0.2, 1.0, 1.0, 0.2, -1.6]) * radio
        P, N = capa_local(u, v, np.stack([np.cos(a) * t * l, np.sin(a) * t * l], 1), 0)
        ejes.append(P + N * (alt + sep)[:, None])
    r = radio * np.array([0.9, 1, 1.1, 1.0, 1.15, 0.8])
    return T.poner(hebras(nombre, ejes, r, lados=7), mat)


def remiendo(nombre, u0, v0, ancho, alto, giro, color, mat, m_hilo, semilla):
    """Parche cuadrado cosido a la capa."""
    rnd = np.random.RandomState(semilla)
    esq = np.array([(-1, -1), (1, -1), (1, 1), (-1, 1)], float) * (ancho / 2, alto / 2)
    esq *= rnd.uniform(0.86, 1.1, (4, 2))

    def f(uu, vv):
        a, b = 1 - uu, vv
        # borde algo irregular
        a2 = a + 0.028 * onda1(b, semilla + 7, 9) * np.abs(2 * a - 1) ** 3 * np.sign(a - .5)
        b2 = b + 0.028 * onda1(a, semilla + 9, 9) * np.abs(2 * b - 1) ** 3 * np.sign(b - .5)
        o = ((1 - a2) * (1 - b2))[:, None] * esq[0] + (a2 * (1 - b2))[:, None] * esq[1] + (a2 * b2)[:, None] * esq[2] \
            + ((1 - a2) * b2)[:, None] * esq[3]
        P, N = capa_local(u0, v0, o, 0, giro)
        borde = np.minimum(np.minimum(a, 1 - a), np.minimum(b, 1 - b))
        return P + N * (0.0009 + 0.0022 * suave(borde, 0, 0.12) + 0.0006 * T.ruido(P.astype(np.float32), 160, 2, semilla))[:, None]

    m = 44
    ob = T.superficie(nombre, f, m, m, grosor=0.0028)
    co, _ = T._verts(ob)
    r = T.ruido(co, 55, 3, semilla)[:, None]
    n = len(co) // 2
    g = np.linspace(0, 1, m)
    A, B = np.meshgrid(g, g)
    bor = np.minimum(np.minimum(A, 1 - A), np.minimum(B, 1 - B)).ravel()
    bor = np.concatenate([bor, bor])[:, None]
    c = h2(color) * (1 + 0.22 * r)
    c = c * (0.62 + 0.38 * suave(bor, 0, 0.07))
    color_vert(ob, c)
    T.poner(ob, mat)
    # cordel por el borde y travesaños
    per = []
    trav = []
    for k in range(4):
        a, b = esq[k], esq[(k + 1) % 4]
        for t in np.linspace(0, 1, 7)[:-1]:
            per.append((a + (b - a) * t) * 0.93)
        m = int(rnd.randint(3, 5)) if ancho > .03 else 1
        d = unit(b - a)
        nor = np.array((d[1], -d[0]))
        for t in (np.arange(m) + 0.5) / m:
            c0 = a + (b - a) * (t + rnd.uniform(-0.05, 0.05))
            l = 0.0050 * rnd.uniform(0.8, 1.35)
            s = np.array([-1.0, -0.8, -0.3, 0.35, 0.85, 1.05])
            g_ = rnd.uniform(-0.3, 0.3)
            trav.append(c0[None] + (nor + d * g_)[None] * (s * l * .85)[:, None])
    per = np.array(per + per[:1])
    per = per + rnd.uniform(-1, 1, per.shape) * 0.0005
    per[-1] = per[0]
    P, _ = capa_local(u0, v0, per, 0.0030, giro)
    hilo = T.poner(T.tubo("cor", P, 0.00055, lados=7, seg=3, tapas=True), m_hilo)
    ej = []
    for o in trav:
        Q, N = capa_local(u0, v0, o, 0, giro)
        ej.append(Q + N * np.array([0.0026, 0.0040, 0.0040, 0.0028, 0.0012, -0.0006])[:, None])
    tr = T.poner(hebras("trav", ej, 0.0006 * np.array([1.4, 1, 1, 1, 1.1, 1.5]), lados=7), m_hilo)
    h = T.juntar("Puntadas_" + nombre, [hilo, tr])
    return ob, h


def flecos(nombre, u, largo, M, semilla, ancho, canto, color_a="#7f5c31", color_b="#3c3319", caos=.2):
    """Jirones cortos (ancho grande, canto fino) o hebras que cuelgan del borde de la capa en los u dados."""
    rnd = np.random.RandomState(semilla)
    n = len(u)
    P0 = capa_borde(u, np.full(n, 0.985))
    N = capa_norm(u, np.full(n, 0.97))
    d = unit(capa_pos(u, np.full(n, 0.97)) - capa_pos(u, np.full(n, 0.88)))
    d = unit(d + np.array((0, 0, -0.7)) + rnd.normal(0, caos, (n, 3)))
    s = np.linspace(0, 1, 6)
    L = largo * rnd.uniform(0.45, 1.35, n) * (1 + 0.7 * onda1(u, 77, 45))
    lat = unit(np.cross(N, d))
    cur = rnd.uniform(-0.5, 0.5, n)
    ej = (P0[:, None] - N[:, None] * rnd.uniform(0.0004, 0.0045, n)[:, None, None]
          + d[:, None] * (L[:, None] * (s[None] - 0.25))[..., None]
          + lat[:, None] * (L * cur)[:, None, None] * (s ** 2)[None, :, None]
          + N[:, None] * (L * rnd.uniform(-.25, .25, n))[:, None, None] * (s ** 2)[None, :, None])
    r = ancho * rnd.uniform(0.6, 1.5, n)[:, None] * np.array([1.15, 1.1, 0.95, 0.75, 0.48, 0.12])[None] * rnd.uniform(.85, 1.15, (n, 6))
    m = rnd.beta(1.1, 1.3, n)[:, None]
    col = h2(color_a) * m + h2(color_b) * (1 - m)
    return T.poner(hebras(nombre, ej, r, lados=6 if canto else 4, colores=col, plano=N if canto else None, canto=canto or 1), M["fleco"])


def pano_jirones(nombre, f, nu, nv, base, dientes, grosor, semilla, col_fn=None, invertir=False, deshilado=1.0, vc=.5):
    """Paño de una pieza con el bajo en jirones triangulares.
    f(u, s, dx): u a lo ancho, s longitud desde arriba, dx deriva lateral de la punta. base(u) = longitud entera.
    dientes: (centro u, semiancho u, longitud total, deriva)."""
    us = np.linspace(0, 1, nu)
    Lb = np.broadcast_to(np.asarray(base(us), float), (nu,)).copy()
    L, k = Lb.copy(), np.full(nu, -1)
    for i, (c, w, lt, dr) in enumerate(dientes):
        t = 1 - np.abs(us - c) / w
        l = np.where(t > 0, Lb + (lt - Lb) * np.clip(t * 1.3, 0, 1) ** .75, 0)
        k = np.where(l > L, i, k)
        L = np.maximum(L, l)
    L = L + deshilado * (.0014 * onda1(us, semilla, nu / 4.0) + .0042 * onda1(us, semilla + 1, nu / 9.0) + .0050 * onda1(us, semilla + 2, 13))
    Lb = np.minimum(Lb, L)
    der = np.array([d[3] for d in dientes] + [0.0])[k]

    def g(u, v):
        i = np.rint(u * (nu - 1)).astype(int)
        if invertir:
            i = nu - 1 - i
        s = np.where(v < vc, v / vc * Lb[i], Lb[i] + (v - vc) / (1 - vc) * (L[i] - Lb[i]))
        ex = np.clip((s - Lb[i]) / .06, 0, 2)
        return f(us[i], s, der[i] * ex ** 1.4)

    ob = T.superficie(nombre, g, nu, nv, grosor=grosor)
    if col_fn:
        co, _ = T._verts(ob)
        color_vert(ob, col_fn(co))
    return ob


def _color_lana(co, semilla=0, base=VERDE):
    r1 = T.ruido(co, 20, 3, 4 + semilla)[:, None]
    r2 = T.ruido(co, 70, 3, 9 + semilla)[:, None]
    c = h2(base) * (1 + 0.20 * r1 + 0.10 * r2)
    m = np.clip(T.ruido(co, 34, 3, 21 + semilla) * 2.2 - 0.55, 0, 1)[:, None] * 0.45
    return c * (1 - m) + h2(VERDE_CAL) * m


def hacer_capa():
    M = mats()
    q = 2 if RAPIDO else 1
    nu, nv = 900 // q, 70 // q
    capa = T.superficie("Capa", lambda u, v: capa_borde(1 - u, v), nu, nv, grosor=0.0055)
    U, V = np.meshgrid(np.linspace(1, 0, nu), np.linspace(0, 1, nv))
    U, V = U.ravel(), V.ravel()
    co, _ = T._verts(capa)
    n = nu * nv
    c = _color_lana(co) * 1.10
    # borde quemado de ocre, a manchas
    f = np.maximum(suave(V + 0.035 * onda1(U, 11, 90), 0.89, 0.985), 0)
    f = np.maximum(f, suave(np.minimum(U, 1 - U), 0.008, 0.002) * suave(V, 0.2, 0.5) * 0.6)
    f = np.concatenate([f, f * 0.8])[:, None] * (0.75 + 0.25 * T.ruido(co, 120, 2, 5)[:, None])
    # franja del bordado, verde hondo; el bajo, en sombra
    V2 = np.tile(V, 2)
    ve = (suave(V2 + .04 * np.tile(onda1(U, 13, 30), 2), .56, .78) * .62)[:, None]
    c = c * (1 - ve) + h2("#212f22") * ve
    # pliegues: sombra pintada en el valle, luz en el lomo
    g = np.tile(_pliegues(U, V) / 0.0088, 2)
    va, lo = suave(-g, .05, .85)[:, None], suave(g, .15, .95)[:, None]
    c = c * (1 - va * (1 - np.array((.50, .56, .52)))) * (1 + .34 * lo)
    c = c * (1 - .34 * suave(V2, .74, .95))[:, None]
    c = c * (1 - f) + h2("#6f5428") * f
    c[n:] *= 0.62  # cara de dentro
    color_vert(capa, c)
    T.poner(capa, M["lana"])
    zona(capa, "capa")
    if not RAPIDO:
        T.revisar(capa)
        zona(T.pelusa("Pelusa_capa", capa, "#2b3020", densidad=130000, largo=0.0042, radio=0.00024, alzado=0.06), "capa", True)

    # faldones: el forro de la capa, que cuelga por detrás de los brazos en ondas y acaba a la altura de la faja
    CX, CY = [.106, .104, .092, .072, .048], [.040, .051, .060, .066, .069]
    LF = .16

    def onda_forro(u, s):
        uu = u + .035 * np.sin(2 * np.pi * u * 1.3 + 1) + .02 * np.sin(s * 22 + 3 * u)
        return .78 * np.cos(2 * np.pi * 2.9 * uu + .5) + .22 * np.cos(2 * np.pi * 6.1 * uu + 9 * s)

    def fal(u, s, dx):
        v = s / LF
        g = np.linspace(0, 1, 5)
        cx, cy = (np.interp(np.linspace(0, 1, 41), g, c) for c in (CX, CY))
        for _ in range(14):
            for c in (cx, cy):
                c[1:-1] = (c[:-2] + 2 * c[1:-1] + c[2:]) / 4
        k = np.linspace(0, 1, 41)
        tx, ty = np.interp(u, k, np.gradient(cx)), np.interp(u, k, np.gradient(cy))
        m = np.sqrt(tx ** 2 + ty ** 2)
        on = .0060 * suave(v, .02, .65) * (onda_forro(u, s) - .35) + .0022 * v * np.sin(s * 62 + 5 * u)
        ori = (1 - u) ** 6 * suave(v, .05, .4)  # el orillo, comido y nunca recto
        x = np.interp(u, k, cx) - .012 * v * (1 - u) + ty / m * on + dx - ori * (.0035 + .0030 * onda1(s, 41, 75) + .0022 * onda1(s, 43, 240))
        y = np.interp(u, k, cy) + .006 * v * u - tx / m * on
        return np.stack([x, y, .632 - s], 1)

    rnd = np.random.RandomState(8)
    bajo = lambda u: .084 + .032 * suave(u, 0, .34) + .004 * np.sin(u * 9 + 1) + .030 * suave(u, .60, 1.0)
    cs = np.cumsum(rnd.uniform(.5, 1.5, 12))
    cs = (cs - cs[0] * .5) / cs[-1]
    die = [(c, rnd.uniform(.035, .085), float(bajo(np.array([c]))[0]) + rnd.uniform(.002, .013), rnd.uniform(-.003, .003)) for c in cs]
    nf, mf = 190 // q, 52 // q
    fa = pano_jirones("Capa_faldon_I", fal, nf, mf, bajo, die, .0042, 5, None, invertir=True, deshilado=.85, vc=.8)
    co, _ = T._verts(fa)
    uf = np.tile(np.tile(np.linspace(1, 0, nf), mf), 2)
    vf = np.tile(np.repeat(np.linspace(0, 1, mf), nf), 2)
    on = onda_forro(uf, .632 - co[:, 2])
    b = (suave(vf + .05 * onda1(uf, 31, 40), .90, 1.0) * .55)[:, None]
    c = _color_lana(co, 3, VERDE_OSC) * (1 - .45 * suave(-on, -.1, .9))[:, None] * (1 + .22 * suave(on, .3, 1))[:, None]
    c = c * (.60 + .40 * suave(.632 - co[:, 2], .02, .09))[:, None]  # sombra bajo la capa
    color_vert(fa, c * (1 - b) + h2("#4d3f24") * b)
    T.poner(fa, M["lana"])
    fd = T.reflejar(fa, "Capa_faldon_D")
    for o in (fa, fd):
        zona(o, "capa")
    # hilachas cortas del forro
    nh = 110
    i = rnd.randint(2, nf - 2, nh)
    P = co[(mf - 1) * nf + i].astype(float)
    dr = unit(np.stack([rnd.normal(0, .22, nh), rnd.normal(0, .22, nh), -np.ones(nh)], 1))
    ej = P[:, None] + dr[:, None] * (rnd.uniform(.003, .0085, nh)[:, None] * (np.linspace(0, 1, 5)[None] - .25))[..., None]
    rh = rnd.uniform(.0004, .0011, nh)[:, None] * np.array([1.1, 1, .85, .6, .2])
    ch = h2("#3a3820") * rnd.uniform(.7, 1.5, (nh, 1))
    f0 = T.poner(hebras("f0", np.concatenate([ej, ej * (-1, 1, 1)]), np.concatenate([rh, rh]), 5, np.concatenate([ch, ch])), M["fleco"])

    # bajo: sobre todo jirones cortos de tela, y pocas hebras
    rnd = np.random.RandomState(3)
    u1 = np.clip(np.linspace(.003, .997, 430) + rnd.normal(0, .0011, 430), .001, .999)
    u2 = np.clip(np.repeat(rnd.uniform(0, 1, 60), 6) + rnd.normal(0, .0010, 360), .001, .999)
    f1 = flecos("f1", u1, .0078, M, 7, .00190, .30)
    f2 = flecos("f2", u2, .0085, M, 9, .00038, 0, color_a="#9a7038", caos=.3)
    f3 = flecos("f3", np.clip(.5 + rnd.normal(0, .020, 46), .45, .55), .0125, M, 17, .00110, .35, caos=.45)
    zona(T.juntar("Flecos_capa", [f0, f1, f2, f3]), "capa")

    # ojo grande de la espalda, medio hundido en la lana
    ps = [(-0.98, -58, 0.014), (-0.60, -35, 0.0265), (0.0, 0, 0.034), (0.60, 35, 0.0265), (0.98, 58, 0.014)]
    grande = ojo_cosido(0.5, V_OJO, 0.106, 0.032, 0.0052, ps[1:4], torcido=0.18, lados=20, sep=-0.0044)
    finas = ojo_cosido(0.5, V_OJO, 0.106, 0.032, 0.0026, [ps[0], ps[4]], torcido=0.18, lados=12, sep=-0.0012)
    bpy.data.objects.remove(finas[0])
    ojo = zona(T.poner(T.juntar("Bordado_ojo", grande + finas[1:]), M["cian"]), "capa")
    aplastar(ojo, capa, .42)

    # cenefa de ojitos sueltos (u, v, ancho, caída, giro); cada uno con su tamaño y su grosor de hilo
    cen = [(0.062, .62, .037, .012, 6), (0.128, .64, .027, .009, -8), (0.180, .70, .030, .007, -12),
           (0.232, .72, .034, .010, 10), (0.283, .71, .022, .008, 24), (0.326, .755, .030, .010, 34),
           (0.372, .775, .020, .007, 26), (0.412, .805, .029, .010, 46), (0.452, .815, .019, .007, 36),
           (0.500, .860, .037, .014, 0),
           (0.548, .825, .026, .009, -46), (0.586, .80, .018, .006, -28), (0.642, .765, .031, .011, -38),
           (0.692, .71, .022, .008, -14), (0.737, .735, .029, .010, -14), (0.786, .75, .021, .007, 8),
           (0.832, .74, .034, .008, 12), (0.888, .72, .042, .015, 2), (0.945, .62, .032, .010, -20)]
    # se reparten por longitud real de tela, con hueco entre uno y otro
    um = np.linspace(.03, .97, 600)
    pm = capa_pos(um, np.full(600, .74))
    lm = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pm, axis=0), axis=1))])
    uc, vc_, wc, cc, gc = (np.array(c, float) for c in zip(*cen))
    r = np.random.RandomState(12)
    for a, b in ((0, 9), (9, len(cen) - 1)):  # del delantero a la punta y de la punta al otro delantero
        l0, l1 = np.interp((uc[a], uc[b]), um, lm)
        w = wc[a:b + 1]
        hue = (l1 - l0 - w.sum() + (w[0] + w[-1]) / 2) / (b - a)
        kk = 1.0 if hue > .008 else (l1 - l0 - .008 * (b - a)) / (w.sum() - (w[0] + w[-1]) / 2)
        w = w * kk
        hue = max(hue, .008)
        ls = l0 + np.concatenate([[0], np.cumsum((w[:-1] + w[1:]) / 2 + hue)])
        nu_ = np.interp(ls, lm, um)
        vn, gn = np.interp(nu_, uc, vc_), np.interp(nu_, uc, gc)
        if a:
            nu_, vn, gn = nu_[1:], vn[1:], gn[1:]
            wc[a + 1:b + 1] = w[1:]
            uc[a + 1:b + 1], vc_[a + 1:b + 1], gc[a + 1:b + 1] = nu_, vn, gn
        else:
            wc[a:b + 1], uc[a:b + 1], vc_[a:b + 1], gc[a:b + 1] = w, nu_, vn, gn
        print("AVISO cenefa: hueco %.4f, escala %.2f" % (hue, kk))
    cen = list(zip(uc, vc_, wc, cc * wc / np.array([c[2] for c in cen]), gc))
    obs = []
    for i, (uu, vv, w, ca, g) in enumerate(cen):
        k = 5 if w > 0.033 else (4 if w > 0.024 else 3)
        xs = np.linspace(-0.86, 0.86, k) + r.uniform(-0.14, 0.14, k)
        pe = [(x, x * 32 + r.uniform(-18, 18), w * r.uniform(0.17, 0.40)) for x in xs]
        obs += ojo_cosido(uu, vv, w, ca, r.uniform(.00072, .00118), pe, g, 100 + i, lados=7, sep=.0006)
    ce = zona(T.poner(T.juntar("Bordado_cenefa", obs), M["cian_fino"]), "capa")
    aplastar(ce, capa, .75)

    # remiendos
    for nom, uu, vv, an, al, gi, col, mat in (
            ("Remiendo_I", .229, .372, .070, .050, 2, "#6e452b", "remiendo"),
            ("Remiendo_D", .842, .43, .056, .052, 9, "#6e452b", "remiendo"),
            ("Remiendo_D_espalda", .688, .42, .044, .046, -10, "#6f2f35", "remiendo"),
            ("Remiendo_punto", .612, .605, .024, .018, 14, "#5c3b1e", "remiendo")):
        a, b = remiendo(nom, uu, vv, an, al, gi, col, M[mat], M["cordel"], len(nom))
        zona(a, "capa")
        zona(b, "capa")

    # puntadas sueltas de cordel
    su = [(.020, .42, 70), (.028, .46, 60), (.985, .42, 100), (.975, .47, 110), (.968, .52, 80), (.955, .40, 60),
          (.60, .68, 40), (.587, .74, 50), (.655, .66, 60), (.915, .92, 80), (.13, .90, 80), (.30, .60, 20), (.40, .45, 70)]
    zona(puntadas_param("Puntadas_capa", su, 0.009, 0.00055, M["cordel"], 5, sep=.0010), "capa")


V_OJO = 0.335


# ================================================================== CAPUCHA
# rollos de la capucha: del broche, por el hombro, a la nuca
_R1 = ([(.010, -.074, .662), (.026, -.064, .685), (.043, -.040, .705), (.0515, -.008, .7215), (.0505, .026, .7240),
        (.031, .051, .7240), (0, .0610, .7190)], [.006, .0122, .0150, .0168, .0175, .0190, .0195])
_R2 = ([(.012, -.080, .657), (.041, -.073, .676), (.067, -.047, .695), (.0785, -.010, .7070), (.073, .028, .7065),
        (.045, .058, .6980), (0, .0675, .6800)], [.005, .0120, .0142, .0148, .0165, .0182, .0190])
_R3 = ([(.014, -.083, .652), (.047, -.080, .667), (.076, -.055, .683), (.0935, -.012, .6960), (.086, .030, .6930),
        (.053, .058, .6790), (0, .0675, .6550)], [.004, .008, .0108, .0118, .0138, .0150, .0150])


def f_capucha(p):
    w = np.stack([T.ruido(p, 9, 2, k) for k in (1, 2, 3)], 1) * np.array((0.006, 0.004, 0.005), np.float32)
    q = p + w * np.clip((p[:, 1:2] + 0.09) / 0.05, 0, 1)
    q = T.espejo(q)
    d = None
    for i, (pts, rad) in enumerate((_R1, _R2, _R3)):
        di, s, th = tubo_s(q, pts, rad, lambda c: (c[0], c[1] + 0.005, 0.25))
        fade = suave(s, 0.0, 0.05)
        # una arruga larga por rollo, que se va torciendo, y otra corta en el hombro
        a = np.exp(-((np.sin((th - (.9 - 7.0 * s + i * .5)) / 2)) / .13) ** 2)
        b = np.exp(-((np.sin((th - (-.9 + 9.0 * s - i * .4)) / 2)) / .11) ** 2) * np.exp(-((s - .10 - .02 * i) / .045) ** 2)
        di = di + (.0026 * a + .0030 * b) * fade
        if d is None:
            d = di
        else:  # por detrás los rollos se funden más: es un solo paño que cae
            k = 0.0030 + .0018 * suave(q[:, 1], -.03, .03)
            m = np.clip(.5 + .5 * (di - d) / k, 0, 1)
            d = di + (d - di) * m - k * m * (1 - m)
    # la tela resbala del cuello al hombro: ningún rollo asoma por encima de esa caída
    ca = q[:, 0] * .588 + q[:, 2] * .809 - .6335 - .0016 * np.sin(q[:, 1] * 70 + q[:, 0] * 60)
    ca = ca - .02 * suave(.045 - q[:, 0], 0, .02)
    m = np.clip(.5 - .5 * (d - ca) / .009, 0, 1)
    d = d + (ca - d) * m + .009 * m * (1 - m)
    # forro que cierra entre el cuello y los rollos
    f = np.abs(T.elipsoide(q, (0, -0.012, 0.700), (0.062, 0.062, 0.045))) - 0.004
    f = np.maximum(f, q[:, 2] - 0.700 - np.clip(q[:, 1], -0.06, 0.03) * 0.5)
    f = np.maximum(f, 0.668 - q[:, 2])
    f = np.maximum(f, -(q[:, 1] + 0.045))
    d = T.union_s(d, f.astype(np.float32), 0.004)
    return d + T.ruido(p, 26, 2, 7) * 0.0012


def hacer_capucha():
    M = mats()
    cap = T.malla_sdf("Capucha", f_capucha, (-0.13, -0.11, 0.63), (0.13, 0.11, 0.765), voxel=0.0019)
    T.pintar(cap, lambda co, no: relieve_pintado(f_capucha, co, no, _color_lana(co, 1) * 1.05, .0075, (.33, .37, .31), .34))
    T.poner(cap, M["lana"])
    zona(cap, "capa")
    if not RAPIDO:
        zona(T.pelusa("Pelusa_capucha", cap, "#383a24", densidad=110000, largo=0.0034, radio=0.00024, alzado=0.04), "capa", True)
    # costura vertical de la espalda
    zs = np.linspace(0.703, 0.654, 40)
    P, N = T.adherir([(0.0010 * math.sin(i * 1.1), 0.12, z) for i, z in enumerate(zs)], cap, 0.0)
    a = T.poner(T.tubo("cost", P, 0.0007, lados=7, seg=3), M["cordel"])
    b = T.puntadas("cruz", [tuple(x) for x in P], cap, 0.0088, 0.008, 0.0007, "barra", material=M["cordel"], separacion=0.0004, azar=.5)
    aplastar(a, cap, .5)
    aplastar(b, cap, .5)
    # puntadas sueltas por el canto de las solapas
    c = T.puntadas("sol1", [(-.016, -.115, .664), (-.032, -.112, .671), (-.052, -.105, .680)], cap, 0.008, 0.009, 0.00068, "punto",
                   material=M["cordel"], separacion=0.0010, azar=.5, semilla=2)
    d = T.puntadas("sol2", [(.020, -.115, .664), (.036, -.112, .674)], cap, 0.008, 0.009, 0.00068, "barra",
                   material=M["cordel"], separacion=0.0010, azar=.5, semilla=3)
    e = T.puntadas("sol3", [(.050, -.11, .688), (.060, -.105, .700)], cap, 0.007, 0.010, 0.00068, "cruz",
                   material=M["cordel"], separacion=0.0010, azar=.4, semilla=4)
    zona(T.juntar("Puntadas_capucha", [a, b, c, d, e]), "capa")

    # broche: lengüeta de tela que cruza el pico y se ata con cordel
    def f_bro(p):
        t, s, th = tubo_s(p, [(.022, -.084, .664), (.008, -.090, .656), (-.003, -.094, .642), (-.007, -.096, .626)],
                          [.006, .0085, .0088, .0025], lambda c: (0, -1, 0.1))
        t = t + 0.0016 * (1 - np.abs(np.cos(th * 2.5 + s * 60))) ** 2
        l, s2, th2 = tubo_s(p, [(-.024, -.084, .662), (-.010, -.089, .656), (.004, -.091, .651)], [.006, .008, .006],
                            lambda c: (0, -1, 0.1))
        l = l + 0.0014 * (1 - np.abs(np.cos(th2 * 2.5 + s2 * 50))) ** 2
        return T.union_s(t, l, 0.002) + T.ruido(p, 90, 2, 3) * 0.0006

    br = T.malla_sdf("Broche", f_bro, (-0.045, -0.125, 0.61), (0.045, -0.07, 0.685), voxel=0.0009)
    T.pintar(br, lambda co, no: _color_lana(co, 5, "#46482a"))
    T.poner(br, M["lana"])
    zona(br, "capa")
    obs = []
    for cx, cz, incl, r in ((-.0005, .6535, 25, .0095), (.001, .650, 18, .0096), (.012, .659, 75, .0085), (-.014, .658, -70, .0085)):
        a = np.linspace(0, 2 * math.pi, 17)
        g = math.radians(incl)
        pts = [(cx + math.cos(x) * r * math.cos(g), -0.0905 + math.sin(x) * r * 1.02, cz + math.cos(x) * r * math.sin(g)) for x in a]
        P, _ = T.adherir(pts, br, 0.0005)  # ceñido a la tela
        obs.append(T.tubo("v", P, 0.0008, lados=7, seg=3))
    # borde cosido de la lengüeta
    P, _ = T.adherir([(-.010, -.12, .650), (-.0125, -.12, .640), (-.0115, -.12, .630)], br, 0.0004)
    obs.append(T.tubo("b", P, 0.0007, lados=7, seg=4))
    zona(T.poner(T.juntar("Broche_cordel", obs), M["cordel"]), "capa")


# ================================================================== CAMISA
_Z = [.470, .515, .537, .553, .580, .610, .640, .665, .690, .705]
_RX = [.062, .064, .069, .0835, .0815, .078, .077, .068, .050, .036]
_CY = [-.028, -.028, -.028, -.027, -.024, -.018, -.012, -.007, -.002, 0]
_RY = [.050, .052, .0545, .0655, .064, .061, .055, .046, .038, .033]
HOMBRO, CODO = np.array((.092, .000, .648)), np.array((.1475, .004, .546))
MUNECA = np.array((.2035, -.010, .431))


# tirante: arco desde el centro de delante (radio .075) según la altura
_TIR_Z = [.510, .530, .545, .560, .575, .590, .605, .625, .640]
_TIR_S = [.120, .108, .0970, .0770, .0635, .0570, .0490, .0420, .0390]
_MB = marco(HOMBRO, CODO)


_MA = marco(CODO, MUNECA)
LB = float(np.linalg.norm(CODO - HOMBRO))
LA = float(np.linalg.norm(MUNECA - CODO))


def local(p, m):
    R, o = m
    return (p - o) @ R.T


_CAM = [([(700, 345), (790, 300), (860, 342), (945, 386)], -1, .0046, .0046), ([(1128, 394), (1200, 338), (1290, 374), (1370, 332), (1430, 300)], -1, .0046, .0046),
        ([(1075, 392), (1125, 352), (1180, 345)], -1, .0034, .0030), ([(820, 212), (900, 204), (985, 214)], 1, .0040, .0022),
        ([(1092, 214), (1180, 250), (1300, 232)], 1, .0040, .0022), ([(640, 372), (700, 394), (765, 388)], 1, .0036, .0026),
        ([(1290, 374), (1335, 396), (1405, 384)], 1, .0036, .0026), ([(860, 398), (950, 376), (1045, 394)], 1, .0034, .0024),
        ([(640, 165), (705, 212), (800, 232)], 1, .0042, .0028), ([(1470, 165), (1400, 212), (1310, 222)], 1, .0042, .0028),
        ([(622, 232), (690, 268), (770, 276)], -1, .0038, .0024), ([(1490, 232), (1420, 262), (1345, 280)], -1, .0038, .0024),
        ([(1085, 142), (1125, 150), (1165, 132)], 1, .0026, .0018), ([(850, 262), (930, 272), (1030, 258)], 1, .0036, .0014)]
# costados, en (arco, z), para los dos lados: bolsa sobre la faja
_CAM_L = [([(.088, .592), (.100, .572), (.122, .560)], -1, .0045, .0036), ([(.098, .553), (.122, .549), (.150, .556)], 1, .0042, .0034),
          ([(.092, .612), (.112, .596), (.130, .592)], -1, .0045, .0032), ([(.150, .575), (.180, .566), (.215, .570)], -1, .0045, .0034),
          ([(.165, .551), (.195, .548), (.225, .552)], 1, .0042, .0030)]


def _px_cam(u, v):
    x = np.clip((u * .00017857 - .18625) / .084, -.98, .98)
    return math.asin(x) * .075, .6125 - v * .00017857


_LIN_CAM = [([_px_cam(*k) for k in a], b, c, d) for a, b, c, d in _CAM]
for _s in (-1, 1):
    _LIN_CAM += [([(_s * x, z) for x, z in a], b, c, d) for a, b, c, d in _CAM_L]


def _pliegues_2d(P2, lineas):
    """Arrugas: valle fino y hondo con su lomo al lado. Devuelve (relieve, valle 0-1)."""
    q = np.stack([P2[0], P2[1], 0 * P2[0]], 1).astype(np.float32)
    rel, val = np.zeros(len(q), np.float32), np.zeros(len(q), np.float32)
    for pts, sg, an, al in lineas:
        a = np.array([(x, z, 0) for x, z in pts], float)
        lo, hi = a.min(0) - .02, a.max(0) + .02
        m = np.where((q[:, 0] > lo[0]) & (q[:, 0] < hi[0]) & (q[:, 1] > lo[1]) & (q[:, 1] < hi[1]))[0]
        if len(m) == 0:
            continue
        t = np.gradient(a, axis=0)
        n = unit(np.stack([-t[:, 1], t[:, 0], 0 * t[:, 0]], 1))
        n = n * np.sign(n[:, 1:2] + 1e-9) * sg
        lomo = cresta(q[m], a + n * an * .95, an * .85, al)
        v = cresta(q[m], a, an * .36, 1.0)
        rel[m] += lomo - v * al * .55
        val[m] = np.maximum(val[m], v * min(al / .004, 1))
    return rel, val


def _plano_cuerpo(p):
    z = p[:, 2]
    rx, cy, ry = interp(z, _Z, _RX), interp(z, _Z, _CY), interp(z, _Z, _RY)
    return np.arctan2(p[:, 0] / rx, -(p[:, 1] - cy) / ry) * .075, z


# mangas, en (arco, altura) desde la axila (-) por delante (0) hacia fuera (+)
_LIN_MAN = [([(-.044, .018), (-.022, .038), (.004, .046)], -1, .0044, .0036), ([(-.044, .030), (-.024, .056), (-.006, .072)], -1, .0042, .0036),
            ([(-.040, .052), (-.024, .072), (-.016, .090)], -1, .0036, .0030), ([(-.012, .094), (.000, .078), (.018, .074)], -1, .0042, .0040),
            ([(.014, .096), (.024, .084), (.042, .080)], -1, .0040, .0036), ([(.040, .096), (.052, .078), (.066, .076)], -1, .0042, .0036),
            ([(.020, .060), (.036, .066), (.054, .060)], -1, .0042, .0024), ([(.062, .094), (.074, .082), (.084, .062)], -1, .0040, .0034),
            ([(-.074, .030), (-.062, .056), (-.056, .084)], -1, .0042, .0034), ([(-.030, .094), (-.022, .084), (-.008, .084)], 1, .0034, .0030)]


def _plano_manga(l):
    return np.arctan2(l[:, 1] / .0245, -l[:, 0] / .0325) * .029, l[:, 2]


def f_camisa(p):
    q = T.espejo(p)
    z = p[:, 2]
    rx, cy, ry = interp(z, _Z, _RX), interp(z, _Z, _CY), interp(z, _Z, _RY)
    x, y = p[:, 0], p[:, 1]
    k = (np.abs(x / rx) ** 2.3 + np.abs((y - cy) / ry) ** 2.3) ** (1 / 2.3)
    cu = (k - 1) * np.minimum(rx, ry) * 0.92
    cu = T.inter_s(cu, np.maximum(z - 0.700, 0.494 - z), 0.012)
    # manga, abolsada encima de los rollos
    l = local(q, _MB)
    h = l[:, 2]
    r1 = interp(h, [-.03, 0, .04, .070, .088, .102, .125], [.024, .029, .0315, .0330, .0335, .0290, .024])
    r2 = interp(h, [-.03, 0, .04, .070, .088, .102, .125], [.022, .024, .0238, .0248, .0255, .0225, .020])
    m = (np.sqrt((l[:, 0] / r1) ** 2 + (l[:, 1] / r2) ** 2) - 1) * r2
    m = np.maximum(m, np.maximum(-h - 0.012, h - 0.122))
    m = np.maximum(m, -1.0)
    cerca = (m < .012) & (m > -.012)
    ar = np.zeros(len(p), np.float32)
    if cerca.any():
        ar[cerca] = _pliegues_2d(_plano_manga(l[cerca]), _LIN_MAN)[0]
    m = m - ar * 0.95
    # arrugas del cuerpo; planas bajo el tirante
    cerca = np.abs(cu) < .012
    cr = np.zeros(len(p), np.float32)
    if cerca.any():
        s, zz = _plano_cuerpo(p[cerca])
        ti = np.abs(np.abs(s) - np.interp(zz, _TIR_Z, _TIR_S))
        cr[cerca] = _pliegues_2d((s, zz), _LIN_CAM)[0] * (1 - .85 * np.exp(-(ti / .008) ** 4))
    cu = cu - cr * 1.2
    d = T.union_s(cu, m, 0.010)
    # tapeta y su canto
    tx = x - 0.004 - 0.0018 * np.sin(z * 55)
    fr = suave(-y, 0.05, 0.07) * suave(z, 0.500, 0.52)
    d = d - 0.0016 * suave(np.abs(tx - 0.002), 0.0085, 0.0070) * fr - .0013 * np.exp(-((tx + .0030) / .0013) ** 2) * fr
    d = d + 0.0026 * np.exp(-((tx + 0.0056) / 0.0010) ** 2) * fr
    # escote en V: hueco para el cuello, con fondo cerrado
    v = T.tubo_curva(p, [(0, -0.075, .640), (0, -0.045, .668), (0, -0.016, .70), (0, -0.010, .74)], [.007, .024, .038, .042])
    d = T.resta_s(d, v, 0.004)
    return d + T.ruido(p, 22, 2, 6) * 0.0009


def anillo(l, h0, R1, R2, alto, grueso, giro=0.0, onda=0.0, fase=0.0):
    """Rollo de tela alrededor del eje local. Devuelve distancia, ángulo, coord. vertical."""
    th = np.arctan2(l[:, 1] / R2, l[:, 0] / R1)
    ro = (np.sqrt((l[:, 0] / R1) ** 2 + (l[:, 1] / R2) ** 2) - 1) * (R1 + R2) / 2
    dz = l[:, 2] - h0 - giro * np.cos(th + fase) - onda * np.sin(2 * th + fase * 2)
    k = np.sqrt((ro / grueso) ** 2 + (dz / alto) ** 2)
    return (k - 1) * min(alto, grueso), th, dz, ro


def f_punos(p):
    q = T.espejo(p)
    l = local(q, _MB)
    r = T.ruido(p, 26, 2, 3)
    a, th, dz, ro = anillo(l, .1095, .0250, .0226, .0116, .0102, .0014, .0012, .5)
    a = a + 0.0016 * (1 - np.abs(np.sin(dz * 190 + 1.2 * np.cos(th + .6) + r))) ** 4
    b, th2, dz2, _ = anillo(l, .1275, .0262, .0238, .0118, .0110, .0004, .0012, .9)
    b = b + 0.0016 * (1 - np.abs(np.sin(dz2 * 180 - 1.2 * np.cos(th2 + 2.) + r))) ** 4
    d = T.union_s(a, b, 0.0008)
    ar = 0
    for a0, a1, h0, h1 in ((-.6, .2, .101, .115), (1.0, 1.7, .135, .123), (-2.2, -1.5, .119, .135), (2.4, 3.0, .107, .119), (-1.3, -.7, .136, .124)):
        t = np.linspace(0, 1, 4)
        A = a0 + (a1 - a0) * t
        ar = ar + cresta(l, np.stack([np.cos(A) * .0375, np.sin(A) * .036, h0 + (h1 - h0) * t], 1), .0032, .0016)
    d = d + ar
    return d + r * 0.0009


def _color_lino(co, no, s=0):
    r = T.ruido(co, 18, 2, 3 + s)[:, None]
    c = h2(CAMISA) * (1 + 0.05 * r)
    t = T.ruido(co * np.array((1, 1, 5), np.float32), 60, 2, 2) + T.ruido(co * np.array((5, 5, 1), np.float32), 60, 2, 4)
    return c * (1 + 0.07 * t[:, None])


CAMISA = "#bfa583"


def hacer_camisa():
    M = mats()
    cam = T.malla_sdf("Camisa", f_camisa, (-0.20, -0.115, 0.465), (0.20, 0.07, 0.715), voxel=0.0016)

    def col(co, no):
        c = _color_lino(co, no)
        q = T.espejo(co)
        l = local(q, _MB)
        man = suave(q[:, 0] - (.084 + .10 * np.clip(.62 - co[:, 2], 0, 1)), 0, .004)
        v1, v2 = _pliegues_2d(_plano_cuerpo(co), _LIN_CAM), _pliegues_2d(_plano_manga(l), _LIN_MAN)
        v = (v1[1] * (1 - man) + v2[1] * man)[:, None]
        r = np.clip((v1[0] * (1 - man) + v2[0] * man) / .004, 0, 1)[:, None]
        c = c * (1 - v * (1 - np.array((.56, .46, .39)))) * (1 + .13 * r)
        tx = co[:, 0] - 0.004 - 0.0018 * np.sin(co[:, 2] * 55)  # canto claro de la tapeta y su sombra
        fr = (suave(-co[:, 1], 0.05, 0.07) * suave(co[:, 2], 0.500, 0.52))[:, None]
        c = c * (1 - .50 * fr * np.exp(-((tx + .0056) / .0010) ** 2)[:, None]) * (1 + .20 * fr * np.exp(-((tx + .0030) / .0013) ** 2)[:, None])
        k = suave(co[:, 2], 0.538, 0.550)[:, None]  # sombra junto a la faja y junto a los rollos
        k2 = 1 - .30 * (man * suave(l[:, 2], .090, .100))[:, None]
        return c * (0.62 + 0.38 * k) * k2

    T.poner(T.pintar(cam, col), M["lino"])
    zona(cam, "tronco")
    pu = T.malla_sdf("Punos", f_punos, (0.08, -0.05, 0.48), (0.21, 0.06, 0.59), voxel=0.0011, suavizar=2)
    T.poner(T.pintar(pu, lambda co, no: relieve_pintado(f_punos, co, no, _color_lino(co, no, 5) * 1.02, .0035, (.70, .62, .57), .20)), M["lino"])
    pu.name = pu.data.name = "Puno_I"
    zona(pu, "brazo_I")
    zona(T.reflejar(pu, "Puno_D"), "brazo_D")
    # botones y ojales
    obs, hil = [], []
    for z in (0.6130, 0.5880, 0.5640):
        x = 0.0062 + 0.0018 * math.sin(z * 55)
        P, N = T.adherir([(x, -0.13, z)], cam, 0.0)
        n = N[0]
        e1 = unit(np.cross(n, (0, 0, 1.0)))
        B = np.stack([e1, np.cross(n, e1), n]).astype(np.float32)
        c = (P[0] + n * .0002).astype(np.float32)

        def f_bot(p, B=B, c=c):
            q = (p - c) @ B.T
            r = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2)
            a, b = r - .0022, np.abs(q[:, 2]) - .0005
            d = np.minimum(np.maximum(a, b), 0) + np.sqrt(np.maximum(a, 0) ** 2 + np.maximum(b, 0) ** 2) - .0005
            d = d + .0005 * suave(-r, -.0019, -.0013) * (q[:, 2] > 0)  # cazoleta
            for sx in (-1, 1):
                ag = np.sqrt((q[:, 0] - sx * .0006) ** 2 + (q[:, 1] - sx * .0002) ** 2) - .00032
                d = np.maximum(d, -np.maximum(ag, -q[:, 2]))
            return d.astype(np.float32)

        obs.append(T.malla_sdf("bot", f_bot, c - .004, c + .004, voxel=.00022))
        P, _ = T.adherir([(x + 0.0026, -.13, z + .0001), (x + 0.0042, -.13, z + 0.0004)], cam, -0.0002)
        hil.append(T.tubo("oj", P, 0.00035, lados=7, seg=3))
    b = T.poner(T.juntar("Botones", obs), M["boton"])
    zona(b, "tronco")
    zona(T.poner(T.juntar("Ojales", hil), T.material("ojal", "liso", "#6d5236")), "tronco")

    # tirantes: de la sisa a la faja
    zs = np.linspace(_TIR_Z[-1], .514, 90)
    s = np.interp(zs, _TIR_Z, _TIR_S)
    for _ in range(12):
        s[1:-1] = (s[:-2] + 2 * s[1:-1] + s[2:]) / 4
    # superficie lisa de la camisa (sin arrugas) y, desde la faja, hacia dentro
    zi = np.maximum(zs, .538)
    rx, cy, ry = (interp(zi, _Z, t).astype(float) for t in (_RX, _CY, _RY))
    th = s / .075
    dx, dy = np.sin(th), -np.cos(th)
    kk = (np.abs(dx) ** 2.3 + np.abs(dy) ** 2.3) ** (-1 / 2.3)
    met = .0026 - .0150 * suave(.545 - zs, 0, .018)
    P = np.stack([dx * kk * rx, dy * kk * ry + cy, zs], 1)
    N = unit(np.stack([dx / rx, dy / ry, 0 * dx], 1))
    P = P + N * met[:, None]
    for _ in range(6):
        P[1:-1] = (P[:-2] + P[1:-1] * 2 + P[2:]) / 4
    ti = correa("Tir", P, N, 0.0118, 0.0036)
    es = []
    for sg in (-1, 1):
        B = np.cross(unit(np.gradient(P, axis=0)), unit(N))
        es.append(P + B * sg * 0.0046 + unit(N) * 0.0017)
    pes = []
    for e in es:
        for i in range(2, len(e) - 3, 4):
            pes.append([e[i], e[i] + unit(N)[i] * 0.0003, e[i + 1] + unit(N)[i + 1] * 0.0003, e[i + 2]])
    hi = T.poner(hebras("hi", pes, 0.00032, lados=5), M["cordel"])
    co, no = T._verts(ti)
    T.pintar(ti, lambda co, no: _color_cuero(co, no, "#4a2f20"))
    T.poner(ti, M["cuero"])
    a = T.juntar("Tir", [ti, hi])
    b = T.reflejar(a, "Tir_D")
    zona(T.juntar("Tirantes", [a, b]), "tronco")


def _color_cuero(co, no, base, s=0):
    r = T.ruido(co, 30, 3, 2 + s)[:, None]
    c = h2(base) * (1 + 0.25 * r)
    g = np.clip(T.ruido(co, 60, 4, 15 + s) * 2.4 - 0.8, 0, 1)[:, None] * 0.4
    return c * (1 - g) + h2("#7f5a3c") * g


# ================================================================== FAJA
FCY, FRX, FRY = -0.0285, 0.0645, 0.0555
NUDO = np.array((.0127, -.0866, .4862))
# vueltas de la faja: (ángulo desde el centro de delante, altura)..., semialto, resalte
_VUELTAS = [
    ([(-3.1416, .533), (-1.4, .5305), (-.6, .5340), (0, .5358), (.8, .5345), (1.4, .5320), (3.1416, .533)], .0078, .0022),
    ([(-3.1416, .524), (-1.5, .5200), (-.9, .5190), (-.6, .5215), (-.1, .5290), (.4, .5325), (.9, .5300), (1.5, .5255), (3.1416, .524)], .0078, .0036),
    ([(-3.1416, .5155), (-1.5, .5150), (-.6, .5130), (-.3, .5130), (.2, .5190), (.7, .5230), (1.3, .5205), (3.1416, .5155)], .0082, .0030),
    ([(-3.1416, .507), (-1.5, .5070), (-.7, .5055), (-.2, .5075), (.24, .5105), (.8, .5135), (1.4, .5120), (3.1416, .507)], .0080, .0014),
    ([(-3.1416, .500), (-1.5, .5120), (-.9, .5120), (-.5, .5065), (-.2, .4985), (.17, .4920), (.45, .4960), (.8, .5025), (1.2, .5085), (1.6, .5100), (3.1416, .500)], .0062, .0056),
    ([(-3.1416, .494), (-1.5, .5015), (-.8, .5015), (-.4, .4965), (.17, .4875), (.5, .4900), (.9, .4950), (1.4, .5005), (3.1416, .494)], .0066, .0034),
    ([(-3.1416, .488), (-1.5, .4925), (-.6, .4890), (.17, .4860), (.5, .4840), (1, .4880), (1.5, .4915), (3.1416, .488)], .0070, .0026),
    ([(-3.1416, .481), (-1.5, .4835), (-.5, .4815), (.17, .4840), (.5, .4790), (1.5, .4825), (3.1416, .481)], .0062, .0012)]


def _alto_faja(th, z):
    """Resalte de la tela sobre la elipse de la cintura."""
    H = np.full(len(th), -.02, np.float32)
    nudo = np.exp(-((th - .17) / .42) ** 2)
    for i, (pts, a, re) in enumerate(_VUELTAS):
        x, y = zip(*pts)
        aa = a * (1 + .10 * np.sin(2 * th + i * 1.7)) * (1 - .30 * nudo * (i > 3))
        k = (z - interp(th, x, y)) / aa
        g = 1.5 * re - .003 + .0105 * np.sqrt(np.maximum(1 - k * k, 0)) - np.maximum(np.abs(k) - 1, 0) * .03
        w = np.maximum(1 - k * k, 0)
        tw = (.9, -.7, .8, -1.0, .5, -.6, .9, -.8)[i]
        s1 = 1 - np.abs(np.sin(1.75 * k + tw * th + i * 1.9))
        s2 = 1 - np.abs(np.sin(3.1 * k - 1.3 * tw * th + i * .7))
        g = g - w * (.0024 * s1 ** 4 + .0008 * s2 ** 5) - .0075 * np.exp(-((th - .17) / .20) ** 2) * (i > 3)
        H = np.maximum(H, g)
    return H


def _cinta(p):
    x, y = p[:, 0], p[:, 1]
    th = np.arctan2(x / FRX, -(y - FCY) / FRY)
    return th, (np.sqrt((x / FRX) ** 2 + ((y - FCY) / FRY) ** 2) - 1) * (FRX + FRY) / 2


def f_faja(p):
    th, ro = _cinta(p)
    z = p[:, 2]
    d = (ro - _alto_faja(th, z)) * .6
    d = np.maximum(d, np.abs(z - .508) - .038)
    alma = np.maximum(ro + .001, np.abs(z - 0.508) - 0.028)
    return np.minimum(d, alma) + T.ruido(p, 60, 2, 4) * 0.0004


def _pinta_faja(co, no):
    c = _color_faja(co, 0, 1.0)
    th, _ = _cinta(co)
    z = co[:, 2]
    H = _alto_faja(th, z)
    for r, a, b in ((.0022, .0016, .62), (.0055, .0040, .50)):
        m = sum(np.maximum(_alto_faja(th + i, z + j), -.004) for i, j in ((0, r), (0, -r), (r / .06, 0), (-r / .06, 0))) / 4 - np.maximum(H, -.004)
        c = c * (1 - b * suave(m, .0001, a))[:, None] * (1 + .24 * suave(-m, .0002, a * .6))[:, None]
    return c


def f_nudo(p):
    q = p - NUDO.astype(np.float32)
    x, y, z = q[:, 0], q[:, 1], q[:, 2]
    d = T.elipsoide(q, (-.0020, .001, 0), (.0168, .0150, .0172))
    # pliegues en meridianos, que entran por arriba y por abajo
    a = np.sqrt(np.maximum(1 - (z / .0185) ** 2, .02))
    w = (x + .0020 + .0030 * np.sin(z * 95)) / (.0168 * a + .0012)
    g = 0
    for c0, an, pr in ((-.60, .085, .0026), (-.18, .085, .0032), (.24, .075, .0026), (-.39, .05, .0008), (.03, .05, .0008)):
        g = np.maximum(g, pr * np.exp(-((w - c0) / an) ** 2))
    d = d + g * suave(-y, -.004, .004)
    # el cabo que da la vuelta por su derecha
    c, s, th = tubo_s(q, [(.000, .004, .0165), (.0095, -.0060, .0150), (.0160, -.0085, .0050), (.0155, -.0080, -.0080), (.0100, -.0010, -.0180)],
                      [.0042, .0050, .0052, .0050, .0045], lambda c: (0, -1, 0))
    c = c + .0014 * (1 - np.abs(np.sin(th * 1.6 + .6))) ** 4
    return np.minimum(d, c) + T.ruido(p, 70, 2, 9) * 0.0004


def _color_faja(co, s=0, k=1.0):
    """Granate con trama gastada y raspones finos (la misma tela en faja, nudo y caídas)."""
    r = T.ruido(co, 26, 3, 5 + s)[:, None]
    c = h2(GRANATE) * k * (1 + 0.10 * r)
    ras = np.maximum(T.surcos(co, 105, 40 + s), .8 * T.surcos(co, 150, 60 + s)) * suave(T.ruido(co, 38, 2, 31 + s), -.25, .35)
    m = (ras * .55)[:, None]
    return c * (1 - m) + h2("#a8625c") * m


def hacer_faja():
    M = mats()
    fa = T.malla_sdf("Faja", f_faja, (-0.095, -0.115, 0.462), (0.095, 0.055, 0.555), voxel=0.0011, suavizar=2)
    nu = T.malla_sdf("nudo", f_nudo, NUDO - .034, NUDO + .034, voxel=0.0008, suavizar=2)
    T.pintar(fa, _pinta_faja)
    T.pintar(nu, lambda co, no: relieve_pintado(f_nudo, co, no, _color_faja(co, 1, 1.08), .0024, (.60, .50, .52), .24))
    T.poner(fa, M["faja"])
    T.poner(nu, M["faja"])
    zona(fa, "cadera")
    nu.name = nu.data.name = "Nudo_faja"
    zona(nu, "cadera")
    q = 2 if RAPIDO else 1

    def onda_pliegue(u, s, nf, fase):
        """Lomos anchos y redondos con valles blandos que se abren al bajar."""
        uu = u + .060 * np.sin(2 * np.pi * u + fase * 3) + .018 * np.sin(s * 22 + fase + 4 * u)
        return (np.sqrt(np.sin(np.pi * nf * uu + fase) ** 2 + .05) - .2236) / .801

    def caida(x0, x1, w0, w1, y_z, z0, nf, fase, prof, signo, sep, curva):
        zs, ys = zip(*y_z)

        def f(u, s, dx):
            z = z0 - s
            k = suave(s, 0, .16)
            t = 2 * u - 1
            w = w0 + (w1 - w0) * k
            x = x0 + (x1 - x0) * suave(s, 0, .2) + t * w / 2 + dx + .0014 * np.sin(s * 30 + fase)
            on = onda_pliegue(u, s, nf, fase)
            x = x + .0009 * onda1(s + u * .03, int(fase * 100), 70) * suave(s, .15, .2)
            y = interp(z, zs[::-1], ys[::-1]) + signo * ((sep + .003) * suave(s, -.004, .030) - .003 + prof * (.4 + .6 * suave(s, 0, .03)) * (1 - .45 * k) * (on - .7)
                                                         - curva * t ** 2 * (.5 + .5 * k) + .0010 * np.sin(s * 45 + u * 6))
            return np.stack([x, y, z], 1)
        return f

    def tinta(fn, s, k, nf, fase, x0, x1, w0, w1, z0):
        """Color de la tela con los valles de los pliegues en sombra."""
        def c(co):
            sl = z0 - co[:, 2]
            w = w0 + (w1 - w0) * suave(sl, 0, .16)
            u = np.clip((co[:, 0] - x0 - (x1 - x0) * suave(sl, 0, .2)) / w + .5, 0, 1)
            on = onda_pliegue(u, sl, nf, fase)
            b = _color_faja(co, s, k) * (1 - .42 * suave(1 - on, .30, .95) * (1 - .50 * suave(sl, .05, .17)))[:, None] * (1 + .10 * suave(on, .8, 1))[:, None]
            return b * (.80 + .20 * suave(sl, .0, .03))[:, None]
        return c

    CORTOS = [(.04, .070, .188, .001), (.14, .065, .202, .001), (.26, .080, .222, .001), (.39, .070, .216, -.001), (.52, .085, .240, .001),
              (.66, .075, .220, 0), (.79, .080, .214, -.001), (.95, .070, .194, -.001)]
    LARGOS = [(.07, .10, .206, .001), (.24, .10, .234, .001), (.38, .08, .252, 0), (.52, .100, .274, 0), (.68, .08, .246, -.001), (.88, .11, .216, -.001)]

    def panos(nombre, yz, signo, x0, x1, xb, s, inv, sep, prof, curva):
        """Un paño ancho y casi entero, y otro detrás algo más largo que asoma entre sus rotos."""
        a = (x0, x1, .041, .060)
        b = (x0 - .001, xb, .032, .044)
        z0 = .484
        o1 = pano_jirones("a", caida(*a, yz, z0, 3, .5, prof, signo, sep, curva), 220 // q, 56 // q, lambda u: .160 + .026 * np.sin(np.pi * np.clip(u, 0, 1)) + .005 * np.cos(u * 9 + 1), CORTOS, .0024, s,
                          tinta(None, 2, 1.06, 3, .5, *a, z0), invertir=inv, deshilado=.7, vc=.62)
        o2 = pano_jirones("b", caida(*b, yz, z0, 2, 1.4, prof * .5, signo, .0004, curva * .7), 160 // q, 56 // q, lambda u: .182 + .034 * np.sin(np.pi * np.clip(u, 0, 1)), LARGOS, .0022, s + 9,
                          tinta(None, 4, .84, 2, 1.4, *b, z0), invertir=inv, deshilado=.7, vc=.62)
        return T.poner(zona(T.juntar(nombre, [o1, o2]), "cadera"), M["faja"])

    yz = [(.49, -.076), (.475, -.0835), (.45, -.0890), (.40, -.0905), (.35, -.0925), (.28, -.0920), (.19, -.0880)]
    # por detrás, ceñida: faja, faldón y pantalón (piernas.blend: .033 a z .48, .043 a .44, .047 a .40) y de ahí a plomo
    yb = [(.49, .030), (.475, .0355), (.46, .0395), (.44, .0440), (.42, .0465), (.40, .0478), (.375, .0455), (.34, .0345), (.31, .0280), (.27, .0255), (.19, .0235)]
    de = panos("Caida_delante", yz, -1, .0135, .0127, .0085, 3, True, .0075, .0085, .0240)
    at = panos("Caida_detras", yb, 1, -.002, -.002, -.003, 23, False, .0040, .0060, .0035)
    # algún hilo suelto en las puntas
    rnd = np.random.RandomState(4)
    for nom, ob in (("Hebras_delante", de), ("Hebras_detras", at)):
        co, _ = T._verts(ob)
        n = 26
        k = rnd.choice(np.where(co[:, 2] < 0.285)[0], n)
        P = co[k].astype(float)
        L = rnd.uniform(.003, .007, n)
        s = np.linspace(0, 1, 5)
        dr = unit(np.stack([rnd.normal(0, .10, n), rnd.normal(0, .06, n), -np.ones(n)], 1))
        ej = P[:, None] + dr[:, None] * (L[:, None] * (s[None] - .15))[..., None]
        o = hebras(nom, ej, .00042 * np.array([1.1, 1, 1, .8, .4]), 5, h2(GRANATE) * rnd.uniform(.9, 1.3, (n, 1)))
        zona(T.poner(o, M["fleco"]), "cadera")


# ================================================================== BRAZOS
# nudillo, falange media, distal, punta (lado izquierdo, +X)
# medidas del recorte de lado (Y, Z) y del de frente (X, Z)
DEDOS = {
    "indice": ([(.2160, -.0390, .3680), (.2132, -.0390, .3340), (.2050, -.0350, .3140), (.1965, -.0312, .3030)], 1.00),
    "medio": ([(.2215, -.0213, .3660), (.2186, -.0190, .3305), (.2095, -.0152, .3108), (.2000, -.0122, .3005)], 1.04),
    "anular": ([(.2205, -.0052, .3655), (.2165, -.0010, .3345), (.2056, .0008, .3165), (.1945, .0022, .3075)], 1.00),
    "menique": ([(.2155, .0085, .3700), (.2105, .0130, .3450), (.2010, .0145, .3300), (.1905, .0152, .3205)], 0.92),
}
PULGAR = [(.1995, -.0200, .4120), (.1862, -.0400, .3850), (.1822, -.0475, .3580), (.1806, -.0488, .3415)]


def _yz(u, v):
    """Pixel del recorte ampliado de la mano (lado, x8) a plano (Y, Z)."""
    return (0.0, u * .00015625 - .07125, .45 - v * .00015625)


# tendones y venas del dorso: (trazo, ancho, alto)
_DORSO = [([(205, 490), (232, 455), (252, 420), (285, 310), (316, 215), (326, 100)], .0017, .0023),
          ([(320, 500), (322, 420), (324, 335), (345, 230), (370, 170), (372, 90)], .0016, .0021),
          ([(415, 505), (402, 450), (395, 390), (394, 300), (378, 215), (350, 165)], .0017, .0024),
          ([(428, 445), (442, 370), (440, 250), (436, 170), (438, 90)], .0018, .0021),
          ([(508, 475), (468, 400), (442, 325)], .0016, .0020),
          ([(500, 440), (490, 350), (470, 230)], .0018, .0013),
          ([(323, 352), (336, 342), (362, 316), (386, 284), (394, 262)], .0010, .0013),
          ([(322, 470), (344, 446), (374, 410), (396, 372)], .0010, .0012)]


def dorso(p):
    """Altura (0-1 aprox. x .0024) de tendones y venas sobre el dorso."""
    r = np.zeros(len(p), np.float32)
    m = np.where((p[:, 0] > .204) & (p[:, 2] > .364) & (p[:, 2] < .445))[0]
    if len(m) == 0:
        return r
    q = p[m].copy()
    x = q[:, 0].copy()
    q[:, 0] = 0
    t = np.zeros(len(m), np.float32)
    for tr, an, al in _DORSO:
        t = np.maximum(t, cresta(q, [_yz(*k) for k in tr], an * 1.45, al * .92, an > .0013))
    r[m] = t * suave(x, .2050, .2120)
    return r


def cadena(p, pts, radios, k=0.0025):
    """Conos redondeados encadenados."""
    d = None
    for i in range(len(pts) - 1):
        c = T.capsula(p, pts[i], pts[i + 1], radios[i], radios[i + 1])
        d = c if d is None else T.union_s(d, c, k)
    return d


def _base_una(D, F, dorso):
    """Ejes en la punta: (a lo largo, ancho, normal del dorso)."""
    t = unit(np.asarray(F, float) - np.asarray(D, float))
    n = np.asarray(dorso, float)
    n = unit(n - t * (n @ t))
    return np.stack([t, np.cross(n, t), n]).astype(np.float32)


def _unas():
    r = []
    for nom, (P, e) in DEDOS.items():
        r.append((np.array(P[2]), np.array(P[3]), (0.75, 0, -0.55), e * 0.0058))
    r.append((np.array(PULGAR[2]), np.array(PULGAR[3]), (-0.10, -1, 0.0), 0.0074))
    return r


def _borde_una(p, u):
    """Distancia (aprox.) al contorno de la uña en su plano y máscara del lado del dorso."""
    D, F, dor, an = u
    B = _base_una(D, F, dor)
    q = (p - np.asarray(F, np.float32)) @ B.T
    a, b = an * .80, an * .62
    x, y = q[:, 0] + an * (.18 if an > .007 else .42), q[:, 1]
    e = ((np.abs(x / a) ** 2.6 + np.abs(y / b) ** 2.6) ** (1 / 2.6) - 1) * b
    return e, suave(q[:, 2], .0012, .0030)


def elip_base(p, c, B, radios):
    q = (p - np.asarray(c, np.float32)) @ B.T
    return T.elipsoide(q, (0, 0, 0), radios)


def f_brazo(p):
    # antebrazo
    l = local(p, _MA)
    h = l[:, 2]
    r1 = interp(h, [-.03, 0, .03, .07, .11, .128, .15], [.020, .0205, .0205, .0185, .0150, .0138, .0090])
    r2 = interp(h, [-.03, 0, .03, .07, .11, .128, .15], [.018, .0185, .0185, .0165, .0126, .0103, .0035])
    d = (np.sqrt((l[:, 0] / r1) ** 2 + (l[:, 1] / r2) ** 2) - 1) * r2
    d = T.inter_s(d, np.maximum(-h - 0.02, h - 0.146), .008)
    # tendones del antebrazo
    for a, al in ((.2, .0016), (-.9, .0020), (1.3, .0018), (2.4, .0018), (-2.1, .0016), (3.4, .0014)):
        ln = np.stack([np.cos(a + np.linspace(0, .5, 5)) * .0195, np.sin(a + np.linspace(0, .5, 5)) * .0175, np.linspace(-.01, .10, 5)], 1)
        d = d - cresta(l, ln, .0040, al * 1.3, False)
    # metacarpos: abanico que se abre desde la muñeca
    mano = None
    base = {"indice": (.2050, -.0230, .4240), "medio": (.2070, -.0150, .4250), "anular": (.2070, -.0070, .4250), "menique": (.2045, .0000, .4220)}
    for nom, (P, e) in DEDOS.items():
        m = T.capsula(p, base[nom], np.array(P[0]) + (-.0035, 0, .003), .0084, .0078 * e)
        mano = m if mano is None else T.union_s(mano, m, .010)
    mano = T.union_s(mano, T.elipsoide(p, (.2080, -.0170, .3930), (.0100, .0215, .0290), (0, -6, 0)), .007)
    mano = T.union_s(mano, T.elipsoide(p, (.2030, .0040, .3935), (.0098, .0085, .0225), (0, -6, 0)), .005)  # borde de la palma
    mano = T.union_s(mano, T.capsula(p, (.1990, -.0190, .4140), (.1890, -.0360, .3920), .0116, .0110), .008)  # base del pulgar
    d = T.union_s(d, mano, .012)
    # piel que une pulgar e índice
    d = T.union_s(d, T.capsula(p, (.1960, -.0360, .3910), (.2110, -.0375, .3810), .0040, .0052), .005)
    # dedos: finos entre nudillos
    ded = None
    for nom, (P, e) in DEDOS.items():
        P = [np.array(x) for x in P]
        K, A, B, F = P
        pts = [K, K * .5 + A * .5, A, A * .5 + B * .5, B, B * .35 + F * .65, F]
        rad = np.array([.0079, .0060, .0070, .0055, .0063, .0058, .0046]) * e
        c = cadena(p, pts, rad, .0030)
        for J, S, pr, g in ((A, K, B - K, 1.0), (B, A, F - A, .85)):
            t = unit(pr).astype(np.float32)
            nd = np.array((.8, 0, -.3)) - t * float(np.array((.8, 0, -.3)) @ t)
            nd = unit(nd)
            c = T.union_s(c, T.elipsoide(p, J + nd * .0024 * e, np.array((.0058, .0060, .0070)) * e * g), .0035)  # nudillo
            q = p - J.astype(np.float32)
            hh = q @ t
            dor = np.clip((q @ nd.astype(np.float32)) / .004, 0, 1)
            c = c + .0006 * dor * np.exp(-(hh / .0042) ** 2) * (np.cos(hh * 2600) * .5 + .5)
            pal = np.clip(-(q @ nd.astype(np.float32)) / .004, 0, 1)
            c = c + .0011 * pal * np.exp(-(hh / .0011) ** 2)  # pliegue por dentro
        ded = c if ded is None else np.minimum(ded, c)
    d = T.union_s(d, ded, .0045)
    pu = [np.array(x) for x in PULGAR]
    pul = cadena(p, [pu[0], pu[1], pu[1] * .5 + pu[2] * .5, pu[2], pu[2] * .4 + pu[3] * .6, pu[3]], [.0110, .0098, .0076, .0085, .0082, .0066], .0035)
    tp = unit(pu[3] - pu[1]).astype(np.float32)
    for J, am in ((pu[1], .0009), (pu[2], .0011)):
        hh = (p - J.astype(np.float32)) @ tp
        pul = pul + am * np.exp(-(hh / .0045) ** 2) * (np.cos(hh * 2300) * .5 + .5) * np.clip(-(p[:, 1] - J[1]) / .005, 0, 1)
    d = T.union_s(d, pul, .005)
    # dentro del brazal la carne se queda por debajo del cuero
    lim = (np.sqrt((l[:, 0] / .0170) ** 2 + (l[:, 1] / .0148) ** 2) - 1) * .0148
    d = np.where((h > .056) & (h < .106), np.maximum(d, lim), d)
    # nudillos grandes, tendones y venas
    for nom, (P, e) in DEDOS.items():
        K = np.array(P[0])
        d = T.union_s(d, T.elipsoide(p, K + (.0030, 0, .0005), (.0068 * e, .0066 * e, .0080 * e)), .0030)
    d = d - dorso(p)
    # líneas de la palma y pliegues del pulgar
    d = d + cresta(p, [(.1985, -.030, .405), (.1945, -.020, .392), (.1970, -.012, .378)], .0016, .0018)
    d = d + cresta(p, [(.1990, .010, .385), (.1960, -.005, .381), (.2010, -.028, .374)], .0015, .0015)
    # uñas: placa que sigue la yema, con su surco alrededor
    for u in _unas():
        e, dor = _borde_una(p, u)
        d = d - .0006 * suave(-e, -.0002, .0010) * dor + .0002 * np.exp(-((e - .0004) / .0006) ** 2) * dor
    return d + T.surcos(p, 38, 3) * .0004


def _color_piel(co, no):
    b = np.tile(h2(PIEL), (len(co), 1))

    def mez(b, col, m):
        m = np.clip(m, 0, 1)[:, None]
        return b * (1 - m) + h2(col) * m

    b = b * (1 + .07 * T.ruido(co, 30, 3, 2)[:, None])
    b = mez(b, "#7c7230", np.clip(T.ruido(co, 40, 2, 8) * 1.5 - .5, 0, 1) * .35)
    # huecos entre tendones verdes; tendones, venas y nudillos amarillo claro
    m = suave(co[:, 0], .205, .213) * suave(co[:, 2], .366, .378) * (1 - suave(co[:, 2], .428, .440))
    t = dorso(co) / .0022
    b = mez(b, "#847838", m * (1 - np.clip(t * 1.3, 0, 1)) * .38)
    b = mez(b, "#d6be7a", np.clip(t, 0, 1) * .55)
    for nom, (P, e) in DEDOS.items():
        for J, r, f in ((P[0], .0105, .60), (P[1], .0085, .55), (P[2], .0075, .40)):
            q = np.array(J, np.float32) + np.array((.006, 0, -.001), np.float32)
            b = mez(b, "#cfb766", f * np.exp(-(T._norma(co - q) / r) ** 3))
        A, B = np.array(P[0]), np.array(P[1])
        q = (A * .5 + B * .5).astype(np.float32)
        b = mez(b, "#8a7d34", .30 * np.exp(-(T._norma(co - q) / .0085) ** 4))
        b = mez(b, "#a8804a", .35 * np.exp(-(T._norma(co - np.array(P[3], np.float32)) / .009) ** 4))
    b = mez(b, "#a8804a", .35 * np.exp(-(T._norma(co - np.array(PULGAR[3], np.float32)) / .010) ** 4))
    b = mez(b, "#4d4a1c", .55 * suave(co[:, 2], .520, .545))
    for i, u in enumerate(_unas()):
        e, dor = _borde_una(co, u)
        b = mez(b, "#c79a70" if i == 4 else "#b8945f", suave(-e, -.0003, .0006) * dor * .85)
        b = mez(b, "#8d7636", np.exp(-((e - .0005) / .0007) ** 2) * dor * .35)
    return b


PIEL = "#b99f55"


def f_brazal(p):
    l = local(p, _MA)
    h = l[:, 2]
    A, B = HB0, HB1
    r1 = interp(h, [A - .01, A, A + .035, B - .02, B, B + .01], [.0232, .0232, .0218, .0200, .0196, .0196])
    r2 = interp(h, [A - .01, A, A + .035, B - .02, B, B + .01], [.0212, .0212, .0198, .0178, .0174, .0174])
    e = np.sqrt((l[:, 0] / r1) ** 2 + (l[:, 1] / r2) ** 2)
    d = (e - 1) * r2
    # labios de los bordes
    d = d - .0020 * np.exp(-((h - A - .002) / .0030) ** 2) - .0022 * np.exp(-((h - B + .002) / .0032) ** 2)
    th = np.arctan2(l[:, 1], l[:, 0])
    on = .0014 * np.sin(2 * th + 1) + .0008 * np.sin(5 * th)
    d = T.inter_s(d, np.maximum(A + on - h, h - B - on), .0028)
    hueco = np.minimum((e - .74) * r2, 1)
    d = T.resta_s(d, np.maximum(hueco, -np.maximum(A + .005 - h, h - B + .005)), .0014)
    # costura larga por la cara de dentro y golpes
    d = d + .0016 * np.exp(-((th + 1.2) * .021 / .0012) ** 2)
    d = d + T.surcos(p, 45, 4) * .0009 + T.ruido(p, 34, 2, 6) * .0011
    return d


HB0, HB1 = .046, .118
_CORREAS = [(.0580, .0150, .0238, .0218), (.1010, .0140, .0216, .0194)]  # altura, ancho, radios


def _ring(h, r1, r2, ang, extra=0.0):
    R, o = _MA
    ang = np.asarray(ang, float)
    loc = np.stack([np.cos(ang) * (r1 + extra), np.sin(ang) * (r2 + extra), np.broadcast_to(h, ang.shape)], 1)
    n = unit(np.stack([np.cos(ang) / r1, np.sin(ang) / r2, 0 * ang], 1))
    return loc @ R + o, n @ R


def ang_fuera():
    """Ángulo de la sección que mira a +X y un poco hacia delante (donde van las hebillas)."""
    R, o = _MA
    d = R @ np.array((1.0, -0.12, 0.0))
    return math.atan2(d[1], d[0])


def hacer_brazos():
    M = mats()
    ob = T.malla_sdf("Antebrazo_I", lambda p: np.maximum(f_brazo(p), .452 - p[:, 2]), (0.115, -0.04, 0.445), (0.225, 0.045, 0.590), voxel=0.0010)
    ma = T.malla_sdf("Mano_I", lambda p: np.maximum(f_brazo(p), p[:, 2] - .462), (0.160, -0.075, 0.280), (0.250, 0.045, 0.470), voxel=0.00088)

    def piel(co, no):
        a = _color_piel(co, no)
        c = relieve_pintado(f_brazo, co, no, a, .0045, (.60, .57, .40), .16)
        c = relieve_pintado(f_brazo, co, no, c, .0016, (.58, .54, .38), .10)
        k = (.65 * suave(co[:, 0], .208, .216) * suave(co[:, 2], .372, .384) * (1 - suave(co[:, 2], .43, .445)))[:, None]
        return c * (1 - k) + a * k  # en el dorso mandan los tendones pintados

    for o, z in ((ob, "brazo_I"), (ma, "mano_I")):
        T.poner(T.pintar(o, piel), M["piel"])
        zona(o, z)
    br = T.malla_sdf("cuerpo", f_brazal, (0.13, -0.05, 0.415), (0.24, 0.05, 0.535), voxel=0.0010)

    def cue(co, no):
        c = relieve_pintado(f_brazal, co, no, _color_cuero(co, no, "#4a2e22", 3), .003, (.5, .45, .42), .35)
        h = local(co, _MA)[:, 2]
        k = np.exp(-((h - HB0) / .0022) ** 2) + np.exp(-((h - HB1) / .0024) ** 2)
        k = np.clip(k * (0.55 + 0.8 * T.ruido(co, 70, 2, 3)), 0, .8)[:, None]
        return c * (1 - k) + h2("#8a5a30") * k

    T.poner(T.pintar(br, cue), M["cuero"])
    piezas = [br]
    heb = []
    a0 = ang_fuera()
    for i, (h, an, r1, r2) in enumerate(_CORREAS):
        ang = np.linspace(0, 2 * math.pi, 140, endpoint=False)
        P, N = _ring(h + .0012 * np.sin(ang + i), r1, r2, ang)
        c1 = correa("co", P, N, an, .0040, cerrada=True, lados=20)
        # punta de la correa que pasa por la hebilla
        s = np.linspace(a0 - .35, a0 + 1.15, 40)
        P, N = _ring(h - .0006, r1, r2, s, .0032)
        w = an * .86 * np.clip((1 - np.linspace(0, 1, 40) ** 8), .35, 1)
        c2 = correa("pu", P, N, w, .0032, lados=20)
        for o in (c1, c2):
            T.pintar(o, lambda co, no, h=h, an=an: _canto(co, no, h, an))
            T.poner(o, M["cuero"])
            piezas.append(o)
        # pasador
        P, N = _ring(h + np.linspace(-.5, .5, 12) * an * 1.08, r1, r2, np.full(12, a0 + .72), .0046)
        ps = correa("pas", P, N, .0052, .0026, lados=16)
        T.poner(T.pintar(ps, lambda co, no: _color_cuero(co, no, "#5a3624", 7)), M["cuero"])
        piezas.append(ps)
        # hebilla
        C0, N0 = _ring(h, r1, r2, np.array([a0]), .0038)
        n = N0[0]
        eje = _MA[0][2].astype(float)
        t = np.cross(eje, n)
        Bq = np.stack([t, eje, n]).astype(np.float32)
        me = np.array((.0078, an * .5 + .0017), np.float32)
        cc = C0[0].astype(np.float32)

        def f_h(p, Bq=Bq, me=me, cc=cc):
            q = (p - cc) @ Bq.T
            zz = q[:, 2] + q[:, 0] ** 2 * 14  # sigue la curva del brazo
            q2 = np.stack([q[:, 0], q[:, 1], zz], 1)
            f = T.caja(q2, (0, 0, 0), (me[0], me[1], .0012), .0010)
            v = T.caja(q2, (0, 0, 0), (me[0] - .0021, me[1] - .0021, .01), .0012)
            f = T.resta_s(f, v, .0009)
            pin = T.capsula(q2, (-me[0] + .0010, 0, .0010), (me[0] + .0004, 0, .0014), .0009, .0007)
            return np.minimum(f, pin) + T.ruido(p, 150, 2, 3) * .0003

        heb.append(T.malla_sdf("heb", f_h, cc - .02, cc + .02, voxel=.0005))
    # puntadas de la costura interior del brazal
    ej = []
    for hh in np.linspace(HB0 + .024, HB1 - .026, 5):
        P, N = _ring(hh, .0212, .0190, np.linspace(-1.2 - .16, -1.2 + .16, 5))
        ej.append(P + N * np.array([-.0004, .0014, .0018, .0014, -.0004])[:, None])
    pt = T.poner(hebras("pt", ej, .0010, lados=6), M["cordel"])
    zona(T.juntar("Brazal_I", piezas + [pt]), "brazo_I")
    zona(T.poner(T.juntar("Hebillas_I", heb), M["laton"]), "brazo_I")
    for n in ("Antebrazo_I", "Mano_I", "Brazal_I", "Hebillas_I"):
        o = bpy.data.objects[n]
        zona(T.reflejar(o, n[:-1] + "D"), o["zona"][:-1] + "D")


def _canto(co, no, h, an):
    c = _color_cuero(co, no, "#553425", 9)
    d = np.abs(local(co, _MA)[:, 2] - h) / (an * .5)
    k = np.clip(suave(d, .78, 1.0) * (.5 + .9 * T.ruido(co, 80, 2, 4)), 0, .75)[:, None]
    return c * (1 - k) + h2("#94602f") * k


# ================================================================== guardar, montar, ver
def guardar_trozo(n):
    os.makedirs(TMP, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(TMP, n + ".blend"), copy=True, compress=False)
    tot = sum(len(o.data.polygons) for o in bpy.data.collections["t_" + n].objects)
    print("TROZO %s: %d objetos, %d caras" % (n, len(bpy.data.collections["t_" + n].objects), tot), flush=True)


def cargar_trozos(lista, col=None):
    for n in lista:
        ruta = os.path.join(TMP, n + ".blend")
        if not os.path.exists(ruta):
            print("AVISO falta", ruta)
            continue
        with bpy.data.libraries.load(ruta, link=False) as (de, a):
            a.collections = ["t_" + n]
        for c in a.collections:
            if col is None:
                bpy.context.scene.collection.children.link(c)
            else:
                for o in list(c.objects):
                    col.objects.link(o)
                    c.objects.unlink(o)
                bpy.data.collections.remove(c)
    # un solo material por nombre
    for m in list(bpy.data.materials):
        b = m.name.split(".")[0]
        if b != m.name and b in bpy.data.materials:
            m.user_remap(bpy.data.materials[b])
            bpy.data.materials.remove(m)


def montar():
    T.nueva()
    col = T.coleccion("torso")
    cargar_trozos(TROZOS, col)
    for o in col.objects:
        if "zona" not in o:
            print("AVISO sin zona:", o.name)
        if "pelusa" not in o:
            r = T.revisar(o, False)
            if r[0] or r[1] or r[2] <= 0:
                print("REVISAR", o.name, r)
        print("OBJ %-22s %-9s %8d caras" % (o.name, o.get("zona"), len(o.data.polygons)))
    T.guardar_parte("torso")


def ver(vistas):
    esc, mue = (2, 10) if RAPIDO else (3, 32)
    T.nueva()
    solo = [q[5:].split(",") for q in QUE if q.startswith("solo=")]
    cargar_trozos(solo[0] if solo else TROZOS)
    if "todo" in QUE:
        T.cargar_partes(["cabeza", "piernas", "gorro"])
    elif not solo or "camisa" in solo[0]:
        cu = T.tubo("_cuello", [(0, -.012, .62), (0, -.012, .69), (0, -.020, .76)], [.040, .032, .030], lados=32)
        T.poner(cu, T.material("piel_cuello", "piel", PIEL))
    suf = "_r" if RAPIDO else ""
    libres = {"34i": (40, 10), "34d": (-40, 10), "34t": (140, 15), "alto": (40, 40), "alto_d": (-40, 40), "alto_t": (150, 40),
              "cenital": (0, 80), "izq": (90, 5), "der": (-90, 5)}
    for v in vistas:
        if v in T.VISTAS:
            T.comparar(v, "torso_%s%s" % (v, suf), escala=esc, muestras=mue)
        elif v in libres:
            T.render_libre((0, -.01, .53), libres[v][0], libres[v][1], .52, 900, 1000, "torso_%s%s" % (v, suf), escala=esc / 3, muestras=mue)
        elif v.startswith("mano"):
            az = float(v[4:] or 20)
            T.render_libre((.2, -.01, .38), az, 5, .24, 900, 1000, "torso_%s%s" % (v, suf), escala=esc / 3, muestras=mue)
        elif v.startswith("z"):  # z<az>_<el>_<x>_<y>_<z>_<ancho>: primer plano (coordenadas en milésimas)
            a = [float(x) for x in v[1:].split("_")]
            T.render_libre((a[2] / 1000, a[3] / 1000, a[4] / 1000), a[0], a[1], a[5] / 1000, 1000, 900, "torso_zoom_%s%s" % (v, suf),
                           escala=esc / 3, muestras=mue)


if __name__ == "__main__":
    for t in TROZOS:
        if t in QUE:
            with T.cronometro("TOTAL " + t):
                T.nueva()
                T.coleccion("t_" + t)
                {"capa": hacer_capa, "capucha": hacer_capucha, "camisa": hacer_camisa, "faja": hacer_faja, "brazos": hacer_brazos}[t]()
                guardar_trozo(t)
    if "montar" in QUE:
        with T.cronometro("TOTAL montar"):
            montar()
    if "ver" in QUE:
        with T.cronometro("TOTAL ver"):
            ver(QUE[QUE.index("ver") + 1].split(","))
