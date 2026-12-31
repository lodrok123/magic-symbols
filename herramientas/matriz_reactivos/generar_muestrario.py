# -*- coding: utf-8 -*-
"""MUESTRARIO DE REACTIVOS (12/12/2026, plan docs/PLAN_REACTIVOS_2026-12-12.md, fase 2).

Genera el nivel de PRUEBA `mundo/datos_nivel/mapas/MuestrarioReactivos.txt`: una rejilla de «sellos» de 7 x 7 casillas, cada uno
con UNA pieza reactiva (y lo mínimo que necesita alrededor: agua, cauce, pared, raíles...). Lo recorre
`herramientas/escenario_matriz_reactivos.gd`, que lanza a cada pieza fuego, agua, tierra, la tecla E y un pulso y anota qué pasa.

    python herramientas/matriz_reactivos/generar_muestrario.py

Escribe también `herramientas/matriz_reactivos/muestrario.json` (qué pieza hay en cada sello, a qué casilla se apunta y desde dónde)
y la lista de tipos de pieza que NO se miden aquí, con su motivo (`EXCLUIDOS`). Para añadir una pieza nueva: un `s(...)` más abajo.

Coordenadas de un sello: (0,0) arriba a la izquierda; por defecto todo es suelo, la pieza va en (3,3) y se le lanza desde (3,5).
Las coordenadas de las líneas (`x y` de la pieza y las claves de casillas: celdas=, de=, ruta=...) se escriben relativas al sello.

13/12/2026 (revisión jugable de Pablo: «no sé qué hay que probar», «no reacciona», «no funciona»): un sello puede llevar además
  · `probar`  la línea «Qué probar» que enseña el panel de escenas/revision_reactivos.gd;
  · `demo`    los pasos de la demostración automática (si no, el primer estímulo que la matriz midió). Cada paso es un texto:
              fuego | agua | tierra [:x,y]      flecha a esa casilla del sello (sin casilla, a `obj`)
              toque_agua | toque_fuego [:x,y]   el elemento SOLO (toque básico: actúa en la casilla de delante)
              E | pulso                          como siempre
              ir:x,y                             lleva a la jugadora a esa casilla (pisar una placa, cambiar de sitio para el siguiente paso)
              empujar:<id>:n|e|s|o              empuja ese bloque o roca una casilla
              accion:<id>.<acción>               la acción de mapa de esa pieza (como una regla)
              esperar:<s>
  · `libro`   las tres páginas del libro en ese sello («fuego+flecha», «agua» = agua sola…); sin él, flecha de fuego, de agua y de tierra.
En `extra` valen también líneas `; puzle …` (se copian tal cual: no llevan casillas) y `; giro x y grados`.
"""
import json
import os
import re

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, "..", ".."))
MAPA = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", "MuestrarioReactivos.txt")
INDICE = os.path.join(AQUI, "muestrario.json")
LADO = 7            # casillas de un sello
PASO = LADO + 1     # un muro entre sellos
COLUMNAS = 10
CLAVES_CASILLAS = ("celdas", "de", "ruta", "en", "canal", "rieles", "sala", "sitios", "enlaces", "camino", "hasta", "plato", "raices")
SUELO = ["......."] * LADO
LETRA_MAQUETA = {"tinaja": "u", "totem": "i", "emisor": "e", "brasero": "T", "seto": "z"}      # = Puzle3D.LETRA_MAQUETA

# Tipos de `Puzle3D.CLAVES` que este muestrario NO mide, con el motivo. El escenario falla si aparece un tipo que no está ni aquí ni en un sello.
EXCLUIDOS = {
    "cuenca": "solo datos del agua (sin nodo): se mide con nivel, compuerta, molino y balsa",
    "manantial": "solo datos del agua (sin nodo): se mide con compuerta y molino",
    "decorado": "adorno sin mecánica",
    "muestrario": "sala de muestra de piezas de arte, sin mecánica",
    "rostro": "pieza de escenario (rostro de Giamonios), sin reacción a hechizos",
    "entrada": "punto de llegada del nivel",
    "salida": "cambia de nivel: no se puede usar dentro de la prueba",
    "zona_recolectables": "sortea recolectables que ya se miden uno a uno",
    "vigia": "lógica de sala: depende de enemigos",
    "cerrojo": "lógica de sala: depende de enemigos",
    "limo": "enemigo (hoja Enemigos)", "golem": "enemigo (hoja Enemigos)", "gatopedro": "enemigo (hoja Enemigos)",
    "sal": "pieza del Gatipedro (la prueba prueba_gatipedro_habilidades la mide)",
    "jaula": "pieza del Gatipedro: solo la usa el gato en pánico",
    "goblin_escudo": "enemigo (hoja Enemigos)", "goblin": "enemigo (hoja Enemigos)", "goblin_coraza": "enemigo (hoja Enemigos)",
    "chaman": "enemigo (hoja Enemigos)", "asesino": "enemigo (hoja Enemigos)", "loberno": "enemigo (hoja Enemigos)",
    "elemental_jefe": "jefe (hoja Enemigos)", "mouro": "enemigo (hoja Enemigos)", "compana": "enemigo (hoja Enemigos)",
    "dragon_jefe": "jefe de pruebas (hoja Enemigos)", "verraco": "enemigo (hoja Enemigos)", "coca": "jefe (hoja Enemigos)",
    "hondero": "enemigo (hoja Enemigos)", "druida": "enemigo (hoja Enemigos)",
    "logica": "solo combina señales de otras piezas (puertas y/o/no), sin reacción a hechizos",
    "adorno_go": "atrezo de Gondemunde sin mecánica",
}

SELLOS = []


