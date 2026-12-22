"""22/12/2026 · Reemplazos GRABADOS de sonidos sintéticos o estridentes, aprobados por Pablo en la lámina del mismo día.

Pablo: «Detecta sonidos estridentes o sintéticos y busca reemplazos acordes; si tienes dudas apártalos para una pregunta con una lámina de revisión».
Aquí no se sintetiza nada: cada sonido es un montaje de recortes de las bibliotecas (tono, filtro, fundidos).
    python audio/gen_sfx_reemplazos_2026_12_22.py <carpeta sonniss> <carpeta calvo> <carpeta de salida>
Escribe los .ogg y `montaje.json` (volumen percibido de cada uno, para ajustar su `db` en el catálogo). Necesita numpy, scipy y soundfile.
Licencias: K = Kenney CC0, L = Leonardo Calvo CC BY 4.0 (van en git), S = Sonniss GDC 2026 (los `sn_*` quedan fuera de git), A = `audio/` del juego.
"""
import glob, json, os, re, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, istft, resample_poly, sosfiltfilt, stft

AQUI = os.path.dirname(os.path.abspath(__file__)); SR = 48000


def capa(b, patron, ini=None, dur=None, tono=1.0, db=0.0, lp=0, hp=0, pos=0.0, ent=0.003, sal=0.06, limpia=False):
    """b: biblioteca; ini=None: empieza en el ataque. dur en segundos de SALIDA. db: respecto al pico normalizado de la capa.
    limpia: resta el fondo continuo (insectos, viento) y filtra más empinado."""
    return dict(b=b, patron=patron, ini=ini, dur=dur, tono=tono, db=db, lp=lp, hp=hp, pos=pos, ent=ent, sal=sal, limpia=limpia)


