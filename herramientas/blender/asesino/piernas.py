# -*- coding: utf-8 -*-
"""Cadera y piernas del asesino: pantalón, faldón, fundas con mangos, correas, vendas y zapatos.
  lanzar.ps1 herramientas\\blender\\asesino\\piernas.py -Argumentos "<trozo...> [montar] [ver [vista...]] [rapido]"
Trozos (cada uno se guarda en partes/tmp/piernas/<trozo>.blend): pantalon faldon funda vendas zapato
montar: los junta, refleja el lado derecho y guarda partes/piernas.blend.  todo: los cinco y montar.
ver: capturas pier_*; vistas: cadera cadera_espalda piernas piernas_lado lado hoja camara funda zapato
Se modela el lado izquierdo (+X). theta: 0 = delante, 90 = +X, 180 = detrás."""
import os
import sys
import math
import numpy as np
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T  # noqa: E402

C = T.COLORES
TMP = os.path.join(T.PARTES, "tmp", "piernas")
QUE = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RAPIDO = "rapido" in QUE
QUE = [q for q in QUE if q != "rapido"]
if RAPIDO:
    T.CALIDAD = 2.0
ESC, MUE = (2, 12) if RAPIDO else (3, 40)

PARDO, PARDO_CLARO, PARDO_OSC = "#5e4431", "#97745a", "#2c1d15"
FALDA, FALDA_CLARA, FALDA_OSC = "#56493a", "#8a7350", "#261e16"
CUERO_F, CUERO_CLARO = "#4a2c20", "#b07a3e"
VENDA, VENDA_OSC = "#c4a078", "#6d5033"
ZAPATO, ZAPATO_CLARO = "#503628", "#96704c"
OCRE, ORO = "#b0803f", "#a8773a"


# ------------------------------------------------------------------ utilidades
def tabla(z, filas):
    """filas [(z, a, b, ...)] -> columnas interpoladas con suavidad (cúbica monótona)."""
    F = np.array(sorted(filas), np.float64)
    x, Y = F[:, 0], F[:, 1:]
    h = np.diff(x)
    s = np.diff(Y, axis=0) / h[:, None]
    m = np.zeros_like(Y)
    m[1:-1] = np.where(s[:-1] * s[1:] > 0, 2 * s[:-1] * s[1:] / np.where(s[:-1] + s[1:] == 0, 1, s[:-1] + s[1:]), 0)
    m[0], m[-1] = s[0], s[-1]
    zz = np.clip(z, x[0], x[-1])
    i = np.clip(np.searchsorted(x, zz) - 1, 0, len(x) - 2)
    t = ((zz - x[i]) / h[i])[:, None]
    hh = h[i][:, None]
    r = ((2 * t ** 3 - 3 * t ** 2 + 1) * Y[i] + (t ** 3 - 2 * t ** 2 + t) * hh * m[i]
         + (-2 * t ** 3 + 3 * t ** 2) * Y[i + 1] + (t ** 3 - t ** 2) * hh * m[i + 1])
    return [r[:, k].astype(np.float32) for k in range(r.shape[1])]


def elipse2(x, y, rx, ry):
    k0 = np.sqrt((x / rx) ** 2 + (y / ry) ** 2)
    k1 = np.sqrt((x / rx ** 2) ** 2 + (y / ry ** 2) ** 2)
    return np.where(k1 > 1e-5, k0 * (k0 - 1) / np.maximum(k1, 1e-5), -np.minimum(rx, ry))