def s(nombre, tipo, params="", filas=None, extra=(), obj=(3, 3), desde=(3, 5), pieza=None, letra=None, sin_pieza=False, probar="", demo=None, libro=None):
    """Un sello. `pieza` = casilla de la pieza si no es `obj`; `letra` = letra de maqueta que se pone en `obj`; `sin_pieza` = solo letras."""
    f = [list(x) for x in (filas or SUELO)]
    assert len(f) == LADO and all(len(x) == LADO for x in f), nombre
    px, py = pieza or obj
    if letra is None and not sin_pieza:
        letra_pieza = LETRA_MAQUETA.get(tipo)       # la maqueta pone estas piezas por letra: la línea `; pieza` solo les da nombre y claves
        if letra_pieza:
            f[py][px] = letra_pieza
    if letra:
        f[obj[1]][obj[0]] = letra
    lineas = [] if sin_pieza else ["; pieza %s %s %d %d %s" % (nombre, tipo, px, py, params)]
    lineas += list(extra)
    SELLOS.append({"nombre": nombre, "tipo": tipo, "params": params, "filas": ["".join(x) for x in f], "lineas": lineas, "obj": obj, "desde": desde,
                   "sin_pieza": sin_pieza, "probar": probar, "demo": list(demo or []), "libro": list(libro or [])})


def filas(*parches):
    """Suelo con parches (x0, y0, x1, y1, letra)."""
    f = [list(x) for x in SUELO]
    for x0, y0, x1, y1, l in parches:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                f[y][x] = l
    return ["".join(x) for x in f]


# ---------------------------------------------------------------------------------------------------------------------
#  Letras de la maqueta (Marcador3D.LETRAS): reactivos que se ponen con una letra, sin línea `; pieza`
# ---------------------------------------------------------------------------------------------------------------------
for nombre, letra, tipo in [("l_seto", "z", "seto"), ("l_tronco", "l", "tronco"), ("l_totem_fuego", "j", "totem"), ("l_totem_agua", "k", "totem"),
                            ("l_totem_rayo", "i", "totem"), ("l_fogata", "F", "fogata"), ("l_brasero", "T", "brasero"), ("l_seta", "s", "seta"),
                            ("l_flor", "f", "flor"), ("l_raiz", "q", "raiz"), ("l_telarana", "r", "telarana"), ("l_setas", "h", "setas"),
                            ("l_emisor", "e", "emisor"), ("l_cofre", "Z", "cofre"), ("l_surtidor", "u", "surtidor"), ("l_cuenco", "C", "cuenco"),
                            ("l_puerta_goblin", "y", "puerta_goblin"), ("l_torre_goblin", "o", "torre_goblin"),
                            ("l_hierba", "g", "hierba"), ("l_suelo", ".", "casilla_suelo")]:
    s(nombre, tipo, letra=letra, sin_pieza=True)
# La placa de PESO (letra K): solo la hunde algo que pese (una roca, un bloque, la tierra de un hechizo). Con su roca al lado.
s("l_placa", "placa", letra="K", sin_pieza=True, extra=["; pieza l_placa_r roca_empujable 3 4 tam=mediana"],
  probar="Písala: cede un poco pero no se queda (tú no pesas bastante). Empuja la roca encima: se hunde, se enciende en verde y se queda.",
  demo=["ir:3,3", "esperar:1.2", "ir:3,5", "esperar:0.6", "empujar:l_placa_r:n"])
s("l_charca", "charca", filas=filas((2, 2, 4, 3, "~")), sin_pieza=True)

# ---------------------------------------------------------------------------------------------------------------------
#  Piezas sueltas (suelo, pieza en el centro)
# ---------------------------------------------------------------------------------------------------------------------
s("pulsador_magia", "pulsador", "modo=magia")
s("pulsador_agua", "pulsador", "modo=agua")
s("pulsador_presencia", "pulsador", "modo=presencia")
s("barril", "barril")
s("barril_pequeno", "barril", "tam=pequeno")
s("tinaja_fragil", "tinaja_fragil")
s("barril_almacen", "barril_almacen")
s("caldera", "caldera")
s("nexo", "nexo")
s("puerta", "puerta")
s("puerta_reja", "puerta", "modelo=reja")
s("puerta_llave", "puerta", "modelo=llave llave=mr.puerta_llave.llave gasta=no abierto=mr.puerta_llave.puerta")
s("brasero", "brasero")
s("brasero_cueva", "brasero", "modelo=cueva")
s("brasero_pie", "brasero", "modelo=pie")
s("brasero_pared", "brasero", "modelo=pared dura=6")
s("brasero_encendido", "brasero", "encendido=si")
s("seto", "seto")
s("seto_mojable", "seto", "mojable=si")
s("cofre", "cofre", "abierto=mr.cofre.abierto da=oro:5")
s("cofre_llave", "cofre", "abre_si=tener.llave gasta=si abierto=mr.cofre_llave.abierto da=oro:5")
s("cofre_epico", "cofre", "modelo=epico abierto=mr.cofre_epico.abierto da=oro:5")
s("muro", "muro", "golpes=2")
s("muro_termico", "muro", "termica=si")
s("lava", "lava", "celdas=3,2..3,3 vuelve=10", filas=filas((3, 2, 3, 3, "R")), pieza=(3, 2))
for t in ["seta", "flor", "raiz", "lavanda", "bayas", "helecho", "flor_silvestre", "musgo", "helecho_cueva", "seta_palida", "alga", "basalto",
          "tronco_resina", "ramas", "bejin", "brote_chispa", "cristal_escarcha"]:
    s(t, t)
s("rebusca", "rebusca", "bioma=bosque")
s("nenufar", "nenufar", filas=filas((4, 2, 6, 4, "~")))
s("espadana", "espadana", filas=filas((4, 2, 6, 4, "~")),
  probar="Se coge con E. Lo que hay que mirar: crece en la orilla, pegada al agua (en el juego solo se siembra junto a agua).")
s("colmena", "colmena")
s("nido", "nido")
s("arbol", "arbol", "modelo=pino")
s("baba", "baba")
s("baba_seca", "baba", "seca=si")
s("condensador", "condensador", "agua=6 capacidad=4")
s("liquidos", "liquidos", "agua=1 aceite=1 salmuera=1")
s("bancal_tocon", "bancal", "flag=mr.bancal_tocon.germino modelo=tocon")
s("bancal_surco", "bancal", "flag=mr.bancal_surco.germino modelo=surco dir=n", filas=filas((0, 2, 6, 3, "~")), obj=(3, 4), desde=(3, 6),
  extra=["; pieza bancal_surco_p puente 3 3 celdas=3,3+3,2 estilo=zarcillos dir=n tendido_si=flag.mr.bancal_surco.germino",
         "; puzle bancal_surco_crece cuando=bancal_surco.germino hace=bancal_surco_p.tender"],
  libro=["fuego+flecha", "agua", "tierra+flecha"], demo=["toque_agua"],
  probar="Riégalo: página 2 (agua sola, sin glifo) mirando a la pila. Se llena, el nudo despierta y los zarcillos tienden el puente sobre el río.")
