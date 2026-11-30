"""
Mete el BAJO DEL PANTALÓN BASE dentro de las BOTAS del cuerpo base (jugadora_base.glb), sin tocar nada más.

    python tools/pantalon_dentro_bota.py arte/modelos/jugadora_base.glb [holgura=0.007] [alto=0.44] [transicion=0.04]

Por qué (Pablo, 30/11/2026: «las botas se cortan con la textura verde de los pantalones»): tools/maniqui_a_base.py funde el pantalón
(herramientas/rig/ropa_pantalon_base.json, bajo a 0,33 m) en un cuerpo que lleva las botas de la jugadora antigua (boca a 0,38–0,41 m).
La pernera entraba en la caña con el MISMO radio que el cuero (0,069 m a 0,34 m) y en la boca era más ancha (0,081 frente a 0,065):
el verde atravesaba la bota y le comía el borde.

Qué hace: cada vértice del pantalón (en el atlas, u >= 0,5 y v >= 0,5) por debajo de `alto` se acerca al eje de su pierna hasta quedar
`holgura` metros por DENTRO de las caras de la bota (rayo horizontal desde el eje de la bota hacia el vértice, a su misma altura; por
encima de la boca se usa el perfil de la boca). Entre `alto - transicion` y `alto` el encogido se reparte suave (smoothstep) para que no haya escalón. Solo cambian las
posiciones: mismos vértices, UV, pesos y huesos. Hay que volver a pasar después herramientas/partir_base_zonas.gd (copia las posiciones).
Si se vuelve a generar el cuerpo con maniqui_a_base.py, hay que volver a pasar este script.
"""
import json
import math
import struct
import sys

COMP = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
ESCALA = 100.0          # la malla va en 1/100 de unidad del modelo (metros)
FRANJA = 0.012          # media altura (m) de la rodaja de bota con que se mide el cuero a la altura de cada vértice
ANGULO = math.radians(25.0)   # abanico (a cada lado) de la dirección del vértice en que se busca el cuero
BOCA_MAX = 0.405        # por encima, la bota ya no da una rodaja completa: se usa el perfil de esta altura


def _rayo(o, d, tris, y):
    """Distancia del primer corte del rayo o + t·d (t > 0) con las caras `tris` que cruzan la altura `y` (Möller–Trumbore). None si ninguna."""
    mejor = None
    for a, b, c, y0, y1 in tris:
        if y < y0 or y > y1:
            continue
        e1 = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
        e2 = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
        h = (d[1] * e2[2] - d[2] * e2[1], d[2] * e2[0] - d[0] * e2[2], d[0] * e2[1] - d[1] * e2[0])
        det = e1[0] * h[0] + e1[1] * h[1] + e1[2] * h[2]
        if abs(det) < 1e-12:
            continue
        f = 1.0 / det
        s = (o[0] - a[0], o[1] - a[1], o[2] - a[2])
        u = f * (s[0] * h[0] + s[1] * h[1] + s[2] * h[2])
        if u < 0.0 or u > 1.0:
            continue
        q = (s[1] * e1[2] - s[2] * e1[1], s[2] * e1[0] - s[0] * e1[2], s[0] * e1[1] - s[1] * e1[0])
        v = f * (d[0] * q[0] + d[1] * q[1] + d[2] * q[2])
        if v < 0.0 or u + v > 1.0:
            continue
        t = f * (e2[0] * q[0] + e2[1] * q[1] + e2[2] * q[2])
        if t > 1e-6 and (mejor is None or t < mejor):
            mejor = t
    return mejor


