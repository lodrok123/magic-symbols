"""Recorta las láminas de conceptos de puzles (cabecera + tres filas: ANTES · receta · SOLUCIÓN) en una imagen por puzle.

8/12/2026, segunda integración de bosque (láminas 22-42 de fuego y agua). Uso:
    python herramientas/recortar_laminas_conceptos.py <carpeta con las láminas .png> <carpeta de salida>
Cada lámina se llama `<algo>_<a>-<b>[_v2].png` (p. ej. fuego_agua_bosque_25-27_v2.png): sus tres filas son los puzles a, a+1, a+2.
Si hay `_v2` y la original, vale la `_v2`. Salida: `<n>.jpg` (calidad 88) y `<n>_lamina.txt` con el nombre de la lámina de origen.
"""
import re
import sys
from pathlib import Path

from PIL import Image

# Fracciones de alto de cada fila (medidas en la lámina 22-24: cabecera hasta el 9 %, tres franjas iguales).
FILAS = [(0.090, 0.395), (0.393, 0.690), (0.688, 0.995)]


def main() -> None:
    origen = Path(sys.argv[1])
    salida = Path(sys.argv[2])
    salida.mkdir(parents=True, exist_ok=True)
    laminas: dict[int, Path] = {}
    for p in sorted(origen.glob("*.png")):
        m = re.search(r"_(\d+)-(\d+)(_v\d+)?\.png$", p.name)
        if not m:
            continue
        a = int(m.group(1))
        if a in laminas and not m.group(3):
            continue  # ya hay una _v2
        laminas[a] = p
    for a, p in sorted(laminas.items()):
        img = Image.open(p).convert("RGB")
        w, h = img.size
        for i, (y0, y1) in enumerate(FILAS):
            n = a + i
            img.crop((0, int(h * y0), w, int(h * y1))).save(salida / f"{n}.jpg", quality=88)
            (salida / f"{n}_lamina.txt").write_text(p.name, encoding="utf-8")
            print(n, p.name)


if __name__ == "__main__":
    main()
