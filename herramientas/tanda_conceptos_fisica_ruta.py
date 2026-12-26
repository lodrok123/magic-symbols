# -*- coding: utf-8 -*-
"""Tanda de conceptos «fisica_ruta» (22/12/2026): puzles para la ruta que usan la física nueva (choques, rodar y peso común).

Pablo (chat, 22/12): «aprovecha el sistema para que se puedan mejorar las interacciones del juego (puzzles y enemigos)». Solo fuego, varias soluciones
activas, y los enemigos nunca como única solución (su veredicto de `enemigos_aliados`, 20/12). El mismo día: «Monta puzzles integrando la fisica, si
tienes que modificar terreno para que sean naturales puedes hacerlo». Los tres están montados en BosqueProto02 y las láminas dibujan lo montado; las fotos
del nivel 2 las hace herramientas/captura_puzles_fisica.gd y las soluciones las comprueba herramientas/prueba_puzles_fisica.gd. Usa el dibujo de tanda_conceptos_criba_2112.py.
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
    "t": (SUELO, "tocon", "tocón (no se mueve)"),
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
    elif s == "tocon":
        d.ellipse([cx - r * 0.8, cy - r * 0.8, cx + r * 0.8, cy + r * 0.8], fill=(150, 104, 62), outline=T, width=2)
        d.ellipse([cx - r * 0.4, cy - r * 0.4, cx + r * 0.4, cy + r * 0.4], outline=T, width=1)
    else:
        _anterior(d, cx, cy, s, t)


base.simbolo = simbolo
A, B, C = criba.A_COL, criba.B_COL, criba.C_COL
criba.PUZLES.clear()
puzle = criba.puzle

PRUEBA = "Comprobado en el nivel con golpes, empujones y hechizos reales (prueba_puzles_fisica, 0 fallos). Sin jugar todavía."

puzle("polvora_rodante", "1 · La corredoira de la pólvora", "Bosque 02",
      ["###.###",
       "###C###",
       "###M###",
       "###.###",
       "##...##",
       "##...##",
       "##...##",
       "##.b.##",
       "##.J.##",
       "##...##"],
      [("Qué se ve", ["Una senda recta con un barril y, al fondo, un", "muro agrietado. El fuego solo no lo parte."]),
       ("A · Mecha larga", ["Toque de fuego y golpe F: rueda encendido y", "explota contra el muro."]),
       ("B · Sin prisa", ["Golpe F y nada más: el barril se queda", "pegado al muro. Luego, flecha de lejos."]),
       ("C · Al vuelo", ["Golpe F y flecha cuando ya va llegando."]),
       ("Lo que enseña fallar", ["Con una flecha antes del golpe, la mecha es", "corta: explota a mitad de camino."])],
      [((3.5, 7.2), (3.5, 3.4), A), ((2.6, 7.4), (2.8, 3.6), B), ((4.4, 7.4), (4.2, 4.2), C)],
      [(A, "A · toque de fuego y golpe F"), (B, "B · flecha cuando ya está parado"), (C, "C · flecha al vuelo")],
      "Donde el barril nacía pegado al muro y solo había que encenderlo.",
      "Descubrir que un barril se puede mandar a otro sitio.",
      "Una senda de tierra con el barril a cuatro casillas de un muro agrietado, dentro de un recinto de ruina.",
      "Hacerlo rodar y encenderlo cuando convenga: antes con la mecha larga, al vuelo, o ya parado.",
      "Montado. Falta que Pablo lo juegue.",
      {"existe": PRUEBA + " Con el toque se puede tardar hasta 0,7 s en golpear.",
       "falta": "Jugarlo.",
       "riesgo": "La B es la más fácil y puede tapar a las otras. Sirve de ensayo: las otras dos valen para los barriles de los combates.",
       "mejora": "Ninguna antes de jugarlo.",
       "coste": "hecho", "recomendacion": "aceptar"})

puzle("tope_placa", "2 · El claro de los tocones", "Bosque 02",
      ["###C####...",
       "###.##.....",
       "..#P#.o....",
       ".....t.....",
       ".b...a.....",
       "...........",
       "...........",
       "......t....",
       ".t........."],
      [("Qué se ve", ["Una placa que mantiene subida la reja, un", "barril en su línea, una roca y tres tocones."]),
       ("A · Ponerle un tope", ["Empujar la roca hasta detrás de la placa y", "golpear el barril: se queda encima."]),
       ("B · La roca de peso", ["Llevar la roca a la placa rodeando el tocón."]),
       ("C · Carambola", ["Sin roca: tres golpes, al sur, al este y al", "norte. Cada tocón lo para."]),
       ("Lo que enseña fallar", ["Sin tope, el barril cruza la placa y la reja", "se vuelve a cerrar."])],
      [((1.6, 4.5), (4.9, 4.5), A), ((6.5, 3.1), (6.5, 5.4), B), ((1.3, 5.2), (1.3, 6.8), C), ((1.8, 7.3), (5, 7.3), C), ((5.4, 6.8), (5.4, 5.2), C)],
      [(A, "A · roca de tope y barril"), (B, "B · la roca a la placa"), (C, "C · carambola entre tocones")],
      "El puzle de peso y brasero, que Pablo mandó quitar el 21/12.",
      "Pensar dónde se para algo que rueda antes de golpearlo.",
      "Un claro con una placa de peso, un barril en su línea, una roca pequeña y tres tocones.",
      "Poner la roca de tope detrás de la placa, usar la roca como peso, o llevar el barril de tocón en tocón.",
      "Montado. Falta que Pablo lo juegue.",
      {"existe": PRUEBA + " Pisar la placa ella misma no vale.",
       "falta": "Jugarlo.",
       "riesgo": "La hierba del claro es alta y puede tapar la roca o un tocón.",
       "mejora": "Si no se ven los tocones, bajar la hierba alrededor.",
       "coste": "hecho", "recomendacion": "aceptar"})

puzle("poza_mecha", "3 · La poza", "Bosque 02",
      ["#####C######",
       "##~~#M#....#",
       "#~~~......b.",
       "#~~~..r.....",
       "##~~o.......",
       "####........"],
      [("Qué se ve", ["El barril rueda por una senda que acaba en", "agua. El muro agrietado está a un lado."]),
       ("A · Pararlo", ["Empujar la roca hasta la senda: el barril se", "queda junto al muro. Luego, flecha."]),
       ("B · Contar la mecha", ["Toque de fuego, esperar un momento y F: que", "explote justo al pasar."]),
       ("C · La zarza", ["Prender la zarza y golpear: el barril se", "enciende al pasar a su lado."]),
       ("Lo que enseña fallar", ["Al agua y mojado. Vuelve a su sitio a los", "tres segundos."])],
      [((4.5, 3.9), (4.5, 2.7), A), ((9.9, 2.3), (5.9, 2.3), B), ((9.9, 2.8), (6.9, 2.8), C)],
      [(A, "A · roca de tope y flecha"), (B, "B · toque, esperar y golpe"), (C, "C · encendido por la zarza")],
      "Las rocas de las dos placas, que Pablo mandó quitar el 21/12.",
      "Hacer que algo pase en el sitio y en el momento justos.",
      "Una senda junto a un muro agrietado que termina en una poza, con una roca y una zarza seca al lado.",
      "Parar el barril con la roca, medir la mecha, o que lo encienda la zarza al pasar.",
      "Montado. Falta que Pablo lo juegue.",
      {"existe": PRUEBA + " La B vale si se espera entre 0,8 y 1,1 s antes del golpe; con 0,5 o 1,4 no llega o se pasa.",
       "falta": "Jugarlo.",
       "riesgo": "La B pide buen tiempo. Una flecha al barril en marcha no sirve: tarda en llegar y lo alcanza ya pasado el muro.",
       "mejora": "Si la B resulta injusta, acercar el barril una casilla.",
       "coste": "hecho", "recomendacion": "aceptar"})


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
        json.dump({"fecha": "2026-12-22", "autor": "Claude", "titulo": "Física en la ruta: tres puzles de barriles", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Solo fuego, golpe F y empujar. Los tres están montados en el Bosque 02 (tecla J: fotos del juego). "
                           "Plano visto desde arriba, en casillas, con el norte arriba.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
