# Análisis de color del piloto de ruinas V2 (7/12/2026). Pablo: «quiero ver si los colores están armonizados».
# Lee las capturas de docs/capturas/piloto_ruinas_v2_2026-12-06/ (base, v1 = luz de la V1, piloto = paleta armonizada) y deja en <salida>:
#   · familias_<vista>_<modo>.png: la captura pintada por familias de color (piedra al sol, piedra a la sombra, verdes por matiz, madera, frío, otros)
#   · rueda_<modo>.png: rueda de matices de todas las vistas (ángulo = matiz, radio = saturación, punto = color real)
#   · color.json con las cifras, y index.html con todo y la galería base / V1 / armonizada con cortinilla.
# Uso: python herramientas/analisis_color_ruinas_v2.py <carpeta de salida>
import colorsys, io, json, math, os, sys
from PIL import Image, ImageDraw

ORIGEN = r'E:\magic-symbols\docs\capturas\piloto_ruinas_v2_2026-12-06'
TEX = r'E:\magic-symbols\arte\stylescape\texturas'
d = sys.argv[1]
os.makedirs(d, exist_ok=True)
MODOS = [('base', 'Base (luz de la mazmorra)'), ('v1', 'Luz de la V1'), ('piloto', 'Paleta armonizada')]
VISTAS = {'01_patio_entrada': 'Patio de armas, entrada', '02_patio_lienzo': 'Patio: lienzo suelto', '03_capilla_nave': 'Capilla: la nave',
          '04_capilla_altar': 'Capilla: el altar', '05_corredor_celdas': 'Corredor de la cárcel', '06_celda2_techo_caido': 'Celda 2, techo caído',
          '07_corredor_este': 'Corredor, al este', '08_claustro_galeria': 'Claustro: galería norte', '09_claustro_jardin': 'Claustro: el jardín',
          '10_torre': 'Torre derrumbada', '11_torre_balcon': 'Torre: escalera y balcón', '12_panoramica_patio_capilla': 'Panorámica patio y capilla (A1)',
          '13_panoramica_claustro': 'Panorámica del claustro (A1)', '14_panoramica_torre': 'Panorámica de la torre (A1)'}
# Familias: [clave, nombre, color plano del mapa]
FAM = [('luz', 'Piedra al sol', (232, 214, 180)), ('sombra', 'Piedra a la sombra', (92, 98, 122)), ('oliva', 'Verde oliva / musgo (H 50–85)', (150, 160, 40)),
       ('verde', 'Verde (H 85–130)', (70, 160, 60)), ('azulado', 'Verde azulado (H 130–170)', (40, 150, 120)), ('madera', 'Madera / naranja', (190, 110, 50)),
       ('frio', 'Azul / violeta', (70, 90, 200)), ('otros', 'Otros (rojo, rosa, muy oscuro)', (40, 40, 40))]


def familia(r, g, b):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    h *= 360
    if v < 0.10:
        return 'otros'
    if s >= 0.28 and 50 <= h < 85:
        return 'oliva'
    if s >= 0.22 and 85 <= h < 130:
        return 'verde'
    if s >= 0.22 and 130 <= h < 170:
        return 'azulado'
    if s >= 0.40 and (h < 45 or h >= 345) and v > 0.2:
        return 'madera'
    if s >= 0.18 and 180 <= h < 290:
        return 'frio' if v > 0.42 or s > 0.35 else 'sombra'
    if s < 0.40 and (h < 70 or h >= 290 or s < 0.12 or 170 <= h < 290):
        return 'luz' if v >= 0.48 else 'sombra'
    return 'otros'


PLANO = {k: c for k, _, c in FAM}
datos = {}
rueda = {m: [] for m, _ in MODOS}
for vista in VISTAS:
    for modo, _ in MODOS:
        ruta = os.path.join(ORIGEN, '%s_%s.png' % (vista, modo))
        if not os.path.exists(ruta):
            continue
        im = Image.open(ruta).convert('RGB')
        pq = im.resize((400, 225), Image.BOX)
        mapa = Image.new('RGB', pq.size)
        cuenta = {k: [0, 0, 0, 0] for k, _, _ in FAM}
        px = pq.load()
        mp = mapa.load()
        for y in range(pq.size[1]):
            for x in range(pq.size[0]):
                r, g, b = px[x, y]
                f = familia(r, g, b)
                c = cuenta[f]
                c[0] += 1; c[1] += r; c[2] += g; c[3] += b
                mp[x, y] = PLANO[f]
                if (x + y) % 3 == 0:
                    rueda[modo].append((r, g, b))
        mapa.save(os.path.join(d, 'familias_%s_%s.png' % (vista, modo)))
        n = pq.size[0] * pq.size[1]
        res = {}
        for k, c in cuenta.items():
            if c[0]:
                m = (c[1] / c[0], c[2] / c[0], c[3] / c[0])
                h, s, v = colorsys.rgb_to_hsv(*[x / 255 for x in m])
                res[k] = {'pct': round(100 * c[0] / n, 1), 'media': '#%02x%02x%02x' % tuple(int(x) for x in m), 'h': round(h * 360), 's': round(s, 2), 'v': round(v, 2)}
        datos['%s_%s' % (vista, modo)] = res
        im.save(os.path.join(d, '%s_%s.jpg' % (vista, modo)), quality=88)

