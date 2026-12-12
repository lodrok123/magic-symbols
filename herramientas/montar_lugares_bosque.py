# -*- coding: utf-8 -*-
"""Lugares únicos del bosque 1-9 (12/12/2026, Pablo: «crea del 1-9»). Conceptos: docs/conceptos/lugares_bosque (herramientas/tanda_lugares_bosque.py).

Escribe, por cada lugar:
  mundo/datos_nivel/mapas/<Mapa>.txt                       el lugar, jugable solo (se afina A MANO en este script y se vuelve a ejecutar);
  herramientas/generador_mapas/catalogo/<plantilla>.txt     la plantilla `; tipo lugar` con `; desde_mapa <Mapa>`;
  escenas/Prueba<Mapa>.tscn                                 la escena para jugarlo solo.
PRIMERA PASADA: posiciones, giros y escalas del decorado están puestos mirando las capturas, no jugando.

    python herramientas/montar_lugares_bosque.py
"""
import io, os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = 3      # anillo de árboles alrededor del lugar en su mapa suelto


def p(x, y):
    return '%d %d' % (x + M, y + M)


def c(x, y):
    return '%d,%d' % (x + M, y + M)


def dec(i, modelo, x, y, **k):
    extra = ''.join(' %s=%s' % (a, ('%g' % v) if isinstance(v, float) else v) for a, v in k.items())
    return '; pieza %s decorado %s modelo=%s%s' % (i, p(x, y), modelo, extra)


