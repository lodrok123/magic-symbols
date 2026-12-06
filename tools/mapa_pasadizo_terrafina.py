# Genera mundo/datos_nivel/mapas/PasadizoTerraFina.txt: el CONCEPTO de la cueva de Terra Fina como pasadizo de ruinas abandonado (6/12/2026, Pablo).
#   python tools/mapa_pasadizo_terrafina.py
# De sur a norte: boca de Terra Fina -> sala de los braseros -> cámara de la LÍNEA legendaria -> dos sellos de un trazo -> galería de las raíces
# -> santuario de la BARRERA legendaria -> paso de las saeteras -> arena del elemental del bosque (la de PtJefeElemental) -> salida.
# Las salas alternan ruina (suelo «.», pilares, sillares, antorchas) y cueva (suelo «g», cristales y plantas que brillan, sin fuego).
import io, os, random

W, H = 35, 85
g = [['#'] * W for _ in range(H)]
piezas, reglas, notas = [], [], []
reservado = set()
rnd = random.Random(61206)


def suelo(x0, y0, x1, y1, letra='.'):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = letra


def reserva(*celdas):
    for c in celdas:
        reservado.add(c)


ocupadas = set()      # casillas con una pieza que bloquea


def pieza(texto, x, y):
    piezas.append(texto)
    reserva((x, y))
    ocupadas.add((x, y))


# ---------------------------------------------------------------------------------------------------------------- 8 · arena del jefe (PtJefeElemental, +5 columnas)
ARENA = """########################
###########..###########
###########..###########
###########..###########
###########..###########
#########......#########
########T......T########
#######....~~....#######
######T..........T######
######............######
######............######
######............######
######............######
######T..........T######
#######....~~....#######
########T......T########
#########......#########
###########..###########
###########..###########
###########..###########
###########..###########""".split('\n')
OX = 5
for y, fila in enumerate(ARENA):
    for x, c in enumerate(fila):
        g[y][x + OX] = c
        if c != '#':
            reserva((x + OX, y))
piezas += [
    '; --- 8 · ARENA DEL ELEMENTAL DEL BOSQUE (la de PtJefeElemental, corrida 5 columnas) ---',
    '; pieza a_bosque salida 16 1 celdas=16,1+17,1 a=Bosque_01:inicio',
    '; pieza jefe elemental_jefe 18 5 nombre=Elemental_del_bosque secuencia=si aparicion=sentado fila=8 radio=5 cierra=16,4+17,4+16,17+17,17',
    '; pieza columna_oeste columna 13 10 jefe=si',
    '; pieza columna_este columna 20 10 jefe=si',
    '; pieza columna_sur columna 19 12 jefe=si',
]
for i, (x, y) in enumerate([(13, 6), (20, 6), (11, 8), (22, 8), (11, 13), (22, 13), (13, 15), (20, 15)], 1):
    piezas.append('; pieza arena_antorcha_%d brasero %d %d modelo=cueva encendido=si luz=2.2' % (i, x, y))

