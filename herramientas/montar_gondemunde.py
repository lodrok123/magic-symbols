# -*- coding: utf-8 -*-
"""Subniveles de Gondemunde (22/12/2026, Pablo: «monta los subniveles […] la prisión moura y la torre de Hedra»).
Propuesta de diseño: docs/PROPUESTA_GONDEMUNDE_SUBNIVELES_2026-12-22.md

FUENTE ÚNICA de las salas. Escribe:
  herramientas/generador_mapas/catalogo/gs_*.txt    una plantilla por sala, con sus líneas `; prueba` (validación pendiente);
  mundo/datos_nivel/mapas/Gond{Casas,Prision,Torre}.txt    los tres niveles, con esas salas puestas en su sitio (ids `cat<k>_<id>`);
  escenas/PruebaGond{Casas,Prision,Torre}.tscn             sus escenas;
  docs/conceptos/gondemunde_subniveles/salas.json          dónde cae cada sala (lo leen la prueba y las capturas).
Los cambios se hacen AQUÍ y se vuelve a ejecutar; los mapas no se editan a mano.

    python herramientas/montar_gondemunde.py
"""
import io, json, os, re

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TANDA = 'gondemunde_subniveles'

# ---------------------------------------------------------------------------------------------------------------------
#  Las salas. `plano` y casillas locales; `$NIVEL.$ID` = el prefijo de sus flags. `adorno` solo va al nivel, no a la plantilla.
# ---------------------------------------------------------------------------------------------------------------------
SALAS = {}


def sala(cid, **k):
    k['cid'] = cid
    k['plano'] = [f for f in k['plano'].strip('\n').split('\n')]
    w = max(len(f) for f in k['plano'])
    k['plano'] = [f.ljust(w, '#') for f in k['plano']]
    for c in ('piezas', 'pruebas', 'adorno'):
        k[c] = [l.strip() for l in k.get(c, '').strip().split('\n') if l.strip()]
    SALAS[cid] = k


# ---- CASAS: una idea, menos de dos minutos, cofre común ----------------------------------------------------------------
sala('gs_horno', titulo='El horno comunal', tipo='premio', necesita='-', forma='fuego o a mano', resuelto='rj.abierta',
     abandono='atrancado', que='La puerta de hierro del horno está bajada. La manivela se perdió; el contrapeso sigue atado a su poste.',
     alternativas=['Quemar el cabo que sujeta el contrapeso.', 'Empujar la piedra de moler hasta la losa del pestillo.'],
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
; pieza cofre cofre 4 1 abierto=$NIVEL.$ID.cofre da=oro:15+huevo_asado:1+seta_asada:1
; pieza rj puerta 4 2 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza cp colgante 2 4 tipo=contrapeso lado=n
; pieza placa pulsador 6 5 modo=presencia peso=1
; pieza ro roca_empujable 4 5 tam=pequena
; puzle suelta cuando=placa.pulsado hace=cp.soltar
; puzle abre cuando=cp.tira hace=rj.abrir''',
     pruebas='''
solucion A: golpe fuego cp con flecha desde 2:6 | espera cp tirando | espera rj abierta | max 10 | abre cofre
solucion B: empuja ro e 2 | espera placa activo | espera rj abierta | max 10 | abre cofre
nada: nunca rj abierta | durante 5
nada_agua: golpe agua cp con flecha desde 2:6 | nunca rj abierta | durante 5''')

sala('gs_bodega', titulo='La bodega hundida', tipo='premio', necesita='fuego+flecha | fuego+agua', forma='fuego y agua', resuelto='muro.roto',
     abandono='sellado', que='El techo cayó sobre la puerta de la despensa. Queda un barril pequeño de aceite.',
     alternativas=['Llevar el barril al derrumbe y prenderlo de lejos.', 'Calentar la piedra y echarle agua: se parte.'],
     plano='''
#########
###...###
####.####
#.......#
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza cofre cofre 4 1 abierto=$NIVEL.$ID.cofre da=oro:15+panal:1+pocion:1
; pieza muro muro 4 2 golpes=2
; pieza ba barril 1 6 tam=pequeno''',
     pruebas='''
solucion A: lleva ba 4:3 desde 4:4 | golpe fuego 4:3 con flecha desde 4:6 | espera muro roto | max 8 | abre cofre
solucion B: golpe fuego muro con flecha desde 4:4 | golpe agua muro con flecha desde 4:4 | espera muro roto | max 6 | abre cofre
nada: nunca muro roto | durante 5
nada_fuego: golpe fuego muro con flecha desde 4:4 | nunca muro roto | durante 10''')

sala('gs_lavadoiro', titulo='El lavadoiro', tipo='premio', necesita='fuego+flecha | agua+haz', forma='repartir o llenar', resuelto='rj.abierta',
     abandono='seco', que='Las dos pilas del lavadero se comunicaban por la trampilla, que quedó atada. La reja solo se abre si el agua llega a la marca en las dos.',
     alternativas=['Quemar la soga: el agua de la pila llena se reparte y llega a la marca en las dos.',      # 23/12 (Pablo: «no hay suficiente agua en el puzzle. He forzado el nivel con haz»)
                   'Dejar la trampilla cerrada y llenar con agua propia la pila vacía.'],
     plano='''
#########
##.######
##R######
#....ccc#
#....ccc#
#.....c.#
#....ccc#
#....ccc#
####.####''',
     piezas='''
; pieza cofre cofre 2 1 abierto=$NIVEL.$ID.cofre da=oro:15+alga_cueva:2+flor_rocio:1
; pieza rj puerta 2 2 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza alta cuenca 5 3 celdas=5,3..7,4 nivel=0.86
; pieza baja cuenca 5 6 celdas=5,6..7,7
; pieza tapa compuerta 6 5 vertical=no
; pieza soga cuerda 5 5
; pieza na nivel 5 3 objetivo=0.33
; pieza nb nivel 5 6 objetivo=0.33
; pieza cierre logica 2 2 modo=y entradas=na.alcanzado+nb.alcanzado
; puzle suelta cuando=soga.rota hace=tapa.abrir
; puzle abre cuando=cierre.activado hace=rj.abrir''',
     pruebas='''
solucion A: golpe fuego soga con flecha desde 3:5 | espera tapa abierta | espera rj abierta | max 14 | abre cofre
solucion B: golpe agua 6:6 con linea_x desde 3:6 sostener 3.5 | espera rj abierta | max 12 | abre cofre
nada: nunca rj abierta | durante 8
nada_poca: golpe agua 6:6 con flecha desde 3:6 | nunca rj abierta | durante 8''')

sala('gs_lagar', titulo='El lagar', tipo='premio', necesita='-', forma='cualquier agua, en cantidad', resuelto='rj.abierta',
     abandono='seco', que='La pila donde se pisaba la uva está seca, y con el mosto se abría la reja. En su borde siguen dos cubas llenas hasta arriba, vencidas hacia ella.',
     alternativas=['Volcar las dos cubas: cada una llena media pila. Vale cualquier hechizo, y uno ancho o que atraviese vuelca las dos.', 'Echar agua propia en la pila.', 'Un poco de cada cosa.'],
     plano='''
#########
######.##
######R##
#.......#
#..cc...#
#..cc...#
#.......#
####.####''',
     piezas='''
; pieza cofre cofre 6 1 abierto=$NIVEL.$ID.cofre da=oro:15+baya:3+tonico_tinta:1
; pieza rj puerta 6 2 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza lagar cuenca 3 4 celdas=3,4..4,5 estable=si
; pieza ma nivel 4 5 objetivo=0.38
; pieza t1 tinaja_fragil 3 3 vierte=s volumen=5 modelo=cuba
; pieza t2 tinaja_fragil 4 3 vierte=s volumen=5 modelo=cuba
; puzle abre cuando=ma.alcanzado hace=rj.abrir''',
     pruebas='''
solucion A: golpe fuego t1 con flecha desde 1:3 | reposo 1.5 | golpe agua t2 con flecha desde 6:3 | espera rj abierta | max 10 | abre cofre
solucion B: golpe agua 4:5 con linea_x desde 6:5 sostener 2.4 | espera rj abierta | max 10 | abre cofre
solucion C: golpe fuego t1 con flecha desde 1:3 | reposo 1.5 | golpe agua 4:5 con linea_x desde 6:5 sostener 1.2 | espera rj abierta | max 10 | abre cofre
nada: nunca rj abierta | durante 5
nada_una: golpe fuego t1 con flecha desde 1:3 | nunca rj abierta | durante 8
nada_poca: golpe agua 4:5 con flecha desde 5:6 | nunca rj abierta | durante 6''')

# ---- LAS CUATRO CASAS DE LOS LADOS (22/12/2026, Pablo: «añade al resto de casas vacías salas con puzles de temática agua»). Cuatro verbos que no salen en las otras salas:
#      flotar, aguantar, apagar y medir. «gs_barca» y «gs_forja» usan plantillas que Pablo ya aceptó; «gs_carbonera» sale de su lámina de agua 5, sin validar; la del aljibero, de hz_cubo_contrapeso (aceptada). ----
# Sale de cofre_balsa y hz_foso_cofre (aceptadas).
sala('gs_barca', titulo='La casa del barquero', tipo='premio', necesita='agua+flecha | agua+haz | agua+muro', forma='llenar para que flote', resuelto='balsa.atracada',
     abandono='varado', que='El embarcadero de la casa perdió el agua y la barca quedó varada al fondo, con el arcón encima. Con más agua, vuelve sola a su muelle.',
     alternativas=['Agua a la pila: el caño llena el embarcadero.', 'Echar el agua uno mismo con un haz sostenido.', 'Echarla con varios muros de agua.'],
     plano='''
#########
###ccc###
###ccc###
###ccc###
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza foso cuenca 3 1 celdas=3,1..5,3 nivel=0.35 estable=si
; pieza cano manantial 3 1 caudal=0.8 volumen=0 rampa=no inicia=no
; pieza pila pulsador 1 5 modo=agua rearme=2
; pieza balsa balsa 5 1 ruta=4,1+3,1+3,2+3,3 cofre=cofre calado=0.5 vel=1.5
; pieza cofre cofre 5 1 modelo=raro abierto=$NIVEL.$ID.cofre da=pigmento_rocio:1+pocion:1
; puzle llena cuando=pila.pulsado hace=cano.abrir_cauce(0.8,20)''',
     pruebas='''
solucion A: golpe agua pila con flecha desde 3:5 | espera balsa atracada | espera alcanzable cofre | max 40 | abre cofre
solucion B: golpe agua 4:3 con linea_x desde 4:6 sostener 2.9 | espera balsa a_flote | espera balsa atracada | espera alcanzable cofre | max 30
solucion C: golpe agua 4:3 con linea_z+linea_z+linea_z desde 4:4 | reposo 1.5 | golpe agua 4:3 con linea_z+linea_z+linea_z desde 4:4 | espera balsa atracada | espera alcanzable cofre | max 30
nada: nunca alcanzable cofre | durante 8
nada_poca: golpe agua 4:3 con flecha desde 4:6 | nunca balsa a_flote | durante 8
nada_fuego: golpe fuego pila con flecha desde 3:5 | nunca balsa a_flote | durante 8''')

