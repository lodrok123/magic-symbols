# -*- coding: utf-8 -*-
"""Dibuja el TRISQUEL de las calcas de ruinas (3/12/2026, prueba pedida por Pablo: tallas celtas sin modelar).

Saca dos PNG en arte/calcas/fuente/:
  trisquel_D.png  color del surco (piedra oscurecida) con el trazo en el alfa
  trisquel_N.png  normales del surco (Y hacia arriba, convenio de Godot), para que la luz lo marque como grabado
Después hay que pasar herramientas/generar_calcas_propias.gd, que monta las piezas calca_trisquel_muro / _suelo.

Uso:  python -P tools/dibujar_trisquel.py
"""
import math
import os

import cv2
import numpy as np

LADO = 512
VUELTAS = 1.6          # vueltas de cada brazo
GROSOR = 15            # ancho del surco en píxeles
RELIEVE = 5.0          # fuerza de las normales
AQUI = os.path.dirname(os.path.abspath(__file__))
SALIDA = os.path.join(AQUI, "..", "arte", "calcas", "fuente")


def trazo() -> np.ndarray:
    m = np.zeros((LADO, LADO), np.uint8)
    c = LADO / 2.0
    r0 = LADO * 0.205                      # del centro del dibujo al centro de cada espiral
    for i in range(3):
        a = math.radians(90 + 120 * i)
        cx, cy = c + r0 * math.cos(a), c - r0 * math.sin(a)
        pts = []
        n = 220
        for k in range(n + 1):
            t = k / n
            ang = a + math.pi + t * VUELTAS * 2.0 * math.pi     # empieza en el centro del dibujo y se enrosca
            r = r0 * (1.0 - t) ** 0.85
            pts.append([cx + r * math.cos(ang), cy - r * math.sin(ang)])
        cv2.polylines(m, [np.array(pts, np.float32).round().astype(np.int32)], False, 255, GROSOR, cv2.LINE_AA)
    cv2.circle(m, (int(c), int(c)), int(LADO * 0.455), 255, GROSOR - 4, cv2.LINE_AA)   # aro del medallón
    return m


def main() -> None:
    os.makedirs(SALIDA, exist_ok=True)
    m = trazo().astype(np.float32) / 255.0
    surco = cv2.GaussianBlur(m, (0, 0), 3.0)                     # perfil redondeado del surco
    # desgaste: el trazo no es perfecto, se come a trozos
    rng = np.random.default_rng(7)
    ruido = cv2.GaussianBlur(rng.random((LADO, LADO)).astype(np.float32), (0, 0), 9.0)
    ruido = (ruido - ruido.min()) / (ruido.max() - ruido.min())
    desgaste = np.clip(0.55 + ruido * 0.9, 0.0, 1.0)
    alfa = np.clip(surco * 1.5, 0.0, 1.0) * desgaste
    d = np.zeros((LADO, LADO, 4), np.uint8)
    d[..., 0:3] = (52, 58, 62)                                   # BGR: piedra en sombra, algo cálida
    d[..., 3] = (alfa * 215).astype(np.uint8)
    cv2.imwrite(os.path.join(SALIDA, "trisquel_D.png"), d)
    # normales: el surco es un valle (altura = -surco)
    h = -surco * desgaste
    gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=3)
    gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=3)
    nx, ny, nz = -gx * RELIEVE, gy * RELIEVE, np.ones_like(h)   # la Y de la imagen va hacia abajo: se invierte
    lon = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.zeros((LADO, LADO, 3), np.uint8)
    n[..., 2] = ((nx / lon) * 0.5 + 0.5) * 255                   # R
    n[..., 1] = ((ny / lon) * 0.5 + 0.5) * 255                   # G
    n[..., 0] = ((nz / lon) * 0.5 + 0.5) * 255                   # B
    cv2.imwrite(os.path.join(SALIDA, "trisquel_N.png"), n)
    print("OK", os.path.normpath(SALIDA))


if __name__ == "__main__":
    main()
