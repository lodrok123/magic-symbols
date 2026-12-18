"""Compara las capturas de medir_arboles_distancia.gd: cuánto cambia la imagen frente a la original.

Uso: python herramientas/cabana_kit/comparar_arboles_distancia.py
Lee output/arboles_distancia/<vista>_<modo>.png y medida_<modo>.json. Escribe láminas (original | variante | diferencia ×4)
y comparar.html en la misma carpeta. «orig_b» es la original repetida: su diferencia es el ruido (viento, partículas).
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

DIR = Path(__file__).resolve().parents[2] / "output" / "arboles_distancia"
VISTAS = ["senda", "patio", "castano", "conjunto"]
MODOS = [m for m in ["orig_b", "equilibrado", "rapido"] if (DIR / f"medida_{m}.json").exists()]
UMBRAL = 24  # diferencia por canal (0-255) para contar un píxel como cambiado


def cargar(vista, modo):
    return np.asarray(Image.open(DIR / f"{vista}_{modo}.png").convert("RGB")).astype(np.int16)


def main():
    medidas = {m: json.loads((DIR / f"medida_{m}.json").read_text(encoding="utf-8")) for m in ["orig"] + MODOS}
    filas = []
    for modo in MODOS:
        for vista in VISTAS:
            a, b = cargar(vista, "orig"), cargar(vista, modo)
            d = np.abs(a - b).max(axis=2)
            media = float(np.abs(a - b).mean())
            cambiados = float((d > UMBRAL).mean() * 100)
            filas.append({"modo": modo, "vista": vista, "dif_media": round(media, 2), "pixeles_cambiados_pct": round(cambiados, 2),
                          "gpu_orig": medidas["orig"][vista]["gpu"], "gpu": medidas[modo][vista]["gpu"]})
            if modo != "orig_b":
                calor = np.clip(d * 4, 0, 255).astype(np.uint8)
                lam = Image.new("RGB", (a.shape[1] * 3 // 2, a.shape[0] // 2))
                for i, img in enumerate([a.astype(np.uint8), b.astype(np.uint8), np.stack([calor] * 3, axis=2)]):
                    lam.paste(Image.fromarray(img).resize((a.shape[1] // 2, a.shape[0] // 2)), (i * a.shape[1] // 2, 0))
                dib = ImageDraw.Draw(lam)
                for i, t in enumerate(["original", modo, "diferencia x4"]):
                    dib.rectangle([i * a.shape[1] // 2 + 6, 6, i * a.shape[1] // 2 + 150, 30], fill=(10, 25, 28))
                    dib.text((i * a.shape[1] // 2 + 12, 11), t, fill=(240, 240, 230))
                lam.save(DIR / f"lamina_{vista}_{modo}.jpg", quality=90)
    (DIR / "comparacion.json").write_text(json.dumps(filas, indent=1, ensure_ascii=False), encoding="utf-8")
    for f in filas:
        print(f"{f['modo']:7} {f['vista']:9} gpu {f['gpu_orig']:6.2f} -> {f['gpu']:6.2f} ms | dif media {f['dif_media']:5.2f} | píxeles cambiados {f['pixeles_cambiados_pct']:5.2f} %")
    html = ["<!doctype html><meta charset=utf-8><title>Árboles por distancia</title>",
            "<style>body{background:#10191b;color:#e8e4da;font:15px sans-serif;margin:24px}img{width:100%;max-width:1800px;display:block;margin:6px 0 22px}td,th{padding:3px 10px;text-align:right}</style>",
            "<h1>Cabaña: árboles por distancia</h1><p>orig_b es la original repetida: su diferencia es el ruido del viento y las partículas.</p><table><tr><th>modo</th><th>vista</th><th>GPU orig</th><th>GPU</th><th>dif. media</th><th>% píxeles</th></tr>"]
    for f in filas:
        html.append(f"<tr><td>{f['modo']}</td><td>{f['vista']}</td><td>{f['gpu_orig']:.1f}</td><td>{f['gpu']:.1f}</td><td>{f['dif_media']:.2f}</td><td>{f['pixeles_cambiados_pct']:.2f}</td></tr>")
    html.append("</table>")
    for modo in [m for m in MODOS if m != "orig_b"]:
        html.append(f"<h2>{modo}</h2>")
        for vista in VISTAS:
            html.append(f"<h3>{vista}</h3><img src='lamina_{vista}_{modo}.jpg'>")
    (DIR / "comparar.html").write_text("\n".join(html), encoding="utf-8")


if __name__ == "__main__":
    main()
