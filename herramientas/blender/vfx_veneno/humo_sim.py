# HOJAS DE HUMO DE VENENO (27/12/2026): HUMO SIMULADO por ADVECCIÓN propia en numpy (anillos/remolinos de vórtice + rotacional de ruido) y pintado por un trazador propio. 16 fotogramas de 384 px (4x4).
#   "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" --background --factory-startup --python herramientas/blender/vfx_veneno/humo_sim.py --
#       <carpeta png> <carpeta de vistas previas> [a,b,c,rastrera]
# La salida son MÁSCARAS, no color: R = luz recibida, G = grosor, B = pliegue (sombra honda), A = cobertura. El color lo pone `veneno_humo_hoja.gdshader` con la paleta.
# Cámara ortográfica a 30° sobre el suelo (la del juego); luz clave arriba a la izquierda. El encuadre es el de `veneno_piezas.gd` (ORTO_HOJA y SUBE_HOJA).
# Cómo se simula: unas bocanadas iniciales con el canto y el interior rotos por ruido (son la TINTA), y un campo de velocidad que las enrosca. No se mueve la densidad, sino las
# coordenadas de partida de cada vóxel (advección semilagrangiana del mapa): así los pliegues quedan finos y no se emborronan.
# (Mantaflow hornea en segundo plano, pero con estas ráfagas daba setas y masas lisas sin volutas: por eso la advección propia.)
import math
import os
import struct
import sys
import zlib

import numpy as np

LADO = 384
ORTO = 2.35                      # u que abarca cada fotograma (= ORTO_HOJA)
MIRA_Z = 0.60                    # altura a la que mira la cámara (SUBE_HOJA = MIRA_Z·cos 30° = 0,52)
ELEV = math.radians(30.0)
FONDO = 144                      # pasos a lo largo de la vista
PROF = 1.7                       # u que abarcan esos pasos

DOMINIO = ((-1.30, 1.30), (-0.62, 0.62), (-0.06, 1.90))      # x, y (negativo = hacia la cámara), z
VOXEL = 0.0135
PASOS = 32
INSTANTES = [5, 6, 7, 8, 9, 11, 12, 14, 16, 18, 20, 23, 25, 27, 30, 32]

# 'tinta': (x, y, z, rx, ry, rz) de cada bocanada inicial. 'remolinos': (x, z, radio, giro total en rad, avance x, avance z, y); giro positivo = antihorario visto desde la cámara.
VARIANTES = {
    # bocanada ancha que se abre en dos volutas
    'a': {'tinta': [(0.0, 0.05, 0.36, 0.48, 0.36, 0.40), (-0.50, 0.0, 0.52, 0.38, 0.30, 0.40), (0.50, -0.02, 0.60, 0.40, 0.30, 0.44), (-0.08, 0.12, 0.80, 0.27, 0.24, 0.28),
                    (-0.78, -0.05, 0.22, 0.27, 0.24, 0.22), (0.80, 0.0, 0.24, 0.27, 0.24, 0.23)],
          'remolinos': [(-0.48, 0.74, 0.34, 3.6, -0.13, 0.12, 0.0), (0.50, 0.84, 0.36, -3.8, 0.13, 0.14, 0.0), (-0.04, 1.02, 0.22, -2.8, 0.0, 0.14, 0.1),
                        (-0.82, 0.32, 0.23, 2.8, -0.08, 0.0, -0.1), (0.84, 0.36, 0.24, -2.6, 0.08, 0.02, -0.1), (0.02, 0.38, 0.22, 2.2, 0.0, 0.05, -0.2)], 'semilla': 3},
    # baja y ancha
    'b': {'tinta': [(0.0, 0.05, 0.22, 0.55, 0.34, 0.24), (-0.62, 0.0, 0.28, 0.34, 0.28, 0.27), (0.66, 0.0, 0.26, 0.36, 0.28, 0.25), (-0.20, -0.08, 0.46, 0.28, 0.24, 0.24),
                    (0.30, 0.05, 0.42, 0.26, 0.22, 0.22), (-0.92, 0.0, 0.14, 0.18, 0.20, 0.13)],
          'remolinos': [(-0.68, 0.42, 0.28, 4.4, -0.14, 0.02, 0.0), (0.70, 0.40, 0.30, -4.4, 0.14, 0.04, 0.0), (-0.20, 0.62, 0.23, 4.0, -0.04, 0.08, -0.1),
                        (0.30, 0.56, 0.22, -3.8, 0.04, 0.06, 0.05), (0.05, 0.26, 0.18, -2.8, 0.0, 0.0, -0.2)], 'semilla': 11},
    # alta, enroscada arriba como la de la derecha de la lámina
    'c': {'tinta': [(0.02, 0.05, 0.28, 0.46, 0.32, 0.30), (-0.06, 0.0, 0.68, 0.32, 0.26, 0.34), (0.10, 0.0, 1.02, 0.30, 0.24, 0.26), (-0.52, -0.02, 0.28, 0.30, 0.24, 0.26),
                    (0.52, 0.02, 0.34, 0.28, 0.24, 0.28)],
          'remolinos': [(0.22, 1.06, 0.38, -5.6, 0.05, 0.12, 0.0), (-0.32, 0.72, 0.27, 4.2, -0.08, 0.06, 0.0), (0.46, 0.52, 0.24, -3.6, 0.08, 0.02, -0.1),
                        (-0.56, 0.38, 0.23, 3.4, -0.08, 0.0, -0.05), (0.0, 0.42, 0.20, 2.4, 0.0, 0.04, -0.2)], 'semilla': 23},
    # se extiende pegada al suelo con el frente rizado (avanza hacia la izquierda)
    'rastrera': {'tinta': [(-0.50, 0.0, 0.30, 0.34, 0.30, 0.30), (-0.14, 0.02, 0.22, 0.40, 0.30, 0.25), (0.30, 0.0, 0.18, 0.40, 0.28, 0.20), (0.70, 0.02, 0.13, 0.34, 0.24, 0.15),
                           (-0.62, 0.0, 0.54, 0.24, 0.22, 0.22)],
                 'remolinos': [(-0.62, 0.46, 0.36, 4.8, -0.24, 0.04, 0.0), (-0.04, 0.44, 0.24, 2.8, -0.14, 0.02, -0.05), (0.46, 0.34, 0.20, 2.4, -0.06, 0.0, 0.0)], 'semilla': 41},
}

