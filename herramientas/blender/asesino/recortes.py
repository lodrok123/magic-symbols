# -*- coding: utf-8 -*-
"""Recorta y amplía la lámina.  blender -b --python herramientas/blender/asesino/recortes.py
Salidas: output/asesino/ref/<vista>.png (tamaño real) y <vista>_x3.png."""
import os
import bpy
import numpy as np
RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
LAMINA = os.path.join(RAIZ, "docs", "conceptos", "asesino_sumicio", "lamina.webp")
REF = os.path.join(RAIZ, "output", "asesino", "ref")
# x0, y0, x1, y1 en px de la lámina (1774 x 887)
VISTAS = {
    "frente": (90, 60, 500, 870), "lado": (530, 60, 890, 870), "espalda": (930, 60, 1340, 870),
    "cara": (130, 60, 440, 310), "cara_lado": (555, 80, 870, 310), "nuca": (995, 80, 1280, 310),
    "torso": (100, 260, 490, 500), "torso_lado": (600, 240, 820, 520), "torso_espalda": (950, 240, 1330, 520),
    "cadera": (100, 420, 490, 700), "cadera_espalda": (950, 420, 1330, 700), "piernas": (130, 640, 460, 870), "piernas_lado": (590, 640, 780, 870),
    "dagas": (1430, 80, 1755, 530), "tela": (1430, 545, 1755, 770), "colores": (1430, 785, 1755, 845),
}


def cargar(ruta):
    im = bpy.data.images.load(ruta, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)[::-1]


def guardar(ruta, a):
    h, w = a.shape[:2]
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


if __name__ == "__main__":
    os.makedirs(REF, exist_ok=True)
    L = cargar(LAMINA)[:, :, :3]
    print("LAMINA", L.shape)
    for n, (x0, y0, x1, y1) in VISTAS.items():
        r = L[y0:y1, x0:x1]
        guardar(os.path.join(REF, n + ".png"), r)
        guardar(os.path.join(REF, n + "_x3.png"), escalar(r, (x1 - x0) * 3, (y1 - y0) * 3))
    for i, cx in enumerate((1460, 1511, 1563, 1616, 1669, 1721)):
        c = L[800:832, cx - 12:cx + 12].reshape(-1, 3).mean(0) * 255
        print("COLOR", i, "#%02x%02x%02x" % tuple(int(round(v)) for v in c))
    for m in ("openvdb", "pyopenvdb", "PIL", "scipy", "numba"):
        try:
            print("MOD", m, "SI", getattr(__import__(m), "__version__", ""))
        except Exception as e:
            print("MOD", m, "NO", e)
    p = bpy.context.preferences.addons["cycles"].preferences
    p.compute_device_type = "OPTIX"
    p.get_devices()
    print("OPTIX", [d.name for d in p.devices], "numpy", np.__version__)
