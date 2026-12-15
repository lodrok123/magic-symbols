# -*- coding: utf-8 -*-
"""15/12/2026: monta los GIF de la revisión visual de B2 y C a partir de los fotogramas de
herramientas/captura_revision_animacion.gd.
    python herramientas/montar_revision_animacion.py
Un GIF por rumbo con tres paneles (anterior, solo máscara, máscara y paso direccional) en output/revision_anim/.
"""
import os
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "output", "revision_anim")
FRAMES = os.path.join(RAIZ, "frames")
VARIANTES = [("anterior", "ANTES"), ("mascara", "B2 · brazos y libro"), ("completo", "B2 + C · piernas por rumbo")]
RUMBOS = [(0, "frente"), (90, "lateral_a"), (180, "retroceso"), (270, "lateral_b")]
N = 31


def fuente(t):
    for f in ("segoeuib.ttf", "arialbd.ttf"):
        try:
            return ImageFont.truetype(f, t)
        except OSError:
            pass
    return ImageFont.load_default()


def main():
    f = fuente(20)
    for grados, nombre in RUMBOS:
        cuadros = []
        for i in range(N):
            paneles = [Image.open(os.path.join(FRAMES, "%s_%03d_%02d.png" % (v, grados, i))).convert("RGB") for v, _ in VARIANTES]
            an, al = paneles[0].size
            hoja = Image.new("RGB", (an * 3 + 8, al), (20, 20, 20))
            d = ImageDraw.Draw(hoja)
            for k, p in enumerate(paneles):
                hoja.paste(p, (k * (an + 4), 0))
                d.rectangle([k * (an + 4), 0, k * (an + 4) + an, 30], fill=(20, 20, 20))
                d.text((k * (an + 4) + 8, 3), VARIANTES[k][1], font=f, fill=(255, 255, 255))
            cuadros.append(hoja.quantize(colors=128, method=Image.Quantize.MEDIANCUT))
        for sufijo, ms in (("", 33), ("_lento", 133)):
            destino = os.path.join(RAIZ, "apuntar_%s%s.gif" % (nombre, sufijo))
            cuadros[0].save(destino, save_all=True, append_images=cuadros[1:], duration=ms, loop=0)
            print("guardado", destino)


if __name__ == "__main__":
    main()