def paso(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def dist_curva(co, pts, seg=8, tope=0.03):
    """Distancia de cada punto a una curva (Catmull) y parámetro 0-1 a lo largo. Lejos de la curva: tope."""
    P, _ = T.catmull(pts, seg)
    P = P.astype(np.float32)
    d = np.full(len(co), tope, np.float32)
    u = np.zeros(len(co), np.float32)
    m = np.where(((co > P.min(0) - tope) & (co < P.max(0) + tope)).all(axis=1))[0]
    q = co[m]
    dm, um = np.full(len(m), tope, np.float32), np.zeros(len(m), np.float32)
    for i in range(len(P) - 1):
        ba = P[i + 1] - P[i]
        l2 = float(ba @ ba)
        if l2 < 1e-14:
            continue
        h = np.clip(((q - P[i]) @ ba) / l2, 0, 1)
        r = q - P[i] - ba[None, :] * h[:, None]
        di = np.sqrt((r * r).sum(1))
        k = di < dm
        dm[k], um[k] = di[k], (i + h[k]) / (len(P) - 1)
    d[m], u[m] = dm, um
    return d, u


def aristas(ob):
    me = ob.data
    e = np.empty(len(me.edges) * 2, np.int32)
    me.edges.foreach_get("vertices", e)
    return e.reshape(-1, 2)


def suave_malla(v, e, pasos, lam=0.6):
    n = len(v)
    g = np.maximum(np.bincount(e[:, 0], minlength=n) + np.bincount(e[:, 1], minlength=n), 1)
    v = v.astype(np.float64)
    if v.ndim == 1:
        v = v[:, None]
    for _ in range(pasos):
        s = np.stack([np.bincount(e[:, 0], v[e[:, 1], c], n) + np.bincount(e[:, 1], v[e[:, 0], c], n)
                      for c in range(v.shape[1])], axis=1)
        v = v + lam * (s / g[:, None] - v)
    return v


def relieve(ob, pasos=24):
    """[-1,1] aprox: + en cantos y crestas, - en huecos (a la escala que alisan `pasos`)."""
    co, no = T._verts(ob)
    e = aristas(ob)
    d = ((co - suave_malla(co, e, pasos)) * no).sum(1)
    return np.clip(d / max(np.percentile(np.abs(d), 96), 1e-7), -1, 1).astype(np.float32)


def desplazar(ob, fn):
    """fn(co, no) -> altura a lo largo de la normal."""
    co, no = T._verts(ob)
    v = co + no * np.asarray(fn(co, no), np.float32)[:, None]
    ob.data.vertices.foreach_set("co", v.astype(np.float32).ravel())
    ob.data.update()
    T._BVH.clear()
    return ob


def mez(a, b, f):
    f = np.clip(f, 0, 1)[:, None]
    a = T.hex_rgb(a)[None, :] if isinstance(a, str) else a
    b = T.hex_rgb(b)[None, :] if isinstance(b, str) else b
    return a * (1 - f) + b * f


def pinta(ob, color):
    return T.pintar(ob, lambda co, no: np.broadcast_to(color, (len(co), 3)))


def gastar(ob, base, claro, oscuro, fino=6, ancho=40, k=0.8, extra=None, mancha=0.16):
    """Color por vértice: huecos oscuros, cantos gastados."""
    co, _ = T._verts(ob)
    a, b = relieve(ob, fino), relieve(ob, ancho)
    n = T.ruido(co, 90, 3, 5) * 0.5 + 0.5
    c = np.repeat(T.hex_rgb(base)[None, :], len(co), 0)
    c = c * (1 + mancha * T.ruido(co, 30, 3, 9)[:, None])
    c = mez(c, oscuro, np.clip(-b, 0, 1) * 0.75 * k + np.clip(-a, 0, 1) * 0.35 * k)
    c = mez(c, claro, (np.clip(b - 0.25, 0, 1) * 0.55 + np.clip(a - 0.3, 0, 1) * 0.8) * k * (0.35 + 0.9 * n))
    if extra is not None:
        c = extra(co, c)
    return pinta(ob, c)


def raspar(m, claro, fuerza, frec=210, donde=None, fino=1.0, grano=False):
    """Añade al material raspones finos y sueltos en tres direcciones, como los del paño de la lámina."""
    N = T._Nodos.__new__(T._Nodos)
    N.nt, N.n_x = m.node_tree, 90
    bsdf = next(n for n in N.nt.nodes if n.type == "BSDF_PRINCIPLED")
    col = bsdf.inputs["Base Color"].links[0].from_socket
    co = N.nodo("ShaderNodeTexCoord").outputs["Object"]
    mas = None
    for i, giro in enumerate(((0.3, 0.2, 0), (0.9, -0.7, 0.4), (-0.5, 1.1, 0.8), (1.4, 0.3, -0.6))):
        g = N.nodo("ShaderNodeVectorRotate", rotation_type="EULER_XYZ")
        N.pon(g.inputs["Vector"], co)
        g.inputs["Rotation"].default_value = giro
        v = N.vec(g.outputs[0], (1, 1, 0.09), (i * 3.7, i * 1.9, i * 5.3))
        linea = N.rango(N.math("ABSOLUTE", N.math("SUBTRACT", N.ruido(v, frec, 0.0, 0.4, 0.3), 0.5)), 0.008 * fino, 0.035 * fino, 1.0, 0.0)
        corte = N.rango(N.ruido(N.vec(co, mas=(i * 2.3, 0, 0)), 85, 1), 0.52 if donde else 0.55, 0.62 if donde else 0.64)
        linea = N.math("MULTIPLY", linea, corte)
        mas = linea if mas is None else N.math("MAXIMUM", mas, linea)
    mas = N.math("MULTIPLY", mas, N.rango(N.ruido(co, 24, 2), 0.38, 0.62, 0.25, 1.0))
    if grano:  # paño: mota fina y hebra corta, en color y en relieve
        mota = N.ruido(co, 420, 2, 0.6)
        hebra = N.math("MULTIPLY", N.math("ADD", N.ruido(N.vec(co, (1, 1, 5)), 170, 1), N.ruido(N.vec(co, (5, 5, 1)), 170, 1)), 0.5)
        col = N.por(col, N.rango(mota, 0.32, 0.68, 0.80, 1.16))
        col = N.por(col, N.rango(hebra, 0.36, 0.64, 0.80, 1.18))
        prev = bsdf.inputs["Normal"].links[0].from_socket
        N.pon(bsdf.inputs["Normal"], N.relieve(N.math("ADD", mota, hebra), 0.0011, prev, 0.7))
    if donde:  # agrupados donde dice el atributo (zonas altas y gastadas)
        g = N.nodo("ShaderNodeAttribute", attribute_name=donde).outputs["Fac"]
        mas = N.math("MULTIPLY", mas, N.rango(N.math("ADD", g, N.math("MULTIPLY", N.math("SUBTRACT", N.ruido(co, 38, 2), 0.5), 0.9)), 0.02, 0.50))
    N.pon(bsdf.inputs["Base Color"], N.mezcla(col, N.mezcla(N.por(col, 2.6), T._lin4(claro), 0.45), N.math("MULTIPLY", mas, fuerza)))


def mats():
    m = {
        "pantalon": T.material("p_pantalon", "liso", PARDO, "#563d2c", atributo="Col", escala=2.0, relieve=2.2, rugosidad=0.92),
        "faldon": T.material("p_faldon", "lana", FALDA, "#30291b", atributo="Col", escala=1.7, relieve=0.8),
        "cuero": T.material("p_cuero", "cuero", CUERO_F, atributo="Col", escala=1.7, relieve=0.7),
        "zapato": T.material("p_zapato", "cuero", ZAPATO, atributo="Col", escala=1.3, relieve=0.6, rugosidad=0.62),
        "suela": T.material("p_suela", "cuero", "#5a3c28", atributo="Col", escala=1.6, relieve=0.8),
        "venda": T.material("p_venda", "lino", VENDA, atributo="Col", escala=4.0, relieve=0.8),
        "media": T.material("p_media", "lino", VENDA_OSC, atributo="Col", escala=1.8, relieve=0.8),
        "cordel": T.material("p_cordel", "hilo", OCRE),
        "lazo": T.material("p_lazo", "cuero", "#9a6a3a", escala=2.0, relieve=0.4),
        "fleco": T.material("p_fleco", "liso", "#9a7437", escala=3.0),
        "fleco_osc": T.material("p_fleco_osc", "liso", "#6b4f29", escala=3.0),
        "oro": T.material("p_oro", "metal", ORO, "#6e4a22", escala=1.6, relieve=0.7),
        "pomo": T.material("p_pomo", "metal", "#5a3820", atributo="Col", escala=1.6, relieve=0.7),
        "madera": T.material("p_madera", "madera", "#5a321d", escala=2.0),
        "vuelta": T.material("p_vuelta", "hilo", "#8a5a34"),
    }
    raspar(m["pantalon"], "#a08069", 0.50, 260, "Gasto", 0.8, True)
    raspar(m["faldon"], "#8a7a54", 0.35, 260, None, 0.8)
    return m


def hundidas(nombre, camino, ob, paso_, largo, radio, semilla=0, alto=0.05):
    """Pespunte casi plano, metido en la tela: separación, largo y dirección irregulares; no asoma por el contorno."""
    rnd = np.random.RandomState(40 + semilla)
    P = T.adherir(T.remuestrear(camino, paso_ * 0.1), ob)[0]
    P = T.remuestrear([p for k, p in enumerate(P) if k % 3 == 0], paso_ * 0.1)
    out, i = [], 6
    while i < len(P) - 6:
        m = max(int(round(largo * rnd.uniform(0.60, 1.20) / (paso_ * 0.1) / 2)), 2)
        a, b = max(i - m, 0), min(i + m, len(P) - 1)
        q = np.array([P[a], P[(a + i) // 2], P[i], P[(i + b) // 2], P[b]])
        q = q + rnd.uniform(-1, 1, 3) * radio * 0.6
        S, Nn = T.adherir(q, ob)
        if min(float(Nn[2] @ n) for n in Nn) < 0.80 or np.linalg.norm(S - q, axis=1).max() > 0.0010:
            i += 4  # en el fondo de un pliegue la hebra saltaría de lado a lado
            continue
        q = S + Nn * (np.array([-1.6, alto, alto + 0.15, alto, -1.6])[:, None] * radio)
        out.append(T.tubo(nombre + "_h", q, [radio * 0.7, radio, radio, radio, radio * 0.7], lados=6, seg=3, aplastado=0.6,
                          arriba=tuple(Nn[2])))
        i += int(round(10 * rnd.uniform(0.70, 1.45) * (1.8 if rnd.rand() < 0.08 else 1)))
    return T.juntar(nombre, out)


def guardar_trozo(nombre):
    os.makedirs(TMP, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(TMP, nombre + ".blend"), copy=True, compress=False)


# ------------------------------------------------------------------ cadera y pantalón
# z: semiancho, y delante, y detrás (superficie del pantalón en la cadera)
CADERA = [(0.500, 0.063, -0.070, 0.027), (0.475, 0.066, -0.070, 0.030), (0.450, 0.076, -0.070, 0.036),
          (0.425, 0.086, -0.070, 0.043), (0.400, 0.095, -0.068, 0.046), (0.375, 0.100, -0.066, 0.044),
          (0.345, 0.102, -0.064, 0.036)]
# z: x interior, x exterior, y delante, y detrás
PIERNA = [(0.440, 0.004, 0.078, -0.066, 0.036), (0.400, 0.004, 0.096, -0.067, 0.046), (0.375, 0.006, 0.103, -0.067, 0.045),
          (0.350, 0.006, 0.107, -0.066, 0.034), (0.330, 0.017, 0.109, -0.064, 0.026), (0.310, 0.028, 0.110, -0.060, 0.023),
          (0.298, 0.033, 0.112, -0.0585, 0.026), (0.285, 0.0355, 0.118, -0.0580, 0.033), (0.272, 0.0345, 0.1255, -0.0580, 0.040),
          (0.262, 0.0365, 0.1270, -0.0555, 0.041), (0.2555, 0.0410, 0.1225, -0.0490, 0.037), (0.2500, 0.0480, 0.1155, -0.0385, 0.030),
          (0.2450, 0.0490, 0.1180, -0.0365, 0.034), (0.238, 0.0475, 0.1245, -0.0380, 0.0405), (0.229, 0.0485, 0.1265, -0.0375, 0.0415),
          (0.219, 0.0515, 0.1260, -0.0355, 0.0405), (0.211, 0.0560, 0.1225, -0.0310, 0.0370), (0.200, 0.0600, 0.1180, -0.0260, 0.0330)]


def cadera(z):
    ax, yf, yb = tabla(np.asarray(z, np.float32), CADERA)
    return ax, (yb - yf) / 2, (yf + yb) / 2


def f_pantalon(p):
    z = p[:, 2]
    ax, ay, cy = cadera(z)
    d = elipse2(p[:, 0], p[:, 1] - cy, ax, ay)
    d = np.maximum(d, 0.372 - z)
    q = T.espejo(p)
    # las arrugas de la vuelta no son anillos: la altura se tuerce con el ángulo
    th = np.arctan2(q[:, 0] - 0.085, -(q[:, 1] - 0.0))
    peso = paso(z, 0.205, 0.225) * (1 - paso(z, 0.285, 0.330))
    zz = z + peso * (0.0075 * np.sin(th * 1.0 + 0.7) + 0.0035 * np.sin(2 * th - 0.6) + 0.0070 * T.ruido(q, 17, 1, 3))
    xi, xo, yf, yb = tabla(zz, PIERNA)
    hondo = 1 + peso * 0.0
    dl = elipse2(q[:, 0] - (xi + xo) / 2, q[:, 1] - (yf + yb) / 2, (xo - xi) / 2 * hondo, (yb - yf) / 2)
    dl = T.inter_s(dl, 0.2090 + 0.0035 * np.sin(th - 0.4) - z, 0.010)  # el bajo cuelga redondo sobre la venda
    dl = np.maximum(dl, z - 0.43)
    # nalga
    dl = T.union_s(dl, T.elipsoide(q, (0.050, 0.004, 0.388), (0.046, 0.044, 0.040)), 0.018)
    d = T.union_s(d, dl, 0.016)
    d = np.maximum(d, z - 0.492)
    return d * 0.8


def pantalon():
    T.nueva()
    T.coleccion("pantalon")
    M = mats()
    ob = T.malla_sdf("Pantalon", f_pantalon, (-0.135, -0.082, 0.196), (0.135, 0.058, 0.497), voxel=0.0015, suavizar=3)
    # (puntos, ancho, hondura): surco con la tela levantada a los lados
    # tipo 1: nace fuerte y se apaga (sale de la ingle); tipo 0: se apaga en los dos extremos
    AR = [
        ([(0.003, -0.066, 0.350), (0.026, -0.069, 0.371), (0.056, -0.063, 0.388), (0.090, -0.036, 0.404)], 0.0060, 0.0052, 1),
        ([(0.006, -0.064, 0.342), (0.034, -0.066, 0.349), (0.066, -0.060, 0.347), (0.099, -0.034, 0.338)], 0.0056, 0.0044, 1),
        ([(0.012, -0.058, 0.330), (0.032, -0.062, 0.320), (0.052, -0.061, 0.303), (0.066, -0.057, 0.284)], 0.0052, 0.0036, 1),
        # rodilla: tensión bajo el bulto
        ([(0.038, -0.030, 0.292), (0.054, -0.052, 0.278), (0.084, -0.058, 0.272)], 0.0062, 0.0034, 0),
        ([(0.120, -0.012, 0.290), (0.118, -0.036, 0.276), (0.098, -0.053, 0.268)], 0.0060, 0.0036, 0),
        # corva
        ([(0.036, 0.002, 0.306), (0.060, 0.022, 0.296), (0.096, 0.024, 0.306)], 0.0070, 0.0040, 0),
        ([(0.114, 0.004, 0.298), (0.100, 0.030, 0.282), (0.064, 0.036, 0.274)], 0.0065, 0.0040, 0),
        # bajo la nalga
        ([(0.006, 0.032, 0.358), (0.036, 0.038, 0.350), (0.068, 0.032, 0.352), (0.098, 0.010, 0.370)], 0.0066, 0.0056, 1),
        # vuelta: pliegues gordos en diagonal
        ([(0.050, -0.008, 0.243), (0.062, -0.034, 0.233), (0.088, -0.038, 0.223), (0.120, -0.018, 0.219)], 0.0056, 0.0050, 0),
        ([(0.124, 0.006, 0.243), (0.112, 0.030, 0.233), (0.084, 0.040, 0.222), (0.056, 0.026, 0.219)], 0.0056, 0.0046, 0),
    ]
    lado = [(0.097, 0.000, 0.43), (0.107, -0.006, 0.385), (0.110, -0.012, 0.33), (0.116, -0.008, 0.285), (0.120, -0.004, 0.255),
            (0.121, 0.000, 0.232), (0.120, 0.003, 0.212)]
    centro_b = [(0.0, 0.034, 0.485), (0.0, 0.044, 0.430), (0.0, 0.044, 0.390), (0.0, 0.024, 0.350)]
    centro_f = [(0.0, -0.071, 0.485), (0.0, -0.071, 0.430), (0.0, -0.068, 0.385), (0.0, -0.045, 0.350)]
    culera = [(0.002, 0.047, 0.424), (0.030, 0.049, 0.418), (0.060, 0.043, 0.410), (0.088, 0.024, 0.408)]
    costura = np.zeros(len(ob.data.vertices), np.float32)
    hondo = np.zeros(len(ob.data.vertices), np.float32)

    def fn(co, no):
        q = T.espejo(co)
        h = np.zeros(len(co), np.float32)
        for i, (pts, w, prof, tipo) in enumerate(AR):
            pts, _ = T.adherir(T.catmull(pts, 8)[0], ob)
            d, u = dist_curva(q, pts, seg=1, tope=w * 3.2)
            borde = np.maximum(np.sin(np.clip(u, 0, 1) * math.pi), 0) ** 0.6
            if tipo:
                borde = paso(u, 0.0, 0.06) * (1 - paso(u, 0.45, 1.0))
            v = np.exp(-(d / (w * 0.55)) ** 2) - 0.75 * np.exp(-((d - w * 1.5) / (w * 0.8)) ** 2)
            dif = 1 + 0.15 * T.ruido(co, 24, 1, i)
            h -= v * prof * borde * dif * 1.0
            hondo[:] = np.maximum(hondo, np.exp(-(d / (w * 0.42)) ** 2) * borde * min(prof / 0.0040, 1))
        for k, pts in enumerate((lado, centro_b, centro_f, culera)):
            d, u = dist_curva(q, pts, seg=6, tope=0.012)
            fr = 0.5 + 0.5 * np.sin(u * 150 + 3 * T.ruido(co, 60, 1, 2))  # fruncido de la costura
            h += np.exp(-((d - 0.0032) / 0.0022) ** 2) * ((0.0007 + 0.0004 * fr) if k else 0.0003) - np.exp(-(d / 0.0011) ** 2) * (0.0018 if k else 0.0013)
            costura[:] = np.maximum(costura, np.exp(-(d / 0.0016) ** 2))
        # la tela gruesa hace bolsas blandas
        h += 0.0004 * T.ruido(co, 26, 2, 11) * paso(co[:, 2], 0.2, 0.3) + 0.0006 * T.ruido(co, 85, 2, 4)
        return h

    desplazar(ob, fn)

    def extra(co, c):
        # muslos y rodillas gastados, vuelta y entrepierna oscuras
        q = T.espejo(co)
        g = np.exp(-(((q[:, 0] - 0.068) / 0.032) ** 2 + ((co[:, 2] - 0.325) / 0.055) ** 2)) * paso(-co[:, 1], 0.0, 0.05)
        g = g + 0.6 * np.exp(-(((q[:, 0] - 0.065) / 0.03) ** 2 + ((co[:, 2] - 0.345) / 0.05) ** 2)) * paso(co[:, 1], 0.0, 0.02)
        c = mez(c, "#8d6b50", g * (0.55 + 0.10 * T.ruido(co, 48, 3, 21)))
        c = mez(c, "#2f2018", (1 - paso(q[:, 0], 0.01, 0.045)) * (1 - paso(co[:, 2], 0.36, 0.41)) * 0.6)
        c = mez(c, "#38271d", (1 - paso(co[:, 2], 0.215, 0.255)) * 0.45)
        # el contorno de cada pierna, más oscuro, como en la lámina
        c = mez(c, "#33241b", paso(np.abs(q[:, 0] - 0.066), 0.026, 0.048) * 0.45)
        c = mez(c, "#22160f", hondo * 0.65)
        return mez(c, "#241710", costura * 0.8)

    gastar(ob, PARDO, PARDO_CLARO, PARDO_OSC, 5, 26, 0.75, extra, 0.05)

    def gasto(co, no):
        q = T.espejo(co)
        a = np.exp(-(((q[:, 0] - 0.064) / 0.030) ** 2 + ((co[:, 2] - 0.330) / 0.045) ** 2)) * paso(-co[:, 1], 0.015, 0.05)
        b = np.exp(-(((q[:, 0] - 0.078) / 0.034) ** 2 + ((co[:, 2] - 0.272) / 0.014) ** 2)) * paso(-co[:, 1], 0.0, 0.04)
        c = 0.5 * np.exp(-(((q[:, 0] - 0.050) / 0.030) ** 2 + ((co[:, 2] - 0.395) / 0.025) ** 2)) * paso(co[:, 1], 0.0, 0.03)
        return np.repeat(np.clip(a + b + c, 0, 1)[:, None], 3, 1)

    T.pintar(ob, gasto, "Gasto")
    T.poner(ob, M["pantalon"])
    ob["zona"] = "cadera"
    # pespunte del costado y de la culera
    for i, (pts, pasoh) in enumerate(((lado[1:], 0.0062), (culera, 0.0058))):
        for s in (1, -1):
            cam = [(x * s, y, z) for x, y, z in pts]
            cam = [(x, y + 0.0035, z) if i == 0 else (x, y, z - 0.0036) for x, y, z in cam]
            h = hundidas("pesp", cam, ob, pasoh, 0.0036, 0.00050, i * 2 + (s > 0))
            T.poner(h, M["fleco_osc"])
    hilos = [o for o in bpy.data.objects if o.name.startswith("pesp")]
    h = T.juntar("Pantalon_costuras", hilos)
    h["zona"] = "cadera"
    guardar_trozo("pantalon")


# ------------------------------------------------------------------ faldón
BAJO = [(6, 0.457), (14, 0.452), (20, 0.446), (24, 0.436), (27, 0.420), (31, 0.405), (36, 0.414), (42, 0.399), (49, 0.408), (57, 0.391),
        (65, 0.400), (74, 0.390), (84, 0.394), (96, 0.388), (104, 0.383), (111, 0.391), (119, 0.385), (127, 0.394), (134, 0.402), (142, 0.411),
        (150, 0.421), (158, 0.431), (166, 0.442), (174, 0.452)]


_APOYO = None


def apoyo(th, z):
    """Cuánto sale el pantalón de la elipse de la cadera, suavizado: la tela se apoya en él."""
    global _APOYO
    TH, ZZ, RR = np.linspace(-10, 190, 101), np.linspace(0.33, 0.495, 56), np.linspace(-0.012, 0.030, 43)
    if _APOYO is None:
        a, b, c = np.meshgrid(TH, ZZ, RR, indexing="ij")
        ax, ay, cy = cadera(b.ravel().astype(np.float32))
        s, k = np.sin(np.radians(a.ravel())), np.cos(np.radians(a.ravel()))
        n = np.stack([s / ax, -k / ay], 1)
        n /= np.linalg.norm(n, axis=1)[:, None]
        P = np.stack([ax * s + n[:, 0] * c.ravel(), cy - ay * k + n[:, 1] * c.ravel(), b.ravel()], 1).astype(np.float32)
        d = f_pantalon(P).reshape(a.shape) < 0
        G = np.where(d.any(2), RR[len(RR) - 1 - np.argmax(d[:, :, ::-1], axis=2)], -0.012)
        for i in range(len(ZZ) - 2, -1, -1):  # cae a plomo desde lo que sobresale arriba
            G[:, i] = np.maximum(G[:, i], G[:, i + 1] - 0.0022)
        E = np.pad(G, 3, "edge")
        G = np.max([np.roll(np.roll(E, i, 0), j, 1) for i in (-2, 0, 2) for j in (-1, 0, 1)], axis=0)
        for _ in range(5):
            G = (G + np.roll(G, 1, 0) + np.roll(G, -1, 0) + np.roll(G, 1, 1) + np.roll(G, -1, 1)) / 5
        _APOYO = G[3:-3, 3:-3]
    i = np.clip((th - TH[0]) / (TH[1] - TH[0]), 0, len(TH) - 1.001)
    j = np.clip((z - ZZ[0]) / (ZZ[1] - ZZ[0]), 0, len(ZZ) - 1.001)
    i0, j0 = i.astype(int), j.astype(int)
    u, v = i - i0, j - j0
    G = _APOYO
    return (G[i0, j0] * (1 - u) + G[i0 + 1, j0] * u) * (1 - v) + (G[i0, j0 + 1] * (1 - u) + G[i0 + 1, j0 + 1] * u) * v


def punto_faldon(th, z, fuera=0.0, pliegues=1.0):
    """Punto de la superficie exterior del faldón. th en grados."""
    th = np.asarray(th, np.float64)
    z = np.asarray(z, np.float64)
    ax, ay, cy = cadera(z.astype(np.float32))
    a = np.radians(th)
    baja = np.clip((0.478 - z) / 0.10, 0, 1.3)
    vuelo = apoyo(th, z) + 0.0045 + 0.008 * baja ** 1.6 * (0.08 + 0.92 * paso(th, 118, 152))  # por el costado va ceñido: detrás asoman las fundas
    pl = (0.0030 * np.sin(a * 7.0 + 0.8) + 0.0020 * np.sin(a * 12 + 2.0 + 14 * (0.45 - z))) * baja * pliegues * (1 - 0.6 * paso(th, 60, 80) * (1 - paso(th, 112, 135)))
    r = vuelo + pl + fuera
    n = np.stack([np.sin(a) / ax, -np.cos(a) / ay], 1)
    n /= np.linalg.norm(n, axis=1)[:, None]
    return np.stack([ax * np.sin(a) + n[:, 0] * r, cy - ay * np.cos(a) + n[:, 1] * r, z], 1)


def bajo_faldon(th, semilla=0):
    """Altura del borde: contorno de la lámina + desgarrones."""
    th = np.asarray(th, np.float64)
    B = np.array(BAJO)
    z = np.interp(th, B[:, 0], B[:, 1])
    rnd = np.random.RandomState(20 + semilla)
    t = 5.0
    dien = np.zeros_like(th)
    while t < 175:
        w = rnd.uniform(1.2, 4.2)
        h = rnd.uniform(0.002, 0.0095) * (1.4 if rnd.rand() < 0.25 else 0.9)
        x = (th - t) / w
        dien = np.maximum(dien, h * np.clip(1 - np.abs(x * 2 - 1), 0, 1) ** rnd.uniform(0.6, 1.3))
        t += w * rnd.uniform(0.8, 1.15)
    return z + 0.003 - dien


def faldon():
    T.nueva()
    T.coleccion("faldon")
    M = mats()
    t0, t1 = 7.0, 173.0
    nu, nv = (700, 60) if RAPIDO else (900, 32)

    def f(u, v):
        th = t0 + (t1 - t0) * u
        zb = bajo_faldon(th)
        z = zb + (0.492 - zb) * v ** 0.9
        P = punto_faldon(th, z)
        P[:, 2] += 0.0009 * np.sin(u * 90) * (1 - v)
        return P

    ob = T.superficie("Faldon_I", f, nu, nv, grosor=0.0034)

    def fn(co, no):
        h = 0.0013 * T.ruido(co, 45, 2, 3) - 0.0016 * T.surcos(co * np.array((1, 1, 0.45), np.float32), 34, 6)
        return h * paso(0.492 - co[:, 2], 0.0, 0.02)

    desplazar(ob, fn)
    at = np.empty(len(ob.data.vertices) * 3, np.float32)
    ob.data.attributes["uv_sup"].data.foreach_get("vector", at)
    v = at.reshape(-1, 3)[:, 1]

    def extra(co, c):
        alto = 0.492 - bajo_faldon(t0 + (t1 - t0) * at.reshape(-1, 3)[:, 0])
        db = v * alto  # distancia al borde
        n = T.ruido(co, 120, 2, 8)
        c = mez(c, "#8a6a38", (1 - paso(db, 0.001, 0.007)) * (0.55 + 0.4 * n))
        c = mez(c, "#332c1d", (T.ruido(co, 22, 2, 14) - 0.1) * 1.0)
        return mez(c, "#4a3426", paso(co[:, 2], 0.425, 0.465) * 0.7)

    gastar(ob, FALDA, FALDA_CLARA, FALDA_OSC, 6, 40, 0.75, extra)
    T.poner(ob, M["faldon"])
    # flecos: hebras sueltas en el borde
    rnd = np.random.RandomState(7)
    hebras = []
    for i in range(170):
        th = rnd.uniform(t0 + 1, t1 - 1)
        zb = float(bajo_faldon(np.array([th]))[0])
        L = rnd.uniform(0.001, 0.0045)
        P0 = punto_faldon([th], [zb + 0.0035], -0.0006)[0]
        P1 = punto_faldon([th + rnd.uniform(-0.6, 0.6)], [zb - L * 0.3], -0.0008)[0]
        P2 = punto_faldon([th + rnd.uniform(-2.2, 2.2)], [zb - L], rnd.uniform(-0.003, 0.002))[0]
        r = rnd.uniform(0.0004, 0.0008)
        h = T.tubo("fl", [P0, P1, P2], [r, r, r * 0.5], lados=5, seg=3)
        T.poner(h, M["fleco"] if rnd.rand() < 0.6 else M["fleco_osc"])
        hebras.append(h)
    fl = T.juntar("Faldon_flecos_I", hebras)
    # bolsillos cosidos con cordel: por delante y por detrás
    piezas, cos = [], []

    def parche(nombre, th0, z0, ancho, alto, giro, forma):
        """forma: contorno en [-1,1]²; se rellena desde el centro."""
        g = math.radians(giro)
        F = np.array(forma, float)
        nS = 120
        per = np.vstack([F, F[:1]])
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(per, axis=0), axis=1))])
        tt = np.linspace(0, s[-1], nS, endpoint=False)
        bor = np.stack([np.interp(tt, s, per[:, k]) for k in (0, 1)], 1)
        for _ in range(4):
            bor = 0.5 * bor + 0.25 * (np.roll(bor, 1, 0) + np.roll(bor, -1, 0))

        def loc(xy, fuera):
            x = xy[:, 0] * ancho / 2
            y = xy[:, 1] * alto / 2
            a, b = x * math.cos(g) - y * math.sin(g), x * math.sin(g) + y * math.cos(g)
            zc = z0 + b
            ax, ay, _ = cadera(np.full(len(zc), z0, np.float32))
            a0 = math.radians(th0)
            por_grado = float(np.hypot(ax[0] * math.cos(a0), ay[0] * math.sin(a0))) * math.pi / 180
            return punto_faldon(th0 + a / por_grado, zc, fuera)

        def sup(u, w):
            i = (u * nS) % nS
            i0 = i.astype(int) % nS
            fr = (i - np.floor(i))[:, None]
            b = bor[i0] * (1 - fr) + bor[(i0 + 1) % nS] * fr
            rr = 1 - w
            xy = b * np.maximum(rr, 0.002)[:, None]
            h = (0.0062 if th0 < 90 else 0.0016) + 0.0030 * (1 - rr ** 5)
            return loc(xy, h)

        # sentido: contorno antihorario visto desde fuera, w hacia el centro -> normal hacia fuera
        o = T.superficie(nombre, sup, nS, 14, cerrada_u=True, grosor=0.0032)
        piezas.append(o)
        cam = loc(np.vstack([bor, bor[:1]])[::3] * 0.80, 0.0095 if th0 < 90 else 0.004)
        cos.append((cam, o))
        return loc

    parche("bolsillo_a", 40, 0.4530, 0.031, 0.027, 8, [(-1, 0.75), (-0.75, -0.55), (0.2, -1), (1, -0.45), (0.9, 0.9), (0, 1)])
    parche("bolsillo_b", 143, 0.4475, 0.027, 0.029, -10, [(-1, 0.9), (-1, -0.5), (-0.2, -1), (0.9, -0.65), (1, 0.85), (0, 1)])
    for cam, o in cos:
        gastar(o, "#4b3324", "#94683c", "#22150e", 5, 25, 0.8)
        T.poner(o, M["cuero"])
    hil = []
    for k, (cam, o) in enumerate(cos):
        h = T.puntadas("cose", list(cam), o, 0.0040, 0.0034, 0.0009, "punto", azar=0.1, semilla=k, lados=8, separacion=0.0004)
        hil.append(T.poner(h, M["cordel"]))
    # cordel cruzado en triángulo sobre el bolsillo, como en la lámina
    for th0, z0, s in ((40, 0.4530, 1), (143, 0.4475, -1)):
        o = piezas[0 if s > 0 else 1]
        for A, B in (((-0.95, 0.75), (0.1, 0.05)), ((0.1, 0.05), (0.95, 0.80))):
            pts = [punto_faldon([th0 + 8 * (A[0] + (B[0] - A[0]) * t)], [z0 + 0.0125 * (A[1] + (B[1] - A[1]) * t)], 0.010 if s > 0 else 0.006)[0]
                   for t in np.linspace(0, 1, 6)]
            P, _ = T.adherir(pts, o, 0.0008)
            hil.append(T.poner(T.tubo("cose_t", P, 0.0010, lados=8, seg=4), M["cordel"]))
    # puntadas ocres en el borde delantero rasgado y remiendo trasero
    for cam, est in (([(24.5, 0.444), (26.5, 0.434), (30, 0.426), (36, 0.4255)], "barra"),
                     ([(60, 0.4205), (70, 0.412), (82, 0.405)], "barra"),
                     ([(166, 0.451), (156, 0.437), (146, 0.4245), (137, 0.414)], "barra")):
        pts = [punto_faldon([a], [z], 0.0)[0] for a, z in cam]
        h = T.puntadas("orilla", pts, ob, 0.0052, 0.0060, 0.00075, est, azar=0.5, semilla=3, lados=7, separacion=0.0004)
        hil.append(T.poner(h, M["cordel"]))
    todo = T.juntar("Faldon_bolsillos_I", piezas + hil)
    for o in (ob, fl, todo):
        o["zona"] = "cadera"
    guardar_trozo("faldon")


