# 21/12/2026 · Genera mundo/datos_nivel/mapas/TransitoPantano.txt (rejilla, zonas, enemigos y decorado del paseo de las ruinas a la cienaga).
# Uso: python herramientas/generar_transito_pantano.py mundo/datos_nivel/mapas/TransitoPantano.txt
# La semilla (2112) fija el reparto del barro y del decorado: el mismo mapa cada vez. Si se cambia la rejilla, repasar escenas/transito_pantano.gd (FINAL, la niebla por y).
import math, random, io, sys
W, H = 17, 41
rnd = random.Random(2112)
def cx(y):
    return 8 + round(1.5 * math.sin(y / 5.5))
g = [['#'] * W for _ in range(H)]
Y_ENTRADA, Y_FIN = 37, 6
def setc(x, y, ch):
    if 1 <= x <= W - 2 and 1 <= y <= H - 2:
        g[y][x] = ch
# regiones
for y in range(1, H - 1):
    c = cx(y)
    if y <= 3:
        for x in range(1, W - 1): setc(x, y, '~')
    elif y <= 11:                       # borde de la cienaga: peninsula que se estrecha, agua a los lados
        hw = 2 if y == 4 else 3
        for x in range(1, W - 1):
            d = abs(x - c)
            if d <= hw:
                ch = ',' if (y <= 6 and d <= 2) else 'g'
                if y >= 8 and rnd.random() < 0.25 and d >= 2: ch = 'v'
                setc(x, y, ch)
            else:
                setc(x, y, '~')
    elif y <= 23:                       # la cienaga
        hw = 3 if y % 7 else 2
        for x in range(1, W - 1):
            d = abs(x - c)
            if d <= hw:
                ch = 'g'
                r = rnd.random()
                if r < 0.18: ch = ','
                elif r < 0.30 and d >= 2: ch = 'v'
                setc(x, y, ch)
            else:
                setc(x, y, '~' if d <= 6 else ('#' if rnd.random() < 0.5 else '~'))
        if y in (17, 18):               # el canal: agua de lado a lado y una pasarela de 3 casillas
            for x in range(1, W - 1):
                setc(x, y, 'b' if x == c else '~')       # UNA casilla de ancho: la letra `b` ya dibuja su puente de piedra (no se le pone encima otra pasarela)
    elif y <= 30:                       # transicion: barro con restos de muro, flancos de barro y luego monte
        hw = 4
        for x in range(1, W - 1):
            d = abs(x - c)
            if d <= hw:
                ch = 'g' if rnd.random() < 0.7 else ','
                if rnd.random() < 0.07: ch = '~'
                setc(x, y, ch)
            elif d <= hw + 1:
                setc(x, y, 'g' if rnd.random() < 0.6 else ',')
            else:
                setc(x, y, '#')
    else:                               # ruinas: losas (suelo) y muros
        hw = 4
        for x in range(1, W - 1):
            d = abs(x - c)
            setc(x, y, 'g' if d <= hw else '#')       # barro con losas encima (la `.` es hierba verde y no se lee a ruina)
# muros caidos dentro del camino de ruinas: dejan siempre un hueco de 3
for (y, lado) in ((34, -1), (32, 1)):
    c = cx(y)
    for k in range(2):
        setc(c + lado * (2 + k), y, '#')
    setc(c + lado * 4, y, '#')
# la mancha de barro se cuela entre las losas
for y in range(31, 35):
    c = cx(y)
    for x in range(c - 3, c + 4):
        if g[y][x] == '.' and rnd.random() < 0.18 + 0.1 * (34 - y): g[y][x] = 'g'
# la jugadora y el final
cs = cx(Y_ENTRADA)
g[Y_ENTRADA][cs] = 'S'
# la pasarela al final (hacia el norte)
for y in (1, 2, 3):
    setc(cx(4), y, 'b')
lineas = [''.join(r) for r in g]
for l in lineas: assert len(l) == W, l

def libre(x, y):
    return 0 <= y < H and 0 <= x < W and g[y][x] in '.g,v'
def agua(x, y):
    return 0 <= y < H and 0 <= x < W and g[y][x] == '~'

