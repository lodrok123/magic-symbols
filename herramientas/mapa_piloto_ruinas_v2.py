# Escribe mundo/datos_nivel/mapas/PilotoRuinasV2.txt: el mapa del piloto de arte de las ruinas V2 (6/12/2026).
# Pablo, tras jugar la V1: «haría una versión más grande aprovechando todos los elementos del pack de ruinas; quiero ver si los colores están armonizados».
# Las piezas del pack van como líneas `; ss` del mapa (decorado; ver `_extras_ss` en presentacion/prueba_test2.gd). Las que llevan `bloquea=si` las
# bloquea el piloto (laboratorios/piloto_ruinas/piloto_ruinas_v2.gd): la base no conoce esa marca y la ignora.
# Uso: python herramientas/mapa_piloto_ruinas_v2.py
import io, math, os, random

S = 2.3
W, H = 38, 26
g = [['#'] * W for _ in range(H)]


def sala(x0, y0, x1, y1, letra='.'):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = letra


def pon(x, y, letra):
    g[y][x] = letra


# --- Las salas ---
sala(2, 2, 11, 9)            # A · capilla
sala(13, 8, 33, 9)           # B · corredor de la cárcel
sala(15, 3, 18, 6)           #     celda 1
sala(21, 3, 24, 6)           #     celda 2
sala(27, 3, 30, 6)           #     celda 3
sala(15, 12, 25, 22)         # C · claustro
sala(18, 15, 22, 19, ',')    #     jardín
sala(29, 12, 35, 21)         # D · torre derrumbada
sala(2, 13, 12, 22)          # E · patio de armas (al aire libre)
# Puertas (g = tierra pisada)
for c in [(12, 8), (12, 9), (16, 7), (22, 7), (29, 7), (20, 10), (20, 11), (26, 17), (27, 17), (28, 17), (6, 10), (6, 11), (6, 12),
          (13, 17), (14, 17), (7, 23)]:
    pon(c[0], c[1], 'g')
# El patio: hierba con un camino de losas de la entrada a la capilla
rnd = random.Random(7)
for y in range(13, 23):
    for x in range(2, 13):
        camino = abs(x - 6.5) < 1.2 or (y == 17 and x >= 6)
        if not camino and rnd.random() < 0.75:
            pon(x, y, ',')
pon(7, 21, 'S')
for c in [(3, 3), (10, 3), (18, 8), (28, 8), (3, 14), (11, 14)]:
    pon(c[0], c[1], 'T')

# --- Las piezas del pack ---
lineas = []
bloq = set()


def ss(pieza, wx, wz, giro=0.0, dy=0.0, bloquea=False, nota=''):
    """Pieza del pack en (wx, wz) en casillas con decimales (el centro de la casilla x es x + 0,5)."""
    cx, cz = int(math.floor(wx)), int(math.floor(wz))
    dx, dz = (wx - (cx + 0.5)) * S, (wz - (cz + 0.5)) * S
    malla = 'SM_' + pieza[3:]
    t = '; ss %s %d %d' % (malla, cx, cz)
    if abs(giro) > 0.01:
        t += ' giro=%g' % round(giro, 1)
    if abs(dx) > 0.001:
        t += ' dx=%.3f' % dx
    if abs(dz) > 0.001:
        t += ' dz=%.3f' % dz
    if abs(dy) > 0.0005:
        t += ' dy=%.3f' % dy
    if bloquea:
        t += ' bloquea=si'
        bloq.add((cx, cz))
    if nota:
        t += '      ' + nota
    lineas.append(t)


def titulo(txt):
    lineas.append('; --- ' + txt + ' ---')


ALTO_MURO = 1.72
CARA_N = 0.125   # casillas del eje del muro grueso a su cara (0,2875 u)

