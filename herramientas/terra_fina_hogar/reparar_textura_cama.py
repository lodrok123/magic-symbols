"""Quita de la cama las manchas de tela crema que trae Meshy, repintando solo sus téxeles.

Necesita numpy y bpy: se lanza con el Blender (el Python del sistema no los tiene).

    & "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" -b --factory-startup `
        -P herramientas\\terra_fina_hogar\\reparar_textura_cama.py -- [ruta del glb] [--depura carpeta]

Lee las tres texturas ORIGINALES del GLB (así se puede relanzar sin repintar sobre lo repintado) y la
forma de `cama_moura.gltf/.bin`. Escribe `hogar_color.png`, `hogar_metal_rugosidad.png` y
`hogar_normales.png`, sin pérdida y sin gestión de color. No toca geometría, UV ni las otras piezas.
Con `--depura` deja además en esa carpeta la textura de color con cada clase teñida y lo marcado en magenta.
"""
import json
import struct
import sys
import tempfile
import zlib
from pathlib import Path

import bpy
import numpy as np
from mathutils.kdtree import KDTree

RAIZ = Path(__file__).resolve().parents[2]
PIEZAS_DIR = RAIZ / "arte" / "terra_fina_pueblo" / "hogar"
HOJA = "Meshy_AI_Cozy_3D_Still_Life_of_Bread_Grape_Basket_20261230_texture.glb"
LADO = 2048

FUERA, MADERA, CREMA, MANTA = 0, 1, 2, 3

# --- Medidas de la cama (unidades del .gltf; cabecero en -Z) ---
Z_CABECERO = -0.445       # más atrás de esto es el tablero del cabecero
POSTE_X, POSTE_Z = 0.335, -0.365  # caja de los dos postes del cabecero
Y_SABANA = 0.283          # la sábana no baja de aquí; debajo está el larguero
EMBOZO_X, EMBOZO_Z, EMBOZO_Y = 0.41, -0.19, 0.20  # el embozo cuelga por fuera del larguero


def borde_embozo(x):
    """Z del borde del embozo por el lado de los pies (va algo torcido): detrás empieza la manta."""
    return 0.018 - 0.03 * x


# --- Umbrales de color (0-255), medidos en zonas limpias ---
# En la manta se mira la proporción, no el tono: en los pliegues el verde limpio se oscurece y no es mancha.
MANTA_R_MAX, MANTA_VERDOR_MIN, MANTA_G_MAX = 40, 0.55, 88  # limpia: R 7-23, (G-R)/G 0,70-0,85, G 55-74
MADERA_SAT_MIN, MADERA_GR_MAX = 0.52, -40             # madera limpia: saturación >= 0,60, G-R <= -51

EJE_PIES = 0.017          # x del plano de simetría de las patas de los pies
CELDA = 0.004             # rejilla 3D para ensanchar marcas
ANILLOS = (0.66, 0.33)    # mezcla de la costura, por celdas fuera de la marca


# ---------------------------------------------------------------- lectura y escritura

def leer_glb(ruta):
    raw = Path(ruta).read_bytes()
    tam = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + tam]), raw[28 + tam:]


def texturas_originales(ruta):
    """Color, metal-rugosidad y normales del GLB como matrices (fila 0 arriba) de bytes RGB."""
    doc, datos = leer_glb(ruta)
    m = doc["materials"][0]
    pbr = m["pbrMetallicRoughness"]
    salida = []
    with tempfile.TemporaryDirectory() as tmp:
        for i, ref in enumerate((pbr["baseColorTexture"], pbr["metallicRoughnessTexture"], m["normalTexture"])):
            img = doc["images"][doc["textures"][ref["index"]]["source"]]
            v = doc["bufferViews"][img["bufferView"]]
            f = Path(tmp) / ("%d%s" % (i, {"image/jpeg": ".jpg", "image/png": ".png"}[img["mimeType"]]))
            f.write_bytes(datos[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])
            salida.append(leer_imagen(f))
    return salida