# Sale de cb_reja_que_se_seca (aceptada). 23/12 (playtest de Pablo: «deja la puerta abierta una vez resuelto, porque si no te puedes bloquear»): al pisar el umbral la reja se queda arriba para
# siempre (flag .puerta). Tuvo que mojar la pila desde dentro para salir. Regla para todas las salas: resuelta una reja, no vuelve a cerrarse.
sala('gs_forja', titulo='La forja', tipo='premio', necesita='agua+flecha | agua', forma='agua que se escapa', resuelto='cierre.activo',
     abandono='rajado', que='El agua de la pila levantaba la reja. La pila está rajada y se vacía en cinco segundos, y el martinete sigue suelto delante.',
     alternativas=['Mojar la pila, pasar entre dos golpes del martinete y llegar antes de que se seque.', 'Volver a mojarla para tener otros cinco segundos.', 'Una vez cruzado el umbral, la reja se queda arriba.'],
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
; pieza cofre cofre 4 1 modelo=raro abierto=$NIVEL.$ID.cofre da=bomba_resina:2+carbon:2
; pieza rj puerta 4 2 modelo=reja
; pieza umbral pulsador 4 2 modo=presencia pisada=si
; pieza pila pulsador 2 4 modo=agua rearme=5
; pieza mazo mecanismo 4 3 tipo=pendulo dir=e cada=2.8
; pieza cierre logica 4 2 modo=o entradas=pila.activo+umbral.activo
; puzle abre cuando=cierre.activado hace=rj.abrir
; puzle cierra cuando=cierre.desactivado si=!flag.$NIVEL.$ID.puerta hace=rj.cerrar
; puzle queda cuando=umbral.pulsado hace=flag.poner($NIVEL.$ID.puerta)
; puzle vuelve cuando=flag.$NIVEL.$ID.puerta hace=rj.abrir''',
     pruebas='''
solucion A: golpe agua pila con flecha desde 4:4 | espera rj abierta | max 3 | cruza 4:4 a 4:2 | abre cofre | reposo 8 | espera rj abierta | cruza 4:2 a 4:5
solucion B: golpe agua pila con ninguno desde 3:4 | espera rj abierta | max 3 | cruza 4:4 a 4:2 | abre cofre
nada_se_cierra: golpe agua pila con flecha desde 4:5 | espera rj abierta | max 3 | espera rj cerrada | max 9
nada: nunca rj abierta | durante 4
nada_fuego: golpe fuego pila con flecha desde 4:5 | nunca rj abierta | durante 4''')

# Lámina de agua 5 de Pablo (lm_puente_en_llamas), con la brasa que lo vuelve a prender. Cruzar ardiendo no basta: la reja solo cede cuando todo se enfría.
sala('gs_carbonera', titulo='La carbonera', tipo='premio', necesita='agua | agua+flecha | agua+haz', forma='apagar, y en qué orden', resuelto='cierre.activo',
     abandono='ardiendo', que='Nadie apagó la carbonera: arde por dentro desde que se fueron. Una brasa vuelve a prender la pasarela, y el calor tiene la reja hinchada en su marco.',
     alternativas=['Apagar primero la brasa y luego la pasarela.', 'Apagar la pasarela, cruzarla de una carrera y apagar la brasa desde el otro lado.'],
     plano='''
#########
####.####
####R####
#.......#
#~~~~~~~#
#~~~~~~~#
#.....T.#
#.......#
####.####''',
     piezas='''
; pieza cofre cofre 4 1 abierto=$NIVEL.$ID.cofre da=oro:15+carbon:2+resina:1
; pieza rj puerta 4 2 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza puente puente 4 4 celdas=4,4+4,5 arde=si reaviva=2.5
; pieza brasa brasero 6 6 encendido=si
; pieza cierre logica 4 2 modo=y entradas=brasa.apagado+puente.apagado
; puzle abre cuando=cierre.activado hace=rj.abrir''',
     pruebas='''
solucion A: golpe agua brasa con flecha desde 4:6 | espera brasa apagado | golpe agua 4:5 con flecha desde 4:7 | espera puente apagado | espera rj abierta | max 6 | reposo 3 | cruza 4:6 a 4:2 sin_dano | abre cofre
solucion B: golpe agua brasa con ninguno desde 5:6 | espera brasa apagado | golpe agua 4:5 con ninguno desde 4:6 | espera rj abierta | max 6 | cruza 4:6 a 4:2 sin_dano | abre cofre
nada: no_cruza 4:6 a 4:3 | nunca rj abierta | durante 3
nada_orden: golpe agua 4:5 con flecha desde 4:7 | reposo 4 | nunca rj abierta | durante 3 | no_cruza 4:6 a 4:3
nada_solo_brasa: golpe agua brasa con flecha desde 4:6 | nunca rj abierta | durante 4
nada_fuego: golpe fuego 4:5 con flecha desde 4:7 | nunca puente apagado | durante 3''')

# 23/12/2026: aquí iba «ni una gota» (medir el agua de un vaso). Pablo lo jugó 105 s sin resolverlo: «cambiaría el puzzle, buscar alternativas». Lo sustituye hz_cubo_contrapeso, que ya aceptó
# (18/12), y además valen los golpes sueltos de agua (dosis=5: cuatro bastan).
sala('gs_cubo', titulo='La casa del aljibero', tipo='premio', necesita='agua+haz | agua+flecha | agua+muro', forma='peso del agua', resuelto='rj.abierta',
     abandono='descargado', que='El cubo del aljibe levantaba la reja con su peso. Se quedó vacío y colgando.',
     alternativas=['Llenar el cubo con un haz sostenido.', 'Llenarlo a golpes sueltos: con cuatro basta.'],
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
; pieza cofre cofre 4 1 abierto=$NIVEL.$ID.cofre da=oro:20+musgo_cueva:2+pocion:1
; pieza rj puerta 4 2 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza cb colgante 2 4 tipo=cubo pide=2 chorro=1.8 dosis=5 lado=n
; puzle abre cuando=cb.tira hace=rj.abrir''',
     pruebas='''
solucion A: golpe agua cb con linea_x desde 4:5 sostener 2.4 | espera rj abierta | max 6 | abre cofre
solucion B: golpe agua cb con flecha desde 2:6 | reposo 1 | golpe agua cb con flecha desde 2:6 | reposo 1 | golpe agua cb con flecha desde 2:6 | reposo 1 | golpe agua cb con flecha desde 2:6 | espera rj abierta | max 6 | abre cofre
nada: nunca rj abierta | durante 5
nada_dos: golpe agua cb con flecha desde 2:6 | reposo 1 | golpe agua cb con flecha desde 2:6 | nunca rj abierta | durante 5''')

sala('gs_desague', titulo='El paso inundado', tipo='paso', necesita='fuego+flecha | agua+haz | agua+muro', forma='vaciar o llenar', resuelto='tablas.a_ras',
     abandono='atascado', que='Tapiaron el desagüe y el paso se inundó a medias: hay demasiada agua para vadear y poca para que floten las tablas.',
     alternativas=['Vaciarlo: volar el tapiado con el barril de aceite y cruzar por el fondo seco.', 'Llenarlo: echar agua hasta que las tablas queden a ras y cruzar por encima.'],
     plano='''
####.####
#.......#
#.......#
#ccccccc#
#ccccccc#
#.....c.#
#.....c.#
#.....c.#
####.####''',
     piezas='''
; pieza paso cuenca 1 3 celdas=1,3..7,4 nivel=0.62
; pieza tablas puente_tablas 4 4 celdas=4,4+4,3 margen=0.2
; pieza dique compuerta 6 5 modelo=muro abre_con=explosion estrecha=no tarda=6 vertical=no
; pieza canal cuenca 6 6
; pieza sumidero cuenca 6 7 fijo=0.02
; pieza ba barril 5 5''',
     pruebas='''
solucion A: golpe fuego ba con flecha desde 2:6 | espera dique abierta | espera cuenca paso todas_bajo 0.2 | max 45 | cruza 3:6 a 4:1
solucion B: golpe agua 3:4 con linea_x desde 3:6 sostener 2.5 | espera tablas a_ras | max 12 | cruza 4:7 a 4:1
nada: no_cruza 4:7 a 4:1
nada_nivel: nunca tablas a_ras | durante 10
nada_poca: golpe agua 3:4 con flecha desde 3:6 | nunca tablas a_ras | durante 8''')

sala('gs_acequia', titulo='La acequia tapiada', tipo='premio', necesita='agua+flecha+rebote | agua+haz | fuego+muro', forma='rebote', resuelto='pila.activo', ramal='oeste',
     abandono='tapiado', que='Al hacer las celdas tapiaron la toma de agua. Queda una pared rota, y las raíces han cerrado el paso de servicio: si no arden todas a la vez, rebrotan.',
     alternativas=['Por el hueco de la pared rota, el agua rebota en el fondo y entra en la pila.', 'Un haz de agua en diagonal por la pared rota.', 'Quemar las dos raíces a la vez con un muro de fuego y entrar a mojarla.'],
     plano='''
##########
#....#..##
#....#..##
#.......##
#....#..##
#....#..##
#....#zz##
#........#
####.#####''',
     piezas='''
; muros_ruina 5 0 9 6
; pieza ventana decorado 5 3 modelo=ss_wall_dmg_02 giro=-90 bajo=si
; pieza pila pulsador 7 1 modo=agua
; pieza ra seto 6 6 rebrota=raices_acequia
; pieza rb seto 7 6 rebrota=raices_acequia
; puzle ramal cuando=pila.pulsado hace=flag.poner($NIVEL.$ID.ramal)
; pieza cofre cofre 2 1 modelo=raro aparece_si=flag.$NIVEL.$ID.ramal abierto=$NIVEL.$ID.cofre da=pigmento_carmesi:1+tonico_tinta:1''',
     pruebas='''
solucion A: golpe agua 6:5 con flecha+rebote desde 4:2 | espera pila activo | max 6 | abre cofre
solucion B: golpe fuego 7:6 con linea_z+linea_z+linea_z desde 7:7 | espera ra consumido | espera rb consumido | max 8 | cruza 7:7 a 7:4 | golpe agua pila con flecha desde 7:3 | espera pila activo | max 5 | abre cofre
nada: nunca pila activo | durante 5
nada_sin_rebote: golpe agua 7:6 con flecha+flecha+flecha desde 4:2 | nunca pila activo | durante 5
nada_flecha_fuego: golpe fuego rb con flecha desde 7:7 | reposo 1.2 | golpe fuego ra con flecha desde 6:7 | nunca ra consumido | durante 6''')

