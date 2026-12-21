"""20/12/2026 · Junta las capturas del borde natural legible: cada sitio, SIN cinta a la izquierda y CON cinta a la derecha.

    python herramientas/componer_borde_natural.py

Lee docs/capturas/borde_natural_2026-12-20/<nivel>_<n>_sin.png y _con.png y escribe <nivel>_<n>_comparar.jpg y un índice HTML
(borde_natural.html) para abrir de una vez.
"""
import glob
import os

from PIL import Image, ImageDraw

DIR = os.path.join(os.path.dirname(__file__), "..", "docs", "capturas", "borde_natural_2026-12-20")


def main() -> None:
    pares = []
    for sin in sorted(glob.glob(os.path.join(DIR, "*_sin.png"))):
        con = sin[:-8] + "_con.png"
        if not os.path.exists(con):
            continue
        a = Image.open(sin).convert("RGB")
        b = Image.open(con).convert("RGB")
        w, h = a.size
        lienzo = Image.new("RGB", (w * 2 + 12, h + 44), (24, 24, 24))
        lienzo.paste(a, (0, 44))
        lienzo.paste(b, (w + 12, 44))
        d = ImageDraw.Draw(lienzo)
        d.text((12, 12), "ANTES: un arbol por casilla (el choque llega antes que el modelo)", fill=(230, 230, 230))
        d.text((w + 24, 12), "AHORA: seto liso continuo + orla de matas y helechos en la linea donde para la jugadora", fill=(230, 230, 230))
        salida = sin[:-8] + "_comparar.jpg"
        lienzo.save(salida, quality=88)
        pares.append(os.path.basename(salida))
    with open(os.path.join(DIR, "borde_natural.html"), "w", encoding="utf-8") as f:
        f.write("<!DOCTYPE html><meta charset='utf-8'><title>Borde natural legible</title>"
                "<body style='background:#181818;color:#ddd;font-family:sans-serif'>"
                "<h2>Borde natural legible · 20/12/2026</h2>"
                "<p>Izquierda: antes. Derecha: con la cinta de cierre. ¿Se lee dónde se puede pasar?</p>")
        for p in pares:
            f.write(f"<p>{p}</p><img src='{p}' style='width:100%;max-width:1800px'><hr>")
    print(f"{len(pares)} comparaciones en {os.path.abspath(DIR)}")


if __name__ == "__main__":
    main()
