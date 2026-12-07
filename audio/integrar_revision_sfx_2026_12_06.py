"""Integra en audio/ los sonidos que Pablo eligió en la revisión SFX del 6/12/2026 (cinco tandas).

Blender --background --factory-startup --python audio/integrar_revision_sfx_2026_12_06.py

Cada evento se RENDERIZA con la misma receta con la que Pablo lo escuchó (pistas de
output/revision_sfx_2026-12-06/**: fuente, recorte, tono, filtro, nivel en dB), con el mismo código de
render que las láminas (output/revision_sfx_2026-12-06/preparar_laminas.py). El nivel va DENTRO del archivo:
la entrada del catálogo lleva db 0 (salvo compensaciones anotadas). Los montajes de varias piezas se separan
en un archivo por evento (p. ej. la balsa: «a flote» y «atraca»), porque en el juego suenan en momentos distintos.

Prefijo según la licencia de las fuentes: sn_rev_* (Sonniss: fuera de git, ver .gitignore), lc_rev_* (Leonardo
Calvo, CC BY 4.0) y rev_* (Kenney/OpenGameArt CC0 o propios). Para cada sn_rev_* hay un respaldo rev_*_respaldo.wav
sin Sonniss, para las máquinas que no tienen el pack (clave «f» del catálogo).

Escribe audio/integracion_revision_sfx_2026-12-06.json con lo generado (clave, archivos, huellas, fuentes).
Comprueba que los eventos que son el montaje entero coinciden con la muestra escuchada.
"""
from pathlib import Path
import json, aud, numpy as np, wave, hashlib

ROOT = Path(__file__).resolve().parents[1]
REV = ROOT / "output" / "revision_sfx_2026-12-06"
SR = 44100

