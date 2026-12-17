"""LÁMINA DEL DESPUÉS del plan de capacidades (17/12/2026). Lee las carpetas cap_* de docs/capturas/lamina_capacidades (sin_capacidades.png,
con_capacidades.png y el look.json de herramientas/medidor_look.py) y escribe LAMINA_CAPACIDADES_DESPUES.png.
  python herramientas/medidor_look.py docs/capturas/lamina_capacidades/cap_*      (primero)
  python herramientas/lamina_capacidades_despues.py
"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

BASE = os.path.join("docs", "capturas", "lamina_capacidades")
FILAS = [
    ("cap_cueva_inicio", "Cueva de Terra Fina · sala de salida", "LUT de cueva: los negros suben un poco; sigue siendo tenue"),
    ("cap_cueva", "Cueva de Terra Fina · foco de una sala", "Haz de luz por la grieta del techo sobre el foco de la sala, polvo dentro"),
    ("cap_bosque", "Bosque · PruebaDemoNovedades", "Claros sin quemar, sombras de nubes con el viento, realce de la jugadora, suelo sin cuadrícula"),
    ("cap_bosque_piloto", "Bosque · BosquePiloto01", "Lo mismo en otro bosque (las mejoras se montan solas en todos)"),
]
W = 900
H = int(W * 9 / 16)
M = 24
TXT = 120


def fuente(t):
    for f in ("C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"):
        if os.path.exists(f):
            return ImageFont.truetype(f, t)
    return ImageFont.load_default()


F1, F2, F3 = fuente(30), fuente(21), fuente(18)


def linea(lk):
    s = "oscuros %d %% · claros %d %% · fondo/cerca %.2f" % (lk["oscuros"], lk["claros"], lk["fondo_vs_cerca"])
    if "jugadora" in lk:
        s += " · jugadora %d / alrededor %d" % (lk["jugadora"], lk["alrededor"])
    if "gpu_ms" in lk:
        s += " · GPU %.1f ms" % lk["gpu_ms"]
    return s


def main():
    alto = 110 + len(FILAS) * (H + TXT + M) + 60
    lam = Image.new("RGB", (M * 3 + W * 2, alto), (24, 24, 26))
    d = ImageDraw.Draw(lam)
    d.text((M, 24), "Plan de capacidades F0-F6 · antes (izquierda) y después (derecha) · 17/12/2026", font=F1, fill=(240, 236, 226))
    d.text((M, 66), "En el juego: Ctrl+F6 enciende y apaga todas las mejoras para comparar. Medidas: herramientas/medidor_look.py; GPU = mediana de 3 ventanas.",
           font=F3, fill=(190, 186, 176))
    y = 110
    for carpeta, titulo, que in FILAS:
        c = os.path.join(BASE, carpeta)
        if not os.path.exists(os.path.join(c, "con_capacidades.png")):
            continue
        look = json.load(open(os.path.join(c, "look.json"), encoding="utf-8"))
        d.text((M, y), titulo, font=F2, fill=(240, 236, 226))
        d.text((M, y + 30), que, font=F3, fill=(200, 196, 186))
        for i, n in enumerate(("sin_capacidades", "con_capacidades")):
            im = Image.open(os.path.join(c, n + ".png")).convert("RGB").resize((W, H), Image.LANCZOS)
            x = M + i * (W + M)
            lam.paste(im, (x, y + 62))
            d.text((x, y + 62 + H + 8), ("ANTES · " if i == 0 else "DESPUÉS · ") + linea(look[n]), font=F3,
                   fill=(220, 210, 190) if i == 0 else (200, 235, 200))
        y += H + TXT + M
    d.text((M, alto - 44), "Rendimiento (F0): el techo de sombra de la cueva pasó de 436 536 losetas a 846 tiras: 20,7 → 5,9 ms en las salas con techo. "
           "Las mejoras cuestan +0,1 ms en la cueva y +1,3 ms en el bosque.", font=F3, fill=(190, 186, 176))
    out = os.path.join(BASE, "LAMINA_CAPACIDADES_DESPUES.png")
    lam.save(out)
    print(out, lam.size)


if __name__ == "__main__":
    main()
