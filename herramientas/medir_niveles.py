# Mide los mapas de bosque y cueva: ruta, contenido por zona, tramos vacíos, repeticiones.
#   python herramientas\medir_niveles.py mundo\datos_nivel\mapas Cueva_Terrafina Bosque01Prototipo01 …
import io, os, re, sys, json, collections
PUZLE_DATOS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'escenas', 'puzle', 'puzle_datos.gd')
# Letras de enemigo de la rejilla: guerrero, arquero y elemental. (`z` es seto y `V` decorado: no cuentan.)
ENEM_LETRAS = set('WAG')
# 01/01/2027: todos los tipos de pieza que son enemigos (escenas/puzle/puzle_datos.gd, CLAVES y ALIAS_TIPO; `jabali_*` es `verraco`).
ENEM_PIEZAS = {'goblin', 'goblin_escudo', 'goblin_coraza', 'hondero', 'chaman', 'druida', 'asesino', 'loberno', 'limo', 'golem', 'mouro', 'compana',
    'gatopedro', 'verraco', 'coca', 'dragon_jefe', 'elemental_jefe', 'guardian'}
TRAMPAS = {'trampa_flechas', 'trampa_dragon', 'respiradero'}
BLOQ = set('#~')

def tipos_conocidos(ruta=PUZLE_DATOS):
    """(tipos de pieza, alias) leídos de puzle_datos.gd, que es quien manda."""
    t = io.open(ruta, encoding='utf-8').read()
    claves = t[t.index('const CLAVES'):]
    claves = claves[:claves.index('\n}')]
    alias = re.search(r'const ALIAS_TIPO: Dictionary = (\{.*?\})', t)
    return set(re.findall(r'^\t"(\w+)":', claves, re.M)), json.loads(alias.group(1)) if alias else {}


def avisos_de_tipos(piezas, conocidos=None, alias=None):
    """Los tipos de pieza de un mapa que esta herramienta no sabe clasificar."""
    if conocidos is None:
        conocidos, alias = tipos_conocidos()
    return sorted({p['tipo'] for p in piezas if alias.get(p['tipo'], p['tipo']) not in conocidos})


def enemigos_de(grid, piezas, alias=None):
    """[(x, y, tipo)] de los enemigos: letras de la rejilla y piezas."""
    if alias is None:
        alias = tipos_conocidos()[1]
    letras = {'W': 'guerrero', 'A': 'arquero', 'G': 'elemental'}
    out = [(x, y, letras[ch]) for y, g in enumerate(grid) for x, ch in enumerate(g) if ch in ENEM_LETRAS]
    return out + [(p['c'][0], p['c'][1], p['tipo']) for p in piezas if alias.get(p['tipo'], p['tipo']) in ENEM_PIEZAS]


def leer(nombre, base):
    t = io.open(base + '/' + nombre + '.txt', encoding='utf-8').read().split('\n')
    grid = []
    i = 0
    while i < len(t) and t[i].startswith(';'):
        i += 1
    while i < len(t) and not t[i].startswith(';') and t[i] != '':
        grid.append(t[i]); i += 1
    piezas, zonas = [], []
    for l in t:
        if l.startswith('; pieza '):
            p = l.split()
            try:
                piezas.append({'id': p[2], 'tipo': p[3], 'c': (int(p[4]), int(p[5])), 'l': l})
            except (ValueError, IndexError):
                pass
        elif l.startswith('; zona '):
            m = re.match(r'; zona (\d+),(\d+)\.\.(\d+),(\d+)(.*)', l)
            if m:
                x0, y0, x1, y1 = map(int, m.groups()[:4])
                resto = m.group(5)
                nom = re.search(r'nombre=(\S+)', resto)
                ide = re.search(r' id=(\S+)', resto)
                zonas.append({'r': (x0, y0, x1, y1), 'nombre': nom.group(1) if nom else (ide.group(1) if ide else ''), 'l': resto})
    pz = [l for l in t if l.startswith('; puzles ')]
    plantillas = re.findall(r'\d+>(\w+)', pz[0]) if pz else []
    gen = [l for l in t if l.startswith('; generador ')]
    par = json.loads(gen[0][12:]) if gen else {}
    if par.get('receta'):
        plantillas = [n['plantilla'] for n in par['receta']['nodos'] if n.get('plantilla')]
    return grid, piezas, zonas, plantillas, par

def bfs(grid, ini, pasa_hueco=True):
    h = len(grid); d = {ini: 0}; q = collections.deque([ini])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= ny < h and 0 <= nx < len(grid[ny]) and (nx, ny) not in d:
                ch = grid[ny][nx]
                if ch in BLOQ or (ch == ' ' and not pasa_hueco):
                    continue
                d[(nx, ny)] = d[(x, y)] + 1; q.append((nx, ny))
    return d

def camino(grid, d, fin):
    if fin not in d: return []
    c = [fin]; x, y = fin
    while d[(x, y)] > 0:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n in d and d[n] == d[(x, y)] - 1:
                x, y = n; c.append(n); break
    return c[::-1]

