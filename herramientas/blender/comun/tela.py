# -*- coding: utf-8 -*-
"""Trapo, cuero o venda en tiras: sueltas o enrolladas en un mango, un brazo o una pata. Se usa desde taller (T.tira,
T.Mango, T.sobre_mango, T.venda). Salió de la daga del asesino.

  eje = T.Mango(base, punta, [(0, .05, .03), (1, .02, .02)])                 # eje y sección a lo largo
  T.venda("venda_01", "cara", eje, [(1500, 210), (1530, 204), (1565, 222)], semiancho=0.012, semilla=1)
  T.tira("cabo", camino, normales, semiancho=0.011, grosor=0.004)

venda() y sobre_mango() necesitan una vista orto de FRENTE (azimut 0; la elevación da igual): la profundidad es Y.
"""
import math
import sys

import numpy as np

T = sys.modules.get("taller")
if T is None:
    raise ImportError("tela.py no se importa suelto: import taller")

__all__ = ["tira", "Mango", "sobre_mango", "venda"]


# ------------------------------------------------------------------ tela
def tira(nombre, camino, normales, semiancho, grosor, semilla=0, pliegues=2.2, grano=None, coleccion=None):
    """Tira de trapo con pliegues y ancho desigual, cerrada en las dos puntas. Malla con atributo 'uv_sup' (u da la
    vuelta a la sección: cos(2πu) = de borde a borde, sin(2πu) = cara de fuera o de dentro; v va a lo largo).
    nombre: el del objeto · camino: (n,3) por donde va el centro, n >= 2 (suavízalo antes con catmull)
    normales: (n,3) hacia fuera (la cara que se ve) · semiancho y grosor: un número o (n,) a lo largo
    semilla: cambia pliegues e irregularidad · pliegues: cuántos a lo ancho
    grano: tamaño del detalle en unidades; None = semiancho/5 · coleccion: destino
    Con TALLER_CALIDAD=2 sale con la mitad de puntos."""
    C = np.asarray(camino, np.float64)
    n = len(C)
    N = np.asarray(normales, np.float64)
    N = N / np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]
    hw = np.broadcast_to(np.asarray(semiancho, np.float64), n)
    th = np.broadcast_to(np.asarray(grosor, np.float64), n)
    g0 = float(grano) if grano else float(hw.mean()) / 5.0
    t = np.gradient(C, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1), 1e-12)[:, None]
    B = np.cross(t, N)
    B /= np.maximum(np.linalg.norm(B, axis=1), 1e-12)[:, None]
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]) / g0
    fase = semilla * 1.7
    nu = max(int(56 / T.CALIDAD), 12)
    nv = max(int(max(40, s[-1] * 1.3) / T.CALIDAD), 8)

    def f(u, v):
        x = v * (n - 1)
        i = np.arange(n)
        c, nn, bb = [np.stack([np.interp(x, i, q[:, k]) for k in range(3)], -1) for q in (C, N, B)]
        w, g, l = np.interp(x, i, hw), np.interp(x, i, th), np.interp(x, i, s)
        a = u * 2 * math.pi
        lado, alto = np.cos(a), np.sin(a)
        alto = np.sign(alto) * np.abs(alto) ** 0.75
        q = np.stack([l * 0.05, lado * 0.9 + fase, 0 * l + semilla * 3.1], -1).astype(np.float32)
        onda = T.ruido(q, 1.0, 2, semilla)
        plie = np.sin(lado * pliegues * 2.2 + fase + onda * 1.6 + l * 0.02)
        w = w * (1 + 0.13 * T.ruido(np.stack([l * 0.07, 0 * l, 0 * l + fase], -1).astype(np.float32), 1.0, 2,
                                    semilla + 40))
        p = c + bb * (lado * w)[:, None] + nn * (g * alto * (1 + 0.30 * plie * (alto > 0)))[:, None]
        r = p.reshape(nv, nu, 3)
        r[0], r[-1] = r[0].mean(0), r[-1].mean(0)      # puntas recogidas
        return r.reshape(-1, 3)

    return T.superficie(nombre, f, nu, nv, cerrada_u=True, tapas=True, coleccion=coleccion)


