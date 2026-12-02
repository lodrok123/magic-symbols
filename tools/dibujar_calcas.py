# -*- coding: utf-8 -*-
"""Dibuja las TALLAS de las calcas de ruinas (3/12/2026, Pablo: el trisquel «está bien y es reconocible, puedes seguir con más símbolos»).

Símbolos celtas y de petroglifo gallego, grabados sin modelar. Por cada uno saca dos PNG en arte/calcas/fuente/:
  <nombre>_D.png  color del surco (piedra oscurecida) con el trazo en el alfa
  <nombre>_N.png  normales del surco (Y hacia arriba, convenio de Godot), para que la luz lo marque como grabado
Después hay que pasar herramientas/generar_calcas_propias.gd, que monta las piezas calca_<nombre>_muro / _suelo.

Para añadir un símbolo: una función que devuelva la máscara del trazo (uint8, LADO x LADO) y su nombre en SIMBOLOS (y en DIBUJOS del generador).

Uso:  python -P tools/dibujar_calcas.py
"""
import math
import os

import cv2
import numpy as np

LADO = 512
C = LADO // 2
GROSOR = 15            # ancho del surco en píxeles
RELIEVE = 5.0          # fuerza de las normales
AQUI = os.path.dirname(os.path.abspath(__file__))
SALIDA = os.path.join(AQUI, "..", "arte", "calcas", "fuente")


def _lienzo() -> np.ndarray:
    return np.zeros((LADO, LADO), np.uint8)


def _circulo(m: np.ndarray, r: float, grosor: int = GROSOR, cx: float = C, cy: float = C) -> None:
    cv2.circle(m, (int(round(cx)), int(round(cy))), int(round(r)), 255, grosor, cv2.LINE_AA)


def _linea(m: np.ndarray, pts: list, grosor: int = GROSOR) -> None:
    cv2.polylines(m, [np.array(pts, np.float32).round().astype(np.int32)], False, 255, grosor, cv2.LINE_AA)


def _espiral(m: np.ndarray, cx: float, cy: float, r0: float, ang0: float, vueltas: float, potencia: float = 0.85) -> None:
    """Espiral que empieza a r0 del centro (cx, cy), en el ángulo ang0, y se enrosca hacia dentro."""
    pts = []
    n = int(140 * vueltas)
    for k in range(n + 1):
        t = k / n
        ang = ang0 + t * vueltas * 2.0 * math.pi
        r = r0 * (1.0 - t) ** potencia
        pts.append([cx + r * math.cos(ang), cy - r * math.sin(ang)])
    _linea(m, pts)


def trisquel() -> np.ndarray:
    m = _lienzo()
    r0 = LADO * 0.205                      # del centro del dibujo al centro de cada espiral
    for i in range(3):
        a = math.radians(90 + 120 * i)
        _espiral(m, C + r0 * math.cos(a), C - r0 * math.sin(a), r0, a + math.pi, 1.6)
    _circulo(m, LADO * 0.455, GROSOR - 4)   # aro del medallón
    return m


def hexapetala() -> np.ndarray:
    """Roseta de seis pétalos (la «flor galana» de los hórreos y dinteles): seis arcos de compás dentro de un círculo."""
    r = LADO * 0.40
    arcos = _lienzo()
    for i in range(6):
        a = math.radians(60 * i)
        _circulo(arcos, r, GROSOR - 3, C + r * math.cos(a), C - r * math.sin(a))
    dentro = _lienzo()
    cv2.circle(dentro, (C, C), int(r), 255, -1, cv2.LINE_AA)
    m = cv2.bitwise_and(arcos, dentro)
    _circulo(m, r)
    _circulo(m, LADO * 0.465, GROSOR - 8)
    return m


def espiral() -> np.ndarray:
    m = _lienzo()
    _espiral(m, C, C, LADO * 0.43, math.radians(200), 3.2, 1.0)
    return m


