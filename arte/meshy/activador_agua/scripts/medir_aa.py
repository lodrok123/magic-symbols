# Medidas del activador de agua (7/12/2026): lo que necesita el agua del juego para ir POR DENTRO de cada pieza. Lo usan `preparar.py` (piezas de
# Meshy, ruinas) y `piezas_bioma.py` (bosque y cueva, modeladas aquí), para que todas se midan igual. Unidades de Blender; las listas que van a
# `medidas.json` salen en ejes de Godot (x, y arriba, z hacia la cámara) con `A.g` / `t3`.
import os, sys, math, json
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun_aa as A
C = A.C
g = A.g

MEDIDAS = os.path.join(A.AQUI, "..", "piezas", "medidas.json")


def r4(x):
    return round(float(x), 4)


def t3(v):
    return [r4(v.x), r4(v.z), r4(v.y)]


def mover(obs, d):
    for x in obs:
        C.hornear(x)
        x.data.transform(Matrix.Translation(-d))


def nodo_en(ob, centro):
    """El objeto queda con su origen en `centro` (para girarlo o deslizarlo en el juego)."""
    C.hornear(ob)
    ob.data.transform(Matrix.Translation(-centro))
    ob.location = centro


def guardar(nuevas):
    """Mezcla `nuevas` en medidas.json (las demás piezas se quedan como estaban)."""
    M = {}
    if os.path.exists(MEDIDAS):
        with open(MEDIDAS, encoding="utf-8") as f:
            M = json.load(f)
    M.update(nuevas)
    with open(MEDIDAS, "w", encoding="utf-8") as f:
        json.dump(M, f, ensure_ascii=False, indent=1)


def cuenco(t, mn, mx, paso=0.002, umbral_borde=0.55):
    """Boca abierta hacia arriba (embudo, cuenco), que puede estar INCLINADA. Por ángulo, del centro hacia fuera, el perfil del fondo hasta
    la CRESTA del borde. El centro es el del anillo de crestas (se repite tres veces). El agua es horizontal: a un nivel L ocupa, en cada
    ángulo, hasta donde el fondo llega a L; rebosa por la cresta más baja."""
    zmax, zmin = -1e9, 1e9
    pts = []
    for i in range(int((mx.x - mn.x) / paso) + 1):
        for j in range(int((mx.y - mn.y) / paso) + 1):
            x, y = mn.x + i * paso, mn.y + j * paso
            p = A.rayo(t, (x, y, 5.0), (0, 0, -1))
            if p is not None:
                pts.append((x, y, p.z))
                zmax = max(zmax, p.z)
                zmin = min(zmin, p.z)
    # Primera idea del centro: lo alto visto desde arriba (la boca tapa el pie; lo bajo que asoma es el pie o el caño).
    alto_ = [p for p in pts if p[2] > zmin + (zmax - zmin) * 0.5]
    cx = sum(p[0] for p in alto_) / len(alto_); cy = sum(p[1] for p in alto_) / len(alto_)
    lim = max(mx.x - mn.x, mx.y - mn.y)
    zmin = min(p[2] for p in pts if math.hypot(p[0] - cx, p[1] - cy) < lim * 0.15)        # el fondo de la boca
    for vuelta in range(4):
        crestas, r_crestas, perfiles = [], [], []
        for k in range(36):
            a = math.radians(k * 10)
            r, alto, r_alto, prof = 0.0, -1e9, 0.0, []
            while r < lim:
                p = A.rayo(t, (cx + r * math.cos(a), cy + r * math.sin(a), 5.0), (0, 0, -1))
                if p is None:
                    break
                cerca_borde = alto > zmin + (zmax - zmin) * umbral_borde
                if cerca_borde and p.z < alto - 0.008 * paso / 0.002 and r > r_alto + 0.004 * paso / 0.002:
                    break
                if p.z > alto:
                    alto, r_alto = p.z, r
                prof.append((r, p.z))
                r += paso
            crestas.append(alto)
            r_crestas.append(r_alto)
            perfiles.append([q for q in prof if q[0] <= r_alto])
        if vuelta < 3:
            anillo = [(cx + r_crestas[k] * math.cos(math.radians(k * 10)), cy + r_crestas[k] * math.sin(math.radians(k * 10))) for k in range(36)]
            cx = sum(q[0] for q in anillo) / 36; cy = sum(q[1] for q in anillo) / 36
    print("CRESTAS", [round(c, 3) for c in crestas]); print("R_CRESTAS", [round(r, 3) for r in r_crestas])
    k_m = min(range(36), key=lambda k: crestas[k])                 # la cresta más baja: por ahí rebosa (el pico, si lo hay)
    fondo = min(z for prof in perfiles for _, z in prof)
    # perfiles por ángulo (cada 2 pasos), en ejes de Godot: el ángulo k*10 grados se mide desde +X hacia +Y de Blender (= -Z de Godot)
    angs = [[[r4(rr), r4(z)] for rr, z in prof[::2]] + [[r4(prof[-1][0]), r4(prof[-1][1])]] for prof in perfiles]
    return {"centro": Vector((cx, cy, max(crestas))), "borde_alto": max(crestas), "rebosa_alto": crestas[k_m], "radio_boca": sorted(r_crestas)[18],
            "perfil": angs, "fondo": fondo, "muesca_ang": k_m * 10, "muesca_radio": r_crestas[k_m]}