# A · CAPILLA ----------------------------------------------------------------------------------------------------------
titulo('A · CAPILLA (x 2..11, y 2..9): nave con arquería, pasillo de losas grandes, altar y ventanas ciegas')
for k, p in enumerate(['ss_floor_6x4_01', 'ss_floor_6x4_03_alt', 'ss_floor_6x4_03_dmg', 'ss_floor_6x4_02']):
    ss(p, 7.0, 4.25 + k * 1.5, 90)
for x in range(4, 10):
    ss(['ss_floor_4x4_01', 'ss_floor_4x4_03', 'ss_floor_4x4_01_alt'][x % 3], x + 0.5, 2.5)
ss('ss_stairs_half', 7.0, 3.55, 180, 0.0, True, 'escalón del altar')
ss('ss_pillar_03', 7.0, 2.35, 0, 0.06, True, 'altar')
for x in (4.5, 9.5):
    for z in (5.5, 7.5):
        ss('ss_pillar_01_dmg' if (x, z) == (9.5, 7.5) else 'ss_pillar_01', x, z, 0, 0, True)
    ss('ss_arch_01', x, 6.5, 90, 1.73)
for x in (3.0, 11.0):
    ss('ss_windowframe_01', x, 1.5 + CARA_N + 0.05, 0, 0.45)
for x in (4.5, 7.0, 9.5):
    ss('ss_wall_archdetail_04', x, 1.5, 0, ALTO_MURO, nota='crestería sobre el muro norte')
ss('ss_wall_archdetail_corneroutside', 1.5, 1.5, 0, ALTO_MURO)
ss('ss_wall_archdetail_corneroutside', 12.5, 1.5, 90, ALTO_MURO)
ss('ss_edge_stones_01', 1.5 + CARA_N + 0.1, 1.5 + CARA_N + 0.1)
ss('ss_edge_stones_02', 12.5 - CARA_N - 0.12, 1.5 + CARA_N + 0.12)
ss('ss_edge_stones_03', 1.5 + CARA_N + 0.08, 9.5 - 0.1)
ss('ss_crate_01', 2.6, 8.7, 20, 0, True)
ss('ss_crate_01', 2.75, 8.55, 65, 0.46)
ss('ss_doorframe_01', 6.5, 10.5 - CARA_N - 0.05, 0, 0, nota='marco de la puerta al patio')

# B · CORREDOR Y CELDAS --------------------------------------------------------------------------------------------------
titulo('B · CORREDOR DE LA CÁRCEL (x 13..33, y 8..9) y tres celdas')
ss('ss_wall_arch_01', 12.5, 8.5, 90)
ss('ss_wall_arch_01', 12.5, 9.5, 90)
for x, puerta, giro in [(16.5, 'ss_wooddoor_single', 70), (22.5, 'ss_wooddoor_single', 25), (29.5, None, 0)]:
    ss('ss_wall_door_thick_01', x, 7.5)
    if puerta:
        ss(puerta, x + 0.22, 7.5 - 0.15, giro)
ss('ss_wooddoor_single', 29.0, 5.9, 95, 0, nota='la puerta de la celda 3, arrancada')
ss('ss_crate_01', 32.6, 8.35, 10, 0, True)
ss('ss_crate_01', 33.05, 8.4, -15, 0)
ss('ss_crate_01', 32.8, 8.4, 40, 0.46)
ss('ss_wall_ledgedetail_04', 14.5, 7.5 + CARA_N + 0.03, 0, 1.25)
ss('ss_wall_ledgedetail_04', 25.5, 7.5 + CARA_N + 0.03, 0, 1.25)
#    celda 1: paja, piedras
ss('ss_rubble_01', 15.6, 3.6, 40)
ss('ss_stone_01', 17.6, 5.9, 10)
ss('ss_stone_03', 17.9, 6.2, 80)
ss('ss_wood_floor_2x1', 17.8, 3.6, 0, 0.0, nota='camastro de tablas')
ss('ss_wood_floor_2x1', 17.8, 3.85, 0, 0.0)
#    celda 2: el techo se vino abajo
for (x, z, p, gi) in [(22.0, 4.3, 'ss_floor_ceiling_02_dmg_01', 15), (23.6, 4.9, 'ss_floor_ceiling_02_dmg_03', 70), (21.8, 5.7, 'ss_floor_ceiling_2x2_03_tilt', 200),
                      (23.9, 3.5, 'ss_floor_ceiling_01_dmg_alt', 300)]:
    ss(p, x, z, gi)