# ------------------------------------------------------------------ funda, mango y correa
BOCA = np.array((0.0868, -0.0490, 0.4706))
PUNTA = np.array((0.1245, -0.0250, 0.3660))
EJE = (PUNTA - BOCA) / np.linalg.norm(PUNTA - BOCA)
LARGO = float(np.linalg.norm(PUNTA - BOCA))
_n = np.array((0.42, -0.9075, 0.0))  # cara más al frente: desde atrás se ve la funda ancha
FUERA = _n - EJE * (_n @ EJE)
FUERA /= np.linalg.norm(FUERA)
ANCHO = np.cross(FUERA, EJE)  # hacia dentro/fuera del cuerpo
if ANCHO[0] < 0:
    ANCHO = -ANCHO
BASE = np.stack([ANCHO, FUERA, EJE]).astype(np.float32)  # filas: ancho, fuera, eje


def a_local(p):
    return (p - BOCA.astype(np.float32)) @ BASE.T


def a_mundo(q):
    return BOCA + np.asarray(q, np.float64) @ BASE.astype(np.float64)


PERFIL_F = [(-0.004, 0.0165, 0.0092), (0.012, 0.0168, 0.0092), (0.035, 0.0172, 0.0090), (0.054, 0.0158, 0.0080),
            (0.075, 0.0126, 0.0066), (0.0925, 0.0082, 0.0050), (0.1045, 0.0042, 0.0034), (0.1110, 0.0016, 0.0016)]


