# -*- coding: utf-8 -*-
"""Recortes de la lámina por vista, ampliados y con rejilla para medir. Aquí están también las utilidades de imagen
(cargar, guardar, escalar, rótulos, silueta) que usan taller.py y hoja.py.

  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\comun\\recortes.py -Argumentos "<tema>"

Salidas en output/<tema>/ref/:
  <vista>_x3.png          el recorte ampliado ×3
  <vista>_rejilla.png     lo mismo con rejilla cada 20 px y los números de píxel DE LA LÁMINA en los cuatro bordes
  <vista>_rejilla_<fila><columna>.png   trozos de la rejilla, solo si el recorte pasa de 600 px (para leerlos enteros)
  <vista>_mascara.png     lo que hoja.py entiende por silueta de la lámina (míralo si el IoU sale raro)
Necesita Blender (lee webp/jpeg/png con bpy; el Python del sistema no tiene PIL).
"""
import os
import sys
import unicodedata

sys.dont_write_bytecode = True
_AQUI = os.path.dirname(os.path.abspath(__file__))
if _AQUI not in sys.path:
    sys.path.insert(0, _AQUI)

import bpy  # noqa: E402
import numpy as np  # noqa: E402
import ficha as F  # noqa: E402


# ------------------------------------------------------------------ archivos
def cargar(ruta):
    """PNG/WEBP/JPEG -> (h, w, 4) float 0-1 sin conversión de color, fila 0 arriba."""
    im = bpy.data.images.load(ruta, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)[::-1]


def guardar(ruta, a):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    h, w = a.shape[:2]
    if a.ndim == 2:
        a = np.dstack([a, a, a])
    if a.shape[2] == 3:
        a = np.dstack([a, np.ones((h, w), np.float32)])
    im = bpy.data.images.new("tmp", w, h, alpha=True)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.ascontiguousarray(a[::-1], np.float32).ravel())
    im.filepath_raw = ruta
    im.file_format = "PNG"
    im.save()
    bpy.data.images.remove(im)


def escalar(a, w, h):
    """Escalado bilineal de (H,W,c) a (h,w,c)."""
    H, W = a.shape[:2]
    x = np.clip((np.arange(w) + 0.5) * W / w - 0.5, 0, W - 1)
    y = np.clip((np.arange(h) + 0.5) * H / h - 0.5, 0, H - 1)
    x0, y0 = x.astype(int), y.astype(int)
    x1, y1 = np.minimum(x0 + 1, W - 1), np.minimum(y0 + 1, H - 1)
    fx, fy = (x - x0)[None, :, None], (y - y0)[:, None, None]
    return ((a[y0][:, x0] * (1 - fx) + a[y0][:, x1] * fx) * (1 - fy)
            + (a[y1][:, x0] * (1 - fx) + a[y1][:, x1] * fx) * fy).astype(np.float32)


