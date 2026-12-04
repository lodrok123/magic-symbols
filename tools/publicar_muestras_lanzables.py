"""Empaqueta capturas de Godot en GIF y una galería local; no dibuja los VFX."""
from pathlib import Path
import html
import json
from PIL import Image

RAIZ = Path(__file__).resolve().parents[1]
DIR = RAIZ / 'docs/capturas/vfx_lanzables_2026-11-30'
datos = json.loads((DIR / 'muestras.json').read_text(encoding='utf-8'))
rutas = sorted((DIR / 'frames').glob('*.png'))
assert len(rutas) == 60, f'Se esperaban 60 frames: {len(rutas)}'
frames = [Image.open(p).convert('RGB') for p in rutas]
assert all(f.size == (1440, 1100) for f in frames)
paleta = Image.open(DIR / 'lamina.png').convert('RGB').quantize(colors=128)


def animacion(nombre, imagenes, palette=paleta):
    salida = [im.quantize(palette=palette, dither=Image.Dither.NONE) for im in imagenes]
    salida[0].save(DIR / nombre, save_all=True, append_images=salida[1:], duration=70,
                   loop=0, optimize=True, disposal=2)
    with Image.open(DIR / nombre) as im:
        # GIF fusiona fotogramas idénticos al terminar el destello; conserva su tiempo.
        assert im.n_frames > 1, (nombre, im.n_frames)
        duracion = 0
        for fotograma in range(im.n_frames):
            im.seek(fotograma)
            duracion += im.info.get('duration', 0)
        assert duracion == 4200, (nombre, duracion)


animacion('muestrario.gif', [f.resize((1080, 825), Image.Resampling.LANCZOS) for f in frames])
for i, d in enumerate(datos):
    x, y = 20 + (i % 4) * 355, 88 + (i // 4) * 334
    animacion(d['id'] + '.gif', [f.crop((x, y, x + 345, y + 324)) for f in frames])

cards = []
for i, d in enumerate(datos):
    ident = html.escape(d['id'])
    estado = 'Objeto nuevo · receta disponible · lanzamiento pendiente' if d['objeto_nuevo'] else 'Objeto existente · nueva propuesta visual'
    cards.append(f'''<article><h2>{i+1:02d} · {html.escape(d['nombre'])}</h2>
    <img class="muestra" src="capturas/vfx_lanzables_2026-11-30/{ident}.gif"
    data-gif="capturas/vfx_lanzables_2026-11-30/{ident}.gif"
    data-png="capturas/vfx_lanzables_2026-11-30/{ident}.png" alt="{html.escape(d['descripcion'])}">
    <p>{html.escape(d['descripcion'])}.</p><small>{estado}</small></article>''')

pagina = '''<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>VFX de lanzables · 12 muestras</title><style>
body{background:#151e29;color:#e5e9e5;font:16px/1.5 system-ui;margin:0}main{max-width:1480px;margin:auto;padding:28px}
h1,h2{color:#f5e5c6}h2{font-size:20px;margin:0 0 12px}p{max-width:1050px}a{color:#a6d7cb}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:18px}article{background:#26333e;padding:18px;border-radius:10px}
img{width:100%;height:auto;border-radius:5px}small{color:#b5c5c3}button{padding:10px 18px;background:#cbe4d4;border:0;border-radius:6px;cursor:pointer;margin:8px 8px 22px 0}
</style><main><h1>VFX de los doce lanzables</h1>
<p>Doce bocetos animados, renderizados en Godot el 30/11/2026. Muestran vuelo, impacto y efecto posterior.
Son propuestas para revisar su lectura visual; no están conectadas a la jugabilidad.</p>
<p>Actualmente el juego usa una esfera de color en vuelo, una luz para el bulbo, formas sencillas para humo, baba y cebo,
y reacciones elementales para fuego, hielo y rayo. Los cinco objetos nuevos todavía tienen su lanzamiento bloqueado.
Esta galería no cambia ese estado.</p>
<p>En el muestrario, los primeros 0,8 s son el lanzamiento; después se ve el impacto y la disipación.
Los ciclos se han acortado para comparar: no representan las duraciones de juego.</p>
<button onclick="modo(true)">Animar / repetir todas</button><button onclick="modo(false)">Ver fotograma de impacto</button>
<a href="capturas/vfx_lanzables_2026-11-30/lamina.png">Lámina PNG</a> ·
<a href="capturas/vfx_lanzables_2026-11-30/muestrario.gif">Muestrario animado</a>
<div class="grid">''' + '\n'.join(cards) + '''</div>
<p>Para verlas en tiempo real, abrir <b>laboratorios/LabVfxLanzables.tscn</b> con F6 en Godot.
Espacio pausa y reanuda; R reinicia el ciclo.</p>
<p>Estado de revisión: comprobación visual de la lámina y muestras de la secuencia; 60 fotogramas completos y 12 detalles.
Fuego, humo, líquidos y raíces usan geometría procedural sencilla; todavía no son efectos finales de producción.</p>
<script>function modo(animar){document.querySelectorAll('.muestra').forEach(i=>{i.src=animar?i.dataset.gif:i.dataset.png})}</script>
</main></html>'''
(RAIZ / 'docs/VFX_LANZABLES_2026-11-30.html').write_text(pagina, encoding='utf-8')
print(f'OK: {len(datos)} muestras animadas, ciclos de 4,2 s y galería local.')