def f_funda(p):
    q = a_local(p)
    w, g = tabla(q[:, 2], PERFIL_F)
    # sección de almendra con nervio suave al centro
    x = np.abs(q[:, 0])
    gg = g * (1 - 0.30 * np.clip(x / w, 0, 1) ** 1.2)
    d = elipse2(q[:, 0], q[:, 1], w, gg)
    d = np.maximum(d, q[:, 2] - LARGO)
    pest = np.maximum(np.maximum(np.abs(q[:, 1]) - 0.0017, x - w - 0.0016), q[:, 2] - LARGO)  # canto cosido
    d = T.union_s(d, pest, 0.003)
    d = np.maximum(d, -0.0045 - q[:, 2])
    hueco = elipse2(q[:, 0], q[:, 1], np.maximum(w - 0.0034, 0.001), np.maximum(g - 0.0030, 0.001))
    d = T.resta_s(d, np.maximum(hueco, q[:, 2] - 0.045), 0.0012)
    labio = T.union_s(d, np.maximum(np.maximum(elipse2(q[:, 0], q[:, 1], w + 0.0016, g + 0.0016), -hueco),
                                    np.abs(q[:, 2] + 0.0025) - 0.0022), 0.0015)
    return labio * 0.85


def f_abraz(p):
    q = a_local(p)
    w, g = 0.0212, 0.0132
    o = 0.0016 * np.sin(q[:, 0] * 130 + 1) * 0.4
    e = elipse2(q[:, 0], q[:, 1], np.full(len(q), w, np.float32), np.full(len(q), g, np.float32))
    alto = np.abs(q[:, 2] - 0.0145 - o - q[:, 0] * 0.10) - 0.0125
    banda = T.inter_s(np.abs(e) - 0.0021, alto, 0.0015)
    bordes = np.sqrt(np.square(e) + np.square(alto + 0.0012)) - 0.0024
    return T.union_s(banda, bordes, 0.001) * 0.9


