# Galería del piloto de cueva V5 (7/12/2026): cortinilla V4 / V5 de las vistas (las 14 fijas y una por hito) y coste de GPU.
# Uso: python herramientas/galeria_piloto_cueva_v5.py <carpeta de salida>
# Las capturas las hace herramientas/captura_piloto_cueva_v5.gd (`-- escena=v5 medir` y luego `-- escena=v4 medir`).
import io, json, os, sys
from PIL import Image

V5 = r'E:\magic-symbols\docs\capturas\piloto_cueva_v5_2026-12-07'
d = sys.argv[1]
os.makedirs(d, exist_ok=True)
NOMBRES = {'01_boca': 'Boca', '02_galeria_antorcha': 'Galería', '03_charca_cristales': 'Charca', '04_charca_orilla': 'Orilla de la charca',
	'05_mina': 'Mina', '06_santuario': 'Santuario (la jugadora ya no queda detrás del cofre)', '07_setas_oeste': 'Sala de las setas',
	'08_cristales_este': 'Cristales del este', '09_panoramica_charca': 'Panorámica de la charca', '10_panoramica_galeria': 'Panorámica de la galería',
	'11_galeria_afloramiento': 'Afloramiento de la galería', '12_este_afloramiento': 'Afloramiento del este',
	'13_galeria_afloramiento_oeste': 'Afloramiento oeste de la galería', '14_panoramica_mina': 'Panorámica de la mina'}
HITOS = {'galeria_oeste': 'Hito de la galería oeste: raíz dominante', 'galeria_este': 'Hito de la galería este: raíz dominante',
	'mina': 'Hito de la mina: frente de extracción al final de la vía', 'santuario': 'Hito del santuario: altar',
	'este': 'Hito del este: formación de cristal'}
for f in sorted(os.listdir(V5)):
	if '_hito_' in f and f.endswith('_v5.png'):
		k = f[:-7]
		NOMBRES[k] = HITOS.get(k.split('_hito_')[1], k)
bloques = []
for k, titulo in NOMBRES.items():
	a, b = os.path.join(V5, k + '_v4.png'), os.path.join(V5, k + '_v5.png')
	if not (os.path.exists(a) and os.path.exists(b)):
		continue
	Image.open(a).convert('RGB').save(os.path.join(d, k + '_v4.jpg'), quality=90)
	Image.open(b).convert('RGB').save(os.path.join(d, k + '_v5.jpg'), quality=90)
	bloques.append('''<section><h2>%s</h2><div class="c"><img src="%s_v5.jpg" alt="Piloto V5: %s"><div class="t"><img src="%s_v4.jpg" alt="Piloto V4: %s"></div>
<span class="e i">V4</span><span class="e d">V5</span><input type="range" min="0" max="100" value="50" aria-label="Cortinilla V4 / V5 de %s"></div></section>''' % (
		titulo, k, titulo, k, titulo, titulo))
por = {}
for esc in ('v4', 'v5'):
	cj = os.path.join(V5, 'capturas_%s.json' % esc)
	if os.path.exists(cj):
		for f in json.load(io.open(cj, encoding='utf-8')).get('coste', []):
			por.setdefault(f['vista'], {})[esc] = f['gpu_ms']
filas = ['<tr><td>%s</td><td>%.1f ms</td><td>%.1f ms</td></tr>' % (NOMBRES.get(v, v), x.get('v4', 0), x.get('v5', 0)) for v, x in por.items()]
tabla = '<table><tr><th>Vista</th><th>Piloto V4</th><th>Piloto V5</th></tr>' + ''.join(filas) + '</table>'
html = '''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Piloto de arte de la cueva · V4 / V5</title>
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
table{border-collapse:collapse;margin:8px 0}td,th{border-bottom:1px solid #333;padding:4px 14px;text-align:left}
</style></head><body><main>
<h1>Piloto de arte de la cueva · V4 / V5</h1>
<p class="intro">Arrastra sobre cada imagen para comparar: a la izquierda la V4, a la derecha la V5. La V5 prueba las seis mejoras: bandas de desgaste
del recorrido en la galería y la mina, masas de musgo, raíces y rocas que nacen de la pared en la galería, un hito por sala (raíz, frente de mina,
altar, cristal), musgo en manchas planas y unidas (también sobre las rocas), raíces medio enterradas y pegadas a la pared, decorado excluido por
toda su huella, transparencia más pequeña y suave, y la mina con su vía llevando al frente, herramientas apuntándolo y cajas en almacén.
Las vistas de los hitos ponen a la jugadora delante de cada uno (en la V4, en el mismo sitio).</p>
<h2>Coste de GPU (1600 × 900, tiempo de render del viewport; 60 fps = 16,6 ms; con otros Godot abiertos)</h2>@@TABLA@@
@@BLOQUES@@
</main>
<script>
document.querySelectorAll('.c').forEach(function(c){var r=c.querySelector('input'),t=c.querySelector('.t'),im=t.querySelector('img');
function f(){t.style.width=r.value+'%';im.style.width=(10000/Math.max(r.value,1))+'%';}r.addEventListener('input',f);f();});
</script></body></html>'''.replace('@@TABLA@@', tabla).replace('@@BLOQUES@@', '\n'.join(bloques))
io.open(os.path.join(d, 'index.html'), 'w', encoding='utf-8').write(html)
print('%d vistas, %d filas de coste' % (len(bloques), len(filas)))
