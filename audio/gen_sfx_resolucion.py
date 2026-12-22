#!/usr/bin/env python3
"""Sonido de RESOLUCIÓN de sala y puzle, y la nota de cada enemigo vencido (22/12/2026; Pablo: «un sonido satisfactorio de resolución como hace Zelda al resolver un puzle
o una sala»; eligió la familia B, arpa y flauta). Melodía propia, síntesis pura, sin muestras ni licencia ajena.
Las familias A y C se siguen calculando porque comparten el generador de azar: sin ellas la B no saldría idéntica a la que escuchó.
uso: python audio/gen_sfx_resolucion.py  → audio/resolucion_sala.ogg, resolucion_puzle.ogg y nota_caida_0..4.ogg (luego, importar en Godot)"""
import os
import numpy as np, soundfile as sf
from scipy.signal import fftconvolve, butter, lfilter
AQUI = os.path.dirname(os.path.abspath(__file__))


class A:
    """Volumen percibido (LUFS momentáneo, BS.1770) a 48 kHz."""
    @staticmethod
    def kw(x, fs):
        b1, a1 = [1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585]
        b2, a2 = [1.0, -2.0, 1.0], [1, -1.99004745483398, 0.99007225036621]
        return lfilter(b2, a2, lfilter(b1, a1, x, axis=0), axis=0)

    @staticmethod
    def mom(x, win=0.4, hop=0.05):
        n = int(48000 * win); h = int(48000 * hop)
        if len(x) < n:
            x = np.vstack([x, np.zeros((n - len(x), x.shape[1]))])
        p = np.cumsum(np.vstack([np.zeros((1, x.shape[1])), x ** 2]), axis=0)
        i = np.arange(0, len(x) - n + 1, h)
        return -0.691 + 10 * np.log10(((p[i + n] - p[i]) / n).sum(axis=1) + 1e-12)


SR = 48000
rng = np.random.default_rng(7)
NOTAS = {n: i for i, n in enumerate(('C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'))}


def hz(n):
    return 440.0 * 2 ** ((NOTAS[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)


def campanilla(f, d, v=1.0):
    """Celesta: fundamental redonda, un parcial alto que se va enseguida."""
    t = np.arange(int(SR * d)) / SR
    x = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-c * t) for m, a, c in ((1, 1, 3.4), (2, .28, 6), (4.02, .22, 13), (6.8, .06, 30)))
    return v * x * np.minimum(1, t / .003)


def arpa(f, d, v=1.0):
    """Cuerda pulsada (Karplus-Strong), algo apagada."""
    n = int(SR * d); p = SR / f - .5; N = int(p)      # el promedio del bucle añade media muestra
    ex = lfilter([.35, .35, .3], 1, rng.uniform(-1, 1, N)); ex -= ex.mean()
    b = np.zeros(N + 2); b[N] = 1 - (p - N); b[N + 1] = p - N              # afinación fina con retardo fraccionario
    g = .996 ** (220 / f) if f > 220 else .996
    a = np.zeros(N + 3); a[0] = 1; a[N:N + 2] -= g * .5 * np.array([1 - (p - N), p - N]); a[N + 1:N + 3] -= g * .5 * np.array([1 - (p - N), p - N])
    e = np.zeros(n); e[:N] = ex
    x = lfilter([1], a, e)
    return v * x / (np.abs(x).max() + 1e-9) * np.minimum(1, np.arange(n)[::-1] / (SR * .05))


def cuerdas(f, d, v=1.0, at=.12):
    """Colchón: tres sierras suaves desafinadas."""
    t = np.arange(int(SR * d)) / SR
    x = sum(np.sin(2 * np.pi * f * k * t * (1 + c) + 5 * c * k * 100) / k ** 1.7 for k in range(1, 9) if f * k < 9000 for c in (-.0025, 0, .0028))
    return v * x / 3 * np.minimum(1, t / at) * np.minimum(1, (d - t) / (d * .55))


