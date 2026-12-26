# -*- coding: utf-8 -*-
"""Cerrojos con más miga para Gondemunde (25/12/2026, Pablo: «daría una vuelta a cómo hacemos los cerrojos […] el enfoque es correcto pero podemos complicarlo más»).
Nivel de PRUEBA GondCerrojos: cuatro salas sin validar que NO están en la ruta. Mismo formato que montar_gondemunde.py, de donde salen `sala`, `colocar` y `Nivel`.
Escribe el mapa, su escena, las plantillas gq_*.txt y docs/conceptos/gondemunde_cerrojos/salas.json (lo lee prueba_gondemunde_salas.gd con json=…).

    python herramientas/montar_cerrojos.py
"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import montar_gondemunde as g

FECHA = '25/12/2026'
NUEVAS = ['gq_lenguas', 'gq_pozo', 'gq_tablas', 'gq_maestro']

# ---- 1 · presenta el cerrojo: dos lenguas de bronce cruzan la puerta y cada una cede por su física ----
g.sala('gq_lenguas', titulo='La puerta de las dos lenguas', tipo='premio', necesita='fuego+flecha+agua | fuego+agua+haz | fuego+agua+muro', forma='cantidad y puntería', resuelto='rj.abierta', fecha=FECHA,
       abandono='pegado y rajado', que='Dos barras de bronce cruzan la puerta. Una está pegada con pez; la otra la retira un flotador, y su cuenco gotea.',
       alternativas=['Llenar el cuenco sin mojar la pez y después calentarla.', 'Calentar la pez y llenar el cuenco de una vez antes de que se enfríe.'],
       plano='''
#########
####.####
####R####
#.......#
#.......#
#.......#
#.......#
####.####''',
       piezas='''
; pieza cofre cofre 4 1 abierto=$NIVEL.$ID.cofre da=oro:45+pocion:1
; pieza rj puerta 4 2 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza la lengua 3 3 tipo=pez reja=rj flag=$NIVEL.$ID.puerta
; pieza lb lengua 5 3 tipo=cuenco reja=rj flag=$NIVEL.$ID.puerta
; pieza cierre logica 4 2 modo=y entradas=la.suelta+lb.suelta memoria=si
; puzle abre cuando=cierre.activado hace=rj.abrir y=la.fijar y=lb.fijar''',
       pruebas='''
solucion A: golpe agua lb con linea_x desde 5:5 | reposo 0.5 | golpe fuego la con flecha desde 3:5 | espera rj abierta | max 6 | abre cofre
solucion B: golpe fuego la con flecha desde 3:5 | reposo 0.5 | golpe agua lb con linea_x desde 5:5 | espera rj abierta | max 6 | abre cofre
solucion C: golpe agua lb con linea_z desde 5:4 | reposo 0.5 | golpe fuego la con ninguno desde 3:4 | espera rj abierta | max 6 | abre cofre
nada: nunca rj abierta | durante 4
nada_solo_fuego: golpe fuego la con flecha desde 3:5 | nunca rj abierta | durante 5
nada_solo_agua: golpe agua lb con linea_x desde 5:5 sostener 1.5 | nunca rj abierta | durante 6
nada_flecha: golpe agua lb con flecha desde 5:5 | reposo 0.5 | golpe fuego la con flecha desde 3:5 | nunca rj abierta | durante 5
nada_ancho: golpe fuego la con flecha desde 3:5 | reposo 0.5 | golpe agua 4:3 con linea_z+linea_z+linea_z desde 4:4 | nunca rj abierta | durante 5''')

# ---- 2 · la fuga ----
g.sala('gq_pozo', titulo='El pozo rajado', tipo='premio', necesita='fuego+flecha+agua | agua+haz | agua+muro', forma='cerrar la fuga o ganarle', resuelto='rj.abierta', fecha=FECHA,
       abandono='abierto', que='El caño aún da agua, pero la compuerta del desagüe quedó colgada de su soga y el pozo se vacía por ahí.',
       alternativas=['Quemar la soga: el tablero cae, tapa el desagüe y el caño basta.', 'Dejarla abierta y echar más agua de la que se pierde.'],
       plano='''
###########
#####.#####
#####R#####
#.........#
####ccc####
####ccccc##
####ccc...#
#.........#
#.........#
#####.#####''',
       piezas='''
; pieza cofre cofre 5 1 abierto=$NIVEL.$ID.cofre da=oro:45+tonico_tinta:1
; pieza rj puerta 5 2 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza pozo cuenca 4 4 celdas=4,4..6,6 nivel=0.25
; pieza desague cuenca 8 5 fijo=0.02
; pieza tapa compuerta 7 5 modelo=guillotina abierta=si caudal=8
; pieza cano manantial 4 4 caudal=6 volumen=0 rampa=no inicia=no
; pieza tablas puente_tablas 5 6 celdas=5,6+5,5+5,4 margen=0.2
; pieza embudo pulsador 2 7 modo=agua rearme=2
; puzle llena cuando=embudo.pulsado hace=cano.abrir_cauce(6,90)
; pieza firme logica 5 2 modo=no entradas=tablas.a_ras demora=1.5
; puzle abre cuando=firme.desactivado hace=rj.abrir''',
       pruebas='''
solucion A: golpe fuego tapa con flecha desde 7:7 | espera tapa cerrada | golpe agua embudo con flecha desde 4:7 | espera tablas a_ras | espera rj abierta | max 40 | cruza 5:8 a 5:3 | abre cofre
solucion B: golpe agua embudo con flecha desde 4:7 | golpe agua 5:5 con linea_x+linea_x desde 5:7 sostener 2.9 | reposo 2 | golpe agua 5:5 con linea_x+linea_x desde 5:7 sostener 2.9 | reposo 2 | golpe agua 5:5 con linea_x+linea_x desde 5:7 sostener 2.9 | espera tablas a_ras | espera rj abierta | max 20 | cruza 5:8 a 5:3 | abre cofre
nada: nunca tablas a_ras | durante 6
nada_solo_cano: golpe agua embudo con flecha desde 4:7 | nunca tablas a_ras | durante 30
nada_solo_tapa: golpe fuego tapa con flecha desde 7:7 | nunca tablas a_ras | durante 10
nada_solo_haz: golpe agua 5:5 con linea_x+linea_x desde 5:7 sostener 2.9 | reposo 0.7 | golpe agua 5:5 con linea_x+linea_x desde 5:7 sostener 2.9 | reposo 0.7 | golpe agua 5:5 con linea_x+linea_x desde 5:7 sostener 2.9 | nunca rj abierta | durante 3''')

# ---- 3 · las tablas que ceden ----
g.sala('gq_tablas', titulo='La acequia de tablas', tipo='premio', necesita='fuego+flecha | agua+flecha | agua+haz', forma='golpe, fuego o peso del agua', resuelto='rj.abierta', fecha=FECHA,
       abandono='tapiado', que='Cerraron la acequia con tablas y ahí siguen, podridas, aguantando el agua. Al otro lado, el flotador de la puerta está en seco.',
       alternativas=['Quemarlas: mojadas arden mal.', 'Golpearlas con agua hasta que salten.', 'Echar más agua detrás: su propio peso las revienta.', 'Llenar el lado seco con agua propia.'],
       plano='''
###########
#########.#
#########R#
#.........#
#cccccccc.#
#cccc.ccc.#
#.........#
#.........#
#####.#####''',
       piezas='''
; pieza cofre cofre 9 1 abierto=$NIVEL.$ID.cofre da=oro:45+pocion:1
; pieza rj puerta 9 2 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza alta cuenca 1 4 celdas=1,4..4,5 nivel=0.7
; pieza baja cuenca 6 4 celdas=6,4..8,5
; pieza tb compuerta 5 4 modelo=tablas presion=0.75
; pieza ma nivel 8 4 objetivo=0.33
; puzle abre cuando=ma.alcanzado hace=rj.abrir''',
       pruebas='''
solucion A: golpe fuego tb con flecha desde 5:6 | reposo 1 | golpe fuego tb con flecha desde 5:6 | reposo 1 | golpe fuego tb con flecha desde 5:6 | reposo 1 | golpe fuego tb con flecha desde 5:6 | espera tb abierta | espera rj abierta | max 14 | abre cofre
solucion B: golpe agua 3:5 con linea_x desde 3:6 sostener 2.9 | reposo 1 | golpe agua 3:5 con linea_x desde 3:6 sostener 2.9 | espera tb abierta | espera rj abierta | max 20 | abre cofre
nada: nunca tb abierta | durante 12
nada_una: golpe fuego tb con flecha desde 5:6 | nunca tb abierta | durante 6
nada_poca: golpe agua 7:4 con linea_x desde 7:6 | nunca rj abierta | durante 6''')

# ---- 4 · todo junto ----
g.sala('gq_maestro', titulo='La casa del maestro de aguas', tipo='premio', necesita='fuego+flecha+agua | fuego+agua+haz', forma='orden y tiempo', resuelto='rj.abierta', fecha=FECHA,
       abandono='seco y pegado', que='El flotador de la puerta necesita la riada que guardan las tablas, y el desagüe de la pileta quedó abierto: el agua pasa y se va. La otra lengua sigue pegada con pez.',
       alternativas=['Soltar la riada y calentar la pez mientras el flotador aguanta arriba.', 'Calentar la pez cuando las tablas estén a punto de reventar.', 'Quemar la soga del desagüe para que la pileta guarde el agua, y hacerlo todo sin prisa.', 'Llenar la pileta con agua propia y calentar la pez.'],
       plano='''
#############
##########.##
##########R##
#...........#
#cccc.cc....#
#ccccccccc..#
#...........#
#...........#
#####.#######''',
       piezas='''
; pieza cofre cofre 10 1 abierto=$NIVEL.$ID.cofre da=oro:60+tonico_tinta:1
; pieza rj puerta 10 2 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza alta cuenca 1 4 celdas=1,4..4,5 nivel=0.7
; pieza pileta cuenca 6 4 celdas=6,4..7,5
; pieza raja compuerta 8 5 modelo=guillotina abierta=si caudal=1.5
; pieza desague cuenca 9 5 fijo=0.02
; pieza tb compuerta 5 5 modelo=tablas presion=0.75
; pieza ma nivel 7 4 objetivo=0.34
; pieza la lengua 9 3 tipo=pez reja=rj flag=$NIVEL.$ID.puerta
; pieza cano manantial 1 4 caudal=5 volumen=0 rampa=no inicia=no
; pieza embudo pulsador 1 7 modo=agua rearme=2
; pieza cierre logica 10 2 modo=y entradas=ma.alcanzado+la.suelta memoria=si
; puzle llena cuando=embudo.pulsado hace=cano.abrir_cauce(5,40)
; puzle abre cuando=cierre.activado hace=rj.abrir y=la.fijar''',
       pruebas='''
solucion A: golpe agua embudo con flecha desde 3:7 | espera tb abierta | espera ma alcanzado | max 40 | golpe fuego la con flecha desde 9:6 | espera rj abierta | max 25 | abre cofre
solucion B: golpe agua 6:4 con linea_x+linea_x desde 6:6 sostener 2.9 | golpe fuego la con flecha desde 9:6 | espera rj abierta | max 8 | abre cofre
solucion C_segundo_intento: golpe agua embudo con flecha desde 3:7 | espera tb abierta | reposo 25 | golpe agua embudo con flecha desde 3:7 | espera ma alcanzado | golpe fuego la con flecha desde 9:6 | espera rj abierta | max 25 | abre cofre
solucion D_sin_prisa: golpe fuego raja con flecha desde 8:6 | espera raja cerrada | golpe agua embudo con flecha desde 3:7 | espera tb abierta | reposo 12 | golpe fuego la con flecha desde 9:6 | espera rj abierta | max 25 | abre cofre
nada: nunca rj abierta | durante 6
nada_solo_pez: golpe fuego la con flecha desde 9:6 | nunca rj abierta | durante 9
nada_solo_agua: golpe agua embudo con flecha desde 3:7 | nunca rj abierta | durante 30''')

g.LUGAR.update({c: 'cerrojos, sin validar' for c in NUEVAS})
VESTIDO = {
    'gq_lenguas': '''
; atrezo go_columna_caida 7 5 dx=1.30 dz=-0.30 giro=-86 bloquea=si
; atrezo go_candil 3 2 dx=-0.5 dz=0.66 dy=0.95 luz=si
; atrezo go_candil 5 2 dx=0.5 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_02 7 2 dz=0.40 dy=1.2 escala=0.9
; atrezo lost_smallgroundcover 1 6 dx=-0.5
; boquete 4.5 5.0 0.9''',
    'gq_pozo': '''
; atrezo go_candil 3 2 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_03 8 2 dz=0.40 dy=1.2 escala=0.9
; atrezo ss_rubble_01 9 8 dx=0.4 dz=0.3 giro=40 escala=0.8
; atrezo lost_fern_a 1 8 dx=-0.6 dz=0.3
; boquete 5.5 5.0 1.1''',
    'gq_tablas': '''
; atrezo go_estela 1 7 dx=-0.9 dz=0.2 giro=24 bloquea=si
; atrezo go_candil 5 2 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_04 2 2 dz=0.40 dy=1.2 escala=0.9
; atrezo lost_smallgroundcover 8 7 dx=0.4
; boquete 5.0 4.5 1.1''',
    'gq_maestro': '''
; atrezo go_dintel_caido 11 7 dx=0.2 dz=0.3 giro=90 bloquea=si
; atrezo go_candil 8 2 dx=0.4 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_05 3 2 dz=0.40 dy=1.2 escala=0.9
; atrezo lost_fern_a 7 7 dx=0.2 dz=0.3
; boquete 6.0 4.5 1.2''',
}
REPISAS = {'gq_pozo': [(3, 1, 4, 5), (7, -1, 4, 4)]}
for c, v in VESTIDO.items():
    g.SALAS[c]['adorno'] = v.strip().split('\n') + g.pilastras(*REPISAS.get(c, []))


def main():
    n = g.Nivel('GondCerrojos', 56, 18, 'GONDEMUNDE · CERROJOS (salas de prueba, fuera de la ruta)')
    n.poner('; techo -1 -1 57 19')
    base = 13                                     # fila de las puertas de las cuatro salas; debajo, el corredor
    ox = 2
    n.suelo(2, base + 1, 53, base + 3)
    for cid in NUEVAS:
        s = g.SALAS[cid]
        w, h = len(s['plano'][0]), len(s['plano'])
        oy = base - h + 1
        puerta = ox + s['plano'][-1].index('.')
        n.sala(cid, ox, oy)
        n.poner('; zona %d,%d..%d,%d mazmorra_techada mezcla=0.8 rotulo=%s' % (ox, oy, ox + w - 1, base, s['titulo'].replace(' ', '_')),
                '; pieza en_%s entrada %d %d mira=n' % (cid[3:], puerta, base + 1))
        ox += w + 2
    n.escribir()
    ruta = 'escenas/PruebaGondCerrojos.tscn'
    t = open(os.path.join(g.RAIZ, ruta), encoding='utf-8').read().replace('kit = "demo_inicio"', 'kit = "ruta_demo:GondCasas"')
    g.escribir(ruta, t)
    for d in n.salas:
        s = g.SALAS[d['cid']]
        s['lugar'] = g.LUGAR[d['cid']]
        g.escribir('herramientas/generador_mapas/catalogo/%s.txt' % d['cid'], g.plantilla(s))
        d.update(titulo=s['titulo'], lugar=s['lugar'], tipo=s['tipo'], plano=s['plano'], pruebas=s['pruebas'])
    g.escribir('docs/conceptos/gondemunde_cerrojos/salas.json', json.dumps(n.salas, ensure_ascii=False, indent=1) + '\n')
    print('GondCerrojos', [(d['cid'], d['x'], d['y']) for d in n.salas])


if __name__ == '__main__':
    main()
