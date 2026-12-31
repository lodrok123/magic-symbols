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


def espejar(l):
    """Refleja un lugar de izquierda a derecha: el plano, las casillas de sus piezas (y de `de=`), los `dx` y los giros."""
    import re
    w = len(l['plano'][0])
    tope = w - 1 + 2 * M
    l['plano'] = [f[::-1] for f in l['plano']]
    def una(s):
        s = re.sub(r'^(; pieza \S+ \S+ )(\d+) (\d+)', lambda m: '%s%d %s' % (m.group(1), tope - int(m.group(2)), m.group(3)), s)
        s = re.sub(r'(de=)([\d,+]+)', lambda m: m.group(1) + '+'.join('%d,%s' % (tope - int(a.split(',')[0]), a.split(',')[1]) for a in m.group(2).split('+')), s)
        s = re.sub(r'^(; muros_ruina )(\d+) (\d+) (\d+) (\d+)', lambda m: '%s%d %s %d %s' % (m.group(1), tope - int(m.group(4)), m.group(3), tope - int(m.group(2)), m.group(5)), s)
        s = re.sub(r'( dx=)(-?[\d.]+)', lambda m: '%s%g' % (m.group(1), -float(m.group(2))), s)
        s = re.sub(r'( giro=)(-?[\d.]+)', lambda m: '%s%g' % (m.group(1), -float(m.group(2))), s)
        return s
    l['lineas'] = [una(s) for s in l['lineas']]


