# Plano de exploración del piloto V8: genera el mapa en letras y la imagen del plano. Uso: python plano_v8.py <carpeta de salida>
import io, sys, math, os, re
from PIL import Image, ImageDraw, ImageFont
N = 40
CAT = r'E:\magic-symbols\herramientas\generador_mapas\catalogo'
g = [['#'] * N for _ in range(N)]
def elipse(cx, cy, rx, ry, c='.'):
    for y in range(1, N - 1):
        for x in range(1, N - 1):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                g[y][x] = c
def paso(pts, ancho=1, c='.'):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i / n; y = y0 + (y1 - y0) * i / n
            for dy in range(ancho):
                for dx in range(ancho):
                    xx, yy = int(x) + dx, int(y) + dy
                    if 0 < xx < N - 1 and 0 < yy < N - 1:
                        g[yy][xx] = c
def rect(x0, y0, x1, y1, c='.'):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = c
# --- salas (x, y en casillas; norte arriba) ---
SALAS = [
    ('Claro de entrada', 12, 34, 5, 3.5, 'lavanda'),
    ('Pradera de la ribera', 15, 24.3, 7.5, 3.2, 'margaritas blancas'),
    ('Orilla norte', 18, 16.4, 7.5, 2.8, 'juncos y helecho'),
    ('Castro', 31, 29.5, 5.5, 4, 'ocre de otoño'),
    ('Hondonada del roble', 6, 13.5, 4, 3.6, 'luciérnagas'),
    ('Bocamina', 23, 35.2, 2.6, 2.2, 'farol'),
]
for s in SALAS:
    elipse(*s[1:5])
rect(13, 4, 24, 10)                      # terraza del santuario (nivel alto)
paso([(12, 31), (13, 29), (13, 27)], 1)  # paso del roble: estrecho y oscuro
paso([(14, 28), (15, 28)], 1)            # nido de setas (bolsillo)
paso([(22, 24), (25, 25), (27, 27)], 2)  # hacia el castro
paso([(11, 16), (9, 15)], 1)             # hacia la hondonada
paso([(16, 34), (21, 34)], 1)            # senda tapada a la bocamina
paso([(29, 8), (33, 8)], 1)              # arboleda del cristal: se entra por abajo, desde el mirador (la terraza está 2 niveles más alta)
paso([(33, 8), (33, 13)], 1)
paso([(17, 13), (17, 11)], 2)            # escalera
paso([(25, 16), (33, 14), (35, 15)], 2)  # mirador del recodo
# --- río: poza al oeste, cauce al centro, recodo al noreste ---
elipse(6, 20, 4.2, 2.8, '~')
rect(1, 19, 27, 21, '~')
paso([(27, 19), (30, 17)], 3, '~')
rect(30, 17, 38, 19, '~')
for y in (19, 20, 21):
    g[y][17] = 'b'                       # puente (una casilla, como el del piloto V7: sus estribos están hechos a esa medida)
for y in (17, 18, 19):
    g[y][34] = 'b'                       # vado de piedras del recodo
paso([(34, 20), (34, 27)], 1)            # del vado al castro: atajo
# --- puzles aceptados, estampados tal cual ---
PUZLES = [
    (1, 'pista_dos_piedras', 1, 24, 'Empujar · primer secreto, junto a la entrada'),
    (2, 'braseros_puerta', 23, 24, 'Fuego · abre el paso al castro'),
    (3, 'contrafuego', 26, 22, 'Fuego · setos y barril en el muro del castro'),
    (4, 'braseros_premio', 29, 30, 'Fuego · tres braseros de la casa castreña'),
    (5, 'barril_muro', 26, 9, 'Fuego · nicho tapiado en la roca, camino del mirador'),
    (6, 'rele_braseros', 20, 14, 'Fuego · vía de braseros junto al pie de la escalera'),
    (7, 'buscar_farol_movil', 1, 3, 'Fuego + buscar · el farol de la hondonada'),
    (8, 'cristal_receptor', 26, 2, 'Fuego · arboleda del cristal, sobre el mirador'),
    (9, 'vagoneta_pista', 21, 27, 'Empujar · vagoneta de la bocamina'),
]
huellas = []
piezas = []
for num, pid, px, py, nota in PUZLES:
    t = io.open(os.path.join(CAT, pid + '.txt'), encoding='utf-8').read().split('\n')
    filas = [l for l in t if l and not l.startswith(';')]
    for j, f in enumerate(filas):
        for i, ch in enumerate(f):
            g[py + j][px + i] = ch
    titulo = [l[9:] for l in t if l.startswith('; titulo ')][0]
    huellas.append((num, pid, titulo, px, py, max(len(f) for f in filas), len(filas), nota))
    piezas.append((pid, px, py, [l for l in t if re.match(r'; (\w+ )?(pieza|puzle) ', l)]))