ss('ss_rafter_dmg', 22.7, 5.3, 35)
ss('ss_rafter_02', 21.6, 3.7, 110)
ss('ss_rubble_02', 24.2, 6.0, 0)
#    celda 3: cuarto de guardia con suelo de tablas
for x in (27.75, 28.75, 29.75):
    for z in (3.6, 4.6):
        ss('ss_wood_floor_2x2', x + 0.25, z + 0.25)
ss('ss_crate_01', 30.5, 3.6, 0, 0, True)
ss('ss_floor_ceiling_01_2x1', 27.6, 6.1, 30)
ss('ss_floor_ceiling_02_2x1', 28.2, 6.3, 160)

# C · CLAUSTRO -----------------------------------------------------------------------------------------------------------
titulo('C · CLAUSTRO (x 15..25, y 12..22): arquería de doce pilares alrededor del jardín, con barandilla de piedra')
anillo = []
for x in (17, 19, 21, 23):
    anillo += [(x, 14), (x, 20)]
for y in (16, 18):
    anillo += [(17, y), (23, y)]
for i, (x, y) in enumerate(anillo):
    ss('ss_pillar_01_dmg' if i in (3, 9) else 'ss_pillar_01', x + 0.5, y + 0.5, 0, 0, True)
abiertos = {(20, 14), (20, 20), (17, 17), (23, 17)}
for y in (14, 20):
    for x in (18, 20, 22):
        ss('ss_arch_01', x + 0.5, y + 0.5, 0, 1.73)
        if (x, y) not in abiertos:
            ss('ss_railing_02_03', x + 0.5 - 0.375, y + 0.5, 0, 0, True)
            ss('ss_railing_02_03', x + 0.5 + 0.375, y + 0.5, 0)
for x in (17, 23):
    for y in (15, 17, 19):
        ss('ss_arch_01', x + 0.5, y + 0.5, 90, 1.73)
        if (x, y) not in abiertos:
            ss('ss_railing_02_03', x + 0.5, y + 0.5 - 0.375, 90, 0, True)
            ss('ss_railing_02_03', x + 0.5, y + 0.5 + 0.375, 90)
ss('ss_pillar_03', 20.5, 17.5, 45, 0, True, 'pila en el centro del jardín')
for k in range(4):
    a = math.radians(45 + k * 90)
    ss('ss_railing_02_corner', 20.5 + math.cos(a) * 0.32, 17.5 + math.sin(a) * 0.32, -k * 90 + 180)
ss('ss_wall_arch_01', 20.5, 11.5)
ss('ss_wall_arch_01', 20.5, 10.5)
ss('ss_wall_arch_01', 13.5, 17.5, 90)
ss('ss_wall_arch_01', 14.5, 17.5, 90)
for (x, z) in [(15.3, 12.3), (25.7, 12.3), (15.3, 22.7), (25.7, 22.7)]:
    ss('ss_wall_ledge_thick_corner_big', x, z, 0, ALTO_MURO)
ss('ss_rafter_dmg', 16.1, 21.6, 70)
ss('ss_floor_ceiling_02_dmg_02', 24.6, 21.7, 20)

