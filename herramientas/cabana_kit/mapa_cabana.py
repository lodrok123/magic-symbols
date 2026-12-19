## Escribe el nivel a mano «CabanaGuardabosques» (mundo/datos_nivel/mapas/CabanaGuardabosques.txt): el lugar de la cabaña según los
## conceptos de Pablo del 12/12/2026 (docs/conceptos/cabana_guardabosques). Uso: python herramientas/cabana_kit/mapa_cabana.py
## Es un lugar único hecho a mano (decisión del 2/12: lugares del guion a mano). Para retocarlo, cambia las listas de abajo.
import os, sys, random
sys.stdout.reconfigure(encoding='utf-8')
R = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
W, H = 28, 23
OY, ABAJO = 2, 3                    # filas de masa añadidas arriba y abajo: el aspecto piloto pide un mapa CUADRADO (28 × 28)
g = [['#'] * W for _ in range(H)]

def elipse(cx, cy, rx, ry, letra):
    for y in range(H):
        for x in range(W):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0 and 1 <= x < W - 1 and 1 <= y < H - 1:
                g[y][x] = letra

def rect(x0, y0, x1, y1, letra):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = letra

CX, CY = 12, 7                      # centro de la casa (ocupa x 10..14, y 6..8)
elipse(13.5, 10.5, 11.2, 7.6, ',')  # el claro: hierba corta
elipse(12.5, 10.0, 7.6, 5.0, '.')   # el centro despejado
random.seed(7)
for y in range(H):                  # manchas de hierba alta en el borde del claro
    for x in range(W):
        if g[y][x] == ',' and random.random() < 0.16:
            g[y][x] = 'v'
rect(9, 8, 15, 10, 'R')             # el patio de losas, pegado a la fachada (la fila 8 queda casi toda bajo la casa)
import math
for y in range(11, 22):             # la senda del sur (por donde se llega), con curva: dos casillas de ancho
    x = 12 + (round(1.3 * math.sin((y - 11) * 0.55)) if y < 19 else 0)
    g[y][x] = g[y][x + 1] = 'g'
for x in range(3, 9):               # la senda del oeste (la de los escalones del concepto 1)
    y = 9 + round(0.8 * math.sin(x * 0.9))
    g[y][x] = g[y + 1][x] = 'g'
for x in range(16, 22):             # la senda del este, por la cancela, hasta el arroyo
    y = 10 + (1 if x >= 20 else 0)
    g[y][x] = 'g'
    if x >= 19: g[10][x] = g[11][x] = 'g'
for y in range(3, 21):              # el arroyo, de norte a sur por el este: dos casillas de ancho
    x = 22 + (1 if 9 <= y <= 14 else 0)
    for xx in (x, x + 1):
        if 0 < xx < W - 1 and g[y][xx] != '#':
            g[y][xx] = '~'
    if y in (9, 15) and g[y][22] != '#': g[y][22] = g[y][24] = '~'
g[11][22] = 'g'
g[11][23] = g[11][24] = 'b'         # pontella modular con agua debajo
g[11][25] = g[11][26] = 'g'
g[20][12] = 'S'
# 19/12: sin guardabosques en persona. Leonardo desapareció y su historia se cuenta con sus hojas (la última, junto a la trampilla).
for y in range(H):
    g[y][0] = g[y][W - 1] = '#'
g[0] = ['#'] * W; g[H - 1] = ['#'] * W
g[21][12] = g[21][13] = 'g'

P = []      # [id, tipo, x, y, extras]
def dec(pid, modelo, x, y, **k):
    P.append('; pieza %s decorado %d %d modelo=%s%s' % (pid, x, y + OY, modelo, ''.join(' %s=%s' % (a, b) for a, b in k.items())))

dec('cab_casa', 'cabana_guardabosques', CX, CY)
dec('cab_lenera', 'lenera_pizarra', 14, 8, dx=0.2, dz=0.55)
dec('cab_castano', 'castano_trasmocho', 19, 7)
dec('cab_cancela', 'cancela_madera', 17, 10)
# la torre de vigilancia del puesto (19/12): mismos módulos que la casa (herramientas/cabana_kit/torre_godot.py), al oeste, junto a la senda
dec('cab_torre', 'torre_guardabosques', 8, 7)
# el cierre de piedra del patio (este y sur), con el hueco de la cancela y el de la senda
for i, (x, y, giro) in enumerate([(17, 7, 90), (17, 8, 90), (17, 9, 90), (17, 11, 90), (14, 11, 0), (15, 11, 0), (16, 11, 0), (9, 11, 0), (10, 11, 0), (11, 11, 0)]):
    dec('cab_muro%d' % i, 'prov_rock_wall_02' if i % 2 else 'prov_rock_wall_01', x, y, giro=giro)
