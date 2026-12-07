# Opción A de Pablo (7/12/2026): musgo menos saturado y madera más oscura en el material del pack de ruinas. Compara las capturas del piloto de
# ruinas V2 de antes (docs/capturas/piloto_ruinas_v2_2026-12-06/antes_opcion_a/) con las de ahora, con la paleta armonizada y la misma cámara.
# Mide los MISMOS píxeles en las dos: los que antes eran musgo (oliva) o madera, según analisis_color_ruinas_v2.familia.
# Deja en <salida>: antes_despues_<vista>.jpg (mitad y mitad), musgo_madera.json y musgo_madera.html.
# Uso: python herramientas/comparar_musgo_madera_ruinas.py <carpeta de salida>
import colorsys, io, json, os, sys
from PIL import Image

ORIGEN = r'E:\magic-symbols\docs\capturas\piloto_ruinas_v2_2026-12-06'
ANTES = os.path.join(ORIGEN, 'antes_opcion_a')
d = sys.argv[1]
os.makedirs(d, exist_ok=True)


def familia(r, g, b):      # la misma que analisis_color_ruinas_v2.py (solo las dos que importan aquí)
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    h *= 360
    if v < 0.10:
        return 'otros'
    if s >= 0.28 and 50 <= h < 85:
        return 'oliva'
    if s >= 0.40 and (h < 45 or h >= 345) and v > 0.2:
        return 'madera'
    return 'otros'


def hsv(sumas, n):
    if not n:
        return None
    m = [x / n for x in sumas]
    h, s, v = colorsys.rgb_to_hsv(*[x / 255 for x in m])
    return {'n': n, 'h': round(h * 360), 's': round(s, 2), 'v': round(v, 2), 'media': '#%02x%02x%02x' % tuple(int(x) for x in m)}


total = {k: {'antes': [0, 0, 0], 'ahora': [0, 0, 0], 'n': 0} for k in ('oliva', 'madera')}
vistas = {}
for f in sorted(os.listdir(ANTES)):
    if not f.endswith('_piloto.png'):
        continue
    vista = f[:-len('_piloto.png')]
    a = Image.open(os.path.join(ANTES, f)).convert('RGB')
    b = Image.open(os.path.join(ORIGEN, f)).convert('RGB')
    pa, pb = a.resize((400, 225), Image.BOX).load(), b.resize((400, 225), Image.BOX).load()
    loc = {k: {'antes': [0, 0, 0], 'ahora': [0, 0, 0], 'n': 0} for k in total}
    for y in range(225):
        for x in range(400):
            k = familia(*pa[x, y])
            if k in loc:
                for t, p in (('antes', pa[x, y]), ('ahora', pb[x, y])):
                    for i in range(3):
                        loc[k][t][i] += p[i]
                        total[k][t][i] += p[i]
                loc[k]['n'] += 1
                total[k]['n'] += 1
    vistas[vista] = {k: {'antes': hsv(c['antes'], c['n']), 'ahora': hsv(c['ahora'], c['n'])} for k, c in loc.items()}
    w, h = a.size
    m = Image.new('RGB', (w, h))
    m.paste(a.crop((0, 0, w // 2, h)), (0, 0))
    m.paste(b.crop((w // 2, 0, w, h)), (w // 2, 0))
    for y in range(h):
        m.putpixel((w // 2, y), (255, 255, 255))
    m.save(os.path.join(d, 'antes_despues_%s.jpg' % vista), quality=88)
res = {'total': {k: {'antes': hsv(c['antes'], c['n']), 'ahora': hsv(c['ahora'], c['n'])} for k, c in total.items()}, 'vistas': vistas}
io.open(os.path.join(d, 'musgo_madera.json'), 'w', encoding='utf-8').write(json.dumps(res, ensure_ascii=False, indent=1))


def txt(x):
    return '—' if not x else '<span class="m" style="background:%s"></span> H%d S%.2f V%.2f' % (x['media'], x['h'], x['s'], x['v'])


filas = ''.join('<tr><th>%s</th><td>%s</td><td>%s</td><td>%d px</td></tr>' % (n, txt(res['total'][k]['antes']), txt(res['total'][k]['ahora']), res['total'][k]['ahora']['n'] if res['total'][k]['ahora'] else 0)
                for k, n in (('oliva', 'Musgo (lo que antes era oliva)'), ('madera', 'Madera (lo que antes era madera)')))
figs = ''.join('<figure><img src="antes_despues_%s.jpg" alt="%s antes y después"><figcaption>%s · musgo %s → %s · madera %s → %s</figcaption></figure>' % (
    v, v, v, txt(x['oliva']['antes']), txt(x['oliva']['ahora']), txt(x['madera']['antes']), txt(x['madera']['ahora'])) for v, x in vistas.items())
html = '''<!DOCTYPE html><html lang="es"><head><meta charset="utf-8"><title>Ruinas V2: musgo y madera (opción A)</title>
<style>body{font-family:system-ui,sans-serif;background:#1d1d1f;color:#eee;max-width:1700px;margin:auto;padding:1em 2em}td,th{padding:.3em .8em;text-align:left}
.m{display:inline-block;width:1em;height:1em;vertical-align:middle;border:1px solid #888}figure{margin:1.5em 0}img{width:100%%}figcaption{color:#bbb}a{color:#9cf}</style></head><body>
<h1>Ruinas V2: musgo menos saturado y madera más oscura (opción A, 7/12/2026)</h1>
<p>En cada captura, <b>a la izquierda antes y a la derecha ahora</b>, con la paleta armonizada y la misma cámara. La piedra no cambia. Las cifras miden los mismos
píxeles en las dos capturas: los que antes eran musgo (verde oliva) o madera. <a href="index.html">Volver a la galería del piloto V2</a>.</p>
<table><tr><th></th><th>Antes</th><th>Ahora</th><th>Píxeles</th></tr>%s</table>%s</body></html>''' % (filas, figs)
io.open(os.path.join(d, 'musgo_madera.html'), 'w', encoding='utf-8').write(html)
print(json.dumps(res['total'], ensure_ascii=False))