# clave, catálogo (S = Sfx.CATALOGO, 3 = Sfx3D.CATALOGO, A = Sfx3D.AMBIENTES), elección, pistas (None = todas),
# modo ("uno" o "bucle"), respaldo (None, "viejo" = el archivo anterior de la clave, "sin_sn" = sin las pistas Sonniss,
# o ("fuente", ruta) = la pista Sonniss se sustituye por esa fuente con los mismos parámetros), dB extra.
EVENTOS = [
    # Sustituciones de una clave que ya existe
    ("sello_ok", "S", ("t1", "S02", 0), None, "uno", "viejo", 0),
    ("sello_no", "S", ("t1", "S03", 1), None, "uno", "viejo", 0),
    ("logro_pista", "S", ("t1", "S14", 0), None, "uno", "viejo", 0),
    ("pira_muerte", "S", ("t1", "S16", 0), None, "uno", "viejo", 0),
    ("golpe_mundo", "S", ("t1", "S20", 1), None, "uno", "viejo", 0),
    ("sala_limpia", "S", ("t3", "T01", 0), None, "uno", "viejo", 0),
    ("mision_completada", "S", ("t2", "R08", 0), None, "uno", "viejo", 0),
    ("llenado", "S", ("t3", "T02", 0), None, "bucle", "viejo", 0),     # Sfx.llenado lo mantiene en bucle mientras sube el agua
    ("logro_brillo", "S", ("t3", "T03", 0), None, "uno", "viejo", 0),
    ("vagoneta_chirrido", "3", ("t2", "R14", 0), None, "uno", "viejo", 0),
    ("prender", "S", ("t4", "N01", 0), None, "uno", "viejo", 0),
    ("derretido", "S", ("t4", "N03", 0), None, "uno", "viejo", 0),
    ("mecha", "S", ("t4", "N04", 0), None, "uno", "viejo", 0),
    ("brasero_linde_resuelto", "S", ("t4", "N14", 0), None, "uno", "viejo", 0),
    ("objetivo_cumplido", "S", ("t5", "P08", 0), None, "uno", "viejo", 0),
    ("placa_hunde", "S", ("t2", "R12", 0), [0], "uno", "viejo", 0),
    ("compuerta_baja", "S", ("t1", "S10", 0), [0], "uno", "viejo", 0),
    # Claves nuevas
    ("mecanismo_asienta", "S", ("t2", "R12", 0), [1], "uno", None, 0),
    ("compuerta_tope", "S", ("t1", "S10", 0), [1], "uno", None, 0),
    ("aviso_arma", "S", ("t2", "R03", 0), None, "uno", ("fuente", "audio/aviso_ataque.wav"), 0),
    ("aviso_arco", "S", ("t2", "R04", 0), None, "uno", ("fuente", "audio/arco.wav"), 0),
    ("aviso_naturaleza", "S", ("t2", "R05", 0), None, "uno", None, 0),
    ("aviso_rayo", "S", ("t2", "R05", 1), None, "uno", None, 0),
    ("esquiva_perfecta", "3", ("t2", "R02", 0), None, "uno", None, 0),
    ("chaman_barrera", "3", ("t1", "S06", 1), None, "uno", None, 0),
    ("veneno_flecha_sale", "3", ("t4", "N11", 0), None, "uno", "sin_sn", 0),
    ("chaman_cura", "3", ("t4", "N12", 0), None, "uno", ("fuente", "audio/escudo_golpe.wav"), -18),
    ("guardia_sube", "S", ("t5", "P01", 0), [0], "uno", None, 0),
    ("guardia_baja", "S", ("t5", "P01", 0), [1], "uno", None, 0),
    ("guardia_perfecta", "S", ("t5", "P03", 0), None, "uno", None, 0),
    ("guardia_rota", "S", ("t5", "P04", 0), None, "uno", None, 0),
    ("infusion_fin", "S", ("t5", "P05", 0), None, "uno", None, 0),
    ("veneno_entra", "S", ("t5", "P06", 0), None, "uno", ("fuente", "audio/hundido_burbujas.wav"), 0),
    ("veneno_lavado", "S", ("t5", "P07", 0), None, "uno", None, 0),
    ("nivel_completado", "S", ("t5", "P09", 0), None, "uno", ("fuente", "audio/logro_fanfarria.wav"), 0),
    ("coger_agarre", "S", ("t4", "N07", 0), [0], "uno", None, 0),
    ("coger_apoyo", "S", ("t4", "N07", 0), [1], "uno", None, 0),
    ("losas_suben", "S", ("t4", "N09", 0), [0], "uno", None, 0),
    ("losas_asientan", "S", ("t4", "N09", 0), [1], "uno", None, 0),
    ("flotador_entra", "S", ("t4", "N10", 0), None, "uno", None, 0),
    ("pinchos_aviso", "S", ("t1", "H01", 0), [0], "uno", None, 0),
    ("pinchos_salida", "S", ("t1", "H01", 0), [1], "uno", None, 0),
    ("prensa_baja", "S", ("t1", "H02", 0), [0], "uno", None, 0),
    ("prensa_golpe", "S", ("t1", "H02", 0), [1], "uno", None, 0),
    ("mazo_inicia", "S", ("t1", "H03", 1), None, "uno", ("fuente", "audio/fuentes/kenney_rpg-audio/Audio/knifeSlice2.ogg"), 0),
    ("roca_rueda", "A", ("t1", "H04", 1), [0], "bucle", None, 0),
    ("roca_choca", "S", ("t1", "H04", 1), [1], "uno", None, 0),
    ("balsa_flota", "S", ("t1", "H05", 0), [0], "uno", None, 0),
    ("balsa_atraca", "S", ("t1", "H05", 0), [1], "uno", None, 0),
    ("tinaja_rompe", "S", ("t1", "H06", 0), None, "uno", "sin_sn", 0),
    ("cuerda_rompe", "S", ("t1", "H07", 1), None, "uno", None, 0),
    ("molino_eje", "A", ("t1", "H08", 0), None, "bucle", ("fuente", "audio/arrastre_piedra_loop.wav"), 0),
    ("nexo_cambia", "S", ("t1", "H09", 0), None, "uno", None, 0),
    ("nivel_agua_toca", "S", ("t1", "H10", 0), None, "uno", None, 0),
    ("tronco_cruje", "S", ("t1", "H12", 1), [0], "uno", None, 0),
    ("tronco_agua", "S", ("t1", "H12", 1), [1], "uno", None, 0),
    ("puente_raices_crece", "S", ("t1", "H13", 0), None, "uno", None, 0),
    ("receptor_rearme", "S", ("t1", "H14", 1), None, "uno", None, 0),
    ("panal_cae", "S", ("t1", "H15", 1), None, "uno", None, 0),
    ("nido_sacude", "S", ("t1", "H16", 0), None, "uno", None, 0),
    ("mamoa_losa", "S", ("t1", "H17", 1), None, "uno", None, 0),
    ("respiradero_sopla", "S", ("t1", "H18", 0), None, "uno", ("fuente", "audio/elem_viento.wav"), 0),
    ("atril_presta", "S", ("t1", "H19", 0), None, "uno", None, 0),
    ("recipiente_cae", "S", ("t2", "R15", 0), None, "uno", None, 0),
    ("bolsa_registrar", "S", ("t2", "R15", 1), None, "uno", ("fuente", "audio/kenney_bolsa_tela.ogg"), 0),
    ("amb_cueva_espaciado", "S", ("t1", "S22", 0), None, "uno", ("fuente", "audio/amb_cueva_loop.wav"), 0),
]