def lugares():
    L = []
    # Montaje según las láminas de docs/conceptos/lugares_bosque/arte_estilizado (Pablo, 12/12: «mira las láminas de concepto. Úsalas como referencia al montar»).
    def pena(i, x, y, v=0, **k):
        return dec('pena_%s' % i, 'roca_est_musgo_%d' % v, x, y, **k)

    def hel(i, x, y, **k):
        k.setdefault('escala', 1.8)
        return dec('helecho_%s' % i, 'lost_fern_a', x, y, **k)

    def flor(i, x, y, **k):
        k.setdefault('escala', 4.0)
        return dec('flor_%s' % i, 'lost_violetflowercluster', x, y, **k)
    # ------------------------------------------------------------------ 1
    n = 'lugarbocatuneles.lugar'
    L.append(dict(n=1, mapa='LugarBocaTuneles', cat='lugar_boca_tuneles', titulo='La boca de los túneles', necesita='-', entrada='s', bocas='s e o',
        llegada=(3, 3), salida=(3, 1),          # 12/12: lugar de ENTRADA del nivel: se llega dos casillas delante del arco y bajo el arco se vuelve a la cueva
        que='La llegada al bosque: el arco de los Mouros Viajeros metido entre peñas con musgo, el farol a su izquierda, el carro con los fardos y el cofre del viajero, y la senda que sale del arco. Sin mecánica.',
        plano=['##...##', '#..gg.#', '..ggg..', '..gg...', '...gg..', '#..g..#', '##.S.##'],
        lineas=[dec('arco', 'boca_moura', 3, 1, dz=-0.25, solido='si'),
                pena('fondo', 3, 0, 0, escala=3.1, dz=-0.38),
                pena('a', 2, 0, 1, escala=2.65, dx=-0.25, giro=35),
                pena('b', 4, 0, 4, escala=2.5, dx=0.32, giro=-40),
                pena('c', 1, 1, 2, escala=1.85, dx=0.38, dz=-0.3),
                pena('d', 5, 1, 0, escala=2.2, dx=-0.48, giro=70),
                pena('e', 5, 2, 4, escala=1.35, giro=25),
                pena('f', 5, 4, 2, escala=1.1, dx=0.3),
                dec('carro', 'prov_cart', 1, 2, giro=32, escala=1.45, dx=0.32),
                dec('fardo_a', 'lost_bag_a', 2, 2, dx=-0.12, dz=0.25, escala=1.65),
                dec('fardo_b', 'lost_bag_c', 1, 2, dx=-0.35, dz=0.22, escala=1.65, giro=40),
                dec('caja_a', 'prov_crate_01', 0, 3, dx=0.42, escala=1.1, giro=15),
                hel('a', 4, 1, dx=-0.08, escala=3.4), hel('b', 0, 4, escala=3),
                hel('c', 5, 5, escala=3.4), hel('d', 4, 2, dx=0.34, escala=3),
                hel('e', 2, 1, dx=-0.2, escala=2.4), flor('a', 4, 2, dz=-0.25),
                flor('b', 2, 4, dx=-0.3), flor('c', 5, 3, dx=0.24),
                '; pieza cofre cofre %s abierto=%s.cofre da=pocion:1' % (p(1, 3), n)]))
    # ------------------------------------------------------------------ 2
    n = 'lugarraizsangra.lugar'
    L.append(dict(n=2, mapa='LugarRaizSangra', cat='lugar_raiz_sangra', titulo='La raíz que sangra', necesita='fuego', entrada='s', bocas='s', cerco=4,
        que='Una raíz de Giamonios cruza el claro; bajo su arco, el zarzal y los cuencos de piedra que recogen la savia, y a un lado el atril del que la mide. Al otro lado, por una senda de losas, el cofre épico con un fragmento de savia. Se pasa quemando el zarzal.',
        plano=['#.......#', '.........', '....RR...', '....z....', '....R....', '....R....', '#...S...#'],
        lineas=['; pieza zarza seto %s' % p(4, 3),
                ] + [dec('tronco_%d' % k, 'tronco_seco', int(round(x)), 3, dx=float(x - round(x)), escala=5.0, giro=float(g)) for k, (x, g) in enumerate([(-0.1, 4), (1.5, -5), (6.5, -4), (8.1, 6)])] + [
                dec('cuenco_a', 'cuenco_piedra', 3, 4, escala=2.2, dx=0.2, dz=-0.1), dec('cuenco_b', 'cuenco_piedra', 5, 4, escala=2.2, dx=-0.2, dz=-0.1), dec('cuenco_c', 'cuenco_piedra', 5, 5, escala=1.8, dx=0.2),
                dec('atril', 'prov_crate_01', 1, 4, escala=1.0, giro=20.0, dz=0.2), dec('cuaderno', 'lost_book_a', 1, 4, escala=4.0, dz=0.55, dx=0.3, giro=30.0),
                pena('a', 7, 1, 0, dx=0.2), pena('b', 2, 1, 2, giro=50.0), pena('c', 7, 5, 4), pena('d', 0, 5, 2, dx=0.2, giro=-30.0),
                hel('a', 2, 5), hel('b', 6, 5, dx=0.3, dz=0.2), hel('c', 3, 1), flor('a', 7, 2, dx=-0.3), flor('b', 6, 0),
                '; pieza cofre cofre %s modelo=epico abierto=%s.cofre da=fragmento_savia:1' % (p(6, 1), n)]))
    # ------------------------------------------------------------------ 3
    n = 'lugarlaxelaberinto.lugar'
    # 12/12 (Pablo: «Sí, con Rebote»): el segundo cofre obliga a usar el glifo que da el primero. Geometría PROBADA de la plantilla rebote_brasero_pared: al este del corro,
    # una ventana de dos casillas cerrada por un MURETE de piedra (`decorado … bajo=si`: no se cruza a pie, la flecha pasa por encima) da a una capilla cerrada de 2 x 4; el brasero está en su esquina de arriba, tapado por el muro,
    # y solo lo alcanza una flecha de fuego que rebote en el fondo de la capilla. Todo el lugar va una columna a la izquierda de la primera pasada para caber en un claro de 12.
    piedras = [(3, 1, 0, 0), (2, 1, 4, 20), (4, 1, 2, -20), (1, 2, 2, 45), (5, 2, 4, -45), (0, 3, 0, 80), (6, 3, 2, -80), (0, 5, 4, 100), (6, 5, 0, -100), (1, 6, 2, 135), (5, 6, 4, -135), (2, 7, 0, 160), (4, 7, 2, -160)]
    L.append(dict(n=3, mapa='LugarLaxeLaberinto', cat='lugar_laxe_laberinto', titulo='La laxe del laberinto', necesita='fuego+flecha', entrada='s', bocas='n e', recorte_entero=True,
        que='La losa del laberinto dentro de un corro de piedras fitas con musgo: en el centro, el cofre legendario del glifo Rebote. Al este, tras un murete de piedra, una capilla cerrada con un brasero que no se ve desde ninguna casilla: solo lo enciende una flecha de fuego CON REBOTE contra el fondo de la capilla (desde 7,4 hacia 12,1). Encendido, aparece un segundo cofre a la entrada del laberinto. Los dos braseros del corro nacen encendidos (adorno).',
        plano=['#.....######', '.T...T.##TR#', '........#RR#', '..RRR...RRR#', '..RRR...RRR#', '..RRR..#####', '...R...#####', '.......#####', '#..S..######'],
        lineas=[pena('f%d' % k, x, y, v, giro=float(g), escala=1.4) for k, (x, y, v, g) in enumerate(piedras)] + [
                dec('laberinto', 'calca_petroglifo_suelo', 3, 4, escala=3.0),
                '; pieza cofre cofre %s modelo=legendario glifo=rebote abierto=%s.cofre' % (p(3, 4), n),
                '; pieza br_o brasero %s encendido=si' % p(1, 1), '; pieza br_e brasero %s encendido=si' % p(5, 1),
                # 12/12 (Pablo: «para los muros usa muros rectos de ruinas, que se siente más lógico si rebotan»): la capilla es de muro de ruina (`; muros_ruina`) y el murete, el muro BAJO del mismo pack
                dec('murete_a', 'ss_wall_dmg_02', 8, 3, giro=90.0, bajo='si'), dec('murete_b', 'ss_wall_dmg_02', 8, 4, giro=90.0, bajo='si'),     # 17/12 (Pablo, ejemplo de la pared rota): el paso de la llama es la pared rota, no el muro bajo
                '; muros_ruina %s %s' % (p(7, 0), p(11, 5)),
                '; pieza br_capilla brasero %s' % p(9, 1),
                '; pieza luces contador %s de=%s modelo=totem solido=si' % (p(3, 0), c(9, 1)),
                '; puzle listo cuando=luces.todos hace=flag.poner(%s.hecho)' % n,
                hel('a', 0, 7, dx=-0.1), hel('b', 6, 7), flor('a', 1, 7, dx=0.3), flor('b', 6, 2),
                '; pieza premio cofre %s aparece_si=flag.%s.hecho abierto=%s.premio da=oro:40+tonico_tinta:1' % (p(3, 6), n, n)]))
    espejar(L[-1])      # 12/12: la capilla al OESTE: en el claro del Bosque 01 la senda pasa por el este y el muro del fondo la cortaba
    # ------------------------------------------------------------------ 3b
    # 31/12/2026 (Pablo: «daría a rebote aproximadamente a la mitad del nivel con un puzzle dedicado simple para practicar y uno o dos más complejos»): la MISMA laxe SIN la capilla, para el Bosque 01
    # regenerado. Allí la práctica es una sala aparte (plantilla b1_rebote_practica) y la capilla, que es más difícil, saldría antes que la fácil. La laxe con capilla no se toca.
    n = 'lugarlaxecorro.lugar'
    L.append(dict(n=3, mapa='LugarLaxeCorro', cat='lugar_laxe_corro', titulo='La laxe del laberinto', necesita='-', entrada='s', bocas='n e o',
        que='La losa del laberinto dentro de un corro de piedras fitas con musgo: en el centro, el cofre legendario del glifo Rebote. Es la laxe de siempre SIN la capilla (31/12): el rebote se practica en la sala de al lado (b1_rebote_practica). Los dos braseros del corro nacen encendidos (adorno) y falta la piedra del norte: por ahí sigue el camino.',
        plano=['#.....#', '.T...T.', '.......', '..RRR..', '..RRR..', '..RRR..', '...R...', '.......', '#..S..#'],
        lineas=[pena('f%d' % k, x, y, v, giro=float(g), escala=1.4) for k, (x, y, v, g) in enumerate(piedras) if k != 0] + [
                dec('laberinto', 'calca_petroglifo_suelo', 3, 4, escala=3.0),
                '; pieza cofre cofre %s modelo=legendario glifo=rebote abierto=%s.cofre' % (p(3, 4), n),
                '; pieza br_o brasero %s encendido=si' % p(1, 1), '; pieza br_e brasero %s encendido=si' % p(5, 1),
                hel('a', 0, 7, dx=-0.1), hel('b', 6, 7), flor('a', 1, 7, dx=0.3), flor('b', 6, 2)]))
    # ------------------------------------------------------------------ 4
    n = 'lugarfoxolobo.lugar'
    L.append(dict(n=4, mapa='LugarFoxoLobo', cat='lugar_foxo_lobo', titulo='El foxo del lobo', necesita='fuego+flecha', entrada='s', bocas='s',
        que='Dos muros de piedra seca en embudo hasta el foso; detrás del foso, el cofre épico, al que se llega bordeándolo. Tres lobernos al acecho (no salen al encuentro): el cofre se abre al vencerlos.',
        plano=['###...###', '##.....##', '#..ccc..#', '#..ccc..#',      # 13/12: fila 1 abierta a los lados: al cofre se llega BORDEANDO el foso (antes solo pisándolo)
                '#.......#', '#.......#', '.........', '.........', '#...S...#'],
        lineas=['; pieza foso cuenca %s celdas=%s..%s' % (p(3, 2), c(3, 2), c(5, 3)),
                # 13/12: los muros del embudo, una casilla más afuera: junto al foso cerraban el paso que lo bordea (una pieza de decorado cierra su casilla, y no se puede poner sobre pared)
                dec('muro_o0', 'prov_rock_wall_01', 1, 2, dx=-0.3, giro=90.0, escala=1.1), dec('muro_e0', 'prov_rock_wall_01', 7, 2, dx=0.3, giro=270.0, escala=1.1),
                dec('muro_o1', 'prov_rock_wall_01', 1, 3, dx=-0.3, giro=90.0, escala=1.1), dec('muro_e1', 'prov_rock_wall_01', 7, 3, dx=0.3, giro=270.0, escala=1.1),
                dec('muro_o2', 'prov_rock_wall_01', 1, 4, dx=-0.35, dz=0.4, giro=100.0, escala=1.15), dec('muro_e2', 'prov_rock_wall_01', 7, 4, dx=0.35, dz=0.4, giro=260.0, escala=1.15),
                dec('muro_o3', 'prov_rock_wall_02', 0, 6, dx=-0.2, dz=0.2, giro=108.0, escala=1.15), dec('muro_e3', 'prov_rock_wall_02', 8, 6, dx=0.2, dz=0.2, giro=252.0, escala=1.15),
                pena('a', 3, 0, 0, dx=-0.2, dz=-0.2), pena('b', 5, 0, 2, dx=0.2, dz=-0.2, giro=60.0),
                hel('a', 1, 7), hel('b', 7, 7, dx=0.2), flor('a', 2, 5, dx=-0.2), flor('b', 6, 4, dx=0.3),
                '; pieza lb1 loberno %s' % p(1, 6), '; pieza lb2 loberno %s' % p(7, 6), '; pieza lb3 loberno %s' % p(4, 5),
                '; pieza vg vigia %s de=%s..%s flag=%s.limpio sale=no' % (p(2, 4), c(0, 2), c(8, 8), n),
                '; pieza cofre cofre %s modelo=epico abre_si=flag.%s.limpio abierto=%s.cofre da=oro:60+tonico_tinta:1' % (p(4, 1), n, n)]))
    # ------------------------------------------------------------------ 5
    n = 'lugarcortin.lugar'
    muros = [('n1', 4.0, 2, 0), ('n2', 5.0, 2, 0), ('n3', 6.0, 2, 0), ('ne', 7.2, 2.4, -45), ('e1', 7.7, 3.5, 90), ('e2', 7.7, 4.5, 90), ('se', 7.2, 5.6, 45),
             ('s2', 6.2, 6, 0), ('s1', 3.8, 6, 0), ('so', 2.8, 5.6, -45), ('o1', 2.3, 3.5, 90), ('o2', 2.3, 4.5, 90), ('no', 2.8, 2.4, 45)]
    lin = []
    for i, x, y, g in muros:
        cx, cy = int(round(x)), int(round(y))
        lin.append(dec('cerca_' + i, 'prov_rock_wall_01', cx, cy, dx=float(x - cx), dz=float(y - cy), giro=float(g)))
    L.append(dict(n=5, mapa='LugarCortin', cat='lugar_cortin', titulo='El cortín', necesita='fuego+flecha', entrada='s', bocas='s e o',
        que='Un colmenar dentro de un cerco redondo de piedra con su portilla de madera abierta al sur. Fuera, junto a un tramo de valla, hoza un jabalí con barda de madera (arde). Al vencerlo aparece un cofre entre las colmenas.',
        plano=['##.......##', '#.........#', '...........', '...........', '...........', '...........', '...........', '#.........#', '##...S...##'],
        lineas=lin + ['; pieza colmena_%d colmena %s arbol=no solido=si' % (k, p(x, y)) for k, (x, y) in enumerate([(4, 3), (5, 3), (6, 3), (4, 5), (6, 5), (3, 4), (7, 4)])] + [
                dec('portilla', 'prov_door', 4, 6, dx=0.45, dz=0.4, giro=70.0, escala=2.0, solido='si'),
                dec('jamba_o', 'prov_rockbrick_medium_01', 4, 6, dx=0.4, escala=1.2, giro=90.0, solido='si'), dec('jamba_e', 'prov_rockbrick_medium_01', 6, 6, dx=-0.4, escala=1.2, giro=90.0, solido='si'),
                dec('valla_a', 'prov_fence_01', 2, 6, dz=-0.45, escala=1.2, solido='si'), dec('valla_b', 'prov_fence_01', 1, 5, dz=0.4, dx=-0.1, escala=1.2),
                pena('a', 9, 2, 2), pena('b', 0, 3, 4, dx=0.2), hel('a', 8, 6), hel('b', 9, 5, dx=0.2), hel('c', 1, 2),
                flor('a', 5, 5, dz=0.2), flor('b', 3, 3, dx=0.3), flor('c', 7, 5, dx=-0.3, dz=-0.3), flor('d', 5, 2, dz=0.45),
                '; pieza jabali verraco %s mira=e barda=madera' % p(1, 6),
                '; puzle gana cuando=jabali.derrotado hace=flag.poner(%s.limpio)' % n,
                '; pieza cofre cofre %s aparece_si=flag.%s.limpio abierto=%s.cofre da=oro:40+seta_asada:2' % (p(5, 4), n, n)]))
    # ------------------------------------------------------------------ 6
    n = 'lugarmuinoribera.lugar'
    L.append(dict(n=6, mapa='LugarMuinoRibera', cat='lugar_muino_ribera', titulo='El muíño de la ribera', necesita='agua+flecha', entrada='s', bocas='s', cerco=6,      # 13/12: desvío con premio, cerrado por detrás (con salida al norte, en el bosque se llegaba al cofre por otro camino)
        que='El molino al otro lado del río, con su canal: la compuerta a la izquierda y la rueda pegada a la casa. Desde el espigón de losa que se mete en el río, AGUA con DOS flechas (a 3 casillas una sola no llega) abre la compuerta (el fuego se apaga al cruzar el río; la ficha pide «agua → paso»): el agua corre, la rueda gira y el puente se tiende. Cofre y salida en la otra orilla.',
        # 12/12: un espigón de losa (4,5) se mete una casilla en el río frente a la compuerta: desde él la compuerta queda a 3 casillas (medido: a 4, una flecha sola no llega; hacen falta tres)
        # 13/12 (Pablo: «no me gusta el suelo así, no queda natural»): el río es agua `~` (orilla natural del bosque: playa y talud irregulares) en vez de una cuenca a escuadra,
        # y el canal ya no acaba en un foso seco en mitad de la hierba: cruza el claro de bosque a bosque y desagua entre los árboles del oeste. NO puede desaguar en el río:
        # medido, el río `~` tiene 0,90 de agua y un sumidero pegado lo vacía (0,03); y a su mismo nivel el canal no tendría caída y la rueda no giraría.
        # El cofre baja a la franja entre el canal y el río (al norte del canal ya no se llega: queda la casa).
        plano=['.........', '.........', 'ccccccccc', '.........', '~~~~~~~~~', '~~~~R~~~~', '....R....', '.........', '#...S...#'],
        lineas=['; pieza puente puente %s celdas=%s+%s' % (p(1, 5), c(1, 5), c(1, 4)),
                '; puzle tiende cuando=molino.girando hace=puente.tender',
                '; pieza manantial manantial %s caudal=1.5 rampa=no' % p(7, 2),
                '; pieza canal cuenca %s celdas=%s..%s nivel=0.85' % (p(6, 2), c(5, 2), c(7, 2)),      # 12/12: nace LLENO (medido: se asienta en 0,98-1,0): si se llena al cargar, la oleada gira la rueda y tiende el puente sola
                '; pieza molino molino %s umbral=0.3 hechizo=no vertical=no' % p(6, 2),      # 12/12: el canal corre de este a oeste: la rueda en ese plano (si no, no gira)
                '; pieza compuerta compuerta %s abre_con=agua modelo=esclusa' % p(4, 2),
                '; pieza tramo cuenca %s celdas=%s..%s' % (p(1, 2), c(1, 2), c(3, 2)),
                '; pieza desague cuenca %s fijo=0.02' % p(0, 2),
                '; pieza rebose cuenca %s fijo=0.85' % p(8, 2),      # 12/12: rebosadero tras el manantial: sin él el canal cerrado desborda sin parar y encharca toda la orilla
                dec('casa', 'prov_watermill_house', 7, 1, escala=0.42, dz=-0.15, dx=0.2),
                pena('a', 0, 3, 0, dx=0.1), pena('b', 8, 6, 2, giro=40.0), pena('c', 2, 6, 4, dz=-0.3), pena('d', 1, 1, 2, giro=-30.0),
                hel('a', 0, 7), hel('b', 7, 7), hel('c', 5, 6, dz=-0.3), flor('a', 3, 3, dx=0.3), flor('b', 0, 1),
                '; pieza cofre cofre %s abierto=%s.cofre da=oro:45+pocion:1' % (p(6, 3), n)]))
    # ------------------------------------------------------------------ 7
    n = 'lugarapostadero.lugar'
    L.append(dict(n=7, mapa='LugarApostaderoBiosbardo', cat='lugar_apostadero_biosbardo', titulo='El apostadero del biosbardo', necesita='fuego', entrada='s', bocas='s',
        que='La tabla de la rima con el farol apagado a su lado, el saco abierto en medio y una peña detrás. Al encender el farol aparece la nota (un cofre) junto al saco: cogerla pone la flag global.biosbardo.nota, que abre el portón de leño.',
        plano=['#...#', '.....', 'T....', '.....', '#.S.#'],
        lineas=[pena('a', 2, 0, 0, escala=1.3, dz=0.1), pena('b', 3, 0, 4, dx=0.3, dz=0.2),
                dec('tabla', 'cartel', 0, 1, escala=3.6, giro=25.0, dx=0.2, dz=0.3),
                dec('saco', 'lost_bag_a', 2, 1, escala=2.4, dz=0.35), dec('saco_b', 'lost_bag_c', 3, 1, escala=1.4, dx=-0.1, dz=0.45, giro=50.0, solido='si'), dec('monton_paja', 'paja', 1, 1, escala=2.6, dx=0.35, dz=0.0, solido='si'),
                hel('a', 4, 3), hel('b', 1, 4, dx=-0.2, dz=0.2), hel('c', 4, 1, dx=0.2),
                '; pieza farol brasero %s' % p(0, 2),
                '; puzle luz cuando=farol.encendido hace=flag.poner(%s.luz)' % n,
                '; pieza nota cofre %s aparece_si=flag.%s.luz abierto=%s.nota da=oro:15' % (p(2, 2), n, n),
                '; puzle leida cuando=nota.abierto hace=flag.poner(global.biosbardo.nota)']))
    # ------------------------------------------------------------------ 8
    n = 'lugarportonleno.lugar'
    L.append(dict(n=8, mapa='LugarPortonLeno', cat='lugar_porton_leno', titulo='El portón de leño', necesita='-', entrada='s', bocas='s',
        llegada=(4, 2), salida=(4, -1), arriba='####.####',   # 12/12: lugar de SALIDA del nivel: la salida, una casilla detrás del portón (fila de más, en el margen)
        que='La empalizada de la subida a Monte Sumicio sobre un lomo de peñas, con una senda de losas hasta la puerta. La puerta solo se abre con la flag global.biosbardo.nota (la nota del apostadero): ponerlo siempre junto con el apostadero.',
        plano=['####.####', '....R....', '....R....', '....R....', '....R....', '#...R...#', '##..S..##'],
        lineas=[dec('leno_%d' % x, 'empalizada_sumicio', x, 1, dz=-0.5, solido='si') for x in (0, 1, 2, 3, 5, 6, 7, 8)] + [
                dec('poste_o', 'lost_totem_a', 3, 1, dz=-0.45, dx=0.45, escala=0.7, giro=90.0, solido='si'), dec('poste_e', 'lost_totem_a', 5, 1, dz=-0.45, dx=-0.45, escala=0.7, giro=90.0, solido='si'),
                pena('a', 3, 2, 0, dx=-0.2, dz=-0.1, escala=1.2), pena('b', 5, 2, 0, dx=0.25, dz=-0.1, escala=1.2, giro=90.0),
                pena('c', 2, 2, 0, dz=0.1, dx=0.1, giro=30.0, escala=1.5), pena('d', 6, 2, 0, dz=0.1, dx=0.1, giro=-50.0, escala=1.4), pena('e', 1, 2, 0, giro=120.0, escala=1.1), pena('f', 7, 2, 0, dx=0.2, dz=-0.1, giro=200.0),
                pena('g', 3, 3, 0, dx=-0.1, dz=0.1, escala=0.8, giro=75.0), pena('h', 5, 3, 0, dx=0.3, dz=0.1, escala=0.75, giro=160.0),
                hel('a', 1, 4), hel('b', 7, 4), hel('c', 2, 5, dx=0.2), flor('a', 6, 5), flor('b', 0, 3, dx=0.3),
                '; pieza porton puerta %s modelo=llave llave=global.biosbardo.nota abierto=%s.porton' % (p(4, 0), n)]))
    # ------------------------------------------------------------------ 9
    n = 'lugarfuentepeto.lugar'
    L.append(dict(n=9, mapa='LugarFuentePeto', cat='lugar_fuente_peto', titulo='La fuente del peto', necesita='-', entrada='s', bocas='n e o',
        que='Un cruce de sendas. En una esquina, juntos y arrimados a las peñas: el peto de ánimas con su vela, la fuente con su pila y un banco de piedra delante. Ningún enemigo. Curar al beber y fijar la reaparición NO están hechos (no existen como pieza).',
        plano=['##..g..##', '#...g.c.#', '....g....', 'ggggggggg', '....g....', '#...g...#', '##..S..##'],
        lineas=[dec('peto', 'prov_shrine', 7, 1, escala=0.9, giro=225.0, dx=0.1, dz=-0.1),
                dec('vela_a', 'lost_candle_a', 7, 2, escala=2.0, dx=-0.1, dz=-0.3), dec('vela_b', 'lost_candle_c', 7, 2, escala=2.0, dx=0.3, dz=-0.2),
                dec('banco', 'lost_bench', 6, 2, dx=0.1, dz=0.25, escala=1.4),
                dec('pila', 'pila_ofrenda', 5, 1, escala=1.3, dx=0.4, solido='si'),
                pena('a', 6, 0, 0, dz=0.1), pena('b', 5, 0, 2, dx=0.2, giro=40.0), pena('c', 8, 2, 4, dx=0.1), pena('d', 1, 1, 2, giro=-30.0),
                hel('a', 5, 2, dx=0.2, dz=-0.2), hel('b', 2, 1), hel('c', 1, 5, dx=0.3), hel('d', 7, 5), flor('a', 8, 2, dx=-0.2, dz=0.3, escala=5.0), flor('b', 2, 4, dx=0.2),
                '; pieza fuente manantial %s caudal=0.3 rampa=no' % p(6, 1),
                '; pieza pila_agua cuenca %s celdas=%s nivel=0.2 estable=si' % (p(6, 1), c(6, 1))]))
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
        if l.get('arriba'):
            filas[M - 1] = '#' * M + l['arriba'] + '#' * M      # una fila de más encima del plano (la casilla de la salida del nivel), sin mover las demás
        papel = ''
        if l.get('llegada'):
            papel += '; llegada %s\n' % p(*l['llegada'])
        if l.get('salida'):
            papel += '; salida_en %s\n' % p(*l['salida'])
        if l.get('cerco'):
            # 13/12: el lugar lleva SU PROPIO cerco de pared en sus `cerco` primeras filas (una columna a cada lado y una fila encima, del anillo del mapa suelto). Sin él, en un claro
            # más ancho que el lugar se rodea por los lados y el puzle se salta (medido en los bosques: la raíz y el muíño). De la fila `cerco` hacia abajo, los lados quedan abiertos.
            for y in range(M + l['cerco'], M + h):
                filas[y] = filas[y][:M - 1] + '.' + filas[y][M:M + w] + '.' + filas[y][M + w + 1:]
            papel += '; recorte %d %d %d %d\n' % (M - 1, M - 1, M + w, M + h - 1)
        if l.get('recorte_entero'):
            # 12/12: el generador recorta el lugar a lo que no es pared; con esto se lleva el plano ENTERO (la laxe necesita el muro del fondo de su capilla, que es la última columna)
            papel += '; recorte %d %d %d %d\n' % (M, M, M + w - 1, M + h - 1)
        zona = '; zona %s..%s bosque mezcla=0.5 nombre=%s rotulo=%s botin=bosque' % (c(0, 0), c(w - 1, h - 1), l['cat'], l['titulo'].replace(' ', '_'))
        cab = CAB_MAPA % (l['titulo'].upper(), l['n'], l['cat'], l['n'], l['que'], l['mapa'])
        escribir('mundo/datos_nivel/mapas/%s.txt' % l['mapa'], '\n'.join(filas + [cab, zona] + l['lineas']) + '\n')
        escribir('herramientas/generador_mapas/catalogo/%s.txt' % l['cat'], CAB_CAT % (l['cat'], l['titulo'], l['necesita'], l['n'], l['n'], l['que'], l['mapa'], l['mapa'], l['mapa'], l['entrada'], l['bocas']) + papel)
        escribir('escenas/Prueba%s.tscn' % l['mapa'], ESCENA % (l['mapa'], l['mapa']))
        print('%d %-26s %2d x %d  %d líneas' % (l['n'], l['mapa'], w, h, len(l['lineas'])))


if __name__ == '__main__':
    main()