s("nube_veneno", "nube_veneno", "vida=0 radio=1")
s("respiradero", "respiradero", "cada=4 vida=3 radio=1")
s("mecanismo_pinchos", "mecanismo", "tipo=pinchos")
s("mecanismo_prensa", "mecanismo", "tipo=prensa cada=3 dura=1")
s("mecanismo_pendulo", "mecanismo", "tipo=pendulo dir=e")
s("mecanismo_roca", "mecanismo", "tipo=roca dir=n largo=3 cada=4", obj=(3, 4), desde=(3, 6))
s("colgante_contrapeso", "colgante", "tipo=contrapeso lado=n")
# Cesta, cubo y balanza (13/12, Pablo: «no sirve como reactivo si no se puede probar», «no reacciona al peso»): cada uno con la REJA que levanta
# (suelta en el claro, dos casillas a su izquierda: metida en el muro del norte la tapaban las copas de los árboles) y con lo que lo carga a un gesto:
# la roca delante de la cesta, la pila de agua junto al cubo, la roca delante del platillo que manda. La balanza de antes tenía la roca delante del
# OTRO platillo (el que ya está abajo): al empujarla no pasaba nada.
def _regla_reja(n):
    return ["; pieza %s_rj puerta %d 2 modelo=reja" % (n, 1 if n.endswith("balanza") else 2),
            "; puzle %s_abre cuando=%s.tira hace=%s_rj.abrir" % (n, n, n), "; puzle %s_cierra cuando=%s.suelta hace=%s_rj.cerrar" % (n, n, n)]


s("colgante_cesta", "colgante", "tipo=cesta pide=2 lado=n", pieza=(4, 3), obj=(4, 3), desde=(4, 5),
  extra=_regla_reja("colgante_cesta") + ["; pieza colgante_cesta_r roca_empujable 4 4 tam=mediana"], demo=["empujar:colgante_cesta_r:n"],
  probar="Empuja la roca (anda contra ella) hasta la cesta: con su peso la cesta baja y la reja del fondo sube. Sácala de lado y la reja cae.")
s("colgante_cubo", "colgante", "tipo=cubo pide=2 gotea=6 lado=n", pieza=(4, 3), obj=(3, 3), desde=(3, 5),
  extra=_regla_reja("colgante_cubo") + ["; pieza colgante_cubo_pila pulsador 3 3 modo=agua",
                                        "; puzle colgante_cubo_llena cuando=colgante_cubo_pila.pulsado hace=colgante_cubo.llenar"], demo=["agua"],
  probar="Flecha de agua (2) a la pila: el cubo se llena, baja y sube la reja. Gotea: a los 6 s pesa menos y la reja vuelve a caer (es un reloj).")
s("colgante_balanza", "colgante", "tipo=balanza en=5,3 lado=n", extra=_regla_reja("colgante_balanza") + [
    "; pieza colgante_balanza_r roca_empujable 3 4 tam=mediana", "; pieza colgante_balanza_r2 roca_empujable 5 3 tam=pequena"],
  demo=["empujar:colgante_balanza_r:n"],
  probar="Empuja la roca grande al platillo vacío: pesa más que la pequeña del otro platillo, así que baja, el otro sube y se levanta la reja.")
s("mamoa", "mamoa")
s("atril", "atril", "pagina=fuego+linea_x permite=fuego sala=1,1..5,5 hasta=mr.atril.limpio")
s("jarron", "jarron")
for c in ["resina", "agua", "baba", "humo"]:
    s("jarron_" + c, "jarron", "contenido=" + c)
s("jarron_anfora", "jarron", "modelo=anfora_asas_a")
s("caja", "caja")
s("caja_pequena", "caja", "pequena=si")
s("bloque_piedra", "bloque", "material=piedra")
s("bloque_hielo", "bloque", "material=hielo")
s("roca_empujable", "roca_empujable")
s("roca_magma", "roca_empujable", "variante=magma")
s("guardian", "guardian", "en=1,3+5,3",      # las marcas a los lados: detrás del tótem (3,1) la cámara no las veía
  probar="Dale con cualquier flecha: el tótem se enciende y levanta una barrera de ESE elemento en las dos losas rúnicas de los lados.")

# ---------------------------------------------------------------------------------------------------------------------
#  Pulso (la Cueva)
# ---------------------------------------------------------------------------------------------------------------------
s("cristal", "cristal", "cada=0")
s("veta", "veta", "celdas=3,3..4,3")
s("receptor", "receptor", "elemento=fuego")
s("prisma", "prisma", "dir=o")
s("geoda", "geoda")
s("estalagmita", "estalagmita", "cae=s")
s("columna", "columna", "golpes=2 cae=n")
s("estatuas", "estatuas", "celdas=1,1+3,1+5,1 secuencia=fuego,agua,tierra flag=mr.estatuas.hecha", pieza=(1, 1), obj=(3, 1), desde=(3, 3))
s("pared_hueca", "pared_hueca", "flag=mr.pared_hueca.abierta mira=s", filas=filas((0, 0, 2, 2, "#"), (4, 0, 6, 2, "#")), obj=(3, 2), desde=(3, 4))
s("vagoneta", "vagoneta", "rieles=3,1..3,3")
s("aguja", "aguja", "a=o b=e tronco=s", extra=["; pieza aguja_vag vagoneta 3 5 rieles=3,3..3,5+1,3..2,3+4,3..5,3 sentido=n"], desde=(3, 1))