# Rueda de matices por modo
for modo, nombre in MODOS:
    R = 260
    img = Image.new('RGB', (2 * R + 40, 2 * R + 40), (22, 24, 26))
    dr = ImageDraw.Draw(img)
    cx = cy = R + 20
    for s in (0.25, 0.5, 0.75, 1.0):
        dr.ellipse([cx - R * s, cy - R * s, cx + R * s, cy + R * s], outline=(60, 64, 68))
    for hh in range(0, 360, 30):
        a = math.radians(hh)
        dr.line([cx, cy, cx + R * math.cos(a), cy - R * math.sin(a)], fill=(50, 54, 58))
        rr, gg, bb = colorsys.hsv_to_rgb(hh / 360, 0.8, 0.9)
        dr.text((cx + (R + 8) * math.cos(a) - 6, cy - (R + 8) * math.sin(a) - 6), str(hh), fill=(int(rr * 255), int(gg * 255), int(bb * 255)))
    for (r, g, b) in rueda[modo][::2]:
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        a = h * 2 * math.pi
        x = cx + R * min(s, 1.0) * math.cos(a)
        y = cy - R * min(s, 1.0) * math.sin(a)
        img.putpixel((int(x), int(y)), (r, g, b))
    img.save(os.path.join(d, 'rueda_%s.png' % modo))

# Muestras de las texturas del pack (color medio)
tex = []
for f in ['T_StoneRuins_D', 'T_WallTrim_NoMoss_D', 'T_WallTrim_Dmg_D', 'T_RockyMoss_D', 'T_IvyLeaves_D', 'T_IvyBranch_01_D', 'T_Wood_D']:
    ruta = os.path.join(TEX, f + '.png')
    if os.path.exists(ruta):
        im = Image.open(ruta).convert('RGBA')
        im.thumbnail((128, 128))
        px = [p for p in im.getdata() if p[3] > 128]
        m = tuple(sum(p[i] for p in px) / len(px) for i in range(3))
        h, s, v = colorsys.rgb_to_hsv(*[x / 255 for x in m])
        tex.append({'tex': f, 'media': '#%02x%02x%02x' % tuple(int(x) for x in m), 'h': round(h * 360), 's': round(s, 2), 'v': round(v, 2)})

# Resumen por modo (media de las vistas)
resumen = {}
for modo, _ in MODOS:
    acc = {}
    nv = 0
    for vista in VISTAS:
        r = datos.get('%s_%s' % (vista, modo))
        if not r:
            continue
        nv += 1
        for k, x in r.items():
            a = acc.setdefault(k, [0.0, 0.0, 0.0, 0.0, 0])
            a[0] += x['pct']; a[1] += x['h'] * x['pct']; a[2] += x['s'] * x['pct']; a[3] += x['v'] * x['pct']; a[4] += 1
    resumen[modo] = {k: {'pct': round(a[0] / max(nv, 1), 1), 'h': round(a[1] / a[0]) if a[0] else 0, 's': round(a[2] / a[0], 2) if a[0] else 0,
                         'v': round(a[3] / a[0], 2) if a[0] else 0} for k, a in acc.items()}