def lugares():
    L = []
    # ------------------------------------------------------------------ 1
    n = 'lugarbocatuneles.lugar'
    L.append(dict(n=1, mapa='LugarBocaTuneles', cat='lugar_boca_tuneles', titulo='La boca de los túneles', necesita='-', entrada='s', bocas='s e o',
        que='La llegada al bosque: el arco de ladrillo de los Mouros Viajeros en la pared norte, el farol, el carro y los fardos de un viajero, y un cofre con una poción. Sin mecánica.',
        plano=['##...##', '#.....#', '.......', '...g...', '...g...', '#..g..#', '##.S.##'],
        lineas=[dec('arco', 'lost_minearch', 3, 0, dz=-0.35, escala=1.2),
                dec('farol', 'lost_standinglantern', 5, 1, escala=0.55, dx=0.1),
                dec('carro', 'prov_cart', 1, 3, giro=25.0, escala=0.8),
                dec('fardo_a', 'lost_bag_a', 0, 2, dx=0.25, escala=1.3), dec('fardo_b', 'lost_bag_c', 1, 1, dx=-0.2, dz=0.3, escala=1.3, giro=40.0),
                dec('caja_a', 'prov_crate_01', 2, 1, dx=-0.3, escala=0.6, giro=15.0), dec('barril_a', 'prov_barrel', 0, 3, dx=0.2, dz=0.3, escala=0.8),
                dec('tabla', 'cartel', 4, 5, escala=3.2, dx=0.2, giro=-20.0),
                '; pieza cofre cofre %s abierto=%s.cofre da=pocion:1' % (p(5, 3), n)]))
    # ------------------------------------------------------------------ 2
    n = 'lugarraizsangra.lugar'
    L.append(dict(n=2, mapa='LugarRaizSangra', cat='lugar_raiz_sangra', titulo='La raíz que sangra', necesita='fuego', entrada='s', bocas='s',
        que='Una raíz de Giamonios cruza el claro; cuencos de savia a este lado y, al otro, el cofre épico con un fragmento de savia. Se pasa quemando el zarzal del único hueco.',
        plano=['#.......#', '.........', '.........', '....z....', '.........', '.........', '#...S...#'],
        lineas=['; pieza zarza seto %s' % p(4, 3),
                ] + [dec('tronco_%d' % k, 'tronco_seco', int(round(x)), 3, dx=float(x - round(x)), escala=5.0, giro=float(g)) for k, (x, g) in enumerate([(-0.1, 4), (1.5, -5), (6.5, -4), (8.1, 6)])] + [
                dec('cuenco_a', 'campamento_cazo', 2, 4, escala=2.2, dz=0.2), dec('cuenco_b', 'campamento_cazo', 6, 4, escala=2.2, dz=0.2), dec('cuenco_c', 'campamento_cazo', 7, 5, escala=2.0, dx=-0.3),
                dec('tabla', 'cartel', 1, 5, escala=3.2, giro=20.0),
                '; pieza cofre cofre %s modelo=epico abierto=%s.cofre da=fragmento_savia:1' % (p(4, 1), n)]))
    # ------------------------------------------------------------------ 3
    n = 'lugarlaxelaberinto.lugar'
    piedras = [(2, 1, 45), (6, 1, -45), (1, 3, 80), (7, 3, -80), (1, 5, 100), (7, 5, -100), (2, 7, 135), (6, 7, -135)]
    L.append(dict(n=3, mapa='LugarLaxeLaberinto', cat='lugar_laxe_laberinto', titulo='La laxe del laberinto', necesita='fuego+flecha', entrada='s', bocas='n e o',
        que='La losa del laberinto dentro de un corro de piedras fitas: el cofre legendario del glifo Rebote. Dos braseros en el corro: encendidos los dos, aparece un segundo cofre.',
        plano=['##.....##', '#.......#', '.........', '...RRR...', '.T.RRR.T.', '...RRR...', '.........', '#.......#', '##..S..##'],
        lineas=[dec('fita_%d' % k, 'lost_totemstone_b', x, y, giro=float(g), escala=0.95) for k, (x, y, g) in enumerate(piedras)] + [
                dec('laberinto', 'calca_petroglifo_suelo', 4, 5, escala=2.0), dec('espiral_a', 'calca_espiral_suelo', 3, 3), dec('espiral_b', 'calca_espiral_suelo', 5, 3),
                '; pieza cofre cofre %s modelo=legendario glifo=rebote abierto=%s.cofre' % (p(4, 4), n),
                '; pieza br_o brasero %s' % p(1, 4), '; pieza br_e brasero %s' % p(7, 4),
                '; pieza luces contador %s de=%s+%s modelo=totem' % (p(4, 1), c(1, 4), c(7, 4)),
                '; puzle listo cuando=luces.todos hace=flag.poner(%s.hecho)' % n,
                '; pieza premio cofre %s aparece_si=flag.%s.hecho abierto=%s.premio da=oro:40+tonico_tinta:1' % (p(4, 6), n, n)]))
    # ------------------------------------------------------------------ 4
    n = 'lugarfoxolobo.lugar'
    L.append(dict(n=4, mapa='LugarFoxoLobo', cat='lugar_foxo_lobo', titulo='El foxo del lobo', necesita='fuego+flecha', entrada='s', bocas='s',
        que='Dos muros de piedra seca en embudo hasta un foso, con un cofre épico al fondo. Tres lobernos al acecho (no salen al encuentro): el cofre se abre al vencerlos.',
        plano=['###ccc###', '###ccc###', '##.....##', '##.....##', '#.......#', '#.......#', '.........', '.........', '#...S...#'],
        lineas=['; pieza foso cuenca %s celdas=%s..%s' % (p(3, 0), c(3, 0), c(5, 1)),
                dec('muro_o1', 'prov_rock_wall_01', 2, 2, dx=-0.3, dz=0.5, giro=90.0, escala=1.15), dec('muro_e1', 'prov_rock_wall_01', 6, 2, dx=0.3, dz=0.5, giro=270.0, escala=1.15),
                dec('muro_o2', 'prov_rock_wall_01', 1, 4, dx=-0.3, dz=0.5, giro=98.0, escala=1.15), dec('muro_e2', 'prov_rock_wall_01', 7, 4, dx=0.3, dz=0.5, giro=262.0, escala=1.15),
                dec('muro_o3', 'prov_rock_wall_02', 0, 6, dx=-0.2, dz=0.3, giro=105.0, escala=1.15), dec('muro_e3', 'prov_rock_wall_02', 8, 6, dx=0.2, dz=0.3, giro=255.0, escala=1.15),
                '; pieza lb1 loberno %s' % p(1, 6), '; pieza lb2 loberno %s' % p(7, 6), '; pieza lb3 loberno %s' % p(4, 3),
                '; pieza vg vigia %s de=%s..%s flag=%s.limpio sale=no' % (p(2, 2), c(0, 2), c(8, 8), n),
                '; pieza cofre cofre %s modelo=epico abre_si=flag.%s.limpio abierto=%s.cofre da=oro:60+tonico_tinta:1' % (p(4, 2), n, n)]))
    # ------------------------------------------------------------------ 5
    n = 'lugarcortin.lugar'
    muros = [('n1', 3.0, 2, 0), ('n2', 4.0, 2, 0), ('n3', 5.0, 2, 0), ('n4', 6.0, 2, 0), ('n5', 7.0, 2, 0), ('s1', 3.0, 6, 0), ('s2', 3.85, 6, 0), ('s3', 6.15, 6, 0), ('s4', 7.0, 6, 0),
             ('o1', 3, 3.0, 90), ('o2', 3, 4.0, 90), ('o3', 3, 5.0, 90), ('e1', 7, 3.0, 90), ('e2', 7, 4.0, 90), ('e3', 7, 5.0, 90)]
    lin = []
    for i, x, y, g in muros:
        cx, cy = int(round(x)), int(round(y))
        lin.append(dec('cerca_' + i, 'prov_rock_wall_01', cx, cy, dx=float(x - cx), dz=float(y - cy), giro=float(g)))
    L.append(dict(n=5, mapa='LugarCortin', cat='lugar_cortin', titulo='El cortín', necesita='fuego+flecha', entrada='s', bocas='s e o',
        que='Un colmenar cercado con muro de piedra y una puerta estrecha al sur. Fuera, un jabalí con barda de madera (arde). Al vencerlo aparece un cofre entre las colmenas.',
        plano=['##.......##', '#.........#', '...........', '...........', '...........', '...........', '...........', '#.........#', '##...S...##'],
        lineas=lin + ['; pieza colmena_%d colmena %s' % (k, p(x, y)) for k, (x, y) in enumerate([(4, 3), (6, 3), (4, 5), (6, 5)])] + [
                '; pieza jabali verraco %s mira=o barda=madera' % p(9, 4),
                '; puzle gana cuando=jabali.derrotado hace=flag.poner(%s.limpio)' % n,
                '; pieza cofre cofre %s aparece_si=flag.%s.limpio abierto=%s.cofre da=oro:40+seta_asada:2' % (p(5, 4), n, n)]))
    # ------------------------------------------------------------------ 6
    n = 'lugarmuinoribera.lugar'
    L.append(dict(n=6, mapa='LugarMuinoRibera', cat='lugar_muino_ribera', titulo='El muíño de la ribera', necesita='fuego+flecha', entrada='s', bocas='n',
        que='Un molino junto al río. La compuerta del canal se abre con fuego: el agua corre, la rueda gira y el puente se tiende. Cofre en la otra orilla.',
        plano=['.........', '.........', 'ccccccccc', 'ccccccccc', '.........', '.ccccc...', '.........', '#...S...#'],
        lineas=['; pieza rio cuenca %s celdas=%s..%s nivel=0.4 estable=si' % (p(0, 2), c(0, 2), c(8, 3)),
                '; pieza puente puente %s celdas=%s+%s' % (p(6, 3), c(6, 3), c(6, 2)),
                '; puzle tiende cuando=molino.girando hace=puente.tender',
                '; pieza manantial manantial %s caudal=1.5 rampa=no' % p(1, 5),
                '; pieza canal cuenca %s celdas=%s..%s' % (p(2, 5), c(2, 5), c(3, 5)),
                '; pieza molino molino %s umbral=0.3 hechizo=no' % p(2, 5),
                '; pieza compuerta compuerta %s abre_con=fuego' % p(4, 5),
                '; pieza desague cuenca %s fijo=0.02' % p(5, 5),
                dec('casa', 'prov_watermill_house', 7, 5, escala=0.42, dz=-0.1),
                '; pieza cofre cofre %s abierto=%s.cofre da=oro:45+pocion:1' % (p(7, 0), n)]))
    # ------------------------------------------------------------------ 7
    n = 'lugarapostadero.lugar'
    L.append(dict(n=7, mapa='LugarApostaderoBiosbardo', cat='lugar_apostadero_biosbardo', titulo='El apostadero del biosbardo', necesita='fuego', entrada='s', bocas='s',
        que='El saco abierto, el farol apagado y la tabla de la rima. Al encender el farol aparece la nota (un cofre): cogerla pone la flag global.biosbardo.nota, que abre el portón de leño.',
        plano=['#...#', '.....', 'T....', '.....', '#.S.#'],
        lineas=[dec('saco', 'lost_bag_a', 2, 1, escala=2.0), dec('saco_b', 'lost_bag_c', 3, 1, escala=1.4, dx=-0.2, dz=0.3, giro=50.0), dec('monton_paja', 'paja', 1, 1, escala=3.0, dx=0.2, dz=0.2),
                dec('tabla', 'cartel', 4, 2, escala=3.2, giro=-30.0),
                '; pieza farol brasero %s' % p(0, 2),
                '; puzle luz cuando=farol.encendido hace=flag.poner(%s.luz)' % n,
                '; pieza nota cofre %s aparece_si=flag.%s.luz abierto=%s.nota da=oro:15' % (p(2, 2), n, n),
                '; puzle leida cuando=nota.abierto hace=flag.poner(global.biosbardo.nota)']))
    # ------------------------------------------------------------------ 8
    n = 'lugarportonleno.lugar'
    L.append(dict(n=8, mapa='LugarPortonLeno', cat='lugar_porton_leno', titulo='El portón de leño', necesita='-', entrada='s', bocas='n',
        que='La empalizada y la puerta de la subida a Monte Sumicio. La puerta solo se abre con la flag global.biosbardo.nota (la nota del apostadero): ponerlo siempre junto con el apostadero.',
        plano=['####.####', '.........', '.........', '....g....', '....g....', '#...g...#', '##..S..##'],
        lineas=[dec('leno_%d' % x, 'empalizada_sumicio', x, 1, dz=-0.5) for x in (0, 1, 2, 3, 5, 6, 7, 8)] + [
                dec('poste_o', 'lost_totem_a', 3, 1, dz=-0.45, dx=0.45, escala=0.7, giro=90.0), dec('poste_e', 'lost_totem_a', 5, 1, dz=-0.45, dx=-0.45, escala=0.7, giro=90.0),
                dec('roca_o', 'prov_rock_large_01', 1, 3, escala=0.6, giro=30.0), dec('roca_e', 'prov_rock_large_01', 7, 4, escala=0.5, giro=110.0),
                '; pieza porton puerta %s modelo=llave llave=global.biosbardo.nota abierto=%s.porton' % (p(4, 0), n)]))
    # ------------------------------------------------------------------ 9
    n = 'lugarfuentepeto.lugar'
    L.append(dict(n=9, mapa='LugarFuentePeto', cat='lugar_fuente_peto', titulo='La fuente del peto', necesita='-', entrada='s', bocas='n e o',
        que='Un cruce de sendas con un peto de ánimas, una pila con agua y un banco. Ningún enemigo. Curar al beber y fijar la reaparición NO están hechos (no existen como pieza).',
        plano=['##..g..##', '#...g..c#', '....g....', 'ggggggggg', '....g....', '#...g...#', '##..S..##'],
        lineas=[dec('peto', 'prov_shrine', 1, 1, escala=0.6, giro=135.0, dx=0.3, dz=0.3),
                dec('vela_a', 'lost_candle_a', 2, 2, escala=2.0, dx=-0.3, dz=-0.3), dec('vela_b', 'lost_candle_c', 2, 1, escala=2.0, dx=0.3, dz=0.35),
                dec('banco', 'prov_bench', 6, 4, dx=0.3, dz=0.1),
                dec('pila', 'pila_ofrenda', 6, 1, escala=2.2, dx=0.2),
                '; pieza fuente manantial %s caudal=0.3 rampa=no' % p(7, 1),
                '; pieza pila_agua cuenca %s celdas=%s nivel=0.2 estable=si' % (p(7, 1), c(7, 1))]))
    return L


