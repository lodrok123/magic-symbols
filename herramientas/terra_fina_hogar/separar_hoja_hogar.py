"""Separa la hoja de Meshy de los objetos de casa en nueve piezas y da a cada una su tamaño real.

El Python del sistema no tiene numpy: se lanza con el de Blender (no se usa bpy para cortar).

    & "C:\\Program Files\\Blender Foundation\\Blender 5.2\\blender.exe" -b --factory-startup `
        -P herramientas\\terra_fina_hogar\\separar_hoja_hogar.py -- [ruta del glb]

Sin ruta, busca la hoja en Descargas. La escala es SIEMPRE uniforme (un solo factor para los tres ejes).
UV y normales (salvo el giro) salen tal cual vienen en la hoja. Las texturas también, excepto las zonas
manchadas de la cama: al final se llama a `reparar_textura_cama.py`, que las repinta (ver LEEME.md).
"""
import copy
import json
import math
import struct
import sys
from collections import deque
from pathlib import Path

import numpy as np

# La jugadora mide 1,0 u y equivale a 1,65 m.
METROS_POR_UNIDAD = 1.65

# nombre: (centro x en la hoja, centro z, medida real en metros, eje de la medida, ¿enderezar?)
#   eje "planta" = el mayor en planta; "alto" = Y. Cambia aquí las medidas y vuelve a lanzar.
PIEZAS = {
    "cama_moura":     (-0.352, -0.718, 1.80, "planta", True),
    "manta_rombos":   (0.166, -0.602, 0.70, "planta", True),
    "cojin_capitone": (0.691, -0.490, 0.90, "planta", True),
    "cesta_asa":      (-0.593, -0.101, 0.45, "planta", False),
    "cesta_ropa":     (-0.106, 0.052, 0.60, "planta", False),
    "saco_grano":     (0.313, 0.271, 0.60, "alto", False),
    "hogaza":         (-0.754, 0.399, 0.32, "planta", False),
    "tarta_castanas": (-0.317, 0.551, 0.30, "planta", False),
    "racimo_uvas":    (0.091, 0.747, 0.22, "planta", False),
}
# Piezas con un extremo alto (cabecero) que debe quedar en -Z (al fondo).
CABECERO_AL_FONDO = {"cama_moura"}

HOJA = "Meshy_AI_Cozy_3D_Still_Life_of_Bread_Grape_Basket_20261230_texture.glb"
RAIZ = Path(__file__).resolve().parents[2]
SALIDA = RAIZ / "arte" / "terra_fina_pueblo" / "hogar"
MATERIAL = "hogar_meshy"
PASO = 0.006  # rejilla en planta para separar los objetos


def leer_glb(ruta):
    raw = Path(ruta).read_bytes()
    tam = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20:20 + tam]), raw[28 + tam:]


def vista(doc, datos, i):
    v = doc["bufferViews"][i]
    d = v.get("byteOffset", 0)
    return datos[d:d + v["byteLength"]]


def accesor(doc, datos, i):
    a = doc["accessors"][i]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]
    paso = doc["bufferViews"][a["bufferView"]].get("byteStride")
    assert paso in (None, n * np.dtype(t).itemsize), "atributos entrelazados: no previsto"
    return np.frombuffer(vista(doc, datos, a["bufferView"]), t, a["count"] * n,
                         a.get("byteOffset", 0)).reshape(-1, n)


def separar_objetos(pos):
    """Número de objeto de cada vértice: manchas separadas en planta (X, Z)."""
    xz = pos[:, [0, 2]]
    ij = np.floor((xz - xz.min(0)) / PASO).astype(np.int64)
    forma = ij.max(0) + 1
    ocupada = np.zeros(forma, dtype=bool)
    ocupada[ij[:, 0], ij[:, 1]] = True
    etiqueta = -np.ones(forma, dtype=np.int64)
    n = 0
    for semilla in zip(*np.nonzero(ocupada)):
        if etiqueta[semilla] >= 0:
            continue
        etiqueta[semilla] = n
        cola = deque([semilla])
        while cola:
            a, b = cola.popleft()
            for da in (-1, 0, 1):
                for db in (-1, 0, 1):
                    c, d = a + da, b + db
                    if 0 <= c < forma[0] and 0 <= d < forma[1] and ocupada[c, d] and etiqueta[c, d] < 0:
                        etiqueta[c, d] = n
                        cola.append((c, d))
        n += 1
    return etiqueta[ij[:, 0], ij[:, 1]], n


