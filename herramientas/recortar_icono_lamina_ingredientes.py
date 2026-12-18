"""13/12/2026 · Recorta UN icono de las laminas 2D de ingredientes (arte/laminas/ingredientes_2d_2026-12-01, 5 x 2 celdas con alfa) a arte/iconos/<id>.png
(256 x 256, fondo transparente, margen de 14 px, como los de herramientas/recortar_lamina_iconos.py). La celda sale de asignaciones_glossy_3d.tsv.
Uso:  python herramientas/recortar_icono_lamina_ingredientes.py <id> [<id> ...]
Despues: godot --headless --path . --import   (para que Objetos.tiene_icono lo vea)."""
import csv, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

CARPETA = "arte/laminas/ingredientes_2d_2026-12-01"
LADO, MARGEN = 256, 14

def main():
    filas = {f["id"]: f for f in csv.DictReader(open(os.path.join(CARPETA, "asignaciones_glossy_3d.tsv"), encoding="utf-8"), delimiter="\t")}
    for ident in sys.argv[1:]:
        f = filas[ident]
        im = Image.open(os.path.join(CARPETA, f["archivo"])).convert("RGBA")
        w, h = im.size
        cw, ch = w / 5.0, h / 2.0
        c, r = int(f["columna"]) - 1, int(f["fila"]) - 1
        a = np.asarray(im)[:, :, 3] > 24
        # El objeto de la celda = las manchas de alfa cuyo centro cae dentro de ella (asi no se corta un objeto que asoma a la celda vecina ni se cuela el vecino).
        etiquetas, n = ndi.label(ndi.binary_dilation(a, iterations=6))
        centros = ndi.center_of_mass(a, etiquetas, range(1, n + 1))
        mias = [i + 1 for i, (cy, cx) in enumerate(centros) if c * cw <= cx < (c + 1) * cw and r * ch <= cy < (r + 1) * ch]
        m = np.isin(etiquetas, mias) & a
        ys, xs = np.where(m)
        x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        px = np.asarray(im).copy()
        px[~np.isin(etiquetas, mias)] = 0
        rec = Image.fromarray(px).crop((x0, y0, x1, y1))
        k = (LADO - 2 * MARGEN) / max(rec.size)
        rec = rec.resize((max(1, round(rec.size[0] * k)), max(1, round(rec.size[1] * k))), Image.LANCZOS)
        lienzo = Image.new("RGBA", (LADO, LADO), (0, 0, 0, 0))
        lienzo.paste(rec, ((LADO - rec.size[0]) // 2, (LADO - rec.size[1]) // 2), rec)
        lienzo.save("arte/iconos/%s.png" % ident)
        print(ident, f["archivo"], "fila", f["fila"], "col", f["columna"], "recorte", (x0, y0, x1, y1), "->", rec.size)

main()
