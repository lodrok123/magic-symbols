# -*- coding: utf-8 -*-
"""Tanda de conceptos «suelo_y_carga» (28/12/2026): cuatro salas que practican los glifos Suelo y Carga.

Pablo (28/12): «Te propongo salas que los practiquen, sin tocar los mapas todavía». Texto y medidas en docs/PROPUESTA_SUELO_Y_CARGA_2026-12-28.md.
Usa las láminas de la tanda de Terra Fina (`tanda_conceptos_terrafina.py`). Genera docs/conceptos/suelo_y_carga:
conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_suelo_y_carga.py
Abrir: tools\\revisar_conceptos_suelo_y_carga.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (láminas, leyenda y colores)

DEST = os.path.join(base.RAIZ, "docs", "conceptos", "suelo_y_carga")
HIERBA = (196, 206, 160)
LOSA = (176, 172, 180)
base.CASILLAS.update({
    "#": ((70, 96, 62), "", "árboles / maleza (no se pasa)"),
    ".": (HIERBA, "", ""),
    "J": (HIERBA, "J", "jugadora"),
    "=": ((168, 140, 104), "", "raíl del espantajo"),
    "Y": ((168, 140, 104), "Y", "espantajo con capote mojado (va y viene)"),
    "p": ((150, 146, 138), "", "piedra (no se pasa)"),
    "H": ((120, 84, 60), "ceniza", "boca del hogar (se pisa)"),
    "D": ((132, 100, 64), "", "puerta: abierta solo mientras arde el hogar"),
    "N": (HIERBA, "cofre", "cofre"),
    "~": ((96, 150, 176), "", "arroyo (no se pisa)"),
    "W": ((112, 84, 58), "", "noria: gira despacio y mete el fardo en el agua"),
    "f": ((112, 84, 58), "f", "fardo mojado: por aquí asoma en cada vuelta"),
    "R": (HIERBA, "R", "roca pequeña (se empuja)"),
    "c": (HIERBA, "epico", "aquí cae el cofre que cuelga del fardo"),
    "X": ((58, 54, 64), "", "muro de ruina"),
    "_": (LOSA, "", ""),
    "B": ((58, 54, 64), "brasero", "brasero de pared: dura 2 s encendido"),
    "q": ((226, 150, 90), "", "aquí se planta el fuego"),
    "r": ((104, 100, 112), "", "reja: abierta solo mientras arde el brasero"),
    "j": (LOSA, "J", "jugadora"),
    "G": (LOSA, "G", "goblin que te persigue"),
    "C": (LOSA, "cofre", "cofre"),
})
NARANJA, ROJO, GRIS = (226, 92, 40), (196, 70, 52), (92, 88, 100)

PUZLES = []


def puzle(pid, titulo, nivel, filas, textos, flechas, notas, receta, objetivo, antes, solucion, falta, an):
    PUZLES.append(dict(id=pid, titulo=titulo, nivel=nivel, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta,
                       objetivo=objetivo, antes=antes, solucion=solucion, falta=falta, an=an))


puzle("espantajo", "1 · El espantajo mojado (Suelo, presentación)", "Bosque 03, hueco A (la senda)",
      ["####..###",
       "#.......#",
       "#Y=====.#",
       "#.......#",
       "#...J...#",
       "####..###"],
      [("Qué enseña", ["El fuego de Suelo ESPERA a quien pasa.", "El espantajo va y viene solo, empapado", "por la lluvia: un fuego lo seca, dos prenden."]),
       ("Dos fuegos", ["Plantar un Suelo en el raíl, dar un paso,", "plantar otro y apartarse. Pisa el primero", "y se seca; pisa el segundo y arde."]),
       ("Otras formas", ["Suelo + Flecha: una fila de fuegos de una vez.", "Haz a lo largo, desde la punta del raíl.", "Una sola Flecha solo echa vapor."]),
       ("Qué queda", ["El espantajo quemado en su raíl y el saco", "que llevaba, en el suelo. No corta el paso.", ""])],
      [((4, 4), (3, 2), NARANJA), ((4, 4), (5, 2), NARANJA)], [(NARANJA, "fuego + Suelo, dos veces, en su camino")],
      "Fuego + Suelo dos veces · Fuego + Suelo + Flecha · Fuego + Haz a lo largo del raíl.",
      "Primer uso de Suelo: el fuego se deja donde va a pasar algo.",
      "Un raíl cruza la senda. Un espantajo de paja con el capote chorreando lo recorre despacio, con un saco colgado.",
      "Dejar dos fuegos seguidos en el raíl y apartarse: el primero lo seca (vapor) y el segundo lo prende.",
      "Qué falta: que el fuego del suelo salte también con lo que se mueve solo (hoy solo con enemigos) y la pieza del espantajo.",
      {"existe": "Suelo, la fila de Suelo + Flecha, piezas que van y vienen (`ruta=`) y la regla de lo mojado: dos calores para prender.",
       "falta": "Que el fuego del suelo salte con lo que se mueve solo, el modelo del espantajo y que la lluvia lo vuelva a mojar.",
       "riesgo": "Es el concepto que aceptaste el 28/11, pero allí bastaba un Suelo. Medido: un Suelo solo seca lo mojado. Pido dos fuegos en vez de una excepción.",
       "mejora": "Que eche vapor al secarse: se ve que ha servido y que falta otro.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("sequeiro", "2 · El sequeiro de las castañas (Suelo, desarrollo)", "Bosque 03, hueco C (hondonada del oeste)",
      ["#########",
       "#.......#",
       "#.ppppp.#",
       "#JHpN.p.#",
       "#.pppDp.#",
       "#........",
       "#.......#",
       "#########"],
      [("Qué enseña", ["El fuego de Suelo SE QUEDA cuando te vas:", "20 s, unas 9 casillas andando. La puerta", "se abre mientras el hogar está caliente."]),
       ("La solución", ["Plantar el fuego en la boca del hogar y dar", "la vuelta a la casa: 8 casillas. La puerta", "baja despacio al enfriarse."]),
       ("Lo que no llega", ["La Flecha se apaga enseguida y desde la", "puerta no se ve el hogar. El Haz obliga a", "quedarse quieta."]),
       ("Qué queda", ["Una vez abierta, la puerta se queda abierta", "y la chimenea echa humo para siempre.", "Desde dentro siempre se puede salir."])],
      [((2, 3), (1, 3), NARANJA), ((1, 3), (1, 5), NARANJA), ((1, 5), (5, 5), NARANJA), ((5, 5), (5, 4), NARANJA)], [(NARANJA, "plantar en el hogar y dar la vuelta")],
      "Fuego + Suelo en el hogar · Flecha con Rebote desde la esquina, si se clava el tiro.",
      "Segundo uso de Suelo, con otra idea: hacer una cosa aquí y estar allí.",
      "Una casa baja de piedra para secar castañas. La boca del hogar da a un lado y la puerta al otro.",
      "Fuego + Suelo en la boca del hogar y rodear la casa antes de que se enfríe.",
      "Qué falta: un hogar que cuente como encendido mientras tenga fuego de Suelo encima.",
      {"existe": "Suelo (el fuego espera 20 s) y puertas que obedecen a una señal.",
       "falta": "La pieza del hogar: medido, hoy el fuego de Suelo no enciende un brasero ni en su propia casilla. Y el modelo de la casa.",
       "riesgo": "En la versión del 19/12 el hogar se veía desde la puerta: una Flecha y dos pasos lo resolvían. Por eso ahora está al otro lado.",
       "mejora": "El humo de la chimenea adelgaza según se enfría: se ve desde la puerta cuánto queda, sin reloj.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("noria", "3 · El fardo de la noria (Carga, presentación)", "Bosque 03, hueco B (el arroyo), después del cofre de Carga",
      ["#########",
       "#~~.....#",
       "#~Wp....#",
       "#~f..J..#",
       "#~W...R.#",
       "#~~c....#",
       "#~~.....#",
       "#########"],
      [("Qué enseña", ["Carga es UN golpe que vale por dos, a cambio", "de soltarlo antes. El fardo sale del agua", "chorreando y asoma un momento por vuelta."]),
       ("Con Carga", ["Flecha + 2 Cargas (los 3 huecos): seca y", "prende de una vez. Se lanza al ver entrar el", "fardo en el agua, para acertar a la salida."]),
       ("Sin Carga", ["Empujar la roca contra la rueda: se para con", "el fardo arriba y bastan dos Flechas o el", "Haz. Nadie se queda atascado."]),
       ("Qué queda", ["El fardo arde, la red se suelta y el cofre", "cae en la orilla. La noria gira sin peso,", "más ligera."])],
      [((5, 3), (2, 3), ROJO), ((6, 4), (3, 4), GRIS)], [(ROJO, "fuego + Flecha + 2 Cargas, con antelación"), (GRIS, "o calzar la rueda con la roca")],
      "Fuego + Flecha + Carga ×2 · calzar la noria y dos Flechas · calzar la noria y Haz.",
      "Primer uso de Carga: elegir la fuerza y calcular la espera.",
      "Una noria vieja gira en el arroyo. De una pala cuelga un fardo mojado que sostiene una red con un cofre.",
      "Soltar una Flecha con dos Cargas antes de que asome el fardo: un golpe lo seca y lo prende.",
      "Qué falta: que un golpe cargado traiga más calor (hoy no lo hace con ningún objeto) y la noria.",
      {"existe": "Piezas que siguen una ruta, lo mojado, la roca pequeña y la espera de Carga (1 s por glifo).",
       "falta": "La regla nueva de Carga con el calor y la noria entera. Para probar vale un fardo en un raíl que pasa bajo un chorro.",
       "riesgo": "Es la más cara y la que más depende del ritmo: conjuro y espera suman unos 4 s. Hay que probar la vuelta de la rueda hasta que sea justa.",
       "mejora": "Que la rueda chirríe siempre en el mismo punto: el oído marca cuándo soltar.",
       "coste": "alto", "recomendacion": "probar"})

puzle("cebo", "4 · El cebo (Suelo con enemigo; Carga ayuda)", "Ruinas de Gondemunde, sala nueva (sitio por elegir)",
      ["XXXXXXXXXBXXXXX",
       "XC_r_____q_j_GX",
       "XXXXXXXXXXXXXXX"],
      [("Qué enseña", ["El enemigo es la mecha: al pisar tu fuego,", "la explosión enciende el brasero de al lado", "cuando tú ya estás en la reja."]),
       ("La solución", ["Plantar el fuego junto al brasero y correr a", "la reja. El goblin viene detrás, lo pisa y la", "reja se abre 2 s contigo delante."]),
       ("Con Carga", ["Con 1 Carga el goblin queda malherido;", "con 2 cae al pisarlo. El brasero prende", "igual."]),
       ("Lo que no llega", ["Encender el brasero a mano: hay 6 casillas y", "2 s. La Flecha pasa de largo desde la reja:", "el brasero está metido en la pared."])],
      [((11, 1), (9, 1), NARANJA), ((9, 1), (4, 1), GRIS)], [(NARANJA, "fuego + Suelo junto al brasero"), (GRIS, "correr a la reja con el goblin detrás")],
      "Fuego + Suelo · Fuego + Suelo + Carga (1 o 2).",
      "El giro: juntar puzle y combate, que en Gondemunde apenas se cruzan.",
      "Un pasillo de una casilla con un brasero en la pared, una reja al fondo y un goblin que te ve y viene.",
      "Dejar el fuego junto al brasero, correr a la reja y que el goblin lo pise.",
      "Qué falta: poner la sala y medir el paso del goblin para ajustar las distancias. Ninguna regla nueva.",
      {"existe": "Todo: brasero de pared con `dura=2`, reja, goblin que persigue. Medido: al pisar el fuego, el brasero de al lado se enciende.",
       "falta": "Elegir el sitio y ajustar distancias jugando.",
       "riesgo": "Si se mata al goblin antes, la sala se quedaría sin solución: un nido tiene que soltar otro.",
       "mejora": "Un segundo goblin con escudo más adelante: por el suelo no lo puede parar. Sin comprobar.",
       "coste": "bajo", "recomendacion": "aceptar"})


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    for p in PUZLES:
        base.lamina(p["titulo"], p["filas"], p["textos"], p["flechas"], p["notas"]).save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": p["nivel"], "sala": 0, "receta": p["receta"],
                          "objetivo": p["objetivo"], "antes": p["antes"], "solucion": p["solucion"],
                          "reutilizacion_y_trabajo_pendiente": p["falta"]})
        analisis[p["id"]] = p["an"]
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-28", "autor": "Claude", "titulo": "Suelo y Carga: cuatro salas para practicarlos", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Tres salas para los huecos del Bosque 03 y una para Gondemunde. Plano de arriba en casillas; esquema, no el aspecto final. "
                           "«Aceptado» = se prueba en el laboratorio; «A cambiar» con el comentario; lo rechazado no se monta.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