sala('gs_tres_pilas', titulo='Las tres pilas de la guardia', tipo='paso', necesita='agua+flecha+haz | agua+flecha+muro | agua+haz | agua+muro', forma='orden, y dos de un golpe', resuelto='rj.abierta', fecha='29/12/2026',
     abandono='seco', que='La reja de la guardia bebía de tres pilas a la vez. Una sigue sana y guarda el agua; las otras dos están rajadas y se vacían enseguida: primero la sana y luego las dos de un golpe.',
     alternativas=['Flecha a la sana y Haz a lo largo de las dos rajadas.', 'Flecha a la sana y Muro de dos, de frente a las rajadas.', 'Flecha a la sana y la ola (Flecha + 2 Muros) a las rajadas.', 'Dos Haces o dos Muros, corriendo de una a otras.'],
     plano='''
#R#######
#.......#
#.......#
#.......#
#.......#
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza rj puerta 1 0 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza pa pulsador 5 2 modo=agua rearme=0.6 vaso=rajado
; pieza pb pulsador 6 2 modo=agua rearme=0.6 vaso=rajado
; pieza pc pulsador 2 5 modo=agua rearme=8 vaso=sano
; pieza cierre logica 1 0 modo=y entradas=pa.activo+pb.activo+pc.activo
; puzle abre cuando=cierre.activado hace=rj.abrir''',
     pruebas='''
solucion A: golpe agua pc con flecha desde 4:3 | reposo 1 | cruza 4:3 a 4:2 corriendo | golpe agua pa con linea_x desde 4:2 | espera rj abierta | max 4 | reposo 2 | cruza 4:2 a 1:1
solucion B: golpe agua pc con flecha desde 4:4 | reposo 1 | cruza 4:4 a 5:3 corriendo | golpe agua pa con linea_z+linea_z desde 5:3 | espera rj abierta | max 4
solucion C: golpe agua pc con linea_x desde 3:5 | reposo 1.4 | cruza 3:5 a 4:2 corriendo | golpe agua pa con linea_x desde 4:2 | espera rj abierta | max 4
solucion D: golpe agua pc con flecha desde 4:4 | reposo 1 | golpe agua pa con flecha+linea_z+linea_z desde 5:5 | espera rj abierta | max 4
solucion E: golpe agua pc con linea_z desde 3:5 | reposo 1 | cruza 3:5 a 5:3 corriendo | golpe agua pa con linea_z+linea_z desde 5:3 | espera rj abierta | max 4
solucion F_lenta: golpe agua pc con flecha desde 4:3 | reposo 5 | golpe agua pa con linea_x desde 4:2 | espera rj abierta | max 4
solucion G_flechas_con_mana: golpe agua pc con flecha desde 4:4 | reposo 0.5 | golpe agua pa con flecha desde 5:5 | reposo 0.3 | golpe agua pb con flecha desde 6:3 | espera rj abierta | max 4
nada: nunca rj abierta | durante 4
nada_al_reves: golpe agua pa con linea_x desde 4:2 | reposo 1.2 | golpe agua pc con flecha desde 4:3 | nunca rj abierta | durante 4
nada_flechas: golpe agua pc con flecha desde 4:3 | reposo 0.3 | golpe agua pa con flecha desde 4:3 | reposo 0.3 | golpe agua pb con flecha desde 7:4 | nunca rj abierta | durante 4
nada_flechas_centro: golpe agua pc con flecha desde 4:4 | reposo 0.3 | golpe agua pa con flecha desde 5:4 | reposo 0.3 | golpe agua pb con flecha desde 6:4 | nunca rj abierta | durante 4
nada_muro3: golpe agua pa con linea_z+linea_z+linea_z desde 5:3 | nunca rj abierta | durante 4
nada_haz3: golpe agua pa con linea_x+linea_x+linea_x desde 4:2 | nunca rj abierta | durante 4''')


sala('gs_caneria', titulo='La cañería enterrada', tipo='premio', necesita='agua+flecha+raido | fuego+flecha+agua', forma='pulso (raido)', resuelto='toma.activado', ramal='norte',
     abandono='sellado', que='La toma quedó tras unos barrotes soldados. La cañería de piedra pasa por debajo y sigue entera.',
     alternativas=['Un pulso de agua sobre la cañería corre por debajo de los barrotes.', 'Reventar el tabique flojo con el barril y regar la pila de dentro.'],
     plano='''
#########
#....#..#
#.......#
#....#..#
#....#..#
#....#..#
#.......#
#....####
#.#######''',
     piezas='''
; pieza veta veta 4 3 celdas=4,3+4,2+5,2+6,2
; pieza barrotes puerta 5 2 modelo=reja
; pieza toma receptor 7 2 elemento=agua flag=$NIVEL.$ID.pulso
; pieza tabique muro 5 6 golpes=2
; pieza ba barril 1 1 tam=pequeno
; pieza pila pulsador 7 4 modo=agua
; puzle ramal_a cuando=toma.activado hace=flag.poner($NIVEL.$ID.ramal)
; puzle ramal_b cuando=pila.pulsado hace=flag.poner($NIVEL.$ID.ramal)
; pieza cofre cofre 2 1 modelo=epico aparece_si=flag.$NIVEL.$ID.ramal abierto=$NIVEL.$ID.cofre da=gema_rocio:1''',
     pruebas='''
solucion A: golpe agua 4:3 con flecha+raido desde 2:3 | espera toma activo | max 6 | abre cofre
solucion B: lleva ba 4:6 desde 3:6 | golpe fuego 4:6 con flecha desde 1:6 | espera tabique roto | max 8 | cruza 3:6 a 6:6 | golpe agua pila con flecha desde 7:6 | espera pila activo | max 5
nada: nunca toma activo | durante 5
nada_flecha: golpe agua barrotes con flecha+flecha desde 3:2 | nunca toma activo | durante 5
nada_fuego: golpe fuego 4:3 con flecha+raido desde 2:3 | nunca toma activo | durante 5''')

sala('gs_calefactor', titulo='El último guardia', tipo='paso', necesita='agua+suelo | agua+flecha', forma='suelo (trampa de vapor)', resuelto='rj.abierta',
     abandono='apagado a medias', que='El cuerpo de guardia ardió y su último goblin arde todavía. De las brasas ha salido un limo de fuego.',
     alternativas=['Plantar agua en el suelo y dejar que la pise: el vapor lo ciega.', 'Apagarlo con una flecha de agua y pelear.'],
     plano='''
####R####
#.......#
#.......#
#.......#
##.....##
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza rj puerta 4 0 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza ca goblin 4 2 ardiendo=si
; pieza li limo 6 2 elemento=fuego
; pieza vg vigia 1 1 de=1,1..7,7 flag=$NIVEL.$ID.limpio
; puzle abre cuando=flag.$NIVEL.$ID.limpio hace=rj.abrir''',
     pruebas='''
solucion A: vida 9999 | cruza 4:8 a 4:6 | golpe agua 4:5 con suelo desde 4:6 | espera ca apagado | max 30 | derrota todos | espera rj abierta | max 6
nada: vida 9999 | nunca rj abierta | durante 5''')

sala('gs_ronda', titulo='Las bocas de fuego', tipo='premio', necesita='agua+flecha | agua+haz', forma='flecha (apagar a tiempo)', resuelto='pila.activo', ramal='este',
     abandono='lo único que aún funciona', que='Las bocas que guardaban la toma no se apagaron nunca. Barren el paso de lado a lado.',
     alternativas=['Mojar las dos bocas y cruzar antes de que vuelvan a arder.', 'Tapar una con la piedra caída y mojar solo la otra.'],
     plano='''
#########
#.......#
#.......#
#.......#
#.......#
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza boca_a trampa_dragon 0 5 mira=e ciclo=90,3 alcance=6
; pieza boca_b trampa_dragon 0 3 mira=e ciclo=90,3 alcance=6
; pieza ro roca_empujable 5 6 tam=mediana
; pieza pila pulsador 5 1 modo=agua
; puzle ramal cuando=pila.pulsado hace=flag.poner($NIVEL.$ID.ramal)
; pieza cofre cofre 3 1 modelo=epico aparece_si=flag.$NIVEL.$ID.ramal abierto=$NIVEL.$ID.cofre da=gema_resina:1''',
     pruebas='''
solucion A: reposo 4 | golpe agua boca_a con flecha desde 2:6 | reposo 0.8 | cruza 2:6 a 3:4 sin_dano | golpe agua boca_b con flecha desde 3:4 | reposo 0.8 | cruza 3:4 a 3:2 sin_dano | golpe agua pila con flecha desde 5:2 | espera pila activo | max 5 | abre cofre
solucion B: reposo 4 | empuja ro n 1 | cruza 6:6 a 6:4 sin_dano | golpe agua boca_b con flecha desde 3:4 | reposo 0.8 | cruza 3:4 a 3:2 sin_dano | golpe agua pila con flecha desde 5:2 | espera pila activo | max 5
nada: reposo 4 | cruza 6:6 a 6:2 con_dano
nada_solo_piedra: reposo 4 | empuja ro n 1 | cruza 6:6 a 6:2 con_dano
nada_fuego: reposo 4 | golpe fuego boca_a con flecha desde 2:6 | cruza 6:6 a 6:4 con_dano''')

# ---- TORRE DE HEDRA: el depósito de agua se sube llenándolo ------------------------------------------------------------
sala('gs_pozo', titulo='El pozo de la escalera', tipo='paso', necesita='agua+flecha | agua+haz', forma='caño o a mano', resuelto='rj.abierta',
     abandono='seco', que='La escalera flotaba. Con el poco agua que queda, sus tablas están en el fondo del pozo.',
     alternativas=['Agua al embudo: el caño llena el pozo y las tablas suben.',      # 23/12 (Pablo: «directamente llenamos una piscina. Romper el juego también es divertido»)
                   'Olvidarse del caño y llenar el pozo con agua propia: vale cualquier hechizo que caiga dentro.'],
     plano='''
####.####
####R####
#.......#
##ccccc##
##ccccc##
##ccccc##
#.......#
#.......#
####.####''',
     piezas='''
; pieza rj puerta 4 1 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza pozo cuenca 2 3 celdas=2,3..6,5 nivel=0.35 estable=si lleno_si=flag.$NIVEL.$ID.lleno lleno=1.27
; pieza cano manantial 2 3 caudal=8 volumen=0 rampa=no inicia=no
; pieza tablas puente_tablas 4 5 celdas=4,5+4,4+4,3 margen=0.2
; pieza embudo pulsador 6 6 modo=agua rearme=2
; puzle llena cuando=embudo.pulsado hace=cano.abrir_cauce(8,75)
; puzle marca cuando=embudo.pulsado hace=flag.poner($NIVEL.$ID.lleno)
; puzle abre cuando=tablas.a_ras hace=rj.abrir''',
     pruebas='''
solucion A: golpe agua embudo con flecha desde 4:7 | espera tablas a_ras | espera rj abierta | max 40 | cruza 4:7 a 4:1
solucion B: golpe agua 4:4 con linea_x+linea_x desde 4:6 sostener 2.9 | reposo 6 | golpe agua 4:4 con linea_x+linea_x desde 4:6 sostener 2.9 | espera tablas a_ras | espera rj abierta | max 20 | cruza 4:7 a 4:1
nada_poca: golpe agua 4:4 con linea_x desde 4:6 | nunca tablas a_ras | durante 6
nada: nunca tablas a_ras | durante 6
nada_fuego: golpe fuego embudo con flecha desde 4:7 | nunca tablas a_ras | durante 6''')

