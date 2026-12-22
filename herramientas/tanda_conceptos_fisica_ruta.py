# -*- coding: utf-8 -*-
"""Tanda de conceptos «fisica_ruta» (22/12/2026): puzles para la ruta que usan la física nueva (choques, rodar y peso común).

Pablo (chat, 22/12): «aprovecha el sistema para que se puedan mejorar las interacciones del juego (puzzles y enemigos)». Solo fuego, varias soluciones
activas, y los enemigos nunca como única solución (su veredicto de `enemigos_aliados`, 20/12). Usa el dibujo de tanda_conceptos_criba_2112.py.
Genera docs/conceptos/fisica_ruta: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_fisica_ruta.py
Abrir: tools\\revisar_conceptos_fisica_ruta.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_criba_2112 as criba  # noqa: E402  (dibujo y símbolos: su main no corre al importarlo)

base = criba.base
DEST = os.path.join(base.RAIZ, "docs", "conceptos", "fisica_ruta")
SUELO = (214, 204, 184)
base.CASILLAS.update({
    "b": (SUELO, "barril", "barril de pólvora"),
    "a": (SUELO, "placa", "placa de peso"),
    "M": ((150, 140, 128), "grieta", "muro agrietado"),
    "g": (SUELO, "goblin", "goblin"),
})
_anterior = base.simbolo


def simbolo(d, cx, cy, s, t):
    r = t * 0.32
    T = base.TINTA
    if s == "barril":
        d.rectangle([cx - r * 0.75, cy - r, cx + r * 0.75, cy + r], fill=(190, 130, 70), outline=T, width=2)
        for k in (-0.45, 0.45):
            d.line([cx - r * 0.75, cy + k * r, cx + r * 0.75, cy + k * r], fill=(80, 84, 100), width=3)
    elif s == "placa":
        d.rectangle([cx - r, cy - r, cx + r, cy + r], fill=(170, 166, 156), outline=T, width=2)
        d.rectangle([cx - r * 0.6, cy - r * 0.6, cx + r * 0.6, cy + r * 0.6], outline=T, width=1)
    elif s == "grieta":
        d.line([cx - r, cy - r, cx - r * 0.1, cy - r * 0.2, cx - r * 0.4, cy + r * 0.3, cx + r * 0.7, cy + r], fill=T, width=3)
    elif s == "goblin":
        d.ellipse([cx - r * 0.6, cy - r * 0.6, cx + r * 0.6, cy + r * 0.6], fill=(120, 150, 80), outline=T, width=2)
        d.line([cx - r, cy - r * 0.5, cx - r * 0.5, cy], fill=T, width=2)
        d.line([cx + r, cy - r * 0.5, cx + r * 0.5, cy], fill=T, width=2)
    else:
        _anterior(d, cx, cy, s, t)


base.simbolo = simbolo
A, B, C = criba.A_COL, criba.B_COL, criba.C_COL
criba.PUZLES.clear()
puzle = criba.puzle

puzle("polvora_rodante", "1 · La pólvora que rueda", "Bosque 01",
      ["##########",
       "#.......##",
       "#.......##",
       "#.b.....M.",
       "#.......##",
       "#.......##",
       "#..J....##",
       "#####.####"],
      [("Qué se ve", ["Un muro agrietado y un barril enfrente, a", "cinco casillas. El fuego no parte el muro."]),
       ("A · Mecha larga", ["Toque de fuego y golpe F enseguida: rueda", "encendido y explota contra el muro."]),
       ("B · Sin prisa", ["Golpe F y nada más: el barril se queda", "pegado al muro. Luego, flecha de lejos."]),
       ("C · Que se prenda solo", ["Muro de fuego cruzado cerca del final: el", "barril lo atraviesa y llega encendido."]),
       ("Lo que enseña fallar", ["Con una flecha antes del golpe, la mecha es", "corta: explota a mitad de camino."])],
      [((1.6, 2.7), (6.8, 2.7), A), ((3, 5.6), (6.7, 3.5), B), ((6, 1.6), (6, 4.4), C)],
      [(A, "A · toque de fuego y golpe F"), (B, "B · flecha cuando ya está parado"), (C, "C · muro de fuego que cruza")],
      "Sala nueva. Mejora los sitios donde el barril ya está pegado al muro y solo hay que encenderlo (cats9 en el Bosque 01, cat10 en el 02).",
      "Descubrir que un barril se puede mandar a otro sitio.",
      "Una sala con un barril a la izquierda y un muro agrietado a la derecha, a cinco casillas y en la misma línea.",
      "Hacerlo rodar y encenderlo cuando convenga: antes con la mecha larga, al final con un fuego cruzado, o ya parado.",
      "Nada nuevo: barril que rueda, muro agrietado y glifos de la ruta ya existen. Falta montar la sala.",
      {"existe": "Todo: barril que rueda con F (22/12), mecha según la forma del fuego (21/12), muro agrietado que cae con la explosión. Medido en una "
                 "sala de pruebas: con la mecha larga recorre las cinco casillas; con la normal explota antes de llegar.",
       "falta": "Montar la sala. No hace falta ningún modelo.",
       "riesgo": "La B es la más fácil y puede tapar a las otras. No estorba: la A y la C son más rápidas, y sirven de ensayo para el combate.",
       "mejora": "Un surco de rodadura en el suelo, del barril al muro: dice que por ahí ha rodado otro antes.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("tope_placa", "2 · Que pare donde toca", "Bosque 02",
      ["#####P#####",
       "#.........#",
       "#....o....#",
       "#.........#",
       "#b....a...#",
       "#.........#",
       "#...J...g.#",
       "#####.#####"],
      [("Qué se ve", ["Un barril y una placa en la misma línea. Si", "lo golpeas, pasa por encima y sigue."]),
       ("A · Ponerle un tope", ["Empujar la roca hasta detrás de la placa y", "hacer rodar el barril: se queda encima."]),
       ("B · La roca de peso", ["Llevar la roca a la placa. Pide más pasos,", "y no arrinconarla."]),
       ("C · Con el goblin", ["El barril se para donde lo golpea. Atraerlo", "a la placa y mandarle el barril."]),
       ("Lo que enseña fallar", ["Sin tope, el barril cruza la placa, la reja", "se mueve y vuelve a cerrarse."])],
      [((1, 3.6), (5.6, 3.6), A), ((5.3, 2.2), (7, 3.6), A), ((5, 2.5), (5.8, 4.4), B), ((8, 5.7), (6.3, 4.6), C)],
      [(A, "A · roca detrás y barril"), (B, "B · la roca a la placa"), (C, "C · el goblin hace de tope")],
      "Sala nueva. No sustituye a nada.",
      "Pensar dónde se para algo que rueda antes de golpearlo.",
      "Un claro con una placa de peso en medio, un barril en su línea junto a la pared y una roca pequeña suelta.",
      "Poner la roca de tope detrás de la placa, usar la roca como peso, o parar el barril con el goblin.",
      "Nada nuevo. La placa tiene que seguir pisada con el peso encima, no abrir con un toque al pasar.",
      {"existe": "Barril que rueda y pesa, roca que se empuja, placa de peso, goblins que pesan (22/12).",
       "falta": "Montar la sala y comprobar que, cuando el barril solo pasa por encima, la reja vuelve a cerrarse.",
       "riesgo": "La B es la de siempre y puede bastar. La C es un atajo de combate, no la solución principal.",
       "mejora": "Que la roca llegue a la casilla de tope pero no a la placa (un tocón en medio): así la idea nueva es la que abre.",
       "coste": "pequeño", "recomendacion": "aceptar"})


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    for p in criba.PUZLES:
        base.lamina(p["titulo"], p["filas"], p["textos"], p["flechas"], p["notas"]).save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": p["nivel"], "sala": 0, "receta": p["receta"], "objetivo": p["objetivo"],
                          "antes": p["antes"], "solucion": p["solucion"], "reutilizacion_y_trabajo_pendiente": p["falta"]})
        analisis[p["id"]] = p["an"]
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-22", "autor": "Claude", "titulo": "Física en la ruta: dos puzles de barriles", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Solo fuego, golpe F y empujar. Las reglas ya están en el juego y probadas; las salas no están montadas ni medidas. Plano de "
                           "arriba en casillas, el norte arriba; esquema, no el aspecto final.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