def envolvente(puntos):
    """Envolvente convexa en 2D (cadena monótona)."""
    p = np.unique(puntos, axis=0).tolist()

    def media(lista):
        h = []
        for q in lista:
            while len(h) > 1 and ((h[-1][0] - h[-2][0]) * (q[1] - h[-2][1])
                                  - (h[-1][1] - h[-2][1]) * (q[0] - h[-2][0])) <= 0:
                h.pop()
            h.append(q)
        return h[:-1]

    return np.array(media(p) + media(p[::-1]))


def matriz_y(grados):
    """Giro rígido alrededor de Y (ángulo positivo: de +Z hacia +X, como en Godot)."""
    a = math.radians(grados)
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0.0, s], [0.0, 1.0, 0.0], [-s, 0.0, c]])


def giro_de_enderezado(p, cabecero):
    """Ángulo que deja el rectángulo en planta de menor área, con el eje mayor a lo largo de Z."""
    casco = envolvente(p[:, [0, 2]])
    lados = np.roll(casco, -1, axis=0) - casco
    mejor, base = None, 0.0
    for dx, dz in lados:
        if math.hypot(dx, dz) < 1e-9:
            continue
        ang = math.degrees(math.atan2(dx, dz))
        g = -ang  # este giro pone el lado paralelo a Z
        m = matriz_y(g)
        r = casco @ np.array([[m[0, 0], m[2, 0]], [m[0, 2], m[2, 2]]])
        area = np.prod(np.ptp(r, axis=0))
        if mejor is None or area < mejor:
            mejor, base = area, g
    candidatos = []
    for k in range(4):
        g = (base + 90 * k + 180) % 360 - 180
        r = p @ matriz_y(g).T
        ext = np.ptp(r, axis=0)
        if ext[2] < ext[0]:
            continue
        if cabecero:
            medio = (r[:, 2].min() + r[:, 2].max()) / 2
            if r[r[:, 2] < medio, 1].max() <= r[r[:, 2] >= medio, 1].max():
                continue
        candidatos.append(g)
    assert candidatos, "no hay giro con el eje mayor en Z y el extremo alto en -Z"
    return min(candidatos, key=abs)