json.dump({'vistas': datos, 'resumen': resumen, 'texturas': tex}, io.open(os.path.join(d, 'color.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


def muestra(hexa, txt=''):
    return '<span class="m" style="background:%s"></span>%s' % (hexa, txt)


def hsv_hex(h, s, v):
    r, g, b = colorsys.hsv_to_rgb(h / 360, s, v)
    return '#%02x%02x%02x' % (int(r * 255), int(g * 255), int(b * 255))


filas_res = ''
for k, nombre, plano in FAM:
    celdas = ''
    for modo, _ in MODOS:
        x = resumen[modo].get(k)
        celdas += '<td>%s</td>' % ((muestra(hsv_hex(x['h'], x['s'], x['v'])) + ' %.1f %% · H%d S%.2f V%.2f' % (x['pct'], x['h'], x['s'], x['v'])) if x else '—')
    filas_res += '<tr><td>%s %s</td>%s</tr>' % (muestra('#%02x%02x%02x' % plano), nombre, celdas)
filas_tex = ''.join('<tr><td>%s</td><td>%s</td><td>H%d S%.2f V%.2f</td></tr>' % (t['tex'], muestra(t['media'], ' ' + t['media']), t['h'], t['s'], t['v']) for t in tex)
bloques = []
for vista, titulo in VISTAS.items():
    if not os.path.exists(os.path.join(d, '%s_piloto.jpg' % vista)):
        continue
    bloques.append('''<section><h2>%s</h2>
<div class="tres"><div class="c" data-a="%s_base.jpg" data-b="%s_piloto.jpg"><img src="%s_piloto.jpg" alt="Paleta armonizada: %s"><div class="t"><img src="%s_base.jpg" alt="Base: %s"></div>
<span class="e i">Base</span><span class="e d">Armonizada</span><input type="range" min="0" max="100" value="50" aria-label="Cortinilla base / armonizada"></div>
<div class="lado"><figure><img src="%s_v1.jpg" alt="Luz de la V1: %s"><figcaption>Con la luz de la V1</figcaption></figure>
<figure><img src="familias_%s_piloto.png" alt="Familias de color, armonizada"><figcaption>Familias de color (armonizada)</figcaption></figure></div></div></section>'''
                   % (titulo, vista, vista, vista, titulo, vista, titulo, vista, titulo, vista))
leyenda = ' · '.join(muestra('#%02x%02x%02x' % c, ' ' + n) for _, n, c in FAM)
html = '''<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Piloto de ruinas V2 · la ciudadela y sus colores</title>
<style>
body{margin:0;background:#15181a;color:#e6e8e2;font:16px/1.5 system-ui,sans-serif}
main{max-width:1320px;margin:0 auto;padding:24px}
h1{font-size:24px;margin:0 0 4px}h2{font-size:17px;margin:30px 0 8px;font-weight:600}
p,li{color:#c0c6c0;max-width:980px}
.m{display:inline-block;width:14px;height:14px;border-radius:3px;vertical-align:-2px;border:1px solid #0006}
table{border-collapse:collapse;margin:8px 0 16px}td,th{border-bottom:1px solid #353d40;padding:5px 12px;text-align:left;font-size:14px;font-variant-numeric:tabular-nums}
.ruedas{display:flex;gap:14px;flex-wrap:wrap}.ruedas figure{margin:0;flex:1;min-width:280px}.ruedas img{width:100%%}
figcaption{font-size:13px;color:#9aa29a}
.tres{display:grid;grid-template-columns:2fr 1fr;gap:10px}.lado{display:flex;flex-direction:column;gap:8px}.lado figure{margin:0}.lado img{width:100%%;display:block;border-radius:4px}
.c{position:relative;overflow:hidden;border-radius:6px;--x:50%%}
.c img{display:block;width:100%%;height:auto}
.t{position:absolute;inset:0;clip-path:inset(0 calc(100%% - var(--x)) 0 0)}.t img{width:100%%;height:100%%}
.c::after{content:"";position:absolute;top:0;bottom:0;left:var(--x);width:2px;background:#fff;pointer-events:none}
.c input{position:absolute;inset:0;width:100%%;height:100%%;opacity:0;cursor:ew-resize;margin:0}
.e{position:absolute;top:10px;background:rgba(0,0,0,.6);padding:2px 10px;border-radius:4px;font-size:13px;pointer-events:none}.i{left:10px}.d{right:10px}
@media (max-width:900px){.tres{grid-template-columns:1fr}}
</style></head><body><main>
<h1>Piloto de ruinas V2 · la ciudadela y sus colores</h1>
<p>Un trozo de la Ciudadela de Gondemunde (patio, capilla, cárcel, claustro y torre) con las piezas del pack Stylescape: Ruins. Cada vista sale tres veces: la base (luz de
la mazmorra tal cual), con la luz de la V1 y con la paleta armonizada de la V2. Arrastra sobre la imagen grande: a la izquierda la base, a la derecha la armonizada.
Capturas del 7/12/2026 con la cámara A4; las tres panorámicas, con la A1. Para jugarlo: <code>E:\\magic-symbols\\tools\\probar_piloto_ruinas_v2.cmd</code>
(Ctrl+F1 base / piloto · Ctrl+F2 paleta armonizada / luz de la V1).</p>
<h2>Familias de color (media de las 14 vistas, % de pantalla y color medio)</h2>
<table><tr><th>Familia</th>''' + ''.join('<th>%s</th>' % n for _, n in MODOS) + '</tr>' + filas_res + '''</table>
<h2>Rueda de matices (ángulo = matiz, distancia al centro = saturación)</h2>
<div class="ruedas">''' + ''.join('<figure><img src="rueda_%s.png" alt="Rueda de matices: %s"><figcaption>%s</figcaption></figure>' % (m, n, n) for m, n in MODOS) + '''</div>
<h2>Las texturas del pack (color medio, sin luz)</h2>
<table><tr><th>Textura</th><th>Color medio</th><th>Matiz, saturación, valor</th></tr>''' + filas_tex + '''</table>
<p>Leyenda de los mapas de familias: ''' + leyenda + '''</p>
''' + '\n'.join(bloques) + '''
</main><script>
for (const c of document.querySelectorAll('.c')) { const r = c.querySelector('input'); r.addEventListener('input', () => c.style.setProperty('--x', r.value + '%')); }
</script></body></html>'''
io.open(os.path.join(d, 'index.html'), 'w', encoding='utf-8', newline='\n').write(html)
print(len(bloques), 'vistas')
for modo, _ in MODOS:
    print(modo, json.dumps(resumen[modo], ensure_ascii=False))