def funda():
    T.nueva()
    T.coleccion("funda")
    M = mats()
    mn, mx = np.minimum(BOCA, PUNTA) - 0.03, np.maximum(BOCA, PUNTA) + 0.03
    fu = T.malla_sdf("Funda_I", f_funda, mn, mx, voxel=0.0008, suavizar=2)

    def fn(co, no):
        return 0.0006 * T.ruido(co, 60, 2, 3) - 0.0009 * T.surcos(co, 40, 9) * 0.7

    desplazar(fu, fn)

    def extra(co, c):
        q = a_local(co)
        w, g = tabla(q[:, 2], PERFIL_F)
        x = np.abs(q[:, 0]) / w
        canto = paso(x, 0.86, 1.0) * (0.55 + 0.5 * T.ruido(co, 70, 3, 2))
        c = mez(c, CUERO_CLARO, canto * 0.75)
        hueco = elipse2(q[:, 0], q[:, 1], w - 0.0026, g - 0.0022) < 0
        c[hueco & (q[:, 2] < 0.05)] = T.hex_rgb("#0d0806")
        return mez(c, CUERO_CLARO, paso(-q[:, 2], 0.001, 0.0035) * (~hueco) * 0.7)

    gastar(fu, CUERO_F, "#8a5a38", "#1f110c", 5, 40, 0.85, extra)
    T.poner(fu, M["cuero"])
    # pespunte del canto
    hil = []
    for s in (1, -1):
        zs = np.linspace(0.032, 0.101, 10)
        w, g = tabla(zs.astype(np.float32), PERFIL_F)
        cam = [a_mundo((s * wi * 0.84, gi * 0.8, zi)) for wi, gi, zi in zip(w, g, zs)]
        hil.append(hundidas("pesp_f", cam, fu, 0.0048, 0.0030, 0.00055, 7 + s))
        T.poner(hil[-1], M["cordel"])
    ab = T.malla_sdf("abrazadera", f_abraz, BOCA - 0.05, BOCA + 0.05, voxel=0.0007, suavizar=2)
    desplazar(ab, lambda co, no: 0.0006 * T.ruido(co, 70, 2, 6))

    def extra_a(co, c):
        q = a_local(co)
        alto = np.abs(q[:, 2] - 0.0145 - q[:, 0] * 0.10)
        return mez(c, "#94683a", paso(alto, 0.0100, 0.0125) * (0.60 + 0.4 * T.ruido(co, 60, 3, 4)))

    gastar(ab, "#4c2e1d", "#8a5c34", "#1f110c", 5, 30, 0.9, extra_a)
    T.poner(ab, M["cuero"])

    # hebilla: marco dorado sobre la cara, con pasador
    def en_abraz(x, z, alto=0.0, cara=1):
        """Punto sobre la banda: x a lo ancho (arco), z por el eje."""
        w, g = 0.0212 + 0.0021, 0.0132 + 0.0021
        a = np.linspace(-math.pi / 2, math.pi / 2, 400)
        X, Y = w * np.sin(a), g * np.cos(a)
        s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(X), np.diff(Y)))])
        s -= s[200]
        nx, ny = np.sin(a) / w, np.cos(a) / g
        l = np.hypot(nx, ny)
        return a_mundo((np.interp(x, s, X + nx / l * alto), cara * np.interp(x, s, Y + ny / l * alto), z + np.interp(x, s, X) * 0.10))

    def hueco_banda(co):
        """Distancia por fuera de la cara de la abrazadera."""
        q = a_local(co)
        return elipse2(q[:, 0], q[:, 1], np.full(len(q), 0.0233, np.float32), np.full(len(q), 0.0153, np.float32))

    rnd_h = np.random.RandomState(11)
    heb = []

    def hebilla(xc, cara, hw, hh, rr, gr):
        """Marco de latón fino e irregular con su pasador. cara -1: la que se ve desde atrás."""
        marco = []
        for cx, cy, a0 in ((hw - rr, hh - rr, 0), (-hw + rr, hh - rr, 90), (-hw + rr, -hh + rr, 180), (hw - rr, -hh + rr, 270)):
            for a in (0, 45, 90):
                marco.append((cx + rr * math.cos(math.radians(a0 + a)), cy + rr * math.sin(math.radians(a0 + a))))
        marco.append(marco[0])
        pts = []
        for (x0, y0), (x1, y1) in zip(marco[:-1], marco[1:]):
            for q in (0, 0.5):
                j = rnd_h.uniform(-0.00040, 0.00040, 3)
                pts.append(en_abraz(xc + x0 + (x1 - x0) * q + j[0], 0.0145 + y0 + (y1 - y0) * q + j[1], 0.0009 + j[2] * 0.5, cara))
        pts.append(pts[0])
        heb.append(T.tubo("heb", pts, list(gr + rnd_h.uniform(-0.0002, 0.00025, len(pts))), lados=12, seg=3))
        heb.append(T.tubo("heb", [en_abraz(xc + hw, 0.0145, 0.0018, cara), en_abraz(xc, 0.0140, 0.0026, cara),
                                  en_abraz(xc - hw - 0.001, 0.0145, 0.0022, cara)], [0.0011, 0.0010, 0.0008], lados=10))
        heb.append(T.tubo("heb", [en_abraz(xc + hw, 0.0118, 0.0010, cara), en_abraz(xc + hw, 0.0172, 0.0010, cara)], gr * 1.3, lados=12))

    hebilla(-0.002, 1, 0.0114, 0.0112, 0.0034, 0.00150)
    hebilla(0.0180, -1, 0.0088, 0.0108, 0.0030, 0.00150)
    # remaches
    for x, z in ((0.0195, 0.0095), (0.0195, 0.0195), (-0.0215, 0.0145)):
        a, b = en_abraz(x, z, 0.0), en_abraz(x, z, 0.0009)
        heb.append(T.tubo("heb", [a, b], [0.0016, 0.0012], lados=12))
    for h in heb:
        desplazar(h, lambda co, no: 0.0003 * T.ruido(co, 160, 2, 8))
        # latón viejo: brillo solo en lo saliente, negro en los rincones contra el cuero
        gastar(h, "#543a20", "#94703f", "#140c07", 2, 8, 1.0,
               lambda co, c: mez(c, "#1f130b", paso(-hueco_banda(co), -0.0024, -0.0004) * 0.85))
        T.poner(h, M["pomo"])
    fu = T.juntar("Funda_I", [fu] + hil + [ab] + heb)
    fu["zona"] = "cadera"

    # mango de la daga: madera, vueltas de cordel, pomo de metal
    def eje(z, x=0.0, y=0.0):
        return a_mundo((x, y, z))

    man = [T.poner(T.tubo("mango", [eje(0.028), eje(0.004), eje(-0.016), eje(-0.034)], [0.0062, 0.0074, 0.0080, 0.0070],
                          lados=32, aplastado=0.86, arriba=tuple(FUERA)), M["madera"])]
    z = 0.002
    rnd = np.random.RandomState(3)
    vuelta = []
    for i in range(130):
        a = i / 129 * 2 * math.pi * 8.5
        zi = 0.002 - 0.0250 * i / 129 + 0.0005 * math.sin(i * 0.7)
        r = np.interp(zi, [-0.034, -0.016, 0.004], [0.0070, 0.0080, 0.0074]) + 0.0006
        vuelta.append(eje(zi, r * math.cos(a), r * 0.86 * math.sin(a)))
    man.append(T.poner(T.tubo("vuelta", vuelta, 0.00105, lados=10, seg=2, suave=True), M["vuelta"]))
    # guarda pequeña junto a la boca, casquillo y pomo
    pomo = T.malla_sdf("pomo", lambda p: (lambda q: T.union_s(T.union_s(
        T.elipsoide(q, (0, 0, -0.0378), (0.0126, 0.0110, 0.0080)),
        T.elipsoide(q, (0, 0, -0.0334), (0.0112, 0.0098, 0.0034)), 0.0010),
        T.elipsoide(q, (0, 0, -0.0434), (0.0064, 0.0058, 0.0026)), 0.003))(a_local(p)), eje(-0.0385) - 0.022, eje(-0.0385) + 0.022, voxel=0.0006)
    desplazar(pomo, lambda co, no: 0.0004 * T.ruido(co, 110, 2, 3))
    gastar(pomo, "#5a3820", "#c08d4c", "#23130b", 5, 40, 1.0)
    man.append(T.poner(pomo, M["pomo"]))
    man.append(T.poner(T.tubo("cas", [eje(-0.0268), eje(-0.0290)], [0.0084, 0.0084], lados=24, aplastado=0.86,
                              arriba=tuple(FUERA)), M["oro"]))
    mango = T.juntar("Mango_funda_I", man)
    mango["zona"] = "cadera"

    # correa: sale de bajo la faja, pasa por la abrazadera y vuelve a subir por detrás
    cam = np.array([(4, 0.4650), (18, 0.4600), (34, 0.4540), (50, 0.4560), (66, 0.4600), (82, 0.4680), (100, 0.4760), (118, 0.4800)])

    # la correa se separa de la cadera lo justo para tocar la espalda de la abrazadera
    detras = a_mundo((0.0, -0.0150, 0.0145))
    TH = np.linspace(20, 110, 181)
    sup = punto_faldon(TH, np.full(181, detras[2]), 0.0, 0.35)
    k_f = int(np.argmin(((sup - detras) ** 2).sum(1)))
    th_f, hueco_f = TH[k_f], float(np.linalg.norm(sup[k_f] - detras))
    sale = max(hueco_f - 0.0056, 0.0)
    print("AVISO-INFO funda: theta %.0f, hueco hasta el faldon %.4f" % (th_f, hueco_f))

    def fc(u, v):
        t = u * (len(cam) - 1)
        P, _ = T.catmull(cam * np.array((0.01, 1.0)), 24)
        tt = np.linspace(0, len(cam) - 1, len(P))
        th, zc = np.interp(t, tt, P[:, 0]) * 100, np.interp(t, tt, P[:, 1])
        w = v * 2 - 1
        alto = 0.0076
        abom = 0.0042 + sale * np.exp(-((th - th_f) / 17.0) ** 2) - 0.0100 * paso(u, 0.80, 0.98) + 0.0012 * (1 - np.abs(w) ** 6) + 0.0008 * np.exp(-((np.abs(w) - 0.86) / 0.09) ** 2)
        return punto_faldon(th, zc + w * alto + 0.0004 * np.sin(u * 23), abom, 0.35)

    co_ = T.superficie("Correas_I", fc, 260, 24, grosor=0.0034)
    desplazar(co_, lambda co, no: 0.0005 * T.ruido(co, 80, 2, 2))
    at = np.empty(len(co_.data.vertices) * 3, np.float32)
    co_.data.attributes["uv_sup"].data.foreach_get("vector", at)
    vv = np.abs(at.reshape(-1, 3)[:, 1] * 2 - 1)
    gastar(co_, "#49301f", "#8f6238", "#1f120c", 4, 25, 0.8,
           lambda co, c: mez(c, "#a87440", paso(vv, 0.80, 0.98) * (0.45 + 0.6 * T.ruido(co, 60, 3, 1))))
    T.poner(co_, M["cuero"])
    # trabilla ancha: abraza la correa y va remachada a la espalda de la abrazadera
    tr = []
    for x, s in ((-0.0150, -1), (0.0010, 1)):
        a0 = a_mundo((x * 1.1, -0.0040 if s < 0 else -0.0130, 0.0145))
        th1 = th_f + s * (17 if s < 0 else 9)
        a2 = punto_faldon([th1], [a0[2] + 0.001], 0.0062 + sale * math.exp(-1.0), 0.35)[0]
        a1 = (a0 + a2) / 2 + FUERA * 0.0015
        o = T.tubo("trab", [a0, a1, a2], [0.0088, 0.0082, 0.0076] if s < 0 else [0.0050, 0.0048, 0.0046], lados=20, aplastado=0.24, arriba=tuple(FUERA))
        gastar(o, "#49301f", "#8f6238", "#1f120c", 3, 12, 0.8)
        tr.append(T.poner(o, M["cuero"]))
        rem = T.tubo("trab_r", [a2 + FUERA * 0.0014, a2 + FUERA * 0.0030], [0.0019, 0.0014], lados=12)
        gastar(rem, "#543a20", "#94703f", "#1c1009", 2, 6, 0.8)
        tr.append(T.poner(rem, M["pomo"]))
    co_ = T.juntar("Correas_I", [co_] + tr)
    co_["zona"] = "cadera"
    guardar_trozo("funda")