# D · TORRE ---------------------------------------------------------------------------------------------------------------
titulo('D · TORRE DERRUMBADA (x 29..35, y 12..21): escalera de madera a un balcón, techo caído en el centro')
ss('ss_wall_arch_01', 26.5, 17.5, 90)
ss('ss_wall_arch_01', 28.5, 17.5, 90)
#    escalera a lo largo del muro norte, subiendo hacia el este, y balcón de tablas sobre vigas
ss('ss_stairs_wood_2floor_start', 30.55, 12.1, 0, 0, True)
ss('ss_stairs_wood_2floor_end', 31.45, 12.1, 0, 0.97, True)
ss('ss_stairs_railing_merged_02', 30.9, 12.33, 0, 0)
for x in (32.5, 33.5, 34.5, 35.5):
    ss('ss_rafter_ceiling', x, 12.85, 0, 0, True)
for x in (32.25, 32.75, 33.25, 33.75, 34.25, 34.75, 35.25):
    ss('ss_rafter_01', x, 12.25, 90, 1.67)
for x in (32.5, 33.5, 34.5, 35.5):
    ss('ss_wood_floor_2x2', x - 0.25, 12.25, 0, 1.76)
ss('ss_railing_01_04', 33.0, 12.75, 0, 1.82)
ss('ss_railing_01_03', 34.95, 12.75, 0, 1.82)
ss('ss_railing_pillar_01', 32.0, 12.75, 0, 1.82)
ss('ss_railing_pillar_01_corner', 35.75, 12.75, 0, 1.82)
ss('ss_rafter_intersection', 34.2, 13.6, 25, 0)
#    el techo caído bajo el boquete grande
for (x, z, p, gi) in [(31.4, 16.0, 'ss_floor_ceiling_2x2_01', 20), (32.6, 16.8, 'ss_floor_ceiling_2x2_03_tilt', 75), (31.9, 17.9, 'ss_floor_ceiling_01_dmg', 140),
                      (33.4, 15.6, 'ss_floor_ceiling_2x2_02_alt', 310), (30.6, 18.6, 'ss_floor_ceiling_02_dmg_04', 230), (33.2, 18.4, 'ss_floor_ceiling_01_1x1', 15),
                      (30.2, 15.3, 'ss_floor_ceiling_02_1x1', 60), (34.1, 17.3, 'ss_floor_ceiling_2x2_03_alt', 190)]:
    ss(p, x, z, gi)
for (x, z, p, gi) in [(32.0, 16.5, 'ss_rafter_02', 30), (33.0, 17.6, 'ss_rafter_dmg', 120), (31.2, 17.2, 'ss_rafter_01', 80), (34.0, 16.0, 'ss_rafter_dmg', 10)]:
    ss(p, x, z, gi)
ss('ss_rubble_01', 32.2, 17.2, 0, 0, True)
ss('ss_rubble_02', 30.9, 16.6, 200)
ss('ss_stairs_wood_full', 34.6, 20.2, 90, 0, True, 'una escalera suelta, caída')
ss('ss_wood_stair_plank', 33.4, 19.6, 35)
ss('ss_wood_stair_plank', 33.0, 20.3, 170)
ss('ss_wood_floor_2x1', 29.8, 20.6, 15)
ss('ss_crate_01', 29.6, 13.4, 5, 0, True)
ss('ss_crate_01', 29.7, 13.9, 30)

# E · PATIO DE ARMAS -------------------------------------------------------------------------------------------------------
titulo('E · PATIO DE ARMAS (x 2..12, y 13..22), al aire libre: lienzos sueltos, columnas rotas, escalera de piedra')
#    camino de losas sobre la hierba
for k, (p, z) in enumerate([('ss_floor_4x4_03_dmg', 21.5), ('ss_floor_4x2_01', 20.25), ('ss_floor_3x2_02', 19.3), ('ss_floor_4x4_01_dmg', 18.0),
                            ('ss_floor_4x2_03', 16.75), ('ss_floor_3x2_01', 15.8), ('ss_floor_4x2_02', 14.6), ('ss_floor_4x4_03', 13.5)]):
    ss(p, 6.6 + (0.12 if k % 2 else -0.1), z, 90 if k % 3 == 0 else 0)