# ---------------------------------------------------------------------------------------------------------------------
#  Con contexto: agua, cauce, pared, braseros
# ---------------------------------------------------------------------------------------------------------------------
CAUCE = filas((3, 0, 3, 4, "c"))
s("compuerta", "compuerta", "abre_con=fuego vertical=no", filas=CAUCE, desde=(5, 3),      # de lado: una flecha de fuego se apaga si cruza el agua del cauce
  extra=["; pieza compuerta_m manantial 3 0 caudal=1.5 rampa=no", "; pieza compuerta_c cuenca 3 1 celdas=3,1..3,2", "; pieza compuerta_d cuenca 3 4 fijo=0.02"])
s("molino", "molino", "umbral=0.3", filas=CAUCE, obj=(3, 2), desde=(5, 2),
  extra=["; pieza molino_m manantial 3 0 caudal=1.5 rampa=no", "; pieza molino_c cuenca 3 1 celdas=3,1..3,3", "; pieza molino_d cuenca 3 4 fijo=0.02"])
# 13/12 (Pablo: «cambiar prueba para permitir que se pruebe»): la cuenca del detector se LLENA con una tinaja (agua) y se VACÍA por una compuerta (fuego).
# La tinaja vierte hacia SU izquierda, que sin giro es el ESTE del mapa (Reactivo3D.INCLINA_HACIA): por eso va al oeste de lo que llena.
s("nivel", "nivel", "objetivo=0.45", filas=filas((2, 2, 3, 3, "c"), (4, 3, 5, 3, "c"), (1, 2, 1, 2, "u")), obj=(3, 3), desde=(3, 5),
  extra=["; pieza nivel_c cuenca 2 2 celdas=2,2..3,3 nivel=0.3", "; pieza nivel_t tinaja 1 2 canal=2,2",
         "; puzle nivel_vierte cuando=nivel_t.agua_llega hace=nivel_t.abrir_cauce(5,9)",
         "; pieza nivel_k compuerta 4 3 abre_con=fuego cierra_con=agua", "; pieza nivel_d cuenca 5 3 fijo=0.02"],
  demo=["ir:1,4", "agua:1,2", "esperar:13", "ir:4,5", "fuego:4,3"],
  probar="Agua (2) a la tinaja: la cuenca sube hasta la marca dorada del poste y su bola se enciende en verde. Fuego (1) a la compuerta: se vacía y se apaga.")
# 13/12 (Pablo: «está girado y tendría que llenar la balsa»): antes el canal estaba al OESTE y la tinaja vertía al este, fuera de él, y ninguna regla abría el cauce.
s("tinaja", "tinaja", "canal=2,3", filas=filas((2, 3, 2, 3, "c"), (3, 2, 5, 4, "c")), obj=(1, 3), desde=(1, 5),
  extra=["; pieza tinaja_c cuenca 3 2 celdas=3,2..5,4", "; puzle tinaja_vierte cuando=tinaja.agua_llega hace=tinaja.abrir_cauce(3,22)"],
  probar="Flecha de agua (2) a la tinaja: se llena, se inclina y vierte por el canal hasta llenar la balsa de piedra de al lado.")
s("totem", "totem", letra="i")
s("emisor", "emisor", letra="e")
# 13/12 (Pablo: «no sé qué hay que aceptar aquí»): la balsa no flotaba nunca (0,35 de agua y pide 0,5). Ahora una tinaja llena la cuenca y la balsa trae un cofre.
s("balsa", "balsa", "ruta=3,1+4,1+4,2+4,3 cofre=balsa_cf calado=0.5 vel=1.5", filas=filas((2, 1, 4, 3, "c"), (1, 2, 1, 2, "u")), obj=(2, 1), desde=(1, 4),
  extra=["; pieza balsa_c cuenca 2 1 celdas=2,1..4,3 nivel=0.35 estable=si", "; pieza balsa_t tinaja 1 2 canal=2,2",
         "; puzle balsa_vierte cuando=balsa_t.agua_llega hace=balsa_t.abrir_cauce(3,14)",
         "; pieza balsa_cf cofre 2 1 abre_si=balsa.atracada abierto=mr.balsa.cofre da=oro:5"],
  demo=["agua:1,2"],
  probar="Agua (2) a la tinaja: la cuenca se llena, la balsa flota y lleva el cofre por el agua hasta la orilla de este lado; atracada, el cofre se abre con E.")
RIO = filas((0, 2, 6, 3, "~"))
s("puente_losas", "puente", "celdas=3,3+3,2", filas=RIO, extra=["; pieza puente_losas_b pulsador 4 4 modo=magia",
                                                                "; puzle puente_losas_sube cuando=puente_losas_b.pulsado hace=puente_losas.tender"],
  demo=["fuego:4,4"],
  probar="Dale al botón con cualquier flecha: las losas rúnicas suben del agua una a una y el río se cruza andando.")
s("puente_barro", "puente", "celdas=3,3+3,2 estilo=barro", filas=RIO)
s("puente_arde", "puente", "celdas=3,3+3,2 arde=si", filas=RIO)
# 13/12 (Pablo: «¿qué hay que revisar aquí?», «no funciona»): a los dos puentes vivos les faltaba la REGLA que los tiende cuando germina su bancal
# (`cuando=<bancal>.germino hace=<puente>.tender`), y al bancal no lo riega una flecha (pasa por encima): lo riega el agua SOLA (toque básico).
s("puente_raices", "puente", "celdas=3,3+3,2 estilo=raices tendido_si=flag.mr.puente_raices.germino", filas=RIO, pieza=(3, 3), obj=(3, 4), desde=(3, 6),
  extra=["; pieza puente_raices_b bancal 3 4 flag=mr.puente_raices.germino modelo=tocon",
         "; puzle puente_raices_crece cuando=puente_raices_b.germino hace=puente_raices.tender"],
  libro=["fuego+flecha", "agua", "tierra+flecha"], demo=["toque_agua"],
  probar="Riega el tocón seco: página 2 (agua sola, sin glifo) mirándolo. Revive y las raíces crecen sobre el río, tramo a tramo, hasta la otra orilla.")
