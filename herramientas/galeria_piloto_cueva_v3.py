# Galería del piloto de cueva V3 (7/12/2026): cortinilla V2 / V3 y medida de la carta de color de la cueva.
# Uso: python herramientas/galeria_piloto_cueva_v3.py <carpeta de salida>
#
# CARTA DE COLOR DE LA CUEVA (la del piloto V3; propuesta, sin confirmar por Pablo):
#   suelo gris claro casi neutro · muros más oscuros · oscuridad verde azulada apagada · fuego naranja, nunca amarillo ·
#   turquesa solo en agua, cristal y planta luminosa · musgo verde apagado.
# Cada captura se reparte en familias de color y se mide; el informe dice si cada vista cumple la carta.
import colorsys, io, json, os, sys
from PIL import Image

V3 = r'E:\magic-symbols\docs\capturas\piloto_cueva_v3_2026-12-07'
V2 = r'E:\magic-symbols\docs\capturas\piloto_cueva_v2_2026-12-06'
d = sys.argv[1]
os.makedirs(d, exist_ok=True)
NOMBRES = {'01_boca': 'Boca sur (pozo de luz)', '02_galeria_antorcha': 'Galería con antorcha', '03_charca_cristales': 'Charca de cristales',
    '04_charca_orilla': 'Orilla de la charca', '05_mina': 'Mina goblin', '06_santuario': 'Santuario norte', '07_setas_oeste': 'Sala del oeste',
    '08_cristales_este': 'Sala del este', '09_panoramica_charca': 'Panorámica de la charca (A1)', '10_panoramica_galeria': 'Panorámica de la galería (A1)',
    '11_galeria_afloramiento': 'Galería: afloramiento nuevo', '12_este_afloramiento': 'Río del este: afloramiento nuevo'}
# Familias: clave, nombre, color de muestra
FAM = [('oscuro', 'Oscuridad (V < 0,12)', '#151a1c'), ('neutro', 'Gris casi neutro (S < 0,20)', '#8a8c88'),
       ('fuego', 'Fuego naranja (H < 40)', '#d8742e'), ('amarillo', 'Amarillo (H 40–65)', '#d8c02e'), ('musgo', 'Verde (H 65–160)', '#3f6a40'),
       ('turquesa', 'Turquesa (H 160–200)', '#2ab8c0'), ('azul', 'Azul y violeta (H 200–300)', '#4a5ad0'), ('otros', 'Otros', '#888')]


