# Planos de exploración de la V8 en otros dos biomas (cueva y ruinas): mismo concepto que plano_v8.py (salas, hitos que se ven de lejos,
# rincones fuera del camino y los puzles aceptados repartidos). Genera el mapa en letras y la imagen de cada uno.
# Uso: python planos_cueva_ruinas.py <carpeta de salida>
# Letras: # masa · . suelo · ~ agua · b paso sobre el agua · T brasero · z seto · r reja (se ve a través, no se pasa) · S inicio
import io, sys, math, os, re
from PIL import Image, ImageDraw, ImageFont
CAT = r'E:\magic-symbols\herramientas\generador_mapas\catalogo'
N = 40


class Plano:
    def __init__(self):
        self.g = [['#'] * N for _ in range(N)]
        self.huellas = []
        self.piezas = []

    def elipse(self, cx, cy, rx, ry, c='.'):
        for y in range(1, N - 1):
            for x in range(1, N - 1):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    self.g[y][x] = c

    def rect(self, x0, y0, x1, y1, c='.'):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.g[y][x] = c

    def paso(self, pts, ancho=1, c='.'):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
            for i in range(n + 1):
                x = x0 + (x1 - x0) * i / n; y = y0 + (y1 - y0) * i / n
                for dy in range(ancho):
                    for dx in range(ancho):
                        xx, yy = int(x) + dx, int(y) + dy
                        if 0 < xx < N - 1 and 0 < yy < N - 1:
                            self.g[yy][xx] = c

    def pon(self, celdas, c='.'):
        for x, y in celdas:
            self.g[y][x] = c

    def puzle(self, num, pid, px, py, nota):
        t = io.open(os.path.join(CAT, pid + '.txt'), encoding='utf-8').read().split('\n')
        filas = [l for l in t if l and not l.startswith(';')]
        for j, f in enumerate(filas):
            for i, ch in enumerate(f):
                self.g[py + j][px + i] = ch
        titulo = [l[9:] for l in t if l.startswith('; titulo ')][0]
        self.huellas.append((num, pid, titulo, px, py, max(len(f) for f in filas), len(filas), nota))
        self.piezas.append((pid, px, py, [l for l in t if re.match(r'; (\w+ )?(pieza|puzle) ', l)]))

    def comprobar(self, inicio, exentas=()):
        g = self.g
        for i in range(N):
            g[0][i] = g[N - 1][i] = g[i][0] = g[i][N - 1] = '#'
        g[inicio[1]][inicio[0]] = 'S'
        vis = set(); cola = [inicio]
        while cola:
            x, y = cola.pop()
            if (x, y) in vis or g[y][x] in '#~Tr':
                continue
            vis.add((x, y))
            cola += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
        sueltas = [(x, y) for y in range(N) for x in range(N) if g[y][x] not in '#~Tr' and (x, y) not in vis and (x, y) not in exentas]
        ab = sum(1 for r in g for ch in r if ch not in '#~')
        return len(vis), sueltas, 100 * ab // (N * N), 100 * sum(r.count('#') for r in g) // (N * N), 100 * sum(r.count('~') for r in g) // (N * N)


def fuente(t, negrita=False):
    try:
        return ImageFont.truetype('arialbd.ttf' if negrita else 'arial.ttf', t)
    except Exception:
        return ImageFont.load_default()


F = fuente(13); FB = fuente(14, True); FT = fuente(20, True); FS = fuente(11)
C = 22; W = N * C; PANEL = 600; Y0 = 44


