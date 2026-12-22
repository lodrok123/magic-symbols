# -*- coding: utf-8 -*-
"""Tanda de conceptos «criba_2112»: rediseños que salen de la criba de puzles del 21/12/2026.

Pablo (chat, 21/12): buscar los puzles flojos; un puzle vale si tiene varias soluciones, si pide diseñar el hechizo y si admite
soluciones creativas; fuera lo que no sea lógico a simple vista o no se comporte como algo del mundo, y sin repetir glifo.
Veredicto de los demás puzles: docs/REVISION_PUZLES_2026-12-21.md. Usa el dibujo de tanda_conceptos_terrafina.py.
22/12 (Pablo: «prepara revisiones mejoradas de los puzzles que estuvieran más flojos… consecuentes con los glifos disponibles»): seis salas con piezas
que ya existen, medidas en el motor (plantillas/<id>.txt, fuera del catálogo oficial) y fotografiadas (juego/, nivel 2), y cinco conceptos con objeto nuevo.
Cada una dice qué glifos hay en ese punto de la ruta y cuántos huecos pide. Se retiran `dragon_losa` y `globo_cabana`: pedían flecha en el Bosque 03.
Genera docs/conceptos/criba_2112: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json, plantillas/ ni juego/.
    python herramientas/tanda_conceptos_criba_2112.py
Abrir: tools\\revisar_conceptos_criba_2112.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (solo el dibujo: su main no corre al importarlo)

DEST = os.path.join(base.RAIZ, "docs", "conceptos", "criba_2112")

SUELO = (214, 204, 184)
base.CASILLAS.update({
    "G": (SUELO, "globo", "globo de lona encerada sobre su hogar"),
    "k": ((120, 114, 106), "", "ruina baja: para la flecha"),
    "l": (SUELO, "via", "vía"),
    "v": (SUELO, "lena", "vagoneta cargada de leña"),
    "W": ((112, 76, 46), "", "barricada de troncos gordos"),
    "s": (SUELO, "saco", "saco de arena colgado"),
    "b": (SUELO, "cesta", "cesta atada a la reja"),
    "o": (SUELO, "roca", "roca que se empuja"),
    "~": ((90, 140, 190), "", "agua"),
    "r": ((150, 112, 66), "", "zarza o raíz seca (arde)"),
    "U": ((92, 70, 52), "", "árbol seco inclinado al arroyo"),
    "j": (SUELO, "j", "jabalí"),
    "D": ((128, 122, 112), "D", "dragón de piedra"),
    "=": ((236, 170, 128), "", "chorro de fuego"),
    "c": (SUELO, "cuerda", "poste con soga"),
    "i": ((178, 132, 84), "estacas", "estacas de madera"),
    "A": ((70, 120, 180), "", "cisterna llena"),
    "g": ((112, 76, 46), "", "compuerta atada con una soga"),
    "w": ((90, 140, 190), "tabla", "pozo con una plataforma que flota"),
    "+": ((186, 170, 140), "", "cornisa alta"),
    "M": ((168, 152, 126), "grieta", "muro agrietado"),
    "q": (SUELO, "barril", "barril de pólvora"),
    "n": ((150, 144, 134), "ventana", "murete con ventana: pasa el hechizo, no se pasa a pie"),
    "Q": (SUELO, "peso", "piedra colgada de una soga: si cae, sube la reja"),
    "z": (SUELO, "mazo", "mazo colgado sobre una placa"),
    "a": (SUELO, "placa", "placa de peso"),
    "e": ((60, 66, 78), "", "foso"),
})

_simbolo_base = base.simbolo


def simbolo(d, cx, cy, s, t):
    r = t * 0.32
    T = base.TINTA
    if s == "globo":
        d.rectangle([cx - r * 0.5, cy + r * 0.75, cx + r * 0.5, cy + r * 1.3], fill=(92, 96, 104), outline=T)
        d.ellipse([cx - r, cy - r * 1.3, cx + r, cy + r * 0.6], fill=(206, 120, 84), outline=T, width=2)
        d.line([cx, cy - r * 1.3, cx, cy + r * 0.6], fill=T, width=1)
    elif s in ("via", "lena"):
        for k in (-0.5, 0.5):
            d.line([cx + k * r, cy - t / 2 + 2, cx + k * r, cy + t / 2 - 2], fill=(92, 96, 104), width=2)
        d.line([cx - t / 2 + 2, cy, cx + t / 2 - 2, cy], fill=(150, 120, 84), width=2)
        if s == "lena":
            d.rectangle([cx - r, cy - r * 0.6, cx + r, cy + r * 0.7], fill=(92, 96, 104), outline=T, width=2)
            for k in (-0.6, 0, 0.6):
                d.ellipse([cx + k * r - r * 0.3, cy - r * 0.9, cx + k * r + r * 0.3, cy - r * 0.3], fill=(150, 112, 66), outline=T)
    elif s == "saco":
        d.line([cx, cy - t / 2, cx, cy - r * 0.6], fill=T, width=2)
        d.ellipse([cx - r * 0.8, cy - r * 0.7, cx + r * 0.8, cy + r], fill=(196, 168, 120), outline=T, width=2)
    elif s == "cesta":
        d.line([cx - r, cy, cx, cy - t / 2, cx + r, cy], fill=T, width=2)
        d.rectangle([cx - r, cy, cx + r, cy + r * 0.8], fill=(178, 132, 84), outline=T, width=2)
    elif s == "roca":
        d.ellipse([cx - r, cy - r * 0.85, cx + r, cy + r * 0.85], fill=(150, 146, 138), outline=T, width=2)
    elif s == "j":
        d.ellipse([cx - r * 1.1, cy - r * 0.7, cx + r * 0.9, cy + r * 0.7], fill=(110, 80, 60), outline=T, width=2)
        d.line([cx + r * 0.8, cy, cx + r * 1.3, cy - r * 0.4], fill=(240, 236, 220), width=3)
    elif s == "estacas":
        for k in (-0.8, 0, 0.8):
            d.polygon([(cx + k * r - r * 0.3, cy + r), (cx + k * r, cy - r), (cx + k * r + r * 0.3, cy + r)], fill=(120, 82, 50), outline=T)
    elif s == "grieta":
        d.line([cx - r, cy - r, cx - r * 0.2, cy, cx - r * 0.5, cy + r], fill=T, width=3)
        d.line([cx - r * 0.2, cy, cx + r, cy + r * 0.4], fill=T, width=2)
    elif s == "barril":
        d.rounded_rectangle([cx - r * 0.7, cy - r, cx + r * 0.7, cy + r], 6, fill=(178, 120, 66), outline=T, width=2)
        d.line([cx - r * 0.7, cy - r * 0.4, cx + r * 0.7, cy - r * 0.4], fill=T, width=2)
        d.line([cx - r * 0.7, cy + r * 0.4, cx + r * 0.7, cy + r * 0.4], fill=T, width=2)
    elif s == "ventana":
        d.rectangle([cx - r * 0.7, cy - r * 0.6, cx + r * 0.7, cy + r * 0.6], fill=(226, 222, 210), outline=T, width=2)
        d.line([cx, cy - r * 0.6, cx, cy + r * 0.6], fill=T, width=2)
    elif s == "peso":
        d.line([cx + r, cy + r * 1.2, cx + r, cy - r * 1.2, cx, cy - r * 1.2, cx, cy - r * 0.4], fill=(120, 82, 50), width=3)
        d.rectangle([cx - r * 0.6, cy - r * 0.4, cx + r * 0.6, cy + r * 0.7], fill=(150, 146, 138), outline=T, width=2)
    elif s == "mazo":
        d.ellipse([cx - r * 1.2, cy + r * 0.4, cx + r * 1.2, cy + r * 1.3], fill=(190, 186, 176), outline=T, width=2)
        d.line([cx, cy - r * 1.3, cx, cy - r * 0.3], fill=(120, 82, 50), width=3)
        d.rectangle([cx - r * 0.7, cy - r * 0.4, cx + r * 0.7, cy + r * 0.5], fill=(120, 116, 110), outline=T, width=2)
    elif s == "placa":
        d.ellipse([cx - r * 1.1, cy - r * 0.7, cx + r * 1.1, cy + r * 0.7], fill=(190, 186, 176), outline=T, width=2)
    elif s == "tabla":
        d.rectangle([cx - r, cy - r * 0.5, cx + r, cy + r * 0.5], fill=(178, 132, 84), outline=T)
    else:
        _simbolo_base(d, cx, cy, s, t)


base.simbolo = simbolo  # plano() y lamina() lo buscan en el módulo

A_COL, B_COL, C_COL = base.NARANJA, (150, 60, 140), (40, 120, 110)
PUZLES = []


def puzle(pid, titulo, nivel, filas, textos, flechas, notas, sustituye, objetivo, sala, solucion, falta, an):
    ancho = len(filas[0])
    assert all(len(f) == ancho for f in filas), pid + ": filas de distinto ancho"
    PUZLES.append(dict(id=pid, titulo=titulo, nivel=nivel, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=sustituye,
                       objetivo=objetivo, antes=sala, solucion=solucion, falta=falta, an=an))


# ------------------------------------------------------------------------------------------------ medidas en el motor (22/12)
K_CUEVA = ["Fuego con flecha, haz, muro y raido.", "Dos huecos por página."]
K_B1 = ["Fuego con flecha, haz, muro, raido y, desde", "la mitad, rebote. Tres huecos."]
K_B2 = ["Lo del Bosque 01 y buscar.", "Tres huecos."]
K_B3 = ["Aquí se juega sin flecha: haz, muro, raido,", "rebote, buscar y suelo. Tres huecos."]

puzle("cu_dragon_piedra", "1 · El dragón que abre su propia reja", "Cueva de Terra Fina",
      ["##########",
       "#####E####",
       "#####P####",
       "####..####",
       "##D=o.eeQ#",
       "####..####",
       "#........#",
       "#...J....#",
       "####.#####"],
      [("Glifos aquí", K_CUEVA),
       ("Qué se ve", ["Un dragón que escupe contra una roca. En la", "misma línea, tras un foso, la piedra que tira", "de la reja, colgada de una soga."]),
       ("A · Sin magia (5,9 s)", ["Apartar la roca: el dragón quema la soga."]),
       ("B · Un hueco (3,7 s)", ["Flecha desde detrás de la roca."]),
       ("C · Un hueco (1,9 s)", ["Haz desde el mismo sitio."]),
       ("Si no haces nada", ["No se abre: la roca para el chorro."])],
      [((4, 4.4), (4, 5.6), A_COL), ((3, 4.25), (7.8, 4.25), A_COL), ((5.2, 3.8), (7.8, 3.8), B_COL)],
      [(A_COL, "A · apartar la roca"), (B_COL, "B y C · flecha o haz, a cubierto")],
      "Para el hueco de `cristal_receptor`. Mejora `dragon_brasero`: aquí el dragón hace lo que haría el fuego, quemar una soga.",
      "Usar el peligro como herramienta, o la roca como escudo.",
      "Un pasillo cruzado por el chorro de un dragón de piedra. Una roca lo tapa. Al final, tras un foso, un peso colgado cuya soga sube la reja del cofre.",
      "Apartar la roca para que el dragón queme la soga, o quemarla tú con flecha o haz al abrigo de la roca.",
      "Nada: todas las piezas existen. Plantilla en docs/conceptos/criba_2112/plantillas.",
      {"existe": "Todo: dragón, roca, peso colgado con su soga y reja. Montado y medido en el juego.",
       "falta": "Nada. Al quitar la roca, el chorro cruza el pasillo: para volver hay que esperar a que pare (quita 20 de vida si te pilla).",
       "riesgo": "La vía B es fácil si ya estás detrás de la roca. Lo compensa que ahí se aprende que la roca es un escudo.",
       "mejora": "Hollín en la cara de la roca que mira al dragón.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("cu_barril_mano", "2 · El barril que hay que llevar", "Cueva de Terra Fina",
      ["#########",
       "####E####",
       "####M####",
       "##.....##",
       "#.......#",
       "#.......#",
       "#q..J...#",
       "#.......#",
       "####.####"],
      [("Glifos aquí", K_CUEVA),
       ("Qué se ve", ["Un muro agrietado y, lejos, un barril", "pequeño que se puede coger."]),
       ("A · Ningún hueco (5,6 s)", ["Dejarlo al pie, toque de fuego y apartarse."]),
       ("B · Un hueco (4,1 s)", ["Dejarlo y dispararle una flecha de lejos."]),
       ("C · Hacerlo rodar", ["Alinearlo, encenderlo y darle un golpe (F):", "rueda y explota al tocar el muro."]),
       ("Lo que enseña fallar", ["Encendido en brazos no llega: explota en", "las manos. Donde está, no rompe nada."])],
      [((1.4, 5.7), (3.8, 3.1), A_COL), ((4, 5.6), (4, 3.3), B_COL)],
      [(A_COL, "llevar el barril al muro"), (B_COL, "encenderlo, o que ruede ardiendo")],
      "Sustituye a `barril_muro` (cueva y Bosque 02), donde el barril ya está puesto y basta una flecha.",
      "Pensar cuánto dura la mecha y desde dónde se enciende.",
      "Una sala con un muro agrietado al fondo y un barril pequeño junto a la entrada.",
      "Dejarlo al pie y encenderlo (toque, flecha, haz, muro o pulso, cada uno con su mecha), o encenderlo lejos y mandarlo rodando.",
      "Nada: todas las piezas existen.",
      {"existe": "Todo. El barril pequeño se coge, se lanza y, desde hoy, rueda con el golpe F.",
       "falta": "Que el barril pequeño vuelva a salir si explota donde no debía. Hoy no vuelve, y el cofre se pierde: hay que arreglarlo antes de montarlo.",
       "riesgo": "Es el más sencillo de los seis: en todas las vías hay que mover el barril.",
       "mejora": "Dos muros agrietados y un solo barril: elegir cuál abres.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("b1_mecha_zarza", "3 · La mecha de zarza", "Bosque 01",
      ["##########",
       "##E#######",
       "##M#######",
       "##q#.....#",
       "##r#.....#",
       "##r.r.J..#",
       "####.....#",
       "#........#",
       "####.#####"],
      [("Glifos aquí", K_B1),
       ("Qué se ve", ["Un barril al fondo de una ruina en ele. Dos", "zarzas secas y un hueco entre ellas."]),
       ("A · Un hueco (2,2 s)", ["Haz en línea: cruza las dos zarzas."]),
       ("B · Un hueco, dos tiros", ["Flecha a la primera; cuando se consume,", "flecha a la segunda."]),
       ("C · Ningún hueco al final", ["Quemar la primera, entrar y tocar la segunda", "con el sello."]),
       ("Lo que enseña fallar", ["Una sola flecha quema una zarza y se para:", "el fuego no salta el hueco."])],
      [((5.6, 4.8), (2, 4.8), A_COL), ((5.6, 5.25), (4, 5.25), B_COL), ((2, 4.6), (2, 3.3), C_COL)],
      [(A_COL, "A · haz"), (B_COL, "B · flecha y flecha"), (C_COL, "el fuego sube solo hasta el barril")],
      "Rehace `contrafuego`: ya no se ve el barril en línea recta, así que no hay tiro directo.",
      "Que el fuego corra por donde tú lo prepares.",
      "Una ruina en ele. Al fondo, un muro agrietado con un barril delante; la zarza seca hace de mecha y está cortada.",
      "Haz de una vez, dos flechas, o entrar y encender la segunda zarza de cerca.",
      "Nada: todas las piezas existen.",
      {"existe": "Todo. Medido: con una sola flecha no pasa nada en 10 s.",
       "falta": "Nada para montarlo. En el Bosque 01 oficial las ruinas y las raíces ya son estas piezas.",
       "riesgo": "Las raíces se confunden con la hierba en la foto. Ponerlas sobre tierra desnuda ayudaría a leer la mecha.",
       "mejora": "Un reguero de hojas secas pintado en el hueco: dice que ahí faltaba zarza.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("b2_peso_lejos", "4 · El peso tras la ventana", "Bosque 02",
      ["##########",
       "##E##.Q..#",
       "##P##....#",
       "#a..#....#",
       "#...####n#",
       "#...o....#",
       "#.......J#",
       "####.#####"],
      [("Glifos aquí", K_B2),
       ("Qué se ve", ["Una soga va de la reja a un peso, dentro de", "una ruina cerrada con una ventana."]),
       ("A · Dos huecos (4,9 s)", ["Flecha + rebote por la ventana: rebota en el", "muro de la derecha y da en la soga."]),
       ("B · Sin magia", ["Seguir la placa: empujar la roca encima. Hay", "que colocarse para girarla."]),
       ("Lo que enseña fallar", ["Tres flechas rectas, el haz, el pulso y buscar", "no llegan: el peso queda fuera de la vista."])],
      [((8, 5.5), (8.45, 3), A_COL), ((8.45, 3), (6.3, 1), A_COL), ((3.6, 5), (1, 5), B_COL), ((1, 5), (1, 3.3), B_COL)],
      [(A_COL, "A · flecha + rebote"), (B_COL, "B · la roca a la placa")],
      "Sustituye a `roca_tras_seto` (se rodea sin magia) y rellena el hueco de `rocas_dos_placas`.",
      "Elegir entre pensar el tiro o pensar el camino de la roca.",
      "Un cofre tras una reja. La reja cuelga de una piedra que está dentro de una ruina con una sola ventana; fuera, una placa y una roca.",
      "Rebote por la ventana o roca a la placa.",
      "Nada: todas las piezas existen.",
      {"existe": "Todo. Medido: el rebote entra con dos punterías distintas; tres flechas, haz, pulso, muro que viaja y buscar no.",
       "falta": "Una tercera vía. No la he encontrado con el libro del Bosque 02.",
       "riesgo": "La roca encajada contra una pared no tiene vuelta atrás: dejar una casilla libre alrededor, o que vuelva a su sitio.",
       "mejora": "Que la soga se vea entera por encima del muro: es lo que une la reja con el peso.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("b3_dos_entradas", "5 · Dos entradas", "Bosque 03",
      ["##########",
       "#..E.....#",
       "#P#####..#",
       "#.#.z.#rr#",
       "#.#...#..#",
       "#.##n##..#",
       "#........#",
       "#...J....#",
       "####.#####"],
      [("Glifos aquí", K_B3),
       ("Qué se ve", ["Un cofre con dos pasillos. A la izquierda, una", "reja; a la derecha, dos zarzas que rebrotan.", "En medio, un mazo colgado sobre una placa."]),
       ("A · Un hueco (0,9 s)", ["Haz por la ventana: quema la soga, el mazo", "cae en la placa y la reja se abre."]),
       ("B · Dos huecos (4,1 s)", ["Muro de dos: quema las dos zarzas a la vez."]),
       ("Lo que enseña fallar", ["Quemar una sola zarza no abre: rebrota. El", "haz, que allí gana, aquí no sirve."])],
      [((4, 6.4), (4, 3.5), A_COL), ((1, 6), (1, 1), A_COL), ((1, 1), (2.5, 1), A_COL), ((6.6, 3), (8.4, 3), B_COL), ((8, 2.4), (8, 1), B_COL), ((8, 1), (3.5, 1), B_COL)],
      [(A_COL, "A · haz a la soga del mazo"), (B_COL, "B · muro a las zarzas")],
      "Sustituye a `piedra_premio` (una roca a una placa) y a `cofre_balsa` (tapón de hielo) del Bosque 03.",
      "Que cada entrada pida una forma distinta y la jugadora elija la suya.",
      "Una ruina con el cofre al fondo y dos pasillos hasta él: uno con reja, otro con dos zarzas. En medio, un cuarto cerrado con una ventana, y dentro un mazo colgado sobre la placa que abre la reja.",
      "Haz al mazo por la ventana, o muro a las zarzas gemelas.",
      "Nada: todas las piezas existen.",
      {"existe": "Todo. El mazo que cae cuando se quema su soga está aceptado; las raíces que rebrotan ya se usan en el Bosque 01.",
       "falta": "Nada. Con flecha + muro también se alcanza el mazo (1,9 s), pero la flecha queda fuera de este nivel.",
       "riesgo": "La ventana tiene que leerse como sitio desde donde tirar. En el Bosque 02 ya se enseña con el farol.",
       "mejora": "Limpiar de hierba la fila de las zarzas: en la foto se confunden con el prado.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("b3_dos_sogas", "6 · El puente de las dos sogas", "Bosque 03",
      ["#########",
       "#...E...#",
       "#.......#",
       "~~~~u~~~~",
       "~~~~u~~~~",
       "#..c.c..#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Glifos aquí", K_B3),
       ("Qué se ve", ["Un puente levantado sobre el arroyo, sujeto", "por dos sogas."]),
       ("A · Un hueco (1,7 s)", ["Haz desde un lado: las dos sogas están en la", "misma línea."]),
       ("B · Ningún hueco", ["Un toque a cada soga: gratis, pero dos", "viajes."]),
       ("Lo que enseña fallar", ["Con una sola soga rota el puente no baja."])],
      [((1, 4.85), (5.3, 4.85), A_COL), ((2, 6.4), (2.9, 5.4), B_COL), ((6, 6.4), (5.1, 5.4), B_COL)],
      [(A_COL, "A · haz de lado"), (B_COL, "B · toque a cada soga")],
      "Para el arroyo que dejó `puente_aliviadero` en el Bosque 03 (hoy es un vado).",
      "Ver que dos cosas en línea son un solo hechizo.",
      "Un arroyo que no se cruza a pie y un puente levadizo de madera sujeto por dos sogas en esta orilla.",
      "Haz de lado o un toque a cada soga.",
      "Nada: es el puente levadizo que ya se montó en el prototipo de la cueva.",
      {"existe": "Todo. Medido que no se cruza a nado y que una soga sola no basta.",
       "falta": "Nada.",
       "riesgo": "Es fácil: vale porque está en el camino obligatorio. Hace el mismo papel que «El árbol que sujetan las raíces»: poner uno en cada bosque, o solo el que prefieras.",
       "mejora": "El puente cruje y cede un palmo al romper la primera soga.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 1 · vagoneta de leña
puzle("vagoneta_lena", "7 · La vagoneta de leña", "Cueva de Terra Fina",
      ["######P####",
       "######W####",
       "#.....l...#",
       "#....Fl...#",
       "#.vllll...#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Glifos aquí", K_CUEVA), ("Qué se ve", ["Una barricada de troncos gordos y, en la vía,", "una vagoneta cargada de leña."]),
       ("A · Un hueco: tren de fuego", ["Flecha a la leña y empujar: llega ardiendo", "y prende la barricada."]),
       ("B · Sin tinta", ["Empujarla sin más: al pasar junto al", "brasero, la leña se enciende sola."]),
       ("C · Un hueco: sin vagoneta", ["Haz sostenido contra los troncos: el fuego", "seguido sí los prende."]),
       ("Lo que falla y enseña", ["Una flecha suelta chamusca el tronco y se", "apaga: hace falta fuego que dure."])],
      [((2, 6), (2, 4.2), A_COL), ((2.5, 4), (6, 4), B_COL), ((5.9, 4), (5.9, 2), B_COL), ((6.2, 5), (6.2, 1), C_COL)],
      [(A_COL, "A · flecha a la leña y empujar"), (B_COL, "B · empujar junto al brasero"), (C_COL, "C · haz sostenido")],
      "Sustituye a `rele_braseros` (se resuelve solo en 4,9 s) o al botón de magia de la vagoneta de la cueva.",
      "Que la jugadora vea que el fuego puede viajar encima de algo.",
      "Una sala con una vía en curva. Al fondo, la salida tapada con troncos; un brasero encendido pegado a la vía.",
      "Prender la vagoneta y empujarla, hacerla pasar junto al brasero, o quemar los troncos con el haz sostenido.",
      "Qué falta: vagoneta con carga que arde y prende lo que toca; una barricada que solo cae con fuego sostenido.",
      {"existe": "Vagoneta que se empuja y toma curvas (vagoneta_pista, aceptada), setos que arden, brasero encendido, fuego que calienta con el haz.",
       "falta": "La carga de leña (arde y contagia) y la barricada con aguante. Las dos sirven para más salas.",
       "riesgo": "La solución B es gratis. Si se descubre sin querer, el puzle se pasa sin entenderlo: el brasero tiene que verse antes de empujar.",
       "mejora": "Que la leña encendida ilumine la sala mientras rueda: la recompensa es verla pasar.",
       "coste": "medio", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 2 · estacas
puzle("estacas_madera", "8 · Las estacas de madera", "Cueva de Terra Fina",
      ["####..####",
       "####ii####",
       "####ii####",
       "####ii####",
       "#........#",
       "#..o.....#",
       "#....J...#",
       "####.#####"],
      [("Glifos aquí", K_CUEVA), ("Qué se ve", ["Un pasillo cerrado con estacas afiladas de", "madera. Son madera: arden."]),
       ("A · Un hueco: haz", ["Pegada a la primera, el haz recorre el", "pasillo y abre una columna entera."]),
       ("B · Dos huecos: muro", ["El muro de 2 abre las dos columnas, fila a", "fila. Más tinta y paso más ancho."]),
       ("C · Sin magia", ["Empujar la roca por el pasillo: parte las", "estacas a su paso."]),
       ("También", ["Flecha a flecha, una estaca cada vez: sale,", "pero es lo más caro."])],
      [((5, 5), (5, 1), A_COL), ((3.6, 3.2), (5.4, 3.2), B_COL), ((3, 5), (4, 5), C_COL), ((4, 5), (4, 1), C_COL)],
      [(A_COL, "A · haz a lo largo"), (B_COL, "B · muro a lo ancho"), (C_COL, "C · empujar la roca")],
      "Sustituye a los pinchos que se apagan al encender un brasero (t3_pinchos, tr_pinchos_fila, tr_pinchos_paso y los cb_ y cd_).",
      "Que la forma del hechizo cambie el hueco que se abre: a lo largo, a lo ancho o a golpes.",
      "Un pasillo de dos casillas de ancho y tres de fondo lleno de estacas de madera.",
      "Haz a lo largo, muro a lo ancho, o la roca por delante.",
      "Qué falta: la pieza estaca, que arde, se parte con una roca y hace daño al tocarla.",
      {"existe": "Setos que arden, rocas que se empujan, pinchos con daño. El comportamiento de quemarse es el del seto.",
       "falta": "El modelo de estaca y que la roca la parta.",
       "riesgo": "Si el fuego salta de una estaca a otra, una sola flecha quema todo y la forma deja de importar. Tienen que estar separadas y no contagiarse.",
       "mejora": "Que las quemadas dejen un tocón negro: se lee qué forma tuvo tu hechizo.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 3 · sacos
puzle("saco_y_roca", "9 · Los sacos y la cesta", "Bosque 02",
      ["#####P#####",
       "#.........#",
       "#.s.....b.#",
       "#kk.......#",
       "#s.k...o..#",
       "#..k..o...#",
       "#....J....#",
       "#####.#####"],
      [("Glifos aquí", K_B2), ("Qué se ve", ["Una balanza: dos sacos de arena pesan más", "que la cesta. Si la cesta baja, la reja sube."]),
       ("A · Sumar peso", ["Las dos rocas a la cesta."]),
       ("B · Quitar peso", ["Quemar los dos sacos: la arena cae. El de", "detrás de la ruina pide rebote o rodear."]),
       ("C · Mezclar", ["Una roca y un saco."]),
       ("Lo que enseña fallar", ["Con una sola jugada la balanza se mueve,", "pero no llega: se ve cuánto falta."])],
      [((7, 4), (8, 4), A_COL), ((8, 4), (8, 2.2), A_COL), ((5, 2.6), (2.2, 2.1), B_COL), ((4.4, 4.7), (3, 6.45), C_COL), ((3, 6.45), (1.2, 4.2), C_COL)],
      [(A_COL, "A · roca a la cesta"), (B_COL, "B · quemar el saco a la vista"), (C_COL, "C · el saco escondido, con rebote")],
      "Sustituye a `peso_y_brasero` (la reja deja pasar el fuego y la roca sobra) y a `rocas_dos_placas` (se atasca si empiezas por la roca pequeña).",
      "Pensar en la balanza y no en la lista de pasos.",
      "Un claro con una viga: a un lado dos sacos de arena, al otro una cesta atada a la reja. Dos rocas sueltas.",
      "Dos jugadas cualesquiera entre quemar sacos y echar rocas.",
      "Qué falta: el saco que se vacía al arder, como contrapeso de la balanza que ya existe.",
      {"existe": "Pesos colgantes: cesta, cubo, balanza y contrapeso, con rocas y agua (peso_colgante_3d.gd). La cuerda ya se quema.",
       "falta": "El saco de arena y que la balanza reste su peso al vaciarse.",
       "riesgo": "La roca no puede quedarse encajada contra una pared: dejar una casilla libre alrededor, para no repetir el atasco de rocas_dos_placas.",
       "mejora": "Que la arena caiga en chorro y la balanza suba despacio, no de golpe.",
       "coste": "medio", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 4 · árbol
puzle("arbol_raices", "10 · El árbol que sujetan las raíces", "Bosque 02",
      ["#####.#####",
       "#.........#",
       "~~~~~~~~~~~",
       "~~~~~~~~~~~",
       "#....U....#",
       "#...r.r...#",
       "#.........#",
       "#..J......#",
       "#....j....#",
       "#####.#####"],
      [("Glifos aquí", K_B2), ("Qué se ve", ["Un árbol seco vencido hacia el arroyo. Dos", "raíces tirantes lo aguantan en esta orilla."]),
       ("A · Una y otra", ["Una flecha a cada raíz. Al soltar la segunda,", "el árbol cae y hace de puente."]),
       ("B · Las dos de una", ["El haz desde un lado: las raíces están en", "la misma línea."]),
       ("C · Que lo haga el jabalí", ["Ponerse delante del árbol y apartarse: la", "embestida lo tumba."]),
       ("Si va en el Bosque 03", ["Sin flecha: haz de lado, toque a cada raíz", "o el jabalí."])],
      [((4, 7.4), (4, 5.2), A_COL), ((6, 7.4), (6, 5.2), A_COL), ((2, 4.9), (6, 4.9), B_COL), ((5, 7.7), (5, 4.2), C_COL)],
      [(A_COL, "A · flecha a cada raíz"), (B_COL, "B · haz que pilla las dos"), (C_COL, "C · embestida del jabalí")],
      "Sustituye a `puente_aliviadero` (Bosque 02 y 03) y a `puente_cuerda`: «parece que surgirá un puente de la nada».",
      "Cruzar un arroyo con algo que ya estaba ahí.",
      "Arroyo de dos casillas. En esta orilla, un árbol seco inclinado sobre el agua y sujeto por dos raíces.",
      "Soltar las dos raíces de una en una, de una vez con el haz, o dejar que el jabalí embista el árbol.",
      "Qué falta: las dos raíces como sujeción del tronco y que el jabalí lo tumbe.",
      {"existe": "El tronco que cae y se queda de puente (tronco_puente_3d.gd) y raíces que arden. El jabalí ya choca y se aturde.",
       "falta": "Hoy el tronco cae con un fuego en su base. Hay que atarlo a las dos raíces y avisarle del choque del jabalí.",
       "riesgo": "Que caiga siempre hacia el arroyo: la inclinación tiene que verse desde la cámara del juego.",
       "mejora": "Al quemar la primera raíz, el árbol cruje y se vence un poco: dice que falta la otra.",
       "coste": "medio", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 7 · torre
puzle("torre_llena", "11 · La torre que se llena como quieras", "Gondemunde",
      ["####AA#####",
       "####gg#####",
       "#...ww+++P#",
       "#...ww....#",
       "#.........#",
       "#......o..#",
       "#....J..o.#",
       "#####.#####"],
      [("Glifos aquí", ["Fuego y agua, sin tierra todavía. Suelo y", "todo lo de los bosques."]), ("Qué se ve", ["Un pozo con una plataforma que flota. La", "salida está en la cornisa: hay que subir."]),
       ("A · Agua tuya", ["Haz de agua sostenido al pozo."]),
       ("B · Agua de la torre", ["Quemar la soga de la compuerta: la cisterna", "cae en el pozo."]),
       ("C · Que suba con menos", ["Empujar las rocas al pozo: ocupan sitio y el", "nivel sube. Con un toque de agua basta."]),
       ("Lo que enseña fallar", ["Una flecha de agua sube la plataforma un", "palmo: se ve cuánto falta."])],
      [((1, 3), (3.9, 3), A_COL), ((4, 4.4), (4, 1.2), B_COL), ((7, 5), (5, 5), C_COL), ((5, 5), (5, 3.2), C_COL)],
      [(A_COL, "A · haz de agua"), (B_COL, "B · fuego a la soga"), (C_COL, "C · rocas al pozo")],
      "Mejora `gm_ascensor_flotador`, que hoy se resuelve con un toque de agua al embudo.",
      "Llegar arriba con agua propia, con la del sitio o con piedras.",
      "Base de la torre: pozo con plataforma de tablas, cisterna encima cerrada por una compuerta atada, dos rocas.",
      "Haz de agua, quemar la soga de la cisterna, o rocas al pozo y un poco de agua.",
      "Qué falta: subir la marca de llenado para que un toque no baste y añadir la cisterna y las rocas.",
      {"existe": "Pozo con plataforma que flota, compuerta atada (gm_molino), cuencas con volumen, tierra que hace subir el agua (tierra_sube_agua, aceptada).",
       "falta": "Que una roca normal también desplace el agua. Hoy está hecho para la piedra de tierra.",
       "riesgo": "Si el pozo rebosa con la cisterna y las rocas a la vez, que no se quede sin salida: un rebosadero a la altura de la cornisa.",
       "mejora": "Marcas de humedad en la pared del pozo: dicen hasta dónde llegó el agua antes.",
       "coste": "pequeño", "recomendacion": "aceptar"})


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    medidas = {f[:-4] for f in os.listdir(os.path.join(DEST, "plantillas")) if f.endswith(".txt")}
    for p in PUZLES:
        base.lamina(p["titulo"], p["filas"], p["textos"], p["flechas"], p["notas"]).save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": p["nivel"], "sala": 0, "receta": p["receta"],
                          "objetivo": p["objetivo"], "antes": p["antes"], "solucion": p["solucion"],
                          "reutilizacion_y_trabajo_pendiente": p["falta"]})
        analisis[p["id"]] = p["an"]
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-22", "autor": "Claude", "titulo": "Puzles flojos rehechos con los glifos de cada nivel", "juego": True,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Del 1 al 6: montados con piezas que ya existen y medidos en el juego; con la tecla J se ven las fotos. Del 7 al 11: conceptos con un "
                           "objeto nuevo, sin medir. Cada lámina dice qué glifos hay en ese punto de la ruta y cuántos huecos pide cada solución. Plano de "
                           "arriba en casillas, el norte arriba.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    faltan = medidas - {p["id"] for p in PUZLES}
    assert not faltan, "plantillas sin lámina: %s" % faltan
    for f in os.listdir(DEST):
        if f.endswith(".jpg") and f[:-4] not in {p["id"] for p in PUZLES}:
            print("sobra", f)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