def petroglifo() -> np.ndarray:
    """Combinación circular de los petroglifos gallegos: cazoleta, anillos concéntricos y un surco que sale del centro."""
    m = _lienzo()
    for f in (0.12, 0.22, 0.32, 0.42):
        _circulo(m, LADO * f, GROSOR - 3)
    cv2.circle(m, (C, C), int(LADO * 0.04), 255, -1, cv2.LINE_AA)
    a = math.radians(-70)
    _linea(m, [[C, C], [C + LADO * 0.47 * math.cos(a), C - LADO * 0.47 * math.sin(a)]], GROSOR - 3)
    return m


def triquetra() -> np.ndarray:
    """Tres hojas entrelazadas: los tres arcos de compás (cada círculo pasa por el centro de los otros dos) y un aro que las cruza."""
    r = LADO * 0.36
    d = r * 0.85                           # del centro del dibujo al centro de cada círculo: algo menos que el radio, y las hojas se cruzan en el centro
    centros = [(C + d * math.cos(math.radians(270 + 120 * i)), C - d * math.sin(math.radians(270 + 120 * i)) + LADO * 0.04) for i in range(3)]   # una hoja hacia arriba
    m = _lienzo()
    for i in range(3):
        arco = _lienzo()
        _circulo(arco, r, GROSOR - 2, centros[i][0], centros[i][1])
        otros = _lienzo()
        for j in range(3):
            if j != i:
                cv2.circle(otros, (int(round(centros[j][0])), int(round(centros[j][1]))), int(r + GROSOR * 0.5), 255, -1, cv2.LINE_AA)
        m = cv2.bitwise_or(m, cv2.bitwise_and(arco, otros))
    _circulo(m, LADO * 0.23, GROSOR - 6, C, C + LADO * 0.04)
    return m


def rueda() -> np.ndarray:
    """Rueda solar: aro, cubo y cuatro radios, con una cazoleta en cada cuarto."""
    m = _lienzo()
    _circulo(m, LADO * 0.43)
    _circulo(m, LADO * 0.11, GROSOR - 3)
    for i in range(4):
        a = math.radians(90 * i)
        _linea(m, [[C + LADO * 0.11 * math.cos(a), C - LADO * 0.11 * math.sin(a)], [C + LADO * 0.43 * math.cos(a), C - LADO * 0.43 * math.sin(a)]], GROSOR - 2)
        b = a + math.radians(45)
        cv2.circle(m, (int(C + LADO * 0.27 * math.cos(b)), int(C - LADO * 0.27 * math.sin(b))), int(LADO * 0.035), 255, -1, cv2.LINE_AA)
    return m


SIMBOLOS = {"trisquel": trisquel, "hexapetala": hexapetala, "espiral": espiral, "petroglifo": petroglifo, "triquetra": triquetra, "rueda": rueda}


def guardar(nombre: str, mascara: np.ndarray, semilla: int) -> None:
    m = mascara.astype(np.float32) / 255.0
    surco = cv2.GaussianBlur(m, (0, 0), 3.0)                     # perfil redondeado del surco
    # desgaste: el trazo no es perfecto, se come a trozos
    rng = np.random.default_rng(semilla)
    ruido = cv2.GaussianBlur(rng.random((LADO, LADO)).astype(np.float32), (0, 0), 9.0)
    ruido = (ruido - ruido.min()) / (ruido.max() - ruido.min())
    desgaste = np.clip(0.55 + ruido * 0.9, 0.0, 1.0)
    alfa = np.clip(surco * 1.5, 0.0, 1.0) * desgaste
    d = np.zeros((LADO, LADO, 4), np.uint8)
    d[..., 0:3] = (52, 58, 62)                                   # BGR: piedra en sombra, algo cálida
    d[..., 3] = (alfa * 215).astype(np.uint8)
    cv2.imwrite(os.path.join(SALIDA, nombre + "_D.png"), d)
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
    cv2.imwrite(os.path.join(SALIDA, nombre + "_N.png"), n)


def main() -> None:
    os.makedirs(SALIDA, exist_ok=True)
    hoja = []
    for i, (nombre, dibuja) in enumerate(SIMBOLOS.items()):
        m = dibuja()
        guardar(nombre, m, 7 if nombre == "trisquel" else 11 + i)
        hoja.append(255 - m)
        print("OK", nombre)
    cv2.imwrite(os.path.join(SALIDA, "_hoja.png"), np.hstack(hoja))


if __name__ == "__main__":
    main()