s("puente_zarcillos", "puente", "celdas=3,3+3,2 estilo=zarcillos dir=n tendido_si=flag.mr.puente_zarcillos.germino", filas=RIO, pieza=(3, 3), obj=(3, 4),
  desde=(3, 6), extra=["; pieza puente_zarcillos_b bancal 3 4 flag=mr.puente_zarcillos.germino modelo=surco dir=n",
                       "; puzle puente_zarcillos_crece cuando=puente_zarcillos_b.germino hace=puente_zarcillos.tender"],
  libro=["fuego+flecha", "agua", "tierra+flecha"], demo=["toque_agua"],
  probar="Riega la pila del bancal: página 2 (agua sola, sin glifo) mirándola. El nudo despierta y los zarcillos tejen el puente hasta las rocas de enfrente.")
# 13/12 (Pablo: «no tiene sentido que abra un puente»): la cuerda sostiene una COMPUERTA levantada (lo que pide Cuerda3D: algo que CAE). Al quemarla la
# compuerta cae, corta el agua del cauce y el molino de más abajo se para.
s("cuerda", "cuerda", "sostiene=cuerda_k", filas=filas((4, 0, 4, 5, "c")), obj=(3, 2), desde=(3, 4),
  extra=["; pieza cuerda_m manantial 4 0 caudal=1.5 rampa=no", "; pieza cuerda_c cuenca 4 1 celdas=4,1..4,4",
         "; pieza cuerda_k compuerta 4 2 abierta=si", "; pieza cuerda_mol molino 4 3 umbral=0.3", "; pieza cuerda_d cuenca 4 5 fijo=0.02"],
  probar="Quema la cuerda (1): la compuerta que sostenía levantada cae, corta el agua del cauce y el molino de más abajo se para.")
s("trampa_dragon", "trampa_dragon", "mira=e ciclo=90,1 alcance=4", filas=filas((0, 0, 0, 6, "#")), obj=(0, 3), desde=(2, 3))
s("trampa_flechas", "trampa_flechas", "mira=e cada=1 alcance=4 elemento=ninguno", filas=filas((0, 0, 0, 6, "#")), obj=(0, 3), desde=(2, 3))
BRASAS = [list(x) for x in SUELO]
for bx, by in [(5, 3), (3, 0), (1, 3)]:
    BRASAS[by][bx] = "T"
BRASAS = ["".join(x) for x in BRASAS]
s("mural", "mural", "de=5,3+3,0+1,3 flag=mr.mural.limpio", filas=BRASAS, obj=(3, 2), desde=(3, 5),
  libro=["fuego+flecha", "agua", "tierra+flecha"], demo=["toque_agua"],
  probar="Es una losa tapada de barro. Mójala: página 2 (agua sola, sin glifo) mirándola. El barro se va y queda el plano con el orden 1-2-3 de los tres braseros.")
s("secuencia", "secuencia", "de=5,3+3,0+1,3 flag=mr.secuencia.hecha", filas=BRASAS, pieza=(3, 4), obj=(5, 3), desde=(5, 5))
UNA_BRASA = [list(x) for x in SUELO]
UNA_BRASA[1][3] = "T"
s("contador", "contador", "de=3,1", filas=["".join(x) for x in UNA_BRASA])
# 13/12 (Pablo: «la demostración no es válida»): a la vena no le hace nada ningún hechizo; la llena otra pieza. Aquí, un botón al principio.
s("vena", "vena", "largo=4 dir=e", pieza=(2, 3), obj=(1, 3), desde=(1, 5),
  extra=["; pieza vena_b pulsador 1 3 modo=magia", "; puzle vena_corre cuando=vena_b.pulsado hace=vena.llenar"], demo=["fuego"],
  probar="Dale al botón con una flecha: la savia roja corre por el surco hasta el final y se queda latiendo. En el juego la llena el tintero (sello «tintero»).")
s("tintero", "tintero", "vena=tintero_v glifo=haz abierto=mr.tintero.escrito", obj=(5, 3), desde=(5, 5), extra=["; pieza tintero_v vena 1 3 largo=4 dir=e"])
# RF09 (14/12, plan de reactividad): el árbol secundario que la tierra derriba. Va al final para no mover los demás sellos.
s("arbol_talable", "arbol", "modelo=pino talable=si", demo=["tierra", "esperar:0.8", "tierra", "esperar:0.8", "tierra", "esperar:2.5", "fuego:3,2"],
  probar="Tres flechas de tierra (3) al árbol: tiembla dos veces y a la tercera cae hacia donde iba el golpe. Queda el tocón y un tronco suelto; quémalo (1) y deja carbón.")

# 15/12 (Pablo: «implementa el resto del plan de reactividad; aunque haya elementos excluidos de la demo es mejor ir montando la estructura ya»).
# Van AL FINAL para no mover los sellos anteriores.
s("brote", "brote", "planta=bayas crece=6", demo=["agua", "esperar:7"],
  probar="Riega el brote con agua (2): la tierra se oscurece y a los 6 s sale la mata de bayas. Cógela con E. No vuelve a salir, ni al recargar.")
s("colgante_cubo_dosis", "colgante", "tipo=cubo pide=2 dosis=3 lado=n flag=mr.cubo_dosis.hecho", pieza=(4, 3), obj=(4, 3), desde=(4, 4),
  extra=_regla_reja("colgante_cubo_dosis") + ["; pieza colgante_cubo_dosis_r roca_empujable 3 5 tam=mediana"],
  demo=["agua", "esperar:1", "agua", "esperar:1", "agua", "esperar:4"],
  probar="Tres flechas de agua (2) al cubo: cada una lo llena un tercio y con la tercera baja y sube la reja. También vale mezclar agua y la roca. Una vez abierto se queda abierto.")
# Sin tótem de rayo a propósito: la maqueta para TODAS las tinajas cuando se activa uno (regla antigua de prueba_test2), y aquí se activaría solo.
s("cable", "cable", "hasta=5,3", filas=filas((2, 3, 2, 3, "~"), (6, 3, 6, 4, "~"), (1, 3, 1, 3, "e")), demo=["esperar:6"], extra=["; pieza cable_e emisor 1 3"],      # en un mapa de puzle la fuente necesita su línea, además de la letra
  probar="No hay que lanzar nada: la fuente descarga cada 4 s. La corriente entra por un poste del cable, sale por el otro y electrifica el agua del otro lado. El tramo seco de en medio no lleva corriente.")