# ---------------------------------------------------------------------------------------------------------------- 7 · paso de las saeteras (ruina)
# Medido con herramientas/prueba_pasadizo_terrafina.gd: la barrera nace DONDE SE APUNTA (a 3 casillas como mucho), cruzada a la puntería; pegada al mascarón no tapa nada (la saeta nace ya detrás)
# y aguanta 4 saetas. Por eso cada tramo es un pasillo de una casilla EN LÍNEA con su mascarón, con sitio para la barrera a 2 casillas de él y la salida lateral justo a su sombra.
suelo(17, 28, 17, 33)      # tramo A: mascarón en (17,27) mirando al sur; la barrera va en (17,29)
suelo(18, 30, 20, 30)      # salida lateral de A
suelo(21, 25, 21, 30)      # tramo B: mascarón en (21,24) mirando al sur; la barrera va en (21,26)
suelo(19, 27, 20, 27)      # salida lateral de B
suelo(19, 22, 19, 26)
suelo(17, 22, 18, 22)
suelo(17, 21, 17, 21)      # al pasillo de la arena
reserva(*[(17, y) for y in range(28, 34)], *[(x, 30) for x in range(18, 22)], *[(21, y) for y in range(25, 31)], (19, 27), (20, 27), *[(19, y) for y in range(22, 27)], (17, 22), (18, 22), (17, 21))
piezas += [
    '; --- 7 · PASO DE LAS SAETERAS (ruina; obligatoria). Dos pasillos en línea con su mascarón: se levanta la barrera delante de él (se apunta, hasta 3 casillas; aguanta 4 saetas) y se sale por el lado a su sombra ---',
    '; pieza saetera_1 trampa_flechas 17 27 mira=s cada=1.5 elemento=ninguno alcance=6 cerca=7',
    '; pieza saetera_2 trampa_flechas 21 24 mira=s cada=1.2 elemento=ninguno alcance=6 cerca=7',
]

# ---------------------------------------------------------------------------------------------------------------- 6 · santuario de la barrera (ruina con cristales)
suelo(12, 35, 22, 41)
suelo(17, 34, 17, 34)
suelo(17, 42, 17, 42)
suelo(23, 38, 24, 38)      # ramal opcional al este
suelo(25, 36, 29, 40, 'g')
for y in range(34, 43):
    reserva((17, y))
reserva(*[(x, 38) for x in range(17, 26)], (16, 37), (18, 37), (16, 36), (18, 36))
for x, y in [(12, 35), (22, 35), (12, 41), (22, 41)]:
    g[y][x] = 'T'
piezas.append('; --- 6 · SANTUARIO DE LA BARRERA (ruina con cristales; obligatoria). El cofre legendario da la barrera y abrirlo levanta la reja del norte ---')
pieza('; pieza cofre_barrera cofre 17 37 modelo=legendario glifo=barrera abierto=pasadizo.barrera.cofre da=oro:150+pocion_grande:2', 17, 37)
pieza('; pieza reja_santuario puerta 17 34 modelo=reja', 17, 34)
reglas.append('; puzle abre_santuario cuando=cofre_barrera.abierto hace=reja_santuario.abrir')
for i, (x, y) in enumerate([(12, 35), (22, 35), (12, 41), (22, 41)], 1):
    pieza('; pieza santuario_antorcha_%d brasero %d %d modelo=cueva encendido=si luz=2.0' % (i, x, y), x, y)
piezas.append('; -- opcional: la despensa de los Viajeros (pociones para el jefe) --')
pieza('; pieza cofre_despensa cofre 28 38 modelo=epico abierto=pasadizo.despensa.cofre da=pocion:2+oro:40', 28, 38)
pieza('; pieza jarron_d1 jarron 26 36 botin=oro', 26, 36)
pieza('; pieza jarron_d2 jarron 29 40 botin=pocion', 29, 40)

# ---------------------------------------------------------------------------------------------------------------- 5 · galería de las raíces (cueva)
suelo(17, 43, 17, 52, 'g')
suelo(16, 45, 16, 45, 'g')
suelo(18, 47, 18, 47, 'g')
suelo(16, 50, 16, 50, 'g')
for y in range(43, 53):
    reserva((17, y))
piezas.append('; --- 5 · GALERÍA DE LAS RAÍCES (cueva; obligatoria). Tres limos en fila en un paso de una casilla: el haz los atraviesa a los tres. Caídos, se abre la reja ---')
pieza('; pieza reja_galeria puerta 17 43 modelo=reja', 17, 43)
for i, y in enumerate([44, 46, 48], 1):
    # De TIERRA: sin teñir, el primer fuego los tiñe de fuego y desde ahí el fuego solo los hace crecer y los cura (con el kit de solo fuego no se podían matar).
    # Teñidos de tierra, el fuego los parte en dos pequeños y a los pequeños los mata.
    piezas.append('; pieza limo_%d limo 17 %d elemento=tierra' % (i, y))