def reducir(a, w, h):
    """Como escalar(), pero al encoger promedia (sin dientes)."""
    k = int(min(a.shape[1] // max(w, 1), a.shape[0] // max(h, 1)))
    if k >= 2:
        H, W = a.shape[0] // k * k, a.shape[1] // k * k
        a = a[:H, :W].reshape(H // k, k, W // k, k, -1).mean(axis=(1, 3))
    return escalar(a, w, h)


# ------------------------------------------------------------------ rótulos (letra de 5x7, sin PIL)
_F = {
    "A": "01110 10001 10001 11111 10001 10001 10001", "B": "11110 10001 10001 11110 10001 10001 11110",
    "C": "01110 10001 10000 10000 10000 10001 01110", "D": "11110 10001 10001 10001 10001 10001 11110",
    "E": "11111 10000 10000 11110 10000 10000 11111", "F": "11111 10000 10000 11110 10000 10000 10000",
    "G": "01110 10001 10000 10111 10001 10001 01111", "H": "10001 10001 10001 11111 10001 10001 10001",
    "I": "01110 00100 00100 00100 00100 00100 01110", "J": "00111 00010 00010 00010 00010 10010 01100",
    "K": "10001 10010 10100 11000 10100 10010 10001", "L": "10000 10000 10000 10000 10000 10000 11111",
    "M": "10001 11011 10101 10101 10001 10001 10001", "N": "10001 11001 10101 10011 10001 10001 10001",
    "O": "01110 10001 10001 10001 10001 10001 01110", "P": "11110 10001 10001 11110 10000 10000 10000",
    "Q": "01110 10001 10001 10001 10101 10010 01101", "R": "11110 10001 10001 11110 10100 10010 10001",
    "S": "01111 10000 10000 01110 00001 00001 11110", "T": "11111 00100 00100 00100 00100 00100 00100",
    "U": "10001 10001 10001 10001 10001 10001 01110", "V": "10001 10001 10001 10001 10001 01010 00100",
    "W": "10001 10001 10001 10101 10101 10101 01010", "X": "10001 10001 01010 00100 01010 10001 10001",
    "Y": "10001 10001 01010 00100 00100 00100 00100", "Z": "11111 00001 00010 00100 01000 10000 11111",
    "0": "01110 10001 10011 10101 11001 10001 01110", "1": "00100 01100 00100 00100 00100 00100 01110",
    "2": "01110 10001 00001 00010 00100 01000 11111", "3": "11110 00001 00001 01110 00001 00001 11110",
    "4": "00010 00110 01010 10010 11111 00010 00010", "5": "11111 10000 11110 00001 00001 10001 01110",
    "6": "00110 01000 10000 11110 10001 10001 01110", "7": "11111 00001 00010 00100 01000 01000 01000",
    "8": "01110 10001 10001 01110 10001 10001 01110", "9": "01110 10001 10001 01111 00001 00010 01100",
    " ": "00000 00000 00000 00000 00000 00000 00000", ".": "00000 00000 00000 00000 00000 01100 01100",
    "-": "00000 00000 00000 11111 00000 00000 00000", "_": "00000 00000 00000 00000 00000 00000 11111",
    ",": "00000 00000 00000 00000 01100 00100 01000", "(": "00010 00100 01000 01000 01000 00100 00010",
    ")": "01000 00100 00010 00010 00010 00100 01000", "=": "00000 00000 11111 00000 11111 00000 00000",
    "+": "00000 00100 00100 11111 00100 00100 00000", "%": "11000 11001 00010 00100 01000 10011 00011",
    ":": "00000 01100 01100 00000 01100 01100 00000", "/": "00000 00001 00010 00100 01000 10000 00000",
    "|": "00100 00100 00100 00100 00100 00100 00100", "?": "01110 10001 00001 00010 00100 00000 00100",
    "Ñ": "01110 00000 10001 11001 10101 10011 10001",
    "@": "01110 10001 10111 10101 10111 10000 01110",
    "#": "01010 01010 11111 01010 11111 01010 01010",
    "×": "00000 10001 01010 00100 01010 10001 00000",
    "«": "00000 00101 01010 10100 01010 00101 00000",
    "»": "00000 10100 01010 00101 01010 10100 00000",
}


def ancho_texto(s, escala=2):
    return len(s) * 6 * escala + escala


def texto(im, x, y, s, color=(0, 0, 0), escala=2, fondo=(1, 1, 1)):
    """Escribe s con la esquina superior izquierda en (x, y); alto 9×escala. Los acentos se quitan."""
    s = "".join(c if c == "Ñ" else unicodedata.normalize("NFD", c)[0] for c in unicodedata.normalize("NFC", s.upper()))
    h, w = im.shape[:2]
    an, al = ancho_texto(s, escala), 9 * escala
    x, y = int(min(max(x, 0), max(w - an, 0))), int(min(max(y, 0), max(h - al, 0)))
    if fondo is not None:
        im[y:y + al, x:x + an] = fondo
    for i, ch in enumerate(s):
        g = _F.get(ch, _F["?"]).split()
        for fy, fila in enumerate(g):
            for fx, v in enumerate(fila):
                if v == "1":
                    px, py = x + escala + i * 6 * escala + fx * escala, y + escala + fy * escala
                    if px + escala <= w and py + escala <= h:
                        im[py:py + escala, px:px + escala] = color


# ------------------------------------------------------------------ silueta de la lámina
def _conectado_al_borde(libre):
    """Píxeles de `libre` unidos (4 vecinos) con el marco de la imagen. Por tramos de fila + unión de conjuntos."""
    h, w = libre.shape
    padre, toca, tramos, previo = [], [], [], []

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i

    for y in range(h):
        m = np.concatenate([[False], libre[y], [False]])
        c = np.flatnonzero(m[1:] != m[:-1])
        actual, j = [], 0
        for a, b in zip(c[0::2].tolist(), c[1::2].tolist()):
            i = len(padre)
            padre.append(i)
            toca.append(y == 0 or y == h - 1 or a == 0 or b == w)
            while j < len(previo) and previo[j][1] <= a:
                j += 1
            k = j
            while k < len(previo) and previo[k][0] < b:
                r1, r2 = raiz(i), raiz(previo[k][2])
                if r1 != r2:
                    padre[r2] = r1
                    toca[r1] = toca[r1] or toca[r2]
                k += 1
            actual.append((a, b, i))
            tramos.append((y, a, b, i))
        previo = actual
    out = np.zeros((h, w), bool)
    for y, a, b, i in tramos:
        if toca[raiz(i)]:
            out[y, a:b] = True
    return out


def silueta(rgb, fondo, tolerancia=0.06, sombra=True, huecos=True):
    """Máscara (h,w) del dibujo sobre el papel de color `fondo` (rgb 0-1).
    sombra: el papel oscurecido y con el mismo tono (sombra suave del suelo) también es fondo.
    huecos: el papel casi exacto encerrado dentro del dibujo también es fondo. Se quitan motas de 1 px y las rayas
    horizontales finas que cruzan el recorte de lado a lado (líneas de referencia de la lámina)."""
    fondo = np.asarray(fondo, np.float32)
    dif = np.abs(rgb - fondo).max(axis=2)
    posible = dif < tolerancia
    if sombra:
        lum = rgb.mean(axis=2) / max(float(fondo.mean()), 1e-3)
        croma = np.abs(rgb / np.maximum(rgb.sum(axis=2, keepdims=True), 1e-3) - fondo / fondo.sum()).max(axis=2)
        posible |= (lum > 0.80) & (lum < 1.08) & (croma < 0.02)
    f = _conectado_al_borde(posible)
    if huecos:
        f |= dif < tolerancia * 0.5
    m = ~f
    # rayas: filas donde los DOS bordes del recorte difieren del papel, en bandas de 5 px como mucho
    k = 3
    linea = (np.median(dif[:, :k], axis=1) > 0.04) & (np.median(dif[:, -k:], axis=1) > 0.04)
    y, h = 0, len(linea)
    while y < h:
        if not linea[y]:
            y += 1
            continue
        b = y
        while b < h and linea[b]:
            b += 1
        if b - y <= 5 and y > 1 and b < h - 1:
            arriba, abajo = m[max(y - 2, 0)], m[min(b + 1, h - 1)]
            m[max(y - 1, 0):b + 1] = arriba & abajo if b < h - 4 else arriba
        y = b

    def morf(m, op):
        r = m.copy()
        r[1:] = op(r[1:], m[:-1])
        r[:-1] = op(r[:-1], m[1:])
        r[:, 1:] = op(r[:, 1:], m[:, :-1])
        r[:, :-1] = op(r[:, :-1], m[:, 1:])
        return r

    return m & morf(morf(m, np.logical_and), np.logical_or)


def color_fondo(lamina_rgb, fondo):
    """'#rrggbb' o 'auto' -> np rgb 0-1."""
    if fondo == "auto":
        b = np.concatenate([lamina_rgb[:4].reshape(-1, 3), lamina_rgb[-4:].reshape(-1, 3),
                            lamina_rgb[:, :4].reshape(-1, 3), lamina_rgb[:, -4:].reshape(-1, 3)])
        return np.median(b, axis=0).astype(np.float32)
    return np.array([int(fondo[i:i + 2], 16) / 255.0 for i in (1, 3, 5)], np.float32)


def silueta_vista(lamina_rgb, vista, fondo):
    """Máscara del recorte de una vista (dict de la ficha) a tamaño 1x."""
    x0, y0, x1, y1 = [int(v) for v in vista["caja"]]
    m = silueta(lamina_rgb[y0:y1, x0:x1], color_fondo(lamina_rgb, fondo), float(vista.get("tolerancia", 0.06)),
                vista.get("sombra", True), vista.get("huecos", True))
    for a, b, c, d in vista.get("tapar", []):
        m[max(int(b) - y0, 0):max(int(d) - y0, 0), max(int(a) - x0, 0):max(int(c) - x0, 0)] = False
    return m


# ------------------------------------------------------------------ recortes y rejilla
def rejilla(recorte, x0, y0, k=3, paso=20):
    """Amplía ×k y dibuja la rejilla con los números de píxel de la lámina en un margen blanco alrededor."""
    h, w = recorte.shape[:2]
    g = escalar(recorte, w * k, h * k).copy()
    xs = range((x0 + paso - 1) // paso * paso, x0 + w, paso)
    ys = range((y0 + paso - 1) // paso * paso, y0 + h, paso)
    for x in xs:
        c = (x - x0) * k
        fuerte = x % 100 == 0
        g[:, c:c + (2 if fuerte else 1)] = g[:, c:c + (2 if fuerte else 1)] * 0.4 + np.array((0.0, 0.25, 0.9)) * 0.6 \
            if fuerte else g[:, c:c + 1] * 0.65 + np.array((0.0, 0.35, 0.9)) * 0.35
    for y in ys:
        f = (y - y0) * k
        fuerte = y % 100 == 0
        g[f:f + (2 if fuerte else 1)] = g[f:f + (2 if fuerte else 1)] * 0.4 + np.array((0.0, 0.25, 0.9)) * 0.6 \
            if fuerte else g[f:f + 1] * 0.65 + np.array((0.0, 0.35, 0.9)) * 0.35
    mx, my = 56, 40
    out = np.ones((h * k + 2 * my, w * k + 2 * mx, 3), np.float32)
    out[my:my + h * k, mx:mx + w * k] = g
    # arriba y abajo los números van alternos en dos alturas, para que no se pisen
    for i, x in enumerate(xs):
        s = str(x)
        cx = mx + (x - x0) * k - ancho_texto(s, 2) // 2
        dy = 0 if (x // paso) % 2 == 0 else 19
        texto(out, cx, 2 + dy, s, escala=2, fondo=None)
        texto(out, cx, my + h * k + 2 + dy, s, escala=2, fondo=None)
    for y in ys:
        s = str(y)
        cy = my + (y - y0) * k - 9
        texto(out, mx - ancho_texto(s, 2) - 2, cy, s, escala=2, fondo=None)
        texto(out, mx + w * k + 2, cy, s, escala=2, fondo=None)
    return out


def recortar(tema, solo=None):
    """Genera los recortes de todas las vistas (o de `solo`). Devuelve la carpeta de salida."""
    d = F.leer(tema)
    ref = os.path.join(F.dir_salida(tema), "ref")
    laminas = {}
    for n, v in d["vistas"].items():
        if solo and n not in solo:
            continue
        L = laminas.get(v["_lamina"])
        if L is None:
            L = laminas[v["_lamina"]] = cargar(v["_lamina"])[:, :, :3].copy()
        x0, y0, x1, y1 = [int(c) for c in v["caja"]]
        r = L[y0:y1, x0:x1]
        w, h = x1 - x0, y1 - y0
        guardar(os.path.join(ref, n + "_x3.png"), escalar(r, w * 3, h * 3))
        guardar(os.path.join(ref, n + "_rejilla.png"), rejilla(r, x0, y0))
        guardar(os.path.join(ref, n + "_mascara.png"), silueta_vista(L, v, d["fondo"]).astype(np.float32))
        trozos = 0
        if max(w, h) > 600:
            nx, ny = -(-w // 400), -(-h // 400)
            for j in range(ny):
                for i in range(nx):
                    a, b = x0 + i * w // nx, y0 + j * h // ny
                    c, e = x0 + (i + 1) * w // nx, y0 + (j + 1) * h // ny
                    guardar(os.path.join(ref, "%s_rejilla_%s%d.png" % (n, "abcdefghijklmnop"[j], i + 1)),
                            rejilla(L[b:e, a:c], a, b))
                    trozos += 1
        print("RECORTE %s: %d x %d px desde (%d, %d)%s" % (n, w, h, x0, y0,
                                                           ", %d trozos de rejilla" % trozos if trozos else ""))
    print("RECORTES en", ref)
    return ref


def recortar_caja(tema, caja, zoom=6):
    """Amplía ×zoom el trozo caja = (x0, y0, x1, y1) de la lámina del tema, con rejilla y números. Devuelve la ruta."""
    d = F.leer(tema)
    L = cargar(d["_lamina"])[:, :, :3]
    x0, y0, x1, y1 = [int(c) for c in caja]
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, L.shape[1]), min(y1, L.shape[0])
    if x1 <= x0 or y1 <= y0:
        raise F.ErrorFicha("la caja %s queda fuera de la lámina (%d x %d)" % (list(caja), L.shape[1], L.shape[0]))
    zoom = int(zoom)
    if not 1 <= zoom <= 40 or max(x1 - x0, y1 - y0) * zoom > 6000:
        raise F.ErrorFicha("--zoom entre 1 y 40 y sin pasar de 6000 px de lado (la caja mide %d x %d)" % (x1 - x0, y1 - y0))
    paso = next((p for p in (1, 2, 5, 10, 20, 50) if p * zoom >= 45), 100)
    ruta = os.path.join(F.dir_salida(tema), "ref", "caja_%d_%d_%d_%d_x%d.png" % (x0, y0, x1, y1, zoom))
    guardar(ruta, rejilla(L[y0:y1, x0:x1], x0, y0, zoom, paso))
    print("CAJA (%d, %d)-(%d, %d) x%d, líneas cada %d px -> %s" % (x0, y0, x1, y1, zoom, paso, ruta))
    return ruta


USO = "Uso: recortes.py <tema> [vista ...]   o   recortes.py <tema> --caja x0,y0,x1,y1 [--zoom N]"


def main(argv):
    pos, caja, zoom = [], None, 6
    i = 0
    try:
        while i < len(argv):
            a = argv[i]
            if a == "--caja":   # "x0,y0,x1,y1" o cuatro números sueltos (PowerShell parte las comas sin comillas)
                n = []
                while i + 1 < len(argv) and len(n) < 4 and argv[i + 1].replace(",", "").isdigit():
                    n += [int(c) for c in argv[i + 1].split(",") if c]
                    i += 1
                if len(n) != 4:
                    raise ValueError("--caja pide cuatro números x0,y0,x1,y1")
                caja = n
            elif a == "--zoom":
                zoom = int(argv[i + 1])
                i += 1
            elif a.startswith("--"):
                raise ValueError("opción desconocida " + a)
            else:
                pos.append(a)
            i += 1
    except (ValueError, IndexError) as x:
        print("ERROR: %s\n%s" % (x, USO))
        return 2
    if not pos:
        print(USO)
        return 2
    try:
        if caja:
            recortar_caja(pos[0], caja, zoom)
        else:
            recortar(pos[0], pos[1:] or None)
    except F.ErrorFicha as x:
        print("ERROR:", x)
        return 1
    return 0


if __name__ == "__main__":
    codigo = main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:])
    if codigo:
        sys.exit(codigo)
