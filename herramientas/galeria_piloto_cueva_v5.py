# Galería del piloto de cueva V5 (7/12/2026).
# Primera tanda: cortinilla V4 / V5. Segunda tanda (revisión de Pablo): cortinilla V5 primera / V5 segunda (la primera sale del commit
# 3b325573 con git, no se guarda dos veces), recorrido «suave» / «marcada», acercamiento al hito oeste con tres giros, y coste de GPU.
# Uso: python herramientas/galeria_piloto_cueva_v5.py <carpeta de salida>
# Las capturas las hace herramientas/captura_piloto_cueva_v5.gd (`-- escena=v5 medir` y, para la V4, `-- escena=v4 medir`).
import io, json, os, subprocess, sys
from PIL import Image

R = r'E:\magic-symbols'
V5 = os.path.join(R, r'docs\capturas\piloto_cueva_v5_2026-12-07')
REL = 'docs/capturas/piloto_cueva_v5_2026-12-07/'
PRIMERA = '3b325573'
d = sys.argv[1]
os.makedirs(d, exist_ok=True)
NOMBRES = {'01_boca': 'Boca', '02_galeria_antorcha': 'Galería', '03_charca_cristales': 'Charca', '04_charca_orilla': 'Orilla de la charca',
	'05_mina': 'Mina', '06_santuario': 'Santuario', '07_setas_oeste': 'Sala de las setas',
	'08_cristales_este': 'Cristales del este', '09_panoramica_charca': 'Panorámica de la charca', '10_panoramica_galeria': 'Panorámica de la galería',
	'11_galeria_afloramiento': 'Afloramiento de la galería', '12_este_afloramiento': 'Afloramiento del este',
	'13_galeria_afloramiento_oeste': 'Afloramiento oeste de la galería', '14_panoramica_mina': 'Panorámica de la mina'}
HITOS = {'galeria_oeste': 'Hito de la galería oeste: raíz «barrido» (tres raíces hacia un lado)',
	'galeria_este': 'Hito de la galería este: raíz «nudo» (dos troncos sobre piedras)',
	'mina': 'Hito de la mina: frente de extracción al final de la vía', 'santuario': 'Hito del santuario: altar',
	'este': 'Hito del este: formación de cristal'}
for f in sorted(os.listdir(V5)):
	if '_hito_' in f and f.endswith('_v5.png'):
		k = f[:-7]
		NOMBRES[k] = HITOS.get(k.split('_hito_')[1], k)


def jpg(origen, nombre):
	Image.open(origen).convert('RGB').save(os.path.join(d, nombre), quality=88)


def primera(k):
	r = subprocess.run(['git', '-C', R, 'show', '%s:%s%s_v5.png' % (PRIMERA, REL, k)], capture_output=True)
	if r.returncode != 0:
		return False
	jpg(io.BytesIO(r.stdout), k + '_v5a.jpg')
	return True


def cortinilla(titulo, izq, der, ti, td, nota=''):
	return '''<section><h2>%s</h2>%s<div class="c"><img src="%s" alt="%s: %s"><div class="t"><img src="%s" alt="%s: %s"></div>
<span class="e i">%s</span><span class="e d">%s</span><input type="range" min="0" max="100" value="50" aria-label="Cortinilla %s / %s de %s"></div></section>''' % (
		titulo, ('<p>%s</p>' % nota) if nota else '', der, td, titulo, izq, ti, titulo, ti, td, ti, td, titulo)


bloques = []
for k, titulo in NOMBRES.items():
	b = os.path.join(V5, k + '_v5.png')
	if not os.path.exists(b) or not primera(k):
		continue
	jpg(b, k + '_v5.jpg')
	bloques.append(cortinilla(titulo, k + '_v5a.jpg', k + '_v5.jpg', 'V5 primera', 'V5 segunda'))

suaves = []
for k in ('10_panoramica_galeria', '14_panoramica_mina', '09_panoramica_charca'):
	a = os.path.join(V5, k + '_suave_v5.png')
	if os.path.exists(a):
		jpg(a, k + '_suave.jpg')
		suaves.append(cortinilla(NOMBRES[k], k + '_suave.jpg', k + '_v5.jpg', 'suave', 'marcada'))