def main(argv):
    sys.stdout.reconfigure(encoding='utf-8')
    BASE = argv[0]
    MAPAS = argv[1:]
    todas = collections.Counter()
    for nombre in MAPAS:
        grid, piezas, zonas, plantillas, par = leer(nombre, BASE)
        if not grid:
            print('==', nombre, 'sin rejilla legible'); continue
        w, h = max(len(g) for g in grid), len(grid)
        suelo = sum(1 for g in grid for ch in g if ch not in BLOQ and ch != ' ')
        ini = None
        for y, g in enumerate(grid):
            if 'S' in g: ini = (g.index('S'), y)
        enem = enemigos_de(grid, piezas)
        raros = avisos_de_tipos(piezas)
        if raros:
            print('AVISO: %s tiene tipos de pieza que no conozco: %s' % (nombre, ', '.join(raros)), file=sys.stderr)
        salidas = [p for p in piezas if p['tipo'] == 'salida']
        cofres = [p for p in piezas if p['tipo'] == 'cofre']
        d = bfs(grid, ini) if ini else {}
        print('\n== %s  %d×%d  suelo %d (%.0f %%)  alcanzable %d' % (nombre, w, h, suelo, 100.0 * suelo / (w * h), len(d)))
        # salas reales: zonas con nombre (claros, pz_, campamento, salas de receta); se descarta la zona global
        salas = [z for z in zonas if z['nombre'] and (z['r'][2] - z['r'][0]) < w - 4]
        def en(z, c, m=0):
            x0, y0, x1, y1 = z['r']; return x0 - m <= c[0] <= x1 + m and y0 - m <= c[1] <= y1 + m
        ruta_total = set()
        for s in salidas:
            # la salida suele estar en una pared: se busca la casilla alcanzable vecina
            fin = min(d, key=lambda c: abs(c[0] - s['c'][0]) + abs(c[1] - s['c'][1])) if d else None
            cam = camino(grid, d, fin) if fin else []
            ruta_total |= set(cam)
            hitos = [c for c in cam if any(abs(c[0] - e[0]) + abs(c[1] - e[1]) <= 6 for e in enem) or any(abs(c[0] - p['c'][0]) + abs(c[1] - p['c'][1]) <= 5 for p in piezas if p['tipo'] not in ('entrada', 'salida', 'jarron', 'arbol', 'zona_recolectables', 'decorado'))]
            # tramo más largo de ruta sin nada cerca
            mx = cur = 0
            hs = set(hitos)
            for c in cam:
                cur = 0 if c in hs else cur + 1; mx = max(mx, cur)
            salas_ruta = [z['nombre'] for z in salas if any(en(z, c) for c in cam)]
            print('   ruta inicio→%s: %d casillas; %d %% con algo cerca; tramo vacío más largo %d; pisa %d de %d salas' % (
                re.search(r'a=(\S+)', s['l']).group(1) if 'a=' in s['l'] else s['id'], len(cam), 100 * len(hitos) // max(1, len(cam)), mx, len(salas_ruta), len(salas)))
        # contenido por sala
        vacias = []; con_e = 0; con_p = 0; mixtas = 0; lejos = []
        for z in salas:
            e = [x for x in enem if en(z, x)]
            pu = z['nombre'].startswith('pz_') or any(p['id'].startswith('cat') or p['id'].startswith('rec') for p in piezas if en(z, p['c']) and p['tipo'] not in ('zona_recolectables', 'entrada', 'salida', 'jarron', 'arbol', 'cofre', 'decorado'))
            co = [p for p in cofres if en(z, p['c'])]
            con_e += bool(e); con_p += bool(pu); mixtas += bool(e and pu)
            if not e and not pu and not co: vacias.append(z['nombre'])
            if ruta_total and not any(en(z, c, 1) for c in ruta_total):
                cx, cy = (z['r'][0] + z['r'][2]) // 2, (z['r'][1] + z['r'][3]) // 2
                dist = min(abs(cx - c[0]) + abs(cy - c[1]) for c in ruta_total)
                lejos.append((z['nombre'], dist, len(e), bool(pu), len(co)))
        n = max(1, len(salas))
        print('   salas %d: con enemigos %d (%d %%), con puzle %d (%d %%), mixtas %d, vacías %d %s' % (len(salas), con_e, 100 * con_e // n, con_p, 100 * con_p // n, mixtas, len(vacias), vacias))
        tipos_e = collections.Counter(str(e[2]) for e in enem)
        print('   enemigos %d %s | trampas %d | cofres %d | jarrones %d' % (len(enem), dict(tipos_e), sum(1 for p in piezas if p['tipo'] in TRAMPAS), len(cofres), sum(1 for p in piezas if p['tipo'] == 'jarron')))
        das = collections.Counter(re.sub(r':\d+', '', re.search(r' da=(\S+)', p['l']).group(1)) for p in cofres if ' da=' in p['l'])
        print('   premios de cofre:', dict(das))
        if lejos:
            print('   salas fuera de la ruta (nombre, casillas de desvío, enemigos, puzle, cofres):')
            for x in sorted(lejos, key=lambda a: -a[1]): print('      ', x)
        # suelo fuera de toda sala y de la ruta
        en_sala = sum(1 for c in d if any(en(z, c) for z in salas))
        print('   suelo alcanzable dentro de salas: %d %%; plantillas: %s' % (100 * en_sala // max(1, len(d)), ' '.join(plantillas)))
        for pl in set(plantillas): todas[pl] += 1
        # anchura de caminos: casillas de suelo con 2 muros opuestos (paso de 1)
        estrechos = 0
        for (x, y) in d:
            def m(a, b):
                return not (0 <= b < h and 0 <= a < len(grid[b])) or grid[b][a] in BLOQ
            if (m(x - 1, y) and m(x + 1, y)) or (m(x, y - 1) and m(x, y + 1)): estrechos += 1
        print('   casillas de paso de 1 de ancho: %d (%d %%)' % (estrechos, 100 * estrechos // max(1, len(d))))
    print('\nPlantillas repetidas entre estos mapas:', {k: v for k, v in todas.items() if v > 1})


if __name__ == '__main__':
    main(sys.argv[1:])
