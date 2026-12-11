#!/usr/bin/env python3
"""Plano y lámina del recorrido nuevo de la Cueva de Terra Fina (11/12/2026, CuevaTerrafinaRecorrido01).

  python herramientas/lamina_cueva_recorrido.py <carpeta_capturas> <carpeta_salida>

<carpeta_capturas> trae los PNG de captura_cueva_recorrido.gd. Sale <salida>/plano.png (el nivel con las salas coloreadas por tema y numeradas
en el orden de la ruta) y <salida>/lamina.jpg (el plano y las capturas con su pie).
"""
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parent.parent
NIVEL = "CuevaTerrafinaRecorrido01"
CAMINO = ["boca", "pas1", "p1", "galeria", "p2", "pas2", "cara", "arq", "guar", "pas3", "haz", "riegos", "fila", "jefe", "salida"]
COLOR_TEMA = {"obra": (196, 164, 96), "boca": (120, 150, 190), "mina": (150, 120, 100), "galeria": (110, 150, 120), "setas": (170, 120, 170),
              "cristales": (110, 190, 210)}
PIES = {
    "1_entrada": "Entrada: la boca desde MonteSumicio",
    "2_obra_vagoneta": "Obra: la vía de la vagoneta (primer puzle del camino)",
    "3_obra_galeria": "Obra: galería de los gatopedros",
    "4_ramal_roca_vagoneta": "Ramal de roca (mina): la vagoneta contra el muro",
    "5_ramal_cristales": "Ramal de roca (cristales): el cristal dormido",
    "6_sala_del_rostro": "Lugar único: la sala del rostro",
    "7_vena_recta": "Lugar único: la vena recta (da el haz)",
    "8_obra_fila_braseros": "Obra: la fila de braseros (haz sostenido)",
    "9_arena_del_jefe": "Arena del Elemental del bosque (10 x 10)",
}


def fuente(n: int) -> ImageFont.ImageFont:
    for f in ("C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"):
        try:
            return ImageFont.truetype(f, n)
        except OSError:
            pass
    return ImageFont.load_default()


def leer():
    filas, zonas = [], []
    for linea in (RAIZ / "mundo/datos_nivel/mapas" / f"{NIVEL}.txt").read_text(encoding="utf-8").split("\n"):
        if linea.startswith(";"):
            m = re.match(r"; zona (\d+),(\d+)\.\.(\d+),(\d+) .*nombre=(\S+) .*?(?:tema=(\S+))?$", linea)
            if m and m.group(5):
                t = re.search(r"tema=(\S+)", linea)
                zonas.append((int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4)), m.group(5), t.group(1) if t else ""))
        elif linea:
            filas.append(linea)
    return filas, zonas


def plano(salida: Path) -> Path:
    filas, zonas = leer()
    c = 10
    w, h = len(filas[0]), len(filas)
    img = Image.new("RGB", (w * c, h * c), (24, 22, 26))
    d = ImageDraw.Draw(img)
    for y, f in enumerate(filas):
        for x, ch in enumerate(f):
            if ch != "#":
                d.rectangle([x * c, y * c, x * c + c - 1, y * c + c - 1], fill=(70, 66, 62) if ch in ".g" else (90, 60, 50))
    for x0, y0, x1, y1, nombre, tema in zonas:
        if nombre.startswith("sala_"):
            continue
        col = COLOR_TEMA.get(tema, (150, 150, 150))
        ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ImageDraw.Draw(ov).rectangle([x0 * c, y0 * c, (x1 + 1) * c - 1, (y1 + 1) * c - 1], fill=col + (110,), outline=col + (255,))
        img = Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")
        d = ImageDraw.Draw(img)
    f12 = fuente(12)
    for x0, y0, x1, y1, nombre, tema in zonas:
        if nombre.startswith("sala_"):
            continue
        t = nombre.replace("pz_", "").replace("lugar_sala_", "").replace("claro_", "c")
        d.text((x0 * c + 3, y0 * c + 2), t[:18], fill=(255, 255, 255), font=f12)
    # leyenda
    x = 8
    for tema, col in COLOR_TEMA.items():
        d.rectangle([x, 8, x + 14, 22], fill=col)
        d.text((x + 18, 6), tema, fill=(255, 255, 255), font=fuente(14))
        x += 100
    out = salida / "plano.png"
    img.save(out)
    return out


def lamina(caps: Path, salida: Path, p: Path) -> Path:
    ancho_c, alto_c = 640, 360
    fotos = [(k, caps / f"{k}.png") for k in PIES if (caps / f"{k}.png").exists()]
    pl = Image.open(p)
    alto_pl = 860
    pl = pl.resize((int(pl.width * alto_pl / pl.height), alto_pl), Image.LANCZOS)
    cols = 3
    filas_n = (len(fotos) + cols - 1) // cols
    W = pl.width + 20 + cols * (ancho_c + 10) + 10
    H = max(alto_pl + 80, filas_n * (alto_c + 40) + 80)
    lam = Image.new("RGB", (W, H), (18, 18, 20))
    d = ImageDraw.Draw(lam)
    d.text((10, 8), "Cueva de Terra Fina: recorrido nuevo (primera pasada del generador, CuevaTerrafinaRecorrido01)", fill=(255, 255, 255), font=fuente(26))
    lam.paste(pl, (10, 60))
    for i, (k, ruta) in enumerate(fotos):
        im = Image.open(ruta).convert("RGB").resize((ancho_c, alto_c), Image.LANCZOS)
        x = pl.width + 20 + (i % cols) * (ancho_c + 10)
        y = 60 + (i // cols) * (alto_c + 40)
        lam.paste(im, (x, y))
        d.text((x, y + alto_c + 4), PIES[k], fill=(230, 230, 230), font=fuente(16))
    out = salida / "lamina.jpg"
    lam.save(out, quality=88)
    return out


if __name__ == "__main__":
    caps = Path(sys.argv[1])
    sal = Path(sys.argv[2])
    sal.mkdir(parents=True, exist_ok=True)
    p = plano(sal)
    print(lamina(caps, sal, p))