def familia(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    h *= 360
    if v < 0.12:
        return 'oscuro'
    if s < 0.20:
        return 'neutro'
    if h < 40 or h >= 340:
        return 'fuego'
    if h < 65:
        return 'amarillo' if s > 0.40 else 'neutro'
    if h < 160:
        return 'musgo'
    if h < 200:
        return 'turquesa'
    if h < 300:
        return 'azul'
    return 'otros'


def medir(ruta):
    im = Image.open(ruta).convert('RGB').resize((320, 180), Image.BOX)
    px = im.load()
    w, h = im.size
    cuenta = {k: 0 for k, _, _ in FAM}
    sat = 0.0
    abajo = []   # valor del tercio de abajo (casi todo suelo con la cámara A)
    arriba = []  # valor de la franja de arriba (muros y fondo)
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            cuenta[familia(r, g, b)] += 1
            _, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            sat += s
            if y > h * 2 // 3:
                abajo.append(v)
            elif y < h // 5:
                arriba.append(v)
    n = float(w * h)
    abajo.sort()
    arriba.sort()
    return {'fam': {k: round(100 * c / n, 1) for k, c in cuenta.items()}, 'sat': round(sat / n, 3),
            'v_suelo': round(abajo[len(abajo) // 2], 3), 'v_fondo': round(arriba[len(arriba) // 2], 3)}


def barra(m):
    return '<div class="barra">' + ''.join('<span style="width:%.1f%%;background:%s" title="%s %.1f %%"></span>' % (m['fam'][k], c, nom, m['fam'][k])
                                          for k, nom, c in FAM if m['fam'][k] > 0) + '</div>'


def veredicto(m):
    f = m['fam']
    notas = []
    notas.append(('ok' if f['amarillo'] < 1.0 else 'mal') + ': amarillo %.1f %% (carta: nada)' % f['amarillo'])
    notas.append(('ok' if m['v_suelo'] > m['v_fondo'] else 'mal') + ': suelo %.2f frente a fondo %.2f (carta: suelo más claro)' % (m['v_suelo'], m['v_fondo']))
    notas.append(('ok' if f['azul'] < 8.0 else 'ojo') + ': azul y violeta %.1f %% (carta: sin luz azul-violeta dominante)' % f['azul'])
    return '<ul>' + ''.join('<li class="%s">%s</li>' % (t.split(':')[0], t) for t in notas) + '</ul>'


datos = {}
bloques = []
for k, titulo in NOMBRES.items():
    p3 = os.path.join(V3, k + '_piloto.png')
    if not os.path.exists(p3):
        continue
    antes = os.path.join(V2, k + '_piloto.png')
    etiqueta = 'Piloto V2'
    if not os.path.exists(antes):
        antes = os.path.join(V3, k + '_base.png')
        etiqueta = 'Base (sin piloto)'
    Image.open(p3).convert('RGB').save(os.path.join(d, k + '_v3.jpg'), quality=90)
    Image.open(antes).convert('RGB').save(os.path.join(d, k + '_antes.jpg'), quality=90)
    m3, ma = medir(p3), medir(antes)
    datos[k] = {'v3': m3, 'antes': ma, 'antes_es': etiqueta}
    bloques.append('''<section><h2>%s</h2><div class="c"><img src="%s_v3.jpg" alt="Piloto V3: %s"><div class="t"><img src="%s_antes.jpg" alt="%s: %s"></div>
<span class="e i">%s</span><span class="e d">Piloto V3</span><input type="range" min="0" max="100" value="50" aria-label="Cortinilla %s / V3 de %s"></div>
<div class="m"><div><b>%s</b>%s</div><div><b>V3</b>%s%s</div></div></section>''' % (
        titulo, k, titulo, k, etiqueta, titulo, etiqueta, etiqueta, titulo, etiqueta, barra(ma), barra(m3), veredicto(m3)))


def coste(ruta, col):
    if not os.path.exists(ruta):
        return {}
    por = {}
    for f in json.load(io.open(ruta, encoding='utf-8')).get('coste', []):
        if f['piloto']:
            por[f['vista']] = f['gpu_ms']
    return por


c2 = coste(os.path.join(V2, 'capturas.json'), 'v2')
c3 = coste(os.path.join(V3, 'capturas.json'), 'v3')
tabla = '<table><tr><th>Vista</th><th>Piloto V2</th><th>Piloto V3</th></tr>' + ''.join(
    '<tr><td>%s</td><td>%s</td><td>%s</td></tr>' % (NOMBRES.get(v, v), ('%.1f ms' % c2[v]) if v in c2 else '—', '%.1f ms' % c3[v]) for v in c3) + '</table>'
leyenda = ''.join('<span class="ley"><i style="background:%s"></i>%s</span>' % (c, n) for _, n, c in FAM)
html = '''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Piloto de arte de la cueva · V2 / V3</title>
<style>
body{margin:0;background:#121416;color:#e8e4dc;font:15px/1.5 system-ui,sans-serif}
main{max-width:1240px;margin:0 auto;padding:24px}
h1{font-size:26px;margin:0 0 6px}h2{font-size:18px;margin:34px 0 10px}
p.intro{color:#b8b2a6;max-width:80ch}
.c{position:relative;line-height:0;user-select:none}.c img{width:100%;display:block}
.t{position:absolute;inset:0;overflow:hidden;width:50%}.t img{width:calc(100% * 2);max-width:none}
.c input{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:ew-resize;margin:0}
.e{position:absolute;top:10px;background:rgba(0,0,0,.65);padding:2px 8px;border-radius:4px;font-size:13px;line-height:1.6}
.i{left:10px}.d{right:10px}
.m{display:grid;grid-template-columns:1fr 1fr;gap:16px;margin-top:8px;font-size:13px}
.barra{display:flex;height:14px;border-radius:3px;overflow:hidden;margin:4px 0}.barra span{display:block}
ul{margin:4px 0;padding-left:18px}li.ok{color:#9fd39a}li.mal{color:#f08a7a}li.ojo{color:#e8c77a}
.ley{display:inline-flex;align-items:center;gap:5px;margin-right:14px;font-size:13px}.ley i{width:12px;height:12px;border-radius:2px;display:inline-block}
table{border-collapse:collapse;margin:8px 0}td,th{border-bottom:1px solid #333;padding:4px 14px;text-align:left}
</style></head><body><main>
<h1>Piloto de arte de la cueva · V2 / V3</h1>
<p class="intro">Arrastra sobre cada imagen para comparar. A la izquierda, el piloto V2 (en las dos vistas nuevas, la cueva sin piloto); a la derecha, la V3:
una luz principal por sala, afloramientos de roca en la galería y el río del este, muros con alturas al este y al oeste, musgo propio en lugar del trébol,
pozos de luz con forma, setas en corros, suelo de tierra sin el tono pardo y solo cuatro luces con sombra a la vez. Debajo, el reparto de color de cada captura
frente a la carta de la cueva.</p>
<p>@@LEY@@</p>
<h2>Coste de GPU (1600 × 900, tiempo de render del viewport; 60 fps = 16,6 ms)</h2>@@TABLA@@
@@BLOQUES@@
</main>
<script>
document.querySelectorAll('.c').forEach(function(c){var r=c.querySelector('input'),t=c.querySelector('.t'),im=t.querySelector('img');
function f(){t.style.width=r.value+'%';im.style.width=(10000/Math.max(r.value,1))+'%';}r.addEventListener('input',f);f();});
</script></body></html>'''.replace('@@LEY@@', leyenda).replace('@@TABLA@@', tabla).replace('@@BLOQUES@@', '\n'.join(bloques))
io.open(os.path.join(d, 'index.html'), 'w', encoding='utf-8').write(html)
json.dump(datos, io.open(os.path.join(d, 'color.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
for k, x in datos.items():
    print('%-26s V3 amarillo %4.1f  azul %4.1f  verde %4.1f  turquesa %4.1f  fuego %4.1f  suelo %.2f fondo %.2f | antes suelo %.2f fondo %.2f' % (
        k, x['v3']['fam']['amarillo'], x['v3']['fam']['azul'], x['v3']['fam']['musgo'], x['v3']['fam']['turquesa'], x['v3']['fam']['fuego'],
        x['v3']['v_suelo'], x['v3']['v_fondo'], x['antes']['v_suelo'], x['antes']['v_fondo']))
print('Galería:', os.path.join(d, 'index.html'))