def cen(x, y):
    return (x * C + C // 2, Y0 + y * C + C // 2)


def dibujar(p, d_, ruta):
    g = p.g
    pal = d_['paleta']
    img = Image.new('RGB', (W + PANEL, W + 110), (24, 26, 30))
    d = ImageDraw.Draw(img)
    for y in range(N):
        for x in range(N):
            ch = g[y][x]
            c = pal.get(ch, pal['.'])
            if ch == '#':
                k = (x * 7 + y * 13) % 5
                c = tuple(v + k * 3 for v in pal['#'])
            if (x, y) in d_.get('cielo', ()):
                c = pal['cielo']
            d.rectangle([x * C, Y0 + y * C, x * C + C - 1, Y0 + y * C + C - 1], fill=c)
            if ch == 'T':
                d.ellipse([x * C + 5, Y0 + y * C + 5, x * C + C - 6, Y0 + y * C + C - 6], fill=(240, 120, 40))
            if ch == 'z':
                d.rectangle([x * C + 5, Y0 + y * C + 5, x * C + C - 6, Y0 + y * C + C - 6], fill=(110, 140, 70))
            if ch == 'r':
                for k in (5, 10, 15):
                    d.line([(x * C + k, Y0 + y * C + 2), (x * C + k, Y0 + y * C + C - 3)], fill=(230, 230, 230), width=2)
    for (x0, y0, x1, y1, texto) in d_.get('marcos', []):
        d.rectangle([x0 * C, Y0 + y0 * C, (x1 + 1) * C - 1, Y0 + (y1 + 1) * C - 1], outline=(235, 215, 150), width=3)
        d.text((x0 * C + 5, Y0 + y0 * C + 4), texto, font=FS, fill=(250, 240, 200))
    d.line([cen(*q) for q in d_['senda']], fill=pal['senda'], width=6, joint='curve')
    for ramal in d_['ramales']:
        d.line([cen(*q) for q in ramal], fill=pal['senda'], width=3, joint='curve')
    for nombre, lx, ly, acento in d_['salas']:
        d.text(cen(lx, ly), nombre, font=FB, fill=pal['tinta'], stroke_width=2, stroke_fill=pal['.'])
        d.text(cen(lx, ly + 0.75), 'acento: ' + acento, font=FS, fill=pal['tinta'], stroke_width=2, stroke_fill=pal['.'])
    for num, pid, titulo, px, py, w, h, nota in p.huellas:
        d.rectangle([px * C, Y0 + py * C, (px + w) * C - 1, Y0 + (py + h) * C - 1], outline=(255, 150, 40), width=3)
        d.ellipse([px * C - 11, Y0 + py * C - 11, px * C + 13, Y0 + py * C + 13], fill=(255, 150, 40))
        d.text((px * C - 4, Y0 + py * C - 8), str(num), font=FB, fill=(20, 20, 20))
    for letra, x, y, _ in d_['hitos']:
        cx, cy = cen(x, y)
        pts = []
        for i in range(10):
            r = 13 if i % 2 == 0 else 6
            a = -math.pi / 2 + i * math.pi / 5
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        d.polygon(pts, fill=(255, 225, 70), outline=(60, 50, 0))
        d.text((cx - 4, cy - 7), letra, font=FB, fill=(40, 30, 0))
    for letra, x, y, _ in d_['rincones']:
        cx, cy = cen(x, y)
        d.polygon([(cx, cy - 11), (cx + 11, cy), (cx, cy + 11), (cx - 11, cy)], fill=(190, 120, 230), outline=(40, 10, 60))
        d.text((cx - 3, cy - 7), letra, font=FB, fill=(30, 0, 50))
    for x, y in d_['enemigos']:
        cx, cy = cen(x, y)
        d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=(220, 50, 50), outline=(60, 0, 0))
    cx, cy = cen(*d_['inicio'])
    d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(255, 255, 255), outline=(0, 0, 0))
    d.text((cx - 4, cy - 7), 'S', font=FB, fill=(0, 0, 0))
    for a, b in d_['ganchos']:
        (x0, y0), (x1, y1) = cen(*a), cen(*b)
        n = max(2, int(math.hypot(x1 - x0, y1 - y0) / 9))
        for i in range(0, n, 2):
            d.line([(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n), (x0 + (x1 - x0) * (i + 1) / n, y0 + (y1 - y0) * (i + 1) / n)], fill=(255, 240, 150), width=2)
    d.text((8, 10), d_['titulo'], font=FT, fill=(240, 240, 240))
    x0 = W + 18
    yy = [14]

    def linea(t, f=F, c=(225, 225, 225), salto=19):
        d.text((x0, yy[0]), t, font=f, fill=c); yy[0] += salto
    linea('Leyenda', FT, salto=30)
    for col, t in d_['leyenda']:
        d.rectangle([x0, yy[0] + 2, x0 + 16, yy[0] + 14], fill=col); d.text((x0 + 24, yy[0]), t, font=F, fill=(225, 225, 225)); yy[0] += 19
    linea('●  enemigo   ·····  gancho: desde aquí se ve aquello', F, (225, 225, 225), 26)
    linea('Hitos (se ven desde lejos)', FB, (255, 225, 70), 22)
    for letra, _, _, t in d_['hitos']:
        linea('%s  %s' % (letra, t))
    yy[0] += 8
    linea('Puzles aceptados, repartidos', FB, (255, 150, 40), 22)
    for num, pid, titulo, px, py, w, h, nota in p.huellas:
        linea('%d  %s' % (num, titulo), FB, (240, 240, 240), 17)
        linea('    %s' % nota, FS, (190, 190, 190), 19)
    yy[0] += 6
    linea('Rincones fuera del camino', FB, (190, 120, 230), 22)
    for letra, _, _, t in d_['rincones']:
        linea('%s  %s' % (letra, t))
    yy[0] += 8
    linea('Cómo se recorre', FB, (240, 240, 240), 22)
    for t in d_['recorrido']:
        linea(t, F, (205, 205, 205), 17)
    img.save(ruta)


