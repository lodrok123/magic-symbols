"""Compara dos carpetas de capturas PNG del mismo nombre (antes/después de una optimización).

    python herramientas/comparar_capturas.py <carpeta_a> <carpeta_b> [carpeta_salida]

Por cada imagen: diferencia media (0-255), % de píxeles que cambian más de 12 niveles, y una imagen de diferencia ×4 en la salida.
"""
import sys, os
import numpy as np
from PIL import Image

a, b = sys.argv[1], sys.argv[2]
salida = sys.argv[3] if len(sys.argv) > 3 else None
if salida:
    os.makedirs(salida, exist_ok=True)
for nombre in sorted(os.listdir(a)):
    if not nombre.endswith(".png") or not os.path.exists(os.path.join(b, nombre)):
        continue
    ia = np.asarray(Image.open(os.path.join(a, nombre)).convert("RGB")).astype(np.int16)
    ib = np.asarray(Image.open(os.path.join(b, nombre)).convert("RGB")).astype(np.int16)
    d = np.abs(ia - ib).max(axis=2)
    print(f"{nombre:28s} media {d.mean():5.2f}  píxeles >12: {100 * (d > 12).mean():5.2f} %  máx {d.max()}")
    if salida:
        Image.fromarray(np.clip(d * 4, 0, 255).astype(np.uint8)).save(os.path.join(salida, "dif_" + nombre))