CAB_MAPA = '''; ======================================================================================================================================
;  %s · LUGAR ÚNICO DEL BOSQUE n.º %d · PRIMERA PASADA (12/12/2026). Plantilla: herramientas/generador_mapas/catalogo/%s.txt
;  Concepto: docs/conceptos/lugares_bosque (ficha %d). ESTE ARCHIVO LO ESCRIBE herramientas/montar_lugares_bosque.py: los cambios se hacen allí.
;  %s
;  Se juega solo con escenas/Prueba%s.tscn. La S es la entrada del lugar.
; ======================================================================================================================================'''

CAB_CAT = '''; catalogo %s
; titulo %s
; tipo lugar
; solo_mano si
; bioma bosque
; necesita %s
;  12/12/2026 (Pablo: «crea del 1-9»): LUGAR ÚNICO DEL BOSQUE n.º %d, PRIMERA PASADA. Concepto: docs/conceptos/lugares_bosque (ficha %d).
;  %s
;  El plano y todo su decorado salen de mundo/datos_nivel/mapas/%s.txt cada vez que se genera (lo escribe herramientas/montar_lugares_bosque.py;
;  se juega solo con escenas/Prueba%s.tscn). El decorado son piezas `decorado` (el bosque no lee `; atrezo`).
; validacion pendiente
; desde_mapa %s
; entrada %s
; bocas %s
'''