_RED = np.random.RandomState(1).random_sample((64, 64, 64)).astype(np.float32).ravel()


def ruido(x, y, z, frec, sem=0):
    """Ruido de valor 3D (0..1) sobre matrices de coordenadas."""
    f = [v * frec + 17.3 * (i + 1) + sem * (1.7 + i) for i, v in enumerate((x, y, z))]
    i0 = [np.floor(v).astype(np.int32) for v in f]
    w = [v - i for v, i in zip(f, i0)]
    w = [t * t * (3.0 - 2.0 * t) for t in w]
    res = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                idx = (((i0[0] + dx) & 63) << 12) | (((i0[1] + dy) & 63) << 6) | ((i0[2] + dz) & 63)
                res = res + _RED[idx] * (w[0] if dx else 1 - w[0]) * (w[1] if dy else 1 - w[1]) * (w[2] if dz else 1 - w[2])
    return res


def grumos(x, y, z, frec, sem=0):
    """Distancia al punto más cercano de una nube de puntos al azar (0 en el punto): sus complementos son bultos REDONDOS, las volutas menudas del canto."""
    f = [v * frec + 31.7 * (i + 1) + sem * (1.3 + i) for i, v in enumerate((x, y, z))]
    i0 = [np.floor(v - 0.5).astype(np.int32) for v in f]
    mejor = np.full(x.shape, 9.0, dtype=np.float32)
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                c = (i0[0] + dx, i0[1] + dy, i0[2] + dz)
                idx = ((c[0] & 63) << 12) | ((c[1] & 63) << 6) | (c[2] & 63)
                d2 = 0.0
                for e in range(3):
                    d2 = d2 + (f[e] - (c[e] + 0.2 + 0.6 * _RED[(idx + 7919 * (e + 1)) & 262143])) ** 2
                mejor = np.minimum(mejor, d2)
    return np.sqrt(mejor)


def ejes():
    return [np.arange(a, b, VOXEL, dtype=np.float32) for a, b in DOMINIO]


def rotacional(gx, gy, gz, sem):
    """Campo sin divergencia (rotacional de un potencial de ruido): los jirones y rizos pequeños."""
    pot = [ruido(gx, gy, gz, 3.3, sem + 7 * i) + 0.45 * ruido(gx, gy, gz, 7.5, sem + 7 * i + 3) for i in range(3)]
    d = [np.gradient(p, VOXEL) for p in pot]
    return [d[2][1] - d[1][2], d[0][2] - d[2][0], d[1][0] - d[0][1]]