# ------------------------------------------------------------------ pantorrilla y vendas
PANTO = [(0.236, 0.0905, 0.006, 0.0250, 0.0260), (0.212, 0.0955, 0.0095, 0.0252, 0.0268), (0.195, 0.0985, 0.0125, 0.0250, 0.0270),
         (0.178, 0.1000, 0.0140, 0.0245, 0.0270), (0.160, 0.1035, 0.0146, 0.0220, 0.0255), (0.142, 0.1070, 0.0148, 0.0190, 0.0232),
         (0.120, 0.1098, 0.0138, 0.0176, 0.0212), (0.100, 0.1120, 0.0130, 0.0176, 0.0205), (0.080, 0.1170, 0.0128, 0.0192, 0.0215),
         (0.060, 0.1180, 0.0130, 0.0182, 0.0205), (0.046, 0.1180, 0.0130, 0.0150, 0.0180), (0.030, 0.1180, 0.0130, 0.0130, 0.0160)]


def punto_pierna(th, z, r):
    cx, cy, rx, ry = tabla(np.asarray(z, np.float32), PANTO)
    n = np.stack([np.sin(th) / rx, -np.cos(th) / ry], 1)
    n /= np.linalg.norm(n, axis=1)[:, None]
    r = r - 0.0016 * paso(z, 0.070, 0.090) * (1 - paso(z, 0.195, 0.208))  # sitio para la capa de abajo
    return np.stack([cx + rx * np.sin(th) + n[:, 0] * r, cy - ry * np.cos(th) + n[:, 1] * r, z], 1)


def vendas():
    T.nueva()
    T.coleccion("vendas")
    M = mats()
    NT, NZ, Z0, Z1 = 360, 420, 0.040, 0.222
    H = np.zeros((NZ, NT))

    def media(u, v):
        th = u * 2 * math.pi
        z = 0.030 + (0.236 - 0.030) * v
        r = 0.0009 * T.ruido(np.stack([np.cos(th) * 0.6, np.sin(th) * 0.6, z * 14], 1).astype(np.float32), 2.6, 3, 2)
        r += 0.0007 * np.sin(z * 900 + 2 * np.sin(th * 2)) * paso(z, 0.198, 0.206)
        return punto_pierna(th, z, r)

    me = T.superficie("media", media, 90, 100, cerrada_u=True, grosor=0.0025)
    gastar(me, "#a38159", "#b8966b", "#5f452b", 8, 50, 0.8,
           lambda co, c: mez(c, "#5d432c", paso(co[:, 2], 0.199, 0.207) * 0.85))
    T.poner(me, M["media"])

    def suaviza(A, k):
        for _ in range(2):
            A = sum(np.roll(A, d, 1) for d in range(-k, k + 1)) / (2 * k + 1)
            B = np.pad(A, ((k, k), (0, 0)), "edge")
            A = sum(B[k + d:k + d + NZ] for d in range(-k, k + 1)) / (2 * k + 1)
        return A

    def leer(A, th, z):
        i = np.clip((z - Z0) / (Z1 - Z0) * (NZ - 1), 0, NZ - 1.001)
        j = (th / (2 * math.pi) * NT) % NT
        i0, j0 = i.astype(int), j.astype(int) % NT
        fi, fj = i - i0, j - np.floor(j)
        j1 = (j0 + 1) % NT
        return (A[i0, j0] * (1 - fj) + A[i0, j1] * fj) * (1 - fi) + (A[i0 + 1, j0] * (1 - fj) + A[i0 + 1, j1] * fj) * fi

    tiras = []

    def tira(th0, vueltas, z0, z1, ancho, sesgo=0.0, fase=0.0, grueso=0.0024, semilla=0, tono=0.0):
        """th0 en grados (0 = delante). sesgo: inclinación del aro. Cada tira se apoya en lo que ya hay debajo."""
        nonlocal H
        n = int(105 * abs(vueltas)) + 2
        nv = 17
        f0 = math.radians(fase)
        B = suaviza(H, 6)
        rnd = np.random.RandomState(semilla)
        k1, k2, k3 = rnd.uniform(0, 6.28, 3)

        def f(u, v):
            th = math.radians(th0) + u * vueltas * 2 * math.pi
            w = np.sin((v * 2 - 1) * math.pi / 2)  # más malla en los cantos
            punta = paso(np.minimum(u, 1 - u) * abs(vueltas) * 6.28, 0.0, 0.45)
            an = ancho * (1 + 0.20 * np.sin(th * 1.3 + k1) + 0.12 * np.sin(th * 2.9 + k2)) * (0.45 + 0.55 * punta)
            zc = z0 + (z1 - z0) * u + sesgo * np.sin(th - f0) + 0.0011 * np.sin(th * 2 + k3)
            z = zc + w * an / 2 + 0.0003 * np.sin(th * 5 + k1)
            q = np.stack([np.cos(th), np.sin(th), np.full_like(th, semilla * 3.1)], 1)
            arr = T.ruido((q * np.array((1.4, 1.4, 1)) + np.stack([w * 0, w * 0, w * 1.5], 1)).astype(np.float32), 1.6, 2, semilla)
            pli = 0.0010 * np.sin(w * 4.0 + 1.6 * np.sin(th * 0.8 + k2) + k1) * (1 - np.abs(w) ** 3) * (0.5 + 0.5 * np.sin(th * 1.2 + k3))  # la venda va arrugada a lo largo
            canto = (0.13 + 0.09 * np.sin(th * 2.3 + k2)) * grueso * np.exp(-((np.abs(w) - 0.76) / 0.15) ** 2)  # canto enrollado
            perfil = grueso * np.sqrt(np.clip(1 - np.abs(w) ** 3.6, 0.0, 1)) + canto + pli + 0.0006 * arr
            return punto_pierna(th, z, leer(B, th, z) + perfil * punta - 0.0016 * (1 - punta) + 0.0004)

        o = T.superficie("tira%d" % len(tiras), f, n, nv, grosor=grueso + 0.0006)
        # apuntar lo que ocupa
        uu, vv = np.meshgrid(np.linspace(0, 1, n * 3), np.linspace(0, 1, 60))
        uu, vv = uu.ravel(), vv.ravel()
        th = math.radians(th0) + uu * vueltas * 2 * math.pi
        w = vv * 2 - 1
        an = ancho * (1 + 0.13 * np.sin(th * 1.3 + k1) + 0.10 * np.sin(th * 2.9 + k2))
        z = z0 + (z1 - z0) * uu + sesgo * np.sin(th - f0) + 0.0011 * np.sin(th * 2 + k3) + w * an / 2
        i = np.clip(((z - Z0) / (Z1 - Z0) * (NZ - 1)).round().astype(int), 0, NZ - 1)
        j = (th / (2 * math.pi) * NT).round().astype(int) % NT
        sube = leer(B, th, z) + 0.50 * grueso * np.clip(1 - np.abs(w) ** 7, 0.35, 1)
        np.maximum.at(H, (i, j), sube)
        base = T.rgb_hex(np.clip(T.hex_rgb(VENDA) * (1 + tono), 0, 1)) if tono > -0.15 else T.rgb_hex(T.hex_rgb('#a9825a') * (1.24 + tono))
        at = np.empty(len(o.data.vertices) * 3, np.float32)
        o.data.attributes["uv_sup"].data.foreach_get("vector", at)
        ww = np.abs(np.sin((at.reshape(-1, 3)[:, 1] * 2 - 1) * math.pi / 2))
        gastar(o, base, "#d3b686", "#5f452b", 5, 22, 0.8,
               lambda co, c: mez(mez(c, "#7a5b39", (T.ruido(co, 36, 3, semilla) - 0.05) * 0.9), "#d8ba88", np.exp(-((ww - 0.74) / 0.12) ** 2) * 0.55) * (1 - 0.55 * paso(ww, 0.90, 1.0))[:, None])
        tiras.append(T.poner(o, M["venda"]))

    # capa de abajo: aros anchos que se montan unos sobre otros y tapan casi toda la media
    for i, (z, an, se, fa, gr, to) in enumerate((
            (0.1000, 0.0185, 0.0030, 20, 0.0026, -0.27), (0.1240, 0.0195, -0.0045, 80, 0.0028, -0.23), (0.1120, 0.0170, 0.0050, 150, 0.0026, -0.29),
            (0.1480, 0.0200, 0.0040, 290, 0.0028, -0.25), (0.1365, 0.0165, -0.0060, 30, 0.0026, -0.22), (0.1690, 0.0190, 0.0050, 200, 0.0028, -0.23),
            (0.1590, 0.0175, -0.0040, 110, 0.0026, -0.24))):
        tira(150 + 47 * i, 1.12, z, z - 0.0020, an, se, fa, gr, semilla=20 + i, tono=to)
    # cruces por encima
    tira(200, 1.55, 0.170, 0.110, 0.0095, 0.005, 40, 0.0032, semilla=1, tono=0.04)
    tira(-40, 1.60, 0.108, 0.166, 0.0115, 0.004, 200, 0.0032, semilla=2, tono=0.07)
    tira(230, 1.10, 0.1290, 0.1330, 0.0085, 0.0095, 220, 0.0034, semilla=14, tono=0.05)
    tira(150, 1.10, 0.1500, 0.1450, 0.0120, 0.0065, 300, 0.0036, semilla=3)
    tira(170, 1.12, 0.1150, 0.1125, 0.0120, 0.0040, 70, 0.0040, semilla=4, tono=0.04)
    # tobillo, gruesas
    tira(210, 1.10, 0.0965, 0.0940, 0.0125, 0.0030, 250, 0.0060, semilla=6)
    tira(120, 1.15, 0.0800, 0.0785, 0.0140, 0.0020, 40, 0.0068, semilla=7, tono=0.04)
    tira(160, 1.05, 0.0895, 0.0880, 0.0085, 0.0062, 15, 0.0040, semilla=8, tono=0.02)
    # bajo la rodilla, la vuelta gorda
    tira(100, 1.12, 0.1950, 0.1925, 0.0155, 0.0030, 30, 0.0066, semilla=9)
    tira(220, 1.15, 0.1750, 0.1725, 0.0160, 0.0030, 200, 0.0074, semilla=10, tono=0.03)
    tira(180, 1.08, 0.1870, 0.1840, 0.0120, 0.0090, 325, 0.0046, semilla=11, tono=-0.03)
    tira(140, 1.10, 0.1815, 0.1800, 0.0085, 0.0070, 130, 0.0040, semilla=12, tono=0.04)
    ob = T.juntar("Vendas_I", [me] + tiras)
    ob["zona"] = "pierna_I"
    guardar_trozo("vendas")


