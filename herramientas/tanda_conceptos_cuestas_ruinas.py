# -*- coding: utf-8 -*-
"""Tanda de conceptos «cuestas_ruinas» (22/12/2026): rampas, pesos y caídas en las ruinas, para Gondemunde y Ruinas 02.

Pablo (chat, 22/12): «Crea puzzles que aprovechen eso vamos a aprovechar el bioma ruinas y gondemunde para añadir ese concepto.»
Los cinco están montados en el nivel de prueba PtCuestasRuinas (tools\\probar_puzles_cuestas_ruinas.cmd). El plano sale de su plantilla
(herramientas/generador_mapas/catalogo/cr_*.txt); las soluciones las comprueba herramientas/prueba_cuestas_ruinas.gd.
Genera docs/conceptos/cuestas_ruinas: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_cuestas_ruinas.py
Abrir: tools\\revisar_conceptos_cuestas_ruinas.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_cuestas as cu  # noqa: E402  (plano y símbolos)

cu.PUZLES.clear()
DEST = os.path.join(cu.base.RAIZ, "docs", "conceptos", "cuestas_ruinas")
A, B, C = cu.A, cu.B, cu.C
puzle = cu.puzle
HECHO = "Montado en PtCuestasRuinas y comprobado en el nivel con empujones, golpes y hechizos reales (prueba_cuestas_ruinas, 0 fallos). Sin jugar todavía."

puzle("cr_bancales", "1 · Los bancales", (11, 5),
      [("Qué se ve", ["La piedra del lagar está dos bancales por", "encima de la losa que alza la reja."]),
       ("A · De bancal en bancal", ["Tirarla por un escalón, empujarla hasta", "donde acaba el de arriba y tirarla otra", "vez. Por el pie, a la losa."]),
       ("B · Por la rampa", ["Llevarla por el bancal hasta la rampa:", "baja rodando y se arrima por el pie."]),
       ("Lo que enseña fallar", ["La piedra grande no vuelve a subir: cada", "escalón decide por dónde sigue."])],
      [((2, 2.2), (2, 2.9), A), ((2.2, 2.8), (5, 2.8), A), ((5, 3), (5, 4), A), ((5, 4.2), (3.4, 4.2), A), ((5.4, 3.2), (10.8, 3.2), B), ((11, 4.6), (3.5, 4.6), B)],
      [(A, "A · dos escalones"), (B, "B · la rampa")],
      "Leer un terreno de tres alturas: lo pesado solo sabe bajar.",
      "Gondemunde, terrazas. Dos bancales con una rampa cada uno, una piedra arriba, la losa de peso al pie y una reja.",
      "Bajar la piedra por los escalones o por la rampa.",
      {"existe": HECHO + " Solo pide empujar: sirve antes de tener el agua.", "falta": "Jugarlo.",
       "riesgo": "Empujar la piedra es lento. La A son unas 5 casillas y la B, unas 14.",
       "mejora": "Si la B se hace larga, acortar el bancal de abajo.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cr_calle", "2 · La calle de los toneles", (6, 6),
      [("Qué se ve", ["Una calle en cuesta que acaba en un", "socavón. A mitad, un muro agrietado."]),
       ("A · Una piedra en la calle", ["Con la piedra pequeña pasado el muro, el", "barril se para delante. Se enciende allí."]),
       ("B · A tiempo", ["Encenderlo de un toque, esperar un poco y", "golpear: la mecha se acaba ante el muro."]),
       ("C · Con tierra", ["Un muro de tierra hace de tope."]),
       ("Lo que enseña fallar", ["Suelto, pasa de largo y cae al hoyo."])],
      [((7.3, 6), (9, 6), A), ((9, 5.8), (9, 3.4), A), ((2.4, 3.3), (8, 3.3), A), ((2.4, 2.7), (8, 2.7), B), ((9.4, 5), (9.4, 3.2), C)],
      [(A, "A · tope de piedra"), (B, "B · mecha contada"), (C, "C · tope de tierra")],
      "Parar algo que rueda en el sitio justo.",
      "Gondemunde, barrio. Un barril en lo alto de una calle, un muro agrietado a un lado, una piedra suelta y un socavón al final.",
      "Ponerle un tope al barril, o contar la mecha.",
      {"existe": HECHO, "falta": "Jugarlo.",
       "riesgo": "En la B, el momento bueno dura unas cuatro décimas (golpear entre 0,6 y 0,8 s después de prender). El barril vuelve si se pierde.",
       "mejora": "Si la B sale injusta, alargar un poco la explosión contra ese muro.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cr_patio", "3 · El patio hundido (combate)", (3, 8),
      [("Qué se ve", ["Dos goblins con escudo guardan un patio", "bajo una muralla rota. En el borde quedan", "piedras y un barril."]),
       ("A · Desde la muralla", ["Subir y tirarles las piedras: vienen de", "arriba y el escudo no las para. El barril", "encendido explota al caer."]),
       ("B · Por el paso", ["Llamarlos al paso estrecho y pelear abajo."]),
       ("Lo que enseña fallar", ["De frente, el escudo lo para casi todo."])],
      [((3, 3.8), (3, 3.1), A), ((6, 3.8), (6, 3.1), A), ((8, 3.8), (8, 3.1), A), ((10.5, 7.5), (10.5, 3), B)],
      [(A, "A · tirar lo del borde"), (B, "B · por el paso")],
      "Usar la altura contra quien se cubre de frente.",
      "Gondemunde, cárcel. Un patio con dos goblins de escudo y un guerrero, y una muralla a la que se sube por detrás.",
      "Tirarles lo que hay en el borde, o pelear en el paso.",
      {"existe": HECHO + " La piedra grande quita 16 de 50, la pequeña unos 6 y el barril 33. Lo que cae de arriba ya no lo para el escudo.",
       "falta": "Jugarlo. La pelea entera no está probada, solo cada caída y la salida del cofre.",
       "riesgo": "El guerrero no espera debajo. Lo normal será tirar una o dos piedras y rematar a mano.",
       "mejora": "Si las piedras se quedan cortas, subir el daño de aplastar.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cr_tolva", "4 · La tolva", (6, 6),
      [("Qué se ve", ["Un barril en una cuesta, contra una reja.", "La reja cuelga de un cubo seco. Enfrente,", "un muro agrietado."]),
       ("A · El peso del agua", ["Llenar el cubo: baja, alza la reja y el", "barril rueda solo hasta el muro. Allí se", "enciende."]),
       ("B · Sin pólvora", ["Calentar el muro y echarle agua, dos", "veces: la piedra se parte."]),
       ("Lo que enseña fallar", ["Encender el barril tras la reja no llega", "al muro."])],
      [((6.8, 4), (7, 1.5), A), ((4.4, 3), (8, 3), A), ((6.4, 4.6), (8.8, 3.4), B)],
      [(A, "A · llenar el cubo"), (B, "B · calor y agua")],
      "Que el agua sirva por lo que pesa, no por mojar.",
      "Gondemunde, bodega. Una rampa cerrada por una reja, con un barril detrás, un cubo colgado y un muro al otro lado de la calle.",
      "Llenar el cubo, o partir el muro con fuego y agua.",
      {"existe": HECHO + " Con flecha hacen falta tres disparos para llenar el cubo.", "falta": "Jugarlo.",
       "riesgo": "Va después de la quinta celda: necesita el agua. El cubo gotea y la reja vuelve a bajar, pero el barril ya ha salido.",
       "mejora": "Que un caño de la bodega pueda llenarlo: ver el análisis del agua.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cr_montacargas", "5 · El montacargas (Ruinas 02)", (7, 5),
      [("Qué se ve", ["Un montacargas que pide dos de peso en el", "plato, y el cofre dos niveles arriba."]),
       ("A · Piedra y tierra", ["La piedra pequeña en el plato. Subirse y", "sostener una piedra de tierra encima:", "cuando cae, sube."]),
       ("B · Un muro que se deshace", ["Un muro de tierra al pie de la rampa", "sujeta la piedra grande. Da tiempo a", "subirse antes de que se deshaga."]),
       ("Lo que enseña fallar", ["La piedra grande suelta manda arriba la", "plataforma vacía. Corriendo no se llega."])],
      [((8.7, 6), (6, 6), A), ((6, 5.8), (6, 3.5), A), ((3.4, 3), (5, 3), B), ((3, 4.4), (6.8, 4.4), B)],
      [(A, "A · 1 de piedra + 1 de tierra"), (B, "B · la tierra que se acaba")],
      "Contar con que la tierra dura un rato: a veces interesa que se acabe.",
      "Ruinas 02. Una rampa que acaba en el plato de un montacargas, una piedra grande arriba, otra pequeña abajo y el cofre en una torre baja.",
      "Hacer que el peso llegue cuando ella ya está subida.",
      {"existe": HECHO + " En la B sobran unos 3 s corriendo.", "falta": "Jugarlo.",
       "riesgo": "En la A hay que esperar unos 8 s con la piedra de tierra en el aire. La mecánica viene de «El contrapeso» (PtCuestas).",
       "mejora": "Si la espera aburre, dejar que la piedra se suelte antes al volver a pulsar.", "coste": "hecho", "recomendacion": "aceptar"})


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    for n, p in enumerate(cu.PUZLES):
        p["img"].save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": "PtCuestasRuinas", "sala": n + 1, "receta": "Nuevo.", "objetivo": p["objetivo"],
                          "antes": p["sala"], "solucion": p["solucion"], "reutilizacion_y_trabajo_pendiente": "Montado. Falta que Pablo lo juegue."})
        analisis[p["id"]] = p["an"]
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-22", "autor": "Claude", "titulo": "Rampas y pesos en las ruinas", "juego": True,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Cuatro para Gondemunde y uno para Ruinas 02, montados en PtCuestasRuinas (tecla J: fotos del juego; "
                           "tools\\probar_puzles_cuestas_ruinas.cmd para jugarlos). Plano visto desde arriba, en casillas, con el norte arriba.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
