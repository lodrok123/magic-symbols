# -*- coding: utf-8 -*-
"""Tanda de conceptos «criba_2112»: rediseños que salen de la criba de puzles del 21/12/2026.

Pablo (chat, 21/12): buscar los puzles flojos; un puzle vale si tiene varias soluciones, si pide diseñar el hechizo y si admite
soluciones creativas; fuera lo que no sea lógico a simple vista o no se comporte como algo del mundo, y sin repetir glifo.
Veredicto de los demás puzles: docs/REVISION_PUZLES_2026-12-21.md. Usa el dibujo de tanda_conceptos_terrafina.py.
Genera docs/conceptos/criba_2112: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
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
    "r": ((150, 112, 66), "", "raíz tirante (arde)"),
    "U": ((92, 70, 52), "", "árbol seco inclinado al arroyo"),
    "j": (SUELO, "j", "jabalí"),
    "D": ((128, 122, 112), "D", "dragón de piedra, con una losa colgada encima"),
    "=": ((236, 170, 128), "", "chorro de fuego"),
    "c": (SUELO, "cuerda", "poste con la cuerda de la losa"),
    "i": ((178, 132, 84), "estacas", "estacas de madera"),
    "A": ((70, 120, 180), "", "cisterna llena"),
    "g": ((112, 76, 46), "", "compuerta atada con una soga"),
    "w": ((90, 140, 190), "tabla", "pozo con una plataforma que flota"),
    "+": ((186, 170, 140), "", "cornisa alta"),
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


# ------------------------------------------------------------------------------------------------ 1 · vagoneta de leña
puzle("vagoneta_lena", "1 · La vagoneta de leña", "Cueva de Terra Fina",
      ["######P####",
       "######W####",
       "#.....l...#",
       "#....Fl...#",
       "#.vllll...#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Qué se ve", ["Una barricada de troncos gordos y, en la vía,", "una vagoneta cargada de leña."]),
       ("A · Tren de fuego", ["Prender la leña y empujar: llega ardiendo", "y prende la barricada."]),
       ("B · Sin tinta", ["Empujarla sin más: al pasar junto al", "brasero, la leña se enciende sola."]),
       ("C · Sin vagoneta", ["Haz sostenido contra los troncos: el fuego", "seguido sí los prende."]),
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
puzle("estacas_madera", "2 · Las estacas de madera", "Cueva de Terra Fina",
      ["####..####",
       "####ii####",
       "####ii####",
       "####ii####",
       "#........#",
       "#..o.....#",
       "#....J...#",
       "####.#####"],
      [("Qué se ve", ["Un pasillo cerrado con estacas afiladas de", "madera. Son madera: arden."]),
       ("A · Haz", ["Pegada a la primera, el haz recorre el", "pasillo y abre una columna entera."]),
       ("B · Muro", ["El muro de 2 abre las dos columnas, fila a", "fila. Más tinta y paso más ancho."]),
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
puzle("saco_y_roca", "3 · Los sacos y la cesta", "Bosque 02",
      ["#####P#####",
       "#.........#",
       "#.s.....b.#",
       "#kk.......#",
       "#s.k...o..#",
       "#..k..o...#",
       "#....J....#",
       "#####.#####"],
      [("Qué se ve", ["Una balanza: dos sacos de arena pesan más", "que la cesta. Si la cesta baja, la reja sube."]),
       ("A · Sumar peso", ["Las dos rocas a la cesta."]),
       ("B · Quitar peso", ["Quemar los dos sacos: la arena cae. El de", "detrás de la ruina pide rebote o rodear."]),
       ("C · Mezclar", ["Una roca y un saco."]),
       ("La regla", ["Hacen falta dos jugadas, las que quieras."]),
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
puzle("arbol_raices", "4 · El árbol que sujetan las raíces", "Bosque 02",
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
      [("Qué se ve", ["Un árbol seco vencido hacia el arroyo. Dos", "raíces tirantes lo aguantan en esta orilla."]),
       ("A · Una y otra", ["Una flecha a cada raíz. Al soltar la segunda,", "el árbol cae y hace de puente."]),
       ("B · Las dos de una", ["El haz desde un lado: las raíces están en", "la misma línea."]),
       ("C · Que lo haga el jabalí", ["Ponerse delante del árbol y apartarse: la", "embestida lo tumba."]),
       ("Idea tuya", ["«Puedes poner un tronco con raíces que lo", "bloquean» (Pablo, sobre el puente de cuerda)."])],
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

# ------------------------------------------------------------------------------------------------ 5 · dragón
puzle("dragon_losa", "5 · El dragón y la losa colgada", "Bosque 03",
      ["#####P#####",
       "#####.#####",
       "#####..####",
       "D=====o.c.#",
       "#.......kk#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Qué se ve", ["El chorro cierra el paso. Sobre la boca", "cuelga una losa; su cuerda acaba en un", "poste, y una roca lo protege del fuego."]),
       ("A · Tapar", ["Empujar la roca hacia el dragón: el chorro", "se corta antes del paso."]),
       ("B · Que se tape él", ["Apartar la roca: el chorro quema la cuerda", "y la losa le cae encima de la boca."]),
       ("C · A la sombra", ["Detrás de la roca no llega el fuego: desde", "allí se quema la cuerda. O con un rebote."]),
       ("La gracia", ["La misma roca sirve para dos cosas", "opuestas."])],
      [((5.8, 3), (4, 3), A_COL), ((6, 2.8), (6, 2), B_COL), ((7, 3), (7.8, 3), C_COL)],
      [(A_COL, "A · roca hacia la boca"), (B_COL, "B · roca fuera de la línea"), (C_COL, "C · quemar la cuerda")],
      "Sustituye a `dragon_brasero`, donde encender un brasero apaga un dragón.",
      "Usar el peligro como herramienta.",
      "Una cabeza de dragón de piedra echa fuego por un pasillo que hay que cruzar. En la línea del chorro, una roca y, detrás, un poste.",
      "Tapar el chorro con la roca, quitarla para que él mismo queme la cuerda, o quemar la cuerda a la sombra de la roca.",
      "Qué falta: la losa colgada que cae y tapa la boca.",
      {"existe": "El chorro ya quema cuerdas y setos y ya se tapa con una roca (roca_tapa_chorro). La cuerda que suelta algo al romperse también.",
       "falta": "La losa sobre la boca del dragón.",
       "riesgo": "La cuerda tiene que verse entera, del poste a la losa, a lo largo del pasillo. Si no, la solución B parece casualidad.",
       "mejora": "Una marca de hollín en la roca, del lado del dragón: dice que el fuego llega hasta ahí.",
       "coste": "medio", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 6 · globo
puzle("globo_cabana", "6 · El globo del guardabosques", "Bosque 03",
      ["#####P####",
       "#........#",
       "#.s.s....#",
       "#..G.....#",
       "#........#",
       "#........#",
       "#....J...#",
       "#####.####"],
      [("Qué se ve", ["Un globo de lona sobre su hogar, con dos", "sacos de lastre. Una cuerda lo ata a la reja."]),
       ("A · Un soplo y correr", ["Haz al hogar: el globo se hincha y sube. Al", "soltar baja despacio: da tiempo a cruzar."]),
       ("B · Dejarlo calentando", ["Fuego + suelo en el hogar: aguanta arriba", "mientras duran las brasas."]),
       ("C · Soltar lastre", ["Quemar las cuerdas de los dos sacos. Más", "ligero, sube del todo con una sola flecha."]),
       ("Lo que enseña fallar", ["Con el lastre puesto, una flecha da un", "saltito: la reja se levanta un palmo y cae."])],
      [((3.1, 6), (3.1, 3.4), A_COL), ((1.4, 3.2), (2.7, 3.2), B_COL), ((2, 5.4), (2, 2.3), C_COL), ((4, 5.4), (4, 2.3), C_COL)],
      [(A_COL, "A · haz sostenido al hogar"), (B_COL, "B · suelo en el hogar"), (C_COL, "C · quemar los sacos de lastre")],
      "Objeto nuevo. Ocupa el sitio de `cofre_balsa` en el Bosque 03, que allí solo se resuelve quemando un tapón de hielo.",
      "Un solo objeto que responde distinto a cada glifo: golpe, calor seguido o fuego que se queda.",
      "Patio de la cabaña. Un globo de lona encerada sobre un hogar bajo, con dos sacos de arena; una cuerda va del globo a la reja.",
      "Calentar con el haz y correr, dejar suelo de fuego en el hogar, o quitarle el lastre y darle un solo golpe de calor.",
      "Qué falta: el globo, que sube según el calor y el lastre, baja despacio y tira de la reja.",
      {"existe": "Cuerda con polea que levanta rejas, cuerdas que se queman, brasero y hogar, calor que se acumula con el haz.",
       "falta": "La pieza globo entera (modelo, subida, bajada); el saco es el mismo del puzle 3. Se parece a «El sequeiro de las castañas» de la tanda del Bosque 03: montar uno de los dos.",
       "riesgo": "«¿Por qué no arde la lona?» Se resuelve con lona oscura encerada y el hogar de piedra debajo: el blanco es el hogar. Falta medir que el suelo de fuego dure lo bastante.",
       "mejora": "Ver el globo hincharse con luz por dentro. Sin lastre puede quedarse arriba: al volver, dice que pasaste.",
       "coste": "grande", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 7 · torre
puzle("torre_llena", "7 · La torre que se llena como quieras", "Gondemunde",
      ["####AA#####",
       "####gg#####",
       "#...ww+++P#",
       "#...ww....#",
       "#.........#",
       "#......o..#",
       "#....J..o.#",
       "#####.#####"],
      [("Qué se ve", ["Un pozo con una plataforma que flota. La", "salida está en la cornisa: hay que subir."]),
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
    for p in PUZLES:
        base.lamina(p["titulo"], p["filas"], p["textos"], p["flechas"], p["notas"]).save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": p["nivel"], "sala": 0, "receta": p["receta"],
                          "objetivo": p["objetivo"], "antes": p["antes"], "solucion": p["solucion"],
                          "reutilizacion_y_trabajo_pendiente": p["falta"]})
        analisis[p["id"]] = p["an"]
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-21", "autor": "Claude", "titulo": "Criba del 21/12: siete rediseños con varias soluciones", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Cada puzle tiene tres soluciones con hechizos o ideas distintas, y las piezas se comportan como en el mundo real. Plano de arriba "
                           "en casillas, el norte arriba; esquema, no el aspecto final. Nada montado ni medido todavía.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
