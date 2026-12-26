# -*- coding: utf-8 -*-
"""Coloca la víbora sobre una curva 3D y saca las posturas de la lámina.

La función central es colocar(): recibe puntos de control que empiezan en la NUCA y van hacia la
cola, orienta el lomo (transporte paralelo desde la cola, normales y torsión) y devuelve una
transformación por hueso (rígida más escala: sección "grosor" y largo "estiro"). Si sobra curva se
corta por la cola y si falta se prolonga en línea recta.

Las posturas están en posturas.json, compuestas a mano mirando el dibujo:
  "trazo"   (principal) puntos en píxeles del recorte: [px, py, modo, valor, lomo]; ver resolver().
  "puntos"  + "normales" en el mundo; con "por_punto": true cada normal va en su punto de control.
  "grosor" / "grosor_inicio" escala de sección (general / lista para los primeros huesos),
  "estiro"  alargado máximo por hueso (número o lista hueso a hueso), "suaviza" redondeo de codos,
  "parpados" 0 abiertos .. 1 cerrados.
metricas() mide ángulos entre huesos y autocruces.

  blender --background output/vibora_modelo/vibora_rig.blend --python herramientas/blender/vibora/poses.py
        -- [principal cabeza enroscada excavando tendida]     (sin argumentos: todas)
"""
import json
import math
import os
import sys
import bpy
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util
import forma
import esqueleto as esq

AQUI = os.path.dirname(os.path.abspath(__file__))
JSON = os.path.join(AQUI, "posturas.json")
OBJETIVO = np.array([0.0, 0.0, 0.35])      # punto al que miran las cámaras de las posturas
# tamaño de referencia (px de ref/*_grande.png) de cada vista
LIENZOS = {"principal": (1600, 1386), "cabeza": (1600, 1300), "enroscada": (1600, 974), "excavando": (1600, 867),
           "tendida": (1600, 700)}


def leer():
    """posturas.json. Las posturas con "trazo" (compuestas a mano sobre el dibujo) se resuelven aquí
    a "puntos" y "normales" en el mundo."""
    with open(JSON, encoding="utf-8") as f:
        datos = json.load(f)
    for d in datos.values():
        if "trazo" in d:
            resolver(d)
    return datos


def resolver(d):
    """"trazo": [[px, py, modo, valor, lomo], ...] de la nuca a la cola, en px del recorte de la lámina.
    modo "p": valor = profundidad respecto al plano del objetivo (positivo = más lejos);
    modo "z": valor = altura del eje sobre el suelo. lomo = [derecha, arriba, hacia la cámara] o null."""
    cam = d["camara"]
    di, r, u, C = camara(cam)
    f = cam["esc"] * cam["dist"]
    puntos, normales = [], []
    for px, py, modo, valor, lomo in d["trazo"]:
        rayo = -di + r * (px - cam["cx"]) / f - u * (py - cam["cy"]) / f
        t = cam["dist"] + valor if modo == "p" else (valor - C[2]) / rayo[2]
        puntos.append((C + rayo * t).tolist())
        normales.append(None if lomo is None else _n(r * lomo[0] + u * lomo[1] + di * lomo[2]).tolist())
    d["puntos"], d["normales"] = puntos, normales


def _n(v):
    return v / max(np.linalg.norm(v), 1e-9)


