# -*- coding: utf-8 -*-
"""Genera dos láminas del libro nuevo a partir de `art/ui/grimorio_rojo.png` (30/11/2026, Pablo: «el libro rojo en los niveles demo debería ser el verde»).

  1. `art/ui/grimorio_verde.png`: la MISMA lámina (1513 x 926, mismas coordenadas) con el cuero rojo y los rubíes girados a un verde bosque. Solo cambia el tono de los
     píxeles rojos (tono ~330-14 grados con algo de saturación, con degradado suave en el borde de la máscara): el pergamino, el bronce/dorado y la transparencia quedan
     intactos.
  2. `art/ui/hoja_nota.png`: la HOJA de las notas del personaje (la «chuleta»). Un trozo del pergamino de la propia lámina (su degradado y sus manchas) con el borde
     de página: contorno irregular y gastado, banda dorada oscurecida hacia fuera y un filo oscuro. Está pensada para pintarse como 9-patch (margen `MARGEN_HOJA` px; ver
     `LibroRojo._hoja`): las esquinas y los lados conservan el borde y el centro se estira.

Uso (con Python, cv2 y numpy):  python herramientas/generar_libro_verde.py
"""
import os
import sys

import cv2
import numpy as np

RAIZ = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
ROJO = os.path.join(RAIZ, "art", "ui", "grimorio_rojo.png")
VERDE = os.path.join(RAIZ, "art", "ui", "grimorio_verde.png")
HOJA = os.path.join(RAIZ, "art", "ui", "hoja_nota.png")

# Verde bosque: tono (grados) al que se llevan los rojos, y retoque de saturación y valor para que no quede chillón.
TONO_VERDE = 142.0
SAT_K = 0.78
VAL_K = 0.80

HOJA_ANCHO = 256
HOJA_ALTO = 384
MARGEN_HOJA = 30
SEMILLA = 7


def smooth_step(x, a, b):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def generar_verde(bgra):
    bgr = bgra[:, :, :3]
    alfa = bgra[:, :, 3]
    hsv = cv2.cvtColor(bgr, cv2.COLOR_BGR2HSV_FULL).astype(np.float32)
    h = hsv[:, :, 0] * 360.0 / 256.0
    s = hsv[:, :, 1] / 255.0
    v = hsv[:, :, 2] / 255.0
    # Distancia de tono al rojo puro (0 grados), en [0, 180].
    d = np.minimum(h, 360.0 - h)
    # Máscara de «rojo»: tono hasta ~14 grados (suave hasta 22, donde empieza el bronce) y algo de saturación (suave entre 0,18 y 0,40).
    m_tono = 1.0 - smooth_step(d, 13.0, 22.0)
    m_sat = smooth_step(s, 0.18, 0.40)
    mascara = m_tono * m_sat
    mascara[h > 180.0] = np.where(d[h > 180.0] < 40.0, mascara[h > 180.0], 0.0)
    # Nuevo tono: se conserva un poco de la variación original (los rubíes oscuros y los claros) sumando el desvío respecto al rojo.
    desvio = np.where(h > 180.0, h - 360.0, h)             # -30..+30 alrededor de 0
    h2 = TONO_VERDE + desvio * 0.6
    s2 = s * SAT_K
    v2 = v * VAL_K
    h_f = h * (1.0 - mascara) + h2 * mascara
    s_f = s * (1.0 - mascara) + s2 * mascara
    v_f = v * (1.0 - mascara) + v2 * mascara
    hsv2 = np.dstack([h_f * 256.0 / 360.0, np.clip(s_f, 0, 1) * 255.0, np.clip(v_f, 0, 1) * 255.0]).astype(np.float32)
    hsv2[:, :, 0] = np.mod(hsv2[:, :, 0], 256.0)
    bgr2 = cv2.cvtColor(np.clip(hsv2, 0, 255).astype(np.uint8), cv2.COLOR_HSV2BGR_FULL)
    salida = np.dstack([bgr2, alfa])
    return salida, mascara


