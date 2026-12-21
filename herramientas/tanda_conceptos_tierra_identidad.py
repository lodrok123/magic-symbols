# -*- coding: utf-8 -*-
"""Tanda de conceptos «tierra_identidad» (19/12/2026): puzles que dan identidad a la tierra.

Pablo (chat, 19/12): «con tierra añadiría los conceptos de pesos y movimientos por el escenario (poder pasar precipicios)
bloqueando la posibilidad de pasar por masas de agua para reservar esa interacción a hielo». Aceptó la propuesta de Claude
(«Sí, al lab»): la tierra pesa, empuja y aguanta; tiende camino sobre el vacío y en el agua se hunde.
Usa las láminas de la tanda de Terra Fina (`tanda_conceptos_terrafina.py`). Genera docs/conceptos/tierra_identidad:
conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_tierra_identidad.py
Abrir: tools\\revisar_conceptos_tierra.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (láminas, leyenda y colores)

RAIZ = base.RAIZ
DEST = os.path.join(RAIZ, "docs", "conceptos", "tierra_identidad")
NIVEL = "Tierra: peso y camino sobre el vacío (zonas después de ganar la tierra)"

SUELO = (214, 204, 184)
base.CASILLAS.update({
    "_": ((40, 34, 30), "", "sima (caer quita un poco de vida)"),
    "~": ((96, 150, 176), "", "agua (la tierra se hunde)"),
    "R": ((214, 204, 184), "R", "roca suelta (se empuja)"),
    "K": ((150, 120, 84), "K", "columna agrietada, 3 de alto"),
    "b": ((204, 170, 110), "", "plato de balanza vacío"),
    "d": ((204, 170, 110), "2", "plato con peso 2 (piedra fija)"),
    "Q": ((168, 140, 104), "Q", "plataforma que sube a +1"),
    "a": ((204, 170, 110), "v", "plato del contrapeso (baja con peso)"),
    "+": ((170, 158, 136), "", "cornisa a +1 (no se sube sin ayuda)"),
    "g": (SUELO, "g", "goblin"),
    "l": (SUELO, "l", "limo de tierra"),
    "c": ((186, 156, 116), "", "canal seco, más alto que el agua"),
    "M": (SUELO, "M", "rueda parada"),
    "C": (SUELO, "cofre", "cofre"),
})

TIERRA, GRIS_H, ROJO = (150, 96, 44), (110, 110, 124), (196, 70, 52)

PUZLES = []


def puzle(pid, titulo, filas, textos, flechas, notas, receta, objetivo, antes, solucion, falta, an):
    PUZLES.append(dict(id=pid, titulo=titulo, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta,
                       objetivo=objetivo, antes=antes, solucion=solucion, falta=falta, an=an))


puzle("regla_agua", "0 · La regla: sobre la sima sí, sobre el agua no",
      ["#############",
       "#..E..#..C..#",
       "#.....#.....#",
       "#_____#~~~~~#",
       "#_____#~~~~~#",
       "#.....#.....#",
       "#..J..#..J..#",
       "#############"],
      [("La regla", ["La tierra pesa: tiende camino sobre el", "vacío y en el agua SE HUNDE. Cruzar el", "agua queda para el hielo."]),
       ("A la izquierda", ["Tierra + suelo + flecha sobre la sima:", "las losas salen una a una y se pasa", "(ya existe)."]),
       ("A la derecha", ["El mismo hechizo sobre el agua: las losas", "caen, burbujas y turbio, y el libro dice", "«la tierra se hunde; el agua pide hielo»."]),
       ("Por qué", ["El río se ve y no se cruza: el cofre de", "la otra orilla es una promesa para", "cuando llegue el hielo."])],
      [((3, 6), (3, 2), TIERRA), ((9, 6), (9, 3), GRIS_H)],
      [(TIERRA, "tierra + suelo + flecha: tramo de losas"), (GRIS_H, "el mismo hechizo: se hunde")],
      "No es un puzle: es la sala de muestra de la regla, para que Pablo acepte cómo se ve el «no» en el agua.",
      "Que la jugadora entienda a la primera que la tierra no cruza el agua, sin un rechazo mudo.",
      "Dos salas gemelas: una sima y un río del mismo ancho, cada una con algo al otro lado.",
      "Sobre la sima, el tramo de tierra; sobre el agua, nada: las losas se hunden y se explica por qué.",
      "Qué falta: el hundimiento visible (hoy el tramo se corta sin más con «la tierra no cuaja sobre el agua») y quitar la excepción de las pozas de la Coca, o decidir que se queda.",
      {"existe": "El tramo de tierra (tierra + suelo + flecha) solo sobre sima o cauce; sobre el agua se corta con el aviso «la tierra no cuaja sobre el agua» (glifo_suelo.gd, plan_tramo).",
       "falta": "El VFX de hundirse (losa que cae al agua, burbujas, mancha turbia que se va) y el texto del libro. Lo mismo para la piedra que levita, el muro de tierra y las rocas empujadas.",
       "riesgo": "La EXCEPCIÓN de la Coca (28/11): sus pozas sí se tapan con tierra + suelo (`pozas_tapables`). Choca con la regla nueva: o se queda como caso propio de ese jefe o se cambia a hielo. Hoy la Coca no está en la ruta.",
       "mejora": "Que el agua honda se vea honda (orilla que cae) y la sima se vea vacía: lo que distingue un sitio del otro tiene que leerse antes de lanzar.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("piedra_encaja", "1 · La piedra que se encaja (tierra sola)",
      ["#########",
       "#...C...#",
       "#.......#",
       "#_______#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Qué pide", ["La TIERRA SOLA, el primer hechizo de la", "página: la piedra levita delante y, al", "acabar, cae."]),
       ("Solución", ["Lanzarla al borde de una grieta de 1: al", "caer se encaja en el hueco y queda de", "paso. Fuera de la grieta cae y se rompe."]),
       ("Lo que enseña", ["Que la tierra pesa y se queda donde cae.", "Sobre el agua, la misma piedra se hunde."]),
       ("Premio", ["Paso a un cofre pequeño: es la sala que", "presenta la tierra tras ganarla."])],
      [((4, 5), (4, 3), TIERRA)], [(TIERRA, "tierra sola al borde: cae y se encaja")],
      "Plantilla nueva pequeña: grieta de 1 casilla `_` a lo ancho y cofre detrás.",
      "Primer uso de la tierra para moverse por el escenario, con el hechizo más básico.",
      "Una grieta de una casilla corta la sala de lado a lado; el cofre está al otro lado.",
      "Tierra sola mirando a la grieta: la piedra levita encima, cae, se encaja y se cruza por ella.",
      "Qué falta: que la piedra que cae sobre una casilla de sima se quede como suelo (hoy cae y daña) y cuánto dura encajada.",
      {"existe": "Tierra sola = piedra que levita, escuda y al acabar cae y daña (7/12). Sima `_` en plantillas. Plataformas de tierra pisables (`Terreno3D.plataformas_tierra`).",
       "falta": "Que al caer sobre una casilla de vacío se registre como plataforma de tierra. Decidir si se queda para siempre o se deshace con el tiempo como el resto de la tierra.",
       "riesgo": "Si dura poco, la jugadora queda al otro lado sin vuelta: que la vuelta no la pida, o que dure lo que el tramo.",
       "mejora": "Polvo y un golpe seco al encajar, distinto del de romperse en el suelo: se oye que ha servido.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("muro_relleno", "2 · El muro que cae a la sima (tierra + muro + flecha)",
      ["#########",
       "#...C...#",
       "#.......#",
       "#_______#",
       "#_______#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Qué pide", ["El MURO de tierra con flecha: nace", "delante y avanza (8/12). Al pasar sobre", "la sima, pesa: cae dentro."]),
       ("Solución", ["Dos muros seguidos: el primero rellena", "la fila de 3 más cercana y el segundo", "pasa por encima y rellena la siguiente."]),
       ("Lo que enseña", ["El muro no es solo pared: es masa que", "se puede tirar a un hueco. Con más rayas,", "más ancho de relleno."]),
       ("Sobre el agua", ["El muro que vuela sobre el agua cae", "y se hunde: no rellena."])],
      [((4, 6), (4, 4), TIERRA), ((5, 6), (5, 3), TIERRA)], [(TIERRA, "tierra + muro + flecha, dos veces")],
      "Plantilla nueva: sima de 2 filas a lo ancho de la sala y cofre detrás.",
      "Darle al muro de tierra un uso de peso, no solo de cerrar paso.",
      "Una sima de dos filas de hondo corta la sala; al otro lado, un cofre.",
      "Tierra + muro + flecha dos veces hacia la sima: cada muro cae y rellena una fila de tres casillas.",
      "Qué falta: que el muro que viaja, al pasar por encima del vacío, caiga y se convierta en suelo de tierra.",
      {"existe": "Muro con flecha que nace delante y avanza (8/12); muro de tierra de tantas casillas como rayas (17/12); plataformas de tierra pisables.",
       "falta": "La caída del muro viajero al vacío y su paso a suelo (las casillas que ocupa pasan a `plataformas_tierra`).",
       "riesgo": "Que se rellene sin querer al lanzar el muro en combate cerca de una sima. Puede ser bueno (se aprende jugando) o molesto.",
       "mejora": "El muro tiembla un instante sobre el hueco antes de caer: se ve que «pesa».",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("rellenar_sima", "3 · Rocas a la sima (tierra + haz: púas que empujan)",
      ["###########",
       "#....P....#",
       "#_________#",
       "#_________#",
       "#....R....#",
       "#....R....#",
       "#....J....#",
       "#.........#",
       "#####.#####"],
      [("Qué pide", ["El HAZ de tierra: púas que empujan TODA", "la fila (18/12). Dos rocas sueltas en", "línea con una sima de dos filas."]),
       ("Solución", ["El haz empuja las dos a la vez: la", "primera cae y rellena; la segunda sigue", "por encima y rellena la otra fila."]),
       ("Con flecha", ["La flecha empuja solo lo primero que", "toca: hacen falta dos y hay que bajar", "a colocarse. El haz es el atajo."]),
       ("Premio", ["Paso a la reja. Con agua en vez de sima,", "las rocas se hundirían sin más."])],
      [((5, 6), (5, 2), TIERRA)], [(TIERRA, "tierra + haz: empuja la fila")],
      "Plantilla nueva con dos rocas empujables (`roca`, como en PruebaSalaEmpuje) y una sima de dos filas.",
      "Que el empuje de la tierra mueva el escenario, no solo enemigos.",
      "Una reja al fondo, una sima de dos filas delante y dos rocas sueltas en línea con la entrada.",
      "Haz de tierra desde detrás de las rocas: caen a la sima una tras otra y rellenan el paso.",
      "Qué falta: que la roca empujada que cae a una casilla de vacío la rellene (se queda como suelo) y que el haz empuje rocas, no solo enemigos.",
      {"existe": "Púas del haz que atraviesan y empujan toda la fila (18/12); rocas que se empujan (PruebaSalaEmpuje, «una roca en un callejón sin salida vuelve a su casilla»).",
       "falta": "Roca que cae a la sima y la rellena. Que las púas empujen rocas. Que la roca que vuelve a su casilla no lo haga una vez dentro de la sima.",
       "riesgo": "Que la jugadora tire las rocas mal y se quede sin solución: que reaparezcan en su sitio si caen a un hueco que no es el del paso.",
       "mejora": "Las rocas, con musgo por un lado y raspadas por el otro: se lee hacia dónde se han movido antes.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("derribar_columna", "4 · La columna que cae de puente (tierra + flecha)",
      ["#########",
       "#...E...#",
       "#.......#",
       "#_______#",
       "#_______#",
       "#_______#",
       "#...K...#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Qué pide", ["La FLECHA de tierra golpea y empuja", "(regla de formas, 18/12). Una columna de", "ruina agrietada al borde de la sima."]),
       ("Solución", ["Flecha de tierra a la columna: se vuelca", "hacia la sima y queda tendida, un", "puente de 3. Se queda así para siempre."]),
       ("Otra forma", ["El raído (pulso) de tierra hace temblar", "el suelo y tira todas las agrietadas de", "alrededor, también las que no conviene."]),
       ("Premio", ["Cofre épico al otro lado. Si la columna", "cae al agua, se hunde."])],
      [((4, 8), (4, 6), TIERRA)], [(TIERRA, "tierra + flecha a la columna")],
      "Plantilla nueva con una columna agrietada que cae hacia donde la golpean y deja casillas pisables (bandera de persistencia).",
      "Transformar el escenario con el peso: lo que se derriba se queda derribado.",
      "Una sima de tres filas; en el borde, una columna de ruina agrietada; detrás, un cofre épico.",
      "Flecha de tierra a la columna: cae a lo largo de la sima y se cruza por encima.",
      "Qué falta: la pieza de la columna que cae (hay una parecida: «Árbol que la tierra derriba», RF09) y que deje un puente pisable.",
      {"existe": "Tarjeta «Árbol que la tierra derriba: tocón y tronco (RF09)»; columnas que caen sobre el jefe elemental (puzle B); persistencia por banderas; el tronco puente del Bosque 01 (`TroncoPuente3D`).",
       "falta": "La columna agrietada: hacia dónde cae según el golpe y que su largo quede como puente (reaprovechar `TroncoPuente3D`).",
       "riesgo": "Que caiga de lado y no sirva: solo debe poder caer hacia la sima, o volver a levantarse si no.",
       "mejora": "Grietas que miran a la sima y polvo que cae de ellas: dice hacia dónde va a caer.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("balanza", "5 · La balanza nivelada (peso que se cuenta)",
      ["###########",
       "#....P....#",
       "#.........#",
       "#..d...b..#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Qué pide", ["La tierra es lo único que pesa al", "instante. Una balanza de dos platos: uno", "lleva una piedra fija de peso 2."]),
       ("Solución", ["Dos cargas de tierra en el plato vacío", "(piedra sola, losa de suelo o una roca).", "Nivelada, la reja se abre."]),
       ("Lo que cambia", ["Con una no llega y con tres se pasa: la", "balanza se va al otro lado y la reja", "se cierra. Hay que contar."]),
       ("Premio", ["Paso. La tierra se deshace con el tiempo:", "la reja aguanta abierta mientras dura."])],
      [((5, 5), (7, 3), TIERRA)], [(TIERRA, "dos cargas de tierra en el plato vacío")],
      "Plantilla nueva: balanza con dos platos unidos por cuerda (regla: la cuerda solo en puzles de peso) y reja con `abre_si` nivelada.",
      "Un puzle de peso que pide pensar cuánto, no solo poner algo encima.",
      "Una reja al fondo; delante, una balanza de dos platos: uno abajo con una piedra, el otro arriba y vacío.",
      "Poner dos cargas de tierra en el plato vacío: la balanza se nivela y abre la reja.",
      "Qué falta: la balanza (dos placas de peso enlazadas) y que cada forma de tierra cuente 1.",
      {"existe": "Placa de peso que pesa con cualquier tierra; placa de peso 2 (ruinas); pesos colgantes con cuerda y física (PtRevisionPeso); `abre_si`.",
       "falta": "La balanza como pieza: dos platos que se mueven a la vez según la diferencia de peso. Decidir cuánto pesa cada forma de tierra.",
       "riesgo": "Si la tierra se deshace, el peso baja y la reja se cierra con la jugadora debajo: aviso (la reja tiembla) antes de cerrar.",
       "mejora": "Marcas en el poste de la balanza: se ve cuánto falta para nivelar.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("ascensor_contrapeso", "6 · El ascensor de contrapeso (peso y altura)",
      ["########",
       "#++E+++#",
       "#++++++#",
       "#Qa....#",
       "#......#",
       "#..J...#",
       "###.####"],
      [("Qué pide", ["Subir a +1 sin rampa: «con rampa o con", "hechizo» (11/12). Una plataforma de", "madera atada a un plato por una cuerda."]),
       ("Solución", ["Subirse a la plataforma y echar tierra", "sola al plato de al lado: el plato baja", "y la plataforma sube a la cornisa."]),
       ("Lo que enseña", ["El peso mueve a la jugadora por el", "escenario. Cuando la tierra se deshace,", "la plataforma baja sola."]),
       ("Premio", ["Cofre épico en la cornisa. Se puede", "variar: dos platos, dos alturas."])],
      [((3, 5), (1, 3), ROJO), ((1, 3), (2, 3), TIERRA)],
      [(ROJO, "1 · subirse a la plataforma"), (TIERRA, "2 · tierra sola al plato")],
      "Plantilla nueva: plataforma que sube a +1 con un contrapeso; cornisa +1 con cofre.",
      "Unir peso y altura: la tierra como la forma de subir.",
      "Una cornisa a +1 que no se sube; abajo, una plataforma de madera y, a su lado, un plato colgado de la misma cuerda.",
      "De pie en la plataforma, tierra sola hacia el plato: baja con el peso y la plataforma sube.",
      "Qué falta: la plataforma que sube con la jugadora encima (alturas −1/0/+1/+2 ya existen) y su cuerda.",
      {"existe": "Alturas −1/0/+1/+2 (concepto del 8/12); torno con contrapeso (molino y cesta); pesos colgantes con cuerda; placa que pesa con tierra.",
       "falta": "Una plataforma móvil que lleve a la jugadora a +1 sin que la cámara ni las colisiones fallen; la cuerda que se ve tensa.",
       "riesgo": "Bajar con la jugadora a mitad de camino: que baje despacio y nunca la deje entre dos alturas.",
       "mejora": "Que el plato cruja y la cuerda se tense un instante antes de subir: se ve la causa.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("losa_viaja", "7 · La losa que te lleva (tierra + suelo + flecha, montada)",
      ["###########",
       "#....C....#",
       "#.........#",
       "#_________#",
       "#_________#",
       "#_________#",
       "#_________#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Qué pide", ["Moverse POR ENCIMA del vacío: una losa", "que sale bajo los pies y avanza recta", "con la jugadora encima."]),
       ("Solución", ["Lanzarla al borde de una sima ancha: se", "sube y cruza. Al llegar a tierra firme,", "se deshace. Sobre agua, se hunde."]),
       ("Por qué", ["Es la idea más vistosa de «moverse por", "el escenario», pero el tramo de losas", "ya cruza simas."]),
       ("Coste", ["Alto: plataforma móvil con la jugadora", "encima. Probar antes en el lab de físicas."])],
      [((5, 8), (5, 2), TIERRA)], [(TIERRA, "losa montada que cruza la sima")],
      "Glifo o variante nueva del tramo; necesita una plataforma móvil que lleve a la jugadora.",
      "Probar si moverse montada sobre la tierra aporta algo que el tramo no da.",
      "Una sima de cuatro filas; al otro lado, un cofre.",
      "La losa nace bajo los pies y cruza con la jugadora encima.",
      "Qué falta: todo. Primero un caso en el lab de físicas (laboratorios/fisicas/casos.json).",
      {"existe": "El tramo de losas (2 casillas por hechizo, se encadena); el muro que viaja con flecha.",
       "falta": "Plataforma móvil que lleve a la jugadora (cámara, colisiones, caídas), y en qué glifo vive.",
       "riesgo": "Hace lo mismo que el tramo de losas, pero cuesta mucho más. Puede quedar como capricho.",
       "mejora": "Si se hace, que solo exista donde el tramo no sirve: una sima con viento o con la orilla en movimiento.",
       "coste": "alto", "recomendacion": "aparcar: el tramo ya cubre cruzar simas"})

puzle("empujar_sima", "8 · Combate: a la sima con las púas",
      ["#########",
       "#.......#",
       "#_______#",
       "#...g...#",
       "#...l...#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Qué pide", ["El papel de la tierra en combate: el", "peso. Las púas del haz empujan toda la", "fila de enemigos."]),
       ("Solución", ["Ponerse en línea con ellos y la sima", "detrás: haz de tierra y caen. Más fácil", "que pelear uno a uno."]),
       ("Defensa", ["La piedra que levita escuda de las", "flechas: contra arqueros, la tierra", "aguanta mientras te acercas."]),
       ("Con agua", ["Si detrás hay agua, caen al agua y salen.", "Echar al vacío es de la tierra."])],
      [((4, 6), (4, 2), TIERRA)], [(TIERRA, "tierra + haz: empuja la fila")],
      "Sala de combate con una sima detrás de los enemigos (cornisa de goblins).",
      "Dar a la tierra un papel propio en combate (tarjeta «Dar a agua y tierra un papel propio en combate»).",
      "Una cornisa estrecha con una sima al fondo; los enemigos salen al encuentro desde allí.",
      "Esperar a que se pongan en fila con la sima detrás y lanzar el haz de tierra: caen.",
      "Qué falta: que los enemigos que caen a la sima mueran o desaparezcan (hoy la sima es solo de la jugadora) y salas que lo inviten.",
      {"existe": "Púas que atraviesan y empujan toda la fila (18/12); piedra que levita que escuda de proyectiles; sima `_`.",
       "falta": "La caída de enemigos a la sima. Elegir qué enemigos no caen (jefes, gólem pesado).",
       "riesgo": "Que se vuelva la solución de todos los combates junto a simas: pocas salas con sima, y enemigos que se apartan del borde.",
       "mejora": "Los enemigos que caen gritan y se oye el golpe lejos: premia sin texto.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("desplazar_agua", "9 · La tierra no cruza el agua: la sube",
      ["#########",
       "#ppcccM.#",
       "#p~~~p..#",
       "#p~~~p..#",
       "#ppppp..#",
       "#...J...#",
       "####.####"],
      [("Qué pide", ["Con la tierra y el agua ya ganadas: un", "estanque cerrado y, más alto, un canal", "seco que lleva a una rueda."]),
       ("Solución", ["Echar tierra al estanque: se hunde y", "SUBE el nivel. Con dos, el agua rebosa", "por el canal y la rueda gira."]),
       ("Lo que enseña", ["La tierra y el agua se relacionan por", "el peso, no por el paso: nunca hace", "puente, pero empuja el agua."]),
       ("Cuándo", ["Después de Gondemunde, donde se ganan", "el agua y la tierra. No va en la demo."])],
      [((4, 5), (3, 3), TIERRA)], [(TIERRA, "tierra sola al estanque, dos veces")],
      "Plantilla nueva: estanque cerrado, canal más alto y rueda (como el molino de Gondemunde).",
      "Un uso de la tierra con el agua que respeta la regla: pesa sin cruzar.",
      "Un estanque cerrado entre piedras; un canal seco más alto sale de él hacia una rueda parada.",
      "Tierra sola al estanque dos veces: el nivel sube, rebosa por el canal y mueve la rueda.",
      "Qué falta: que la tierra hundida sume volumen al agua de la simulación (AguaSim3D) y que se vea cómo sube.",
      {"existe": "Agua simulada con volumen (AguaSim3D), compuertas y canales que llevan agua, ruedas y molinos (Gondemunde, torno de dos marchas).",
       "falta": "Que la tierra que se hunde añada volumen y quede en el fondo; medir cuánto sube con cada hechizo.",
       "riesgo": "La simulación de agua tiene sus trampas (vaciado, pozas que se secan): comprobar que el nivel subido se queda.",
       "mejora": "Rocas del fondo que asoman al bajar el agua: se ve que la tierra sigue ahí.",
       "coste": "medio", "recomendacion": "aceptar como idea; montarla cuando haya agua"})


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    for p in PUZLES:
        base.lamina(p["titulo"], p["filas"], p["textos"], p["flechas"], p["notas"]).save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": NIVEL, "sala": 0, "receta": p["receta"],
                          "objetivo": p["objetivo"], "antes": p["antes"], "solucion": p["solucion"],
                          "reutilizacion_y_trabajo_pendiente": p["falta"]})
        analisis[p["id"]] = p["an"]
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-19", "autor": "Claude", "titulo": "Identidad de la tierra: peso y camino sobre el vacío, nunca sobre el agua", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Diez láminas: la regla del agua (0), cuatro formas de cruzar simas (1-4), peso (5-6), moverse montada (7), combate (8) y la tierra "
                           "con el agua (9). Plano de arriba en casillas, el norte arriba; esquema, no el aspecto final. «Aceptado» = se monta así; "
                           "«A cambiar» con el comentario; lo rechazado no se monta.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