sala('gs_cal', titulo='El tapón de cal', tipo='paso', necesita='fuego+flecha | fuego+agua', forma='fuego y agua (choque térmico)', resuelto='muro.roto',
     abandono='atascado', que='La cal ha cegado la puerta de la caldera. Un caño gotea todavía, pero una piedra lo tapa.',
     alternativas=['Apartar la piedra y calentar la cal: el caño la enfría y se parte.', 'Calentarla y echarle agua.', 'Calentarla y romper el cántaro de agua que hay al lado.'],
     plano='''
##########
##########
#.....####
#........#
#.....####
#.....####
#.....####
#.....####
###.######''',
     piezas='''
; pieza muro muro 6 3 golpes=2
; pieza go trampa_dragon 0 3 mira=e ciclo=1.5,5 alcance=6 elemento=agua agua=no
; pieza ro roca_empujable 2 3 tam=mediana
; pieza ti jarron 5 4 contenido=agua''',
     pruebas='''
solucion A: empuja ro s 1 | golpe fuego muro con flecha desde 5:3 | espera muro roto | max 10 | cruza 4:3 a 6:3
solucion B: golpe fuego muro con flecha desde 4:3 | golpe agua muro con flecha desde 4:3 | espera muro roto | max 6
solucion C: golpe fuego muro con flecha desde 4:3 | golpe fuego ti con flecha desde 5:6 | espera muro roto | max 6
nada_fuego: golpe fuego muro con flecha desde 4:3 | nunca muro roto | durante 12
nada_gotera: empuja ro s 1 | nunca muro roto | durante 14''')

sala('gs_dos_tomas', titulo='Las dos tomas', tipo='paso', necesita='agua+haz+flecha | agua+muro+flecha | agua+haz', forma='cantidad de cerca y puntería de lejos', resuelto='rj.abierta', fecha='29/12/2026',
     abandono='atascado', que='Una toma pasa a ser el cuenco que gotea y levanta la barra de la reja; la otra queda lejos, en el rincón. Las abrían dos personas a la vez; ahora solo estás tú.',
     alternativas=['Haz al cuenco, de cerca, y Flecha a la toma.', 'Muro al cuenco y Flecha a la toma, en cualquier orden.', 'Flecha + Muro (la ola) al cuenco y Flecha a la toma.', 'Haz al cuenco, correr y Haz a la toma.'],
     plano='''
####.####
####R####
#.......#
#.......#
#.......#
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza rj puerta 4 1 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza cu lengua 5 2 tipo=cuenco reja=rj fuga=0.15 flag=$NIVEL.$ID.puerta
; pieza tb pulsador 1 7 modo=agua rearme=3 vaso=sano
; pieza cierre logica 4 1 modo=y entradas=cu.suelta+tb.activo
; puzle abre cuando=cierre.activado hace=rj.abrir y=cu.fijar''',
     pruebas='''
solucion A: golpe agua cu con linea_x desde 3:2 | reposo 1.4 | cruza 3:2 a 3:4 corriendo | golpe agua tb con flecha desde 3:4 | espera rj abierta | max 4 | reposo 1 | cruza 3:4 a 4:2
solucion B: golpe agua cu con linea_z desde 5:3 | reposo 1 | cruza 5:3 a 3:4 corriendo | golpe agua tb con flecha desde 3:4 | espera rj abierta | max 4
solucion C: golpe agua tb con flecha desde 3:4 | reposo 0.8 | cruza 3:4 a 4:3 corriendo | golpe agua cu con linea_x desde 4:3 | espera rj abierta | max 4
solucion D: golpe agua cu con linea_x desde 3:2 | reposo 1.4 | cruza 3:2 a 2:6 corriendo | golpe agua tb con linea_x desde 2:6 | espera rj abierta | max 4
solucion E: golpe agua cu con flecha+linea_z desde 4:4 | reposo 1 | cruza 4:4 a 3:4 corriendo | golpe agua tb con flecha desde 3:4 | espera rj abierta | max 4
solucion F_lenta: golpe agua cu con linea_x desde 3:2 | reposo 5 | golpe agua tb con flecha desde 3:4 | espera rj abierta | max 4
solucion G_cinco_flechas: golpe agua cu con flecha desde 4:4 | reposo 0.7 | golpe agua cu con flecha desde 4:4 | reposo 0.7 | golpe agua cu con flecha desde 4:4 | reposo 0.7 | golpe agua cu con flecha desde 4:4 | reposo 0.7 | golpe agua cu con flecha desde 4:4 | reposo 0.7 | golpe agua tb con flecha desde 3:4 | espera rj abierta | max 4
solucion H: golpe agua tb con flecha desde 3:4 | reposo 0.8 | cruza 3:4 a 5:3 corriendo | golpe agua cu con linea_z desde 5:3 | espera rj abierta | max 4
nada: nunca rj abierta | durante 4
nada_flechas: golpe agua cu con flecha desde 4:4 | reposo 0.7 | golpe agua cu con flecha desde 4:4 | reposo 0.7 | golpe agua cu con flecha desde 4:4 | reposo 0.7 | golpe agua tb con flecha desde 3:4 | nunca rj abierta | durante 4
nada_ancho: golpe agua cu con linea_z+linea_z+linea_z desde 5:3 | nunca rj abierta | durante 5
nada_un_sitio: golpe agua cu con linea_x desde 4:3 | reposo 1.4 | golpe agua tb con linea_x+linea_x+linea_x desde 4:3 | nunca rj abierta | durante 4''')

sala('gs_hiedra', titulo='La hiedra de la escalera', tipo='paso', necesita='agua | agua+flecha', forma='toque', resuelto='trama.tendido',
     abandono='seco', que='La escalera cayó al depósito. La hiedra que da nombre a la torre está seca, con las raíces en un hueco de piedra.',
     alternativas=['Un toque de agua en sus raíces.', 'Una flecha de agua.', 'Romperle encima el cántaro que quedó en el rincón.'],
     plano='''
####.####
####.####
#.......#
##~~~~~##
##~~~~~##
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza hueco bancal 3 5 flag=$NIVEL.$ID.riego modelo=surco dir=n
; pieza trama puente 4 4 celdas=4,4+4,3 estilo=zarcillos dir=n tendido_si=flag.$NIVEL.$ID.riego
; pieza cantaro jarron 1 7 contenido=agua
; puzle crece cuando=hueco.germino hace=trama.tender''',
     pruebas='''
solucion A: golpe agua hueco con ninguno desde 3:6 | espera trama tendido | max 12 | cruza 4:6 a 4:1
solucion B: golpe agua hueco con flecha desde 3:7 | espera trama tendido | max 12
solucion C: lanza cantaro 3:5 desde 6:5 | espera trama tendido | max 14
nada: nunca trama tendido | durante 5
nada_fuego: golpe fuego hueco con flecha desde 3:7 | nunca trama tendido | durante 5''')

sala('gs_cima', titulo='La cima', tipo='premio', necesita='tierra+suelo+flecha', forma='tierra (primer uso)', resuelto='premio.abierto',
     abandono='desmontado', que='Arriba, el sello de tierra. Al otro lado del suelo caído, la grúa de los constructores todavía baja a la calle.',
     alternativas=['Tender losas de tierra sobre el hueco.', 'Bajar por donde has subido.'],
     plano='''
####.####
#.......#
#_______#
#.......#
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza cofre_tierra cofre 4 4 modelo=legendario sello=tierra abierto=$NIVEL.$ID.tierra
; pieza premio cofre 2 1 modelo=epico abierto=$NIVEL.$ID.cofre da=fragmento_savia:1''',
     # 31/12/2026: el suelo avanza (GlifoSuelo.SUELO_AVANZA): la losa la lleva al otro lado y se deshace; ya no queda puente que cruzar andando.
     pruebas='''
solucion A: golpe tierra 4:2 con suelo+flecha desde 4:3 | reposo 2.5 | cruza 4:1 a 3:1 | abre premio
nada: no_cruza 4:3 a 4:1''')



# ---- 25/12/2026: las tres salas de las láminas de Pablo (cocinas, caldera y pasarela). Sin jugar ----
sala('gt_cocinas', titulo='Las cocinas', tipo='premio', necesita='agua+haz | agua+flecha | agua+muro', forma='apagar brasas con agua', resuelto='br.apagadas', fecha='25/12/2026',
     abandono='sucio', que='Las cocinas de la prisión siguen encendidas: un limo de fuego vive en las brasas y las aviva. El cofre del cocinero quedó al otro lado.',
     alternativas=['Apagar una franja con haz o muro de agua y cruzarla corriendo antes de que se reavive.', 'Ir apagando casilla a casilla y avanzar a saltos.', 'Matar antes al limo con agua y apagar con calma.'],
     plano='''
#########
####.####
#.......#
#.......#
#.......#
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza cofre cofre 4 1 modelo=raro abierto=$NIVEL.$ID.cofre da=baba_limo:2
; pieza br brasas 1 3 celdas=1,3..7,5
; pieza l1 limo 4 4 elemento=fuego''',
     pruebas='''
solucion A: golpe agua 4:4 con linea_x desde 4:6 sostener 1.5 | cruza 4:6 a 4:2 sin_dano corriendo
solucion C: golpe agua l1 con linea_x desde 4:6 sostener 2.5 | derrota todos | golpe agua 4:4 con linea_x desde 4:6 sostener 1.5 | reposo 7 | cruza 4:6 a 4:2 sin_dano
nada: no_cruza 4:7 a 4:2
nada_fuego: golpe fuego 4:4 con flecha desde 4:6 | nunca br apagadas | durante 4 | no_cruza 4:7 a 4:2''')