ss('ss_floor_6x4_01_alt', 9.2, 17.5)
ss('ss_floor_6x4_03', 11.6, 17.5)
#    lienzo de muralla suelto con aspilleras y ventana, y un tramo con crestería
ss('ss_wall_loopholes_thick_01', 3.5, 16.0, 90, 0, True)
ss('ss_wall_thick_dmg_02_half_01', 3.5, 17.0, 90, 0, True)
ss('ss_wall_windows_half_thick', 3.5, 14.8, 90, 0, True)
ss('ss_wall_thick_archdetail_04', 3.5, 16.0, 90, ALTO_MURO)
ss('ss_wall_ledge_thick_04_bottom', 3.5, 16.0, 90, 0)
ss('ss_wall_thick_04', 10.0, 20.5, 0, 0, True)
ss('ss_wall_thick_archdetail_03', 9.75, 20.5, 0, ALTO_MURO)
ss('ss_wall_thick_dmg_03_alt', 11.8, 20.5, 0, 0, True)
ss('ss_wall_ledge_thick_03', 9.6, 20.5, 0, ALTO_MURO + 0.74)
ss('ss_wall_ledge_thick_corner', 8.85, 20.5, 0, 0)
#    un arco suelto y columnas rotas
ss('ss_wall_arch_01', 10.5, 14.8, 0, 0, True)
ss('ss_wall_archdetail_04', 10.5, 14.8, 0, ALTO_MURO)
ss('ss_pillar_05', 4.6, 20.4, 15, 0, True)
ss('ss_pillar_04', 5.0, 13.6, 0, 0, True)
ss('ss_pillar_02', 9.0, 13.7, 0, 0, True)
ss('ss_pillar_01_dmg', 11.6, 22.0, 0, 0, True)
ss('ss_edge_stones_02', 2.4, 21.6, 30, 0, True)
ss('ss_edge_stones_01_half_01', 2.9, 22.1, 0)
ss('ss_edge_stones_01_half_02', 12.2, 13.3, 50)
#    escalera de piedra a la muralla, con su pretil
ss('ss_stairs_half', 2.6, 19.0, 90, 0, True)
ss('ss_stairs_railing', 3.05, 19.0, 90, 0)
ss('ss_stairs_railing_end', 3.05, 19.9, 0, 0)
ss('ss_stairs_railing_01', 2.15, 18.7, 90, 0)
#    un parterre con bordillo
for (x, z, gi) in [(8.6, 15.4, 0), (9.75, 15.4, 0), (8.0, 16.0, 90), (10.35, 16.0, 90)]:
    ss('ss_railing_01_02', x, z, gi)
ss('ss_railing_02_01', 8.3, 22.4, 0)
ss('ss_railing_02_02', 9.3, 22.4, 0)
ss('ss_stairs_railing_3', 5.1, 18.4, 30)
ss('ss_stairs_railing_01_alt', 4.2, 21.4, 60)
ss('ss_stairs_railing_01_alt_2', 11.9, 15.6, 110)
ss('ss_stairs_railing_3_alt_2', 2.6, 13.6, 20)
ss('ss_stairs_railing_5_alt', 12.3, 19.0, 90)
ss('ss_stairs_railing_merged_01', 8.5, 13.4, 0)
ss('ss_stairs_wood_3floor_start', 33.2, 21.0, 180, 0, True, 'tramo de escalera caído (torre)')
ss('ss_stairs_wood_3floor_mid', 30.6, 13.6, 90, 0, True)
ss('ss_stairs_wood_3floor_end', 30.0, 20.9, 90, 0, True)
ss('ss_stairs_wood_tower_start', 34.7, 15.0, 90, 0, True)
ss('ss_stairs_wood_tower_end', 34.7, 17.1, 90, 0, True)
ss('ss_wooddoor_double', 7.5, 23.5 - CARA_N - 0.1, 0, 0, nota='la puerta de la ciudadela, cerrada')
ss('ss_wall_door_01', 7.5, 23.5, 0)
for (x, z, p) in [(5.3, 17.6, 'ss_stone_02'), (8.9, 19.1, 'ss_stone_01'), (3.9, 13.6, 'ss_rubble_02'), (11.4, 18.8, 'ss_rubble_01'), (7.9, 14.3, 'ss_stone_03'),
                  (2.7, 15.2, 'ss_wall_ledge_thick_01'), (12.0, 16.4, 'ss_wall_ledge_thick_02'), (6.0, 22.3, 'ss_wall_ledge_corner')]:
    ss(p, x, z, (x * 37) % 360)