piezas.append('; pieza vigia_galeria vigia 17 46 de=17,44+17,46+17,48 flag=pasadizo.galeria.limpia')
reglas.append('; puzle abre_galeria cuando=vigia_galeria.todos_derrotados hace=reja_galeria.abrir')

# ---------------------------------------------------------------------------------------------------------------- 4 · dos sellos de un trazo (ruina)
suelo(12, 54, 22, 59)
suelo(17, 53, 17, 53)
suelo(17, 60, 17, 60)
for y in range(53, 61):
    reserva((17, y))
reserva(*[(x, 56) for x in range(12, 23)])
for x, y in [(12, 54), (22, 59)]:
    g[y][x] = 'T'
piezas.append('; --- 4 · DOS SELLOS DE UN TRAZO (ruina; obligatoria). Dos sellos seguidos que se apagan enseguida: uno a uno no da tiempo, el haz (fuego + línea horizontal, 2 casillas) da a los dos a la vez ---')
pieza('; pieza reja_sellos puerta 17 53 modelo=reja', 17, 53)
pieza('; pieza sello_a pulsador 19 56 modo=magia rearme=0.6 pista=fuego+linea', 19, 56)
pieza('; pieza sello_b pulsador 20 56 modo=magia rearme=0.6', 20, 56)
reglas += [
    '; puzle sellos_a cuando=sello_a.pulsado si=sello_b.activo hace=flag.poner(pasadizo.sellos.hecho)',
    '; puzle sellos_b cuando=sello_b.pulsado si=sello_a.activo hace=flag.poner(pasadizo.sellos.hecho)',
    '; puzle abre_sellos cuando=flag.pasadizo.sellos.hecho hace=reja_sellos.abrir',
]
for i, (x, y) in enumerate([(12, 54), (22, 59)], 1):
    pieza('; pieza sellos_antorcha_%d brasero %d %d modelo=cueva encendido=si luz=2.0' % (i, x, y), x, y)

# ---------------------------------------------------------------------------------------------------------------- 3 · cámara de la línea (cueva de cristales)
suelo(13, 61, 21, 67, 'g')
suelo(17, 68, 17, 68)
suelo(11, 64, 12, 64, 'g')    # ramal opcional al oeste
suelo(7, 62, 10, 66, 'g')
for y in range(60, 69):
    reserva((17, y))
reserva(*[(x, 64) for x in range(9, 18)], (16, 63), (18, 63), (16, 62), (18, 62))
piezas.append('; --- 3 · CÁMARA DE LA LÍNEA (cueva de cristales, sin fuego; obligatoria). El cofre legendario da la línea; la sala siguiente la pide ---')
pieza('; pieza cofre_linea cofre 17 63 modelo=legendario glifo=linea abierto=pasadizo.linea.cofre da=oro:150+pocion_grande:2 reto=pasadizo.sellos.hecho reto_en=18,56', 17, 63)
piezas.append('; -- opcional: el nicho de las ofrendas --')
pieza('; pieza jarron_o1 jarron 7 62 botin=oro', 7, 62)
pieza('; pieza jarron_o2 jarron 8 66 botin=oro', 8, 66)
pieza('; pieza jarron_o3 jarron 10 62 botin=pocion', 10, 62)

# ---------------------------------------------------------------------------------------------------------------- 2 · sala de los braseros (ruina)
suelo(12, 69, 22, 75)
suelo(17, 76, 17, 76)
g[70][21] = 'T'
g[70][13] = 'T'
for y in range(68, 77):
    reserva((17, y))