def leer_imagen(ruta):
    im = bpy.data.images.load(str(ruta))
    w, h = im.size
    assert (w, h) == (LADO, LADO)
    px = np.empty(w * h * 4, dtype=np.float32)
    im.pixels.foreach_get(px)
    bpy.data.images.remove(im)
    return np.round(px.reshape(h, w, 4)[::-1, :, :3] * 255).astype(np.uint8)


def escribir_png(ruta, a):
    """PNG RGB de 8 bits escrito a mano: nada de gestión de color de Blender."""
    h, w = a.shape[:2]
    filas = a.astype(np.int16)
    filas[1:] -= a[:-1]
    cruda = b"".join(b"\x02" + filas[y].astype(np.uint8).tobytes() for y in range(h))  # filtro «arriba»

    def trozo(t, x):
        return struct.pack(">I", len(x)) + t + x + struct.pack(">I", zlib.crc32(t + x))

    Path(ruta).write_bytes(b"\x89PNG\r\n\x1a\n" + trozo(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                           + trozo(b"IDAT", zlib.compress(cruda, 9)) + trozo(b"IEND", b""))


def malla(nombre):
    doc = json.loads((PIEZAS_DIR / (nombre + ".gltf")).read_text(encoding="utf-8"))
    raw = (PIEZAS_DIR / doc["buffers"][0]["uri"]).read_bytes()

    def acc(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        t = {5126: "<f4", 5125: "<u4"}[a["componentType"]]
        return np.frombuffer(raw, t, a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)

    p = doc["meshes"][0]["primitives"][0]
    return (acc(p["attributes"]["POSITION"]).astype(float), acc(p["attributes"]["NORMAL"]).astype(float),
            acc(p["attributes"]["TEXCOORD_0"]).astype(float), acc(p["indices"]).reshape(-1, 3).astype(np.int64))


def rasterizar(uv, caras, borde=0.9):
    """Por cada téxel cubierto: (fila, columna, cara, pesos baricéntricos).

    Además de los que tienen el centro dentro de un triángulo, coge los que quedan a menos de `borde`
    téxeles de uno: el filtrado de la textura también los lee y, si no, asoman motas en las costuras.
    """
    cara = -np.ones((LADO, LADO), np.int64)
    peso = np.zeros((LADO, LADO, 3))
    q = uv * LADO - 0.5
    t = q[caras]
    ini = np.clip(np.ceil(t.min(1) - borde), 0, LADO).astype(np.int64)
    fin = np.clip(np.floor(t.max(1) + borde), -1, LADO - 1).astype(np.int64)
    tam = fin - ini + 1
    a, ab, ac = t[:, 0], t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]
    det = ab[:, 0] * ac[:, 1] - ac[:, 0] * ab[:, 1]
    vale = np.all(tam > 0, axis=1) & (np.abs(det) >= 1e-12)
    # altura de cada vértice sobre el lado opuesto, en téxeles: convierte pesos en distancias
    lados = np.stack([t[:, 2] - t[:, 1], t[:, 0] - t[:, 2], t[:, 1] - t[:, 0]], axis=1)
    alto = np.abs(det)[:, None] / np.maximum(np.linalg.norm(lados, axis=2), 1e-9)
    lejos = np.full((LADO, LADO), np.inf)
    # los triángulos con la misma caja se pintan de una vez
    for w, h in np.unique(tam[vale], axis=0):
        k = np.nonzero(vale & (tam[:, 0] == w) & (tam[:, 1] == h))[0]
        X = ini[k, 0:1] + np.tile(np.arange(w), h)
        Y = ini[k, 1:2] + np.repeat(np.arange(h), w)
        dx, dy = X - a[k, 0:1], Y - a[k, 1:2]
        u = (dx * ac[k, 1:2] - ac[k, 0:1] * dy) / det[k, None]
        v = (ab[k, 0:1] * dy - dx * ab[k, 1:2]) / det[k, None]
        pesos = np.stack([1 - u - v, u, v], axis=2)
        fuera = np.maximum(-(pesos * alto[k][:, None, :]).min(axis=2), 0)  # 0 = el centro está dentro
        ok = fuera <= borde
        yy, xx, ff = Y[ok], X[ok], fuera[ok]
        ww = np.maximum(pesos[ok], 0)
        ww /= ww.sum(1, keepdims=True)
        ii = np.broadcast_to(k[:, None], ok.shape)[ok]
        orden = np.argsort(-ff, kind="stable")  # el más cercano se escribe el último y gana
        orden = orden[ff[orden] <= lejos[yy[orden], xx[orden]]]
        lejos[yy[orden], xx[orden]] = ff[orden]
        cara[yy[orden], xx[orden]] = ii[orden]
        peso[yy[orden], xx[orden]] = ww[orden]
    fila, col = np.nonzero(cara >= 0)
    return fila, col, cara[fila, col], peso[fila, col], lejos[fila, col]


def unidad(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def tangentes(pos, uv, caras):
    """Tangente y bitangente de cada cara según sus UV (para trasladar el mapa de normales)."""
    e1, e2 = pos[caras[:, 1]] - pos[caras[:, 0]], pos[caras[:, 2]] - pos[caras[:, 0]]
    d1, d2 = uv[caras[:, 1]] - uv[caras[:, 0]], uv[caras[:, 2]] - uv[caras[:, 0]]
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    s = np.sign(det)[:, None]
    t = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) * s
    b = -(e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) * s  # +Y del mapa apunta hacia -v en glTF
    return unidad(t), unidad(b)


# ---------------------------------------------------------------- clases

def cara_de_manta(pos, caras):
    """La manta es la superficie continua de la parte alta, sin saltar el pliegue de su bajo."""
    _, sold = np.unique(np.round(pos, 5), axis=0, return_inverse=True)
    f = sold.reshape(-1)[caras]
    p = pos[caras]
    centro = p.mean(1)
    n = unidad(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]))
    aristas = np.sort(np.stack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]], axis=1).reshape(-1, 2), axis=1)
    duenas = np.repeat(np.arange(len(caras)), 3)
    orden = np.lexsort((aristas[:, 1], aristas[:, 0]))
    aristas, duenas = aristas[orden], duenas[orden]
    igual = np.all(aristas[1:] == aristas[:-1], axis=1)
    vec = [[] for _ in range(len(caras))]
    for a, b in zip(duenas[:-1][igual], duenas[1:][igual]):
        vec[a].append(b)
        vec[b].append(a)
    puede = ((centro[:, 2] > borde_embozo(centro[:, 0]) + 0.006) & (n[:, 1] > -0.55) & (centro[:, 1] > 0.17))
    dentro = puede & (n[:, 1] > 0.7) & (centro[:, 1] > 0.5) & (centro[:, 2] > 0.1)
    pila = list(np.nonzero(dentro)[0])
    while pila:
        a = pila.pop()
        for b in vec[a]:
            if not dentro[b] and puede[b] and n[a] @ n[b] > 0.45:
                dentro[b] = True
                pila.append(b)
    return dentro