aprox = ''
aj = os.path.join(V5, 'acercamiento_v5.json')
if os.path.exists(aj):
	celdas = []
	for r in json.load(io.open(aj, encoding='utf-8')):
		n = r['archivo'][:-4] + '.jpg'
		jpg(os.path.join(V5, r['archivo']), n)
		estado = 'tapada: se abre el círculo (%.2f u)' % r['radio'] if r['tapada'] else 'a la vista: sin círculo (%.2f u)' % r['radio']
		celdas.append('<figure><img src="%s" alt="Acercamiento, giro %d°, casilla %s"><figcaption>giro %+d° · casilla %d,%d · %s</figcaption></figure>' % (
			n, r['giro'], r['celda'], r['giro'], r['celda'][0], r['celda'][1], estado))
	aprox = '<div class="g">' + ''.join(celdas) + '</div>'

por = {}
for esc in ('v4', 'v5'):
	cj = os.path.join(V5, 'capturas_%s.json' % esc)
	if os.path.exists(cj):
		for f in json.load(io.open(cj, encoding='utf-8')).get('coste', []):
			por.setdefault(f['vista'], {})[esc] = f['gpu_ms']
filas = ['<tr><td>%s</td><td>%.1f ms</td><td>%.1f ms</td></tr>' % (NOMBRES.get(v, v), x.get('v4', 0), x.get('v5', 0)) for v, x in por.items()]
tabla = '<table><tr><th>Vista</th><th>Piloto V4</th><th>Piloto V5 (segunda)</th></tr>' + ''.join(filas) + '</table>'
html = '''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Piloto de arte de la cueva · V5, segunda tanda</title>
<style>
body{margin:0;background:#121416;color:#e8e4dc;font:15px/1.5 system-ui,sans-serif}
main{max-width:1240px;margin:0 auto;padding:24px}
h1{font-size:26px;margin:0 0 6px}h2{font-size:18px;margin:34px 0 10px}h3{font-size:21px;margin:46px 0 4px;color:#f0c890}
p{color:#b8b2a6;max-width:80ch}
.c{position:relative;line-height:0;user-select:none}.c img{width:100%;display:block}
.t{position:absolute;inset:0;overflow:hidden;width:50%}.t img{width:calc(100% * 2);max-width:none}
.c input{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:ew-resize;margin:0}
.e{position:absolute;top:10px;background:rgba(0,0,0,.65);padding:2px 8px;border-radius:4px;font-size:13px;line-height:1.6}
.i{left:10px}.d{right:10px}
.g{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}.g img{width:100%;display:block}figure{margin:0}figcaption{font-size:13px;color:#b8b2a6;padding:4px 0}
table{border-collapse:collapse;margin:8px 0}td,th{border-bottom:1px solid #333;padding:4px 14px;text-align:left}
</style></head><body><main>
<h1>Piloto de arte de la cueva · V5, segunda tanda</h1>
<p>Lo que pediste tras ver la V5: la transparencia solo se abre cuando algo con cuerpo tapa a la jugadora; cada hito de raíz con su silueta
y las puntas hundidas; el musgo fundido con el suelo por una máscara de humedad; el recorrido con claridad, desgaste y depósitos por separado
(dos intensidades), ramales a los mecanismos; y la mina sin vagonetas sueltas, con un apartadero. Arrastra sobre cada imagen: a la izquierda
la primera V5, a la derecha la segunda.</p>
<h3>Acercamiento al hito oeste</h3>
<p>La jugadora camina hacia la raíz desde cuatro casillas, con la cámara girada −35°, 0° y +35°. El círculo crece cuando un rayo de la cámara a
los pies, el pecho o la cabeza choca con algo antes de llegar, y se cierra cuando no.</p>
@@APROX@@
<h3>Recorrido: suave o marcada</h3>
<p>«Suave» es la intensidad de la primera V5; «marcada» aclara y alisa más el centro y baja los depósitos de los lados para que no destaquen más que el paso.</p>
@@SUAVES@@
<h3>Todas las vistas: primera y segunda V5</h3>
@@BLOQUES@@
<h2>Coste de GPU (1600 × 900, tiempo de render del viewport; 60 fps = 16,6 ms)</h2>@@TABLA@@
</main>
<script>
document.querySelectorAll('.c').forEach(function(c){var r=c.querySelector('input'),t=c.querySelector('.t'),im=t.querySelector('img');
function f(){t.style.width=r.value+'%';im.style.width=(10000/Math.max(r.value,1))+'%';}r.addEventListener('input',f);f();});
</script></body></html>'''
html = html.replace('@@TABLA@@', tabla).replace('@@BLOQUES@@', '\n'.join(bloques)).replace('@@SUAVES@@', '\n'.join(suaves)).replace('@@APROX@@', aprox)
io.open(os.path.join(d, 'index.html'), 'w', encoding='utf-8').write(html)
print('%d vistas, %d de recorrido, acercamiento %s, %d filas de coste' % (len(bloques), len(suaves), 'sí' if aprox else 'no', len(filas)))