sala('gt_caldera', titulo='La cámara de la caldera', tipo='paso', necesita='agua+flecha | fuego+flecha', forma='agua y fuego (vapor)', resuelto='rj.abierta', fecha='25/12/2026',
     abandono='apagado', que='La reja de la torre la subía una rueda de vapor. La caldera quedó vacía y el horno apagado.',
     alternativas=['Echar agua en la caldera y encender el horno (en cualquier orden).', 'Mojar el suelo junto a la rueda y echarle fuego: la nube la mueve.'],
     plano='''
####.####
####R####
#.......#
#.......#
#.......#
#.......#
#.......#
#.......#
####.####''',
     piezas='''
; pieza rj puerta 4 1 modelo=reja abierto=$NIVEL.$ID.puerta
; pieza caldera molino 5 3 vapor=si vacia=si
; puzle abre cuando=caldera.girando hace=rj.abrir''',
     pruebas='''
solucion A: golpe agua caldera con flecha desde 5:6 | golpe fuego caldera con flecha desde 5:6 | espera rj abierta | max 8 | cruza 4:6 a 4:1
solucion A2: golpe fuego caldera con flecha desde 5:6 | golpe agua caldera con flecha desde 5:6 | espera rj abierta | max 8
solucion B: golpe agua 7:4 con ninguno desde 7:5 | reposo 1.0 | golpe fuego 7:4 con ninguno desde 7:5 | espera rj abierta | max 8
nada: nunca rj abierta | durante 4 | no_cruza 4:6 a 4:1
nada_fuego: golpe fuego caldera con flecha desde 5:6 | nunca rj abierta | durante 6
nada_agua: golpe agua caldera con flecha desde 5:6 | nunca rj abierta | durante 6
nada_rueda_agua: golpe agua 7:3 con flecha desde 7:6 | nunca rj abierta | durante 5
nada_rueda_fuego: golpe fuego 7:3 con flecha desde 7:6 | nunca rj abierta | durante 5''')

sala('gt_vigas', titulo='La pasarela de raíces', tipo='paso', necesita='fuego+flecha | agua+haz', forma='mojar o apagar a tiempo', resuelto='pas.quemadas', fecha='25/12/2026',
     abandono='seco', que='Las raíces secas tapan la puerta, al otro lado de las tablas viejas que cruzan el depósito. Todo arde.',
     alternativas=['Mojar las tablas y quemar después las raíces.', 'Quemar las raíces y apagar las tablas antes de que caigan.'],
     plano='''
####.####
#.......#
#.......#
#_______#
#_______#
#_______#
#.......#
#.......#
####.####''',
     piezas='''
; pieza pas pasarela_raices 4 6 celdas=4,5+4,4+4,3 raices=3,1..5,2 flag=$NIVEL.$ID.raices''',
     pruebas='''
solucion A: golpe agua 4:4 con linea_x desde 4:6 sostener 1.0 | golpe fuego 4:2 con flecha desde 4:6 | espera pas quemadas | max 8 | cruza 4:6 a 4:1
solucion B: golpe fuego 4:2 con flecha desde 4:6 | reposo 1.5 | golpe agua 4:4 con linea_x desde 4:6 sostener 1.5 | espera pas quemadas | max 8 | cruza 4:6 a 4:1
nada: no_cruza 4:6 a 4:1
nada_secas: golpe fuego 4:2 con flecha desde 4:6 | espera pas caida | max 12 | no_cruza 4:6 a 4:1''')


# ---- 28/12/2026: «El cebo» (laboratorio de conceptos, docs/PROPUESTA_SUELO_Y_CARGA_2026-12-28.md, sala 4), la sala de prueba PtCebo llevada a la ruta. Sin jugar ----
# Las distancias están medidas en PtCebo.txt: el brasero está a UNA casilla del recodo (más lejos, da tiempo a encenderlo de un disparo y correr; en el mismo recodo, el goblin recorta la
# esquina y se salta la casilla del fuego) y el goblin nace a SEIS casillas del brasero (llega al fuego salga de donde salga en su patrulla; con dos más, se rinde por el camino).
# `relevo=`: el goblin es el medio, no el objetivo. Si el intento falla vuelve a picar, y si muere llega otro sin premio, hasta que se abra el cofre.
sala('gs_cebo', titulo='El cebo', tipo='premio', necesita='fuego+suelo | fuego+flecha+buscar', forma='que otro lo encienda', resuelto='rj.abierta', fecha='28/12/2026',
     abandono='vigilado', que='La reja del calabozo hondo solo aguanta abierta mientras arde el brasero, y el brasero queda lejos. Un goblin ronda el pasillo.',
     alternativas=['Dejar fuego en el suelo junto al brasero, dejarse ver por el goblin y correr a la reja: al pisarlo, la explosión enciende el brasero.',
                   'Flecha que busca desde la casilla antes del recodo y correr sin perder un paso.'],
     plano='''
###################
##########T###....#
#...#####.........#
#...R.....####....#
#...##.############
#####....##########
#####....##########
#####....##########
######.############''',
     piezas='''
; pieza br brasero 10 1 dura=2
; pieza ga goblin 16 2
; pieza vg vigia 0 0 de=10,2..17,2 carga=si sale=no relevo=$NIVEL.$ID.cofre
; pieza rj puerta 4 3 modelo=reja resuelve=$NIVEL.$ID.cofre
; pieza cofre cofre 2 3 modelo=raro abierto=$NIVEL.$ID.cofre da=cebo_miel:1+bomba_resina:1
; puzle abre cuando=br.encendido hace=rj.abrir
; puzle cierra cuando=br.apagado si=!flag.$NIVEL.$ID.cofre hace=rj.cerrar
; puzle queda cuando=flag.$NIVEL.$ID.cofre hace=rj.abrir''',
     # El comprobador lanza, espera y anda por turnos: aquí solo mide que la flecha que busca ABRE la reja desde antes del recodo. El fuego de Suelo (hay que irse para que el goblin pique), correr y el cofre los juega herramientas/prueba_gond_cebo.gd.
     pruebas='''
solucion B: golpe fuego br con flecha+buscar desde 8:3 | espera rj abierta | max 3
nada: nunca rj abierta | durante 5
nada_agua: golpe agua br con flecha desde 9:3 | nunca rj abierta | durante 5''')


# ---------------------------------------------------------------------------------------------------------------------
#  Mover una sala al mapa
# ---------------------------------------------------------------------------------------------------------------------
LISTAS = ('celdas', 'de', 'ruta', 'en', 'rieles', 'enlaces', 'plato', 'cornisa', 'camino', 'sala', 'canal', 'raices')


def _mueve_lista(v, ox, oy):
    return re.sub(r'(-?\d+),(-?\d+)', lambda m: '%d,%d' % (int(m.group(1)) + ox, int(m.group(2)) + oy), v)


def colocar(lineas, pref, ox, oy, nivel, cid):
    """Las líneas de una sala con ids `pref+id`, casillas movidas y flags con el nombre del nivel."""
    ids = [l.split()[2] for l in lineas if l.startswith('; pieza ')]
    sal = []
    for l in lineas:
        l = l.replace('$NIVEL.$ID', '%s.%s' % (nivel.lower(), cid))
        t = l.split(' ')
        if l.startswith('; pieza '):
            t[2] = pref + t[2]
            t[4], t[5] = str(int(t[4]) + ox), str(int(t[5]) + oy)
            for i in range(6, len(t)):
                if '=' not in t[i]:
                    continue
                k, v = t[i].split('=', 1)
                if k in LISTAS and re.match(r'^-?\d', v):
                    v = _mueve_lista(v, ox, oy)
                elif k in ('cofre', 'sostiene', 'molino', 'rele', 'vena', 'reja') and v in ids:
                    v = pref + v
                elif k in ('entradas', 'aparece_si', 'abre_si', 'tendido_si', 'coge_si', 'lleno_si'):
                    v = re.sub(r'(^|[+|!])([a-z_0-9]+)\.', lambda m: m.group(1) + (pref if m.group(2) in ids else '') + m.group(2) + '.', v)
                t[i] = k + '=' + v
        elif l.startswith('; puzle '):
            t[2] = pref + t[2]
            for i in range(3, len(t)):
                k, v = t[i].split('=', 1)
                v = re.sub(r'(^|[+|!])([a-z_0-9]+)\.', lambda m: m.group(1) + (pref if m.group(2) in ids else '') + m.group(2) + '.', v)
                t[i] = k + '=' + v
        elif l.startswith('; muros_ruina '):
            n = [int(a) for a in t[2:6]]
            t[2:6] = [str(n[0] + ox), str(n[1] + oy), str(n[2] + ox), str(n[3] + oy)]
        elif l.startswith('; atrezo ') or l.startswith('; ss '):
            t[3], t[4] = str(int(t[3]) + ox), str(int(t[4]) + oy)
        elif l.startswith('; boquete '):
            t[2], t[3] = '%g' % (float(t[2]) + ox), '%g' % (float(t[3]) + oy)
        sal.append(' '.join(t))
    return sal


class Nivel:
    def __init__(self, nombre, w, h, titulo):
        self.nombre, self.w, self.h, self.titulo = nombre, w, h, titulo
        self.g = [['#'] * w for _ in range(h)]
        self.lineas, self.salas, self.k = [], [], 0

    def sello(self, plano, ox, oy):
        for y, f in enumerate(plano):
            for x, c in enumerate(f):
                self.g[oy + y][ox + x] = ' ' if c == '_' else c      # `_` es la sima en las plantillas; en un mapa es el espacio

    def sala(self, cid, ox, oy):
        s = SALAS[cid]
        self.k += 1
        pref = 'cat%d_' % self.k
        self.sello(s['plano'], ox, oy)
        self.lineas += ['', '; ---- %s (%s) · %s ----' % (s['titulo'].upper(), cid, s['que'])]
        self.lineas += colocar(s['piezas'] + s['adorno'], pref, ox, oy, self.nombre, cid)
        self.salas.append(dict(cid=cid, nivel=self.nombre, pref=pref, x=ox, y=oy, w=len(s['plano'][0]), h=len(s['plano'])))

    def poner(self, *lineas):
        self.lineas += [l for t in lineas for l in t.strip().split('\n')]

    def suelo(self, x0, y0, x1, y1, letra='.'):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.g[y][x] = letra

    def escribir(self, extra_escena=''):
        # la letra S es donde nace la jugadora si se abre la escena suelta: la primera `entrada` del nivel
        e = next(l.split() for l in self.lineas if l.startswith('; pieza ') and l.split()[3] == 'entrada')
        self.g[int(e[5])][int(e[4])] = 'S'
        self.lineas.insert(0, '; suelo_entero')
        cab = '\n'.join(['; %s · ESTE ARCHIVO LO ESCRIBE herramientas/montar_gondemunde.py: los cambios se hacen allí.' % self.titulo,
                         '; Propuesta: docs/PROPUESTA_GONDEMUNDE_SUBNIVELES_2026-12-22.md. Se juega con escenas/Prueba%s.tscn.' % self.nombre])
        escribir('mundo/datos_nivel/mapas/%s.txt' % self.nombre, '\n'.join([''.join(f) for f in self.g] + [cab] + self.lineas) + '\n')
        escribir('escenas/Prueba%s.tscn' % self.nombre, ESCENA.replace('@E@', '' if self.nombre == 'GondCasas' else 'ruinas_exterior_vegetal = false\n').replace('@N@', self.nombre).replace('@X@', extra_escena))


