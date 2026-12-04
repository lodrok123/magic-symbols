"""Galería, GIF y fotogramas de las cuatro muestras importadas de Blender."""
from pathlib import Path
import html
import json
from PIL import Image

RAIZ=Path(__file__).resolve().parents[1]
DIR=RAIZ/'docs/capturas/lanzables_blender_01_04_2026-11-30'
datos=json.loads((DIR/'muestras.json').read_text(encoding='utf-8'))
paths=sorted((DIR/'frames').glob('*.png'))
assert len(paths)==75
frames=[Image.open(p).convert('RGB') for p in paths]
paleta=Image.open(DIR/'lamina.png').convert('RGB').quantize(colors=192)


def gif(nombre,imagenes):
    cuadros=[im.quantize(palette=paleta,dither=Image.Dither.NONE) for im in imagenes]
    cuadros[0].save(DIR/nombre,save_all=True,append_images=cuadros[1:],duration=70,loop=0,optimize=True,disposal=2)
    with Image.open(DIR/nombre) as im:
        total=0
        for i in range(im.n_frames):
            im.seek(i)
            total+=im.info.get('duration',0)
        assert total==5250 and im.n_frames>1


gif('muestrario.gif',[im.resize((960,675),Image.Resampling.LANCZOS) for im in frames])
cards=[]
for i,d in enumerate(datos):
    x,y=20+(i%2)*630,88+(i//2)*395
    ident=d['id']
    gif(ident+'.gif',[im.crop((x,y,x+610,y+382)) for im in frames])
    cards.append(f'''<article><h2>{html.escape(d['nombre'])}</h2>
    <video controls loop playsinline preload="metadata" poster="capturas/lanzables_blender_01_04_2026-11-30/{ident}.png"
    src="capturas/lanzables_blender_01_04_2026-11-30/{ident}.webm"></video>
    <p>{html.escape(d['descripcion'])}.</p>
    <a href="../arte/vfx_lanzables/01_04/editables/{ident}.blend">Blender editable</a> ·
    <a href="../arte/vfx_lanzables/01_04/{ident}.glb">GLB animado</a> ·
    <a href="capturas/lanzables_blender_01_04_2026-11-30/{ident}.gif">GIF sin audio</a></article>''')

pagina='''<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Lanzables 01–04 · Blender</title><style>body{background:#151e29;color:#e3eae5;font:16px/1.55 system-ui;margin:0}main{max-width:1400px;margin:auto;padding:28px}h1,h2{color:#f5e5c6}h2{font-size:21px;margin-top:0}a{color:#acd9d1}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(400px,1fr));gap:18px}article{background:#26333e;padding:18px;border-radius:10px}video,img{width:100%;border-radius:6px}table{border-collapse:collapse;width:100%;margin:20px 0}td,th{border:1px solid #42545c;padding:10px;text-align:left}@media(max-width:500px){.grid{grid-template-columns:1fr}main{padding:12px}}</style>
<main><h1>Lanzables 01–04 · muestras desde Blender</h1>
<p>30/11/2026 · Cuatro GLB con geometría y animaciones creadas en Blender, montados y capturados en Godot.
Cada tarjeta permite revisar su vídeo y abrir el editable. Son muestras pendientes de aprobación, sin sustitución de efectos del juego.</p>
<p><a href="capturas/lanzables_blender_01_04_2026-11-30/muestrario.gif">Ver los cuatro animados</a> ·
<a href="capturas/lanzables_blender_01_04_2026-11-30/lamina.png">Lámina de poses</a></p>
<div class="grid">'''+''.join(cards)+'''</div>
<h2>Qué se ha preparado</h2><table><tr><th>Objeto</th><th>Blender</th><th>Montaje en Godot</th></tr>
<tr><td>01 · Bulbo de luz</td><td>Trayectoria, esfera y pequeños destellos. La esfera permanece fija tras aterrizar.</td><td>Halo suave de la referencia y luz cálida local. Sin movimiento orbital del núcleo.</td></tr>
<tr><td>02 · Resina</td><td>Parábola con gravedad, estallido pequeño, lenguas radiales y brasas.</td><td>La trayectoria lleva la bola de fuego existente. Material de estallido localizado, sin explosión grande ni temblor de cámara.</td></tr>
<tr><td>03 · Hielo</td><td>Siete cristales facetados de alturas diferentes, onda inicial y veinte fragmentos de rotura.</td><td>Material y paleta del hielo del juego, escarcha de borde irregular y fisuras antes de romperse.</td></tr>
<tr><td>04 · Fruto chispa</td><td>Bulbo, trazos quebrados, ramificaciones y clip breve de descarga.</td><td>Reutiliza RayoTrazos: hilo blanco, amarillo y halo azul, con ancho y brillo contenidos.</td></tr></table>
<h2>Audio de las muestras</h2><p>El hielo usa <b>oga_congelar_1.wav</b> al impactar y <b>hielo_quiebra.wav</b> al romperse,
las selecciones actuales de Sfx para hielo_impacto e hielo_quiebra, a −8 y −9 dB. No se extrae ni se utiliza el audio de los vídeos de referencia.
La resina usa elem_fuego.wav a −15 dB; la chispa usa oga_relampago_0.wav a −20 dB para esta muestra suave. La luz permanece silenciosa.
Los vídeos incluyen estas pistas; los GIF son mudos. Los niveles del catálogo del juego se conservan.</p>
<h2>Referencias revisadas</h2><p><a href="../output/referencias_lanzables_01_04_2026-11-30/referencia_1.png">Halo de luz (1154-37)</a> ·
<a href="../output/referencias_lanzables_01_04_2026-11-30/referencia_2.png">Hielo (1202-44)</a>.
Del hielo se toman aviso/escarcha, crecimiento y fragmentación; el tamaño se adapta a un lanzable pequeño.</p>
<p>Laboratorio: <b>laboratorios/LabBlenderLanzables0104.tscn</b>, F6. Espacio pausa; R reinicia; S activa el audio de hielo.
Los .blend contienen también cámara, suelo y luz para inspección. Solo se exporta el efecto al GLB.</p>
<p>Validación: cuatro clips importados, esfera fija tras aterrizar y ascenso/caída de la resina comprobados en Godot.
75 fotogramas y cuatro detalles, revisados visualmente. Los modelos editables y los GLB se generaron con Blender 5.2.2.</p>
<p><a href="VFX_REFERENCIAS_LANZABLES_2026-11-30.html">Humo y veneno aprobados; raíces pendientes</a> ·
<a href="VFX_LANZABLES_2026-11-30.html">Primer muestrario de doce lanzables</a></p></main></html>'''
(RAIZ/'docs/VFX_BLENDER_LANZABLES_01_04_2026-11-30.html').write_text(pagina,encoding='utf-8')
print('OK: cuatro GIF individuales, uno conjunto y galería con enlaces a Blender/GLB.')
