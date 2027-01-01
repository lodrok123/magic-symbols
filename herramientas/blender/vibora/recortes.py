# -*- coding: utf-8 -*-
"""Corta las vistas de la lámina a output/vibora_modelo/ref/ con su máscara de silueta."""
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util

# Coordenadas sobre una lámina de 855 x 582 (se escalan al tamaño real).
BASE = (855.0, 582.0)
VISTAS = {
    "principal": (15, 5, 315, 265),
    "lateral": (318, 30, 848, 115),
    "cenital": (318, 140, 848, 225),
    "cabeza": (8, 270, 232, 452),
    "enroscada": (228, 278, 540, 468),
    "excavando": (550, 285, 845, 445),
    "muestras": (575, 498, 845, 553),
}


def mascara(rec):
    borde = np.concatenate([rec[0], rec[-1], rec[:, 0], rec[:, -1]])
    fondo = np.median(borde, axis=0)
    dist = np.sqrt(((rec - fondo) ** 2).sum(axis=2))
    # la sombra de contacto es gris (poca diferencia rojo-azul): cuenta como fondo
    sombra = ((rec[:, :, 0] - rec[:, :, 2]) < 0.12) & (rec.mean(axis=2) > 0.52)
    fuera = util.rellenar_desde_borde((dist < 0.085) | sombra)
    return util.mayor_componente(~fuera)


def ejecutar():
    os.makedirs(util.REF, exist_ok=True)
    img = util.cargar(util.CONCEPTO)[:, :, :3]
    H, W = img.shape[:2]
    fx, fy = W / BASE[0], H / BASE[1]
    for nombre, (x0, y0, x1, y1) in VISTAS.items():
        rec = img[int(y0 * fy):int(y1 * fy), int(x0 * fx):int(x1 * fx)]
        util.guardar(os.path.join(util.REF, nombre + ".png"), rec)
        if nombre != "muestras":
            m = mascara(rec)
            util.guardar(os.path.join(util.REF, nombre + "_mask.png"),
                         np.dstack([m, m, m]).astype(np.float32))
            k = 1600 / rec.shape[1]
            util.guardar(os.path.join(util.REF, nombre + "_grande.png"),
                         util.escalar(rec, 1600, int(rec.shape[0] * k)))
    print("LAMINA", W, H)


if __name__ == "__main__":
    ejecutar()