ESCENA = '''[gd_scene format=3]

[ext_resource type="Script" path="res://presentacion/camara_perspectiva_3d.gd" id="1_poc"]
[ext_resource type="Script" path="res://escenas/puzle.gd" id="2_pz"]
[ext_resource type="Script" path="res://escenas/escaleras_planta.gd" id="3_esc"]

[node name="Prueba@N@" type="Node3D"]
script = ExtResource("1_poc")
fuego_nuevo = true
nivel = "@N@"
estilo = "ruinas"
zona_luz = "mazmorra_techada"
agua_fisica = true
agua_corre = false
kit = "demo_inicio"
@E@arqueros = true
modo_inicial = 1
ruinas_completas = true
ruinas_interior = true
ruinas_muros_gruesos = true
ruinas_corte_pared_sur = 2.0
camara_por_sala = false

[node name="Puzles" type="Node" parent="."]
script = ExtResource("2_pz")
@X@'''


def escribir(ruta, texto):
    p = os.path.join(RAIZ, ruta)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    io.open(p, 'w', encoding='utf-8', newline='\n').write(texto)


def plantilla(s):
    l = ['; catalogo %s' % s['cid'], '; titulo %s' % s['titulo'], '; tipo %s' % s['tipo'], '; necesita %s' % s['necesita'], '; bioma ruinas', '; espejo no', '; solo_mano si',
         '; validacion pendiente', '; resuelto %s' % s['resuelto'],
         '; diseno %s · Gondemunde, subniveles (%s). %s Abandono: %s. Agua: %s. Lo escribe herramientas/montar_gondemunde.py.' % (s.get('fecha', '22/12/2026'), s['lugar'], s['que'], s['abandono'], s['forma'])]
    l += ['; alternativa %s %s' % ('ABCDE'[i], a) for i, a in enumerate(s['alternativas'])]
    l += ['; prueba %s' % p for p in s['pruebas']] + s['plano'] + s['piezas']
    return '\n'.join(l) + '\n'


# ---------------------------------------------------------------------------------------------------------------------
#  El vestido de cada sala (decorado: no bloquea). Casillas locales.
# ---------------------------------------------------------------------------------------------------------------------
# 25/12/2026 (Pablo: «hay un exceso de assets… para transmitir ruina moura abandonada»): fuera las filas de cajas, sacos, estantes y tinajas (parecía un almacén en uso) y los faroles apagados.
# Regla: por sala, UN resto grande de la ciudad (columna, dintel, estela o derrumbe) arrimado a un muro, UNA luz, la maleza que entra y como mucho un resto de lo que fue la sala.
VESTIDO = {
    'gs_horno': '''
; pieza horno adorno_go 7 3 modelo=go_horno_roto giro=-90 dx=0.75 dz=-0.20
; atrezo go_candil 2 2 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_03 1 2 dz=0.40 dy=1.2 escala=0.9
; atrezo ss_rubble_01 7 5 dx=0.6 dz=0.0 giro=40 escala=0.8
; atrezo lost_smallgroundcover 1 6 dx=-0.4
; boquete 4.5 5.0 0.9''',
    'gs_bodega': '''
; atrezo go_derrumbe 1 3 dx=-0.75 dz=-0.75 giro=0 bloquea=si
; atrezo tinaja_ruina 8 4 dx=-0.80 dz=0.00 giro=-88 escala=0.42 bloquea=si r=0.32 ancho=0.64
; atrezo tinaja_ruina 8 5 dx=-0.80 dz=-1.00 giro=-60 escala=0.42 bloquea=si r=0.32 ancho=0.64
; atrezo jarron_roto 6 5 giro=20 sombra=no
; atrezo go_candil 6 2 dz=0.66 dy=0.95 luz=si
; boquete 4.5 5.0 0.9''',
    'gs_lavadoiro': '''
; atrezo go_estela 1 6 dx=-1.10 dz=0.00 giro=24 bloquea=si
; atrezo go_candil 4 2 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_04 7 2 dz=0.40 dy=1.2 escala=0.9
; atrezo lost_fern_a 1 7 dx=-0.8 dz=0.3
; boquete 6.0 4.5 1.1''',
    'gs_lagar': '''
; atrezo go_columna_caida 7 5 dx=1.30 dz=-0.30 giro=-86 bloquea=si
; atrezo go_candil 2 2 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_02 4 2 dz=0.40 dy=1.2 escala=0.9
; atrezo jarron_roto 6 6 giro=40 sombra=no
; atrezo lost_smallgroundcover 1 6 dx=-0.5
; boquete 4.5 5.0 0.9''',
    'gs_barca': '''
; atrezo go_derrumbe 7 4 dx=0.75 dz=-0.75 giro=-90 bloquea=si
; atrezo go_candil 5 0 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_05 1 3 dz=0.40 dy=1.2 escala=0.9
; atrezo lost_smallgroundcover 1 6 dx=-0.4
; boquete 4.9 2.3 1.1''',
    'gs_forja': '''
; atrezo go_dintel_caido 1 6 dx=-1.30 dz=-0.40 giro=90 bloquea=si
; atrezo go_candil 1 2 dz=0.66 dy=0.95 luz=si
; atrezo sh_cadena 6 2 dz=0.32 dy=0.75
; atrezo ss_rubble_01 7 6 dx=0.3 dz=0.4 giro=0 escala=0.7
; atrezo raices_musgo 7 5 dx=0.8 dz=0.0 escala=0.7 sombra=no
; boquete 4.5 5.0 0.9''',
    'gs_carbonera': '''
; atrezo go_derrumbe 1 7 dx=-0.75 dz=0.75 giro=90 bloquea=si
; atrezo go_candil 2 2 dz=0.66 dy=0.95 luz=si
; pieza lena adorno_go 7 7 modelo=go_cajon_lena giro=-90 dx=0.80 dz=0.30
; atrezo ss_hangingivy_03 7 2 dz=0.40 dy=1.2 escala=0.9
; boquete 4.5 6.5 0.9''',
    'gs_cubo': '''
; atrezo go_columna_caida 7 5 dx=1.30 dz=0.20 giro=-93 bloquea=si
; atrezo go_candil 1 2 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_05 6 2 dz=0.40 dy=1.2 escala=0.9
; atrezo tinaja_ruina 0 6 dx=0.80 dz=0.00 giro=90 escala=0.42 bloquea=si r=0.32 ancho=0.64
; atrezo lost_smallgroundcover 1 6 dx=-0.3
; boquete 3.5 4.5 1.0''',
    'gs_desague': '''
; atrezo go_derrumbe 1 7 dx=-0.75 dz=0.75 giro=90 bloquea=si
; atrezo go_candil 6 0 dz=0.66 dy=0.95 luz=si
; atrezo sh_cadena 1 0 dz=0.32 dy=0.75
; atrezo calca_petroglifo_suelo 3 6
; atrezo raices_musgo 1 2 dx=-0.8 dz=0.0 escala=0.7 sombra=no
; boquete 4.5 4.5 1.0''',
    'gs_acequia': '''
; atrezo go_derrumbe 1 7 dx=-0.75 dz=0.75 giro=90 bloquea=si
; atrezo go_candil 2 0 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_04 4 0 dz=0.40 dy=1.2 escala=0.9
; atrezo calca_espiral_suelo 4 7
; atrezo lost_smallgroundcover 8 7 dx=0.0
; boquete 2.8 3.8 0.8''',
    'gs_tres_pilas': '''
; atrezo go_columna_caida 1 6 dx=-1.30 dz=-0.30 giro=86 bloquea=si
; atrezo go_candil 5 0 dz=0.66 dy=0.95 luz=si
; atrezo sh_cadena 7 0 dz=0.32 dy=0.75
; atrezo calca_petroglifo_suelo 4 6
; atrezo raices_musgo 7 1 dx=0.4 dz=-0.4 escala=0.7 sombra=no
; atrezo ss_rubble_01 7 7 dx=0.4 dz=0.4 giro=70 escala=0.8
; boquete 6.0 2.5 0.9''',
    'gs_caneria': '''
; atrezo go_estela 1 4 dx=-1.10 dz=0.00 giro=30 bloquea=si
; atrezo go_candil 3 0 dz=0.66 dy=0.95 luz=si
; atrezo calca_espiral_suelo 2 6
; atrezo lost_smallgroundcover 1 7 dx=0.0
; atrezo ss_rubble_01 7 6 dx=0.4 dz=0.3 giro=20 escala=0.8
; boquete 2.5 5.0 0.8''',
    'gs_calefactor': '''
; atrezo go_dintel_caido 2 1 dx=-0.30 dz=-1.25 giro=3 bloquea=si
; atrezo go_candil 6 0 dz=0.66 dy=0.95 luz=si
; atrezo go_derrumbe 7 7 dx=0.75 dz=0.75 giro=180 bloquea=si
; atrezo calca_petroglifo_suelo 4 7
; boquete 4.5 5.5 0.8''',
    'gs_ronda': '''
; atrezo go_derrumbe 7 1 dx=0.75 dz=-0.75 giro=-90 bloquea=si
; atrezo go_candil 4 0 dz=0.66 dy=0.95 luz=si
; atrezo sh_cadena 2 0 dz=0.32 dy=0.75
; atrezo calca_espiral_suelo 4 7
; atrezo ss_rubble_01 1 7 dx=-0.3 dz=0.3 giro=30 escala=0.8
; boquete 4.5 4.0 0.7''',
    'gs_pozo': '''
; atrezo go_derrumbe 1 7 dx=-0.75 dz=0.75 giro=90 bloquea=si
; atrezo go_candil 2 1 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_02 5 1 dz=0.40 dy=1.2 escala=0.9
; atrezo ss_hangingivy_03 7 1 dz=0.40 dy=1.2 escala=0.9
; atrezo lost_fern_a 7 2 dx=0.4 dz=-0.3
; atrezo calca_triquetra_suelo 4 7
; boquete 4.5 4.0 1.1''',
    'gs_cal': '''
; atrezo go_dintel_caido 1 6 dx=-1.30 dz=0.00 giro=90 bloquea=si
; atrezo go_candil 2 1 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_04 5 1 dz=0.40 dy=1.2 escala=0.9
; atrezo raices_musgo 5 7 dx=0.6 dz=0.3 escala=0.7 sombra=no
; boquete 3.0 5.0 0.9''',
    'gs_dos_tomas': '''
; atrezo go_columna_caida 7 5 dx=1.30 dz=0.00 giro=-85 bloquea=si
; atrezo go_candil 6 1 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_05 7 1 dz=0.40 dy=1.2 escala=0.9
; atrezo ss_hangingivy_02 1 1 dz=0.40 dy=1.2 escala=0.9
; atrezo raices_musgo 1 2 dx=-0.4 dz=-0.4 escala=0.7 sombra=no
; atrezo calca_triquetra_suelo 4 7
; boquete 5.2 2.7 1.0''',
    'gs_hiedra': '''
; atrezo go_derrumbe 7 7 dx=0.75 dz=0.75 giro=180 bloquea=si
; atrezo go_candil 2 1 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_02 6 1 dz=0.40 dy=1.2 escala=0.9
; atrezo ss_hangingivy_03 7 1 dz=0.40 dy=1.2 escala=0.9
; atrezo ss_hangingivy_05 1 1 dz=0.40 dy=1.2 escala=0.9
; atrezo lost_fern_a 1 2 dx=-0.4 dz=-0.4
; atrezo lost_fern_a 1 5 dx=-0.6 dz=0.0
; atrezo calca_triquetra_suelo 4 7
; boquete 4.5 4.0 1.1''',
    'gs_cima': '''
; atrezo go_columna_caida 1 5 dx=-1.30 dz=0.30 giro=85 bloquea=si
; atrezo go_estela 7 4 dx=0.90 dz=0.00 giro=-28 bloquea=si
; atrezo estandarte_trisquel 6 0 dz=0.42
; atrezo calca_trisquel_suelo 4 5
; atrezo hojas_caidas 2 6
; atrezo lost_fern_a 7 6 dx=0.4 dz=0.3
; atrezo raices_musgo 1 1 dx=-0.4 dz=0.0 escala=0.7 sombra=no''',
    # 25/12: las salas de las láminas. El atrezo `adorno_go` es el modelado para Gondemunde (arte/gondemunde).
    'gt_cocinas': '''
; pieza perol adorno_go 1 2 modelo=go_perol giro=0 dx=-0.45 dz=-0.65
; pieza colgador_o adorno_go 1 4 modelo=go_colgador_peroles giro=90 dx=-1.13 dz=0.05
; pieza horno adorno_go 7 2 modelo=go_horno_roto giro=-90 dx=0.75 dz=-0.40
; pieza lena adorno_go 7 6 modelo=go_cajon_lena giro=-90 dx=0.60 dz=0.00
; atrezo go_candil 2 1 dz=0.66 dy=0.95 luz=si
; atrezo ss_rubble_01 1 7 dx=-0.6 dz=0.3 giro=0 escala=0.8
; boquete 4.5 7.0 0.8''',
    'gs_cebo': '''
; atrezo go_candil 2 1 dz=0.66 dy=0.95 luz=si
; atrezo go_candil 7 2 dz=0.66 dy=0.95 luz=si
; atrezo go_candil 15 0 dz=0.66 dy=0.95 luz=si
; atrezo sh_cadena 17 0 dz=0.32 dy=0.75
; atrezo ss_rubble_01 17 3 dx=0.5 dz=0.5 escala=0.5
; boquete 6.0 7.0 0.8
; boquete 15.5 2.0 0.9''',
    'gt_caldera': '''
; atrezo go_derrumbe 1 7 dx=-0.75 dz=0.75 giro=90 bloquea=si
; atrezo go_candil 2 1 dz=0.66 dy=0.95 luz=si
; pieza lena adorno_go 7 6 modelo=go_cajon_lena giro=-90 dx=0.70 dz=0.00
; atrezo ss_hangingivy_03 1 1 dz=0.40 dy=1.2 escala=0.9
; boquete 4.5 6.0 0.9''',
    'gt_vigas': '''
; atrezo go_estela 1 7 dx=-1.00 dz=0.00 giro=26 bloquea=si
; atrezo go_candil 2 1 dz=0.66 dy=0.95 luz=si
; atrezo ss_hangingivy_03 1 1 dz=0.40 dy=1.2 escala=0.9
; atrezo ss_hangingivy_05 7 1 dz=0.40 dy=1.2 escala=0.9
; atrezo ss_rubble_01 7 7 dx=0.6 dz=0.2 giro=50 escala=0.8
; atrezo calca_triquetra_suelo 4 7
; boquete 4.5 7.0 0.8''',
}
# Repisas: entre el muro fino (va por el centro de su casilla) y un estanque o una sima queda media casilla por la que se rodeaba el agua (playtest de Pablo, 22/12: «es saltable»). Dos pilastras
# del pack cierran cada repisa por sus dos extremos, a la vista. (columna del muro, lado hacia el agua, primera fila, última fila)
def pilastras(*repisas):
    r = []
    for x, lado, y0, y1 in repisas:
        if y0 == y1:
            r.append('; atrezo ss_pillar_02 %d %d dx=%.2f bloquea=si r=0.43' % (x, y0, 0.72 * lado))
        else:
            r += ['; atrezo ss_pillar_02 %d %d dx=%.2f dz=%.2f bloquea=si r=0.43' % (x, y, 0.72 * lado, dz) for y, dz in ((y0, -0.7), (y1, 0.7))]
    return r