# Lo que cada clave sustituida tocaba antes (archivo y dB del catálogo), para el respaldo «viejo».
VIEJOS = {
    "sello_ok": ("sello_ok.wav", -11), "sello_no": ("sello_no.wav", -12), "logro_pista": ("logro_pista.wav", -14),
    "pira_muerte": ("pira.wav", -14), "golpe_mundo": ("golpe_mundo.wav", -11), "sala_limpia": ("sala_limpia.wav", -9),
    "mision_completada": ("mision_completada.wav", -8), "llenado": ("llenado.wav", -10), "logro_brillo": ("logro_brillo.wav", -12),
    "vagoneta_chirrido": ("rueda_chirria.wav", -21), "prender": ("prender.wav", -9), "derretido": ("derretido.wav", -11),
    "mecha": ("mecha.wav", -11), "brasero_linde_resuelto": ("brasero_linde_resuelto.wav", -8),
    "objetivo_cumplido": ("objetivo_cumplido.wav", -12), "placa_hunde": ("placa_hunde.wav", -7), "compuerta_baja": ("compuerta_baja.wav", -7),
}


def cargar(p):
    return json.loads(p.read_text(encoding="utf-8"))


P1 = {c["id"]: c for c in cargar(REV / "propuestas.json")}
E2 = cargar(REV / "revision2" / "estado_decisiones.json")["casos"]
E3 = cargar(REV / "revision3" / "estado_decisiones.json")["casos"]
E4 = cargar(REV / "revision4" / "estado_decisiones.json")["casos"]
E5 = cargar(REV / "revision5" / "estado_decisiones.json")["casos"]
P2 = {c["id"]: c for c in cargar(REV / "revision2" / "propuestas.json")}
CORRIGE = {"T01": ("R07", 2), "T02": ("R10", 1)}     # caso de tercera tanda -> variante de segunda tanda de la que parte


def eleccion(sel):
    """(pistas, audio escuchado a nivel nominal) de una elección."""
    t, caso, i = sel
    if t == "t1":
        v = P1[caso]["alternativas"][i]
        return v["pistas"], v["audio"]
    if t == "t2":
        m = E2[caso]["muestras_seleccionadas"][i]
        return m["pistas"], m["audio"]
    if t == "t3":
        m = E3[caso]["muestra"]
        return m["pistas"], m["audio"]
    m = (E4 if t == "t4" else E5)[caso]["muestras_seleccionadas"][i]
    return m["pistas"], m["audio_nivel"]


def es_sn(f):
    f = f.replace("\\", "/").lower()
    # R07_03.wav (fuente de T01) es un derivado de «Interface Plucks Happy», de Sonniss. R10_02.wav (T02) no: es tu agua del vídeo.
    return "sonniss" in f or Path(f).name.startswith("sn_") or Path(f).name.startswith("r07_")


def es_lc(f):
    f = f.replace("\\", "/").lower()
    return "magic_spell_pack" in f or Path(f).name.startswith("lc_")


# --- render: copia de preparar_laminas.py (mismo resultado que lo escuchado) ---
cache = {}


def leer(f):
    p = Path(f) if Path(f).is_absolute() else ROOT / f
    if not p.exists():
        raise FileNotFoundError(f)
    if f not in cache:
        cache[f] = aud.Sound(str(p)).rechannel(1).resample(SR).data().flatten().astype(float)
    return cache[f].copy()


def filtro(x, hz):
    if not hz:
        return x
    freqs = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (freqs / hz) ** 8), n=len(x))


