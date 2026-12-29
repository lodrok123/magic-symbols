# -*- coding: utf-8 -*-
"""Recorta las vistas de la lámina del loberno y las amplía ×3.

  lanzar.ps1 herramientas/blender/loberno/recortes.py
Salidas en output/loberno/ref/: <vista>.png (tamaño real), <vista>_x3.png, y para las de SIN_FONDO además
<vista>_sinfondo[_x3].png (RGBA) y <vista>_mascara[_x3].png (blanco = bestia).
Los recuadros son los de la sección 2 de docs/conceptos/loberno/PLAN_AGENTES.md.
"""
import os
import bpy
import numpy as np

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
LAMINA = os.path.join(RAIZ, "docs", "conceptos", "loberno", "lamina.webp")
REF = os.path.join(RAIZ, "output", "loberno", "ref")

# x0, y0, x1, y1 en px de la lámina (1536 x 1024)
VISTAS = {
    "lado": (978, 5, 1527, 262),
    "tres_cuartos": (1110, 260, 1530, 585),
    "acecho": (55, 55, 1115, 615),
    "cabeza_acecho": (15, 614, 355, 985),
    "cabeza_mirada": (360, 614, 695, 985),
    "paleta": (700, 865, 930, 915),
    "juego": (935, 620, 1530, 1010),
}
SIN_FONDO = ("lado", "tres_cuartos", "cabeza_acecho")


def cargar(ruta):
    """PNG/WEBP -> (h, w, 4) float 0-1 sin conversión de color, fila 0 arriba."""
    im = bpy.data.images.load(ruta, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)[::-1]


def guardar(ruta, a):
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
    H, W = a.shape[:2]
    x = np.clip((np.arange(w) + 0.5) * W / w - 0.5, 0, W - 1)
    y = np.clip((np.arange(h) + 0.5) * H / h - 0.5, 0, H - 1)
    x0, y0 = x.astype(int), y.astype(int)
    x1, y1 = np.minimum(x0 + 1, W - 1), np.minimum(y0 + 1, H - 1)
    fx, fy = (x - x0)[None, :, None], (y - y0)[:, None, None]
    return ((a[y0][:, x0] * (1 - fx) + a[y0][:, x1] * fx) * (1 - fy)
            + (a[y1][:, x0] * (1 - fx) + a[y1][:, x1] * fx) * fy).astype(np.float32)


# ------------------------------------------------------------------ silueta
def _vecinos(m, op):
    r = m.copy()
    r[1:] = op(r[1:], m[:-1])
    r[:-1] = op(r[:-1], m[1:])
    r[:, 1:] = op(r[:, 1:], m[:, :-1])
    r[:, :-1] = op(r[:, :-1], m[:, 1:])
    return r


def _inundar(semilla, permitido):
    """Crece `semilla` dentro de `permitido` hasta que no cambia."""
    s = semilla & permitido
    while True:
        n = _vecinos(s, np.logical_or) & permitido
        if (n == s).all():
            return s
        s = n


def silueta(rgb):
    """Máscara del dibujo sobre el fondo crema (con su sombra suave del suelo, que se descarta).
    El fondo se estima fila a fila con los bordes; la sombra es crema oscurecida y poco saturada."""
    h, w = rgb.shape[:2]
    borde = np.concatenate([rgb[:, :5], rgb[:, -5:]], axis=1)
    base = np.median(np.concatenate([rgb[:8].reshape(-1, 3), borde.reshape(-1, 3)]), axis=0)
    dif = np.abs(rgb - base).max(axis=2)
    mx, mn = rgb.max(axis=2), rgb.min(axis=2)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    sat0 = float((base.max() - base.min()) / base.max())
    # el fondo y su sombra: claros y con saturación parecida a la del crema
    sombra = (mx > 0.60) & (sat < sat0 + 0.13)
    fondo_posible = (dif < 0.045) | sombra
    marco = np.zeros((h, w), bool)
    marco[0, :] = marco[-1, :] = marco[:, 0] = marco[:, -1] = True
    fondo = _inundar(marco, fondo_posible)
    # huecos encerrados (entre patas y vientre): crema casi exacto
    fondo |= _inundar(dif < 0.025, fondo_posible)
    m = ~fondo
    # apertura para quitar motas y quedarse con la pieza grande
    m = _vecinos(_vecinos(m, np.logical_and), np.logical_or)
    nucleo = _vecinos(_vecinos(m, np.logical_and), np.logical_and)
    if nucleo.any():
        ys, xs = np.nonzero(nucleo)
        cy, cx = np.median(ys), np.median(xs)
        i = np.argmin((ys - cy) ** 2 + (xs - cx) ** 2)
        s = np.zeros_like(m)
        s[ys[i], xs[i]] = True
        m = _inundar(s, m)
    # apertura vertical: quita la raya de sombra del suelo (fina y tumbada) sin tocar lo demás
    a = m.copy()
    for d in range(1, 4):
        a[d:] &= m[:-d]
        a[:-d] &= m[d:]
    b = a.copy()
    for d in range(1, 4):
        b[d:] |= a[:-d]
        b[:-d] |= a[d:]
    return m & b


def recortar_todo():
    os.makedirs(REF, exist_ok=True)
    L = cargar(LAMINA)[:, :, :3]
    print("LAMINA", L.shape)
    for n, (x0, y0, x1, y1) in VISTAS.items():
        r = L[y0:y1, x0:x1]
        w, h = x1 - x0, y1 - y0
        guardar(os.path.join(REF, n + ".png"), r)
        guardar(os.path.join(REF, n + "_x3.png"), escalar(r, w * 3, h * 3))
        if n in SIN_FONDO:
            m = silueta(r)
            if n == "cabeza_acecho":  # el rótulo y el difuminado de abajo no son la bestia
                m[343:] &= False
            rgba = np.dstack([r, m.astype(np.float32)])
            guardar(os.path.join(REF, n + "_sinfondo.png"), rgba)
            guardar(os.path.join(REF, n + "_sinfondo_x3.png"), escalar(rgba, w * 3, h * 3))
            guardar(os.path.join(REF, n + "_mascara.png"), m.astype(np.float32))
            guardar(os.path.join(REF, n + "_mascara_x3.png"),
                    (escalar(m.astype(np.float32)[:, :, None], w * 3, h * 3)[:, :, 0] > 0.5).astype(np.float32))
            ys, xs = np.nonzero(m)
            print("SILUETA %s: caja en lámina x %d-%d, y %d-%d" % (n, x0 + xs.min(), x0 + xs.max(), y0 + ys.min(), y0 + ys.max()))


if __name__ == "__main__":
    recortar_todo()