reserva(*[(x, 70) for x in range(12, 23)], (13, 71), (21, 71))
piezas.append('; --- 2 · SALA DE LOS BRASEROS (ruina; obligatoria, fuego + flecha). Dos braseros apagados, uno en cada punta de la sala: encendidos los dos, sube la reja (sin agua: la flecha de fuego se apaga al cruzarla) ---')
pieza('; pieza reja_braseros puerta 17 68 modelo=reja', 17, 68)
pieza('; pieza brasero_seco brasero 13 70 modelo=cueva luz=2.2', 13, 70)
pieza('; pieza brasero_lejos brasero 21 70 modelo=cueva luz=2.2', 21, 70)
reglas += [
    '; puzle braseros_a cuando=brasero_seco.encendido si=brasero_lejos.encendido hace=reja_braseros.abrir',
    '; puzle braseros_b cuando=brasero_lejos.encendido si=brasero_seco.encendido hace=reja_braseros.abrir',
]

# ---------------------------------------------------------------------------------------------------------------- 1 · boca de Terra Fina (ruina)
suelo(16, 77, 18, 83)
g[82][17] = 'S'
g[79][16] = 'T'
g[81][18] = 'T'
for y in range(77, 84):
    reserva((17, y))
piezas.append('; --- 1 · BOCA DE TERRA FINA (ruina). El túnel de los Mouros Viajeros: arco de sillería, hiedra y dos antorchas que alguien dejó encendidas ---')
piezas.append('; pieza inicio entrada 17 82 mira=n')
pieza('; pieza boca_antorcha_1 brasero 16 79 modelo=cueva encendido=si luz=2.2', 16, 79)
pieza('; pieza boca_antorcha_2 brasero 18 81 modelo=cueva encendido=si luz=2.2', 18, 81)

# ---------------------------------------------------------------------------------------------------------------- vida, luz y camino (6/12/2026, Pablo tras ver el concepto)
# «Mejoraría el suelo, se lee una textura plana; distribuye en cada sala antorchas y cristales, esa es la luz que hay; esparce muchas raíces y vegetación (dominio de la naturaleza);
#  crea oasis verdes con agua; señala el camino principal con piedra tipo ruinas.»
decor = []
n_dec = 0
SUELO = '.g,'


def pon(modelo, x, y, extra=''):
    global n_dec
    n_dec += 1
    decor.append('; pieza dec_%d decorado %d %d modelo=%s%s' % (n_dec, x, y, modelo, extra))


def es_suelo(x, y):
    return 0 <= x < W and 0 <= y < H and g[y][x] in SUELO


def junto_a_pared(x, y):
    return any(g[y + dy][x + dx] == '#' for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))


def alcanzables():
    visto, cola = {(17, 82)}, [(17, 82)]
    while cola:
        x, y = cola.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            c = (x + dx, y + dy)
            if c not in visto and 0 <= c[0] < W and 0 <= c[1] < H and g[c[1]][c[0]] in SUELO + 'S' and (c not in ocupadas or c in REJAS):
                visto.add(c)
                cola.append(c)
    return visto


REJAS = {(17, 68), (17, 53), (17, 43), (17, 34)}

# ---- más luz: antorchas y nichos de cristal donde faltaban ----
g[75][12] = 'T'
g[75][22] = 'T'
pieza('; pieza braseros_antorcha_1 brasero 12 75 modelo=cueva encendido=si luz=2.0', 12, 75)
pieza('; pieza braseros_antorcha_2 brasero 22 75 modelo=cueva encendido=si luz=2.0', 22, 75)
g[23][18] = 'T'
pieza('; pieza saeteras_antorcha brasero 18 23 modelo=cueva encendido=si luz=2.0', 18, 23)
suelo(16, 31, 16, 31)       # nichos de cristal de las saeteras
suelo(22, 28, 22, 28)
suelo(18, 26, 18, 26)