ss('ss_wall_ledgedetail_inside', 3.5, 14.8, 0, ALTO_MURO)
ss('ss_wall_ledgedetail_outside', 3.5, 17.4, 0, 0.86)
ss('ss_wall_ledgedetail_01', 11.8, 20.5, 0, 0.9)
ss('ss_wall_ledgedetail_02', 10.0, 20.5 + 0.3, 0, 1.3)
ss('ss_wall_ledgedetail_03', 3.5 + 0.3, 16.0, 90, 1.3)
ss('ss_wall_archdetail_01', 10.5 - 1.2, 14.8, 0, 0)
ss('ss_wall_archdetail_02', 11.9, 21.5, 30, 0)
ss('ss_wall_archdetail_03', 4.4, 22.4, 0, 0)
ss('ss_wall_archdetail_cornerinside', 2.3, 13.3, 0, 0)
ss('ss_wall_window_archdetail', 3.5, 14.8, 90, ALTO_MURO)
ss('ss_wall_window_archdetail_half', 12.4, 21.7, 90, 0)
ss('ss_wall_thick_archdetail_01', 5.7, 13.25, 0, 0)
ss('ss_wall_thick_archdetail_02', 2.5, 20.0, 0, 0.82)

# F · LO QUE FALTABA DEL PACK ---------------------------------------------------------------------------------------------
titulo('F · el resto del pack: pretil derruido al sur del patio, tabique caído en la torre, losas y techos sueltos')
#    pretil de muro grueso derruido a lo largo del muro sur del patio (deja libre la casilla de la puerta, x 7)
for x, p in [(2.6, 'ss_wall_thick_dmg_01_half_01'), (3.6, 'ss_wall_thick_dmg_01_half_02'), (4.6, 'ss_wall_thick_half_01'), (5.6, 'ss_wall_thick_dmg_04_half_01'),
             (8.6, 'ss_wall_thick_dmg_02_half_02'), (9.6, 'ss_wall_thick_dmg_03_half_02'), (10.6, 'ss_wall_thick_half_03'), (11.6, 'ss_wall_thick_01')]:
    ss(p, x, 22.72, 0, 0, True)
ss('ss_wall_thick_dmg_01', 12.72, 21.0, 90, 0, True)
ss('ss_wall_thick_dmg_01_alt', 12.72, 19.6, 90, 0, True)
ss('ss_wall_thick_dmg_02_alt', 2.28, 17.5, 90, 0, True)
ss('ss_wall_thick_03', 2.28, 15.0, 90, 0, True)
#    tabique fino caído que parte la torre (paso en x 32)
for x, p in [(29.6, 'ss_wall_dmg_01_half_01'), (30.2, 'ss_wall_01'), (30.95, 'ss_wall_dmg_01_alt'), (33.05, 'ss_wall_dmg_02_alt'), (34.0, 'ss_wall_03'),
             (35.2, 'ss_wall_dmg_01')]:
    ss(p, x, 19.5, 0, 0, True)
