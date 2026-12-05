# Medidas de imagen para comparar capturas del piloto de arte con las referencias (plan V7, bloque 0).
#   python herramientas/medir_imagen_arte.py <png o carpeta> [...]
# Por imagen:
#   p10 / p50 / p90   luminancia (0-255) de los percentiles: el reparto de valor
#   rango             p90 - p10: cuánto se separan la sombra y la luz
#   sombra            fracción de píxeles por debajo del 55 % de la luminancia de p90 (masas oscuras)
#   verdes            familias de verde: tramos de 12° de tono con más del 6 % de los píxeles verdes
#   ancho_verde       grados de tono que abarca el 80 % central de los verdes
#   calido            fracción de píxeles no verdes y claros con rojo > azul + 12 (piedra y tierra cálidas)
#   sat               saturación media
import colorsys
import os
import sys

import numpy as np
from PIL import Image


def medir(ruta: str) -> dict:
    img = Image.open(ruta).convert("RGB")
    img.thumbnail((480, 480))
    a = np.asarray(img).astype(np.float32) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
    p10, p50, p90 = np.percentile(lum, [10, 50, 90])
    mx = a.max(-1)
    mn = a.min(-1)
    sat = np.where(mx > 0.001, (mx - mn) / np.maximum(mx, 0.001), 0.0)
    # tono en grados
    d = np.maximum(mx - mn, 1e-5)
    h = np.where(mx == r, ((g - b) / d) % 6.0, np.where(mx == g, (b - r) / d + 2.0, (r - g) / d + 4.0)) * 60.0
    verde = (h > 55) & (h < 175) & (sat > 0.18) & (mx > 0.12)
    familias = 0
    ancho = 0.0
    if verde.sum() > 500:
        hv = h[verde]
        cuenta, _ = np.histogram(hv, bins=10, range=(55, 175))
        familias = int((cuenta / cuenta.sum() > 0.06).sum())
        ancho = float(np.percentile(hv, 90) - np.percentile(hv, 10))
    resto = (~verde) & (lum > 0.25) & (sat > 0.06)
    calido = float(((r > b + 12 / 255.0) & resto).sum() / max(resto.sum(), 1))
    return {
        "p10": p10 * 255, "p50": p50 * 255, "p90": p90 * 255, "rango": (p90 - p10) * 255,
        "sombra": float((lum < 0.55 * p90).mean()), "verdes": familias, "ancho_verde": ancho,
        "calido": calido, "sat": float(sat.mean()),
    }


def main() -> None:
    rutas = []
    for arg in sys.argv[1:]:
        if os.path.isdir(arg):
            rutas += sorted(os.path.join(arg, f) for f in os.listdir(arg) if f.lower().endswith((".png", ".jpg")))
        else:
            rutas.append(arg)
    print("%-34s %5s %5s %5s %6s %7s %6s %6s %7s %5s" % ("imagen", "p10", "p50", "p90", "rango", "sombra", "verdes", "ancho", "calido", "sat"))
    suma = None
    for ruta in rutas:
        m = medir(ruta)
        print("%-34s %5.0f %5.0f %5.0f %6.0f %6.0f%% %6d %5.0f° %6.0f%% %5.2f" % (os.path.basename(ruta)[:34], m["p10"], m["p50"], m["p90"], m["rango"],
              m["sombra"] * 100, m["verdes"], m["ancho_verde"], m["calido"] * 100, m["sat"]))
        suma = m if suma is None else {k: suma[k] + m[k] for k in m}
    if suma and len(rutas) > 1:
        n = len(rutas)
        print("%-34s %5.0f %5.0f %5.0f %6.0f %6.0f%% %6.1f %5.0f° %6.0f%% %5.2f" % ("MEDIA", suma["p10"] / n, suma["p50"] / n, suma["p90"] / n, suma["rango"] / n,
              suma["sombra"] / n * 100, suma["verdes"] / n, suma["ancho_verde"] / n, suma["calido"] / n * 100, suma["sat"] / n))


if __name__ == "__main__":
    main()