def clasificar(P, N, en_manta):
    x, y, z = P.T
    poste = (np.abs(x) > POSTE_X) & (z < POSTE_Z)
    tela = (y > Y_SABANA) | ((np.abs(x) > EMBOZO_X) & (y > EMBOZO_Y) & (z > EMBOZO_Z))
    arco = (z < -0.40) & (y > 0.66)  # el marco redondo del cabecero sobresale un poco
    crema = (z >= Z_CABECERO) & (z < borde_embozo(x) + 0.006) & ~poste & ~arco & tela
    clase = np.full(len(P), MADERA, np.int8)
    clase[crema] = CREMA
    clase[(y > 0.33) & (z > borde_embozo(x) + 0.006)] = MANTA  # ahí arriba no hay madera
    # el panel delantero del cabecero queda en el límite de Z_CABECERO
    clase[(z < -0.435) & (N[:, 2] > 0.8) & (y > 0.55)] = MADERA
    clase[en_manta] = MANTA
    # el revés del bajo, que cuelga por fuera del somier, también es manta
    clase[((np.abs(x) > 0.415) | (z > 0.475)) & (y > 0.17) & (y < 0.36) & (z > borde_embozo(x) + 0.03) & (N[:, 1] < -0.35) & ~poste] = MANTA
    return clase


