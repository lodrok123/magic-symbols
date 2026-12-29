# -*- coding: utf-8 -*-
"""Las seis viñetas del disparo junto al clip DisparoHonda, congelado en el mismo instante y a la misma escala.
  herramientas\\blender\\comun\\lanzar.ps1 herramientas\\blender\\honda\\comparar_disparo.py -Argumentos "<archivo .blend de output/honda/juego> <salida> [viñetas, p. ej. 1,3]"
Sale output/honda/hojas/<salida>.png: arriba la lámina, en medio el modelo desde el mismo sitio, abajo desde la inclinación del juego.
"""
import math
import os
import sys

import bpy
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hondero as H

LAMINA = os.path.join(H.RAIZ, "docs", "conceptos", "honda", "disparo_storyboard.webp")
PX = 347.0                                                   # px de la viñeta por unidad del goblin
AZ = -65.0                                                   # la lámina lo ve desde su derecha, un poco de frente
#        segundo, px del cinturón en la viñeta, px del suelo
VIN = {1: (H.P1, 200, 480), 2: (H.METE, 193, 480), 3: (H.P3 + 0.04, 186, 480), 4: (None, 195, 483), 5: (H.P5, 178, 483), 6: (H.P6 + 0.04, 166, 478)}


def giro_atras():
    """Un instante de la segunda mitad del giro con la honda por detrás, como en la viñeta 4."""
    for f in range(int((H.GIRO + 0.45) * H.FPS), int(H.SUELTA * H.FPS)):
        x = (f / H.FPS - H.GIRO) / (H.SUELTA - H.GIRO)
        fi = 180 + 360 * H.VUELTAS * (0.25 * x + 0.75 * x ** 2)
        if math.cos(math.radians(fi)) > 0.93:
            return f / H.FPS


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    bpy.ops.wm.open_mainfile(filepath=os.path.join(H.SAL, a[0]))
    sys.path.insert(0, os.path.join(H.AQUI, "..", "comun"))
    from recortes import guardar, texto
    im = bpy.data.images.load(LAMINA)
    W, A = im.size
    L = np.empty(W * A * 4, np.float32)
    im.pixels.foreach_get(L)
    L = L.reshape(A, W, 4)[::-1, :, :3]
    print("LAMINA", W, A)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    cam = bpy.data.objects.get("cam") or H.escena_de_luz()
    ac = bpy.data.actions["DisparoHonda"]
    cols = []
    for v in [int(x) for x in a[2].split(",")] if len(a) > 2 else range(1, 7):
        t, px, suelo = VIN[v]
        t = giro_atras() if t is None else t
        i, j = (v - 1) % 3 * W // 3, (v - 1) // 3 * A // 2
        vin = np.ones((512, 512, 3), np.float32)
        r = L[j:j + A // 2, i:i + W // 3][:512, :512]
        vin[:r.shape[0], :r.shape[1]] = r
        H.foto(cam, arm, ac, int(round(t * H.FPS)), 0, 0, 1, 16)                     # coloca el fotograma
        cad = np.array(arm.pose.bones[H.P + "Hips"].matrix)[:3, 3]
        az = math.radians(AZ)
        der = np.array([math.cos(az), math.sin(az), 0])
        c = der * (np.dot(cad, der) - (px - 256) / PX)
        c[2] = (suelo - 256) / PX
        fila = [vin]
        for az_, el, ce in ((AZ, 0, c), (-35, 50, (0, 0, 0.6))):
            fila.append(np.ascontiguousarray(H.foto(cam, arm, ac, int(round(t * H.FPS)), az_, el, 512 / PX, 512, tuple(ce))))
            texto(fila[-1], 6, 6, "%d: %.2f" % (v, t), (0, 0, 0))
        cols.append(np.concatenate(fila, 0))
    sal = os.path.join(H.RAIZ, "output", "honda", "hojas", a[1] + ".png")
    guardar(sal, np.concatenate(cols, 1).astype(np.float32))
    print("HOJA ->", sal)
