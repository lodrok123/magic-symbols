"""Lámina de la escena completa de la Cueva de Terra Fina (9/12/2026).

Junta las capturas de herramientas/captura_cueva_terra_fina.gd: por cada sala, el nivel real tal cual, la escena nueva con la cámara del juego
y la escena nueva con la cámara A de los pilotos. Uso:
    python tools/laminas_cueva_terra_fina.py <carpeta de capturas>
Saca <carpeta>/lamina_cueva_terra_fina.jpg.
"""
import os
import sys
import textwrap

from PIL import Image, ImageDraw, ImageFont

SALAS = [("entrada", "La entrada"), ("galeria_gatopedros", "Galería de los gatopedros"), ("rele_braseros", "Relé de braseros"),
         ("pista_dos_piedras", "La pista de las dos piedras"), ("cristal_dormido", "El cristal dormido"),
         ("cofre_linea", "El cofre de la línea"), ("salida", "La salida")]
COLUMNAS = [("antes", "Nivel real (antes)"), ("despues_camjuego", "Escena nueva · cámara del juego"), ("despues", "Escena nueva · cámara A")]
W, H, CAB, ROT = 640, 360, 44, 180


def fuente(t):
    for f in ("C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"):
        if os.path.exists(f):
            return ImageFont.truetype(f, t)
    return ImageFont.load_default()


def main():
    d = sys.argv[1] if len(sys.argv) > 1 else "."
    f, fg = fuente(20), fuente(26)
    lam = Image.new("RGB", (ROT + W * len(COLUMNAS), CAB + H * len(SALAS)), (24, 22, 20))
    dr = ImageDraw.Draw(lam)
    for j, (_, t) in enumerate(COLUMNAS):
        dr.text((ROT + j * W + 12, 8), t, fill=(235, 225, 200), font=fg)
    for i, (s, t) in enumerate(SALAS):
        y = CAB + i * H
        dr.multiline_text((10, y + H // 2 - 30), "\n".join(textwrap.wrap(t, 15)), fill=(235, 225, 200), font=f)
        for j, (c, _) in enumerate(COLUMNAS):
            p = os.path.join(d, "%s_%s.png" % (s, c))
            if os.path.exists(p):
                lam.paste(Image.open(p).convert("RGB").resize((W, H)), (ROT + j * W, y))
    out = os.path.join(d, "lamina_cueva_terra_fina.jpg")
    lam.save(out, quality=88)
    print(out)


if __name__ == "__main__":
    main()
