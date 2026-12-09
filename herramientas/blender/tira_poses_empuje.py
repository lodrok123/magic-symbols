#!/usr/bin/env python3
"""Junta las vistas que renderiza clip_empuje_piloto.py (--tira DIR) en una tira: filas = tres cuartos y perfil, columnas = fotogramas (9/12, piloto Empuje Blender).
Pasada 2 (9/12): el panel «Empuje» de la lámina (arte/conceptos/cast_jugadora_2026-12-09/lamina_lanzar_con_el_libro_v2.webp, recorte x 20–520, y 400–920) va a la IZQUIERDA para comparar.
Uso: python herramientas/blender/tira_poses_empuje.py DIR_VISTAS SALIDA.png [0,3,6,8,10,14,20]"""
import os
import sys
from PIL import Image, ImageDraw

d, salida = sys.argv[1], sys.argv[2]
fr = [int(x) for x in (sys.argv[3] if len(sys.argv) > 3 else "0,3,6,8,10,14,20").split(",")]
etiq = {0: "f0 Preparar", 3: "f3 Arrancar", 6: "f6 Aceleracion", 8: "f8 SOLTAR (disparo)", 10: "f10 Rebase", 12: "f12 Mantener", 14: "f14 Recuperar", 20: "f20 Final"}
vistas = ["tres_cuartos", "perfil"]
ims = [[Image.open(f"{d}/{v}_f{f:02d}.png").convert("RGB") for f in fr] for v in vistas]
w, h = ims[0][0].size
raiz = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
lam = Image.open(os.path.join(raiz, "arte/conceptos/cast_jugadora_2026-12-09/lamina_lanzar_con_el_libro_v2.webp")).convert("RGB").crop((20, 400, 520, 920))
lw = int(lam.width * (2 * h) / lam.height)
lam = lam.resize((lw, 2 * h))
hoja = Image.new("RGB", (lw + w * len(fr), h * 2), "white")
hoja.paste(lam, (0, 0))
dib = ImageDraw.Draw(hoja)
dib.text((8, 8), "LAMINA: Empuje", fill=(0, 0, 0))
for r, fila in enumerate(ims):
    for c, im in enumerate(fila):
        hoja.paste(im, (lw + c * w, r * h))
        if r == 0:
            dib.text((lw + c * w + 8, 8), etiq.get(fr[c], "f%d" % fr[c]), fill=(0, 0, 0))
dib.text((lw + 8, h - 20), "tres cuartos (delante, a su izquierda)", fill=(0, 0, 0))
dib.text((lw + 8, h + 8), "perfil (desde su derecha)", fill=(0, 0, 0))
hoja.save(salida)
