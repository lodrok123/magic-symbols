"""MEDIDOR DE LOOK (17/12/2026, F0 del plan de capacidades, docs/PLAN_CAPACIDADES_2026-12-17.md).

Mide en las fotos de herramientas/captura_lamina_capacidades.gd lo que el plan usa como objetivo, en luminancia 0-255:
  oscuros / medios / claros  % de píxeles por debajo de 50, entre medias, por encima de 200 (cueva: oscuros < 75 %)
  bandas                     luminancia media por cuartos de la foto, de arriba (lejos) abajo (cerca)
  fondo_vs_cerca             cuarto de arriba / cuarto de abajo (bosque: ≥ 0,8 quiere decir que lo lejano no se hunde)
  jugadora / alrededor       media en un círculo de 26 px sobre la jugadora y en el anillo de 26-70 px (bosque: separarla ≥ 30 niveles)
  saturacion                 media HSV de la foto
  gpu_ms                     la mediana que guardó la captura

  python herramientas/medidor_look.py <carpeta> [<carpeta> ...]     → tabla en la consola y look.json en cada carpeta
"""
import json
import os
import sys

import numpy as np
from PIL import Image


def medir(png, jug):
    im = Image.open(png).convert("RGB")
    a = np.asarray(im).astype(np.float32)
    lum = 0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]
    h, w = lum.shape
    r = {
        "media": round(float(lum.mean()), 1),
        "oscuros": round(float((lum < 50).mean() * 100), 1),
        "claros": round(float((lum > 200).mean() * 100), 1),
    }
    r["medios"] = round(100 - r["oscuros"] - r["claros"], 1)
    r["bandas"] = [round(float(lum[h * i // 4:h * (i + 1) // 4].mean()), 1) for i in range(4)]
    r["fondo_vs_cerca"] = round(r["bandas"][0] / max(r["bandas"][3], 1.0), 2)
    hsv = np.asarray(im.convert("HSV")).astype(np.float32)
    r["saturacion"] = round(float(hsv[..., 1].mean() / 255), 2)
    if jug:
        yy, xx = np.mgrid[0:h, 0:w]
        d = np.hypot(xx - jug[0], yy - jug[1])
        dentro = lum[d < 26]
        anillo = lum[(d >= 26) & (d < 70)]
        if dentro.size and anillo.size:
            r["jugadora"] = round(float(dentro.mean()), 1)
            r["alrededor"] = round(float(anillo.mean()), 1)
            r["separacion"] = round(abs(r["jugadora"] - r["alrededor"]), 1)
    return r


def carpeta(c):
    med = {}
    p = os.path.join(c, "medidas.json")
    if os.path.exists(p):
        med = json.load(open(p, encoding="utf-8"))
    out = {}
    for f in sorted(os.listdir(c)):
        if not f.endswith(".png"):
            continue
        n = f[:-4]
        m = med.get(n, {})
        r = medir(os.path.join(c, f), m.get("jugadora_px"))
        if "gpu_ms" in m:
            r["gpu_ms"] = m["gpu_ms"]
        out[n] = r
    json.dump(out, open(os.path.join(c, "look.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return out


if __name__ == "__main__":
    for c in sys.argv[1:]:
        print("==", c)
        print("%-20s %6s %6s %6s %6s %24s %6s %6s %6s %5s %6s" % ("foto", "media", "osc%", "med%", "cla%", "bandas", "f/c", "jug", "alr", "sat", "gpu"))
        for n, r in carpeta(c).items():
            print("%-20s %6.1f %6.1f %6.1f %6.1f %24s %6.2f %6s %6s %5.2f %6s" % (
                n, r["media"], r["oscuros"], r["medios"], r["claros"], "/".join("%d" % b for b in r["bandas"]), r["fondo_vs_cerca"],
                r.get("jugadora", "-"), r.get("alrededor", "-"), r["saturacion"], r.get("gpu_ms", "-")))