def cano(t, mn, mx, hasta_z, paso=0.0015, asoma=0.03, hondo=0.012):
    """Caño hacia +X: rayos desde +X; la cara del caño es lo que más sale (hasta `asoma` por detrás de lo que más); su agujero, lo que queda
    hundido (`hondo`) dentro de esa cara. Devuelve (x de la cara, y del agujero, z de su suelo, alto y ancho del hueco)."""
    caras = []
    for j in range(int((mx.y - mn.y) / paso) + 1):
        for k in range(int((hasta_z - mn.z) / paso) + 1):
            y, z = mn.y + j * paso, mn.z + k * paso
            p = A.rayo(t, (5.0, y, z), (-1, 0, 0))
            if p is not None:
                caras.append((y, z, p.x))
    xs = max(c[2] for c in caras)
    cara = [c for c in caras if c[2] > xs - asoma]                     # lo que asoma: el caño
    cara_y = (min(c[0] for c in cara), max(c[0] for c in cara)); cara_z = (min(c[1] for c in cara), max(c[1] for c in cara))
    agujero = [c for c in caras if cara_y[0] < c[0] < cara_y[1] and cara_z[0] < c[1] < cara_z[1] and c[2] < xs - hondo]
    if agujero:
        ay = sum(c[0] for c in agujero) / len(agujero)
        az0 = min(c[1] for c in agujero); az1 = max(c[1] for c in agujero)
        ancho = max(c[0] for c in agujero) - min(c[0] for c in agujero)
    else:
        ay = sum(cara_y) / 2; az0 = cara_z[0]; az1 = cara_z[1]; ancho = 0.0
    return xs, ay, az0, az1 - az0, ancho