def ruido_suave(forma, escala, rng):
    """Ruido de valor suavizado, en [-1, 1], con `escala` px por celda."""
    alto, ancho = forma
    gh, gw = max(2, alto // escala + 2), max(2, ancho // escala + 2)
    base = rng.random((gh, gw)).astype(np.float32) * 2.0 - 1.0
    return cv2.resize(base, (ancho, alto), interpolation=cv2.INTER_CUBIC)


def generar_hoja(bgra):
    rng = np.random.default_rng(SEMILLA)
    ancho, alto = HOJA_ANCHO, HOJA_ALTO
    # 1) El pergamino: un trozo de la página izquierda de la lámina (zona sin bordes), con sus manchas.
    x0, y0 = 190, 190
    trozo = bgra[y0:y0 + alto, x0:x0 + ancho, :3].astype(np.float32) / 255.0
    # 2) Distancia al borde irregular: rectángulo con esquinas redondeadas y el contorno desplazado por ruido.
    yy, xx = np.mgrid[0:alto, 0:ancho].astype(np.float32)
    inset = 3.0
    radio = 16.0
    # distancia con signo a un rectángulo redondeado (negativa dentro)
    cx, cy = ancho * 0.5, alto * 0.5
    qx = np.abs(xx - cx) - (ancho * 0.5 - inset - radio)
    qy = np.abs(yy - cy) - (alto * 0.5 - inset - radio)
    dist = np.sqrt(np.maximum(qx, 0.0) ** 2 + np.maximum(qy, 0.0) ** 2) + np.minimum(np.maximum(qx, qy), 0.0) - radio
    ondas = ruido_suave((alto, ancho), 22, rng) * 2.2 + ruido_suave((alto, ancho), 7, rng) * 0.9
    dist = dist + ondas
    # Alfa: 1 dentro, antialias de 1,2 px en el borde.
    alfa = np.clip(0.5 - dist / 1.2, 0.0, 1.0)
    # 3) Desgaste y color del borde: banda interior (hasta ~MARGEN px) más amarilla/oscura, más fuerte cerca del filo.
    prof = np.clip(-dist, 0.0, None)                       # píxeles hacia dentro desde el filo
    k_banda = np.exp(-prof / 9.0)                          # 1 en el filo, ~0 a 25 px
    k_ancha = np.exp(-prof / 22.0)
    mancha = ruido_suave((alto, ancho), 14, rng) * 0.5 + 0.5
    dorado = np.array([0.30, 0.62, 0.86], np.float32)      # BGR del dorado de los cantos de página de la lámina (~ 219,158,77)
    oscuro = np.array([0.10, 0.20, 0.38], np.float32)      # BGR marrón del filo
    col = trozo.copy()
    # velo amarillento general suave hacia los lados
    col = col * (1.0 - 0.28 * k_ancha[..., None]) + dorado * (0.28 * k_ancha[..., None])
    # banda dorada
    col = col * (1.0 - 0.60 * k_banda[..., None] * (0.6 + 0.4 * mancha[..., None])) + dorado * (0.60 * k_banda[..., None] * (0.6 + 0.4 * mancha[..., None]))
    # filo oscuro de 1,5 px
    k_filo = np.exp(-prof / 1.6) * (0.55 + 0.35 * mancha)
    col = col * (1.0 - k_filo[..., None]) + oscuro * k_filo[..., None]
    # línea clara interior (como el segundo contorno de la página), a ~7 px
    linea = np.exp(-((prof - 7.5) ** 2) / 1.2) * 0.22
    col = col + (1.0 - col) * linea[..., None] * 0.6
    col = np.clip(col, 0.0, 1.0)
    salida = np.dstack([(col * 255.0).astype(np.uint8), (alfa * 255.0).astype(np.uint8)])
    return salida


def main():
    if not os.path.exists(ROJO):
        print("No encuentro", ROJO)
        return 1
    bgra = cv2.imread(ROJO, cv2.IMREAD_UNCHANGED)
    if bgra is None or bgra.shape[2] != 4:
        print("La lámina roja debe ser RGBA")
        return 1
    verde, mascara = generar_verde(bgra)
    cv2.imwrite(VERDE, verde)
    print("escrito", VERDE, verde.shape, "px recoloreados:", int((mascara > 0.5).sum()))
    hoja = generar_hoja(bgra)
    cv2.imwrite(HOJA, hoja)
    print("escrito", HOJA, hoja.shape)
    return 0


if __name__ == "__main__":
    sys.exit(main())