class Mango:
    """Eje en el que se enrolla: un mango, un antebrazo, una pata. Sección elíptica que cambia a lo largo.
    base, punta: (3,) extremos del eje
    perfil: filas (t, ancho, fondo) o (t, ancho, fondo, desvio): t 0 en base y 1 en punta; semiejes a lo ancho de la
    imagen y en profundidad (Y); desvio = cuánto se corre el centro a la derecha del eje. O una función t -> esos 3."""

    def __init__(self, base, punta, perfil):
        self.base = np.asarray(base, np.float64)
        d = np.asarray(punta, np.float64) - self.base
        self.largo = float(np.linalg.norm(d))
        self.eje = d / max(self.largo, 1e-12)
        l = np.array([self.eje[2], 0.0, -self.eje[0]])
        self.lado = l / max(np.linalg.norm(l), 1e-12)
        if callable(perfil):
            self.perfil = perfil
        else:
            filas = np.array([tuple(f) + (0.0,) * (4 - len(f)) for f in perfil], np.float64)
            self.perfil = lambda t: tuple(np.interp(t, filas[:, 0], filas[:, k]) for k in (1, 2, 3))

    def en(self, h):
        """(ancho, fondo, desvio) a la altura h (en unidades desde la base)."""
        return self.perfil(np.asarray(h) / self.largo)


def sobre_mango(vista, mango, px, py, alza=0.0):
    """Píxel de la lámina -> (fi, h) sobre la cara de delante del Mango. fi: π = borde izquierdo, 0 = derecho;
    h = altura desde la base, en unidades. vista: orto de frente; alza: cuánto por encima de la superficie."""
    y = mango.base[1]
    for _ in range(8):
        r = T.punto(vista, px, py, y=y).astype(np.float64) - mango.base
        h = float(r @ mango.eje)
        a, b, d = mango.en(h)
        c = float(np.clip((r @ mango.lado - d) / (a + alza), -1, 1))
        y = mango.base[1] - (b + alza) * math.sqrt(1 - c * c)
    return math.acos(c), h


def venda(nombre, vista, mango, puntos, semiancho, alza=0.0, grosor=None, semilla=0, coleccion=None):
    """Una vuelta de trapo pintada en la lámina y enrollada en un Mango. Si los puntos llegan a los dos bordes del mango,
    la vuelta se cierra por detrás; si no, es un trozo que sale de debajo y se mete.
    nombre · vista: orto de frente · mango: un Mango · puntos: [(px, py), ...] de la lámina, de IZQUIERDA a derecha
    semiancho: de la tira, en unidades · alza: separación de la superficie (para montar unas sobre otras)
    grosor: None = 0,8 del semiancho · semilla: cambia pliegues y la trayectoria de detrás · coleccion: destino"""
    g = float(semiancho) / 5.0       # medida de referencia: las proporciones salieron de tiras de 5 px de semiancho
    th = 3.9 * g if grosor is None else grosor
    q = [sobre_mango(vista, mango, px, py, alza + g) for px, py in puntos]
    q = [(fi, h / g) for fi, h in q]
    cerrada = q[0][0] > 2.1 and q[-1][0] < 1.0
    rnd = np.random.RandomState(semilla + 5)
    if cerrada:
        q[0], q[-1] = (math.pi, q[0][1]), (0.0, q[-1][1])
        hi, hd = q[0][1], q[-1][1]
        q += [(-math.pi * f, hd + (hi - hd) * f + rnd.uniform(-2.5, 2.5)) for f in (0.3, 0.65)]
        q += [(-math.pi, hi), (-math.pi * 1.15, q[1][1] * 0.3 + hi * 0.7)]
    P = T.catmull(q, 14)[0]
    fi, h = P[:, 0], P[:, 1] * g
    a, b, d = [np.broadcast_to(v, h.shape) for v in mango.en(h)]
    s = np.linspace(0, 1, len(P))
    entra = T.suave(s, 0.0, 0.4)
    sale = T.suave(s, 1.0, 0.75) if fi[-1] > 0.6 else np.ones(len(s))
    al = alza + (0 if cerrada else -6.0 * g * (1 - entra) - 1.6 * g * (1 - sale))
    hw = semiancho * np.ones(len(P)) if cerrada else semiancho * (0.6 + 0.4 * entra) * (0.25 + 0.75 * sale)
    a, b = a + al, b + al
    Y = np.array([0.0, 1.0, 0.0])
    C = mango.base + mango.eje[None] * h[:, None] + mango.lado[None] * (d + a * np.cos(fi))[:, None] \
        - Y[None] * (b * np.sin(fi))[:, None]
    N = mango.lado[None] * (np.cos(fi) / a)[:, None] - Y[None] * (np.sin(fi) / b)[:, None]
    return tira(nombre, C, N, hw, th, semilla, grano=g, coleccion=coleccion)
