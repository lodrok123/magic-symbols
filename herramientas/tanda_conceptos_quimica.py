# -*- coding: utf-8 -*-
"""Tanda de conceptos «quimica_2212»: once puzles que se apoyan en la química del entorno (docs/QUIMICA_ENTORNO_2026-12-21.md).

Pablo (chat, 22/12): «Se queda. Diseña integraciones acordes y mejora puzzles existentes con este enfoque.»
El plano de cada lámina sale de la plantilla del catálogo (`qe_*.txt`): si se cambia la plantilla, basta volver a ejecutar esto.
Genera docs/conceptos/quimica_2212: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json ni juego/.
    python herramientas/tanda_conceptos_quimica.py
Abrir: tools\\revisar_conceptos_quimica.cmd
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_criba_2112 as criba  # noqa: E402  (sus símbolos: barril, roca, peso, muro agrietado…)

base = criba.base
DEST = os.path.join(base.RAIZ, "docs", "conceptos", "quimica_2212")
CATALOGO = os.path.join(base.RAIZ, "herramientas", "generador_mapas", "catalogo")
SUELO = criba.SUELO
A, B, C = criba.A_COL, criba.B_COL, criba.C_COL

base.CASILLAS.update({
    "t": ((120, 190, 90), "seta", "seta venenosa: echa una nube cada 10 s"),
    "d": ((120, 150, 160), "gota", "gotera: moja lo que tiene delante"),
    "y": ((178, 120, 66), "tocon", "tronco con resina: arde mucho rato"),
    "Y": (SUELO, "jarron", "jarrón"),
    "T": (SUELO, "tinaja", "tinaja de agua"),
    "L": (SUELO, "pretil", "pretil: para los hechizos; lo lanzado pasa"),
})
_simbolo_antes = base.simbolo


def simbolo(d, cx, cy, s, t):
    r, tinta = t * 0.32, base.TINTA
    if s == "seta":
        d.ellipse([cx - r * 1.2, cy - r, cx + r * 1.2, cy + r * 0.3], fill=(96, 170, 70), outline=tinta, width=2)
        d.rectangle([cx - r * 0.3, cy + r * 0.2, cx + r * 0.3, cy + r], fill=(226, 222, 200), outline=tinta)
    elif s == "gota":
        d.polygon([(cx, cy - r * 1.1), (cx - r * 0.7, cy + r * 0.2), (cx + r * 0.7, cy + r * 0.2)], fill=(90, 160, 220))
        d.ellipse([cx - r * 0.72, cy - r * 0.35, cx + r * 0.72, cy + r], fill=(90, 160, 220))
    elif s == "tocon":
        d.ellipse([cx - r, cy - r * 0.8, cx + r, cy + r * 0.8], fill=(150, 104, 60), outline=tinta, width=2)
        d.ellipse([cx - r * 0.45, cy - r * 0.35, cx + r * 0.45, cy + r * 0.35], fill=(236, 156, 52))
    elif s in ("jarron", "tinaja"):
        d.ellipse([cx - r * 0.8, cy - r * 0.7, cx + r * 0.8, cy + r], fill=(196, 110, 60) if s == "jarron" else (70, 120, 190), outline=tinta, width=2)
        d.rectangle([cx - r * 0.45, cy - r * 1.1, cx + r * 0.45, cy - r * 0.6], fill=(150, 80, 44) if s == "jarron" else (120, 170, 220), outline=tinta)
    elif s == "pretil":
        d.rectangle([cx - t * 0.5, cy + t * 0.12, cx + t * 0.5, cy + t * 0.34], fill=(150, 144, 134), outline=tinta, width=2)
    else:
        _simbolo_antes(d, cx, cy, s, t)


base.simbolo = simbolo

## tipo de pieza de la plantilla -> letra de la lámina
PIEZA = {"cofre": "C", "muro": "M", "barril": "q", "trampa_dragon": "d", "roca_empujable": "o", "cuerda": "c", "puerta": "P", "colgante": "Q",
         "respiradero": "t", "seto": "r", "tronco_resina": "y", "jarron": "Y", "tinaja_fragil": "T", "decorado": "n", "pretil": "L"}


def plano_de(pid):
    """Las filas de la plantilla con sus piezas puestas encima, y la jugadora en la fila de abajo."""
    filas, piezas = [], []
    with open(os.path.join(CATALOGO, pid + ".txt"), encoding="utf-8") as f:
        for l in f.read().split("\n"):
            m = re.match(r"; pieza \S+ (\S+) (\d+) (\d+)", l)
            if m:
                piezas.append(("pretil" if "pretil=si" in l else m.group(1), int(m.group(2)), int(m.group(3))))
            elif l and not l.startswith(";"):
                filas.append([{"z": "r"}.get(c, c) for c in l])
    for tipo, x, y in piezas:
        filas[y][x] = PIEZA[tipo]
    filas[-1][len(filas[-1]) // 2] = "J"
    return ["".join(f) for f in filas]


def partir(texto, ancho=44):
    lineas, l = [], ""
    for p in texto.split():
        if len(l) + len(p) + 1 > ancho:
            lineas.append(l)
            l = p
        else:
            l = (l + " " + p).strip()
    return lineas + [l]


# id, título, nivel, glifos, qué se ve, soluciones [(nombre, texto, flecha)], de dónde sale, qué enseña, riesgo
PUZLES = [
    ("qe_aliento_seta", "1 · El aliento de la seta", "Cueva de Terra Fina", "Fuego con flecha, haz, muro y pulso. Dos huecos.",
     "La soga de la reja cuelga tras una esquina, sin tiro. En el pasillo, una seta echa su nube cada 10 s; crece y llega a la soga.",
     [("Una chispa a tiempo", "Esperar a que la nube crezca y prenderla con una flecha: el gas quema la soga.", ((8, 6.6), (8, 1.6))),
      ("Colarse", "Pasar entre dos bocanadas y tocar la soga.", ((8.6, 4), (7.1, 1.1))), ("El haz", "Como la flecha, con el haz.", None)],
     "Nuevo.", "El gas lleva el fuego a donde no se puede apuntar.", "Que no se vea que la nube alcanza la soga: hay que mirar si el borde de la nube se lee con la cámara del juego."),
    ("qe_galeria_cortada", "2 · La galería cortada", "Cueva de Terra Fina", "Fuego con flecha, haz, muro y pulso. Dos huecos.",
     "Una mecha de raíces va hacia el barril, pero le falta un tramo. En el hueco hay una seta venenosa.",
     [("Un solo fuego", "Encender la mecha para que llegue cuando la nube tapa el hueco: el gas pasa el fuego al otro lado.", ((2, 5), (5.4, 5))),
      ("Dos fuegos", "Quemar el primer tramo, entrar y encender el segundo.", ((8, 5.6), (8, 2.6))), ("El haz", "Para cualquiera de los dos tramos.", None)],
     "Mejora `tf_galeria_minera`: ahora la mecha tiene un corte y hay que mirar el ritmo de la seta.", "Una mecha rota se arregla con gas.",
     "Si se quema solo el primer tramo sigue habiendo salida (entrar a encender el segundo), así que no se puede quedar sin solución."),
    ("qe_pasillo_setas", "3 · Una sola chispa", "Cueva de Terra Fina", "Fuego con flecha o haz. Un hueco.",
     "Un pasillo con dos setas venenosas y el cofre al fondo. Cruzar con las nubes hace daño.",
     [("Una a una", "Quemar cada nube con su flecha y pasar.", ((3, 6.4), (3, 4.5))),
      ("De una vez", "Esperar a que las dos nubes se toquen: una chispa quema las dos.", ((3.3, 6.4), (3.3, 2.5)))],
     "Mejora `setas_veneno`: premia mirar antes de disparar.", "El gas que arde prende el gas que toca.", "Es fácil a propósito: va bien como primera lección, antes de los otros dos."),
    ("qe_barril_goteras", "4 · El barril empapado", "Cueva de Terra Fina", "Fuego con flecha. Un hueco.",
     "El barril y el muro agrietado de siempre, pero una gotera lo moja cada 5 s.",
     [("Dos fuegos", "El primero lo seca y el segundo lo enciende, entre gota y gota.", ((5, 6.4), (5, 3.6))),
      ("Cortar el agua", "Quemar la cuerda de la gotera y esperar a que se seque.", ((8, 6), (8, 3.6))),
      ("Tapar el chorro", "Empujar la roca hasta ponerla delante.", ((2, 5.4), (2, 3.4)))],
     "Mejora `barril_muro`, que se pasaba con una flecha sin pensar.", "Lo mojado hay que secarlo antes de que arda.", "El ritmo de la gotera deja unos 5 s: si se hace corto jugando, se alarga con un número."),
    ("qe_mecha_gotera", "5 · La mecha bajo la gotera", "Bosque 02", "Fuego con flecha, haz, muro, pulso, rebote y buscar.",
     "Una mecha de setos llega hasta el barril. Una fuente la moja por el medio y el fuego se para ahí.",
     [("Cortar el agua", "Quemar la cuerda de la fuente, esperar a que seque y encender la mecha.", ((8, 7.6), (8, 5.5))),
      ("Saltarse lo mojado", "El haz prende lo que hay al otro lado del tramo mojado.", ((9, 3.2), (5, 3.2))),
      ("Secarlo", "Quemar el primer tramo, acercarse y dar dos fuegos seguidos al seto mojado.", ((8, 2.8), (6.4, 2.8)))],
     "Nuevo.", "Lo mojado es un cortafuegos; tres formas de vencerlo.", "Hay que encender cuando el chorro no cae: si coincide, se apaga y se vuelve a intentar."),
    ("qe_polvora_ventana", "6 · Pólvora tras la ventana", "Bosque 01", "Fuego con flecha, haz, muro, pulso y rebote.",
     "Una ruina sin puerta. Por la ventana se ven un seto, un barril y la soga que sujeta la reja del cofre.",
     [("La cadena", "Flecha al seto: prende el barril y la explosión quema la soga.", ((8, 6.6), (8, 1.6))),
      ("Directo al barril", "En diagonal por la ventana.", ((9, 5.6), (7.3, 1.5))), ("El haz", "Por la ventana, al seto.", None)],
     "Nuevo.", "La explosión también quema: seto, barril, soga.", "Es de los sencillos: sirve para presentar la reacción en cadena en el primer bosque."),
    ("qe_jarron_orilla", "7 · La resina a la otra orilla", "Bosque 02", "Fuego con flecha, haz, muro, pulso, rebote y buscar.",
     "La soga de la reja está al otro lado del agua, junto a unos setos. Un pretil de piedra cierra la orilla: la flecha y el haz chocan en él. Hay un jarrón de resina y otro vacío.",
     [("Resina", "Lanzar el jarrón de resina a los setos.", ((7, 5), (7, 1.5))),
      ("Brasas", "Tocar con fuego el jarrón vacío, que se llena de brasas, y lanzarlo.", ((6, 5), (6, 1.5)))],
     "Mejora `lf_jarron_une_llamas`: el pretil corta la flecha y el haz, y el jarrón tiene sentido.", "El fuego se puede llevar dentro de algo, y lo que se lanza pasa por encima de lo que para un hechizo.",
     "Que se entienda que por encima del pretil sí se puede lanzar: mide la mitad que un muro."),
    ("qe_zarzas_resina", "8 · Las zarzas que se tapan", "Bosque 03", "Fuego con haz, muro, pulso, rebote, buscar y suelo. Sin flecha.",
     "Dos zarzas a los lados de una esquina. Quemar una no vale: vuelve a crecer. Entre las dos, un tronco con resina.",
     [("La resina", "El haz a través de la primera zarza hasta el tronco, que arde de sobra y prende la segunda.", ((3, 5.4), (3, 2.4))),
      ("Las dos a la vez", "Haz a la segunda por encima del murete y toque a la primera enseguida.", ((4, 5.4), (4, 2.4))), ("Un solo hechizo", "Haz con pulso a la primera, tras el haz a la segunda.", None)],
     "Nuevo.", "La resina arde mucho más que una zarza: es la que guarda el fuego.", "La zarza que rebrota tiene que verse volver, para que se entienda que faltaba la otra."),
    ("qe_muro_rojo", "9 · El muro al rojo", "Gondemunde", "Fuego y agua, sin tierra todavía.",
     "Un muro agrietado, una tinaja de agua a su lado y una gotera que apunta al muro, tapada por una roca.",
     [("La gotera", "Apartar la roca, calentar el muro y dejar que el agua lo parta.", ((2, 2), (2, 4.4))),
      ("La tinaja", "Calentar el muro y romper la tinaja.", ((5, 6.6), (5, 4.6))), ("Agua propia", "Fuego y enseguida agua.", ((3.5, 3.2), (5.5, 3.2)))],
     "Mejora `choque_termico`: el agua puede ser tuya, de la tinaja o de la fuente.", "Caliente y luego agua: el muro se parte.", "Son tres aguas para una idea; si parece demasiado regalado, se quita la tinaja."),
    ("qe_polvorin", "10 · El polvorín", "Gondemunde", "Fuego y agua, sin tierra todavía.",
     "Un barril junto al muro del cofre. Pero de él sale una fila de barriles y zarzas que acaba en otro barril, pegado al cofre.",
     [("Cortar la cadena", "Mojar el barril del medio y encender el del muro.", ((4, 6.6), (4, 3.6))),
      ("Sin pólvora", "Calentar el muro y echarle agua.", ((2, 6.6), (2, 3.6)))],
     "Nuevo.", "Antes de encender, mirar a dónde llega el fuego.", "Si explota el barril del cofre, el cofre revienta y se pierde el premio hasta volver a entrar en el nivel."),
    ("qe_mecha_tres", "11 · La mecha de dos puntas", "Gondemunde", "Fuego y agua, sin tierra todavía.",
     "Una mecha de zarzas con dos ramas: una quema la soga que abre la reja, la otra llega al barril pegado al cofre.",
     [("Mojar la rama", "Agua en la mecha, en el lado del barril, y encender el otro.", ((5, 6.6), (5, 4.6))),
      ("Mojar el barril", "Con la madera empapada, la llama no lo enciende.", ((7, 6.6), (7, 2.6)))],
     "Mejora `lf_mecha_bifurcada`: ahora mojar el barril también vale, porque lo mojado no arde.", "Decidir por dónde no debe pasar el fuego.",
     "Lo mojado dura 12 s: si se tarda, la mecha se seca y hay que volver a mojar. Si explota el barril, el cofre revienta y se pierde el premio."),
]


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    for pid, titulo, nivel, glifos, se_ve, sols, sale, ensena, riesgo in PUZLES:
        textos = [("Glifos aquí", partir(glifos)), ("Qué se ve", partir(se_ve))]
        flechas, notas = [], []
        for letra, col, (nombre, texto, fl) in zip("ABC", (A, B, C), sols):
            textos.append(("%s · %s" % (letra, nombre), partir(texto)))
            notas.append((col, "%s · %s" % (letra, nombre)))
            if fl:
                flechas.append((fl[0], fl[1], col))
        base.lamina(titulo, plano_de(pid), textos, flechas, notas).save(os.path.join(DEST, pid + ".jpg"), quality=90)
        conceptos.append({"id": pid, "titulo": titulo, "nivel": nivel, "sala": 0, "receta": sale, "objetivo": ensena, "antes": se_ve,
                          "solucion": " ".join("%s: %s" % (n, t) for n, t, _f in sols),
                          "reutilizacion_y_trabajo_pendiente": "Nada: montado y medido. Plantilla `%s` del catálogo." % pid})
        analisis[pid] = {"existe": "Todo. Está montado con piezas del juego y cada solución está medida en el motor.", "falta": "Que Pablo lo juegue.",
                         "riesgo": riesgo, "mejora": sale, "coste": "hecho", "recomendacion": "aceptar"}
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-22", "autor": "Claude", "titulo": "Puzles con la química del entorno", "juego": True,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Los once están montados y medidos. Con la tecla J se ven las fotos del juego; para jugarlos, tools\\probar_quimica_puzles.cmd. "
                           "Plano de arriba en casillas, el norte arriba.", "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