s("bloque_conductor", "bloque", "conductor=si", pieza=(3, 4), obj=(3, 4), desde=(3, 6),
  filas=filas((2, 3, 2, 3, "~"), (4, 3, 5, 3, "~"), (1, 3, 1, 3, "e")), demo=["empujar:bloque_conductor:n", "esperar:6"], extra=["; pieza bloque_conductor_e emisor 1 3"],
  probar="Empuja el bloque al hueco seco entre las dos aguas: parado ahí une la corriente y el agua del otro lado se electrifica con cada descarga. Mientras lo mueves no conduce.")
s("molino_partes", "molino", "hechizo=si partes=si", filas=CAUCE, obj=(3, 2), desde=(5, 2), demo=["agua", "esperar:2"],
  extra=["; pieza molino_partes_c cuenca 3 1 celdas=3,1..3,3 fijo=0.02"],      # cauce casi seco: aquí la rueda solo la mueve el hechizo
  probar="Agua (2) a las palas: la rueda gira y engrana. Agua al eje (los muñones de los lados): salpica y no empuja.")


# 15/12 (Pablo, en el chat: «implementa las 5 primeras, también puedes implementar resina, que sería combustible»): ideas de la tanda reactivos_totk.
# La campana señuelo y la pantalla de la caldera necesitan enemigos: se prueban en el nivel PruebaSenuelos (tools/probar_senuelos.cmd), no aquí.
s("tocon_rebrota", "arbol", "modelo=pino talable=si rebrota=8",
  demo=["tierra", "esperar:0.8", "tierra", "esperar:0.8", "tierra", "esperar:2.5", "fuego:3,2", "esperar:9", "agua", "esperar:9"],
  probar="Tala el árbol (tres de tierra), quema el tronco caído (1) y riega el tocón (2): sale un brote y a los 8 s vuelve el árbol entero. En el juego serán 90 s.")
s("tinaja_vuelca", "tinaja", "canal=4,3+3,4 vuelca=si", filas=filas((4, 3, 5, 3, "c"), (3, 4, 3, 5, "c")), obj=(3, 3), desde=(3, 1),
  extra=["; pieza tinaja_vuelca_e cuenca 4 3 celdas=4,3..5,3", "; pieza tinaja_vuelca_s cuenca 3 4 celdas=3,4..3,5",
         "; puzle tinaja_vuelca_vierte cuando=tinaja_vuelca.agua_llega hace=tinaja_vuelca.abrir_cauce(3,22)"],
  demo=["tierra", "esperar:1", "agua", "esperar:6"],
  probar="Hay dos pilas: una al este y otra al sur. Un golpe de tierra (3) gira la tinaja hacia donde va el golpe; luego riégala (2) y llena la pila de ese lado. Hacia el norte o el oeste no hay cauce: no gira.")
s("nido_fuego", "nido", demo=["fuego", "esperar:2"],
  probar="Fuego (1) al árbol del nido: el nido arde y caen huevos asados. Quemado no da nada (ni con tierra) y tarda el triple en rehacerse. Con tierra (3) siguen cayendo crudos.")
s("resina_combustible", "tronco_resina", filas=filas((4, 3, 4, 3, "z"), (3, 2, 3, 2, "z")), demo=["fuego", "esperar:13"],
  probar="Fuego (1) al tronco de resina: arde 12 s y prende los dos setos que tiene pegados. Al apagarse, cógelo con E: da ámbar. Si le quitas antes la resina con E, ya no arde.")
s("caldera_niebla", "caldera", "niebla=si", demo=["fuego", "esperar:1", "agua", "esperar:3"],
  probar="Fuego (1) y luego agua (2) a la caldera: el vapor se queda 8 s en su casilla y alrededor. Con enemigos corta la vista: eso se prueba en probar_senuelos.cmd.")


# 15/12 (Pablo, en el chat: «ok aceptado»): segunda tanda de ideas de TOTK. El enjambre contra goblins se prueba en PruebaSenuelos.
s("seta_riego", "seta", "riego=6",
  probar="Coge la seta con E: queda un pie en el suelo. No vuelve sola: riégala (2) y a los 6 s sale otra. Sin regar, no sale nunca.")
s("tronco_flota", "arbol", "modelo=pino talable=si", filas=filas((0, 2, 6, 2, "~")), demo=["tierra", "esperar:0.8", "tierra", "esperar:0.8", "tierra", "esperar:3"],
  probar="Hay un río detrás del árbol. Tálalo (tres de tierra) tirando HACIA el río: el tronco cae al agua, flota y puedes cruzar por él. Si lo talas hacia otro lado cae en tierra, como siempre.")
s("comida_asada", "nido", filas=filas((4, 4, 4, 4, "T")), extra=["; pieza comida_asada_b brasero 4 4 encendido=si"], demo=["tierra", "esperar:5"],
  probar="Hay un brasero encendido delante del árbol del nido. Tierra (3) al árbol desde lejos: los huevos caen hacia ti, junto al brasero, y si no te acercas en unos 3 s se asan solos.")
s("tinaja_apaga", "tinaja", "vuelca=si", filas=filas((3, 4, 3, 4, "T")), extra=["; pieza tinaja_apaga_b brasero 3 4 encendido=si"], obj=(3, 3), desde=(3, 1),
  demo=["tierra", "esperar:1", "agua", "esperar:7"],
  probar="Hay un brasero encendido al sur de la tinaja. Golpe de tierra (3) hacia el sur para girarla y luego riégala (2): al verter apaga el brasero y deja el suelo mojado.")

# 21/12 (química del entorno, docs/QUIMICA_ENTORNO_2026-12-21.md): lo que se cruza entre dos piezas. Todos empiezan por «q_»: `tools\\probar_muestrario_reactivos.cmd quimica`
# enseña solo estos. Al final, para no mover los demás sellos.
s("q_gas_mecha", "nube_veneno", "vida=600 radio=2.1", filas=filas((0, 3, 1, 3, "z"), (5, 3, 5, 3, "z")), pieza=(3, 3), obj=(0, 3), desde=(0, 5), demo=["fuego", "esperar:8"],
  probar="CUEVA Y BOSQUE. Fuego (1) al arbusto de la punta: pasa al de al lado, prende el gas y el gas lleva la llama al arbusto del otro lado.")