# la vida del patio: banco bajo la ventana, tinaja con flores junto a la puerta, tocón de partir leña
dec('cab_banco', 'banco_castano', 12, 9, dx=0.18, dz=-0.85)
dec('cab_tinaja', 'tinaja_barro', 12, 9, dx=-0.34, dz=-0.88)
dec('cab_maceta', 'prov_flower_pot', 13, 9, dx=0.3, dz=-0.9)
dec('cab_flores0', 'flores_blancas', 10, 9, dx=-0.2, dz=-0.6)
dec('cab_tocon', 'tocon_alto', 16, 8, dx=-0.2)
dec('cab_cartel', 'cartel', 14, 13)
# más densidad con piezas generadas que ya había (Pablo, 12/12): las que tienen cuerpo van aquí, como piezas del mapa;
# lo menudo y sin cuerpo (leña, colmenas, setas, hojarasca, flores) lo pone lugar_cabana.gd (MAS_VIDA).
dec('cab_pila', 'cuenco_piedra', 15, 10, dx=0.25, dz=0.2)       # pila de piedra en el rincón del patio
dec('cab_carro', 'carro_fardos', 18, 9, dz=-0.2)                # el carro, fuera de la cancela
dec('cab_tocon_hueco', 'tocon_hueco', 7, 13)
dec('cab_bayas', 'arbusto_bayas', 5, 7, dx=0.2)
dec('cab_arbusto', 'arbusto_flores', 18, 13)
dec('cab_sauce', 'sauce', 21, 14)                               # un sauce en la orilla, al sur de la pontella
dec('cab_abedul0', 'abedul_amarillo', 5, 13)
dec('cab_abedul1', 'abedul_amarillo', 9, 16)
dec('cab_tocon_roca', 'tocon_roca', 16, 16)
for _p in P[-9:]:
    _x, _y = int(_p.split()[4]), int(_p.split()[5]) - OY
    assert g[_y][_x] in '.,vR', (_p, g[_y][_x])          # ni masa, ni agua, ni senda
# Helechos, bolos con musgo, lajas y charcos: los pone laboratorios/piloto_gen/lugar_cabana.gd con las piezas del piloto.

filas = ['#' * W] * OY + [''.join(f) for f in g] + ['#' * W] * ABAJO
# Las salas de dentro (19/12): casillas g sueltas en el margen sur, rodeadas de masa, detrás de la cámara. Las monta y las enseña
# escenas/puesto_guardabosques_3d.gd (SALAS); aquí van sus casillas y sus piezas (las hojas y la trampilla).
SALAS = {'cabana': (2, 24, 4, 3), 'torre': (20, 24, 3, 3)}          # x, y (en el plano final), ancho, fondo
for _x0, _y0, _w, _h in SALAS.values():
    for _y in range(_y0, _y0 + _h):
        filas[_y] = filas[_y][:_x0] + 'g' * _w + filas[_y][_x0 + _w:]
assert filas[-1] == '#' * W
P.append('; pieza cab_hoja_torre nota 21 24 titulo=Hoja_de_Leonardo flag=cabanaguardabosques.hoja.torre texto='
         'Desde_la_vigía_se_ve_todo_el_bosque._/_Tres_noches_seguidas_vi_la_misma_sombra_bajar_de_las_peñas_del_norte_y_meterse_bajo_tierra.'
         '_/_No_es_un_animal_cualquiera._Es_el_Canouro,_y_su_madriguera_está_más_cerca_de_lo_que_nadie_cree.')
P.append('; pieza cab_hoja_final nota 4 24 titulo=La_última_hoja_de_Leonardo flag=cabanaguardabosques.hoja.final texto='
         'En_Sumicio_nadie_me_creyó,_así_que_lo_haré_solo._/_Llevo_meses_cavando_bajo_la_cabaña,_cada_noche_un_poco_más_cerca_de_la_madriguera_de_la_bestia.'
         '_/_Si_alguien_lee_esto_y_yo_no_he_vuelto,_el_túnel_sigue_abierto:_quita_la_tranca_y_baja_por_la_trampilla._Lleva_fuego.')
P.append('; pieza cab_trampilla salida 5 24 a=PtCanouroJefe:inicio modo=usar marca=no')
assert all(len(f) == W for f in filas)
cab = [
    '; ======================================================================================================================',
    ';  Nivel «CabanaGuardabosques», %d × %d. Lugar único hecho a mano (12/12/2026) desde herramientas/cabana_kit/mapa_cabana.py.' % (W, H + OY + ABAJO),
    ';  La cabaña es la pieza modular arte/piezas/cabana_guardabosques.tscn. Escena: escenas/PruebaCabanaGuardabosques.tscn.',
    '; ======================================================================================================================',
    '; bosque: g camino de tierra · . claro · , hierba corta · v hierba alta (arde) · R losas · b pontella · ~ arroyo · m guardabosques · S inicio',
    ';',
    '; zona 1,1..%d,%d bosque mezcla=0.8 rotulo=La_cabaña_del_guardabosques botin=bosque' % (W - 2, H + OY + ABAJO - 2),
    ';',
    '; pieza inicio entrada 12 %d' % (20 + OY),
]
ruta = os.path.join(R, 'mundo', 'datos_nivel', 'mapas', 'CabanaGuardabosques.txt')
open(ruta, 'w', encoding='utf-8', newline='\n').write('\n'.join(filas + cab + P) + '\n')
print('\n'.join(filas)); print('escrito', ruta, len(P), 'piezas')