# ---- oasis: agua, hierba y verde ----
suelo(19, 46, 22, 49, 'g')  # oasis nuevo al este de la galería (por el nicho de 18,47)
OASIS = [   # nombre, casillas de agua, centro de la luz
    ('braseros', [(19, 73), (20, 73), (21, 73), (20, 74), (21, 74)], (20, 73)),
    ('ofrendas', [(7, 64), (8, 64), (7, 65)], (8, 64)),
    ('sellos', [(13, 58), (14, 58), (13, 59), (14, 59)], (13, 58)),
    ('galeria', [(20, 47), (21, 47), (20, 48), (21, 48)], (20, 47)),
    ('despensa', [(25, 39), (25, 40), (26, 40), (26, 39)], (26, 39)),
    ('linea', [(20, 66), (21, 66), (21, 67), (20, 67)], (20, 66)),
]
hierba = set()
for nombre, agua, centro in OASIS:
    for x, y in agua:
        assert g[y][x] in '.g' and (x, y) not in reservado, (nombre, x, y)
        g[y][x] = '~'
    for x, y in agua:
        for dx in range(-2, 3):
            for dy in range(-2, 3):
                c = (x + dx, y + dy)
                if es_suelo(*c) and g[c[1]][c[0]] != '~' and abs(dx) + abs(dy) <= 3:
                    g[c[1]][c[0]] = ','
                    hierba.add(c)
    decor.append('; luz_oasis %d %d' % centro)
# musgo de hierba corta también al pie de los muros de las salas de cueva
for y in range(H):
    for x in range(W):
        if g[y][x] == 'g' and junto_a_pared(x, y) and rnd.random() < 0.45:
            g[y][x] = ','

# ---- el camino principal, en losa de ruina (una losa de 2,3 u por casilla) ----
camino = [(17, y) for y in range(83, 27, -1)] + [(x, 30) for x in range(18, 22)] + [(21, y) for y in range(29, 26, -1)] + [(20, 27), (19, 27)] + [(19, y) for y in range(26, 21, -1)] \
    + [(18, 22), (17, 22), (17, 21)] + [(x, y) for y in range(20, 16, -1) for x in (16, 17)] + [(x, y) for y in range(4, 0, -1) for x in (16, 17)]
plazas = [(x, y) for x in range(16, 19) for y in range(36, 39)] + [(x, y) for x in range(16, 19) for y in range(62, 65)] + [(x, 56) for x in range(18, 22)] \
    + [(16, y) for y in range(78, 83)] + [(18, y) for y in range(78, 83)]
decor.append('; -- camino principal y plazas: losas de ruina (ss_floor_4x4_01_dmg mide una casilla) --')
losas = set()
for x, y in camino + plazas:
    if (x, y) in losas or not (es_suelo(x, y) or g[y][x] == 'S'):
        continue
    en_cueva = 43 <= y <= 52 or 61 <= y <= 67
    if en_cueva and rnd.random() < 0.18:
        continue                      # en la cueva la calzada está rota: faltan losas
    losas.add((x, y))
    # Losa entera casi siempre; la rota de vez en cuando, para que el boquete no se repita en cada casilla.
    losa = rnd.choice(('ss_floor_4x4_01',) * 5 + ('ss_floor_4x4_01_alt',) * 3 + ('ss_floor_4x4_01_dmg',) * 2)
    pon(losa, x, y, ' giro=%d' % rnd.choice((0, 90, 180, 270)))
decor.append('; -- mojones de piedra a los lados del camino, a la entrada de cada sala --')
for y in (76, 68, 60, 53, 42, 34):
    for dx in (-0.62, 0.62):
        pon('ss_edge_stones_01', 17, y, ' dx=%.2f giro=%d' % (dx, rnd.randrange(0, 360, 30)))

