# -*- coding: utf-8 -*-
"""Utilidades comunes: rutas, imágenes con numpy (el Blender no trae PIL)."""
import os
import bpy
import numpy as np

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
CONCEPTO = os.path.join(RAIZ, "docs", "conceptos", "vibora", "concepto_vibora_2026-12-25.webp")
SALIDA = os.path.join(RAIZ, "output", "vibora_modelo")
REF = os.path.join(SALIDA, "ref")


def cargar(ruta):
    """Devuelve RGB float [0..1] con la fila 0 arriba."""
    img = bpy.data.images.load(ruta, check_existing=False)
    w, h = img.size
    buf = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(buf)
    bpy.data.images.remove(img)
    return buf.reshape(h, w, 4)[::-1].copy()


def guardar(ruta, arr):
    h, w = arr.shape[:2]
    if arr.shape[2] == 3:
        arr = np.dstack([arr, np.ones((h, w), np.float32)])
    img = bpy.data.images.new("tmp", w, h, alpha=True)
    img.pixels.foreach_set(np.ascontiguousarray(arr[::-1], dtype=np.float32).ravel())
    img.filepath_raw = ruta
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def escalar(arr, w, h):
    """Reescalado bilineal."""
    H, W = arr.shape[:2]
    x = np.clip((np.arange(w) + 0.5) * W / w - 0.5, 0, W - 1)
    y = np.clip((np.arange(h) + 0.5) * H / h - 0.5, 0, H - 1)
    x0 = x.astype(int)
    y0 = y.astype(int)
    x1 = np.minimum(x0 + 1, W - 1)
    y1 = np.minimum(y0 + 1, H - 1)
    fx = (x - x0)[None, :, None]
    fy = (y - y0)[:, None, None]
    a = arr[y0][:, x0] * (1 - fx) + arr[y0][:, x1] * fx
    b = arr[y1][:, x0] * (1 - fx) + arr[y1][:, x1] * fx
    return (a * (1 - fy) + b * fy).astype(np.float32)


def rellenar_desde_borde(candidato):
    """Parte de 'candidato' conectada con el borde de la imagen."""
    fuera = np.zeros_like(candidato)
    fuera[0, :] = candidato[0, :]
    fuera[-1, :] = candidato[-1, :]
    fuera[:, 0] = candidato[:, 0]
    fuera[:, -1] = candidato[:, -1]
    while True:
        n = fuera.copy()
        n[1:] |= fuera[:-1]
        n[:-1] |= fuera[1:]
        n[:, 1:] |= fuera[:, :-1]
        n[:, :-1] |= fuera[:, 1:]
        n &= candidato
        if (n == fuera).all():
            return fuera
        fuera = n


def mayor_componente(mask):
    resto = mask.copy()
    mejor = np.zeros_like(mask)
    while resto.sum() > mejor.sum():
        comp = np.zeros_like(mask)
        ys, xs = np.nonzero(resto)
        comp[ys[0], xs[0]] = True
        while True:
            n = comp.copy()
            n[1:] |= comp[:-1]
            n[:-1] |= comp[1:]
            n[:, 1:] |= comp[:, :-1]
            n[:, :-1] |= comp[:, 1:]
            n &= resto
            if (n == comp).all():
                break
            comp = n
        if comp.sum() > mejor.sum():
            mejor = comp
        resto &= ~comp
    return mejor
