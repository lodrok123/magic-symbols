# -*- coding: utf-8 -*-
"""Dibuja la TELA del estandarte de Gondemunde (3/12/2026, Pablo: «Sí, el estandarte»): paño viejo con el trisquel, cola de golondrina y bordes raídos.

Saca arte/estandartes/fuente/estandarte_trisquel_D.png (color + alfa). Después hay que pasar herramientas/generar_estandartes.gd.
El trisquel es el mismo dibujo de las calcas (tools/dibujar_calcas.py). Para otro color de paño, cambiar PANO y HILO.

Uso:  python -P tools/dibujar_estandarte.py
"""
import os
import sys

import cv2
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import dibujar_calcas as calcas  # noqa: E402

ANCHO, ALTO = 256, 512
PANO = (52, 74, 46)        # BGR: verde musgo oscuro, apagado
HILO = (150, 196, 208)     # BGR: hueso (el bordado y los ribetes)
SALIDA = os.path.join(AQUI, "..", "arte", "estandartes", "fuente")


def main() -> None:
    os.makedirs(SALIDA, exist_ok=True)
    rng = np.random.default_rng(23)
    # tejido: hilos verticales y horizontales, y manchas grandes de desgaste
    hilos = rng.random((1, ANCHO)).astype(np.float32).repeat(ALTO, 0) * 0.5 + rng.random((ALTO, 1)).astype(np.float32).repeat(ANCHO, 1) * 0.5
    mancha = cv2.GaussianBlur(rng.random((ALTO, ANCHO)).astype(np.float32), (0, 0), 28.0)
    mancha = (mancha - mancha.min()) / (mancha.max() - mancha.min())
    y = np.linspace(0.0, 1.0, ALTO, dtype=np.float32)[:, None]
    luz = 0.78 + hilos * 0.16 + mancha * 0.22 - y * 0.22          # abajo, más sucio
    color = np.zeros((ALTO, ANCHO, 3), np.float32)
    color[:] = PANO
    # bordado: el trisquel arriba del centro y dos ribetes a los lados
    bordado = np.zeros((ALTO, ANCHO), np.float32)
    t = cv2.resize(calcas.trisquel(), (196, 196), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
    bordado[92:288, 30:226] = t
    bordado[:, 10:16] = 1.0
    bordado[:, ANCHO - 16:ANCHO - 10] = 1.0
    bordado[14:20, 10:ANCHO - 10] = 1.0
    bordado *= np.clip(0.55 + mancha * 0.7, 0.0, 1.0)             # el hilo también está comido
    color = color * (1.0 - bordado[..., None]) + np.array(HILO, np.float32) * bordado[..., None]
    color *= luz[..., None]
    # forma: cola de golondrina y borde de abajo raído
    alfa = np.ones((ALTO, ANCHO), np.float32)
    x = np.abs(np.linspace(-1.0, 1.0, ANCHO, dtype=np.float32))[None, :]
    corte = 1.0 - 0.17 * (1.0 - x)                                 # la V: en el centro la tela acaba antes
    raido = cv2.GaussianBlur(rng.random((1, ANCHO)).astype(np.float32), (0, 0), 2.0, sigmaY=0.01)
    raido = (raido - raido.min()) / (raido.max() - raido.min()) * 0.035
    alfa[y.repeat(ANCHO, 1) > corte - raido] = 0.0
    # un par de rotos
    for cx, cy, r in ((70, 400, 9), (188, 330, 6), (40, 250, 4)):
        roto = np.zeros((ALTO, ANCHO), np.uint8)
        cv2.ellipse(roto, (cx, cy), (r, int(r * 1.8)), 15, 0, 360, 255, -1)
        alfa[roto > 0] = 0.0
    img = np.zeros((ALTO, ANCHO, 4), np.uint8)
    img[..., 0:3] = np.clip(color, 0, 255)
    img[..., 3] = (alfa * 255).astype(np.uint8)
    cv2.imwrite(os.path.join(SALIDA, "estandarte_trisquel_D.png"), img)
    print("OK", os.path.normpath(SALIDA))


if __name__ == "__main__":
    main()