C = capa
KAL = 'UIMisc_Kalimba 3 Up'; ARC = 'Birds, Connecticut 02'; NOTA = .026   # la kalimba trae tres notas seguidas: NOTA es el ataque de la segunda
# Sustituciones directas: sin aprobar, sintéticas o con un pitido medido en 2-6 kHz, y con equivalente claro.
DIRECTOS = {
    # Tintineo de cada reacción: antes `ping_debil.wav`, un tono puro de 2,6 kHz que subía hasta 4,5 kHz. Kalimba grabada; de respaldo, un vaso amortiguado.
    'sn_reaccion_tono_0': [C('S', KAL, ini=NOTA, dur=.18, tono=.60, lp=2800, sal=.12)],
    'kenney_reaccion_tono_0': [C('K', 'impactGlass_medium_004', dur=.28, tono=.72, lp=2400, sal=.12)],
    # Aturdido: antes un silbido de dibujos animados (98 % en 2-6 kHz). Madera hueca y tres notas que caen y titubean.
    'sn_aturdido_1': [C('K', 'impactWood_medium_001', dur=.22, tono=.85), C('S', KAL, ini=NOTA, dur=.18, tono=.60, lp=2600, db=-4, pos=.09, sal=.12),
                      C('S', KAL, ini=NOTA, dur=.21, tono=.48, lp=2600, db=-5, pos=.24, sal=.14), C('S', KAL, ini=NOTA, dur=.2, tono=.53, lp=2600, db=-8, pos=.42, sal=.16)],
    'kenney_aturdido_0': [C('K', 'impactWood_medium_001', dur=.22, tono=.85), C('K', 'impactGlass_medium_004', dur=.26, tono=.70, lp=2400, db=-6, pos=.10),
                          C('K', 'impactGlass_medium_004', dur=.26, tono=.58, lp=2400, db=-8, pos=.25), C('K', 'impactGlass_medium_004', dur=.3, tono=.63, lp=2400, db=-10, pos=.41)],
    # Empujado: antes ruido filtrado por código. Aire corto y cuerpo blando; tres tomas porque es de lo que más se repite en combate.
    **{'lc_empujado_%d' % i: [C('L', n, ini=a, dur=.42, lp=5500, ent=.03, sal=.2), C('K', 'impactSoft_medium_00%d' % i, dur=.12, tono=1.5, db=-5)]
       for i, (n, a) in enumerate((('air_short_whoosh_03', .08), ('air_transient_whoosh_06', None), ('air_transient_whoosh_01', None)))},
    # Daño: antes un puñetazo «crujiente» con eco y 71 % en 2-6 kHz. Golpe de cuerpo con un poco de tela para que se lea en altavoces pequeños.
    **{'kenney_dano_%d' % i: [C('K', 'impactPunch_medium_00%d' % i, dur=.22, tono=1.12), C('K', 'chop.ogg', dur=.12, tono=(.9, 1.0, .95, 1.06)[i], db=-4, lp=4500, sal=.07)] for i in range(4)},
    # Consumido por el fuego: antes `pira.wav`, sintetizado y el sonido más alto del catálogo.
    'lc_pira_0': [C('L', 'burst_evolving_warm_04', dur=1.45, lp=5000, sal=.7)],
    # Contacto y sello de cera: golpe sordo sintetizado.
    **{'kenney_golpe_sordo_%d' % i: [C('K', 'impactSoft_medium_00%d' % i, dur=.14, tono=1.25), C('K', 'impactWood_light_00%d' % i, dur=.1, tono=1.3)] for i in range(3)},
    # Hoja de madera que baja o sube.
    'kenney_compuerta_madera_0': [C('K', 'doorClose_4', dur=.6, tono=.72, lp=3500, sal=.2), C('K', 'impactPlank_medium_000', dur=.16, tono=.8, db=-2, pos=.05), C('K', 'creak3', dur=.4, tono=.6, db=-15, lp=1800, pos=.12)],
}
# Elegidos por Pablo en la lámina del 22/12 (output/sfx_estridentes_2026-12-22). Descartó la otra opción de cada uno; el chorro de la tinaja y la bisagra del cofre se quedan como estaban.
ELEGIDOS = {
    'sn_amb_pajaros_0': [C('S', ARC, ini=18.85, dur=.85, tono=.78, hp=2000, lp=4300, ent=.02, sal=.25, limpia=True)],      # «Trino que cae», un canto por archivo
    'sn_amb_pajaros_1': [C('S', ARC, ini=20.27, dur=.85, tono=.78, hp=2000, lp=4300, ent=.02, sal=.25, limpia=True)],
    'sn_conversacion_voz_0': [C('S', 'VOXReac_Spectator, Female, Various Questions', ini=2.22, dur=.2, lp=4500, ent=.01, sal=.03)],   # «Frase corta de actriz»
    'sn_tinta_sube_0': [C('S', KAL, ini=NOTA, dur=.21, tono=.50, lp=2800, sal=.14), C('S', KAL, ini=NOTA, dur=.18, tono=.63, lp=2800, pos=.13, sal=.12), C('S', KAL, dur=.42, tono=.75, lp=3000, pos=.26, sal=.25)],
    'sn_brasero_linde_paso_0': [C('S', KAL, ini=NOTA, dur=.15, tono=.7, lp=2800, sal=.1)],
    'lc_arco_0': [C('K', 'impactWood_light_002', dur=.1, tono=1.1), C('L', 'air_sharp_shoot_02', dur=.32, db=-5, lp=4500, pos=.01, sal=.16)],
    'sn_aviso_ataque_0': [C('S', 'FOLYClth_ClothMovement24', dur=.45, tono=.75, lp=3000, ent=.02, sal=.12), C('L', 'air_short_rise_whoosh_02', ini=.15, dur=.4, db=-8, ent=.05, sal=.1)],
    'lc_secado_0': [C('L', 'air_short_whoosh_02', ini=.08, dur=.7, lp=3000, ent=.08, sal=.4)],
    'kenney_reja_hierro_0': [C('K', 'impactPlate_heavy_001', dur=.3, tono=.8, lp=3200), C('K', 'metalPot1', dur=.45, tono=.55, db=-2, lp=3200, pos=.02, sal=.3), C('K', 'impactSoft_heavy_001', dur=.25, db=-2)],
}
NIVEL = {'amb_pajaros': -12.0}      # volumen percibido fijo: el de los trinos de antes, para que valgan los -18 dB del catálogo y los -14 de Caminar3D


def _busca(b, patron, raices):
    c = sorted(p for p in raices[b] if patron in os.path.basename(p))
    if not c: raise FileNotFoundError('%s: %s' % (b, patron))
    return c[0]