def flauta(f, d, v=1.0):
    t = np.arange(int(SR * d)) / SR
    vib = 1 + .004 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / .3)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    b, a = butter(2, [min(f * 1.5, 9000) / (SR / 2), min(f * 4, 16000) / (SR / 2)], 'band')
    x = np.sin(ph) + .18 * np.sin(2 * ph) + .06 * np.sin(3 * ph) + .05 * lfilter(b, a, rng.normal(size=len(t)))
    return v * x * np.minimum(1, t / .035) * np.minimum(1, (d - t) / (d * .4))


def bombo(f, d, v=1.0):
    """Golpe grave de piedra: baja de tono y se apaga."""
    t = np.arange(int(SR * d)) / SR
    ph = 2 * np.pi * np.cumsum(f * (1 + .9 * np.exp(-t * 28))) / SR
    b, a = butter(2, 900 / (SR / 2))
    return v * (np.sin(ph) * np.exp(-5.5 * t) + .35 * lfilter(b, a, rng.normal(size=len(t))) * np.exp(-26 * t)) * np.minimum(1, t / .002)


def piedra(f, d, v=1.0):
    """Lámina de piedra afinada: parciales de barra."""
    t = np.arange(int(SR * d)) / SR
    x = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-c * t) for m, a, c in ((1, 1, 4.2), (2.76, .32, 9), (5.4, .14, 18), (8.9, .05, 40)))
    return v * x * np.minimum(1, t / .002)


def junta(*p):
    y = np.zeros(int(SR * max(t + len(x) / SR for t, x in p)))
    for t, x in p:
        i = int(t * SR); y[i:i + len(x)] += x
    return y


def acaba(y, lufs, sala=.16, cola=.9):
    """Un poco de sala, nivel pedido (LUFS momentáneo) y pico por debajo de −1 dB."""
    n = int(SR * cola); r = rng.normal(size=n) * np.exp(-6 * np.arange(n) / n); r[:int(.012 * SR)] = 0
    b, a = butter(1, 4500 / (SR / 2)); r = lfilter(b, a, r); r /= np.sqrt((r ** 2).sum())
    y = np.concatenate([y, np.zeros(n)]); y = y + sala * fftconvolve(y, r)[:len(y)]
    y *= 10 ** ((lufs - nivel(y)) / 20)
    return y * min(1, .89 / np.abs(y).max())


def nivel(y):
    return float(A.mom(A.kw(np.repeat(y[:, None], 2, axis=1), SR)).max())


S = {}
# A · CAMPANILLAS: cuatro notas que suben con una sorpresa (la cuarta aumentada) y se abren arriba.
c = campanilla
S['A_puzle'] = acaba(junta((0, c(hz('D5'), .9, .7)), (.08, c(hz('A5'), .9, .75)), (.16, c(hz('G#5'), .9, .8)), (.30, c(hz('E6'), 1.6, 1)), (.30, c(hz('B5'), 1.6, .5))), -16)
S['A_sala'] = acaba(junta((0, c(hz('D4'), 1.4, .7)), (0, c(hz('D5'), .9, .7)), (.10, c(hz('A5'), .9, .75)), (.20, c(hz('G#5'), .9, .8)), (.30, c(hz('B5'), .9, .8)), (.40, c(hz('E6'), 1, .9)),
                          (.58, c(hz('A6'), 2.2, .9)), (.58, c(hz('E6'), 2.2, .5)), (.58, c(hz('C#6'), 2.2, .5)), (.52, cuerdas(hz('A4'), 2.0, .30)), (.52, cuerdas(hz('E4'), 2.0, .30)), (.52, cuerdas(hz('C#5'), 2.0, .22))), -15)