# ---- piezas a mano ----
decor += [
    '; -- a mano --',
    '; pieza arco_boca decorado 17 77 modelo=ss_arch_01',
    '; pieza hiedra_boca decorado 16 78 modelo=ss_hangingivy_01 dz=-0.4',
    '; pieza arco_santuario decorado 17 35 modelo=lost_shrinearch',
    '; pieza cristal_santuario_a decorado 15 36 modelo=lost_crystal_blue_a giro=30',
    '; pieza cristal_santuario_b decorado 19 36 modelo=lost_crystal_blue_b giro=200',
    '; pieza cristal_santuario_c decorado 13 39 modelo=lost_crystal_blue_b giro=110',
    '; pieza cristal_santuario_d decorado 21 39 modelo=lost_crystal_blue_a giro=290',
    '; pieza cristal_linea_a decorado 15 62 modelo=lost_crystal_blue_a giro=80',
    '; pieza cristal_linea_b decorado 19 62 modelo=lost_crystal_blue_b giro=250',
    '; pieza cristal_linea_c decorado 17 61 modelo=lost_crystal_blue_a giro=160 dz=-0.3',
    '; pieza cristal_linea_d decorado 13 66 modelo=lost_crystal_blue_b giro=20',
    '; pieza cristal_braseros decorado 12 72 modelo=lost_crystal_blue_a giro=45',
    '; pieza cristal_sellos_a decorado 22 54 modelo=lost_crystal_blue_b giro=300',
    '; pieza cristal_sellos_b decorado 12 59 modelo=lost_crystal_blue_a giro=140',
    '; pieza cristal_galeria_a decorado 16 45 modelo=lost_crystal_blue_a giro=60',
    '; pieza cristal_galeria_b decorado 16 50 modelo=lost_crystal_blue_b giro=220',
    '; pieza cristal_galeria_c decorado 22 46 modelo=lost_crystal_blue_a giro=310',
    '; pieza cristal_saeteras_a decorado 16 31 modelo=lost_crystal_blue_a giro=90',
    '; pieza cristal_saeteras_b decorado 22 28 modelo=lost_crystal_blue_b giro=270',
    '; pieza cristal_saeteras_c decorado 18 26 modelo=lost_crystal_blue_a giro=180',
    '; pieza cristal_despensa decorado 29 36 modelo=lost_crystal_blue_b giro=200',
    '; pieza cristal_ofrendas decorado 10 66 modelo=lost_crystal_blue_a giro=130',
    '; pieza cristal_boca decorado 18 78 modelo=lost_smallcrystals giro=40 dx=0.3',
]
for c in [(15, 36), (19, 36), (13, 39), (21, 39), (15, 62), (19, 62), (13, 66), (12, 72), (22, 54), (12, 59), (16, 45), (16, 50), (22, 46), (16, 31), (22, 28), (18, 26), (29, 36), (10, 66)]:
    reserva(c)

# ---- raíces, árboles y matas que BLOQUEAN: solo al pie de los muros y sin cortar el paso a nada ----
RAICES = ['lost_root_a', 'lost_root_c', 'lost_smallroot_a', 'lost_smallroot_d', 'lost_smallroot_a', 'lost_bush', 'roca_musgosa']
decor.append('; -- raíces gruesas, matas y rocas con musgo (bloquean su casilla; comprobado que no cierran ningún paso) --')
base = alcanzables()
candidatas = [(x, y) for y in range(21, 84) for x in range(W) if es_suelo(x, y) and (x, y) not in reservado and (x, y) not in losas and junto_a_pared(x, y)]
rnd.shuffle(candidatas)
puestas = 0
for x, y in candidatas:
    if puestas >= 46:
        break
    es_oasis = (x, y) in hierba
    ocupadas.add((x, y))
    ahora = alcanzables()
    if len(ahora) != len(base) - 1:
        ocupadas.discard((x, y))
        continue
    base = ahora
    reserva((x, y))
    puestas += 1
    modelo = 'lost_greentrees' if es_oasis and puestas % 3 == 0 else rnd.choice(RAICES)
    pon(modelo, x, y, ' giro=%d' % rnd.randrange(0, 360, 15))

# ---- vegetación que se pisa: mucha, por toda la mazmorra ----
VERDE = ['lost_fern_a', 'lost_fern_a', 'lost_roundleaf_cluster', 'lost_clover_cluster', 'raices_musgo', 'helechos_cueva', 'helechos_cueva', 'lost_roundleaf_cluster', 'lost_clover_cluster',
         'lost_largegroundplant', 'lost_root_d', 'tronco_musgoso', 'lost_groundcover_a', 'lost_groundcover_b']
