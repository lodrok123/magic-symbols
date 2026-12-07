"""Corrige el nivel de los sonidos de la segunda y tercera tanda de la revisión SFX del 6/12 (revisión del 7/12, G1).

python audio/corregir_nivel_escucha_2026_12_07.py

POR QUÉ: las láminas de la segunda y la tercera tanda (preparar_revision2.py y _3) subían cada muestra a una
«ganancia de escucha» común (−30 dB RMS, pico máximo −6 dBFS) para compararlas a la par. Pablo eligió oyendo ESE nivel.
integrar_revision_sfx_2026_12_06.py volvió a renderizar la receta con el nivel nominal de las pistas, sin esa ganancia:
la misma onda (correlación 1,000) entre 2 y 47 dB más baja (el aviso de rayo quedó a −77 LUFS, inaudible).

QUÉ HACE, para cada evento t2/t3 de audio/integracion_revision_sfx_2026-12-06.json:
  · busca la muestra escuchada (output/revision_sfx_2026-12-06/revision2|3/estado_decisiones.json);
  · si el archivo del juego es la muestra entera (mismo largo), copia el PCM de la muestra tal cual;
  · si es una pieza de un montaje (R12: placa y mecanismo) o un bucle (T02: llenado), calcula la ganancia que la lleva
    a la muestra (proyección en el desfase de máxima correlación) y la aplica al archivo;
  · aplica la misma ganancia a su respaldo sin Sonniss (rev_*_respaldo.wav), que salió del mismo render.
Es idempotente: pasado una vez, la ganancia que encuentra es 0 dB y no toca nada.
Escribe audio/corregir_nivel_escucha_2026_12_07.json con lo hecho.
"""
from pathlib import Path
import json
import numpy as np
import soundfile as sf

ROOT = Path(__file__).resolve().parents[1]
AUD = ROOT / "audio"
REV = ROOT / "output" / "revision_sfx_2026-12-06"
E = {t: json.loads((REV / f"revision{n}" / "estado_decisiones.json").read_text(encoding="utf-8"))["casos"] for t, n in (("t2", 2), ("t3", 3))}


def muestra(sel):
    t, caso, i = sel
    return ROOT / (E["t2"][caso]["muestras_seleccionadas"][i]["audio"] if t == "t2" else E["t3"][caso]["muestra"]["audio"])


def leer(p):
    a, sr = sf.read(str(p), dtype="float64", always_2d=True)
    return a.mean(axis=1), sr


def ganancia(pieza, ref):
    """Ganancia y desfase que mejor llevan `pieza` a `ref` (correlación cruzada por FFT)."""
    n = len(pieza) + len(ref)
    c = np.fft.irfft(np.fft.rfft(ref, n) * np.conj(np.fft.rfft(pieza, n)), n)
    lag = int(np.argmax(c[:len(ref)]))
    seg = ref[lag:lag + len(pieza)]
    p = pieza[:len(seg)]
    g = float(seg @ p) / max(float(p @ p), 1e-20)
    r = float(np.corrcoef(seg, p)[0, 1]) if seg.std() > 0 and p.std() > 0 else 0.0
    return g, lag, r


def sonoridad(a, sr):
    """Máximo de la energía en ventanas de 0,4 s (dB). Basta para igualar dos versiones del mismo evento."""
    n = int(0.4 * sr)
    z = np.concatenate([a, np.zeros(max(0, n - len(a)))]) ** 2
    cs = np.concatenate([[0.0], np.cumsum(z)])
    e = (cs[n:] - cs[:-n]) / n
    return 10 * np.log10(max(float(e.max()), 1e-20))


def igualar_respaldo(p, ref, sr_ref):
    """El respaldo sin Sonniss es OTRO sonido: se iguala su sonoridad a la muestra escuchada, con el pico como mucho a −1 dBFS."""
    b, srb = leer(p)
    gdb = sonoridad(ref, sr_ref) - sonoridad(b, srb)
    tope = -1.0 - 20 * np.log10(max(np.max(np.abs(b)), 1e-12))
    limitado = gdb > tope
    gdb = min(gdb, tope)
    if abs(gdb) >= 0.1:
        escribir(p, b * 10 ** (gdb / 20), srb)
    return round(gdb, 2), limitado


def escribir(p, a, sr):
    if np.max(np.abs(a)) > 0.99:
        raise ValueError(f"Saturaría: {p.name} (pico {20*np.log10(np.max(np.abs(a))):+.1f} dBFS)")
    sf.write(str(p), a, sr, subtype="PCM_16")


hecho = []
for x in json.loads((AUD / "integracion_revision_sfx_2026-12-06.json").read_text(encoding="utf-8")):
    if x["eleccion"][0] not in ("t2", "t3"):
        continue
    ref, sr = leer(muestra(x["eleccion"]))
    arch = AUD / x["archivo"]
    if not arch.exists():
        hecho.append({"clave": x["clave"], "nota": "archivo ausente (¿Sonniss sin instalar?): no se toca"}); continue
    a, sra = leer(arch)
    g, lag, r = ganancia(a, ref)
    gdb = 20 * np.log10(max(abs(g), 1e-12))
    fila = {"clave": x["clave"], "archivo": x["archivo"], "ganancia_db": round(gdb, 2), "correlacion": round(r, 4)}
    if x.get("respaldo") and (AUD / x["respaldo"]).exists():
        # La pieza del montaje: el respaldo se iguala a lo que la pieza mide una vez corregida, no al montaje entero.
        objetivo = a * g if abs(gdb) >= 0.1 and r >= 0.95 else a
        rg, lim = igualar_respaldo(AUD / x["respaldo"], objetivo, sra)
        fila["respaldo"] = f"{x['respaldo']} {rg:+.1f} dB" + (" (limitado por el pico)" if lim else "")
    if abs(gdb) < 0.1:
        fila["nota"] = "ya estaba al nivel escuchado"; hecho.append(fila); continue
    if r < 0.95:
        fila["nota"] = "no se parece a la muestra: no se toca"; hecho.append(fila); continue
    entera = len(a) == len(ref) and lag == 0 and x["modo"] == "uno"
    escribir(arch, ref if entera else a * g, sra)
    fila["nota"] = "copiada la muestra escuchada" if entera else "ganancia aplicada (pieza de montaje o bucle)"
    hecho.append(fila)

(AUD / "corregir_nivel_escucha_2026_12_07.json").write_text(json.dumps(hecho, ensure_ascii=False, indent=1), encoding="utf-8")
for f in hecho:
    print(f"{f['clave']:20s} {f.get('ganancia_db', 0):+6.1f} dB  r={f.get('correlacion', 0):.3f}  {f['nota']}{'  + ' + f['respaldo'] if f.get('respaldo') else ''}")
