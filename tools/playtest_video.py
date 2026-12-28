# -*- coding: utf-8 -*-
"""La parte de `playtest.py hojas` que corre dentro de Blender (aquí no hay ni cv2 ni ffmpeg).

  herramientas\\blender\\comun\\lanzar.ps1 tools\\playtest_video.py -Argumentos "<trabajo.json>"

trabajo.json: video, carpeta, nombre, segundos [s], rotulos [texto], columnas. Lo escribe playtest.py.
"""
import json
import os
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
_RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(_RAIZ, "herramientas", "blender", "comun"))

import bpy  # noqa: E402
import numpy as np  # noqa: E402
import recortes as R  # noqa: E402

ANCHO = 640
ALTO_ROTULO = 27
SEPARACION = 6


def main(ruta):
    with open(ruta, encoding="utf-8") as f:
        T = json.load(f)
    sc = bpy.context.scene
    tira = sc.sequence_editor_create().strips.new_movie("v", T["video"], 1, 1)
    el = tira.elements[0]
    ancho = min(ANCHO, el.orig_width)
    alto = int(round(ancho * el.orig_height / el.orig_width)) // 2 * 2
    fps = tira.fps
    total = int(tira.frame_final_duration)
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = ancho, alto, 100
    tira.transform.scale_x = tira.transform.scale_y = ancho / el.orig_width
    sc.view_settings.view_transform = "Standard"          # sin revelado: los colores del vídeo tal cual
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.compression = 0
    sc.frame_start, sc.frame_end = 1, total
    tmp = tempfile.mkdtemp(prefix="playtest_")
    try:
        columnas = T["columnas"]
        por_hoja = columnas * 4
        cuadros = list(zip(T["segundos"], T["rotulos"]))
        for h in range(0, len(cuadros), por_hoja):
            grupo = cuadros[h:h + por_hoja]
            filas = -(-len(grupo) // columnas)
            alto_celda = alto + ALTO_ROTULO
            hoja = np.full((filas * (alto_celda + SEPARACION), columnas * (ancho + SEPARACION), 3), 0.15, np.float32)
            for i, (s, texto) in enumerate(grupo):
                sc.frame_current = min(total, max(1, int(round(s * fps)) + 1))
                sc.render.filepath = os.path.join(tmp, "f.png")
                bpy.ops.render.render(write_still=True)
                x = (i % columnas) * (ancho + SEPARACION)
                y = (i // columnas) * (alto_celda + SEPARACION)
                hoja[y:y + ALTO_ROTULO, x:x + ancho] = 1.0
                R.texto(hoja, x + 2, y, texto[:(ancho - 4) // 18], escala=3, fondo=None)
                im = R.cargar(sc.render.filepath)
                hoja[y + ALTO_ROTULO:y + alto_celda, x:x + ancho] = im[:alto, :ancho, :3]
            R.guardar(os.path.join(T["carpeta"], "%s_%02d.png" % (T["nombre"], h // por_hoja + 1)), hoja)
        print("HOJAS_HECHAS %d fotogramas" % len(cuadros))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1])