def seccion(t, a, b, n=160):
    """Corte de un surco entre a y b (puntos en planta): devuelve fondo, labio, centro y anchos (interior a media altura, exterior)."""
    zs = []
    for k in range(n + 1):
        p = a.lerp(b, k / n)
        h = A.rayo(t, (p.x, p.y, 5.0), (0, 0, -1))
        zs.append((p, h.z if h is not None else None))
    con = [(p, z) for p, z in zs if z is not None]
    fondo = min(z for _, z in con[len(con) // 4: 3 * len(con) // 4])
    labio = max(z for _, z in con)
    medio = (fondo + labio) * 0.5
    # el canal: el tramo SEGUIDO bajo la media altura que contiene el punto más hondo del centro (fuera de los labios también baja)
    k0 = min(range(len(con) // 4, 3 * len(con) // 4), key=lambda k: con[k][1])
    i0 = k0
    while i0 > 0 and con[i0 - 1][1] < medio:
        i0 -= 1
    i1 = k0
    while i1 < len(con) - 1 and con[i1 + 1][1] < medio:
        i1 += 1
    dentro = [p for p, z in con[i0:i1 + 1]]
    cen = sum(dentro, Vector()) / len(dentro)
    return {"fondo": fondo, "labio": labio, "centro": cen, "ancho_int": (dentro[-1] - dentro[0]).length,
            "ancho_ext": (con[-1][0] - con[0][0]).length}


def frente(t, bmn, bmx, paso=0.0015):
    """Lo que se ve de frente (rayos desde -Y): [(x, z, y del choque)]."""
    res = []
    for i in range(int((bmx.x - bmn.x) / paso) + 1):
        for k in range(int((bmx.z - bmn.z) / paso) + 1):
            x, z = bmn.x + i * paso, bmn.z + k * paso
            p = A.rayo(t, (x, -50.0, z), (0, 1, 0), 100.0)
            if p is not None:
                res.append((x, z, p.y))
    return res


def ranura(fr, bmn, bmx, paso=0.0015, lim_x=None, hondo=0.012):
    """La ranura de la columna vista de frente: lo hundido respecto a la cara. Alto: las filas en las que casi todo el ancho está hundido, y de
    ellas el tramo seguido más largo. Devuelve (cara_y, x0, x1, z0, z1, y del fondo)."""
    alto = bmx.z - bmn.z
    ys = sorted(c[2] for c in fr if bmn.z + 0.3 * alto < c[1] < bmn.z + 0.8 * alto)
    cara_y = ys[len(ys) // 5]                              # la cara de delante (la mayoría de los rayos)
    lim = lim_x if lim_x is not None else (bmx.x - bmn.x) * 0.35
    hund = [c for c in fr if c[2] > cara_y + hondo and abs(c[0]) < lim and c[1] > bmn.z + 0.08 * alto]
    rx0 = sorted(c[0] for c in hund)[len(hund) // 50]; rx1 = sorted(c[0] for c in hund)[-len(hund) // 50 - 1]
    n_ancho = max(1, int((rx1 - rx0) / paso))
    filas = {}
    for c in hund:
        if rx0 <= c[0] <= rx1:
            filas[round(c[1] / paso)] = filas.get(round(c[1] / paso), 0) + 1
    buenas = sorted(k for k, n in filas.items() if n >= 0.7 * n_ancho)
    mejor, actual = [], []
    for k in buenas:
        actual = actual + [k] if actual and k == actual[-1] + 1 else [k]
        if len(actual) > len(mejor):
            mejor = actual
    rz0, rz1 = mejor[0] * paso, mejor[-1] * paso
    r_fondo = sorted(c[2] for c in hund)[len(hund) // 2]
    return cara_y, rx0, rx1, rz0, rz1, r_fondo


def entrada(fr, emn, emx, hondo=0.006):
    """La boca de la entrada de abajo: lo hundido dentro de la silueta de su pieza. Devuelve (x, z del suelo, alto, ancho)."""
    ent = [c for c in fr if emn.x < c[0] < emx.x and emn.z < c[1] < emx.z]
    ent_cara = min(c[2] for c in ent)
    hueco = [c for c in ent if c[2] > ent_cara + hondo]
    if hueco:
        return (sum(c[0] for c in hueco) / len(hueco), min(c[1] for c in hueco),
                max(c[1] for c in hueco) - min(c[1] for c in hueco), max(c[0] for c in hueco) - min(c[0] for c in hueco))
    return (emn.x + emx.x) / 2, emn.z, emx.z - emn.z, emx.x - emn.x