def interpola(campo, px, py, pz):
    n = campo.shape
    q, w = [], []
    for v, (a, _b), m in zip((px, py, pz), DOMINIO, n):
        i = np.clip((v - a) / VOXEL, 0.0, m - 1.001)
        i0 = i.astype(np.int32)
        q.append(i0)
        w.append((i - i0).astype(np.float32))
    base = (q[0] * n[1] + q[1]) * n[2] + q[2]
    plano = campo.ravel()
    def lin(d):
        return plano[base + d] * (1 - w[2]) + plano[base + d + 1] * w[2]
    a = lin(0) * (1 - w[1]) + lin(n[2]) * w[1]
    b = lin(n[1] * n[2]) * (1 - w[1]) + lin(n[1] * n[2] + n[2]) * w[1]
    return a * (1 - w[0]) + b * w[0]


def avance(u):
    """Cuánto del recorrido se ha hecho en el tiempo u (0..1): rápido al salir, lento al final."""
    return 1.0 - (1.0 - u) ** 1.8


def simula(var):
    """Genera (índice, densidad [x, y, z], escala) en cada instante pedido."""
    v = VARIANTES[var]
    sem = v['semilla']
    gx, gy, gz = np.meshgrid(*ejes(), indexing='ij')
    mapa = [gx.copy(), gy.copy(), gz.copy()]                  # de dónde viene lo que hay ahora en cada vóxel
    curl = rotacional(gx, gy, gz, sem)
    norma = float(np.percentile(np.sqrt(curl[0] ** 2 + curl[1] ** 2 + curl[2] ** 2), 90))
    curl = [c / norma for c in curl]
    n = 0
    for paso in range(1, PASOS + 1):
        a0, a1 = avance((paso - 1) / PASOS), avance(paso / PASOS)
        da = a1 - a0
        p = [gx - curl[0] * (0.10 * da), gy - curl[1] * (0.10 * da), gz - curl[2] * (0.10 * da)]
        for x, z, radio, giro, ax, az, y in v['remolinos']:
            cx, cz = x + ax * a1, z + az * a1
            rx, ry, rz = gx - cx, gy - y, gz - cz
            r2 = (rx * rx + rz * rz + 0.55 * ry * ry) / (radio * radio)
            peso = np.exp(-r2 * r2 * 0.9 - r2 * 0.4)
            ang = -giro * da * peso                            # hacia atrás en el tiempo
            c, s = np.cos(ang) - 1.0, np.sin(ang)
            p[0] += rx * c - rz * s
            p[2] += rx * s + rz * c
            ancho = np.exp(-r2 * 0.55)
            p[0] -= ax * da * ancho
            p[2] -= az * da * ancho
        mapa = [interpola(m, *p) for m in mapa]
        if paso in INSTANTES:
            yield n, densidad(v, mapa, gz, a1, n / 15.0), 0.64 + 0.36 * avance(paso / PASOS)
            n += 1


def densidad(v, mapa, gz, a, k):
    """La tinta de partida vista en las coordenadas de origen."""
    x, y, z = mapa
    sem = v['semilla']
    rompe = (ruido(x, y, z, 3.6, sem) - 0.5) * 0.30 + (0.62 - grumos(x, y, z, 4.0, sem)) * 0.50
    d = np.zeros_like(x)
    for cx, cy, cz, rx, ry, rz in v['tinta']:
        q = np.sqrt(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2)
        d = np.maximum(d, escalon(0.0, 0.40, 1.0 - q + rompe))
    # vetas de dentro: al enroscarse se convierten en los brazos de la voluta y sus pliegues
    veta = ruido(x, y, z, 4.4, sem + 5) * 0.88 + ruido(x, y, z, 9.0, sem + 9) * 0.12
    d *= 0.42 + 0.58 * escalon(0.36, 0.58, veta)
    # se deshace: huecos cada vez mayores, y siempre primero por fuera
    come = max(k - 0.45, 0.0) / 0.55
    if come > 0.0:
        hueco = ruido(x, y, z, 6.0, sem + 13)
        d *= escalon(come * 0.62 - 0.12, come * 0.62 + 0.10, hueco)
    return d * escalon(-0.03, 0.09, gz)


