"""Texturas repetibles para la pared de altura (11/12/2026).

T_Granite_Rocks (Stylescape HD) no casa por los bordes: medido, la diferencia entre la columna izquierda y la derecha es 15,4
(3,9 entre dos columnas del interior). En la pared de altura (pared_altura.gdshader, repetición cada 2,3 u) dejaba una costura
vertical en cada repetición. Este guion hace una copia repetible: mezcla la textura con ella misma desplazada media vuelta
(cuyos bordes son el centro de la original y casan al repetirse), con un peso que vale 1 en el centro y 0 en los bordes.

Salida: <nombre>_Rep_D.png y _Rep_N.png junto a la original (arte/stylescape_hd/texturas, fuera de git como el pack).
Después hay que importarlas: Godot --headless --path . --import
Uso: python herramientas/texturas_repetibles.py
"""
import os
import sys

import numpy as np
from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CARPETA = os.path.join(RAIZ, "arte", "stylescape_hd", "texturas")
TEXTURAS = ["StylescapeHD__T_Granite_Rocks"]
BANDA = 0.22          # fracción del lado en que se mezcla cerca de cada borde


def peso(n: int) -> np.ndarray:
    u = (np.arange(n) + 0.5) / n
    d = np.minimum(u, 1.0 - u) / BANDA
    d = np.clip(d, 0.0, 1.0)
    return d * d * (3.0 - 2.0 * d)


def repetible(a: np.ndarray) -> np.ndarray:
    h, w = a.shape[:2]
    b = np.roll(np.roll(a, h // 2, axis=0), w // 2, axis=1)
    m = (peso(h)[:, None] * peso(w)[None, :])[..., None]
    return a * m + b * (1.0 - m)


def costura(a: np.ndarray) -> tuple:
    return (float(np.abs(a[:, 0] - a[:, -1]).mean()), float(np.abs(a[0] - a[-1]).mean()))


def ajustes_de_importacion(src: str, dst: str) -> None:
    """La copia se importa como la original (mipmaps, compresión VRAM y, en la _N, mapa de normales). Sin esto Godot la
    importaba sin mipmaps ni marca de normales."""
    o = src + ".import"
    if not os.path.exists(o):
        return
    with open(o, encoding="utf-8") as f:
        params = f.read()
    params = params[params.index("[params]"):]
    d = dst + ".import"
    cabeza = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n'
    if os.path.exists(d):
        with open(d, encoding="utf-8") as f:
            actual = f.read()
        if "[params]" in actual:
            cabeza = actual[:actual.index("[params]")]
    with open(d, "w", encoding="utf-8", newline="\n") as f:
        f.write(cabeza + params)


def main() -> int:
    for base in TEXTURAS:
        for suf in ("D", "N"):
            src = os.path.join(CARPETA, "%s_%s.png" % (base, suf))
            if not os.path.exists(src):
                print("falta", src)
                return 1
            img = Image.open(src)
            modo = img.mode
            a = np.asarray(img.convert("RGBA" if "A" in modo else "RGB")).astype(np.float64)
            r = repetible(a)
            if suf == "N":
                # normales: renormalizar xy/z tras la mezcla (el mapa guarda 0..255 → -1..1)
                v = r[..., :3] / 127.5 - 1.0
                v /= np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-6)
                r[..., :3] = (v + 1.0) * 127.5
            out = Image.fromarray(np.clip(np.round(r), 0, 255).astype(np.uint8), "RGBA" if r.shape[-1] == 4 else "RGB")
            dst = os.path.join(CARPETA, "%s_Rep_%s.png" % (base, suf))
            out.save(dst)
            ajustes_de_importacion(src, dst)
            print("%s: costura izq-der/arriba-abajo %.1f/%.1f -> %.1f/%.1f" % (os.path.basename(dst), *costura(a), *costura(r)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