# ------------------------------------------------------------------ zapato
TALON = np.array((0.1125, 0.0325))
_a = math.radians(17.5)
E_S = np.array((math.sin(_a), -math.cos(_a)))      # del talón a la punta
E_T = np.array((math.cos(_a), math.sin(_a)))       # hacia fuera
HUELLA = [((0.000, 0.000), 0.0225), ((0.050, 0.001), 0.0215), ((0.108, 0.005), 0.0325), ((0.152, 0.001), 0.0245)]
# altura del empeine según s
EMPEINE = [(-0.03, 0.074), (0.040, 0.076), (0.052, 0.070), (0.062, 0.0620), (0.078, 0.0500), (0.100, 0.0385), (0.120, 0.0325),
           (0.145, 0.0280), (0.165, 0.0255), (0.180, 0.0215)]


def z_local(p):
    x, y = p[:, 0] - TALON[0], p[:, 1] - TALON[1]
    return np.stack([x * E_S[0] + y * E_S[1], x * E_T[0] + y * E_T[1], p[:, 2]], 1).astype(np.float32)


def z_mundo(q):
    q = np.atleast_2d(np.asarray(q, np.float64))
    return np.stack([TALON[0] + q[:, 0] * E_S[0] + q[:, 1] * E_T[0], TALON[1] + q[:, 0] * E_S[1] + q[:, 1] * E_T[1], q[:, 2]], 1)


def huella(q):
    p2 = q.copy()
    p2[:, 2] = 0
    d = None
    for (a, ra), (b, rb) in zip(HUELLA[:-1], HUELLA[1:]):
        di = T.capsula(p2, (*a, 0), (*b, 0), ra, rb)
        d = di if d is None else T.union_s(d, di, 0.02)
    return d


def cuello_zapato(q):
    """Altura del borde de la boca: alto detrás, bajo a los lados, alto delante."""
    s = q[:, 0]
    return tabla(s, [(-0.03, 0.0660), (-0.012, 0.0630), (0.005, 0.0545), (0.022, 0.0520), (0.036, 0.0590), (0.048, 0.0690), (0.07, 0.074)])[0]


def f_empeine(q):
    fp = huella(q)
    z = q[:, 2]
    e = np.clip(-(fp + 0.0008) / (0.0300 - 0.010 * paso(q[:, 0], 0.12, 0.165)), 0, 1)
    lomo = np.power(np.maximum(1 - np.square(1 - e), 0), 0.56)
    top = 0.0095 + (tabla(q[:, 0], EMPEINE)[0] - 0.0095) * lomo
    cuerpo = T.inter_s(fp + 0.0008, (z - top) * 0.62, 0.003)
    tob = T.capsula(q, (0.001, 0.0, 0.020), (0.0195, 0.0005, 0.080), 0.0232, 0.0245)
    tal = np.maximum(T.capsula(q, (0.0, 0.0, 0.014), (0.045, 0.001, 0.014), 0.0218, 0.0205), -z)
    d = T.union_s(np.maximum(cuerpo, 0.034 - q[:, 0]), T.union_s(tob, tal, 0.012), 0.012)
    return d


def f_zapato(p):
    q = z_local(p)
    d = f_empeine(q)
    z = q[:, 2]
    c = cuello_zapato(q)
    # la piel llega hasta el tobillo: sin hueco alrededor, con el borde vuelto y el forro hundido
    e = elipse2(q[:, 0] - 0.0203, q[:, 1] + 0.0006, np.full(len(q), 0.0202, np.float32), np.full(len(q), 0.0186, np.float32))
    tapa = c - 0.0040 * paso(-d, 0.0030, 0.0065) + 0.0065 * paso(-e, -0.0050, -0.0005)
    sh = np.where(q[:, 0] < 0.056, T.inter_s(d, z - tapa, 0.0022), d)
    sh = T.resta_s(sh, np.maximum(np.maximum(e, 0.036 - z), d + 0.0032), 0.0010)
    labio = np.sqrt(np.square(d + 0.0014) + np.square(z - c + 0.0012)) - 0.0034
    labio = np.maximum(labio, q[:, 0] - 0.047)
    sh = T.union_s(sh, labio, 0.0022)
    return np.maximum(sh, 0.0065 - z) * 0.75


def f_suela(p):
    q = z_local(p)
    fp = huella(q) - 0.0028
    z = q[:, 2] - 0.0045 * paso(q[:, 0], 0.125, 0.182)  # la punta despega un poco
    w = T.inter_s(fp, np.abs(z - 0.0062) - 0.0032, 0.0038)
    tac = T.inter_s(np.maximum(fp + 0.0002, q[:, 0] - 0.040), np.abs(q[:, 2] - 0.0036) - 0.0036, 0.0022)
    med = T.inter_s(np.maximum(fp + 0.0010, 0.045 - q[:, 0]), np.abs(z - 0.0032) - 0.0030, 0.0022)
    return T.union(w, tac, med) * 0.9


