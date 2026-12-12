"""Empedrado de granito para Monte Sumicio (fase 1 del pueblo, 12/12/2026).

`arte/suelo_meshy/empedrado_sumicio.png` son cantos irregulares con musgo, pero de color pardo-anaranjado: en el juego, con la cámara
alta, se lee como tierra cuarteada. Este script saca:
  · `empedrado_sumicio_granito.png`: los cantos pasan a gris granito algo cálido (la piedra de las pallozas y de la referencia de
    Pablo) y las juntas se oscurecen;
  · `empedrado_sumicio_granito_normal.png`: su mapa de normales (cantos abombados, juntas hundidas), sacado de la luminancia. Sin él
    el shader del suelo no deja cambiar el tamaño del canto (`tam_piedra` solo cuenta con `usa_normal_piedra`).

    python herramientas/granito_empedrado_sumicio.py
"""
import os
import numpy as np
from PIL import Image, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEN = os.path.join(RAIZ, 'arte', 'suelo_meshy', 'empedrado_sumicio.png')
DESTINO = os.path.join(RAIZ, 'arte', 'suelo_meshy', 'empedrado_sumicio_granito.png')
NORMAL = os.path.join(RAIZ, 'arte', 'suelo_meshy', 'empedrado_sumicio_granito_normal.png')

GRIS = np.array([0.47, 0.455, 0.42])   # granito templado (sRGB) al que van los cantos
SAT_PIEDRA = 0.22                       # cuánto color pardo conservan los cantos (0 = gris puro)
VERDE_MUSGO = np.array([0.42, 0.50, 0.30])
JUNTA = 0.55                            # cuánto se oscurecen las juntas (0 = nada)
RELIEVE = 3.0                           # fuerza del mapa de normales


def main() -> None:
    img = np.asarray(Image.open(ORIGEN).convert('RGB')).astype(np.float32) / 255.0
    lum = img @ np.array([0.299, 0.587, 0.114])
    r, g, b = img[..., 0], img[..., 1], img[..., 2]
    # musgo: el verde domina al rojo
    musgo = np.clip((g - r) * 12.0 + 0.45, 0.0, 1.0) * np.clip((g - b) * 6.0, 0.0, 1.0)
    # altura: luminancia suavizada (el canto es claro, la junta oscura)
    alto = np.asarray(Image.fromarray((lum * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).astype(np.float32) / 255.0
    junta = np.clip((0.40 - alto) * 4.0, 0.0, 1.0)
    # piedra: gris con la luminancia del original, un poco del color original y algo más de contraste
    l2 = np.clip((lum - 0.42) * 1.6 + 0.47, 0.0, 1.0)
    gris = l2[..., None] * (GRIS / 0.56)    # 0,56 = el gris de la primera prueba, que salía casi blanco en el juego
    piedra = gris * (1.0 - SAT_PIEDRA) + img * SAT_PIEDRA * (gris.mean(axis=-1, keepdims=True) / np.maximum(lum[..., None], 1e-3))
    musgo_col = lum[..., None] * (VERDE_MUSGO / VERDE_MUSGO.mean()) * 0.95
    sal = piedra * (1.0 - musgo[..., None]) + musgo_col * musgo[..., None]
    sal *= (1.0 - JUNTA * junta)[..., None]
    Image.fromarray((np.clip(sal, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)).save(DESTINO)
    # normales con diferencias centrales que dan la vuelta al borde (la textura se repite sin costura)
    dx = (np.roll(alto, -1, axis=1) - np.roll(alto, 1, axis=1)) * RELIEVE
    dy = (np.roll(alto, -1, axis=0) - np.roll(alto, 1, axis=0)) * RELIEVE
    n = np.stack([-dx, dy, np.ones_like(dx)], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255.0 + 0.5).astype(np.uint8)).save(NORMAL)
    print(DESTINO)
    print(NORMAL)


if __name__ == '__main__':
    main()