def escribir_pieza(nombre, pos, nor, uv, caras, material, resto):
    bloques = [
        (pos.astype("<f4"), "VEC3", 5126, 34962),
        (uv.astype("<f4"), "VEC2", 5126, 34962),
        (nor.astype("<f4"), "VEC3", 5126, 34962),
        (caras.astype("<u4").reshape(-1, 1), "SCALAR", 5125, 34963),
    ]
    binario = bytearray()
    vistas, accesores = [], []
    for i, (datos, tipo, componente, destino) in enumerate(bloques):
        b = datos.tobytes()
        vistas.append({"buffer": 0, "byteOffset": len(binario), "byteLength": len(b), "target": destino})
        a = {"bufferView": i, "componentType": componente, "count": len(datos), "type": tipo}
        if i == 0:
            a["min"] = [float(v) for v in datos.min(0)]
            a["max"] = [float(v) for v in datos.max(0)]
        accesores.append(a)
        binario += b
    gltf = {
        "asset": {"version": "2.0", "generator": "separar_hoja_hogar.py"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": nombre, "mesh": 0}],
        "meshes": [{"name": nombre, "primitives": [{
            "attributes": {"POSITION": 0, "TEXCOORD_0": 1, "NORMAL": 2},
            "indices": 3, "material": 0}]}],
        "materials": [material],
        "accessors": accesores,
        "bufferViews": vistas,
        "buffers": [{"uri": nombre + ".bin", "byteLength": len(binario)}],
    }
    gltf.update(resto)
    (SALIDA / (nombre + ".bin")).write_bytes(binario)
    (SALIDA / (nombre + ".gltf")).write_text(json.dumps(gltf, indent=1), encoding="utf-8")


def material_y_texturas(doc, datos):
    """Escribe las tres texturas una sola vez y devuelve el material y las listas que lo acompañan."""
    material = copy.deepcopy(doc["materials"][0])
    material["name"] = MATERIAL
    pbr = material["pbrMetallicRoughness"]
    usos = [
        (pbr["baseColorTexture"], "hogar_color"),
        (pbr["metallicRoughnessTexture"], "hogar_metal_rugosidad"),
        (material["normalTexture"], "hogar_normales"),
    ]
    imagenes, texturas = [], []
    for i, (ref, nombre) in enumerate(usos):
        textura = dict(doc["textures"][ref["index"]])
        imagen = doc["images"][textura["source"]]
        if nombre == "hogar_color":
            # lo escribe reparar_textura_cama.py, en PNG para no recomprimir lo repintado
            archivo, tipo = nombre + ".png", "image/png"
        else:
            tipo = imagen["mimeType"]
            archivo = nombre + {"image/jpeg": ".jpg", "image/png": ".png"}[tipo]
            (SALIDA / archivo).write_bytes(vista(doc, datos, imagen["bufferView"]))
        imagenes.append({"uri": archivo, "mimeType": tipo, "name": nombre})
        textura["source"] = i
        texturas.append(textura)
        ref["index"] = i
    resto = {"images": imagenes, "textures": texturas}
    if "samplers" in doc:
        resto["samplers"] = doc["samplers"]
    usadas = [e for e in doc.get("extensionsUsed", []) if e in material.get("extensions", {})]
    if usadas:
        resto["extensionsUsed"] = usadas
    return material, resto


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ruta = Path(args[0]) if args else Path.home() / "Downloads" / HOJA
    doc, datos = leer_glb(ruta)
    assert len(doc["meshes"]) == 1 and len(doc["meshes"][0]["primitives"]) == 1, "se esperaba una sola malla"
    identidad = [float(i % 5 == 0) for i in range(16)]
    assert not any(k in n for n in doc["nodes"] for k in ("rotation", "scale", "translation")) \
        and all(n.get("matrix", identidad) == identidad for n in doc["nodes"]), \
        "el nodo de la hoja trae transformación: no prevista"
    prim = doc["meshes"][0]["primitives"][0]
    pos = accesor(doc, datos, prim["attributes"]["POSITION"])
    nor = accesor(doc, datos, prim["attributes"]["NORMAL"])
    uv = accesor(doc, datos, prim["attributes"]["TEXCOORD_0"])
    caras = accesor(doc, datos, prim["indices"]).reshape(-1, 3).astype(np.int64)

    obj, n = separar_objetos(pos)
    assert n == len(PIEZAS), "se esperaban %d objetos y hay %d" % (len(PIEZAS), n)
    assert np.all(np.ptp(obj[caras], axis=1) == 0), "hay triángulos entre dos objetos"
    centros = []
    for k in range(n):
        p = pos[obj == k]
        mn, mx = p.min(0), p.max(0)
        centros.append(((mn[0] + mx[0]) / 2, (mn[2] + mx[2]) / 2))

    SALIDA.mkdir(parents=True, exist_ok=True)
    material, resto = material_y_texturas(doc, datos)
    usados, total = set(), 0
    for nombre, (cx, cz, metros, eje, enderezar) in PIEZAS.items():
        k = min(range(n), key=lambda i: math.hypot(centros[i][0] - cx, centros[i][1] - cz))
        assert math.hypot(centros[k][0] - cx, centros[k][1] - cz) < 0.05 and k not in usados, \
            "no encuentro %s en su sitio de la hoja" % nombre
        usados.add(k)
        mias = caras[obj[caras[:, 0]] == k]
        verts, inversa = np.unique(mias, return_inverse=True)
        tri = inversa.reshape(-1, 3)
        p = pos[verts].astype(np.float64)
        nn = nor[verts]
        giro = giro_de_enderezado(p, nombre in CABECERO_AL_FONDO) if enderezar else 0.0
        if giro:
            m = matriz_y(giro)
            p = p @ m.T
            nn = (nn.astype(np.float64) @ m.T).astype(np.float32)
        mn, mx = p.min(0), p.max(0)
        ext = mx - mn
        medido = ext[1] if eje == "alto" else max(ext[0], ext[2])
        escala = (metros / METROS_POR_UNIDAD) / medido
        p = (p - np.array([(mn[0] + mx[0]) / 2, mn[1], (mn[2] + mx[2]) / 2])) * escala
        escribir_pieza(nombre, p, nn, uv[verts], tri, material, resto)
        final = ext * escala
        total += len(tri)
        print("PIEZA %-15s tris %7d  giro %7.2f°  escala %.4f  u (x %.3f, y %.3f, z %.3f)  m (x %.3f, y %.3f, z %.3f)"
              % (nombre, len(tri), giro, escala, *final, *(final * METROS_POR_UNIDAD)))
    assert total == len(caras), "se han perdido triángulos"
    print("PIEZA total de triángulos: %d (hoja: %d) en %s" % (total, len(caras), SALIDA))

    sys.path.insert(0, str(Path(__file__).resolve().parent))
    sys.dont_write_bytecode = True
    from reparar_textura_cama import reparar
    reparar(ruta)


main()