def a_camara(d, esc):
    """Remuestrea el volumen [x, y, z] del mundo a [fila, columna, fondo] de la cámara (fila 0 arriba, fondo 0 lo más cercano)."""
    nx, ny, nz = d.shape
    (x0, x1), (y0, y1), (z0, z1) = [(a * esc, (a + m * VOXEL) * esc) for (a, _b), m in zip(DOMINIO, d.shape)]
    paso = ORTO / LADO
    sx = (np.arange(LADO) + 0.5) * paso - ORTO / 2
    sy = ORTO / 2 - (np.arange(LADO) + 0.5) * paso
    t = PROF / 2 - (np.arange(FONDO) + 0.5) * (PROF / FONDO)
    c, s = math.cos(ELEV), math.sin(ELEV)
    y = sy[:, None] * s - t[None, :] * c                      # [fila, fondo]
    z = MIRA_Z + sy[:, None] * c + t[None, :] * s

    def indice(v, a, b, n):
        i = (v - a) / (b - a) * n                               # el nodo i está en a + i·VOXEL
        i0 = np.floor(i).astype(np.int32)
        w = (i - i0).astype(np.float32)
        dentro = (i > -0.5) & (i < n - 0.5)
        return np.clip(i0, 0, n - 1), np.clip(i0 + 1, 0, n - 1), w, dentro
    ix0, ix1, wx, mx = indice(sx, x0, x1, nx)
    dx = d[ix0] * (1.0 - wx[:, None, None]) + d[ix1] * wx[:, None, None]       # [columna, y, z]
    dx[~mx] = 0.0
    jy0, jy1, wy, my = indice(y, y0, y1, ny)
    kz0, kz1, wz, mz = indice(z, z0, z1, nz)
    v = np.zeros((LADO, LADO, FONDO), dtype=np.float32)
    for fila in range(LADO):
        a, b, p, q = jy0[fila], jy1[fila], kz0[fila], kz1[fila]
        u, w = wy[fila], wz[fila]
        v0 = dx[:, a, p] * (1 - w) + dx[:, a, q] * w
        v1 = dx[:, b, p] * (1 - w) + dx[:, b, q] * w
        v[fila] = (v0 * (1 - u) + v1 * u) * (my[fila] & mz[fila])
    return v


def caja(a, r, eje):
    """Media móvil de radio r en un eje (bordes repetidos)."""
    if r < 1:
        return a
    pad = [(0, 0)] * a.ndim
    pad[eje] = (r + 1, r)
    s = np.cumsum(np.pad(a, pad, mode='edge'), axis=eje, dtype=np.float32)
    n = a.shape[eje]
    alto = [slice(None)] * a.ndim
    bajo = [slice(None)] * a.ndim
    alto[eje] = slice(2 * r + 1, 2 * r + 1 + n)
    bajo[eje] = slice(0, n)
    return (s[tuple(alto)] - s[tuple(bajo)]) / float(2 * r + 1)


def borroso(a, radios, veces=2):
    for _ in range(veces):
        for eje, r in enumerate(radios):
            a = caja(a, r, eje)
    return a