ss('ss_wall_dmg_01_half_02', 31.5, 20.3, 70)
ss('ss_wall_dmg_02_half_01', 32.6, 18.8, 160)
ss('ss_wall_dmg_02_half_02', 34.4, 18.9, 15)
ss('ss_wall_dmg_03_half_02', 35.4, 20.4, 100)
ss('ss_wall_dmg_04_half_01', 29.9, 18.7, 200)
ss('ss_wall_half_01', 33.6, 21.6, 0)
ss('ss_wall_half_03', 30.4, 21.6, 0)
#    losas y techos que faltaban
ss('ss_floor_4x4_02', 3.5, 4.5)
ss('ss_floor_4x4_03_alt', 10.5, 4.5)
ss('ss_floor_6x4_topface_01', 4.0, 8.5, 90)
ss('ss_floor_6x4_topface_02', 10.0, 8.5, 90)
ss('ss_floor_6x4_topface_03', 19.5, 21.6)
ss('ss_floor_ceiling_2x2_01_alt', 21.2, 3.6, 40)
ss('ss_floor_ceiling_2x2_02', 24.1, 6.1, 290)
ss('ss_floor_ceiling_2x2_03', 30.6, 17.6, 110)
ss('ss_railing_01_01', 8.3, 16.6, 90)
ss('ss_railing_02_04', 20.5, 22.75, 0)

# --- Techos de sombra y boquetes ---
techos = [
    '; techo 1 1 12 10',                     # capilla
    '; techo 12 2 34 10',                    # corredor y celdas
    '; techo 14 11 26 13', '; techo 14 21 26 23', '; techo 14 14 16 20', '; techo 24 14 26 20',     # las cuatro galerías del claustro
    '; techo 28 11 36 22',                   # torre
]
boquetes = ['; boquete 6.6 5.4 1.0', '; boquete 9.8 8.2 0.6', '; boquete 3.2 7.6 0.5',
            '; boquete 16.8 4.6 0.8', '; boquete 22.6 4.5 1.15', '; boquete 21.2 8.7 0.6', '; boquete 25.8 8.6 0.45', '; boquete 31.4 8.5 0.7',
            '; boquete 19.0 12.3 0.5', '; boquete 15.4 18.6 0.45', '; boquete 24.8 21.9 0.55',
            '; boquete 32.0 16.6 1.5', '; boquete 34.6 20.4 0.55']

cab = '''; ======================================================================================================================================================
;  PILOTO DE ARTE DE LAS RUINAS V2 (6/12/2026). Hecho a mano con herramientas/mapa_piloto_ruinas_v2.py: NO lo edites a mano (se reescribe).
;  Pablo, tras jugar la V1: «haría una versión más grande aprovechando todos los elementos del pack de ruinas; quiero ver si los colores están armonizados».
;  Un trozo de la Ciudadela de Gondemunde: A capilla · B corredor de la cárcel con tres celdas · C claustro con jardín · D torre derrumbada · E patio de armas.
;  Se entra por el patio (S). Todo el decorado es del pack Stylescape: Ruins (`; ss`); `bloquea=si` lo bloquea el piloto (piloto_ruinas_v2.gd).
;  Lo lanza laboratorios/piloto_ruinas/PilotoRuinasV2.tscn (tools\\probar_piloto_ruinas_v2.cmd).
; ======================================================================================================================================================
; # pared · . suelo · , hierba corta · S inicio · T brasero · g tierra pisada (puertas)
; zona 1,1..36,24 mazmorra_techada mezcla=0.8 rotulo=Ciudadela_de_Gondemunde
'''
txt = '\n'.join(''.join(f) for f in g) + '\n' + cab + '\n'.join(techos + boquetes) + '\n' + '\n'.join(lineas) + '\n'
ruta = os.path.join(os.path.dirname(__file__), '..', 'mundo', 'datos_nivel', 'mapas', 'PilotoRuinasV2.txt')
io.open(ruta, 'w', encoding='utf-8', newline='\n').write(txt)
usadas = sorted(set(l.split()[2] for l in lineas if l.startswith('; ss ')))
print('mapa %dx%d, %d piezas puestas, %d mallas distintas, %d casillas bloqueadas' % (W, H, sum(1 for l in lineas if l.startswith('; ss ')), len(usadas), len(bloq)))
for f in g:
    print(''.join(f))
