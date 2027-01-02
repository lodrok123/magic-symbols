"""HACE UNA PRENDA SENCILLA A MANO, sin Meshy: un PAÑO (delantal) o un CINTO que se apoya en otra prenda ya encajada (2/1/2027, mouras).

    blender -b -P herramientas/rig/pano_sobre.py -- <kit.json> <pieza>        (lo llama herramientas/rig/instalar_kit.py)

Los delantales de Meshy salen como conos cerrados y no asientan sobre la falda. Aquí el paño es una rejilla que cae sobre la forma de la
prenda de debajo (rayos desde fuera; envolvente de los pliegues, alisada, más una holgura), lleva sus mismos pesos —se mueve con ella, no se
atraviesan— y el dibujo del recorte de la referencia entero, sin deformar. En el kit, la pieza lleva "a_mano" en vez de "modo":
  "a_mano": {"tipo": "pano", "sobre": ["<pieza>", ...], "z": [abajo, arriba], "ancho": [medio ancho abajo, medio ancho arriba], "x": 0,
             "dibujo": "<recorte.png>", "esquinas": [[x, y] arriba izq., arriba dcha., abajo dcha., abajo izq. en píxeles del recorte],
             "curva": [arriba, abajo] (píxeles que baja el centro de cada borde), "fuera": 0.010}
  "a_mano": {"tipo": "cinto", "sobre": [...], "z": [abajo, arriba], "centro": [x, y], "dibujo": ..., "frente": [x0, y0, x1, y1] (el trozo del
             recorte con la hebilla, píxeles), "angulo": 50 (grados a cada lado que ocupa ese trozo), "cuero": [x0, y0, x1, y1] (un trozo liso
             para el resto), "fuera": 0.010, "giro": 0 (grados: dónde queda la hebilla), "inclina": 0 (metros que baja hacia +X)}
Medidas en metros, Z arriba, −Y delante. Escribe arte/meshy/entrada/jugadora_intermedia/ropa/<pieza>/ como encajar_ropa.py."""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
ROPA = "arte/meshy/entrada/jugadora_intermedia/ropa"
LADO = 1024


def cargar_prendas(nombres: list):
    """Las prendas de debajo juntas: árbol de caras, caras, pesos por vértice (con los huesos por nombre) y la lista de huesos."""
    vs, ts, pesos, huesos = [], [], [], []
    for n in nombres:
        r = "%s/%s/%s.entera.json" % (ROPA, n, n)
        d = json.load(open(r if os.path.exists(r) else r.replace(".entera", "")))
        base = len(vs)
        vs += [Vector(p) for p in d["pos"]]
        ts += [tuple(base + i for i in d["idx"][k:k + 3]) for k in range(0, len(d["idx"]) - 2, 3)]
        for h in d["huesos"]:
            if h not in huesos:
                huesos.append(h)
        for j, w in zip(d["joints"], d["weights"]):
            pesos.append({d["huesos"][a]: b for a, b in zip(j, w) if b > 0.0})
    # Las mangas no cuentan: un cinto va alrededor del talle, no de los brazos.
    brazo = [sum(b for h, b in q.items() if "Arm" in h or "Hand" in h) > 0.12 for q in pesos]
    ts = [t for t in ts if not any(brazo[i] for i in t)]
    return BVHTree.FromPolygons(vs, ts), ts, vs, pesos, huesos


def pesos_en(punto, cara, ts, vs, pesos) -> dict:
    t = ts[cara]
    ds = [1.0 / max((vs[i] - punto).length, 1e-4) for i in t]
    res = {}
    for i, k in zip(t, ds):
        for h, w in pesos[i].items():
            res[h] = res.get(h, 0.0) + w * k / sum(ds)
    return res


def alisar(m, veces, cerrado):
    for _ in range(veces):
        p = np.pad(m, ((1, 1), (0, 0)), mode="edge")
        m = (p[:-2] + 2 * p[1:-1] + p[2:]) / 4.0
        p = np.concatenate([m[:, -1:], m, m[:, :1]], axis=1) if cerrado else np.pad(m, ((0, 0), (1, 1)), mode="edge")
        m = (p[:, :-2] + 2 * p[:, 1:-1] + p[:, 2:]) / 4.0
    return m


def envolvente(m, r, cerrado):
    """El máximo de la vecindad: lo que sobresalen los pliegues."""
    for _ in range(r):
        p = np.pad(m, ((1, 1), (0, 0)), mode="edge")
        m = np.maximum(np.maximum(p[:-2], p[1:-1]), p[2:])
        p = np.concatenate([m[:, -1:], m, m[:, :1]], axis=1) if cerrado else np.pad(m, ((0, 0), (1, 1)), mode="edge")
        m = np.maximum(np.maximum(p[:, :-2], p[:, 1:-1]), p[:, 2:])
    return m


def rellenar(m):
    """Los rayos que no dieron en nada toman el valor vecino."""
    while np.isnan(m).any() and not np.isnan(m).all():
        p = np.pad(m, 1, constant_values=np.nan)
        v = np.stack([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]])
        cuenta = (~np.isnan(v)).sum(axis=0)
        media = np.where(cuenta > 0, np.nansum(v, axis=0) / np.maximum(cuenta, 1), np.nan)
        m = np.where(np.isnan(m), media, m)
    return m


