#!/usr/bin/env python3
"""BORRAR UN GLIFO (29/12/2026, gamefeel del libro de hechizos; Pablo: «sonido sutil de borrado al borrar un glifo»).
`python audio/gen_sfx_borrar.py` (necesita numpy y ffmpeg en el PATH). Escribe `borrar_0..2.wav` en esta carpeta.

Qué es: el RASPADOR sobre el pergamino. La tinta de un pergamino no se borra con goma: se raspa con una cuchilla, dos pasadas cortas.
No se sintetiza desde ruido (probado antes en el proyecto con la tiza: suena a máquina): se parte de la MISMA grabación de la pluma que ya
suena al escribir (`fs_pluma_pergamino.mp3`, CC0, crédito en LICENCIAS.md), para que escribir y borrar sean del mismo material:
  . dos granos de ~110 ms de los tramos con más roce, INVERTIDOS (crecen y se cortan: la pasada de la cuchilla, no el ataque de la pluma)
  . más graves y apagados que la escritura (remuestreo x0,8 y paso bajo de 24 dB/octava a 2 kHz): se oye «quitar», no «escribir»
  . la segunda pasada, más corta y más baja; 0,30 s en total
  . igualado en RMS como el resto de `gen_sfx_*.py`: el volumen real lo dice `Sfx.CATALOGO["borrar"]` (-20 dB: sutil)
PRIMERA VERSIÓN, hecha sin oírla (sesión en la nube): se afina escuchando. Para volver a lo de antes: `Grimorio.SONIDO_QUITAR_GLIFO = "pagina"`."""
import os, subprocess, wave
import numpy as np

SR = 44100
AQUI = os.path.dirname(os.path.abspath(__file__))
FUENTE = os.path.join(AQUI, "fs_pluma_pergamino.mp3")
RMS_OBJ = 0.10


def leer(ruta):
    crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], check=True, capture_output=True).stdout
    return np.frombuffer(crudo, dtype=np.float32).astype(np.float64)


def paso_bajo(x, corte, pasadas=2):
    # Un polo, `pasadas` veces (6 dB/octava cada una). Con dos, el centroide se quedaba en 3,5 kHz (la pluma es muy brillante): el raspado lleva cuatro.
    a = np.exp(-2.0 * np.pi * corte / SR)
    y = np.empty_like(x)
    for _ in range(pasadas):
        acc = 0.0
        for i in range(len(x)):
            acc = a * acc + (1.0 - a) * x[i]
            y[i] = acc
        x = y.copy()
    return x


def paso_alto(x, corte):
    return x - paso_bajo(x, corte)


def remuestrear(x, k):
    # k < 1 = más lento y más grave.
    n = int(len(x) / k)
    return np.interp(np.arange(n) * k, np.arange(len(x)), x)


def tramos_con_roce(x, largo, cuantos):
    # Los tramos con más energía, sin solaparse: donde la pluma de verdad roza.
    paso = largo // 2
    energia = [(float(np.sqrt(np.mean(x[i:i + largo] ** 2))), i) for i in range(0, len(x) - largo, paso)]
    energia.sort(reverse=True)
    elegidos = []
    for _e, i in energia:
        if all(abs(i - j) >= largo * 2 for j in elegidos):
            elegidos.append(i)
        if len(elegidos) >= cuantos:
            break
    return elegidos


def pasada(x, inicio, dur, sube):
    n = int(SR * dur)
    g = x[inicio:inicio + n][::-1].copy()
    g = g / (np.sqrt(np.mean(g ** 2)) + 1e-9)                          # cada pasada al mismo nivel: la envolvente manda, no el grano
    g = np.tanh(g / 2.2) * 2.2                                         # los chasquidos de la pluma (picos de 9 veces la media) se redondean: es un roce, no un tic
    t = np.linspace(0.0, 1.0, len(g))
    env = np.power(t, sube) * np.clip((1.0 - t) / 0.12, 0.0, 1.0)      # crece despacio y se corta en seco (12 % final)
    return g * env


def guardar(nombre, x):
    x = x - np.mean(x)
    x = x * (RMS_OBJ / (np.sqrt(np.mean(x ** 2)) + 1e-9))
    pico = np.max(np.abs(x))
    if pico > 0.95:
        x = x * (0.95 / pico)
    f = int(SR * 0.003)
    x[:f] *= np.linspace(0.0, 1.0, f)
    x[-f:] *= np.linspace(1.0, 0.0, f)
    with wave.open(os.path.join(AQUI, nombre), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1.0, 1.0) * 32767).astype("<i2").tobytes())
    print(nombre, round(len(x) / SR, 2), "s")


def main():
    x = leer(FUENTE)
    x = remuestrear(x, 0.8)
    x = paso_alto(paso_bajo(x, 2000.0, 4), 180.0)
    inicios = tramos_con_roce(x, int(SR * 0.14), 6)
    for v in range(3):
        a = pasada(x, inicios[v * 2], 0.13, 1.6)
        b = pasada(x, inicios[v * 2 + 1], 0.10, 1.3) * 0.6
        hueco = int(SR * 0.045)
        salida = np.zeros(len(a) + hueco + len(b))
        salida[:len(a)] += a
        salida[len(a) + hueco:] += b
        guardar("borrar_%d.wav" % v, salida)


if __name__ == "__main__":
    main()