def zapato():
    T.nueva()
    T.coleccion("zapato")
    M = mats()
    mn, mx = (0.078, -0.150, -0.002), (0.206, 0.066, 0.084)
    up = T.malla_sdf("Zapato_I", f_zapato, mn, mx, voxel=0.0012, suavizar=2)

    def sobre(s, t):
        """Punto de la piel del zapato a partir de (s, t) mirando desde arriba, en local."""
        z = np.linspace(0.085, 0.004, 160)
        q = np.stack([np.full(160, s), np.full(160, t), z], 1).astype(np.float32)
        d = f_empeine(q)
        k = np.argmax(d < 0) if (d < 0).any() else 159
        return (s, t, float(z[k]))

    def lin(pts):
        out = []
        for a in pts:
            out.append(sobre(*a) if len(a) == 2 else a)
        return z_mundo(np.array(out, float))

    # costuras (surco y canto levantado) y arrugas de flexión
    COS = [lin([(0.040, -0.028, 0.010), (0.062, -0.0245, 0.022), (0.082, -0.017), (0.094, 0.002), (0.084, 0.022),
                (0.066, 0.0265, 0.022), (0.046, 0.0275, 0.010)]),
           lin([(0.020, 0.026, 0.050), (0.012, 0.025, 0.032), (0.022, 0.024, 0.010)]),
           lin([(0.020, -0.026, 0.050), (0.012, -0.025, 0.032), (0.022, -0.024, 0.010)]),
           lin([(-0.0225, 0.0, 0.010), (-0.0225, 0.0, 0.035), (-0.015, 0.0, 0.062)])]
    FLE = [(lin([(0.093, -0.025), (0.102, -0.006), (0.101, 0.014), (0.088, 0.031)]), 0.0060, 0.0020),
           (lin([(0.110, -0.028), (0.119, -0.008), (0.121, 0.014), (0.110, 0.035)]), 0.0066, 0.0022),
           (lin([(0.134, 0.028), (0.133, 0.014), (0.127, 0.002)]), 0.0050, 0.0016)]
    cost = np.zeros(len(up.data.vertices), np.float32)

    def fn(co, no):
        h = 0.0006 * T.ruido(co, 34, 2, 5) + 0.0002 * T.ruido(co, 150, 2, 6)
        for i, P in enumerate(COS):
            d, u = dist_curva(co, P, 6, 0.010)
            h -= np.exp(-(d / 0.0008) ** 2) * 0.0013
            h += np.exp(-((d - 0.0018) / 0.0012) ** 2) * 0.0006
            cost[:] = np.maximum(cost, np.exp(-(d / 0.0011) ** 2))
        for i, (P, w, prof) in enumerate(FLE):
            d, u = dist_curva(co, P, 6, w * 3)
            b = np.maximum(np.sin(np.clip(u, 0, 1) * math.pi), 0) ** 0.5
            h -= (np.exp(-(d / (w * 0.45)) ** 2) - 0.7 * np.exp(-((d - w * 1.25) / (w * 0.7)) ** 2)) * prof * b
        return h

    desplazar(up, fn)

    def extra(co, c):
        q = z_local(co)
        p = paso(q[:, 0], 0.125, 0.17) * (0.45 + 0.6 * T.ruido(co, 45, 3, 8))
        c = mez(c, ZAPATO_CLARO, p * 0.6)
        c = mez(c, "#2b1a12", (1 - paso(q[:, 2], 0.009, 0.018)) * 0.6)
        dentro = paso(-f_empeine(q), 0.0030, 0.0060) * (q[:, 0] < 0.055)
        c = mez(c, "#2c1b12", dentro * 0.8)
        return mez(c, "#1f120c", cost * 0.75)

    gastar(up, ZAPATO, ZAPATO_CLARO, "#24150e", 5, 40, 0.85, extra)
    T.poner(up, M["zapato"])
    hil = []
    for i, P in enumerate(COS[:3]):
        P2 = P.copy()
        q = z_local(P2.astype(np.float32)).astype(float)
        q[:, 0] += 0.0030 if i == 0 else -0.0028
        h = T.puntadas("pz", list(z_mundo(q)), up, 0.0040, 0.0026, 0.00045, "punto", azar=0.08, semilla=i, lados=6)
        hil.append(T.poner(h, M["lazo"]))
    su = T.malla_sdf("suela", f_suela, (0.078, -0.150, -0.003), (0.206, 0.066, 0.018), voxel=0.0012, suavizar=2)
    desplazar(su, lambda co, no: 0.0005 * T.ruido(co, 90, 2, 4) + 0.0002 * T.ruido(co, 35, 2, 7))
    gastar(su, "#523626", "#a87e52", "#20130c", 5, 30, 0.9)
    T.poner(su, M["suela"])
    # pespunte del cerco
    a = np.linspace(0, 2 * math.pi, 60, endpoint=False)
    # lengüeta: asoma por delante de la boca
    def leng(p):
        q = z_local(p)
        c = T.tubo_curva(q, [(0.076, 0.0015, 0.0480), (0.0610, 0.001, 0.0590), (0.0510, 0.001, 0.0650), (0.0455, 0.0005, 0.0700)],
                         [0.010, 0.0145, 0.0165, 0.0130], aplastado=0.22, arriba=(0.7, 0, 0.7))
        # caña blanda: rodea el tobillo y cierra la boca hasta la venda, arrugada
        s, tt, z = q[:, 0] - 0.0203, q[:, 1] + 0.0006, q[:, 2]
        th = np.arctan2(tt, s)
        ar = 0.0011 * np.sin(z * 620 + 1.6 * np.sin(th * 2 + 0.6) + 0.8 * np.sin(th * 3))
        ab = 0.0030 * paso(-z, -0.064, -0.050)  # se abre hacia la boca del zapato
        e = elipse2(s, tt, 0.0216 + ab, 0.0199 + ab) - ar
        alto = 0.0665 + 0.0060 * np.cos(th) + 0.0010 * np.sin(th * 3 + 1)
        cana = T.inter_s(np.abs(e) - 0.0021, np.maximum(z - alto, 0.044 - z), 0.0022)
        return T.union_s(c, cana, 0.0040) * 0.75

    le = T.malla_sdf("lengueta", leng, (0.085, -0.075, 0.030), (0.170, 0.050, 0.10), voxel=0.0010, suavizar=2)
    desplazar(le, lambda co, no: 0.0006 * T.ruido(co, 60, 2, 9))
    gastar(le, "#4a3123", "#87603c", "#1f120c", 5, 30, 0.8)
    T.poner(le, M["zapato"])
    za = T.juntar("Zapato_I", [up, su, le] + hil)
    za["zona"] = "pie_I"

    # cordones: dos cruces y lazo, posados en el empeine; cada pie lleva el suyo (el derecho se modela aquí y se refleja)
    R = 0.00125

    def cordones(nombre, k, lazos, cabos, semilla):
        rnd = np.random.RandomState(semilla)
        cor = []

        def tendido(pts, r, alza):
            """pts (s, t) en planta; alza(u): cuánto se separa de la piel."""
            P = T.catmull([(a, b, 0.0) for a, b in pts], 8)[0]
            P = z_mundo(np.array([(a, b, sobre(a, b)[2] + 0.002) for a, b, _ in P]))
            S, Nn = T.adherir(P, za)
            u = np.linspace(0, 1, len(P))
            P = S + Nn * (r * 0.8 + np.array([alza(x) for x in u]) + 0.00025 * np.sin(u * 17 + semilla))[:, None]
            for _ in range(3):
                P[1:-1] = 0.5 * P[1:-1] + 0.25 * (P[2:] + P[:-2])
            cor.append(T.poner(T.tubo("cor", P, r, lados=10, seg=2), M["lazo"]))

        for n, (s0, s1) in enumerate(((0.0715, 0.0655), (0.0810, 0.0745))):
            for sg in (1, -1):
                a, b = rnd.uniform(-0.0012, 0.0012, 2)
                tendido([(s0 + a, -sg * 0.0140), ((s0 + s1) / 2, sg * 0.0006), (s1 + b, sg * 0.0140)], R,
                        lambda x, sg=sg: (0.0014 if sg > 0 else 0.0) * math.sin(math.pi * x) - 0.0032 * abs(2 * x - 1) ** 10)
        for i, L in enumerate(lazos):
            tendido([(k[0] + a, k[1] + b) for a, b in L], R * 1.05, lambda x: 0.0026 * abs(2 * x - 1) ** 6 + 0.0008 + (0.0068 if x < 0.5 else 0.0026) * math.sin(math.pi * 2 * x) ** 2)
        for i, L in enumerate(cabos):
            tendido([(k[0] + a, k[1] + b) for a, b in L], R, lambda x: 0.0026 * (1 - x) ** 2 + 0.0004)
        c = z_mundo([(k[0], k[1], 0)])[0]
        c[2] = z_mundo([sobre(*k)])[0][2]
        c = T.adherir([c], za, 0.0024)[0][0]
        kl = z_local(c[None].astype(np.float32))[0]
        cor.append(T.poner(T.malla_sdf("nudo", lambda p: (lambda q: T.union_s(
            T.elipsoide(q, kl, (0.0036, 0.0048, 0.0033)),
            T.toro(q, kl + np.array((0.0005, 0, 0.0006), np.float32), 0.0032, 0.0014, (0, 60, 20)), 0.0008))(z_local(p)),
            c - 0.009, c + 0.009, voxel=0.0005), M["lazo"]))
        o = T.juntar(nombre, cor)
        o["zona"] = "pie_I"

    cordones("Cordones_I", (0.0590, 0.001),
             [[(0, 0.001), (-0.0005, 0.0060), (0.0030, 0.0135), (0.0110, 0.0200), (0.0200, 0.0215), (0.0230, 0.0165), (0.0160, 0.0095), (0.0070, 0.0040), (0.0008, 0.001)],
              [(0, -0.001), (0.0005, -0.0060), (0.0050, -0.0125), (0.0130, -0.0170), (0.0195, -0.0170), (0.0205, -0.0125), (0.0140, -0.0075), (0.0060, -0.0030), (0.0008, -0.001)]],
             [[(0.001, 0.0005), (0.0110, 0.0020), (0.0220, 0.0045), (0.0310, 0.0110)],
              [(0.001, -0.0005), (0.0110, -0.0012), (0.0215, -0.0045), (0.0290, -0.0040)]], 3)
    cordones("Cordones_D", (0.0605, -0.0010),
             [[(0, 0.001), (0.0010, 0.0060), (0.0060, 0.0120), (0.0130, 0.0150), (0.0180, 0.0135), (0.0170, 0.0090), (0.0100, 0.0050), (0.0008, 0.001)],
              [(0, -0.001), (-0.0010, -0.0070), (0.0020, -0.0150), (0.0110, -0.0215), (0.0220, -0.0225), (0.0265, -0.0170), (0.0180, -0.0095), (0.0080, -0.0040), (0.0008, -0.001)]],
             [[(0.001, 0.0005), (0.0100, 0.0008), (0.0200, 0.0040), (0.0260, 0.0125)],
              [(0.001, -0.0005), (0.0120, -0.0020), (0.0250, -0.0020), (0.0360, 0.0020)]], 8)
    guardar_trozo("zapato")


# ------------------------------------------------------------------ montaje
TROZOS = {"pantalon": pantalon, "faldon": faldon, "funda": funda, "vendas": vendas, "zapato": zapato}


def montar():
    T.nueva()
    col = T.coleccion("piernas")
    for n in TROZOS:
        with bpy.data.libraries.load(os.path.join(TMP, n + ".blend"), link=False) as (de, a):
            a.objects = [o for o in de.objects if not o.startswith("_")]
        for o in a.objects:
            col.objects.link(o)
    # un solo juego de materiales
    M = {m.name: m for m in mats().values()}
    for o in list(col.objects):
        for s in o.material_slots:
            s.material = M.setdefault(s.material.name.split(".")[0], s.material)
    for m in list(bpy.data.materials):
        if m.users == 0:
            bpy.data.materials.remove(m)
    for o in list(col.objects):
        if o.name == "Cordones_D":  # modelado como pie izquierdo: se lleva al derecho
            o.name = "cordones_src"
            T.reflejar(o, "Cordones_D")["zona"] = "pie_D"
            bpy.data.objects.remove(o)
        elif o.name.endswith("_I") and o.name != "Cordones_I":
            r = T.reflejar(o, o.name[:-2] + "_D")
            r["zona"] = o["zona"].replace("_I", "_D")
    tot = 0
    for o in col.objects:
        ab, inv, vol = T.revisar(o)
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        tot += n
        print("OBJ %-22s %8d tri  zona %-9s abiertas %d invertidas %d" % (o.name, n, o["zona"], ab, inv))
    print("OBJ TOTAL %d tri, z minima %.4f" % (tot, min(T._verts(o)[0][:, 2].min() for o in col.objects)))
    T.guardar_parte("piernas")


def ver(vistas):
    if "piernas" not in bpy.data.collections:
        T.nueva()
        T.cargar_partes(["piernas"])
    if "conjunto" in vistas and len(vistas) > 1:
        ver([v for v in vistas if v != "conjunto"])
        vistas = ["conjunto"]
    if "conjunto" in vistas:  # con el resto del cuerpo, para ver qué tapa cada cosa
        T.cargar_partes(["torso", "cabeza", "gorro"])
        for v in ("frente", "espalda", "lado"):
            T.comparar(v, "pier_conj_" + v, ESC, MUE)
        T.comparar("cadera_espalda", "pier_conj_cadera_espalda", ESC, MUE)
        T.hoja("pier_conj_juego", (0, 0, 0.5), 0.85, ((20, 30), (70, 30), (-60, 30), (160, 40)), 640, 860, muestras=MUE)
        return
    for v in vistas or ["cadera", "cadera_espalda", "piernas", "piernas_lado", "hoja"]:
        if v in T.VISTAS:
            T.comparar(v, "pier_" + v, ESC, MUE)
        elif v == "hoja":
            T.hoja("pier_hoja", (0, -0.02, 0.25), 0.44, ((0, 5), (40, 10), (90, 5), (140, 15), (180, 5)), 640, 900, escala=ESC / 3 + 0.1,
                   muestras=MUE)
        elif v == "tres":
            T.hoja("pier_tres", (0, -0.02, 0.25), 0.40, ((40, 10), (140, 15), (40, 40)), 900, 1150, muestras=MUE)
        elif v == "camara":
            T.hoja("pier_camara", (0, -0.02, 0.25), 0.44, ((40, 40), (-40, 10), (140, 40)), 800, 900, muestras=MUE)
        elif v == "funda":
            T.hoja("pier_funda", (0.085, -0.05, 0.44), 0.19, ((0, 5), (40, 15), (75, 10), (30, 50)), 640, 800, muestras=MUE)
        elif v == "boca":
            for o in bpy.data.objects:
                if o.name.startswith("Mango"):
                    o.hide_render = True
            T.hoja("pier_boca", (0.085, -0.05, 0.45), 0.16, ((0, 5), (30, 50)), 700, 800, muestras=MUE)
        elif v == "cordones":
            T.hoja("pier_cordones", (0, -0.03, 0.04), 0.42, ((0, 5), (0, 35)), 1400, 560, muestras=MUE)
        elif v == "zapatos":
            T.hoja("pier_zapatos", (0.130, -0.03, 0.05), 0.25, ((0, 5), (40, 25), (90, 3), (150, 20)), 700, 560, muestras=MUE)


if __name__ == "__main__":
    if "todo" in QUE:
        QUE = list(TROZOS) + ["montar"]
    i = QUE.index("ver") if "ver" in QUE else len(QUE)
    for q in QUE[:i]:
        with T.cronometro(q):
            montar() if q == "montar" else TROZOS[q]()
    if i < len(QUE):
        with T.cronometro("ver"):
            ver(QUE[i + 1:])