piezas = []
n = {}
def pz(modelo, x, y, extra=''):
    if g[y][x] == '#':          # Puzle3D avisa de un decorado sobre un muro
        return
    n[modelo] = n.get(modelo, 0) + 1
    piezas.append('; pieza d_%s_%d decorado %d %d modelo=%s%s' % (modelo, n[modelo], x, y, modelo, (' ' + extra) if extra else ''))

# --- ruinas ---
cp = cx(36)
pz('arco_ruina', cx(35), 35)
for (dx, y) in ((-3, 38), (3, 36), (-3, 33), (3, 31)):
    c = cx(y)
    if libre(c + dx, y): pz('columna_agrietada', c + dx, y, 'solido=si')
for (dx, y) in ((-4, 36), (4, 38), (-4, 34), (4, 32)):
    c = cx(y)
    if libre(c + dx, y): pz('muro_ruina', c + dx, y, 'solido=si')
for y in range(31, 40):
    c = cx(y)
    for dx in (-2, 0, 2, 1, -1):
        if libre(c + dx, y) and rnd.random() < 0.85 and g[y][c + dx] != 'S':
            pz('losas_musgo', c + dx, y, 'giro=%d' % rnd.choice((0, 90, 180, 270)))
for (x, y) in ((cx(39) - 3, 39), (cx(39) + 3, 38), (cx(33) - 2, 33), (cx(35) + 2, 35)):
    if libre(x, y): pz('piedras', x, y)
for (x, y) in ((cx(37) + 3, 37), (cx(31) - 3, 31), (cx(30) + 3, 30)):
    if libre(x, y): pz('hojas_caidas', x, y)
# --- transicion ---
for (dx, y) in ((-4, 29), (4, 27), (-5, 25)):
    c = cx(y)
    if libre(c + dx, y): pz('muro_curvo_piedra', c + dx, y, 'solido=si')
for (dx, y) in ((3, 29), (-3, 27), (2, 25), (-2, 30)):
    c = cx(y)
    if libre(c + dx, y): pz('tronco_musgoso', c + dx, y)
for (dx, y) in ((-5, 28), (5, 26), (-5, 24), (5, 30)):
    c = cx(y)
    if libre(c + dx, y): pz('sauce', c + dx, y)
for y in range(24, 31):
    c = cx(y)
    for dx in (-4, -3, 3, 4, 2):
        if libre(c + dx, y) and rnd.random() < 0.3: pz(rnd.choice(('juncos', 'canas', 'raices_musgo')), c + dx, y)
for y in range(24, 31):
    c = cx(y)
    for dx in range(-4, 5):
        if agua(c + dx, y): pz('nenufar', c + dx, y)
# --- cienaga ---
for y in range(12, 24):
    c = cx(y)
    for x in range(1, W - 1):
        d = abs(x - c)
        if agua(x, y):
            if rnd.random() < 0.20: pz(rnd.choice(('nenufar', 'nenufar', 'nenufar_flor', 'planta_agua', 'lirio_pantano')), x, y)
        elif libre(x, y) and d >= 1 and rnd.random() < 0.3:
            pz(rnd.choice(('juncos', 'juncos_altos', 'canas', 'setas_pantano', 'raices_musgo')), x, y)
for (dx, y) in ((-6, 21), (6, 19), (-7, 14), (6, 13), (-6, 16), (7, 22)):
    c = cx(y)
    pz(rnd.choice(('arbol_manglar', 'sauce')), min(max(c + dx, 1), W - 2), y)
for (dx, y) in ((-3, 15), (3, 21)):
    c = cx(y)
    if libre(c + dx, y): pz('tronco_enredadera', c + dx, y)
# (sin pasarelas de decorado: la letra `b` ya pinta el puente que se pisa)
# --- borde de la cienaga ---
for y in range(7, 12):
    c = cx(y)
    for x in range(1, W - 1):
        d = abs(x - c)
        if agua(x, y) and rnd.random() < 0.28:
            pz(rnd.choice(('nenufar', 'juncos_altos', 'planta_agua', 'canas', 'nenufar_flor')), x, y)
        elif libre(x, y) and d >= 1 and rnd.random() < 0.5:
            pz(rnd.choice(('juncos_altos', 'canas', 'juncos')), x, y)