# ---------------------------------------------------------------- curva
def curva(puntos, paso=0.01, largo=None, marcas=False, suaviza=0.0):
    """Catmull-Rom centrípeta por los puntos, remuestreada cada 'paso'. -> (M, 3)
    Con marcas=True devuelve además la longitud de arco a la que cae cada punto de control.
    suaviza: sigma (unidades de arco) de un filtro que reparte los giros cerrados en más huesos."""
    p = np.array(puntos, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    trozos = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        t1 = max(np.linalg.norm(b - a), 1e-4) ** 0.5
        t2 = t1 + max(np.linalg.norm(c - b), 1e-4) ** 0.5
        t3 = t2 + max(np.linalg.norm(d - c), 1e-4) ** 0.5
        t = np.linspace(t1, t2, 24, endpoint=False)[:, None]
        A1 = a + (b - a) * t / t1
        A2 = b + (c - b) * (t - t1) / (t2 - t1)
        A3 = c + (d - c) * (t - t2) / (t3 - t2)
        B1 = A1 + (A2 - A1) * t / t2
        B2 = A2 + (A3 - A2) * (t - t1) / (t3 - t1)
        trozos.append(B1 + (B2 - B1) * (t - t1) / (t2 - t1))
    q = np.vstack(trozos + [p[-2][None]])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    largo = largo or (forma.LARGO - esq.D_NUCA)
    s_control = s[::24].copy()
    if suaviza > 0:
        u = np.arange(0, s[-1] + 0.01, 0.01)
        g = np.stack([np.interp(u, s, q[:, k]) for k in range(3)], axis=1)
        n = int(3 * suaviza / 0.01)
        w = np.exp(-0.5 * (np.arange(-n, n + 1) * 0.01 / suaviza) ** 2)
        antes, despues = 2 * g[0] - g[n:0:-1], 2 * g[-1] - g[-2:-n - 2:-1]     # los extremos no se mueven
        g2 = np.vstack([antes, g, despues])
        q = np.stack([np.convolve(g2[:, k], w / w.sum(), "valid") for k in range(3)], axis=1)
        s2 = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
        s_control, s = np.interp(s_control, u, s2), s2
    if s[-1] < largo:                                   # falta curva: se prolonga recta
        t = q[-1] - q[-2]
        t[2] = 0
        q = np.vstack([q, q[-1] + _n(t) * (largo - s[-1] + paso)])
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    u = np.arange(0, largo + paso / 2, paso)
    res = np.stack([np.interp(u, s, q[:, k]) for k in range(3)], axis=1)
    return (res, s_control) if marcas else res


def lomos(c, normales=None, torsion=None, s_normales=None):
    """Dirección del lomo en cada punto de la curva densa: transporte paralelo desde la cola."""
    t = np.gradient(c, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    res = np.zeros_like(c)
    arriba = np.array([0.0, 0.0, 1.0])
    for i in range(len(c) - 1, -1, -1):
        arriba = arriba - t[i] * arriba.dot(t[i])
        arriba = arriba / max(math.sqrt(arriba.dot(arriba)), 1e-9)
        res[i] = arriba
    f = np.linspace(0, 1, len(c))
    if normales is not None and s_normales is not None:  # una normal por punto de control, en su sitio
        s = np.arange(len(c)) * 0.01
        con = [(a, _n(np.array(v, float))) for a, v in zip(s_normales, normales) if v is not None]
        if con:
            xs = [a for a, _ in con]
            imp = np.stack([np.interp(s, xs, [v[k] for _, v in con]) for k in range(3)], axis=1)
            g = np.exp(-0.5 * (np.arange(-20, 21) / 9.0) ** 2)     # giro repartido, sin saltos
            imp = np.stack([np.convolve(np.pad(imp[:, k], 20, "edge"), g / g.sum(), "valid") for k in range(3)], axis=1)
            for i in range(len(c)):
                res[i] = _n(imp[i] - t[i] * imp[i].dot(t[i]))
    elif normales is not None:                            # normal impuesta por punto (None = libre)
        k = np.linspace(0, 1, len(normales))
        for i in range(len(c)):
            n = np.zeros(3)
            peso = 0.0
            for j, v in enumerate(normales):
                w = max(0.0, 1 - abs(f[i] - k[j]) * (len(normales) - 1))
                if v is not None:
                    n += w * _n(np.array(v, float))
                    peso += w
            if peso > 0:
                res[i] = _n(res[i] * (1 - peso) + n)
    if torsion is not None and len(torsion):            # grados de giro alrededor de la curva
        a = np.radians(np.interp(f, np.linspace(0, 1, len(torsion)), torsion))[:, None]
        res = res * np.cos(a) + np.cross(t, res) * np.sin(a)
    res -= t * (res * t).sum(axis=1, keepdims=True)
    res /= np.maximum(np.linalg.norm(res, axis=1, keepdims=True), 1e-9)
    return res


def direccion(giro, cabeceo):
    """giro 0 = mira a -Y (hacia la cámara de frente), 90 = a -X (izquierda)."""
    g, c = math.radians(giro), math.radians(cabeceo)
    return np.array([-math.sin(g) * math.cos(c), -math.cos(g) * math.cos(c), math.sin(c)])


def _rigida(R, desde, hasta):
    T = np.eye(4)
    T[:3, :3] = R
    T[:3, 3] = hasta - R @ desde
    return T


def _giro_x(grados, centro):
    a = math.radians(grados)
    R = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    c = np.array(centro, float)
    return _rigida(R, c, c)


def estiramientos(estiro):
    """Largo de cada hueso (factor). Entra poco a poco desde la nuca para que no haya saltos.
    Una lista da el factor hueso a hueso (si es corta se repite el último)."""
    if isinstance(estiro, (list, tuple)):
        return [estiro[min(i, len(estiro) - 1)] for i in range(esq.N_COL)]
    return [1 + (estiro - 1) * min(0.4 + 0.2 * i, 1.0) for i in range(esq.N_COL)]


def gruesos(grosor, inicio=None):
    """Escala de sección de cada hueso. 'inicio' sustituye a los primeros (cuello engordado)."""
    g = [1 + (grosor - 1) * min(0.45 + 0.28 * i, 1.0) for i in range(esq.N_COL)]
    if inicio:
        g[:len(inicio)] = inicio
    return g


def colocar(puntos, cabeza=(0, 0, 0), boca=0.0, torsion=None, normales=None, adelanto=None, colmillos=None, grosor=1.0,
            estiro=1.0, inicio=None, por_punto=False, parpados=0.0, suaviza=0.0):
    """-> {hueso: matriz 4x4 (reposo en el mundo -> postura)}.

    puntos: de la nuca (primero) a la cola. cabeza: (giro, cabeceo, alabeo) en grados.
    boca: grados de apertura. colmillos: 0..1 desplegados (por defecto según la boca).
    grosor: escala de la sección de la columna; entra poco a poco desde la nuca.
    estiro: alargado máximo de cada hueso a lo largo. por_punto: cada normal va en su punto de control.
    parpados: 0 ojos abiertos, 1 cerrados."""
    ly = estiramientos(estiro)
    ge = gruesos(grosor, inicio)
    juntas = [0.0]
    for largo_h, k in zip(esq.LARGOS, ly):
        juntas.append(juntas[-1] + largo_h * k)
    c, marcas = curva(puntos, largo=juntas[-1], marcas=True, suaviza=suaviza)
    up = lomos(c, normales, torsion, marcas if por_punto else None)
    s = np.arange(len(c)) * 0.01
    P = np.stack([np.interp(juntas, s, c[:, k]) for k in range(3)], axis=1)
    T = {"Raiz": np.eye(4)}
    for i, nom in enumerate(esq.NOMBRES_COL):
        y = _n(P[i + 1] - P[i])
        m = (juntas[i] + juntas[i + 1]) / 2
        z = np.array([np.interp(m, s, up[:, k]) for k in range(3)])
        z = _n(z - y * z.dot(y))
        x = np.cross(y, z)
        g = ge[i]
        R = np.stack([x, y, z], axis=1) @ np.diag([g, ly[i], g])
        T[nom] = _rigida(R, np.array(esq.junta(nom)), P[i])
    giro, cabeceo, alabeo = cabeza
    f = direccion(giro, cabeceo)
    z = np.array([0.0, 0.0, 1.0]) - f * f[2]
    z = _n(z)
    a = math.radians(alabeo)
    z = z * math.cos(a) + np.cross(f, z) * math.sin(a)
    f0, z0 = np.array([0.0, -1.0, 0.0]), np.array([0.0, 0.0, 1.0])
    R = np.stack([f, z, np.cross(f, z)], axis=1) @ np.stack([f0, z0, np.cross(f0, z0)], axis=1).T
    nuca = P[0] + (np.array(adelanto) if adelanto is not None else 0)
    T["Cabeza"] = _rigida(R, np.array(esq.junta("Cabeza")), nuca)
    T["Mandibula"] = T["Cabeza"] @ _giro_x(boca, esq.BISAGRA)
    desp = min(boca / 25.0, 1.0) if colmillos is None else colmillos
    for n, h in esq.BISAGRA_COLMILLO.items():
        T[n] = T["Cabeza"] @ _giro_x(-forma.PLIEGUE * desp, h)
    for n in esq.PARPADOS:
        T[n] = T["Cabeza"] @ esq.parpado(n, parpados)
    return T


def postura(nombre, datos=None):
    d = datos or leer()[nombre]
    return colocar(d["puntos"], d.get("cabeza", (0, 0, 0)), d.get("boca", 0), d.get("torsion"),
                   d.get("normales"), grosor=d.get("grosor", 1.0), estiro=d.get("estiro", 1.0),
                   inicio=d.get("grosor_inicio"), por_punto="trazo" in d or d.get("por_punto", False), parpados=d.get("parpados", 0.0),
                   suaviza=d.get("suaviza", 0.0))


def radio_en(d):
    """Radio medio de la sección de reposo a la distancia d del morro (unidades)."""
    u = forma.U0 + d / forma.K
    ht, hb, _, _ = forma.alturas(u)
    return (forma.SEMIANCHO(u) + (ht - hb) / 2) / 2 * forma.K


def metricas(T):
    """Medidas de una postura: largo, gruesos, ángulos entre vecinos y autocruce de la línea central.
    cruce = mínimo de distancia / suma de radios entre tramos no vecinos (< 1 = se atraviesan)."""
    pts, rad, arco, dirs, rolls = [], [], [], [], []
    s = 0.0
    for i, n in enumerate(esq.NOMBRES_COL):
        j = np.array(esq.junta(n))
        M = T[n]
        a = (M @ np.append(j, 1))[:3]
        b = (M @ np.append(j + (0, esq.LARGOS[i], 0), 1))[:3]
        g = np.linalg.norm(M[:3, 0])
        largo = np.linalg.norm(b - a)
        dirs.append(_n(b - a))
        rolls.append(_n(M[:3, 2]))
        for t in (0.0, 0.25, 0.5, 0.75):
            d = esq.D_COL[i] + t * esq.LARGOS[i]
            pts.append(a + (b - a) * t)
            rad.append(radio_en(d) * g)
            arco.append(s + t * largo)
        s += largo
    pts, rad, arco = np.array(pts), np.array(rad), np.array(arco)
    dist = np.linalg.norm(pts[:, None] - pts[None], axis=2)
    suma = rad[:, None] + rad[None]
    lejos = (np.abs(arco[:, None] - arco[None]) > 1.7 * suma) & (rad[:, None] > 0.06) & (rad[None] > 0.06)
    q = np.where(lejos, dist / suma, 9.0)
    i, j = np.unravel_index(np.argmin(q), q.shape)
    angulos = [math.degrees(math.acos(float(np.clip(a.dot(b), -1, 1)))) for a, b in zip(dirs, dirs[1:])]
    giros = [math.degrees(math.acos(float(np.clip(a.dot(b), -1, 1)))) for a, b in zip(rolls, rolls[1:])]
    grueso = 2 * np.median(rad[arco < 0.75 * s])
    return {"largo": s, "gruesos": s / grueso, "angulo_max": max(angulos), "angulo_en": int(np.argmax(angulos)),
            "giro_max": max(giros), "cruce": float(q[i, j]), "cruce_en": (int(i // 4), int(j // 4)),
            "hueco": float(dist[i, j] - suma[i, j])}


def reposo():
    return {n: np.eye(4) for n in esq.HUESOS}


# ---------------------------------------------------------------- Blender
def aplicar(T, escalas=None):
    """Escribe la postura en los huesos de pose."""
    ob = bpy.data.objects["Esqueleto"]
    rest = {b.name: b.matrix_local.copy() for b in ob.data.bones}
    mundo = {n: Matrix([[float(x) for x in f] for f in T[n]]) @ rest[n] for n in esq.HUESOS}
    for n in esq.HUESOS:
        p = esq.PADRE[n]
        base = rest[n].inverted() @ mundo[n] if p is None else \
            (rest[p].inverted() @ rest[n]).inverted() @ (mundo[p].inverted() @ mundo[n])
        pb = ob.pose.bones[n]
        pb.location = base.to_translation()
        pb.rotation_quaternion = base.to_quaternion()
        extra = (escalas or {}).get(n, (1, 1, 1))
        pb.scale = [a * b for a, b in zip(base.to_scale(), extra)]
    bpy.context.view_layer.update()


def camara(cam):
    """cam: az, el, dist, esc (px/unidad en el objetivo), cx, cy (px del lienzo donde cae el objetivo)."""
    az, el = math.radians(cam["az"]), math.radians(cam["el"])
    d = np.array([math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)])
    r = np.array([math.cos(az), math.sin(az), 0.0])
    u = np.cross(d, r)
    return d, r, u, OBJETIVO + d * cam["dist"]


def render(cam, lienzo, ancho=None):
    """Renderiza con la cámara ajustada -> (rgb sobre fondo, alfa)."""
    import luces
    luces.preparar()
    W, H = lienzo
    ancho = ancho or W
    alto = int(round(H * ancho / W))
    d, _, _, C = camara(cam)
    o = bpy.context.scene.camera
    o.data.type = "PERSP"
    o.data.sensor_fit = "HORIZONTAL"
    o.data.sensor_width = 36
    o.data.lens = 36 * cam["esc"] * cam["dist"] / W
    o.data.shift_x = -(cam["cx"] - W / 2) / W
    o.data.shift_y = (cam["cy"] - H / 2) / W
    o.location = Vector(C)
    o.rotation_euler = (-Vector(d)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    res = luces._render(ancho, alto)
    o.data.shift_x = o.data.shift_y = 0
    return res


# ---------------------------------------------------------------- comparaciones
def _lado_a_lado(ref, rgb):
    h = rgb.shape[0]
    sep = np.zeros((h, 8, 3), np.float32) + 0.35
    return np.hstack([util.escalar(ref, rgb.shape[1], h), sep, rgb])


def _sombra(rgb, alfa, T, cam, lienzo):
    """Sombra de contacto suave: una mancha en el suelo bajo cada tramo apoyado, asomando un poco
    hacia la cámara; se apaga según se separa el vientre del suelo."""
    W, H = lienzo
    d, r, u, C = camara(cam)
    f = cam["esc"] * cam["dist"]
    h, w = alfa.shape
    k = w / W
    yy, xx = np.mgrid[0:h, 0:w]
    hacia = _n(np.array([d[0], d[1], 0.0]))
    mapa = np.zeros((h, w), np.float32)
    for i, n in enumerate(esq.NOMBRES_COL):
        j = np.array(esq.junta(n))
        g = np.linalg.norm(T[n][:3, 0])
        for t in (0.0, 0.33, 0.66):
            p = (T[n] @ np.append(j + (0, t * esq.LARGOS[i], 0), 1))[:3]
            rad = radio_en(esq.D_COL[i] + t * esq.LARGOS[i]) * g
            fuerza = min(max(1 - (p[2] - rad - 0.03) / 0.16, 0.0), 1.0)
            if fuerza <= 0:
                continue
            q = np.array([p[0], p[1], 0.0]) + hacia * rad * 0.45 - C
            z = -q.dot(d)
            px, py = (cam["cx"] + f * q.dot(r) / z) * k, (cam["cy"] - f * q.dot(u) / z) * k
            rx = 1.45 * rad * f / z * k
            ry = rx * 0.50
            m = np.clip(1.35 - np.sqrt(((xx - px) / rx) ** 2 + ((yy - py) / ry) ** 2), 0, 1)
            mapa = np.maximum(mapa, m * fuerza)
    mapa *= np.clip(np.minimum(np.minimum(xx, w - 1 - xx), h - 1 - yy) / (0.03 * w), 0, 1)
    s = (mapa * (1 - alfa) * 0.34)[:, :, None]
    return rgb * (1 - s)


def _desvanecer(rgb, alfa):
    """El dibujo de la cabeza se funde con el fondo por abajo y por la derecha; aquí igual."""
    import luces
    h, w = alfa.shape
    y, x = np.mgrid[0:h, 0:w] * (1600.0 / w)
    borde = np.minimum((1280 - y - 0.12 * (x - 900)) / 150.0, (1540 - x - 0.25 * y + 150) / 130.0)
    k = np.clip(borde, 0, 1)
    k = (k * k * (3 - 2 * k)).astype(np.float32)[:, :, None]
    return rgb * k + luces.FONDO * (1 - k), alfa * k[:, :, 0]


def vista(nombre, ancho=1200):
    """Renderiza una postura de la lámina tal como se compara -> (rgb, alfa)."""
    import atrezo
    datos = leer()[nombre]
    lienzo = LIENZOS[nombre]
    cuerpo = bpy.data.objects["Vibora"]
    extras = []
    if nombre == "excavando":
        cuerpo.hide_render = True
        extras = atrezo.excavacion(datos)
    else:
        T = postura(nombre, datos)
        aplicar(T)
        if nombre == "enroscada":
            extras = atrezo.piedra(datos, T)
    rgb, alfa = render(datos["camara"], lienzo, ancho)
    if nombre == "principal":
        rgb = _sombra(rgb, alfa, T, datos["camara"], lienzo)
    if nombre == "cabeza":
        rgb, alfa = _desvanecer(rgb, alfa)
    cuerpo.hide_render = False
    atrezo.borrar(extras)
    aplicar(reposo())
    return rgb, alfa


def comparar(nombre):
    ancho = 1200
    rgb, alfa = vista(nombre, ancho)
    ref = util.cargar(os.path.join(util.REF, nombre + "_grande.png"))[:, :, :3]
    W, H = LIENZOS[nombre]
    ref = ref[:H]
    util.guardar(os.path.join(util.SALIDA, "cmp_%s.png" % nombre), _lado_a_lado(ref, rgb))
    if nombre in ("principal", "enroscada"):
        m = util.cargar(os.path.join(util.REF, nombre + "_mask.png"))[:, :, :3]
        k = 1600 / m.shape[1]
        m = util.escalar(m, 1600, int(m.shape[0] * k))[:H]
        mr = util.escalar(m, rgb.shape[1], rgb.shape[0])[:, :, 0] > 0.5
        mm = alfa > 0.5
        iou = (mr & mm).sum() / (mr | mm).sum()
        sil = np.empty(rgb.shape, np.float32)
        sil[:] = (0.88, 0.84, 0.83)
        sil[mr & mm] = (0.45, 0.45, 0.45)
        sil[mr & ~mm] = (0.9, 0.1, 0.1)
        sil[mm & ~mr] = (0.1, 0.3, 0.95)
        util.guardar(os.path.join(util.SALIDA, "sil_%s.png" % nombre), sil)
        with open(os.path.join(util.SALIDA, "iou_%s.txt" % nombre), "w") as f:
            f.write("%.4f\n" % iou)
        print("IOU", nombre, round(float(iou), 4))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for v in args or ["principal", "cabeza", "enroscada", "excavando"]:
        comparar(v)
