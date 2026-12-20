"""Compara las fotos de un A/B (herramientas/captura_ab_tirones.gd): python herramientas/comparar_fotos_ab.py <carpeta> <etiquetaA> <etiquetaB> [etiquetaRuido]
Imprime por casilla la diferencia media y máxima (0-255 por canal) y el % de píxeles distintos. Si se da una tercera etiqueta (la misma configuración que A,
repetida) se compara también A contra ella: es lo que cambia la imagen por sí sola (partículas, agua, viento)."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image


def comparar(a: Path, b: Path):
    ia = np.asarray(Image.open(a).convert("RGB"), dtype=np.int16)
    ib = np.asarray(Image.open(b).convert("RGB"), dtype=np.int16)
    if ia.shape != ib.shape:
        return None
    d = np.abs(ia - ib)
    por_pixel = d.max(axis=2)
    return float(d.mean()), int(d.max()), float((por_pixel > 0).mean() * 100.0), float((por_pixel > 8).mean() * 100.0)


def main() -> None:
    carpeta = Path(sys.argv[1])
    ea, eb = sys.argv[2], sys.argv[3]
    er = sys.argv[4] if len(sys.argv) > 4 else None
    for fa in sorted(carpeta.glob(f"*_{ea}.png")):
        base = fa.name[: -len(f"_{ea}.png")]
        pares = [(f"{ea} vs {eb}", carpeta / f"{base}_{eb}.png")]
        if er:
            pares.append((f"{ea} vs {er} (ruido)", carpeta / f"{base}_{er}.png"))
        for rotulo, fb in pares:
            if not fb.exists():
                print(f"{base:>8}  {rotulo:24} falta {fb.name}")
                continue
            r = comparar(fa, fb)
            if r is None:
                print(f"{base:>8}  {rotulo:24} tamaños distintos")
                continue
            print(f"{base:>8}  {rotulo:24} media {r[0]:.4f} · máx {r[1]:3d} · píxeles distintos {r[2]:.3f} % · distintos en más de 8 niveles {r[3]:.3f} %")


main()