pz('arbol_manglar', cx(4) - 5, 5)
pz('arbol_manglar', cx(4) + 5, 6)
pz('sauce', cx(9) + 5, 9)

# enemigos: dos grupos pequenos
enem = []
def goblin(i, x, y):
    enem.append('; pieza gob_%s goblin %d %d' % (i, x, y))
ya = 28
goblin('a1', cx(ya) - 2, ya)
goblin('a2', cx(ya - 1) + 2, ya - 1)
yb = 14
goblin('b1', cx(yb) + 1, yb)
goblin('b2', cx(yb - 1) - 2, yb - 1)
for e in enem:
    assert libre(int(e.split()[4]), int(e.split()[5])), e

out = []
out.append('\n'.join(lineas))
out.append(r'''; ======================================================================================================================
;  Nivel «TransitoPantano», 17 x 41 (21/12/2026). El paseo corto de las ruinas de Gondemunde a la cienaga: el FINAL DE LA DEMO. Lo monta escenas/PruebaTransitoPantano.tscn.
;  La jugadora entra por el sur (`desde_ruinas01`, viene de Ruinas_01:a_transito) y sube hacia el norte, casi recto, unas ~34 casillas: a 1,12 u/s y 2,3 u por casilla son
;  unos 70 s andando, mas dos grupos pequenos de goblins. Sin puzles. El terreno cambia de ruinas a cienaga: losas y muros caidos (y 31..39), barro y restos de muro (24..30),
;  cienaga con un canal que se cruza por una pasarela (12..23), bruma que va a mas y el borde de la cienaga (1..11). Al llegar al borde (rect FINAL) escenas/transito_pantano.gd
;  llama a FinDemo.terminar. Lo ablanda ese mismo guion con la niebla (sube con la y de la jugadora); la bruma del agua es `niebla_agua` de la escena.
;  El mapa lo escribio herramientas/generar_transito_pantano.py (rejilla y decorado: no editar a mano la rejilla sin mirar la y del camino, `cx(y)` de ese script).
; ======================================================================================================================
; # limite o muro caido · . losa · g barro · , hierba corta · v hierba alta · ~ agua · b pasarela · S entrada
;
; ZONAS (la ultima declarada manda): luz «pantano» en todo, «ruinas» en las losas del principio y mas bruma al final. La mezcla es lo que tarda la luz en cambiar al entrar.
; zona 1,1..15,39 pantano mezcla=6 nombre=transito_cienaga
; zona 1,31..15,39 ruinas mezcla=1 nombre=transito_ruinas
; zona 1,1..15,11 pantano mezcla=9 nombre=transito_borde
;
; pieza desde_ruinas01 entrada %d %d mira=n
; final %d %d    (el borde de la cienaga: lo mira herramientas/prueba_camino_transitable.gd; el disparo es CELDAS_FINAL de escenas/transito_pantano.gd)
''' % (cs, Y_ENTRADA, cx(5), 5))
out.append('\n'.join(enem))
out.append('; pieza vigia_a vigia %d %d de=%d,%d..%d,%d flag=transitopantano.grupo_a.hecho' % (cx(ya), ya, cx(ya) - 5, ya - 3, cx(ya) + 5, ya + 2))
out.append('; pieza vigia_b vigia %d %d de=%d,%d..%d,%d flag=transitopantano.grupo_b.hecho' % (cx(yb), yb, cx(yb) - 5, yb - 3, cx(yb) + 5, yb + 2))
out.append('; ---- decorado (modelos de arte/piezas: ruinas, restos de muro, y el pantano de siempre) ----')
out.append('\n'.join(piezas))
txt = '\n'.join(out) + '\n'
open(sys.argv[1], 'w', encoding='utf-8', newline='\n').write(txt)
print('centro entrada', cs, Y_ENTRADA, 'centro final', cx(5), 5, 'piezas', len(piezas))
# largo del camino siguiendo el centro
d = 0.0
for y in range(Y_ENTRADA, 5, -1):
    d += math.hypot(1, cx(y - 1) - cx(y)) if y > 6 else 0
print('casillas ~', round(d, 1), 'segundos a 1.12 u/s ~', round(d * 2.3 / 1.12))
print('\n'.join(lineas))

