# -*- coding: utf-8 -*-
"""Tanda de conceptos «bosque02_buscar» (18/12/2026): el farol que se balancea en la ruina.

Pablo (chat, 18/12): opción A, «farol en vía» dentro de la ruina; antes: «buscar debe imantar, más glifos deberían mejorar la imantación».
Plantilla montada y comprobada: herramientas/generador_mapas/catalogo/b2_farol_ruina.txt. Genera docs/conceptos/bosque02_buscar:
conceptos.json, analisis.json y farol_ruina.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_bosque02_buscar.py
Abrir: tools\\revisar_conceptos_bosque02_buscar.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_bosque01_sin_flecha as b01  # noqa: E402

base = b01.base
DEST = os.path.join(base.RAIZ, "docs", "conceptos", "bosque02_buscar")
base.CASILLAS.update({
    "o": ((226, 220, 200), "", "suelo de la nave (no se llega a pie)"),
    "m": ((40, 34, 30), "", "murete: pasa el hechizo, no se pisa"),
    "F": ((226, 220, 200), "brasero", "farol: va y viene entre sus dos casillas"),
    "C": ((196, 206, 160), "cofre", "cofre normal (aparece)"),
})

# Mismo plano que la plantilla (R = muro de ruina, A = el farol en sus dos casillas). La jugadora en 3:5.
FILAS = ["RRRRRRR",
         "RoFFooR",
         "RoooooR",
         "RRwRRRR",
         "#.J...#",
         "#.....#",
         "#....C#",
         "......."]

# Trayecto esquemático (casillas, centro = .0): sale de 2:4 por la ventana y buscar la curva hacia el farol, esté donde esté.
TRAYECTO = [(2.0, 4.0), (2.05, 3.0), (2.3, 2.0), (2.6, 1.2)]


def main(medida):
    os.makedirs(DEST, exist_ok=True)
    flechas = [(TRAYECTO[i], TRAYECTO[i + 1], b01.MORADO) for i in range(len(TRAYECTO) - 1)]
    titulo = "El farol detrás de la ventana (buscar)"
    textos = [
        ("Qué pide", ["Un farol va y viene al fondo de una nave", "cerrada. Se le ve por una ventana del", "muro de delante."]),
        ("Solución", ["Fuego + flecha + flecha + buscar desde", "la J, por la ventana: buscar la lleva al", "farol esté donde esté."]),
        ("Sin buscar", medida["sin_buscar"]),
        ("Con buscar", medida["con_buscar"]),
        ("Premio", ["Aparece un cofre normal fuera de la ruina."])]
    base.lamina(titulo, FILAS, textos, flechas, [(b01.MORADO, "fuego + flecha + flecha + buscar")]).save(
        os.path.join(DEST, "farol_ruina.jpg"), quality=90)
    conceptos = [{"id": "farol_ruina", "titulo": titulo, "nivel": "Bosque 02 (oficial, en diseño)", "sala": 0,
                  "receta": "Plantilla nueva `b2_farol_ruina` (bosque, espejo no): nave de ruina de 5x2 cerrada, farol `brasero … ruta=` que va y viene una casilla al fondo, una ventana `ss_wall_windows_01 bajo=si` en el muro de delante.",
                  "objetivo": "Rediseño de Pablo (19/12, sobre captura): ventana donde dispara y farol al fondo. «Se puede o atinar con la flecha gastando mucha tinta o usar buscar».",
                  "antes": "Una ruina cerrada en el bosque. Por una ventana del muro de delante se ve al fondo un farol que no para quieto.",
                  "solucion": "Fuego + flecha + flecha + buscar desde delante de la ventana: buscar la lleva al farol en cualquier momento. Sin buscar, dos o tres flechas en el momento justo. Aparece un cofre.",
                  "reutilizacion_y_trabajo_pendiente": "Sala 2 de PtBosque02Buscar (la 1 es «El farol que no para», aceptado). Pendiente: un farol colgado de verdad (hoy es el brasero de pie)."}]
    analisis = {"farol_ruina": {
        "existe": "Brasero con `ruta` y `vel` (el farol que no para), buscar con cono, `; muros_ruina`, murete `bajo=si`.",
        "falta": "Modelo de farol colgado de una viga (hoy sale el brasero de pie). Decidir si va en el último tercio del Bosque 02, tras el apostadero.",
        "riesgo": medida["riesgo"],
        "mejora": "Que el farol cuelgue de una viga y se balancee: explica solo por qué se mueve una casilla.",
        "coste": "pequeño", "recomendacion": "aceptar"}}
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-19", "autor": "Claude", "titulo": "Bosque 02: el farol detrás de la ventana", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Rediseño de Pablo del 19/12: ventana en el muro de delante, farol al fondo. Plano de arriba en casillas, el norte arriba; la J es dónde ponerse. Tecla J: fotos del juego.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST)


if __name__ == "__main__":
    main(json.load(open(sys.argv[1], encoding="utf-8")))