def _lee(c, raices):
    p = _busca(c['b'], c['patron'], raices); fs = sf.info(p).samplerate
    n = int(((c['dur'] or 8) * c['tono'] + 1.5) * fs); antes = min(3.0, c['ini'] or 0) if c['limpia'] else 0
    x, _ = sf.read(p, start=int(((c['ini'] or 0) - antes) * fs), frames=n + int(2 * antes * fs), always_2d=True); x = x.mean(1)
    if c['limpia']: x = _limpia(x, fs)[int(antes * fs):]
    if c['ini'] is None:      # empieza en el ataque
        i = int(np.argmax(np.abs(x) > np.abs(x).max() * .05)); x = x[max(i - int(.002 * fs), 0):]
    x = resample_poly(x, *_razon(SR / fs / c['tono']))
    for f, t in ((c['hp'], 'high'), (c['lp'], 'low')):
        if f: x = sosfiltfilt(butter(6 if c['limpia'] else 2, f, t, fs=SR, output='sos'), x)
    if c['dur']: x = x[:int(c['dur'] * SR)]
    x = x * 10 ** (c['db'] / 20) / (np.abs(x).max() + 1e-9)
    a, s = int(c['ent'] * SR), min(int(c['sal'] * SR), len(x)); x[:a] *= np.linspace(0, 1, a); x[len(x) - s:] *= np.cos(np.linspace(0, np.pi / 2, s)) ** 2
    return x, p


def _limpia(x, fs):
    F, T, Z = stft(x, fs, nperseg=2048, noverlap=1536); M = np.abs(Z); fondo = np.percentile(M, 35, axis=1)[:, None]
    _, y = istft(Z * np.clip(1 - 2.6 * fondo / (M + 1e-12), .03, 1), fs, nperseg=2048, noverlap=1536); return y[:len(x)]


def _razon(r):
    from fractions import Fraction
    f = Fraction(r).limit_denominator(400); return f.numerator, f.denominator


def monta(capas, raices):
    ps = [(_lee(c, raices), int(c['pos'] * SR)) for c in capas]; y = np.zeros(max(len(x) + p for (x, _), p in ps))
    for (x, _), p in ps: y[p:p + len(x)] += x
    return y * 10 ** (-3 / 20) / np.abs(y).max(), [os.path.basename(f) for (_, f), _ in ps]


def percibido(x):
    """Volumen percibido (BS.1770, ventana de 400 ms, mono en dos altavoces)."""
    from scipy.signal import lfilter
    x = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, .73248077421585], x)
    x = lfilter([1, -2, 1], [1, -1.99004745483398, .99007225036621], x); w = int(.4 * SR)
    x = np.pad(x, (0, max(0, w - len(x)))); c = np.cumsum(np.concatenate([[0], x * x])); m = (c[w:] - c[:-w]) / w
    return float(-.691 + 10 * np.log10(2 * m.max() + 1e-12))


def escribe(ruta, x):
    with sf.SoundFile(ruta, 'w', SR, 1, format='OGG', subtype='VORBIS') as f:
        for i in range(0, len(x), 4096): f.write(x[i:i + 4096].astype('float32'))


if __name__ == '__main__':
    son, cal, sal = sys.argv[1:4]; os.makedirs(sal, exist_ok=True)
    g = lambda d: [p for p in glob.glob(d + '/**/*', recursive=True) if p.lower().endswith(('.wav', '.ogg'))]
    raices = {'S': g(son), 'L': g(cal), 'K': g(os.path.join(AQUI, 'fuentes')), 'A': [os.path.join(AQUI, f) for f in os.listdir(AQUI)]}
    info = {}
    for grupo, tabla in (('directo', DIRECTOS), ('elegido', ELEGIDOS)):
        hechos = {n: monta(c, raices) for n, c in tabla.items()}
        familia = lambda n: re.sub(r'^(sn|lc|kenney)_|_\d+$', '', n)   # tomas y respaldo de una misma clave: al mismo volumen percibido (comparten `db`)
        for nombre, (y, fuentes) in hechos.items():
            meta = NIVEL.get(familia(nombre), min(percibido(z) for n, (z, _) in hechos.items() if familia(n) == familia(nombre))); y = y * 10 ** ((meta - percibido(y)) / 20)
            escribe(os.path.join(sal, nombre + '.ogg'), y)
            info[nombre] = dict(grupo=grupo, lu=round(percibido(y), 2), dur=round(len(y) / SR, 2), fuentes=fuentes)
    json.dump(info, open(os.path.join(sal, 'montaje.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1); print(len(info), 'montajes en', sal)