# ---------------------------------------------------------------- marcas

class Rejilla:
    """Rejilla 3D sobre los téxeles, para ensanchar marcas y contar vecinos sin pasar por UV."""

    def __init__(self, P, celda):
        self.i = np.floor((P - P.min(0)) / celda).astype(np.int64) + 8
        self.forma = tuple(self.i.max(0) + 9)

    def contar(self, sel, radio):
        g = np.zeros(self.forma, np.float32)
        np.add.at(g, tuple(self.i[sel].T), 1)
        for eje in range(3):
            s = np.cumsum(g, axis=eje)
            g = np.roll(s, -radio, eje) - np.roll(s, radio + 1, eje)
        return g[tuple(self.i.T)]


def marcar(P, N, C, clase):
    R, G, B = (C[:, k].astype(float) for k in range(3))
    mx = C.max(1).astype(float)
    sat = (mx - C.min(1)) / np.maximum(mx, 1)
    mala = np.zeros(len(P), bool)
    manta, madera = clase == MANTA, clase == MADERA
    mala[manta] = ((R > MANTA_R_MAX) | ((G - R) < MANTA_VERDOR_MIN * G) | (G > MANTA_G_MAX))[manta]
    mala[madera] = ((sat < MADERA_SAT_MIN) | (G - R > MADERA_GR_MAX))[madera]
    # la estrella de atrás es amarillo claro y está bien: no es una mancha
    x, y, z = P.T
    mala &= ~((z < -0.47) & (N[:, 2] < -0.5) & (np.abs(x) < 0.2) & (y > 0.6))
    mala &= ~((z < Z_CABECERO + 0.03) & (N[:, 2] > 0.5) & (np.abs(x) < 0.19) & (y > 0.55) & (G > 0.5 * R))
    # el fondo del somier, mirando abajo, llegó limpio
    mala &= ~((N[:, 1] < -0.7) & (np.abs(x) < 0.36) & (y < 0.2) & (np.abs(z) < 0.40))
    r = Rejilla(P, 0.008)
    # lo verdoso algo apagado solo es mancha pegado a una de verdad; suelto es sombra del pliegue y, si se
    # repinta, sale un cuadradito
    clara = manta & ((R > 70) | (G - R < 0.2 * G))
    mala &= ~manta | (r.contar(clara, 4) > 0)
    # los restos de raya verde que flotan dentro de una mancha: rodeados de malo, son malos
    cerca_mala, cerca_todo = r.contar(mala & manta, 5), r.contar(manta, 5)
    mala |= manta & (cerca_mala > 0.35 * np.maximum(cerca_todo, 1))
    fina = Rejilla(P, CELDA)
    mezcla = np.zeros(len(P))
    for tipo, ancho in ((MADERA, 1), (MANTA, 2)):
        s = clase == tipo
        m = mala & s
        m = s & (fina.contar(m, ancho) > 0)
        mezcla[m] = 1
        for k, alfa in enumerate(ANILLOS):
            anillo = s & (mezcla == 0) & (fina.contar(m, k + 1) > 0)
            mezcla[anillo] = alfa
    return mezcla


# ---------------------------------------------------------------- de dónde se copia