ESCENA = '''[gd_scene format=3]

[ext_resource type="Script" path="res://presentacion/prueba_test2.gd" id="1_poc"]
[ext_resource type="Script" path="res://escenas/puzle.gd" id="2_pz"]

[node name="Prueba%s" type="Node3D"]
script = ExtResource("1_poc")
fuego_nuevo = true
nivel = "%s"
estilo = "bosque"
zona_luz = "bosque"
agua_fisica = true
agua_corre = false
arqueros = true
kit = "proto_bosques"
decorado_bioma = true
riqueza_suelo = true
semilla_decorado = 19

[node name="Puzles" type="Node" parent="."]
script = ExtResource("2_pz")
'''


def escribir(ruta, texto):
    io.open(os.path.join(RAIZ, ruta), 'w', encoding='utf-8', newline='\n').write(texto)


def main():
    for l in lugares():
        w, h = len(l['plano'][0]), len(l['plano'])
        assert all(len(f) == w for f in l['plano']), l['mapa']
        filas = ['#' * (w + 2 * M)] * M + ['#' * M + f + '#' * M for f in l['plano']] + ['#' * (w + 2 * M)] * M
        zona = '; zona %s..%s bosque mezcla=0.5 nombre=%s rotulo=%s botin=bosque' % (c(0, 0), c(w - 1, h - 1), l['cat'], l['titulo'].replace(' ', '_'))
        cab = CAB_MAPA % (l['titulo'].upper(), l['n'], l['cat'], l['n'], l['que'], l['mapa'])
        escribir('mundo/datos_nivel/mapas/%s.txt' % l['mapa'], '\n'.join(filas + [cab, zona] + l['lineas']) + '\n')
        escribir('herramientas/generador_mapas/catalogo/%s.txt' % l['cat'], CAB_CAT % (l['cat'], l['titulo'], l['necesita'], l['n'], l['n'], l['que'], l['mapa'], l['mapa'], l['mapa'], l['entrada'], l['bocas']))
        escribir('escenas/Prueba%s.tscn' % l['mapa'], ESCENA % (l['mapa'], l['mapa']))
        print('%d %-26s %2d x %d  %d líneas' % (l['n'], l['mapa'], w, h, len(l['lineas'])))


if __name__ == '__main__':
    main()
