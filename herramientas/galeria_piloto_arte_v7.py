# Galería V6 / V7 con cortinilla y lámina frente a las referencias. Uso: python galeria_piloto_arte_v7.py <carpeta de salida> [carpeta con las miniaturas de referencia]
import io, os, sys
from PIL import Image, ImageDraw
c7 = r'E:\magic-symbols\docs\capturas\piloto_arte_v7_2026-12-05'
c6 = r'E:\magic-symbols\docs\capturas\piloto_arte_v6_2026-12-05'
d = sys.argv[1]
g = os.path.join(d, 'galeria'); os.makedirs(g, exist_ok=True); os.makedirs(os.path.join(d, 'v6_v7'), exist_ok=True)
nombres = {'01_entrada': 'Entrada', '02_sendero': 'Sendero', '03_bifurcacion': 'Bifurcación', '04_puente': 'Puente', '05_poza': 'Poza', '06_recodo': 'Recodo',
    '07_escalera': 'Escalera', '08_terraza': 'Terraza', '09_santuario': 'Santuario', '10_casa_castro': 'Casa de castro', '11_claro_brasero': 'Claro del brasero',
    '12_bosque_norte': 'Bosque del norte', '13_panoramica_claro': 'Panorámica del claro', '14_panoramica_rio': 'Panorámica del río'}
bloques = []
for k, titulo in nombres.items():
    a7 = Image.open(os.path.join(c7, k + '_piloto.png')).convert('RGB')
    a6 = Image.open(os.path.join(c6, k + '_piloto.png')).convert('RGB').resize(a7.size)
    a7.save(os.path.join(g, k + '_v7.jpg'), quality=90); a6.save(os.path.join(g, k + '_v6.jpg'), quality=90)
    a7.save(os.path.join(d, k + '_v7.png'))
    w, h = a7.size
    m = Image.new('RGB', (w * 2 + 8, h), (20, 20, 20)); m.paste(a6, (0, 0)); m.paste(a7, (w + 8, 0))
    m.save(os.path.join(d, 'v6_v7', k + '_v6_izq_v7_der.jpg'), quality=90)
    bloques.append('<section><h2>%s</h2><div class="c"><img src="%s_v7.jpg" alt="V7"><div class="t"><img src="%s_v6.jpg" alt="V6"></div><span class="e i">V6</span><span class="e d">V7</span><input type="range" min="0" max="100" value="50" aria-label="Cortinilla V6 / V7 de %s"></div></section>' % (titulo, k, k, titulo))
lamina = ''
if len(sys.argv) > 2:
    r = sys.argv[2]
    fs = sorted(os.listdir(r))
    pares = [(3, '13_panoramica_claro', 'Tiny Glade, vista alta'), (6, '08_terraza', 'Hob, vista alta'), (5, '04_puente', 'Trine 4'), (0, '09_santuario', 'Ori, claro dorado')]
    W, H = 800, 450
    m = Image.new('RGB', (W * 2 + 12, (H + 12) * len(pares)), (22, 24, 26))
    dr = ImageDraw.Draw(m)
    for i, (idx, k, rot) in enumerate(pares):
        a = Image.open(os.path.join(r, fs[idx])).convert('RGB').resize((W, H), Image.LANCZOS)
        b = Image.open(os.path.join(c7, k + '_piloto.png')).convert('RGB').resize((W, H), Image.LANCZOS)
        y = i * (H + 12)
        m.paste(a, (0, y)); m.paste(b, (W + 12, y))
        dr.rectangle((8, y + 8, 8 + 9 * len(rot) + 12, y + 30), fill=(0, 0, 0)); dr.text((14, y + 12), rot, fill=(255, 255, 255))
        dr.rectangle((W + 20, y + 8, W + 20 + 9 * (len(nombres[k]) + 4) + 12, y + 30), fill=(0, 0, 0)); dr.text((W + 26, y + 12), 'V7 ' + nombres[k], fill=(255, 255, 255))
    m.save(os.path.join(d, 'lamina_referencias_v7.jpg'), quality=90)
    lamina = '<p>Lámina frente a las referencias (miniaturas del tablero): <a style="color:#9fd3c7" href="../lamina_referencias_v7.jpg">lamina_referencias_v7.jpg</a>.</p>'
html = '''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Piloto de arte V7 · galería V6 / V7</title>
<style>
body{margin:0;background:#16181a;color:#e8e4da;font:16px/1.5 system-ui,sans-serif}
main{max-width:1280px;margin:0 auto;padding:24px}
h1{font-size:24px;margin:0 0 4px}h2{font-size:17px;margin:28px 0 8px;font-weight:600}
p{margin:0 0 8px;color:#b9b4a8}
.c{position:relative;overflow:hidden;border-radius:6px;--x:50%}
.c img{display:block;width:100%;height:auto}
.t{position:absolute;inset:0;clip-path:inset(0 calc(100% - var(--x)) 0 0)}
.t img{width:100%;height:100%}
.c::after{content:"";position:absolute;top:0;bottom:0;left:var(--x);width:2px;background:#fff;pointer-events:none}
.c input{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:ew-resize;margin:0}
.e{position:absolute;top:10px;background:rgba(0,0,0,.6);padding:2px 10px;border-radius:4px;font-size:13px;pointer-events:none}
.i{left:10px}.d{right:10px}
</style></head><body><main>
<h1>Piloto de arte V7 · galería V6 / V7</h1>
<p>Arrastra sobre cada imagen: a la izquierda de la línea queda la V6, a la derecha la V7. Capturas del 6/12/2026 desde la cámara A4.</p>
<p>Las referencias están en <a style="color:#9fd3c7" href="../../referencias_arte/tablero_referencias.html">tablero_referencias.html</a>.</p>
''' + lamina + '\n'.join(bloques) + '''
</main><script>
for (const c of document.querySelectorAll('.c')) { const r = c.querySelector('input'); r.addEventListener('input', () => c.style.setProperty('--x', r.value + '%')); }
</script></body></html>'''
io.open(os.path.join(g, 'index.html'), 'w', encoding='utf-8', newline='\n').write(html)
print(len(bloques), 'vistas', 'con lámina' if lamina else 'sin lámina')