s("q_explosion", "barril", filas=filas((4, 3, 4, 3, "l"), (3, 2, 3, 2, "z"), (2, 3, 2, 3, "g"), (2, 4, 2, 4, "g")), demo=["fuego", "esperar:4"],
  probar="CUEVA Y BOSQUE. Fuego (1) al barril: además de romper, la explosión prende el tronco, el arbusto y la hierba pegados.")
s("q_cadena_cortada", "barril", filas=filas((5, 3, 5, 3, "l")), pieza=(3, 3), obj=(4, 3), desde=(4, 5), extra=["; pieza q_cadena_cortada_b barril 4 3"],
  demo=["agua:4,3", "esperar:1", "ir:3,5", "fuego:3,3", "esperar:3"],
  probar="Riega (2) el barril de la derecha y enciende (1) el de la izquierda: el mojado no explota, solo se seca. Sin regarlo, F5 y repite: saltan los dos.")
s("q_choque_muro", "muro", "golpes=2", demo=["fuego", "esperar:1.2", "agua", "esperar:2"],
  probar="RUINAS Y CUEVA. Fuego (1) al muro: se pone al rojo 8 s. Agua (2) mientras está al rojo: se parte con vapor. Antes solo lo abría la tierra.")
s("q_choque_tinaja", "muro", "golpes=2", extra=["; pieza q_choque_tinaja_t tinaja_fragil 4 3"], demo=["fuego", "esperar:1.2", "fuego:4,3", "esperar:2"],
  probar="RUINAS Y CUEVA, sin hechizo de agua. Fuego (1) al muro y otro fuego a la tinaja de al lado: el agua que derrama lo parte.")
s("q_cortafuegos", "seto", filas=filas((1, 3, 5, 3, "z")), demo=["agua:3,3", "esperar:0.6", "ir:1,5", "fuego:1,3", "esperar:8"],
  probar="BOSQUE. Riega (2) el arbusto del centro y prende (1) el de la izquierda: el fuego corre hasta el regado y se para; los de la derecha se salvan. Dura 12 s.")
s("q_tronco_astillado", "tronco", filas=filas((1, 3, 1, 3, "l"), (5, 3, 5, 3, "l")), obj=(1, 3), desde=(1, 5), sin_pieza=True,
  demo=["tierra:1,3", "esperar:1", "fuego:1,3", "ir:5,5", "fuego:5,3", "esperar:5"],
  probar="BOSQUE. Tierra (3) al tronco de la izquierda: se astilla. Quema (1) los dos: el astillado arde en la mitad de tiempo y abre antes el paso.")
# 22/12: la puerta común del fuego (`QUIMICA.GRUPO`): lo que arde alcanza a lo que tiene al lado.
s("q_incendio", "seto", extra=["; pieza q_incendio_s seta 2 3", "; pieza q_incendio_r ramas 3 2", "; pieza q_incendio_c caja 2 2"], demo=["fuego", "esperar:6"],
  probar="BOSQUE. Fuego (1) solo al arbusto: el incendio asa la seta, hace carbón de las ramas y quema la caja de al lado.")
# 22/12, segunda tanda: el agua (`mundo/quimica_agua_3d.gd`).
s("q_resina_rio", "jarron", "contenido=resina", filas=filas((1, 0, 2, 6, "~"), (0, 2, 0, 2, "z"), (0, 3, 0, 3, "T")), pieza=(5, 2), obj=(1, 3), desde=(5, 3),
  extra=["; pieza q_resina_rio_b brasero 0 3"], demo=["coger:q_resina_rio", "esperar:1.6", "lanzar:1,3", "esperar:2", "ir:3,3", "agua:1,3", "esperar:2.5", "ir:3,5", "agua:1,3", "esperar:4"],
  probar="Coge (E) el jarrón de resina y tíralo (E) al río: flota ardiendo. Empújalo con agua (2) hacia la otra orilla: enciende el brasero; empújalo de lado y prende el arbusto. Con tierra (3) se hunde.")
s("q_inundacion", "brasero", "encendido=si", filas=filas((5, 5, 5, 5, "z"), (3, 0, 3, 1, "c")), obj=(1, 4), desde=(3, 6),
  extra=["; pieza q_inundacion_m manantial 3 0 caudal=6 volumen=70 rampa=no inicia=no", "; pieza q_inundacion_c cuenca 3 1 celdas=3,1..3,1"],
  demo=["accion:q_inundacion_m.abrir_cauce", "esperar:14"],
  probar="No hay que lanzar nada: el manantial rebosa e inunda la sala. Cuando el agua llega al brasero lo apaga, con vapor, y empapa el arbusto: ya no prende.")
s("q_apagar", "ramas", extra=["; pieza q_apagar_b ramas 1 3", "; pieza q_apagar_c caja 5 3"],
  demo=["fuego:3,3", "agua:3,3", "ir:1,5", "fuego:1,3", "tierra:1,3", "ir:5,5", "fuego:5,3", "esperar:0.6", "agua:5,3", "esperar:3"],
  probar="Prende (1) las ramas y apágalas: con agua (2) sale vapor; con tierra (3) se ahogan sin él. Prende la caja y riégala: queda chamuscada pero entera.")
s("q_gas_lavado", "nube_veneno", "vida=600 radio=1.6", demo=["agua", "esperar:2.5"],
  probar="CUEVA. Agua (2) a la nube de veneno: se la lleva y puedes pasar. Antes solo la quitaban el viento y el fuego.")
s("q_bejin", "bejin", extra=["; pieza q_bejin_b bejin 5 3"], demo=["fuego", "esperar:3", "ir:5,5", "tierra:5,3", "esperar:4"],
  probar="BOSQUE. Fuego (1) o tierra (3) al bejín: revienta en una nube de esporas y los enemigos que haya dentro te pierden de vista. Pierdes el bejín.")