# ============================================================ CUEVA
def cueva():
    p = Plano()
    # El lago ocupa el centro: el agua no tapa la vista, así que todo lo que brilla se ve de orilla a orilla sin poder cruzar.
    p.elipse(20, 19, 9, 6)                         # orilla (anillo)
    p.elipse(20, 19, 7, 4.5, '~')                  # lago turquesa
    p.elipse(9, 35, 4, 2.8)                        # boca de la cueva
    p.elipse(7, 24, 4, 3)                          # campamento minero
    p.elipse(20, 9, 5, 2.6)                        # sala del gran cristal
    p.elipse(33, 17, 4, 4)                         # pozo de luz
    p.elipse(32, 7, 3.5, 2.5)                      # cascada
    p.elipse(33.5, 6, 1.8, 1.2, '~')               # poza de la cascada
    p.rect(13, 31, 36, 33)                         # galería de las vagonetas
    p.paso([(8, 32), (7, 27)], 2)                  # boca -> campamento
    p.paso([(10, 23), (11, 20)], 2)                # campamento -> orilla oeste
    p.paso([(12, 34), (13, 32)], 2)                # boca -> galería
    p.paso([(20, 13), (20, 10)], 2)                # orilla norte -> gran cristal
    p.paso([(28, 19), (30, 18)], 2)                # orilla este -> pozo de luz
    p.paso([(25, 8), (29, 7)], 1)                  # gran cristal -> cascada
    p.paso([(33, 9), (33, 13)], 1)                 # cascada -> pozo de luz (cierra el circuito)
    p.puzle(1, 'vagoneta_pista', 14, 25, 'Empujar · primer ramal de la galería')
    p.puzle(2, 'vagoneta_boton', 26, 22, 'Mecanismo · abre el atajo de la galería a la orilla')
    p.puzle(3, 'vagoneta_aguja', 32, 22, 'Mecanismo · fondo de la galería, bajo el pozo de luz')
    p.puzle(4, 'braseros_puerta', 19, 11, 'Fuego · umbral de la sala del gran cristal')
    p.puzle(5, 'cristal_receptor', 17, 1, 'Fuego · el corazón del cristal, tras la sala')
    p.puzle(6, 'rele_braseros', 4, 23, 'Fuego · faroles del campamento minero')
    p.puzle(7, 'barril_muro', 4, 15, 'Fuego · veta tapiada sobre el campamento')
    p.puzle(8, 'pista_dos_piedras', 5, 6, 'Empujar · galería vieja al noroeste del lago')
    p.puzle(9, 'braseros_premio', 31, 17, 'Fuego · tres braseros al pie del árbol')
    p.paso([(28, 21), (27, 21)], 1)                # salida del atajo a la orilla
    p.paso([(15, 12), (15, 14)], 1)                # galería vieja -> orilla
    p.pon([(20, 19), (21, 19)])                    # islote del lago (se ve; se llega tendiendo suelo con tierra)
    d = {
        'titulo': 'PILOTO V8 · CUEVA · PLANO DE EXPLORACIÓN (borrador, 40 × 40, norte arriba)',
        'paleta': {'#': (44, 42, 58), '.': (168, 170, 178), '~': (40, 190, 190), 'b': (196, 170, 120), 'senda': (226, 190, 120), 'tinta': (20, 22, 40), 'tinta2': (50, 55, 80), 'cielo': (225, 225, 190)},
        'cielo': {(x, y) for x in range(31, 36) for y in range(13, 16) if ((x + 0.5 - 33) / 2.6) ** 2 + ((y + 0.5 - 14.6) / 1.6) ** 2 <= 1},
        'inicio': (9, 36),
        'senda': [(9, 36), (8, 32), (7.5, 27), (8, 25.5), (10.5, 22), (11.3, 19.5), (12.5, 16), (15, 14), (20.5, 13.5), (20.5, 12), (20.5, 9)],
        'ramales': [[(11, 34.5), (13.5, 32), (35, 32)], [(21, 13.5), (26, 15), (28.5, 18.5), (31, 18.5)], [(24, 8.5), (29, 7), (31, 8)], [(33, 9), (33, 13)], [(28, 30), (28, 22), (27, 21)]],
        'salas': [('Boca de la cueva', 10.6, 36.6, 'luz de día a la espalda'), ('Campamento minero', 1.2, 26.6, 'faroles cálidos'), ('Lago turquesa', 17.3, 20.6, 'agua con brillo propio'),
                  ('Gran cristal', 15.6, 8.6, 'cristales fríos'), ('Pozo de luz', 31.6, 20.1, 'árbol y raíces'), ('Cascada', 25.6, 4.4, 'musgo y niebla'), ('Galería de las vagonetas', 19, 31.3, 'raíles y puntales')],
        'hitos': [('A', 20, 9, 'Gran cristal: se ve desde la orilla sur, lago por medio'), ('B', 33, 14.5, 'Pozo de luz: rayo de sol y un árbol dentro de la cueva'), ('C', 20.5, 19, 'Islote del lago, con un cofre a la vista'),
                  ('D', 8, 26, 'Fogón del campamento: la única luz cálida'), ('E', 33.5, 5.2, 'Cascada: se oye antes de verse')],
        'rincones': [('a', 6, 16, 'Veta tapiada: fragmento de savia'), ('b', 35, 8, 'Nicho tras la cortina de agua: cofre'), ('c', 12, 36, 'Grieta de setas luminosas junto a la boca'),
                     ('d', 36, 32, 'Vagoneta volcada al fondo de la galería: nota'), ('e', 36, 18, 'Raíces del pozo de luz: petroglifo')],
        'enemigos': [(22, 9), (14, 22), (25, 14), (31, 19), (22, 32)],
        'ganchos': [((9, 34), (8, 26)), ((20, 24), (20, 9)), ((12, 19), (33, 14.5)), ((20, 14), (20.5, 19)), ((24, 8), (33.5, 5.2)), ((28, 31), (27, 21))],
        'leyenda': [((44, 42, 58), 'Roca: tapa la vista'), ((168, 170, 178), 'Suelo claro (más claro que los muros)'), ((40, 190, 190), 'Agua con brillo: se ve a través, no se cruza'), ((225, 225, 190), 'Claraboya: luz de día'), ((226, 190, 120), 'Recorrido principal y ramales')],
        'recorrido': ['La boca es pequeña; al fondo del túnel brilla el fogón (D).', 'Del campamento se sale a la orilla: de golpe, el lago, el', 'islote con su cofre (C) y, al otro lado, el gran cristal (A)', 'y el rayo del pozo de luz (B). Se ve todo; no se cruza.',
                      'Hay que rodear: por el norte al cristal, por el este al pozo.', 'La cascada (E) une cristal y pozo y cierra el circuito.', 'La galería de las vagonetas es el desvío largo: el puzle 2', 'abre un atajo de vuelta a la orilla.',
                      'Los puzles 5, 7 y 8 no están en ningún camino.', 'El islote pide tender suelo con tierra (queda fuera del', 'recorrido comprobado).'],
    }
    return p, d, 'Cueva', {(20, 19), (21, 19)}