class Fuente:
    def __init__(self, P, N, indices):
        self.P, self.N, self.indices = P, N, indices
        self.arbol = KDTree(len(indices))
        for k, i in enumerate(indices):
            self.arbol.insert(P[i], k)
        self.arbol.balance()

    def en(self, punto, normal, dist, coseno=0.7):
        """Téxel bueno que esté justo en ese punto y mire hacia donde se espera, o None."""
        for _, k, d in self.arbol.find_n(punto, 12):
            if d > dist:
                return None
            i = self.indices[k]
            if normal is None or self.N[i] @ normal > coseno:
                return i
        return None

    def cercano(self, punto, normal):
        for _, k, _d in self.arbol.find_n(punto, 400):
            i = self.indices[k]
            if self.N[i] @ normal > 0.5:
                return i
        return self.indices[self.arbol.find(punto)[1]]


def veta(p):
    """Eje por el que corre la veta en ese punto de la madera."""
    x, y, z = p
    if abs(x) > 0.32 and (z < POSTE_Z or (z > 0.33 and y < 0.14)):
        return 1                  # postes y patas: vertical
    if z < Z_CABECERO + 0.02 or z > 0.36:
        return 0                  # tablero del cabecero y larguero de los pies
    return 2                      # largueros de los costados


def reflejar(t, a, b):
    """Dobla t dentro de [a, b] en vaivén, para repetir un trozo de tela sin saltos."""
    largo = b - a
    u = (t - a) % (2 * largo)
    return a + (u if u <= largo else 2 * largo - u)


def buscar_origen(P, N, clase, mezcla):
    """Para cada téxel marcado: téxel origen y cómo se ha encontrado (1 simétrico, 2 trasladado, 3 vecino)."""
    destino = np.nonzero(mezcla > 0)[0]
    origen = np.zeros(len(destino), np.int64)
    modo = np.zeros(len(destino), np.int8)
    espejo = np.array([-1.0, 1.0, 1.0])
    fuentes = {t: Fuente(P, N, np.nonzero((clase == t) & (mezcla == 0))[0]) for t in (MADERA, MANTA)}
    # parte de arriba limpia de la manta, mirada en planta: el muestrario de cuadros
    x, y, z = P.T
    arriba = np.nonzero((clase == MANTA) & (mezcla == 0) & (N[:, 1] > 0.8) & (np.abs(x) < 0.34))[0]
    plano = KDTree(len(arriba))
    for k, i in enumerate(arriba):
        plano.insert((P[i, 0], P[i, 2], 0), k)
    plano.balance()

    for j, i in enumerate(destino):
        p, n, tipo = P[i], N[i], clase[i]
        f = fuentes[tipo]
        o = None
        # las patas y el larguero de los pies no están centrados: su plano de simetría va algo desplazado
        for centro in ((EJE_PIES, 0.0) if tipo == MADERA and p[2] > 0.36 else (0.0,)):
            o = f.en(p * espejo + (2 * centro, 0, 0), n * espejo, 0.008)
            if o is not None:
                break
        if o is not None:
            origen[j], modo[j] = o, 1
            continue
        if tipo == MANTA:
            # se «desdobla» la caída sobre la parte de arriba y se toma el mismo cuadro
            u, v = p[0], p[2]
            if n[1] <= 0.75:
                caida = max(0.56 - p[1], 0)
                if abs(n[0]) > abs(n[2]):
                    u = np.sign(p[0]) * (0.28 + caida)
                else:
                    v = 0.40 + caida
            u, v = reflejar(u, -0.30, 0.30), reflejar(v, 0.07, 0.40)
            origen[j], modo[j] = arriba[plano.find((u, v, 0))[1]], 2
            continue
        eje = veta(p)
        for paso in range(1, 40):
            for signo in (1, -1):
                q = p.copy()
                q[eje] += signo * 0.015 * paso
                o = f.en(q, n, 0.012)
                if o is not None:
                    break
            if o is not None:
                break
        if o is not None:
            origen[j], modo[j] = o, 2
        else:
            origen[j], modo[j] = f.cercano(p, n), 3
    return destino, origen, modo