def tomar(a, x, y):
    """Color (bilineal) del recorte `a` (fila 0 arriba) en píxeles."""
    h, w = a.shape[:2]
    x, y = np.clip(x, 0, w - 1.001), np.clip(y, 0, h - 1.001)
    x0, y0 = x.astype(int), y.astype(int)
    fx, fy = (x - x0)[..., None], (y - y0)[..., None]
    return (a[y0, x0] * (1 - fx) + a[y0, x0 + 1] * fx) * (1 - fy) + (a[y0 + 1, x0] * (1 - fx) + a[y0 + 1, x0 + 1] * fx) * fy


def guardar(ruta, a):
    """`a`: color como se ve (sRGB, 0..1), fila 0 arriba."""
    img = bpy.data.images.new("s", a.shape[1], a.shape[0], alpha=False)
    img.colorspace_settings.name = "Non-Color"
    plano = np.ones((a.shape[0], a.shape[1], 4), dtype=np.float32)
    plano[:, :, :3] = a[::-1]
    img.pixels.foreach_set(plano.ravel())
    img.filepath_raw = ruta
    img.file_format = "PNG"
    img.save()


def main() -> None:
    kit, pieza = sys.argv[sys.argv.index("--") + 1:][:2]
    c = json.load(open(kit, encoding="utf-8"))[pieza]["a_mano"]
    from colocar_kit import dibujo_de
    lineal, _caja, _m = dibujo_de(c["dibujo"])                       # fila 0 abajo, lineal, sin fondo crema
    lineal = np.clip(lineal, 0.0, 1.0)[::-1]
    dib = np.where(lineal <= 0.0031308, lineal * 12.92, 1.055 * lineal ** (1 / 2.4) - 0.055)
    arbol, ts, vs, pesos, huesos = cargar_prendas(c["sobre"])
    fuera = float(c.get("fuera", 0.010))
    z0, z1 = c["z"]
    cinto = c["tipo"] == "cinto"
    # "ancho": [abajo, arriba], o el perfil entero, [[z, medio ancho], ...] de abajo arriba (un mandil con peto); "bordes" es lo mismo en el
    # recorte: [[y, x izquierda, x derecha], ...] de arriba abajo, en vez de "esquinas".
    perfil = [] if cinto else c["ancho"] if isinstance(c["ancho"][0], list) else [[z0, c["ancho"][0]], [z1, c["ancho"][1]]]
    nu, nv = (72, 6) if cinto else (28, 40)
    filas, cols = nv + 1, nu if cinto else nu + 1
    hondo, pes = np.full((filas, cols), np.nan), [[None] * cols for _ in range(filas)]
    dirs = np.zeros((filas, cols, 2))
    alto = np.zeros((filas, cols))
    for i in range(filas):
        v = i / nv                                                    # 0 arriba
        for j in range(cols):
            if cinto:
                ang = 2 * math.pi * j / nu                            # 0 = delante, crece hacia +X
                d = Vector((math.sin(ang), 0.0, math.cos(ang)))
                y = z1 + (z0 - z1) * v - float(c.get("inclina", 0.0)) * math.sin(ang)
                o = Vector((c.get("centro", [0, 0])[0], y, -c.get("centro", [0, 0])[1]))
                loc, _n, cara, _d = arbol.ray_cast(o + d * 0.6, -d, 0.6)
                dirs[i, j] = (d.x, d.z)
                valor = (loc - o).length if loc is not None else None
            else:
                y = z1 + (z0 - z1) * v
                medio = float(np.interp(y, [q[0] for q in perfil], [q[1] for q in perfil]))
                x = float(c.get("x", 0.0)) + medio * (2.0 * j / nu - 1.0)
                dirs[i, j] = (x, 0.0)
                loc, _n, cara, _d = arbol.ray_cast(Vector((x, y, 1.0)), Vector((0, 0, -1)), 1.4)
                valor = loc.z if loc is not None else None
            alto[i, j] = y
            if valor is not None:
                hondo[i, j] = valor
                pes[i][j] = pesos_en(loc, cara, ts, vs, pesos)
    print("PANO %s: %d de %d rayos dan en %s" % (pieza, int((~np.isnan(hondo)).sum()), hondo.size, ", ".join(c["sobre"])))
    h = alisar(envolvente(rellenar(hondo), 1 if cinto else 2, cinto), 3 if cinto else 5, cinto)
    h = np.maximum(h, np.nan_to_num(hondo, nan=-9.0) - fuera * 0.3) + fuera
    if cinto:                                                         # una correa no entra en los huecos entre prenda y prenda: casi vertical
        h = h.max(axis=0, keepdims=True) * 0.85 + h * 0.15
    if cinto:                                                         # el canto del cinto se mete hacia la cintura: tiene grueso
        h[0] -= fuera * 1.3
        h[-1] -= fuera * 1.3
    P = np.zeros((filas, cols, 3))
    cx, cz = c.get("centro", [0, 0])[0], -c.get("centro", [0, 0])[1]
    for i in range(filas):
        for j in range(cols):
            P[i, j] = (cx + dirs[i, j, 0] * h[i, j], alto[i, j], cz + dirs[i, j, 1] * h[i, j]) if cinto else (dirs[i, j, 0], alto[i, j], h[i, j])
    # Pesos: los de la prenda de debajo, con los huecos del vecino más cercano, alisados por filas.
    W = np.full((filas, cols, len(huesos)), np.nan)
    for i in range(filas):
        for j in range(cols):
            if pes[i][j] is not None:
                W[i, j] = [pes[i][j].get(k, 0.0) for k in huesos]
    for k in range(len(huesos)):
        W[:, :, k] = alisar(rellenar(W[:, :, k]), 4, cinto)
    if cinto:                                                         # la correa no se dobla a lo ancho: cada tramo, con un solo peso
        W[:] = W.mean(axis=0, keepdims=True)
    W /= np.maximum(W.sum(axis=2, keepdims=True), 1e-6)
    uu = cols + 1 if cinto else cols                                  # el cinto cierra con la primera columna repetida (costura de la textura)
    idc = [j % cols for j in range(uu)]
    dv = np.gradient(P, axis=0)
    du = (np.roll(P, -1, axis=1) - np.roll(P, 1, axis=1)) if cinto else np.gradient(P, axis=1)
    N = np.cross(dv, du)
    N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9)
    pos, nor, uvs, joints, weights, idx = [], [], [], [], [], []
    for i in range(filas):
        for jj, j in enumerate(idc):
            pos.append([float(q) for q in P[i, j]])
            nor.append([float(q) for q in N[i, j]])
            uvs.append([jj / (uu - 1), i / nv])
            orden = np.argsort(-W[i, j])[:4]
            w = W[i, j][orden]
            joints.append([int(q) for q in orden] + [0] * (4 - len(orden)))
            weights.append([float(q) for q in w / w.sum()] + [0.0] * (4 - len(orden)))
    for i in range(nv):
        for j in range(uu - 1):
            a, b, e, f = i * uu + j, i * uu + j + 1, (i + 1) * uu + j, (i + 1) * uu + j + 1
            idx += [a, b, e, b, f, e]                                 # Godot: caras en el sentido de las agujas del reloj
    # Textura: el dibujo entero en el cuadrado UV.
    # El cinto es una tira: con una textura cuadrada, el mipmap de lo alto emborrona lo largo (la hebilla se perdía).
    # (1024 de largo: montar_ropa_glb.gd pone CUADRADA toda textura más ancha.)
    tv, tu = (64, 1024) if cinto else (LADO, LADO)
    V, U = np.meshgrid((np.arange(tv) + 0.5) / tv, (np.arange(tu) + 0.5) / tu, indexing="ij")
    if cinto:
        g = (U * 360.0 - float(c.get("giro", 0.0)) + 180.0) % 360.0 - 180.0      # 0 = la hebilla; + hacia la izquierda de ella
        medio = float(c.get("angulo", 50))
        x0, y0, x1, y1 = c["frente"]
        delante = tomar(dib, x0 + (g / medio * 0.5 + 0.5) * (x1 - x0), y0 + V * (y1 - y0))
        q0, r0, q1, r1 = c["cuero"]
        paso = np.abs(np.mod(g / 22.0, 2.0) - 1.0)
        resto = tomar(dib, q0 + paso * (q1 - q0), r0 + V * (r1 - r0))
        t = np.clip((np.abs(g) - medio * 0.92) / (medio * 0.08), 0, 1)[..., None]
        tex = delante * (1 - t) + resto * t
    else:
        bordes = c.get("bordes")
        if not bordes:
            (ax, ay), (bx, by), (dx, dy), (ex, ey) = c["esquinas"]
            bordes = [[(ay + by) / 2, ax, bx], [(ey + dy) / 2, ex, dx]]
        ys = [q[0] for q in bordes]
        s = 2 * U - 1
        arco = (1 - s * s) * (c.get("curva", [0, 0])[0] * (1 - V) + c.get("curva", [0, 0])[1] * V)
        fila = ys[0] + (ys[-1] - ys[0]) * V
        izq, der = np.interp(fila, ys, [q[1] for q in bordes]), np.interp(fila, ys, [q[2] for q in bordes])
        tex = tomar(dib, izq + (der - izq) * U, fila + arco)
    salida = "%s/%s" % (ROPA, pieza)
    os.makedirs(salida, exist_ok=True)
    guardar(os.path.abspath(salida + "/ropa_basecolor.png"), tex.astype(np.float32))
    guardar(os.path.abspath(salida + "/ropa_normal.png"), np.full((64, 64, 3), (0.5, 0.5, 1.0), dtype=np.float32))
    json.dump({"nombre": pieza, "huesos": huesos, "pos": pos, "nor": nor, "uv": uvs, "joints": joints, "weights": weights, "idx": idx},
              open("%s/%s.json" % (salida, pieza), "w"))
    print("HECHA %s: %d triángulos" % (pieza, len(idx) // 3))


main()