def escalon(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def amplia2(a):
    """De media resolución a entera en filas y columnas, y al doble de vóxeles en fondo (bilineal)."""
    for eje in (0, 1, 2):
        a = np.repeat(a, 2, axis=eje)
        a = caja(a, 1, eje)
    return a


def pinta(d, k):
    """Las cuatro máscaras del fotograma k (0..1) a partir del volumen de cámara."""
    paso = PROF / FONDO
    # canto definido pero blando: rampa sobre la densidad
    lo = 0.05 + 0.05 * max(k - 0.5, 0.0)
    d = borroso(d, (1, 1, 1), 1)                              # masas redondas, sin migas
    d = escalon(lo, lo + 0.24, d) * (0.70 + 0.30 * np.clip(d, 0.0, 1.0))
    sigma = 42.0
    tau = d * sigma * paso
    antes = np.cumsum(tau, axis=2) - tau
    peso = np.exp(-antes) * (1.0 - np.exp(-tau))              # lo que aporta cada vóxel al píxel
    alfa = peso.sum(axis=2)
    norma = np.maximum(alfa, 1e-4)

    medio = d[0::2, 0::2, 0::2] + d[1::2, 0::2, 0::2] + d[0::2, 1::2, 0::2] + d[1::2, 1::2, 0::2]
    medio = (medio + d[0::2, 0::2, 1::2] + d[1::2, 0::2, 1::2] + d[0::2, 1::2, 1::2] + d[1::2, 1::2, 1::2]) / 8.0
    # normales de las volutas, a dos tamaños: la grande modela cada voluta, la fina marca los rizos
    luz = np.array((-0.56, 0.70, 0.46), dtype=np.float32)     # (derecha, arriba, hacia la cámara)
    luz /= np.linalg.norm(luz)
    paso_px = ORTO / LADO
    sombra_n = 0.0
    for radio, cuanto in ((8, 0.68), (3, 0.32)):
        b = borroso(medio, (radio, radio, max(1, int(radio * 2 * paso_px / paso))), 2)
        gf, gc, gt = np.gradient(b)
        nx, ny, nt = -gc / (2 * paso_px), gf / (2 * paso_px), gt / (2 * paso)
        largo = np.sqrt(nx * nx + ny * ny + nt * nt)
        nl = (nx * luz[0] + ny * luz[1] + nt * luz[2]) / np.maximum(largo, 1e-5)
        fe = escalon(0.02, 0.30, largo)
        sombra_n = sombra_n + cuanto * (nl * fe + 0.1 * (1.0 - fe))
    lambert = np.clip(sombra_n * 0.62 + 0.46, 0.0, 1.0)
    # sombra propia: densidad que queda entre el vóxel y la luz
    m = medio.shape[0]
    tl = np.zeros_like(medio)
    paso_m = paso_px * 2
    salto_f = 2                                               # filas (de media resolución) por paso de luz
    dc = int(round(luz[0] / luz[1] * salto_f))
    dt = int(round(-luz[2] / luz[1] * salto_f * paso_m / (paso * 2)))
    largo_paso = salto_f * paso_m / luz[1]
    for fila in range(salto_f, m):
        ant = tl[fila - salto_f] + medio[fila - salto_f] * sigma * largo_paso
        tl[fila] = np.roll(ant, (-dc, -dt), axis=(0, 1))
    llega = np.exp(-tl * 0.22)
    llega = borroso(llega, (2, 2, 1), 1)
    # oclusión: lo rodeado de humo se hunde (pliegues)
    ancho = borroso(medio, (9, 9, 7), 2)
    hueco = escalon(0.18, 0.80, ancho)

    luz_v = amplia2(lambert * (0.42 + 0.58 * llega))
    pli_v = amplia2(np.clip((1.0 - llega) * 0.65 + hueco * (1.0 - lambert) * 0.8, 0.0, 1.0))
    r = (peso * luz_v).sum(axis=2) / norma
    b = (peso * pli_v).sum(axis=2) / norma

    # pliegues de pintor: lo que queda DETRÁS de la voluta de al lado se oscurece junto a su canto
    z = (np.arange(FONDO, dtype=np.float32) * paso)
    hondo = (peso * z).sum(axis=2) / norma
    hondo = np.where(alfa > 0.05, hondo, PROF * 0.75).astype(np.float32)
    pliegue = 0.0
    for radio, cuanto in ((7, 0.6), (16, 0.4)):
        cerca = borroso(hondo, (radio, radio), 2)
        pliegue = pliegue + cuanto * np.clip((hondo - cerca) / 0.09, 0.0, 1.0)
        r = r + cuanto * 0.22 * np.clip((cerca - hondo) / 0.10, 0.0, 1.0)      # y el canto de delante se enciende
    r = r - 0.45 * pliegue
    b = np.clip(b + 0.75 * pliegue, 0.0, 1.0)
    # canto alto encendido: donde la cobertura cae hacia arriba y a la izquierda
    ab = borroso(alfa, (5, 5), 2)
    gf, gc = np.gradient(ab)
    canto = np.clip((gf * 0.85 + gc * 0.5) * 16.0, 0.0, 1.0)
    r = np.clip(r + 0.22 * canto * escalon(0.15, 0.75, alfa), 0.0, 1.0)
    # pincelada: sin motas sueltas dentro de la voluta
    peso_a = borroso(alfa, (2, 2), 1)
    r = borroso(r * alfa, (2, 2), 1) / np.maximum(peso_a, 1e-4)
    b = borroso(b * alfa, (2, 2), 1) / np.maximum(peso_a, 1e-4)

    # grosor GRADUAL (no saturado): de ahí el shader saca las capas, canto delgado y centro denso
    hondura = borroso(tau.sum(axis=2), (9, 9), 2)
    grosor = hondura / max(float(np.percentile(hondura[alfa > 0.5], 88)) if (alfa > 0.5).any() else 1.0, 1e-3)
    # canto definido arriba; hacia fuera y abajo, deshilachado y translúcido
    fx = np.linspace(-1.0, 1.0, LADO, dtype=np.float32)
    fuera = np.clip(np.abs(fx)[None, :] * 0.75 + escalon(0.05, 0.55, fx)[:, None] * 0.55, 0.0, 1.0)
    alfa = alfa + (borroso(alfa, (6, 6), 2) * 0.92 - alfa) * fuera
    # deshecho: al final se adelgaza entero
    alfa = np.clip(alfa * 1.04, 0.0, 1.0) * (1.0 - 0.40 * max(k - 0.55, 0.0) / 0.45)
    return r, np.clip(grosor, 0, 1), b, alfa


def png(ruta, a):
    h, w, _ = a.shape
    datos = b''.join(b'\x00' + a[y].tobytes() for y in range(h))

    def trozo(tipo, d):
        return struct.pack('>I', len(d)) + tipo + d + struct.pack('>I', zlib.crc32(tipo + d) & 0xffffffff)
    with open(ruta, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + trozo(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0)) + trozo(b'IDAT', zlib.compress(datos, 9)) + trozo(b'IEND', b''))