def estrella_delantera(P, N, clase, mezcla, destino, origen, modo):
    """La estrella que da a la almohada sale borrosa: se calca el panel de la cara de atrás (misma x, y)."""
    x, y, z = P.T
    dentro = np.minimum.reduce([0.235 - np.abs(x), y - 0.565, 0.93 - y])  # distancia al borde del recorte
    panel = np.nonzero((clase == MADERA) & (z < -0.44) & (N[:, 2] > 0.5) & (dentro > 0))[0]
    atras = np.nonzero((z < -0.47) & (N[:, 2] < -0.5) & (np.abs(x) < 0.26) & (y > 0.53) & (y < 0.96))[0]
    arbol = KDTree(len(atras))
    for k, i in enumerate(atras):
        arbol.insert((P[i, 0], P[i, 1], 0), k)
    arbol.balance()
    copia = np.array([atras[arbol.find((P[i, 0], P[i, 1], 0))[1]] for i in panel])
    mezcla[panel] = np.clip(dentro[panel] / 0.012, 0.1, 1)
    quedan = ~np.isin(destino, panel)
    return (np.concatenate([destino[quedan], panel]), np.concatenate([origen[quedan], copia]),
            np.concatenate([modo[quedan], np.full(len(panel), 4, np.int8)]))


# ---------------------------------------------------------------- principal