REPISAS = {'gs_barca': [(2, 1, 3, 3), (6, -1, 3, 3)], 'gs_carbonera': [(0, 1, 4, 5), (8, -1, 4, 5)], 'gs_desague': [(0, 1, 3, 4), (8, -1, 3, 4)], 'gs_pozo': [(1, 1, 3, 5), (7, -1, 3, 5)], 'gs_hiedra': [(1, 1, 3, 4), (7, -1, 3, 4)], 'gs_cima': [(0, 1, 2, 2), (8, -1, 2, 2)], 'gt_vigas': [(0, 1, 3, 5), (8, -1, 3, 5)], 'gt_cocinas': [(0, 1, 3, 5), (8, -1, 3, 5)]}

for _c, _v in VESTIDO.items():
    SALAS[_c]['adorno'] = [l for l in _v.strip().split('\n')] + pilastras(*REPISAS.get(_c, []))


# ---------------------------------------------------------------------------------------------------------------------
#  Los tres niveles
# ---------------------------------------------------------------------------------------------------------------------
def casas():
    n = Nivel('GondCasas', 57, 28, 'LAS CASAS DE GONDEMUNDE (salas de recompensa rápida del barrio)')
    n.poner('; techo -1 -1 58 29')
    for cid, ox, oy, ident in (('gs_horno', 3, 3, 'horno'), ('gs_bodega', 17, 3, 'bodega'), ('gs_lavadoiro', 3, 17, 'lavadoiro'), ('gs_lagar', 17, 17, 'lagar'),
                             ('gs_barca', 31, 3, 'barca'), ('gs_forja', 45, 3, 'forja'), ('gs_carbonera', 31, 17, 'carbonera'), ('gs_cubo', 45, 17, 'aljibero')):
        n.sala(cid, ox, oy)
        s = SALAS[cid]
        h = len(s['plano'])
        n.poner('; zona %d,%d..%d,%d mazmorra_techada mezcla=0.8 rotulo=%s' % (ox, oy, ox + 8, oy + h - 1, s['titulo'].replace(' ', '_')),
                '; pieza en_%s entrada %d %d mira=n' % (ident, ox + 4, oy + h - 2),
                '; pieza sale_%s salida %d %d a=Ruinas_01:casa_%s marca=si' % (ident, ox + 4, oy + h - 1, ident))
    n.escribir()
    return n


def prision():
    n = Nivel('GondPrision', 45, 38, 'LA PRISIÓN MOURA (los calabozos viejos bajo la cárcel)')
    n.poner('; techo -1 -1 46 39', '; zona 1,1..41,25 mazmorra_techada mezcla=0.8 rotulo=Prisión_Moura')
    # ala norte (izquierda), ala oeste, el aljibe y el ala este; abajo, la galería de celdas
    n.sala('gs_tres_pilas', 2, 11)
    n.sala('gs_caneria', 2, 2)
    n.sala('gs_desague', 11, 11)
    n.sala('gs_acequia', 11, 2)
    n.sala('gs_calefactor', 32, 11)
    n.sala('gs_ronda', 32, 2)
    AX, AY = 21, 2
    n.sello(['#####.#####', '#####R#####', '#.........#', '###ccccc###', '###ccccc###', '###ccccc###', '#.........#', '#.........#', '#.#..A..#.#', '#.........#', '#.........#', '#.........#',
             '#.#.....#.#', '#..W...W..#', '#.........#', '#.........#', '#.#.....#.#', '#.........#'], AX, AY)
    def a(x, y):
        return '%d,%d' % (AX + x, AY + y)
    p = 'gondprision.'
    n.poner('', '; ---- EL ALJIBE: cada ramal que vuelve a correr lo llena un tercio; con los tres, las tablas quedan a ras y se sale al claustro ----',
            # 23/12 (playtest de Pablo: «una forma de resolver esto podría ser usar tu agua para llenar la piscina»): echó ocho hechizos y no se notó, porque eran 27 casillas. Con 15, un haz sostenido
            # sube el agua a ojos vistas y lo que falte se puede poner a mano; los ramales siguen siendo lo rápido (y lo que tiene los cofres).
            '; pieza vaso cuenca %d %d celdas=%s..%s estable=si' % (AX + 3, AY + 3, a(3, 3), a(7, 5)),
            '; pieza tablas puente_tablas %d %d celdas=%s+%s+%s margen=0.18' % (AX + 5, AY + 5, a(5, 5), a(5, 4), a(5, 3)),
            # las tres marcas (Pablo, 22/12: «el agua debería llegar hasta los sensores de nivel»): cada ramal sube el agua hasta la siguiente; la tercera rebosa por el surco hasta la reja
            '; pieza marca_1 nivel %d %d objetivo=0.28' % (AX + 3, AY + 5), '; pieza marca_2 nivel %d %d objetivo=0.52' % (AX + 7, AY + 5),
            '; pieza marca_3 nivel %d %d objetivo=0.72' % (AX + 7, AY + 3),
            '; pieza salida_aljibe puerta %d %d modelo=reja abierto=%saljibe.puerta' % (AX + 5, AY + 1, p))
    # La pelea de la nave (Pablo, 22/12: «Sí, dos peleas»): la plantilla «Carga y tirador». Dos guerreros cerca de la puerta y un arquero al fondo. Sin cerrojo: se puede huir. Nacen a
    # tres casillas o más del vaso, y las tablas y la salida quedan libres. La tinaja de resina es la misma ayuda que lleva la plantilla.
    n.poner('; pieza vg_nave vigia %d %d de=%s..%s flag=%saljibe.limpio carga=si' % (AX + 1, AY + 6, a(1, 6), a(9, 16), p),
            '; pieza resina jarron %d %d contenido=resina' % (AX + 1, AY + 15))
    for i, (cid, x) in enumerate((('gs_acequia', 3), ('gs_caneria', 5), ('gs_ronda', 7))):
        n.poner('; pieza ramal_%d manantial %d %d caudal=8 volumen=0 rampa=no inicia=no' % (i + 1, AX + x, AY + 3),
                '; puzle corre_%d cuando=flag.%s%s.ramal hace=ramal_%d.abrir_cauce(8,26)' % (i + 1, p, cid, i + 1))
    n.poner('; puzle lleno cuando=marca_3.alcanzado hace=salida_aljibe.abrir y=flag.poner(%saljibe.lleno)' % p,
            '; pieza a_claustro salida %d %d a=Ruinas_01:desde_prision' % (AX + 5, AY))
    n.poner('; ---- vestido del aljibe y de la galería ----')
    n.poner(*['; atrezo ss_pillar_02 %d %d dx=%.2f dz=%.2f bloquea=si r=0.43' % (AX + x, AY + y, 0.72 * s, dz) for x, s in ((2, 1), (8, -1)) for y, dz in ((3, -0.7), (5, 0.7))])
    for x, y in ((2, 1), (8, 1)):
        n.poner('; atrezo go_candil %d %d dz=0.66 dy=0.95 luz=si' % (AX + x, AY + y))
    n.poner('; atrezo calca_espiral_suelo %d %d' % (AX + 5, AY + 10), '; atrezo go_columna_caida %d %d dx=0.35 giro=84 bloquea=si' % (AX + 8, AY + 14),
            '; atrezo raices_musgo %d %d dx=-0.4' % (AX + 1, AY + 6), '; atrezo go_estela %d %d dx=0.75 giro=-30 bloquea=si' % (AX + 9, AY + 8), '; atrezo ss_rubble_01 %d %d dx=0.4 dz=0.3' % (AX + 9, AY + 13),
            '; boquete %.1f %.1f 1.3' % (AX + 5, AY + 4.5), '; boquete %.1f %.1f 0.9' % (AX + 5, AY + 11.0))
    for i, x in enumerate((5, 11, 18, 26, 34, 39)):
        n.poner('; atrezo go_candil %d 19 dz=0.66 dy=0.95 luz=si' % x if i % 2 == 0 else '; atrezo sh_cadena %d 19 dz=0.32 dy=0.75' % x)
    for x in (9, 20, 31):
        n.poner('; boquete %d 20.8 0.7' % x)
    for x in (8, 14, 25, 35):
        n.poner('; atrezo paja %d 23 dz=-0.3' % x if x in (8, 25) else '; atrezo ss_rubble_01 %d 24 dx=0.4 dz=0.3 escala=0.8' % x)
    n.poner('; atrezo sh_cuenco_d2 25 24 dz=0.3 escala=0.35')
    n.suelo(2, 20, 40, 21)
    n.poner('', '; ---- LA GALERÍA DE CELDAS ----',
            '; pieza desde_celda entrada 4 20 mira=e', '; pieza a_celda salida 2 20 a=Ruinas_01:desde_calabozo celdas=2,20+2,21')
    for i, x in enumerate((8, 14, 25, 35)):
        n.suelo(x, 22, x, 22)
        n.suelo(x - 1, 23, x + 1, 24)
        n.poner('; pieza vasija_%d jarron %d 24 botin=zona' % (i, x - 1 if i % 2 else x + 1))
    prision_nuevo(n)
    return n