def render(pistas, bucle=False, extra_db=0.0):
    capas = []
    for p in pistas:
        a = leer(p["fuente"])
        a = a[round(p["inicio_s"] * SR):]
        if p["duracion_s"] is not None:
            a = a[:round(p["duracion_s"] * SR * p["tono"])]
        if p["tono"] != 1:
            a = np.interp(np.arange(0, len(a), p["tono"]), np.arange(len(a)), a)
        a = filtro(a, p["corte_hz"])
        if bucle:
            # Bucle sin costura: la cola se funde sobre la cabeza (0,15 s) y no hay fundidos de borde.
            xf = min(round(0.15 * SR), len(a) // 3)
            cabeza = a[:xf] * np.linspace(0, 1, xf) + a[-xf:] * np.linspace(1, 0, xf)
            a = np.concatenate([cabeza, a[xf:-xf]])
        else:
            fade = min(round(.008 * SR), len(a) // 4)
            tail = min(round(.04 * SR), len(a) // 4)
            if fade:
                a[:fade] *= np.linspace(0, 1, fade)
            if tail:
                a[-tail:] *= np.linspace(1, 0, tail)
        a *= 10 ** ((p["db"] + extra_db) / 20)
        capas.append((round(p["posicion_s"] * SR), a))
    x = np.zeros(max(pos + len(a) for pos, a in capas))
    for pos, a in capas:
        x[pos:pos + len(a)] += a
    return x


def escribir(ruta, a):
    if np.max(abs(a)) > .99:
        raise ValueError("Saturación: " + str(ruta))
    with wave.open(str(ruta), "wb") as w:
        w.setparams((1, 2, SR, len(a), "NONE", "not compressed"))
        w.writeframes((np.clip(a, -1, 1) * 32767).astype("<i2").tobytes())
    return hashlib.sha256(ruta.read_bytes()).hexdigest()


def preparar(pistas, cuales):
    ps = [dict(p) for p in pistas]
    for p in ps:
        p.pop("buscar_ataque", None)       # el inicio ya quedó fijado en la propuesta
    if cuales is not None:
        ps = [ps[i] for i in cuales]
        base = min(p["posicion_s"] for p in ps)
        for p in ps:
            p["posicion_s"] = round(p["posicion_s"] - base, 6)
    return ps


def leer_wav(ruta):
    with wave.open(str(ROOT / ruta)) as w:
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(float) / 32767


salida = []
for clave, cat, sel, cuales, modo, respaldo, extra in EVENTOS:
    pistas, escuchado = eleccion(sel)
    ps = preparar(pistas, cuales)
    fuentes = [p["fuente"] for p in ps]
    sn = any(es_sn(f) for f in fuentes)
    lc = any(es_lc(f) for f in fuentes)
    pref = "sn_rev_" if sn else ("lc_rev_" if lc else "rev_")
    nombre = pref + clave + ".wav"
    a = render(ps, modo == "bucle", extra)
    if sel[1] in CORRIGE:
        # T01 y T02 parten de una muestra de la segunda tanda IGUALADA a −30 dB RMS (para comparar timbre). Se devuelve al nivel
        # propuesto de esa variante (sus pistas en revision2/propuestas.json), conservando la bajada relativa que eligió Pablo.
        r, iv = CORRIGE[sel[1]]
        nominal = render(preparar(P2[r]["variantes"][iv]["pistas"], None))
        igualada = leer_wav(ps[0]["fuente"])
        a = a * (np.sqrt(np.mean(nominal ** 2)) / np.sqrt(np.mean(igualada ** 2)))
    h = escribir(ROOT / "audio" / nombre, a)
    fila = dict(clave=clave, catalogo=cat, caso=sel[1], eleccion=list(sel), modo=modo, archivo=nombre, sha256=h,
                duracion_s=round(len(a) / SR, 3), pico_dbfs=round(float(20 * np.log10(max(np.max(abs(a)), 1e-10))), 2),
                fuentes=sorted(set(fuentes)), extra_db=extra, sonniss=sn)
    # ¿Coincide con lo escuchado? Solo si el evento es el montaje entero, sin cambios de nivel ni bucle.
    if cuales is None and modo == "uno" and extra == 0:
        ref = leer_wav(escuchado)
        n = min(len(ref), len(a))
        fila["dif_con_escuchado"] = round(float(np.max(abs(ref[:n] - a[:n]))), 5)
        fila["dif_largo_muestras"] = len(ref) - len(a)
    # Respaldo sin Sonniss
    rp = None
    if sn and respaldo is not None:
        if respaldo == "viejo":
            f, db = VIEJOS[clave]
            rp = [dict(fuente="audio/" + f, db=db, tono=1, inicio_s=0, duracion_s=None, posicion_s=0, corte_hz=None)]
        elif respaldo == "sin_sn":
            rp = [p for p in ps if not es_sn(p["fuente"])]
        else:
            rp = [dict(p, fuente=respaldo[1]) if es_sn(p["fuente"]) else p for p in ps]
    elif respaldo == "viejo":
        f, db = VIEJOS[clave]
        fila["anterior"] = dict(archivo=f, db=db)
    if rp:
        rn = "rev_" + clave + "_respaldo.wav"
        fila["respaldo"] = rn
        fila["respaldo_sha256"] = escribir(ROOT / "audio" / rn, render(rp, modo == "bucle", extra))
        fila["respaldo_fuentes"] = sorted(set(p["fuente"] for p in rp))
    if respaldo == "viejo":
        fila["anterior"] = dict(archivo=VIEJOS[clave][0], db=VIEJOS[clave][1])
    salida.append(fila)
    print(clave, nombre, fila.get("dif_con_escuchado", "-"), fila.get("respaldo", ""))

(ROOT / "audio" / "integracion_revision_sfx_2026-12-06.json").write_text(json.dumps(salida, ensure_ascii=False, indent=1), encoding="utf-8")
print("EVENTOS", len(salida))
