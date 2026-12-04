"""Galería de la revisión con referencias; empaqueta únicamente renders de Godot."""
from pathlib import Path
import html
import json
from PIL import Image

RAIZ = Path(__file__).resolve().parents[1]
DIR = RAIZ / 'docs/capturas/referencias_lanzables_2026-11-30'
datos = json.loads((DIR / 'muestras.json').read_text(encoding='utf-8'))
aprobaciones_path = DIR / 'aprobaciones.json'
aprobaciones = json.loads(aprobaciones_path.read_text(encoding='utf-8')) if aprobaciones_path.exists() else {}
paths = sorted((DIR / 'frames').glob('*.png'))
assert len(paths) == 75
frames = [Image.open(p).convert('RGB') for p in paths]
assert all(im.size == (1280, 900) for im in frames)
paleta = Image.open(DIR / 'lamina.png').convert('RGB').quantize(colors=192)


def gif(nombre, imgs):
    cuadros = [im.quantize(palette=paleta, dither=Image.Dither.NONE) for im in imgs]
    cuadros[0].save(DIR / nombre, save_all=True, append_images=cuadros[1:], duration=70,
                    loop=0, optimize=True, disposal=2)
    with Image.open(DIR / nombre) as im:
        assert im.n_frames > 1
        duracion = 0
        for i in range(im.n_frames):
            im.seek(i)
            duracion += im.info.get('duration', 0)
        assert duracion == 5250