def main():
    args = sys.argv[1:]
    ruta = args[0]
    opc = dict(x.split("=", 1) for x in args[1:] if "=" in x)
    # 7 mm: con 4 quedaban 2 triángulos del bajo asomando bajo la hebilla (las caras de la caña son largas)
    holgura = float(opc.get("holgura", 0.007))
    alto = float(opc.get("alto", 0.44))
    transicion = float(opc.get("transicion", 0.04))

    d = bytearray(open(ruta, "rb").read())
    n = struct.unpack_from("<I", d, 12)[0]
    J = json.loads(bytes(d[20:20 + n]))
    ini_bin = 20 + n + 8

    def acceso(i):
        a = J["accessors"][i]
        v = J["bufferViews"][a["bufferView"]]
        f, t = COMP[a["componentType"]]
        k = NC[a["type"]]
        return a, ini_bin + v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", t * k), "<%d%s" % (k, f)

    def leer(i):
        a, base, paso, fmt = acceso(i)
        return [struct.unpack_from(fmt, d, base + j * paso) for j in range(a["count"])]

    p = J["meshes"][0]["primitives"][0]
    i_pos = p["attributes"]["POSITION"]
    pos = [tuple(c * ESCALA for c in q) for q in leer(i_pos)]
    uv = leer(p["attributes"]["TEXCOORD_0"])
    es_bota = [u >= 0.5 and w < 0.5 for u, w in uv]
    es_pan = [u >= 0.5 and w >= 0.5 for u, w in uv]
    if not any(es_pan) or not any(es_bota):
        sys.exit("No encuentro pantalón fundido y botas en el atlas: ¿es el cuerpo de maniqui_a_base.py con botas= y funde=?")

    idx = [t[0] for t in leer(p["indices"])]
    # caras de la bota de cada pierna (con su franja de altura, para descartar rápido)
    tris_bota = {1: [], -1: []}
    for t in range(0, len(idx), 3):
        tri = idx[t:t + 3]
        if all(es_bota[v] for v in tri):
            a, b, c = (pos[v] for v in tri)
            lado = 1 if a[0] + b[0] + c[0] > 0 else -1
            tris_bota[lado].append((a, b, c, min(a[1], b[1], c[1]), max(a[1], b[1], c[1])))

    nuevo = list(pos)
    movidos = 0
    mayor = 0.0
    for lado in (1, -1):
        bota = [pos[v] for v in range(len(pos)) if es_bota[v] and pos[v][0] * lado > 0]
        for v in range(len(pos)):
            if not es_pan[v] or pos[v][0] * lado <= 0 or pos[v][1] >= alto:
                continue
            x, y, z = pos[v]
            ym = min(y, BOCA_MAX)
            rodaja = [q for q in bota if abs(q[1] - ym) <= FRANJA]
            if len(rodaja) < 12:
                continue
            cx = sum(q[0] for q in rodaja) / len(rodaja)
            cz = sum(q[2] for q in rodaja) / len(rodaja)
            dx, dz = x - cx, z - cz
            r = math.hypot(dx, dz)
            if r < 1e-6:
                continue
            # el cuero en esa dirección: un RAYO horizontal desde el eje de la bota hacia el vértice, contra las CARAS de la bota (no sus
            # vértices: en la caña hay triángulos largos y su cara pasa más cerca del eje que sus esquinas; midiendo vértices, el bajo
            # seguía asomando bajo la correa). Si no toca ninguna (la boca abierta), el vértice de bota más cercano al eje en ese abanico.
            o = (cx, ym, cz)
            dirr = (dx / r, 0.0, dz / r)
            dist = _rayo(o, dirr, tris_bota[lado], ym)
            if dist is None:
                ang = math.atan2(dz, dx)
                radios = [math.hypot(q[0] - cx, q[2] - cz) for q in rodaja
                          if abs((math.atan2(q[2] - cz, q[0] - cx) - ang + math.pi) % (2 * math.pi) - math.pi) <= ANGULO]
                if not radios:
                    continue
                dist = min(radios)
            objetivo = max(0.0, dist - holgura)
            if r <= objetivo:
                continue
            # peso del encogido: entero por debajo de alto - transicion, smoothstep hasta 0 en alto
            t = min(1.0, max(0.0, (alto - y) / transicion)) if transicion > 0 else 1.0
            peso = t * t * (3.0 - 2.0 * t)
            r2 = r + (objetivo - r) * peso
            nuevo[v] = (cx + dx / r * r2, y, cz + dz / r * r2)
            movidos += 1
            mayor = max(mayor, r - r2)

    a, base, paso, fmt = acceso(i_pos)
    for v, q in enumerate(nuevo):
        struct.pack_into(fmt, d, base + v * paso, *(c / ESCALA for c in q))
    # caja del accesor (encoger no la agranda, pero se rehace por si acaso)
    a["min"] = [min(q[k] for q in nuevo) / ESCALA for k in range(3)]
    a["max"] = [max(q[k] for q in nuevo) / ESCALA for k in range(3)]
    texto = json.dumps(J, separators=(",", ":")).encode("utf-8")
    texto += b" " * ((4 - len(texto) % 4) % 4)
    binario = bytes(d[20 + n:])     # cabecera del trozo BIN incluida
    fuera = bytearray(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(texto) + len(binario)))
    fuera += struct.pack("<I4s", len(texto), b"JSON") + texto + binario
    with open(ruta, "wb") as f:
        f.write(fuera)
    print("BAJO_BOTA: %d vertices del pantalon metidos en la bota (holgura %.3f m, hasta %.2f m); el que mas, %.1f mm" % (
        movidos, holgura, alto, mayor * 1000.0))


main()
