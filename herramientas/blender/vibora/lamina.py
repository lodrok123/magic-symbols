# -*- coding: utf-8 -*-
"""La lámina completa rehecha con el modelo, a tamaño x3 y con la misma disposición.

  blender --background output/vibora_modelo/vibora_rig.blend --python herramientas/blender/vibora/lamina.py
Salidas: output/vibora_modelo/lamina_modelo.png y cmp_lamina.png (concepto | modelo).
"""
import os
import sys
import bpy
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import util
import forma
import luces
import poses
import comparar
import recortes

X = 3


def _pegar(hoja, rgb, caja):
    x0, y0, x1, y1 = (int(a * X) for a in caja)
    hoja[y0:y1, x0:x1] = util.escalar(rgb, x1 - x0, y1 - y0)


def _mancha(hoja, dentro):
    """Cubre los píxeles donde dentro(x, y) (coordenadas de la lámina 855 x 582) con suavizado."""
    H, W = hoja.shape[:2]

    def aplicar(zona, color):
        x0, y0, x1, y1 = zona
        xs = np.arange(int(x0 * X), int(x1 * X))
        ys = np.arange(int(y0 * X), int(y1 * X))
        cob = np.zeros((len(ys), len(xs)), np.float32)
        for dx in (0.17, 0.5, 0.83):
            for dy in (0.17, 0.5, 0.83):
                gx, gy = np.meshgrid((xs + dx) / X, (ys + dy) / X)
                cob += dentro(gx, gy)
        cob = (cob / 9)[:, :, None]
        hoja[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1] = hoja[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1] * (1 - cob) \
            + np.array(color, np.float32) * cob
    return aplicar


def _persona(hoja):
    """Silueta humana de escala, dibujada con formas simples (gorra, tronco, brazos y piernas)."""
    def capsula(x, y, ax, ay, bx, by, r0, r1):
        vx, vy = bx - ax, by - ay
        t = np.clip(((x - ax) * vx + (y - ay) * vy) / (vx * vx + vy * vy), 0, 1)
        return np.hypot(x - ax - t * vx, y - ay - t * vy) < r0 + (r1 - r0) * t

    def dentro(x, y):
        d = np.hypot(x - 22.5, y - 476.5) < 7.2                                   # cabeza
        d |= capsula(x, y, 19, 471.5, 30, 472.5, 2.4, 1.4)                        # visera
        d |= capsula(x, y, 22.5, 481, 22.5, 488, 3.2, 3.2)                        # cuello
        d |= capsula(x, y, 22.5, 492, 22.5, 514, 9.6, 6.8)                        # tronco
        for s in (-1, 1):
            d |= capsula(x, y, 22.5 + s * 8.5, 490, 22.5 + s * 13.5, 510, 4.0, 2.7)
            d |= capsula(x, y, 22.5 + s * 13.5, 510, 22.5 + s * 14.5, 524, 2.7, 2.0)
            d |= capsula(x, y, 22.5 + s * 4.0, 516, 22.5 + s * 6.5, 541, 4.8, 3.2)
            d |= capsula(x, y, 22.5 + s * 6.5, 541, 22.5 + s * 7.5, 562, 3.2, 2.4)
            d |= capsula(x, y, 22.5 + s * 7.5, 563, 22.5 + s * 11, 564, 2.6, 2.0)
        return d

    _mancha(hoja, dentro)((2, 462, 44, 569), (0.45, 0.39, 0.35))


def _muestras(hoja):
    for i, color in enumerate(forma.muestras()):
        cx = 600.5 + 54.7 * i

        def dentro(x, y, cx=cx):
            dx = np.maximum(np.abs(x - cx) - 18.5, 0)
            dy = np.maximum(np.abs(y - 526.0) - 19.5, 0)
            return np.hypot(dx, dy) < 6.5

        _mancha(hoja, dentro)((cx - 27, 498, cx + 27, 554), color)


def ejecutar():
    W, H = 855 * X, 582 * X
    hoja = np.zeros((H, W, 3), np.float32) + luces.FONDO
    poses.aplicar(poses.reposo())
    for nombre in ("lateral", "cenital"):
        _, rgb, _ = comparar.render_orto(nombre)
        _pegar(hoja, rgb, recortes.VISTAS[nombre])
    # la tendida pequeña junto a la persona
    k = forma.K
    ancho_px, alto_px = 200, 52                          # caja en la lámina
    largo_u = forma.LARGO * ancho_px / 192.0
    centro = (0, 0.0, alto_px / 2 * largo_u / ancho_px - 0.045)
    rgb, _ = luces.orto(centro, (0, 1, 0), (0, 0, 1), largo_u, ancho_px * X * 2, alto_px * X * 2)
    _pegar(hoja, rgb, (56, 508, 56 + ancho_px, 508 + alto_px))
    _persona(hoja)
    for nombre in ("principal", "cabeza", "enroscada", "excavando"):
        rgb, _ = poses.vista(nombre, int((recortes.VISTAS[nombre][2] - recortes.VISTAS[nombre][0]) * X))
        _pegar(hoja, rgb, recortes.VISTAS[nombre])
    _muestras(hoja)
    util.guardar(os.path.join(util.SALIDA, "lamina_modelo.png"), hoja)
    concepto = util.escalar(util.cargar(util.CONCEPTO)[:, :, :3], W, H)
    sep = np.zeros((10, W, 3), np.float32) + 0.35
    util.guardar(os.path.join(util.SALIDA, "cmp_lamina.png"), np.vstack([concepto, sep, hoja]))
    print("LAMINA_MODELO", W, H)


if __name__ == "__main__":
    ejecutar()