FLOR = ['lost_flowers_a', 'lost_violetflowercluster', 'lost_largegroundplant', 'lost_spiral_plant']
BRILLO = ['lost_glowingplant_b', 'lost_glowingplant_c', 'lost_smallcrystals', 'lost_singlecrystal_blue_d', 'lost_glowingplant_b', 'lost_glowingplant_c']
# Ojo: estas piezas BLOQUEAN su casilla (metadata/bloquea) y no pueden ir en las listas de arriba: una mata en el pasillo de una saetera paraba las saetas.
BLOQUEAN = {'lost_wallgrassclump_a', 'lost_wallgrassclump_b', 'lost_wallgrassclump_c', 'lost_glowingplant_a', 'lost_singlecrystal_blue_a'}
assert not BLOQUEAN & set(VERDE + FLOR + BRILLO)
RUINA_SUELTA = ['ss_stone_01', 'ss_stone_02', 'ss_stone_03', 'ss_rubble_01', 'ss_rubble_02', 'ss_pillar_01_dmg']
ESCALA = {'lost_flowers_a': 2.2, 'lost_violetflowercluster': 2.4, 'lost_groundcover_a': 2.0, 'lost_groundcover_b': 2.0, 'lost_largegroundplant': 1.5, 'lost_spiral_plant': 1.4, 'ss_stone_01': 1.6, 'ss_stone_02': 1.6, 'ss_stone_03': 1.6}


def suelta(modelo, x, y, lado=0.34):
    e = ESCALA.get(modelo, 1.0) * rnd.uniform(0.9, 1.2)
    pon(modelo, x, y, ' giro=%d dx=%.2f dz=%.2f escala=%.2f' % (rnd.randrange(0, 360, 15), rnd.uniform(-lado, lado), rnd.uniform(-lado, lado), e))


decor.append('; -- vegetación, flores, plantas que brillan y restos de ruina (no bloquean) --')
arena = lambda x, y: 5 <= y <= 16 and 11 <= x <= 22
for y in range(1, H - 1):
    for x in range(W):
        if not es_suelo(x, y) or (x, y) in ocupadas or arena(x, y):
            continue
        en_camino = (x, y) in losas
        pared = junto_a_pared(x, y)
        oasis = (x, y) in hierba
        if en_camino:
            # la calzada se respeta: solo brotes en sus juntas, a los lados
            if rnd.random() < 0.45:
                lado = rnd.choice((-0.42, 0.42))
                pon(rnd.choice(['lost_groundcover_a', 'lost_groundcover_b', 'lost_clover_cluster', 'lost_roundleaf_cluster']), x, y,
                    ' giro=%d dx=%.2f dz=%.2f escala=%.2f' % (rnd.randrange(0, 360, 15), lado if g[y][x - 1] == '#' or g[y][x + 1] == '#' else rnd.uniform(-0.3, 0.3),
                                                           rnd.uniform(-0.3, 0.3) if g[y][x - 1] == '#' or g[y][x + 1] == '#' else lado, rnd.uniform(1.3, 1.9)))
            continue
        if (x, y) in reservado and not oasis:
            if rnd.random() < 0.55:
                suelta(rnd.choice(FLOR + ['lost_clover_cluster', 'lost_fern_a', 'lost_groundcover_a']), x, y)
            continue
        n = (3 if oasis else 2)
        for _ in range(n):
            if rnd.random() < (0.95 if oasis or pared else 0.65):
                suelta(rnd.choice(VERDE + (FLOR * 2 if oasis else [])), x, y)
        if rnd.random() < (0.30 if oasis else 0.14 if pared else 0.04):
            suelta(rnd.choice(BRILLO), x, y)
        if not oasis and rnd.random() < 0.10:
            suelta(rnd.choice(RUINA_SUELTA), x, y)