# ============================================================ RUINAS
def ruinas():
    p = Plano()
    # Cárcel sumicia de Gondemunde: pazo con patio central. Muros de una casilla; el patio se ve por rejas antes de poder entrar.
    p.rect(17, 37, 22, 38)                         # atrio ante el portón
    p.rect(9, 35, 30, 36, '~')                     # foso
    p.rect(19, 35, 20, 36, 'b')                    # puente del portón
    p.rect(14, 29, 25, 33)                         # vestíbulo
    p.pon([(19, 34), (20, 34), (19, 28)])          # portón y puerta al claustro
    p.rect(10, 26, 29, 27)                         # corredor sur
    p.rect(10, 12, 11, 31)                         # corredor oeste (el de las celdas)
    p.rect(28, 12, 29, 27)                         # corredor este
    p.rect(10, 12, 29, 13)                         # corredor norte
    p.rect(13, 15, 26, 24)                         # patio del pozo
    p.rect(22, 20, 23, 21, '~')                    # el pozo
    p.pon([(19, 25), (20, 25), (12, 22), (27, 18)], 'r')   # rejas: el patio se ve desde tres corredores
    p.pon([(20, 28)], 'r')
    for y0 in (12, 16, 20, 24):                    # cuatro celdas abiertas
        p.rect(4, y0, 8, y0 + 2)
        p.pon([(9, y0 + 1)])
    p.rect(31, 11, 37, 17)                         # archivo
    p.rect(31, 20, 37, 26)                         # sala del alcaide
    p.pon([(30, 14), (30, 23)])
    p.puzle(1, 'rele_braseros', 16, 31, 'Fuego · antorchas del vestíbulo')
    p.puzle(2, 'pista_dos_piedras', 10, 5, 'Empujar · dos nichos del corredor norte')
    p.puzle(3, 'braseros_puerta', 21, 12, 'Fuego · puerta del símbolo invertido: abre el patio')
    p.puzle(4, 'contrafuego', 13, 15, 'Fuego · hiedra y barril en el patio')
    p.puzle(5, 'braseros_premio', 32, 21, 'Fuego · sala del alcaide')
    p.puzle(6, 'cristal_receptor', 31, 5, 'Fuego · cámara sellada tras el archivo')
    p.puzle(7, 'barril_muro', 4, 27, 'Fuego · quinta celda: se entra volando el muro por detrás')
    p.pon([(22, 14)])                              # puerta del patio (norte)
    p.rect(5, 33, 11, 33)                          # pasadizo de servicio tras las celdas
    p.pon([(10, 32), (11, 32)])
    p.pon([(9, 29)], 'r')                          # reja de la quinta celda (cerradura atascada)
    p.pon([(8, 29), (7, 29)])
    d = {
        'titulo': 'PILOTO V8 · RUINAS · PLANO DE EXPLORACIÓN (borrador, 40 × 40, norte arriba)',
        'paleta': {'#': (52, 48, 44), '.': (196, 184, 150), '~': (58, 140, 170), 'b': (150, 120, 84), 'r': (120, 112, 96), 'senda': (240, 214, 150), 'tinta': (40, 30, 16), 'tinta2': (80, 64, 40), 'cielo': (160, 196, 110)},
        'cielo': {(x, y) for x in range(13, 27) for y in range(15, 25)},
        'marcos': [(23, 2, 28, 8, 'TORRE DA HEDRA (prohibida)')],
        'inicio': (19, 38),
        'senda': [(19.5, 38), (19.5, 34), (19, 30), (19, 27), (11, 26.5), (10.5, 13), (16, 12.5), (22, 13), (22, 15), (21, 19)],
        'ramales': [[(19, 27), (28.5, 26.5), (28.5, 13), (22, 12.5)], [(28.5, 14), (34, 14), (34, 11)], [(28.5, 23), (34, 23)], [(10.5, 31), (10.5, 33), (6, 33), (6, 28)]],
        'salas': [('Vestíbulo', 21.4, 29.2, 'antorchas'), ('Patio del pozo', 20.3, 22.6, 'cielo abierto y hierba'), ('Corredor de las celdas', 1.2, 9.6, 'franjas de luz'),
                  ('Archivo', 31.2, 15.2, 'legajos y polvo'), ('Sala del alcaide', 31.2, 25.2, 'estandarte'), ('Portón y foso', 23.3, 37.2, 'adamantio negro')],
        'hitos': [('A', 20, 19, 'Árbol joven de Giamonios, bajo el cielo del patio'), ('B', 25.5, 5.5, 'Torre da Hedra: asoma sobre el patio, no se entra'), ('C', 19.5, 34, 'Portón de adamantio negro'),
                  ('D', 34, 8, 'Resplandor del cristal tras el archivo'), ('E', 34.5, 24.5, 'Estandarte de Gondemunde con trisquel')],
        'rincones': [('a', 6, 28, 'Quinta celda: fragmento de savia'), ('b', 5, 13, 'Celda de las pintadas: nota'), ('c', 5, 21, 'Celda con losas levantadas por raíces: cofre'),
                     ('d', 16, 16, 'Hornacina tras la hiedra del patio'), ('e', 36, 12, 'Estante caído del archivo: petroglifo')],
        'enemigos': [(17, 22), (24, 17), (10, 18), (28, 20), (34, 16)],
        'ganchos': [((19, 30), (20, 19)), ((11, 22), (20, 19)), ((28, 18), (20, 19)), ((21, 22), (25.5, 5.5)), ((10, 29), (6, 28)), ((29, 14), (34, 8))],
        'leyenda': [((52, 48, 44), 'Muro (una casilla) y exterior sin jugar'), ((196, 184, 150), 'Losa de interior'), ((160, 196, 110), 'Patio a cielo abierto'), ((58, 140, 170), 'Foso y pozo'), ((120, 112, 96), 'Reja: se ve a través, no se pasa'), ((240, 214, 150), 'Recorrido principal y ramales')],
        'recorrido': ['Portón, puente y vestíbulo oscuro. Nada más cruzarlo, tras', 'una reja, el patio: luz de día y el árbol (A). No se entra.', 'El claustro rodea el patio; por tres rejas se sigue viendo', 'el árbol mientras se busca la puerta, que está al norte.',
                      'Oeste: las celdas, una a una (cuatro abiertas). La quinta', 'tiene la cerradura atascada: se ve dentro y se entra por', 'el pasadizo de servicio, volando el muro (puzle 7).', 'Este: archivo y sala del alcaide.',
                      'Ya en el patio, sobre el muro norte asoma la torre (B):', 'el sitio al que no se puede ir.', 'Los puzles 2, 6 y 7 no están en ningún camino.'],
    }
    return p, d, 'Ruinas', set()


out = sys.argv[1]
for hacer in (cueva, ruinas):
    p, d, nombre, exentas = hacer()
    n, sueltas, ab, masa, agua = p.comprobar(d['inicio'], exentas)
    print('%s: alcanzables %d · inalcanzables %d %s · abierto %d %%, masa %d %%, agua %d %%' % (nombre, n, len(sueltas), sueltas[:25], ab, masa, agua))
    io.open(os.path.join(out, 'PilotoV8_%s_borrador.txt' % nombre), 'w', encoding='utf-8', newline='\n').write('\n'.join(''.join(r) for r in p.g) + '\n')
    dibujar(p, d, os.path.join(out, 'plano_v8_%s_borrador.png' % nombre.lower()))