def reparar(ruta_glb=None, depura=None):
    ruta_glb = Path(ruta_glb) if ruta_glb else Path.home() / "Downloads" / HOJA
    originales = texturas_originales(ruta_glb)
    color, metal, normales = originales

    pos, nor, uv, caras = malla("cama_moura")
    fila, col, cara, peso, lejos = rasterizar(uv, caras)
    ocupado = np.zeros((LADO, LADO), bool)  # téxeles de las otras ocho piezas
    for f in PIEZAS_DIR.glob("*.gltf"):
        if f.stem != "cama_moura":
            _, _, uv_otra, caras_otra = malla(f.stem)
            of2, oc2, _, _, _ = rasterizar(uv_otra, caras_otra)
            ocupado[of2, oc2] = True
    mio = (lejos == 0) | ~ocupado[fila, col]
    fila, col, cara, peso = fila[mio], col[mio], cara[mio], peso[mio]
    P = np.einsum("ij,ijk->ik", peso, pos[caras[cara]])
    N = unidad(np.einsum("ij,ijk->ik", peso, nor[caras[cara]]))
    C = color[fila, col]
    clase = clasificar(P, N, cara_de_manta(pos, caras)[cara])
    mezcla = marcar(P, N, C, clase)

    if depura:
        d = color.copy()
        tinte = np.array([[0, 0, 0], [255, 40, 40], [60, 120, 255], [40, 230, 60]], float)
        t = C * 0.6 + tinte[clase] * 0.4
        t[mezcla == 1] = (255, 0, 255)
        d[fila, col] = t.astype(np.uint8)
        Path(depura).mkdir(parents=True, exist_ok=True)
        escribir_png(Path(depura) / "depura_color.png", d)

    destino, origen, modo = buscar_origen(P, N, clase, mezcla)
    destino, origen, modo = estrella_delantera(P, N, clase, mezcla, destino, origen, modo)
    alfa = mezcla[destino][:, None]
    nuevas = [a.copy() for a in originales]
    of, oc, df, dc = fila[origen], col[origen], fila[destino], col[destino]
    for k in (0, 1):
        nuevas[k][df, dc] = np.round(originales[k][df, dc] * (1 - alfa) + originales[k][of, oc] * alfa)

    # Normales: cada cara tiene su propio marco tangente, así que el vector se pasa por el espacio del objeto.
    T, B = tangentes(pos, uv, caras)

    def marco(idx):
        n = N[idx]
        t = T[cara[idx]]
        t = unidad(t - n * np.sum(t * n, axis=1, keepdims=True))
        b = np.cross(n, t)
        b *= np.where(np.sum(b * B[cara[idx]], axis=1, keepdims=True) < 0, -1, 1)
        return t, b, n

    v = normales[of, oc] / 127.5 - 1
    t, b, n = marco(origen)
    objeto = t * v[:, :1] + b * v[:, 1:2] + n * v[:, 2:]
    objeto[modo == 1] *= (-1, 1, 1)
    objeto[modo == 4] *= (1, 1, -1)
    t, b, n = marco(destino)
    v = unidad(np.stack([np.sum(objeto * t, 1), np.sum(objeto * b, 1), np.sum(objeto * n, 1)], axis=1))
    previo = normales[df, dc] / 127.5 - 1
    v = unidad(previo * (1 - alfa) + v * alfa)
    nuevas[2][df, dc] = np.clip(np.round((v + 1) * 127.5), 0, 255)

    # Margen alrededor de los trozos de UV (para que los mipmaps no saquen la mancha): solo téxeles de nadie.
    pintado = np.zeros((LADO, LADO), bool)
    pintado[df, dc] = True
    hecho = np.zeros((LADO, LADO), bool)
    hecho[fila, col] = True
    margen = np.zeros((LADO, LADO), bool)
    for _vuelta in range(4):
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nuevo = np.roll(hecho, (dy, dx), (0, 1)) & ~hecho & ~ocupado
            # np.roll da la vuelta a la imagen: el borde no tiene vecino
            nuevo[(0 if dy == 1 else -1) if dy else slice(None), (0 if dx == 1 else -1) if dx else slice(None)] = False
            yy, xx = np.nonzero(nuevo)
            sale = pintado[yy - dy, xx - dx]
            for a in nuevas:
                a[yy[sale], xx[sale]] = a[yy[sale] - dy, xx[sale] - dx]
            pintado[yy, xx] = sale
            margen[yy, xx] = sale
            hecho[yy, xx] = True

    for nombre, a in zip(("hogar_color", "hogar_metal_rugosidad", "hogar_normales"), nuevas):
        escribir_png(PIEZAS_DIR / (nombre + ".png"), a)

    # Comprobación: releer lo escrito y comparar con el original téxel a téxel.
    tocados = margen.copy()
    tocados[df, dc] = True
    for nombre, a in zip(("hogar_color", "hogar_metal_rugosidad", "hogar_normales"), originales):
        b = leer_imagen(PIEZAS_DIR / (nombre + ".png"))
        dif = np.any(a != b, axis=2)
        ajenos = ocupado.copy()
        ajenos[fila, col] = False
        print("REPARA %-22s téxeles cambiados %7d; fuera de lo repintado %d; en otras piezas %d"
              % (nombre, dif.sum(), (dif & ~tocados).sum(), (dif & ajenos).sum()))
    for tipo, nombre in ((MADERA, "madera"), (MANTA, "manta")):
        s = (clase[destino] == tipo) & (modo != 4)
        print("REPARA %-6s de la clase %7d; repintados %6d (enteros %d, costura %d); simétrico %d, trasladado %d, vecino %d"
              % (nombre, (clase == tipo).sum(), s.sum(), (s & (mezcla[destino] == 1)).sum(),
                 (s & (mezcla[destino] < 1)).sum(), (modo[s] == 1).sum(), (modo[s] == 2).sum(), (modo[s] == 3).sum()))
    print("REPARA estrella delantera: %d téxeles calcados de la cara de atrás" % (modo == 4).sum())
    print("REPARA crema intacta %d; margen de UV repintado %d" % ((clase == CREMA).sum(), margen.sum()))


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    depura = None
    if "--depura" in args:
        k = args.index("--depura")
        depura = args[k + 1]
        del args[k:k + 2]
    reparar(args[0] if args else None, depura)