s("q_vapor", "brasero", "encendido=si", demo=["agua", "esperar:5"],
  probar="Agua (2) al brasero encendido: sube una nube de vapor de una casilla a cada lado que dura 4 s y tapa la vista de los enemigos.")
s("q_llama_seca", "brasero", "encendido=si", filas=filas((2, 3, 2, 3, "z"), (6, 3, 6, 3, "z")), pieza=(1, 3), obj=(2, 3), desde=(2, 5),
  demo=["agua:2,3", "ir:6,5", "agua:6,3", "ir:4,5", "esperar:6"],
  probar="Riega (2) los dos arbustos. El que está pegado al brasero se seca en unos 4 s; el otro tarda 12.")

# 31/12 (MS-1070): piezas de Gondemunde, físicas y de habla que faltaban por medir. Al final, para no mover los demás sellos. Sin «Qué probar»: nadie las ha revisado jugando aquí.
s("brasas", "brasas", "celdas=3,3..4,3")
for t in ["pez", "cuenco"]:
    s("lengua_" + t, "lengua", "tipo=%s reja=lengua_%s_rj flag=mr.lengua_%s.puerta" % (t, t, t), extra=["; pieza lengua_%s_rj puerta 1 2 modelo=reja" % t])
s("pasarela_raices", "pasarela_raices", "celdas=3,3+3,2 raices=2,1..4,1 flag=mr.pasarela_raices.raices", pieza=(3, 4), obj=(3, 1), desde=(3, 5))
s("puente_tablas", "puente_tablas", "celdas=3,3+3,2 margen=0.2", filas=filas((3, 2, 3, 3, "c")), pieza=(3, 3), obj=(3, 3), desde=(3, 5),
  extra=["; pieza puente_tablas_c cuenca 3 2 celdas=3,2..3,3 nivel=0.1"])
s("mazo_colgado", "mazo_colgado")
s("torno", "torno", "molino=torno_mol pide=2 ayuda=1 lado=n", filas=CAUCE, pieza=(5, 3), obj=(5, 3), desde=(5, 5),
  extra=["; pieza torno_mol molino 3 2 umbral=0.3", "; pieza torno_m manantial 3 0 caudal=1.5 rampa=no", "; pieza torno_c cuenca 3 1 celdas=3,1..3,3",
         "; pieza torno_d cuenca 3 4 fijo=0.02"])
s("ascensor", "ascensor", "plato=3,4 pide=1 niveles=2 vel=0.6", pieza=(3, 2), obj=(3, 4), desde=(3, 6))
s("viga_baja", "viga_baja", "eje=z")
s("vado", "vado")
s("pnj", "pnj", "quien=guardia nombre=Guardia mira=s dice=Alto.")
s("nota", "nota", "titulo=Apunte flag=mr.nota.leida texto=Una_nota_de_prueba.")


def _mover(linea, ox, oy):
    if linea.startswith("; puzle "):
        return linea          # las reglas no llevan casillas (si algún día llevan `casilla(x,y)`, hay que moverlas aquí)
    g = re.match(r"; giro (\d+) (\d+) (\S+)$", linea)
    if g:
        return "; giro %d %d %s" % (int(g.group(1)) + ox, int(g.group(2)) + oy, g.group(3))
    m = re.match(r"(; pieza \S+ \S+) (\d+) (\d+)(.*)", linea)
    cab, x, y, resto = m.group(1), int(m.group(2)) + ox, int(m.group(3)) + oy, m.group(4)

    def par(mm):
        return "%d,%d" % (int(mm.group(1)) + ox, int(mm.group(2)) + oy)
    trozos = []
    for t in resto.split():
        k, _, v = t.partition("=")
        if k in CLAVES_CASILLAS:
            v = re.sub(r"(\d+),(\d+)", par, v)
            t = k + "=" + v
        trozos.append(t)
    return ("%s %d %d %s" % (cab, x, y, " ".join(trozos))).rstrip()


def generar():
    n_filas = (len(SELLOS) + COLUMNAS - 1) // COLUMNAS
    ancho, alto = COLUMNAS * PASO + 1, n_filas * PASO + 1 + 3      # 3 filas abajo: pasillo de entrada
    plano = [["#"] * ancho for _ in range(alto)]
    lineas, indice = [], []
    for i, se in enumerate(SELLOS):
        ox, oy = 1 + (i % COLUMNAS) * PASO, 1 + (i // COLUMNAS) * PASO
        for y in range(LADO):
            for x in range(LADO):
                plano[oy + y][ox + x] = se["filas"][y][x]
        for l in se["lineas"]:
            lineas.append(_mover(l, ox, oy))
        indice.append({"nombre": se["nombre"], "tipo": se["tipo"], "params": se["params"], "sin_pieza": se["sin_pieza"],
                       "obj": [se["obj"][0] + ox, se["obj"][1] + oy], "desde": [se["desde"][0] + ox, se["desde"][1] + oy],
                       "origen": [ox, oy], "probar": se["probar"], "demo": se["demo"], "libro": se["libro"]})
    for x in range(1, ancho - 1):
        plano[alto - 3][x] = "."
        plano[alto - 2][x] = "."
    plano[alto - 2][2] = "S"
    texto = "\n".join("".join(f) for f in plano) + "\n"
    texto += "; MUESTRARIO DE REACTIVOS. Nivel de PRUEBA generado por herramientas/matriz_reactivos/generar_muestrario.py: NO editar a mano.\n"
    texto += "; Un sello de 7 x 7 por pieza reactiva; lo mide herramientas/escenario_matriz_reactivos.gd. Lo abre escenas/PruebaMuestrarioReactivos.tscn.\n"
    texto += "; pieza inicio entrada 2 %d\n" % (alto - 2)
    texto += "\n".join(lineas) + "\n"
    with open(MAPA, "w", encoding="utf-8", newline="\n") as f:
        f.write(texto)
    with open(INDICE, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"sellos": indice, "excluidos": EXCLUIDOS}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("%d sellos, mapa de %d x %d casillas -> %s" % (len(SELLOS), ancho, alto, MAPA))


if __name__ == "__main__":
    generar()
