# -*- coding: utf-8 -*-
"""Monta en GIF los fotogramas de herramientas/captura_clips_candidatos.gd y escribe una página para verlos.
Uso:  python herramientas/montar_clips_candidatos.py [carpeta]      (por defecto output/revision_anim/clips)
Salida: <carpeta>/<clip>.gif y <carpeta>/CLIPS.html."""
import io, os, sys
from PIL import Image

GRUPOS = [
    ("Frenada corriendo", ["Run_To_Stop_3", "Standing_Run_Forward_Stop", "Run_To_Stop_2"]),
    ("Frenada andando", ["Female_Stop_Walking", "Stop_Walking"]),
    ("Media vuelta", ["Running_Turn_180", "Sprint_Turn", "Quick_180_Turn", "Walking_Turn_180"]),
    ("Arranque", ["Idle_To_Running", "Start_Walking_3"]),
    ("Paso lateral y retroceso", ["Left_Strafe_Walk", "Right_Strafe_Walk", "Standing_Walk_Left", "Standing_Walk_Right", "Walking_Backwards"]),
]
FPS = 15


def main():
    raiz = sys.argv[1] if len(sys.argv) > 1 else os.path.join("output", "revision_anim", "clips")
    hechos = {}
    for d in sorted(os.listdir(raiz)):
        carpeta = os.path.join(raiz, d)
        if not os.path.isdir(carpeta):
            continue
        fr = [Image.open(os.path.join(carpeta, f)).convert("RGB") for f in sorted(os.listdir(carpeta)) if f.endswith(".png")]
        if not fr:
            continue
        pal = [f.quantize(colors=128, method=Image.MEDIANCUT) for f in fr]
        # Pausa de medio segundo al final para ver dónde acaba el clip antes de que vuelva a empezar.
        dur = [int(1000 / FPS)] * (len(pal) - 1) + [600]
        pal[0].save(os.path.join(raiz, d + ".gif"), save_all=True, append_images=pal[1:], duration=dur, loop=0)
        hechos[d] = (len(fr) - 1) / float(FPS)
    h = ["<!doctype html><meta charset='utf-8'><title>Clips candidatos</title>",
         "<style>body{font-family:sans-serif;background:#222;color:#eee;margin:20px}h2{margin-top:28px}.f{display:flex;flex-wrap:wrap;gap:14px}"
         ".c{background:#333;padding:8px;border-radius:6px}.c img{display:block;width:360px}.c b{display:block;margin:6px 0 2px}</style>",
         "<h1>Clips candidatos de frenada, giro, arranque y paso lateral</h1>",
         "<p>Clips de Mixamo puestos sobre la jugadora, tal cual, sin recortar ni ajustar. La cámara sigue a la jugadora: lo que avanza el clip se ve en las baldosas del suelo (cada una mide media unidad).</p>"]
    for titulo, clips in GRUPOS + [("Otros", [c for c in hechos if not any(c in g[1] for g in GRUPOS)])]:
        clips = [c for c in clips if c in hechos]
        if not clips:
            continue
        h.append("<h2>%s</h2><div class='f'>" % titulo)
        for c in clips:
            h.append("<div class='c'><img src='%s.gif'><b>%s</b>%.2f s</div>" % (c, c, hechos[c]))
        h.append("</div>")
    io.open(os.path.join(raiz, "CLIPS.html"), "w", encoding="utf-8").write("\n".join(h))
    print("gifs:", len(hechos))


main()