def prision_nuevo(n):
    """25/12/2026 (láminas de Pablo): las cocinas al sur de la galería y los tres atajos «desde el final de cada ramal»."""
    p = 'gondprision.'
    # ---- LAS COCINAS: un hueco con escalera en el muro sur de la galería y la sala en filas nuevas ----
    n.sala('gt_cocinas', 16, 28)
    n.suelo(20, 22, 20, 22)
    n.poner('; zona 16,28..24,36 mazmorra_techada mezcla=0.8 rotulo=Las_cocinas',
            '; pieza escalera_cocinas adorno_go 20 22 modelo=escalones giro=180')
    # ---- EL CEBO (28/12): el calabozo hondo, a la derecha de las cocinas. Va DETRÁS de ellas para que los prefijos cat1..cat7 no cambien (esta es cat8_). ----
    n.sala('gs_cebo', 25, 28)
    n.suelo(31, 22, 31, 22)
    n.poner('; zona 25,28..43,36 mazmorra_techada mezcla=0.8 rotulo=El_calabozo_hondo',
            '; pieza escalera_cebo adorno_go 31 22 modelo=escalones giro=180',
            '; pieza en_cebo entrada 31 35 mira=n')
    # ---- LOS ATAJOS: llevan a la orilla SUR del vaso; se abren para siempre al poner el ramal de su sala ----
    for x in (22, 30):
        n.g[4][x] = '#'                       # el paso de las bocas no da a la orilla norte (y por simetría, igual al otro lado)
    n.poner('', '; ---- ATAJOS DE LOS RAMALES AL ALJIBE ----')
    for x, y in ((19, 7), (20, 7), (21, 7), (21, 8)):                        # A2 · de la trastienda de la acequia
        n.suelo(x, y, x, y)
    for x, y in ((32, 4), (31, 4), (31, 5), (31, 6), (31, 7), (31, 8)):      # A3 · del final de las bocas de fuego
        n.suelo(x, y, x, y)
    for x, y in ((6, 1), (6, 2), (20, 10), (21, 10)):                        # A1 · paso superior de la cañería a una hornacina del aljibe
        n.suelo(x, y, x, y)
    for ident, x, y, atajo, ramal in (('atajo_acequia', 20, 7, 'acequia', 'gs_acequia'), ('atajo_bocas', 32, 4, 'bocas', 'gs_ronda'),
                                      ('atajo_caneria', 6, 2, 'caneria', 'gs_caneria'), ('atajo_caneria_b', 21, 10, 'caneria', 'gs_caneria')):
        n.poner('; pieza %s puerta %d %d modelo=reja abierto=%satajo_%s.abierto' % (ident, x, y, p, atajo),
                '; puzle abre_%s cuando=flag.%s%s.ramal hace=%s.abrir' % (ident, p, ramal, ident))
    n.poner('; pieza escalera_paso adorno_go 6 1 modelo=escalones')
    pares = ['20,22>20,35:n:Bajar a las cocinas', '20,36>20,21:n:Subir', '31,22>31,35:n:Bajar al calabozo hondo', '31,36>31,21:n:Subir', '6,1>20,10:e:Paso superior', '20,10>6,1:s:Paso superior']
    n.escribir('\n[node name="Escaleras" type="Node3D" parent="."]\nscript = ExtResource("3_esc")\npares = PackedStringArray(%s)\n' % ', '.join('"%s"' % q for q in pares))


def torre():
    n = Nivel('GondTorre', 65, 32, 'LA TORRE DE HEDRA (el depósito de agua de la ciudadela)')
    n.poner('; techo -1 13 66 33', '; techo -1 -1 15 12', '; techo 34 -1 50 12')
    pares = []
    # El orden de COLOCACIÓN manda en los prefijos catN_: las dos salas nuevas (25/12) van detrás de las que había. El de RECORRIDO, de abajo arriba, es `ORDEN`.
    pl = [('gs_pozo', 3, 20, 4, 4), ('gs_cal', 19, 20, 3, None), ('gs_dos_tomas', 36, 20, 4, 4), ('gs_hiedra', 3, 3, 4, 4), ('gs_cima', 20, 3, 4, None),
          ('gt_caldera', 53, 20, 4, 4), ('gt_vigas', 36, 3, 4, 4)]
    ORDEN = ('gs_pozo', 'gs_cal', 'gt_caldera', 'gs_dos_tomas', 'gt_vigas', 'gs_hiedra', 'gs_cima')
    ent_de, arr_de = {}, {}
    for cid, ox, oy, xs, xn in pl:
        n.sala(cid, ox, oy)
        s = SALAS[cid]
        h, w = len(s['plano']), len(s['plano'][0])
        luz = 'atardecer' if cid == 'gs_cima' else 'mazmorra_techada'
        n.poner('; zona %d,%d..%d,%d %s mezcla=0.8 rotulo=Torre_de_Hedra' % (ox, oy, ox + w - 1, oy + h - 1, luz))
        ent_de[cid] = (ox + xs, oy + h - 1)
        arr_de[cid] = (ox + 7, oy + 3) if cid == 'gs_cal' else (ox + (xn or 4), oy)
    ent, arr = [ent_de[c] for c in ORDEN], [arr_de[c] for c in ORDEN]
    for i in range(len(ORDEN) - 1):
        pares.append('%d,%d>%d,%d:n:Subir' % (arr[i] + (ent[i + 1][0], ent[i + 1][1] - 1)))
        lx, ly, mira = (arr[i][0], arr[i][1] + 1, 's') if ORDEN[i] != 'gs_cal' else (arr[i][0] - 2, arr[i][1], 'o')
        if ORDEN[i] in ('gs_pozo', 'gs_dos_tomas', 'gt_caldera'):      # salas con reja arriba: se aparece una casilla más abajo
            ly += 1
        pares.append('%d,%d>%d,%d:%s:Bajar' % (ent[i + 1] + (lx, ly, mira)))
    n.poner('', '; ---- ENTRADA, ESCALERAS (las lleva escenas/escaleras_planta.gd) Y LA GRÚA QUE BAJA A LA CALLE ----',
            '; pieza inicio entrada %d %d mira=n' % (ent[0][0], ent[0][1] - 1), '; pieza a_calle salida %d %d a=Ruinas_01:desde_torre' % ent[0],
            '; pieza a_calle_grua salida %d %d a=Ruinas_01:desde_torre' % arr[-1])
    n.escribir('\n[node name="Escaleras" type="Node3D" parent="."]\nscript = ExtResource("3_esc")\npares = PackedStringArray(%s)\n' % ', '.join('"%s"' % q for q in pares))
    return n


LUGAR = dict(gs_horno='barrio', gs_bodega='barrio', gs_lavadoiro='barrio', gs_lagar='barrio', gs_barca='barrio', gs_forja='barrio', gs_carbonera='barrio', gs_cubo='barrio',
             gs_desague='Prisión Moura', gs_acequia='Prisión Moura', gs_tres_pilas='Prisión Moura',
             gs_caneria='Prisión Moura', gs_calefactor='Prisión Moura', gs_ronda='Prisión Moura', gs_pozo='Torre de Hedra', gs_cal='Torre de Hedra', gs_dos_tomas='Torre de Hedra',
             gs_hiedra='Torre de Hedra', gs_cima='Torre de Hedra',
             gt_cocinas='Prisión Moura', gs_cebo='Prisión Moura', gt_caldera='Torre de Hedra', gt_vigas='Torre de Hedra')


def main():
    for cid, s in SALAS.items():
        s['lugar'] = LUGAR[cid]
        escribir('herramientas/generador_mapas/catalogo/%s.txt' % cid, plantilla(s))
    donde = []
    for f in (casas, prision, torre):
        n = f()
        donde += n.salas
        print('%-12s %d x %d  %d salas  %d líneas' % (n.nombre, n.w, n.h, len(n.salas), len(n.lineas)))
    for d in donde:
        s = SALAS[d['cid']]
        d.update(titulo=s['titulo'], lugar=s['lugar'], tipo=s['tipo'], plano=s['plano'], pruebas=s['pruebas'])
    escribir('docs/conceptos/%s/salas.json' % TANDA, json.dumps(donde, ensure_ascii=False, indent=1) + '\n')


if __name__ == '__main__':
    main()