# hiedra colgando de las paredes del norte de las salas
decor.append('; -- hiedra y musgo colgando de los muros del norte --')
for y in range(21, 84):
    for x in range(W):
        if es_suelo(x, y) and g[y - 1][x] == '#' and rnd.random() < 0.30:
            pon(rnd.choice(['ss_hangingivy_01', 'musgo_colgante']), x, y, ' dz=-0.46 dx=%.2f escala=%.2f' % (rnd.uniform(-0.3, 0.3), rnd.uniform(1.0, 1.6)))
print('bloqueantes', puestas, '· losas', len(losas))

# ---------------------------------------------------------------------------------------------------------------- salida
CAB = """; ======================================================================================================================
;  Nivel «PasadizoTerraFina» (6/12/2026). CONCEPTO de la cueva de Terra Fina: el pasadizo de los Mouros Viajeros, unas ruinas que ya no se usan.
;  Lo escribe tools/mapa_pasadizo_terrafina.py: cambiar allí y volver a lanzar. %d × %d. Escena: escenas/PruebaPasadizoTerraFina.tscn (kit «pasadizo»: fuego + flecha).
;  De sur a norte: 1 boca · 2 braseros · 3 LÍNEA legendaria · 4 dos sellos de un trazo · 5 galería de las raíces · 6 BARRERA legendaria · 7 saeteras · 8 elemental del bosque.
;  Opcionales: nicho de las ofrendas (oeste de la 3) y despensa de los Viajeros (este de la 6). Documento: docs/CONCEPTO_PASADIZO_TERRAFINA_2026-12-06.md
; ======================================================================================================================
; # pared · . suelo de ruina · g tierra de cueva · ~ agua · S inicio · T brasero (su pieza dice si nace encendido) · , hierba corta (oasis y pie de los muros)
;  El camino principal va en losa de ruina (decorados ss_floor_4x4_01, _alt y _dmg, una por casilla); los oasis son las pozas con hierba alrededor (`; luz_oasis`).
;
; zona 1,1..33,83 cueva mezcla=0.8 rotulo=Pasadizo
;
; camara 11,5..22,16
;""" % (W, H)
# ---- suelo fuera del camino: tierra con manchas de musgo (escenas/pasadizo_luces.gd cambia las texturas de `g` y de `.`/`,`) ----
# `g` = tierra apisonada; `.` y `,` = musgo. Manchas grandes por ruido suave, más musgo al pie de los muros; los oasis, musgo entero. La arena del jefe no se toca.
import math
_rs = random.Random(7)
_ondas = [(_rs.uniform(0.25, 0.9), _rs.uniform(0.25, 0.9), _rs.uniform(0, 6.28)) for _ in range(5)]
for y in range(21, H - 1):
    for x in range(W):
        if g[y][x] not in '.g,':
            continue
        if (x, y) in hierba:
            g[y][x] = ','
            continue
        n = sum(math.sin(x * a + y * b_ + f) for a, b_, f in _ondas) / 5.0
        g[y][x] = '.' if n + (0.18 if junto_a_pared(x, y) else 0.0) > 0.22 else 'g'

ruta = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'mundo', 'datos_nivel', 'mapas', 'PasadizoTerraFina.txt')
lineas = [''.join(f) for f in g] + CAB.split('\n') + piezas + ['; --- reglas ---'] + reglas + ['; --- decorado: camino de losa, oasis, raíces, vegetación, cristales y restos de ruina (las luces de cristales, plantas y oasis las pone escenas/pasadizo_luces.gd) ---'] + decor
io.open(ruta, 'w', encoding='utf-8', newline='\n').write('\n'.join(lineas) + '\n')
print('escrito', os.path.normpath(ruta), '·', len(piezas) + len(decor), 'líneas de pieza ·', n_dec, 'decorados')
print('\n'.join(''.join(f) for f in g))