def colorea(px):
    """Vista previa: la misma receta de tonos que el shader, sobre fondo oscuro."""
    luz = np.array((0.71, 0.91, 0.12))
    medio = np.array((0.37, 0.51, 0.07))
    oliva = np.array((0.13, 0.20, 0.035))
    r, b, a = px[..., 0:1], px[..., 2:3], px[..., 3:4]
    col = oliva + (medio - oliva) * escalon(0.16, 0.40, r)
    col = col + (luz - col) * escalon(0.50, 0.74, r)
    col = col + (oliva * 0.75 - col) * escalon(0.30, 0.85, b) * 0.6
    col = col * a + np.array((0.07, 0.07, 0.10)) * (1 - a)
    return np.concatenate([col, np.ones_like(a)], axis=-1)


def main():
    arg = sys.argv[sys.argv.index('--') + 1:]
    salida, tmp = os.path.abspath(arg[0]), os.path.abspath(arg[1])
    cuales = arg[2].split(',') if len(arg) > 2 else list(VARIANTES)
    os.makedirs(salida, exist_ok=True)
    os.makedirs(tmp, exist_ok=True)
    for var in cuales:
        crudo = []
        for n, dens, esc in simula(var):
            r, g, b, al = pinta(a_camara(dens, esc), n / 15.0)
            crudo.append((r, g, b, al))
            ys, xs = np.nonzero(al > 0.08)
            print('HOJA', var, n, 'ocupa %.2f x %.2f, borde %s' % ((xs.max() - xs.min()) / LADO, (ys.max() - ys.min()) / LADO, bool(xs.min() < 4 or ys.min() < 4 or xs.max() > LADO - 5 or ys.max() > LADO - 5)) if len(xs) else 'vacio', flush=True)
        # niveles de luz comunes a toda la hoja
        dentro = np.concatenate([r[al > 0.5] for r, g, b, al in crudo])
        lo, hi = np.percentile(dentro, 3), np.percentile(dentro, 97)
        hoja = np.zeros((LADO * 4, LADO * 4, 4), dtype=np.uint8)
        for f, (r, g, b, al) in enumerate(crudo):
            r = np.clip((r - lo) / max(hi - lo, 1e-3), 0, 1)
            px = np.stack([r, g, b, al], axis=-1).astype(np.float32)
            px[al < 0.004] = (0.5, 0.0, 0.0, 0.0)
            # margen transparente: que un fotograma no sangre en el vecino; y nada de cortes rectos si el humo toca el marco
            rampa = np.clip((np.arange(LADO) - 3) / 14.0, 0.0, 1.0)
            rampa = rampa * rampa[::-1]
            px[..., 3] *= (rampa[None, :] * rampa[:, None]).astype(np.float32)
            y, x = (f // 4) * LADO, (f % 4) * LADO
            hoja[y:y + LADO, x:x + LADO] = (px * 255 + 0.5).astype(np.uint8)
        png(os.path.join(salida, 'humo_hoja_%s.png' % var), hoja)
        vista = colorea(hoja.astype(np.float32) / 255.0)
        png(os.path.join(tmp, 'vista_%s.png' % var), (np.clip(vista, 0, 1) * 255).astype(np.uint8))
        print('HECHA', var, flush=True)


main()