# B · ARPA Y FLAUTA: aire celta; el arpa corre hacia arriba y la flauta remata.
h = arpa
S['B_puzle'] = acaba(junta(*[(.065 * i, h(hz(n), 1.5, .55 + .07 * i)) for i, n in enumerate(('A4', 'B4', 'E5', 'F#5', 'B5'))], (.36, flauta(hz('C#6'), .8, .30)), (.36, h(hz('C#5'), 1.6, .7)), (.36, h(hz('A3'), 1.6, .6))), -16)
S['B_sala'] = acaba(junta((0, h(hz('A2'), 2.2, .8)), *[(.07 * i, h(hz(n), 1.7, .5 + .05 * i)) for i, n in enumerate(('E3', 'A3', 'B3', 'E4', 'F#4', 'A4', 'B4'))],
                          (.56, flauta(hz('E5'), .24, .30)), (.76, flauta(hz('F#5'), .24, .32)), (.94, flauta(hz('A5'), 1.3, .36)), (.94, h(hz('A3'), 2.2, .8)), (.94, h(hz('E4'), 2.2, .7)), (.94, h(hz('C#5'), 2.2, .7)),
                          (.80, cuerdas(hz('A3'), 1.8, .34)), (.80, cuerdas(hz('E4'), 1.8, .28)), (.80, cuerdas(hz('C#4'), 1.8, .24))), -15)
# C · PIEDRA Y LUZ: un golpe grave, un acorde en suspenso y su resolución.
k = piedra
S['C_puzle'] = acaba(junta((0, k(hz('G4'), .8, .8)), (0, k(hz('C5'), .8, .8)), (.20, k(hz('B4'), 1.8, .8)), (.20, k(hz('G5'), 1.8, .8)), (.28, c(hz('D6'), 1.8, .5)), (0, bombo(98, .5, .5))), -16)
S['C_sala'] = acaba(junta((0, bombo(73, .9, 1.1)), (.0, k(hz('D4'), 1.0, .8)), (.0, k(hz('G4'), 1.0, .8)), (.0, k(hz('C5'), 1.0, .8)), (.34, k(hz('E5'), .9, .8)), (.50, k(hz('F#5'), .9, .85)),
                          (.72, bombo(98, .8, .9)), (.72, k(hz('G5'), 2.4, 1)), (.72, k(hz('B4'), 2.4, .8)), (.72, k(hz('D5'), 2.4, .7)), (.80, c(hz('B5'), 2.2, .5)), (.88, c(hz('D6'), 2.2, .5)), (.96, c(hz('G6'), 2.2, .45)),
                          (.66, cuerdas(hz('G3'), 2.2, .4)), (.66, cuerdas(hz('D4'), 2.2, .3)), (.66, cuerdas(hz('B3'), 2.2, .26))), -15)
# Una nota por enemigo vencido: las primeras del motivo, en orden. Con el último llega el motivo entero.
CAIDA = {'A': [campanilla(hz(n), .7) for n in ('D5', 'A5')], 'B': [arpa(hz(n), 1.1) for n in ('A4', 'B4')], 'C': [piedra(hz(n), .7) for n in ('G4', 'C5')]}
for f, l in CAIDA.items():
    for i, x in enumerate(l): S['%s_caida%d' % (f, i + 1)] = acaba(x, -24, .12, .5)
# Las notas tercera a quinta (salas con más de tres enemigos): siguen el arpegio de la melodía de puzle.
for i, n in enumerate(('E5', 'F#5', 'B5')): S['B_caida%d' % (i + 3)] = acaba(arpa(hz(n), 1.1), -24, .12, .5)


def ogg(n, y):
    y = np.clip(y, -.98, .98)
    with sf.SoundFile(os.path.join(AQUI, n + '.ogg'), 'w', SR, 1, format='OGG', subtype='VORBIS') as g:
        for i in range(0, len(y), 4096): g.write(y[i:i + 4096].astype('float32'))
    print('%-18s %.2f s  LUFS %.1f  pico %.1f' % (n, len(y) / SR, nivel(y), 20 * np.log10(np.abs(y).max())))


if __name__ == '__main__':
    ogg('resolucion_sala', S['B_sala'])
    ogg('resolucion_puzle', S['B_puzle'])
    for i in range(5): ogg('nota_caida_%d' % i, S['B_caida%d' % (i + 1)])