for x in range(N):
    g[0][x] = g[N - 1][x] = '#'
for y in range(N):
    g[y][0] = g[y][N - 1] = '#'
g[35][12] = 'S'
for x, y in [(15, 6), (21, 6)]:
    g[y][x] = 'A'
for x, y in [(34, 29), (28, 31), (22, 16)]:
    g[y][x] = 'W'
TERRAZA = {(x, y) for x in range(13, 25) for y in range(4, 11)}
ESCALERA = {(x, y) for x in (17, 18) for y in (11, 12)}
# --- comprobación: todo lo abierto se alcanza desde S (el agua no se pisa; el puente sí) ---
vis = set(); cola = [(12, 35)]
while cola:
    x, y = cola.pop()
    if (x, y) in vis or g[y][x] in '#~T':
        continue
    vis.add((x, y))
    for v in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]:
        # a la terraza (2 niveles) solo se sube por la escalera
        if ((x, y) in TERRAZA) != (v in TERRAZA) and not ((x, y) in ESCALERA or v in ESCALERA):
            continue
        cola.append(v)
sueltas = [(x, y) for y in range(N) for x in range(N) if g[y][x] not in '#~T' and (x, y) not in vis]
print('casillas abiertas', len(vis), 'inalcanzables', len(sueltas), sueltas[:30])
abiertas = sum(1 for y in range(N) for x in range(N) if g[y][x] not in '#~')
print('abierto %d %%, masa %d %%, agua %d %%' % (100 * abiertas // (N * N), 100 * sum(r.count('#') for r in g) // (N * N), 100 * sum(r.count('~') for r in g) // (N * N)))

# --- nivel del juego: las letras y las piezas de cada plantilla, trasladadas como hace el generador (generador_mazmorra.gd, _linea_de_catalogo) ---
NV = 'pilotoartev8'
def linea_catalogo(l, lineas, px, py, inst, tw, th):
    t = l[1:].strip().replace('$NIVEL', NV).replace('$ID', inst).replace('$XC', str((tw - 1) // 2)).replace('$X1', str(tw - 1)).replace('$Y1', str(th - 1)).replace('$MODELO', '')
    partes = t.split()
    locales = [o[1:].split()[1] for o in lineas if len(o[1:].split()) >= 2]
    es_pieza = partes[0] == 'pieza' and len(partes) >= 5
    if es_pieza:
        partes[3] = str(int(partes[3]) + px); partes[4] = str(int(partes[4]) + py)
    for i in range(5 if es_pieza else 2, len(partes)):
        if '=' not in partes[i]:
            continue
        k, v = partes[i].split('=', 1)
        if k in ('celdas', 'de', 'sala', 'en', 'camino', 'canal', 'bloque', 'rieles', 'ruta', 'enlaces') or 'casilla(' in v:
            v = re.sub(r'(\d+),(\d+)', lambda m: '%d,%d' % (int(m.group(1)) + px, int(m.group(2)) + py), v)
        for ident in locales:
            v = re.sub(r'(?<![A-Za-z0-9_.])' + re.escape(ident) + r'(?![A-Za-z0-9_])', inst + '_' + ident, v)
        partes[i] = k + '=' + v
    partes[1] = inst + '_' + partes[1]
    return '; ' + ' '.join(partes)
# Los puzles de tipo «salida» dan una señal pensada para abrir una barrera. Aquí no hay barreras: la señal hace aparecer un cofre.
PREMIOS = {'braseros_puerta': ('luces.todos', 1, 0), 'rele_braseros': ('luces.todos', 4, 1), 'cristal_receptor': ('receptor.activado', 5, 3), 'vagoneta_pista': ('placa.pulsado', 1, 7)}
salida_piezas = []
for (num, pid, titulo, px, py, w, h, nota), (_, _, _, lineas) in zip(huellas, piezas):
    inst = 'cat%d' % num
    salida_piezas.append(';   · n.º %d: %s (%s) en %d,%d' % (num, titulo, pid, px, py))
    lineas = [l for l in lineas if re.match(r'; (pieza|puzle) ', l)]
    for l in lineas:
        salida_piezas.append(linea_catalogo(l, lineas, px, py, inst, w, h))
    if pid in PREMIOS:
        senal, cx, cy = PREMIOS[pid]
        salida_piezas.append('; puzle %s_premiado cuando=%s_%s hace=flag.poner(%s.%s.hecho)' % (inst, inst, senal, NV, inst))
        salida_piezas.append('; pieza %s_premio cofre %d %d aparece_si=flag.%s.%s.hecho abierto=%s.%s.cofre da=oro:40' % (inst, px + cx, py + cy, NV, inst, NV, inst))
        assert g[py + cy][px + cx] == '.', (pid, px + cx, py + cy, g[py + cy][px + cx])
if len(sys.argv) > 2:
    cab = ['; PILOTO DE ARTE V8 (5/12/2026). Mapa de 40 × 40 del plano de exploración aprobado por Pablo. NO editar a mano: lo escribe herramientas/piloto_v8/plano_v8.py.',
           '; Escena: laboratorios/piloto_v8/PilotoArteV8.tscn. Seis salas separadas por masa de bosque, río con poza y recodo, puente (x 17) y vado (x 34).',
           ';   La terraza (x 13-24, y 4-10, nivel 2) y la escalera (x 17-18, y 11-12) NO van en letras: las monta lab_camara_perspectiva_3d.gd (ESCENARIOS).',
           ';   Nueve puzles aceptados del catálogo del generador, estampados tal cual; sus piezas van abajo con el prefijo cat<n>.',
           '; # pared · . suelo · ~ agua · b puente · S inicio · A goblin arquero · W goblin guerrero · T brasero · z seto seco', '']
    io.open(sys.argv[2], 'w', encoding='utf-8', newline='\n').write('\n'.join(cab) + '\n' + '\n'.join(''.join(r) for r in g) + '\n;\n' + '\n'.join(salida_piezas) + '\n')
    print('nivel escrito en', sys.argv[2], '·', len(salida_piezas), 'líneas de piezas')
out = sys.argv[1]
io.open(os.path.join(out, 'PilotoArteV8_borrador.txt'), 'w', encoding='utf-8', newline='\n').write('\n'.join(''.join(r) for r in g) + '\n')
# --- imagen ---
C = 22; W = N * C; PANEL = 600
img = Image.new('RGB', (W + PANEL, W + 110), (24, 26, 30))
d = ImageDraw.Draw(img)
def fuente(t, negrita=False):
    try:
        return ImageFont.truetype('arialbd.ttf' if negrita else 'arial.ttf', t)
    except Exception:
        return ImageFont.load_default()
F = fuente(13); FB = fuente(14, True); FT = fuente(20, True); FS = fuente(11)
COL = {'#': (30, 62, 38), '.': (150, 190, 96), '~': (58, 150, 196), 'b': (196, 170, 120), 'S': (150, 190, 96), 'T': (150, 190, 96), 'z': (150, 190, 96)}
Y0 = 44
for y in range(N):
    for x in range(N):
        ch = g[y][x]
        c = COL.get(ch, (150, 190, 96))
        if ch == '#':
            k = (x * 7 + y * 13) % 5
            c = (30 + k * 3, 62 + k * 5, 38 + k * 2)
        d.rectangle([x * C, Y0 + y * C, x * C + C - 1, Y0 + y * C + C - 1], fill=c)
        if ch == 'T':
            d.ellipse([x * C + 5, Y0 + y * C + 5, x * C + C - 6, Y0 + y * C + C - 6], fill=(240, 120, 40))
        if ch == 'z':
            d.rectangle([x * C + 5, Y0 + y * C + 5, x * C + C - 6, Y0 + y * C + C - 6], fill=(170, 140, 80))
def cen(x, y):
    return (x * C + C // 2, Y0 + y * C + C // 2)
# terraza
d.rectangle([13 * C, Y0 + 4 * C, 25 * C - 1, Y0 + 11 * C - 1], outline=(235, 215, 150), width=3)
d.text((13 * C + 6, Y0 + 4 * C + 4), 'TERRAZA DEL SANTUARIO (alta)', font=FB, fill=(250, 240, 200))
# sendero principal
SENDA = [(12, 35), (12, 31), (13, 27), (15, 24), (16.5, 22), (16.5, 18), (17.5, 14), (17.5, 11), (17.5, 7)]
d.line([cen(*p) for p in SENDA], fill=(214, 180, 120), width=6, joint='curve')
for ramal in ([(15, 24), (22, 24.5), (26, 26), (31, 29)], [(17.5, 16), (12, 16), (9, 15), (6, 13)], [(17.5, 16), (25, 16), (33, 14.5)], [(34, 16), (34, 24), (33, 27)]):
    d.line([cen(*p) for p in ramal], fill=(200, 172, 124), width=3, joint='curve')
# nombres de sala
for nombre, cx, cy, rx, ry, acento in SALAS:
    lx, ly = {'Pradera de la ribera': (10.2, 23.3), 'Castro': (26.6, 28.3), 'Orilla norte': (11.6, 17.2)}.get(nombre, (cx - rx * 0.75, cy - 0.4))
    d.text(cen(lx, ly), nombre, font=FB, fill=(20, 40, 20))
    d.text(cen(lx, ly + 0.75), 'acento: ' + acento, font=FS, fill=(40, 70, 40))
d.text(cen(14.2, 29.3), 'paso del roble', font=FS, fill=(230, 240, 220))
# puzles
for num, pid, titulo, px, py, w, h, nota in huellas:
    d.rectangle([px * C, Y0 + py * C, (px + w) * C - 1, Y0 + (py + h) * C - 1], outline=(255, 150, 40), width=3)
    d.ellipse([px * C - 11, Y0 + py * C - 11, px * C + 13, Y0 + py * C + 13], fill=(255, 150, 40))
    d.text((px * C - 4 if num < 10 else px * C - 8, Y0 + py * C - 8), str(num), font=FB, fill=(20, 20, 20))
# hitos, rincones, enemigos
HITOS = [('A', 17.5, 6.5, 'Columna de luz del santuario'), ('B', 5, 11.5, 'Roble gigante de la hondonada'), ('C', 31, 28, 'Humo y brasas del castro'), ('D', 15, 24.5, 'Menhir alto de la pradera'), ('E', 33, 14, 'Mirador del recodo (roca alta)')]
for letra, x, y, _ in HITOS:
    cx, cy = cen(x, y)
    pts = []
    for i in range(10):
        r = 13 if i % 2 == 0 else 6
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d.polygon(pts, fill=(255, 225, 70), outline=(60, 50, 0))
    d.text((cx - 4, cy - 7), letra, font=FB, fill=(40, 30, 0))
RINCONES = [('a', 6, 20, 'Roca de la poza: cofre (el que ya existe)'), ('b', 15, 28, 'Nido de setas luminosas en el paso del roble'), ('c', 36, 15, 'Repisa tras el mirador: fragmento de savia'), ('d', 3, 15, 'Hueco del roble: nota coleccionable'), ('e', 20, 16, 'Petroglifo medio tapado por helechos')]
for letra, x, y, _ in RINCONES:
    cx, cy = cen(x, y)
    d.polygon([(cx, cy - 11), (cx + 11, cy), (cx, cy + 11), (cx - 11, cy)], fill=(190, 120, 230), outline=(40, 10, 60))
    d.text((cx - 3, cy - 7), letra, font=FB, fill=(30, 0, 50))
for x, y in [(15, 6), (21, 6), (34, 29), (28, 31), (22, 16)]:
    cx, cy = cen(x, y)
    d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=(220, 50, 50), outline=(60, 0, 0))
cx, cy = cen(12, 35)
d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(255, 255, 255), outline=(0, 0, 0))
d.text((cx - 4, cy - 7), 'S', font=FB, fill=(0, 0, 0))
# ganchos: desde dónde se ve qué (línea de puntos)
def puntos(a, b):
    (x0, y0), (x1, y1) = cen(*a), cen(*b)
    n = int(math.hypot(x1 - x0, y1 - y0) / 9)
    for i in range(0, n, 2):
        d.line([(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n), (x0 + (x1 - x0) * (i + 1) / n, y0 + (y1 - y0) * (i + 1) / n)], fill=(255, 240, 150), width=2)
for a, b in [((12, 33), (17.5, 6.5)), ((15, 24), (31, 28)), ((15, 24), (5, 11.5)), ((18, 16), (33, 14)), ((31, 31), (36, 15))]:
    puntos(a, b)
d.text((8, 10), 'PILOTO V8 · PLANO DE EXPLORACIÓN (borrador, 40 × 40 casillas, norte arriba)', font=FT, fill=(240, 240, 240))
# panel
x0 = W + 18; y = 14
def linea(t, f=F, c=(225, 225, 225), salto=19):
    global y
    d.text((x0, y), t, font=f, fill=c); y += salto
linea('Leyenda', FT, salto=30)
for col, t in [((30, 62, 38), 'Masa densa de bosque o roca: tapa la vista'), ((150, 190, 96), 'Claro o paso abierto'), ((58, 150, 196), 'Agua (no se toca; solo la ribera)'), ((196, 170, 120), 'Puente y vado'), ((214, 180, 120), 'Sendero principal y ramales')]:
    d.rectangle([x0, y + 2, x0 + 16, y + 14], fill=col); d.text((x0 + 24, y), t, font=F, fill=(225, 225, 225)); y += 19
linea('●  enemigo   ·····  gancho: desde aquí se ve aquello', F, (225, 225, 225), 26)
linea('Hitos (se ven desde lejos)', FB, (255, 225, 70), 22)
for letra, _, _, t in HITOS:
    linea('%s  %s' % (letra, t))
y += 8
linea('Puzles aceptados, repartidos', FB, (255, 150, 40), 22)
for num, pid, titulo, px, py, w, h, nota in huellas:
    linea('%d  %s' % (num, titulo), FB, (240, 240, 240), 17)
    linea('    %s' % nota, FS, (190, 190, 190), 19)
y += 6
linea('Rincones fuera del camino', FB, (190, 120, 230), 22)
for letra, _, _, t in RINCONES:
    linea('%s  %s' % (letra, t))
y += 8
linea('Cómo se recorre', FB, (240, 240, 240), 22)
for t in ['Entrada pequeña y luminosa; al fondo, sobre los árboles,', 'la columna de luz del santuario (A).', 'Paso del roble: estrecho y oscuro. Se abre a la pradera,', 'donde por primera vez se ve el río, el menhir (D) y el', 'humo del castro (C).', 'Tres caminos: puente y santuario; castro al este;', 'hondonada del roble al oeste, tras la orilla norte.', 'El vado del recodo cierra el circuito castro ↔ mirador.', 'Los puzles 1, 5, 8 y 9 no están en ningún camino:', 'se encuentran por curiosidad.']:
    linea(t, F, (205, 205, 205), 17)
img.save(os.path.join(out, 'plano_v8_borrador.png'))