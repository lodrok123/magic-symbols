# Galería piloto de cueva V1 / V2 con cortinilla. Uso: python galeria_piloto_cueva_v2.py <carpeta de salida>
import io, json, os, sys
from PIL import Image

ORIGEN = r'E:\magic-symbols\docs\capturas\piloto_cueva_v2_2026-12-06'
ORIGEN_V1 = r'E:\magic-symbols\docs\capturas\piloto_cueva_v1_2026-12-06'
d = sys.argv[1]
os.makedirs(d, exist_ok=True)
os.makedirs(os.path.join(d, 'lado_a_lado'), exist_ok=True)
nombres = {'01_boca': 'Boca sur (pozo de luz)', '02_galeria_antorcha': 'Galería con antorcha', '03_charca_cristales': 'Charca de cristales',
    '04_charca_orilla': 'Orilla de la charca', '05_mina': 'Mina goblin', '06_santuario': 'Santuario norte', '07_setas_oeste': 'Sala del oeste',
    '08_cristales_este': 'Sala del este', '09_panoramica_charca': 'Panorámica de la charca (A1)', '10_panoramica_galeria': 'Panorámica de la galería (A1)'}
bloques = []
for k, titulo in nombres.items():
    b = Image.open(os.path.join(ORIGEN_V1, k + '_piloto.png')).convert('RGB')
    p = Image.open(os.path.join(ORIGEN, k + '_piloto.png')).convert('RGB')
    b.save(os.path.join(d, k + '_v1.jpg'), quality=90)
    p.save(os.path.join(d, k + '_v2.jpg'), quality=90)
    w, h = p.size
    m = Image.new('RGB', (w * 2 + 8, h), (20, 20, 20))
    m.paste(b, (0, 0))
    m.paste(p, (w + 8, 0))
    m.save(os.path.join(d, 'lado_a_lado', k + '_v1_izq_v2_der.jpg'), quality=88)
    bloques.append('<section><h2>%s</h2><div class="c"><img src="%s_v2.jpg" alt="Piloto V2: %s"><div class="t"><img src="%s_v1.jpg" alt="Piloto V1: %s"></div>'
                   '<span class="e i">Piloto V1</span><span class="e d">Piloto V2</span><input type="range" min="0" max="100" value="50" aria-label="Cortinilla V1 / V2 de %s"></div></section>'
                   % (titulo, k, titulo, k, titulo, titulo))
coste = ''
ruta_json = os.path.join(ORIGEN, 'capturas.json')
if os.path.exists(ruta_json):
    filas = json.load(io.open(ruta_json, encoding='utf-8')).get('coste', [])
    if filas:
        por = {}
        for f in filas:
            por.setdefault(f['vista'], {})['piloto' if f['piloto'] else 'base'] = f['gpu_ms']
        coste = '<h2>Coste de GPU (1600 × 900, tiempo de render del viewport)</h2><table><tr><th>Vista</th><th>Base</th><th>Piloto V2</th></tr>' + ''.join(
            '<tr><td>%s</td><td>%.1f ms</td><td>%.1f ms</td></tr>' % (nombres.get(v, v), x.get('base', 0), x.get('piloto', 0)) for v, x in por.items()) + '</table>'
html = '''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Piloto de arte de la cueva · V1 / V2</title>
<style>
body{margin:0;background:#14181a;color:#e6e8e2;font:16px/1.5 system-ui,sans-serif}
main{max-width:1280px;margin:0 auto;padding:24px}
h1{font-size:24px;margin:0 0 4px}h2{font-size:17px;margin:28px 0 8px;font-weight:600}
p{margin:0 0 8px;color:#b4bab4;max-width:900px}
.c{position:relative;overflow:hidden;border-radius:6px;--x:50%}
.c img{display:block;width:100%;height:auto}
.t{position:absolute;inset:0;clip-path:inset(0 calc(100% - var(--x)) 0 0)}
.t img{width:100%;height:100%}
.c::after{content:"";position:absolute;top:0;bottom:0;left:var(--x);width:2px;background:#fff;pointer-events:none}
.c input{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:ew-resize;margin:0}
.e{position:absolute;top:10px;background:rgba(0,0,0,.6);padding:2px 10px;border-radius:4px;font-size:13px;pointer-events:none}
.i{left:10px}.d{right:10px}
table{border-collapse:collapse}td,th{border-bottom:1px solid #3a4446;padding:6px 14px;text-align:left}
</style></head><body><main>
<h1>Piloto de arte de la cueva · V1 / V2</h1>
<p>Arrastra sobre cada imagen: a la izquierda de la línea queda el piloto V1 (solo luz), a la derecha el V2 (muros con gradas al norte, masas de cubierta baja, vegetación teñida, sin piedrecitas sueltas). Capturas del 6/12/2026 con la cámara A4; las dos últimas, con la A1.</p>
<p>Referencias de la cueva: la captura estilo Fae Farm y la cueva de Free Taro de Kena. Para jugarlo: <code>E:\\magic-symbols\\tools\\probar_piloto_cueva_v2.cmd</code> (Ctrl+F1 alterna base y piloto V2).</p>
''' + '\n'.join(bloques) + coste + '''
</main><script>
for (const c of document.querySelectorAll('.c')) { const r = c.querySelector('input'); r.addEventListener('input', () => c.style.setProperty('--x', r.value + '%')); }
</script></body></html>'''
io.open(os.path.join(d, 'index.html'), 'w', encoding='utf-8', newline='\n').write(html)
print(len(bloques), 'vistas')