gif('revision.gif', [im.resize((960, 675), Image.Resampling.LANCZOS) for im in frames])
cards = []
for i, d in enumerate(datos):
    x, y = 20 + (i % 2) * 630, 88 + (i // 2) * 395
    gif(d['id']+'.gif', [im.crop((x, y, x+610, y+382)) for im in frames])
    ident = html.escape(d['id'])
    estado = html.escape(aprobaciones.get(d['id'], {}).get('estado', 'Propuesta visual'))
    cards.append(f'''<article><h2>{html.escape(d['nombre'])}</h2>
    <p><b>Estado: {estado}</b></p>
    <img class="muestra" src="capturas/referencias_lanzables_2026-11-30/{ident}.gif"
    data-gif="capturas/referencias_lanzables_2026-11-30/{ident}.gif"
    data-png="capturas/referencias_lanzables_2026-11-30/{ident}.png" alt="{html.escape(d['descripcion'])}">
    <p>{html.escape(d['descripcion'])}.</p></article>''')

pagina = '''<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>VFX revisados con las referencias de Pablo</title><style>
body{background:#151e29;color:#e5e9e5;font:16px/1.55 system-ui;margin:0}main{max-width:1400px;margin:auto;padding:28px}
h1,h2{color:#f5e5c6}h2{font-size:21px;margin:0 0 12px}p{max-width:1100px}a{color:#a6d7cb}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(400px,1fr));gap:18px}article{background:#26333e;padding:18px;border-radius:10px}
img{width:100%;height:auto;border-radius:5px}button{padding:10px 18px;background:#cbe4d4;border:0;border-radius:6px;cursor:pointer;margin:8px 8px 22px 0}
table{border-collapse:collapse;width:100%}td,th{padding:10px;border:1px solid #42545c;text-align:left}
@media(max-width:500px){.grid{grid-template-columns:1fr}main{padding:12px}}
</style><main><h1>Revisión de humo, veneno y raíces</h1>
<p>30/11/2026 · Muestras creadas a partir de los cuatro vídeos de Pablo. Son una primera adaptación para revisar formas y movimiento;
no sustituyen todavía los VFX de juego ni cambian ataques, daño, IA o estados.</p>
<p><b>Decisión de Pablo (30/11/2026): humo y veneno aprobados. Las raíces requieren más trabajo.</b>
La aprobación es visual; la integración en juego sigue pendiente.</p>
<button onclick="modo(true)">Animar / repetir</button><button onclick="modo(false)">Ver poses seleccionadas</button>
<a href="capturas/referencias_lanzables_2026-11-30/lamina.png">Lámina PNG</a> ·
<a href="capturas/referencias_lanzables_2026-11-30/revision.gif">Animación conjunta</a>
<div class="grid">''' + '\n'.join(cards) + '''</div>
<h2>Qué se ha tomado de cada referencia</h2><table><tr><th>Vídeo</th><th>Lectura visual</th><th>Adaptación</th></tr>
<tr><td>1116-08 · <a href="../output/referencias_lanzables_2026-11-30/referencia_1.png">Fotogramas</a></td><td>Raíces de madera que recorren el suelo y se enroscan; rastro y hojas.</td><td>Cuatro raíces nuevas en Blender, con grosor variable, avance, vueltas alrededor del objetivo y retirada.</td></tr>
<tr><td>1120-48 · <a href="../output/referencias_lanzables_2026-11-30/referencia_2.png">Fotogramas</a></td><td>Proyectil verde con estela; el impacto pierde altura y deja una nube baja.</td><td>Núcleo con estela, salpicadura y transición a gas de suelo.</td></tr>
<tr><td>1124-53 · <a href="../output/referencias_lanzables_2026-11-30/referencia_3.png">Fotogramas</a></td><td>Explosión gráfica desde un punto, lenguas radiales y bocanadas verde-turquesa.</td><td>Muestra alternativa para el chamán; sin cambiar su ataque actual.</td></tr>
<tr><td>1130-11 · <a href="../output/referencias_lanzables_2026-11-30/referencia_4.png">Fotogramas</a></td><td>Impacto de veneno, salpicadura, partículas ascendentes y resto cerca del suelo.</td><td>Mancha de borde irregular y nube persistente separadas del golpe inicial.</td></tr></table>
<h2>Humo y gas reutilizados</h2><p>Se reutilizan <b>HumoRegla</b>, la materia VAPOR y su shader para las bocanadas y su erosión.
El veneno añade <b>NubeVenenoVfx</b>, que ya dibuja gas bajo, burbujas y motas. Las paletas se duplican localmente; los materiales compartidos del juego permanecen intactos.
Este sistema de vapor representa volumen con bocanadas billboard; no se ha añadido una simulación volumétrica nueva.</p>
<h2>Raíces editables</h2><p><a href="../arte/vfx_lanzables/editables/raices_atrapar.blend">Abrir fuente Blender</a> ·
<a href="../arte/vfx_lanzables/raices_atrapar.glb">GLB animado</a>. Cuatro mallas y cuatro fases de crecimiento por malla, con cuatro animaciones importadas.
El objetivo gris es una referencia de escala; el movimiento no aplica inmovilización.</p>
<p>Para ver las cuatro muestras en tiempo real: <b>laboratorios/LabReferenciasLanzables.tscn</b>, F6. Espacio pausa; R reinicia.
Los GIF comprimen el ciclo a 5,25 s y la lámina selecciona una pose distinta para cada muestra.</p>
<p>Validación: capturas reales en Godot 4.7.2, 75 fotogramas completos, cuatro detalles y GIF con bucle y duración verificados.
Se revisaron las poses y se corrigieron la exportación del color de la madera y la trama del suelo.
Quedan por afinar la integración en terreno irregular, el ajuste a distintos enemigos y el coste con varias instancias.</p>
<p><a href="VFX_LANZABLES_2026-11-30.html">Primer muestrario de los doce lanzables</a></p>
<script>function modo(a){document.querySelectorAll('.muestra').forEach(i=>i.src=a?i.dataset.gif:i.dataset.png)}</script>
</main></html>'''
(RAIZ / 'docs/VFX_REFERENCIAS_LANZABLES_2026-11-30.html').write_text(pagina, encoding='utf-8')
print('OK: cuatro muestras, cinco GIF y galería de referencias.')
