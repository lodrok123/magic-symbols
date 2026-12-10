# lamina_vfx_curso.py - junta las fotos de herramientas/captura_vfx_curso.gd en una lámina por filas (10/12/2026):
# columna 0 = efecto actual (texturas de Le Lu), columnas 1-3 = la misma textura cambiada por una del curso.
# Uso:  python herramientas/lamina_vfx_curso.py [carpeta]   (por defecto docs/capturas/vfx_curso_2026-12-10)
# Necesita Pillow. Deja LAMINA.png en la carpeta, con la miniatura de cada textura bajo su foto.

import os
import sys
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TITULOS = {
    "fuego_ruido": "Fuego · ruido de la bola",
    "fuego_lenguas": "Fuego · lenguas de la llama",
    "agua_causticas": "Agua · cáusticas",
    "agua_flujo": "Agua · flujo (distorsión)",
    "tierra_marca": "Tierra · marca en el suelo del pilar",
}


def fuente(t):
    for f in ("C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"):
        if os.path.exists(f):
            return ImageFont.truetype(f, t)
    return ImageFont.load_default()


def miniatura(ruta, lado):
    im = Image.open(ruta).convert("RGBA")
    fondo = Image.new("RGBA", im.size, (40, 40, 44, 255))
    im = Image.alpha_composite(fondo, im).convert("RGB")
    im.thumbnail((lado, lado))
    return im


def main():
    carpeta = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, "docs", "capturas", "vfx_curso_2026-12-10")
    filas = []
    for linea in open(os.path.join(carpeta, "filas.txt"), encoding="utf-8"):
        clave, actual, cands = linea.strip().split("|")
        if os.path.exists(os.path.join(carpeta, clave + "_0.png")):
            filas.append((clave, actual, cands.split(",")))
    w, h = Image.open(os.path.join(carpeta, filas[0][0] + "_0.png")).size
    esc = 0.6
    cw, ch = int(w * esc), int(h * esc)
    mini = 64
    cab, pie, izq = 40, mini + 26, 0
    alto_fila = cab + ch + pie
    lam = Image.new("RGB", (4 * cw + 5 * 8, len(filas) * alto_fila + 60), (28, 28, 32))
    d = ImageDraw.Draw(lam)
    d.text((10, 12), "Texturas del curso en los VFX actuales · columna 1 = como está hoy · 2-4 = una textura cambiada",
           fill=(240, 240, 240), font=fuente(22))
    y = 60
    for clave, actual, cands in filas:
        d.text((10, y + 8), TITULOS.get(clave, clave), fill=(255, 200, 120), font=fuente(20))
        texturas = [os.path.join(RAIZ, "assets", "vfx", "lelu_noise", actual)] + \
                   [os.path.join(RAIZ, "arte", "vfx_curso", c.replace("/", os.sep)) for c in cands]
        nombres = ["ACTUAL · " + actual] + [c.split("/")[-1] for c in cands]
        for i in range(4):
            x = 8 + i * (cw + 8)
            foto = os.path.join(carpeta, "%s_%d.png" % (clave, i))
            if os.path.exists(foto):
                lam.paste(Image.open(foto).convert("RGB").resize((cw, ch)), (x, y + cab))
            if os.path.exists(texturas[i]):
                lam.paste(miniatura(texturas[i], mini), (x, y + cab + ch + 4))
            d.text((x + mini + 8, y + cab + ch + 6), "%d. %s" % (i + 1, nombres[i]), fill=(220, 220, 220), font=fuente(15))
        y += alto_fila
    salida = os.path.join(carpeta, "LAMINA.png")
    lam.save(salida)
    print("Lámina:", salida)


if __name__ == "__main__":
    main()
