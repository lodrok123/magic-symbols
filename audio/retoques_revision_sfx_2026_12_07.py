"""Retoques de archivo de la revisión SFX del 7/12 (C4, E2, P3). Sin cambiar timbre ni nivel.

python audio/retoques_revision_sfx_2026_12_07.py

C4 · goblin_muere: las tres tomas cortas se recortaron por la mitad y acaban en seco (−9 a −14 dB respecto al pico en los
     últimos 5 ms): fundido de salida de 40 ms.
E2 · elemental_beber_loop: el empalme salta un 15 % del pico (clic cada 2 s). Fundido cruzado de 0,15 s de la cola sobre
     la cabeza, como integrar_revision_sfx_2026_12_06.py hace con sus bucles (el bucle queda 0,15 s más corto).
P3 · silencio inicial: mazo_inicia (404 ms, era la posición de la pista en la lámina), pinchos_salida (101 ms, la pieza
     salía de un montaje), cuerda_rompe (77 ms) y recipiente_cae (40 ms). Se deja 5 ms antes del ataque, con 3 ms de entrada.
Cada retoque comprueba antes si hace falta: pasar el script dos veces no cambia nada la segunda.
"""
from pathlib import Path
import numpy as np
import soundfile as sf

AUD = Path(__file__).resolve().parent


def leer(f):
    a, sr = sf.read(str(AUD / f), dtype="float64", always_2d=True)
    return a, sr


def escribir(f, a, sr):
    assert np.max(np.abs(a)) <= 0.99, f
    sf.write(str(AUD / f), a, sr, subtype="PCM_16")


def fundido_salida(f, ms=40):
    a, sr = leer(f)
    pk = np.max(np.abs(a)); n5 = int(0.005 * sr)
    fin = 20 * np.log10(max(np.max(np.abs(a[-n5:])), 1e-12) / pk)
    if fin < -35:
        return f"{f}: ya acaba suave ({fin:.0f} dB)"
    n = int(ms / 1000 * sr)
    a[-n:] *= np.linspace(1, 0, n)[:, None] ** 2
    escribir(f, a, sr)
    return f"{f}: fundido de {ms} ms (acababa a {fin:.0f} dB del pico)"


def empalme(f, xf_s=0.15):
    a, sr = leer(f)
    pk = np.max(np.abs(a))
    salto = float(np.max(np.abs(a[0] - a[-1]))) / pk
    if salto < 0.05:
        return f"{f}: empalme ya limpio ({salto:.2f})"
    xf = min(int(xf_s * sr), len(a) // 3)
    r = np.linspace(0, 1, xf)[:, None]
    cabeza = a[:xf] * r + a[-xf:] * (1 - r)
    b = np.concatenate([cabeza, a[xf:-xf]])
    escribir(f, b, sr)
    return f"{f}: empalme fundido (saltaba {salto:.2f} del pico; {len(a)/sr:.2f} s → {len(b)/sr:.2f} s)"


def recortar_inicio(f, umbral_db=-40, previo_ms=5, entrada_ms=3):
    a, sr = leer(f)
    m = np.max(np.abs(a), axis=1); pk = m.max()
    i = int(np.flatnonzero(m > pk * 10 ** (umbral_db / 20))[0])
    ini = max(0, i - int(previo_ms / 1000 * sr))
    if ini * 1000 / sr < 10:
        return f"{f}: arranca ya a tiempo ({i*1000/sr:.0f} ms)"
    b = a[ini:].copy()
    n = int(entrada_ms / 1000 * sr)
    b[:n] *= np.linspace(0, 1, n)[:, None]
    escribir(f, b, sr)
    return f"{f}: quitados {ini*1000/sr:.0f} ms de silencio inicial"


hechos = []
for f in ["sn_goblin_muere_corto_0.wav", "sn_goblin_muere_corto_1.wav", "sn_goblin_muere_corto_2.wav"]:
    hechos.append(fundido_salida(f) if (AUD / f).exists() else f"{f}: no está (Sonniss sin instalar)")
hechos.append(empalme("elemental_beber_loop.wav"))
for f in ["sn_rev_mazo_inicia.wav", "rev_mazo_inicia_respaldo.wav", "rev_pinchos_salida.wav", "rev_cuerda_rompe.wav", "lc_rev_recipiente_cae.wav"]:
    hechos.append(recortar_inicio(f) if (AUD / f).exists() else f"{f}: no está")
print("\n".join(hechos))
