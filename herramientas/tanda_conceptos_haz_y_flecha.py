# -*- coding: utf-8 -*-
"""Tanda de conceptos «haz_y_flecha» (18/12/2026): puzles que enseñan «la flecha golpea, el haz calienta».

Decisiones de Pablo del 18/12 (DIARIO): «la flecha golpea, el haz calienta» y «Sí, que caliente» (el haz mide 2 o 4 casillas y sostenerlo ya
no lo alarga: calienta lo que toca, `Lanzador3D._calentar_tocados`). Propuesta: docs/PROPUESTA_USOS_FORMAS_2026-12-18.md, sección «Haz o flecha».
Incluye «La fila que se apaga» rehecha (desde el commit ede018cca no se puede pasar). Solo fuego, como la demo.
Usa las láminas de la tanda de Terra Fina (`tanda_conceptos_terrafina.py`). Genera docs/conceptos/haz_y_flecha:
conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_haz_y_flecha.py
Abrir: tools\\revisar_conceptos_haz_y_flecha.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (láminas, leyenda y colores)

from PIL import Image, ImageDraw  # noqa: E402

RAIZ = base.RAIZ
DEST = os.path.join(RAIZ, "docs", "conceptos", "haz_y_flecha")
NIVEL = "Cueva de Terra Fina y Bosque 01/02 (solo fuego)"

# Casillas de esta tanda, además de las de la cueva. Letras sueltas = piezas nuevas o sin dibujo propio en la lámina.
base.CASILLAS.update({
    "A": ((214, 204, 184), "brasero", "antorcha que se apaga sola"),
    "K": ((214, 204, 184), "T", "tótem: cuenta las encendidas"),
    "w": ((214, 170, 96), "W", "sello de CERA: cede con calor seguido"),
    "g": ((214, 204, 184), "G", "campana en su pórtico: suena con un golpe"),
    "M": ((214, 204, 184), "M", "mazo colgado (piedra con amarre de cuerda)"),
    "a": ((150, 128, 108), "", "muro agrietado (se rompe de un golpe)"),
    "L": ((198, 190, 160), "", "placa de peso"),
    "e": ((214, 204, 184), "E", "goblin con ESCUDO DE MADERA"),
    "s": ((214, 204, 184), "s", "limo (sin escudo)"),
    "Q": ((214, 204, 184), "Q", "arquero goblin"),
    ",": ((176, 196, 150), "", "hierba"),
})

ROJO, NARANJA, MORADO, AZUL = (196, 70, 52), (226, 92, 40), (150, 70, 120), (82, 150, 220)

PUZLES = []


def puzle(pid, titulo, filas, textos, flechas, notas, receta, objetivo, antes, solucion, falta, an):
    PUZLES.append(dict(id=pid, titulo=titulo, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta,
                       objetivo=objetivo, antes=antes, solucion=solucion, falta=falta, an=an))


# 1 ---------------------------------------------------------------------------------------------------------------------------
puzle("fila_que_se_apaga", "1 · La fila que se apaga, rehecha (haz: muchas a la vez)",
      ["############",
       "#.JAAAA..K.#",
       "#..........#",
       "#..........#",
       "#####..#####"],
      [("Qué pide", ["El HAZ: cuatro antorchas de pared en", "fila que se apagan a 1 s de prender.", "El tótem quiere las cuatro a la vez."]),
       ("Con flecha no", ["Entre flecha y flecha pasa más de 1 s:", "la primera se apaga antes de la segunda."]),
       ("Solución", ["Fuego + haz de dos rayas (4 casillas)", "desde la punta de la fila. Sin sostener."]),
       ("Por qué cambia", ["La de antes (8 antorchas) solo salía con", "el haz que crecía hasta 10: desde el 18/12", "no se puede pasar."])],
      [((2, 1), (6, 1), ROJO)], [(ROJO, "fuego + haz (2 rayas, 4 casillas)")],
      "`haz_fila_braseros` (a cambiar, en CuevaTerrafinaPrototipo01): 4 antorchas `brasero … dura=1 modelo=pared` en vez de 8 con `dura=3`.",
      "Que el examen del haz de la cueva vuelva a poder pasarse con el haz de 4 casillas, y que siga sin salir con flechas.",
      "La galería de la fila, con cuatro antorchas de pared seguidas y el tótem al final.",
      "Fuego + haz de dos rayas desde la punta: prende las cuatro a la vez; el tótem abre el paso.",
      "Qué falta: cambiar la plantilla y sus `; prueba` (la de las flechas rápidas con 4 antorchas y `dura=1`).",
      {"existe": "La plantilla `haz_fila_braseros` con sus pruebas, antorchas `modelo=pared` con `dura=`, tótem `contador`; ya está en el prototipo de la cueva.",
       "falta": "Cambiar 8 → 4 antorchas y `dura` 3 → 1, y rehacer las pruebas.",
       "riesgo": "Se parece mucho a «Las cuatro antorchas del tronco» del Bosque 01 (4 antorchas, `dura=2`). Si las dos salen en la demo, la del bosque sobra o pide otra cosa.",
       "mejora": "Que la antorcha que se apaga suelte un chisporroteo: se oye que hay prisa.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# 2 ---------------------------------------------------------------------------------------------------------------------------
puzle("sello_de_cera", "2 · La puerta sellada con cera (haz: calor seguido)",
      ["#####P#####",
       "#####w#####",
       "#.........#",
       "#....J....#",
       "#.F.....F.#",
       "#####.#####"],
      [("Qué pide", ["El CALOR del haz: una puerta tapada por", "un sello de cera. Solo cede si el haz la", "toca 1,5 s seguidos (se ve una barra)."]),
       ("Con flecha no", ["La flecha la chamusca: la barra sube un", "poco y vuelve a bajar. No hay golpe que", "la abra."]),
       ("Solución", ["Fuego + haz de una raya pegada al sello y", "MANTENER la tecla hasta que gotea y cae."]),
       ("Qué enseña", ["Que mantener el haz sirve: no lo alarga,", "calienta. Primera pieza «de calor»."])],
      [((5, 3), (5, 1.6), ROJO)], [(ROJO, "fuego + haz sostenido (calienta)")],
      "Pieza NUEVA `sello_cera` (objetos/): tapa una puerta o un paso; tiene `calentar(segundos, elemento)` y cede con `calor=1.5` segundos seguidos de fuego.",
      "Enseñar que el haz sostenido calienta, con una pieza que se lee por su material (cera = calor).",
      "Una sala pequeña con una puerta cegada por un tapón de cera amarillenta; dos braseros encendidos a los lados dan la pista del fuego.",
      "Fuego + haz pegado al sello y mantener la tecla 1,5 s: la cera gotea, se funde y la puerta queda libre.",
      "Qué falta: la pieza `sello_cera` (modelo de Meshy o primitivas, barra de calor y goteo) y su plantilla.",
      {"existe": "El gancho `calentar(segundos, elemento)` que llama el haz sostenido en cada paso (commit ede018cca), puertas de puzle, braseros de pista.",
       "falta": "La pieza entera: modelo, la barra que se llena y se vacía sola, el goteo y que bloquee el paso hasta fundirse.",
       "riesgo": "Si la barra no se ve, mantener la tecla parece que no hace nada. Y que el calor se pierda poco a poco (no de golpe) al soltar: si no, castiga demasiado.",
       "mejora": "Que la cera brille más naranja a medida que se calienta; al soltar, se apaga despacio.",
       "coste": "medio", "recomendacion": "aceptar"})

# 3 ---------------------------------------------------------------------------------------------------------------------------
puzle("mazo_golpear_o_quemar", "3 · El mazo colgado: golpearlo o quemarlo",
      ["#############",
       "#....#a#....#",
       "#....#M#..C.#",
       "#.....L.....#",
       "#...........#",
       "#.....J.....#",
       "######.######"],
      [("Qué pide", ["Elegir forma con la misma pieza. Un mazo", "de piedra cuelga de una cuerda entre un", "muro agrietado (atrás) y una placa."]),
       ("Flecha = golpe", ["La flecha lo BALANCEA: al volver golpea el", "muro agrietado y lo rompe (paso al norte)."]),
       ("Haz = calor", ["El haz sostenido QUEMA LA CUERDA: el mazo", "cae sobre la placa y aparece el cofre."]),
       ("Lo que se aprende", ["Golpe y calor dan cosas distintas. Las dos", "valen; cada una abre un premio."])],
      [((3, 4), (5.5, 2.4), MORADO), ((6, 5), (6, 2.6), ROJO)], [(MORADO, "fuego + flecha: lo balancea"), (ROJO, "fuego + haz sostenido: quema el amarre")],
      "`MazoColgado3D` (aceptado, tanda fisica_totk) con un cambio de regla: CUALQUIER flecha lo balancea (hoy solo tierra o viento) y el FUEGO solo quema el amarre si lo calienta un haz sostenido (hoy cualquier fuego).",
      "Que la misma pieza responda distinto al golpe y al calor: la diferencia entre flecha y haz se ve en un solo sitio.",
      "Un pórtico con un mazo de piedra colgado de una cuerda; detrás, un muro agrietado; debajo, una placa.",
      "Flecha de fuego: el mazo se balancea y rompe el muro (paso). Haz sostenido: la cuerda arde, el mazo cae en la placa (cofre). Se pueden hacer las dos en ese orden.",
      "Qué falta: cambiar la regla del mazo (golpe = cualquier flecha; amarre = calor seguido) y la plantilla.",
      {"existe": "`MazoColgado3D` (péndulo con tope, golpea la casilla vecina al tope, amarre que arde, peso sobre placa), `muro_agrietado_3d`, placas de peso.",
       "falta": "Cambiar quién lo balancea y quién quema el amarre; el `calentar` del mazo; la plantilla.",
       "riesgo": "Si se quema primero el amarre, el muro ya no se rompe: el orden importa. O el muro se puede romper de otra forma, o el cofre de la placa es lo secundario.",
       "mejora": "Que la cuerda humee y se ponga negra mientras el haz la calienta: se ve que va a ceder.",
       "coste": "medio", "recomendacion": "aceptar"})

# 4 ---------------------------------------------------------------------------------------------------------------------------
puzle("campana_del_barranco", "4 · La campana al otro lado del barranco (flecha: lejos)",
      ["###############",
       "#.....g.......#",
       "#.............#",
       "#_____________#",
       "#_____________#",
       "#.............#",
       "#......J......#",
       "#######P#######"],
      [("Qué pide", ["La FLECHA: una campana en su pórtico al", "otro lado de un barranco, a 5 casillas.", "Al sonar, abre la reja."]),
       ("Con haz no", ["El haz llega a 4 casillas: se queda en", "el barranco. Y aunque llegara, calienta:", "no la hace sonar."]),
       ("Solución", ["Fuego + flecha desde el borde."]),
       ("OJO: medida", ["Hoy la flecha con 3 huecos llega a 3", "casillas (menos que el haz). Pide la", "FLECHA MÁS LARGA: ver la lámina 7."])],
      [((7, 6), (6.12, 1.6), MORADO)], [(MORADO, "fuego + flecha (golpe, lejos)")],
      "Pulsador `modo=magia` (el pórtico con campana, `pulsador_3d.gd`) al otro lado de una sima `_` de dos casillas; reja que abre.",
      "Que la flecha sea la de lejos: el haz corto no llega y además no golpea.",
      "Un barranco que corta la sala; al otro lado, un pórtico con una campana colgada.",
      "Fuego + flecha a la campana: suena, se balancea y se abre la reja.",
      "Qué falta: alargar la flecha (lámina 7) y que la campana NO suene con el haz (que golpee solo lo que viaja).",
      {"existe": "El pulsador de magia con su campana que se balancea (en todos los biomas desde el 13/12), simas, rejas.",
       "falta": "Que el haz no lo active (hoy cualquier magia vale) y la flecha más larga.",
       "riesgo": "Si la flecha no se alarga, la sala pide 5 glifos y la página tiene 3. Depende de la lámina 7.",
       "mejora": "Que la campana tiemble con el haz (calor) pero no suene: se ve que falta un golpe.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# 5 ---------------------------------------------------------------------------------------------------------------------------
puzle("escudo_de_madera", "5 · El goblin del escudo de madera (combate)",
      ["#############",
       "#...........#",
       "#...e.......#",
       "#........s..#",
       "#...........#",
       "#.....J.....#",
       "######.######"],
      [("Qué pide", ["En combate: un guerrero goblin con", "escudo de madera que para las flechas", "de frente; y un limo suelto."]),
       ("Flecha", ["Para el limo, lejos y a la carrera. Al", "goblin no le hace nada de frente."]),
       ("Haz", ["De cerca: en 1 s quema el escudo (se", "agrieta y cae). Mientras, te quedas", "quieta: ojo con el limo."]),
       ("Lo que se aprende", ["Haz = cerca y plantada; flecha = lejos", "y moviéndote. Hay que elegir el momento."])],
      [((6, 5), (4.35, 2.55), ROJO), ((6, 5), (8.55, 3.3), MORADO)], [(ROJO, "fuego + haz: quema el escudo"), (MORADO, "fuego + flecha: al limo")],
      "Goblin guerrero con escudo (`escudo_3d.gd`) con escudo de MADERA: para las flechas de frente y arde con `calentar` (1 s de haz de fuego).",
      "Que el haz tenga papel en combate: lo que la flecha no atraviesa, el haz lo quema; y el precio de quedarse quieta se nota.",
      "Un claro con un guerrero goblin de escudo de tablas y un limo que se acerca por el lado.",
      "Flecha al limo mientras está lejos; luego, cuando el goblin se acerca, haz sostenido al escudo y, ya sin él, flecha o haz.",
      "Qué falta: el escudo de madera que arde (hoy el escudo solo da defensa) y medir el combate con el registro.",
      {"existe": "El guerrero con escudo (`escudo_3d.gd`, defensa 5), limos, el gancho `calentar` del haz.",
       "falta": "Que el escudo pare la flecha de frente y arda con calor seguido; su aspecto quemándose.",
       "riesgo": "Si el escudo para TODAS las flechas, flanquear deja de servir: que solo pare las de frente. Si arde en más de 1,5 s, el limo castiga demasiado.",
       "mejora": "Flechas clavadas que se quedan en el escudo: se ve que de frente no pasa nada.",
       "coste": "medio", "recomendacion": "aceptar"})

# 6 ---------------------------------------------------------------------------------------------------------------------------
puzle("dos_ritos", "6 · El santuario de los dos ritos (examen: golpe y calor)",
      ["###############",
       "#.....g.......#",
       "#_____________#",
       "#_____________#",
       "#.............#",
       "#......J......#",
       "#.............#",
       "######PwP######"],
      [("Qué pide", ["Las DOS formas: la salida está sellada", "con cera (calor) y su reja se abre con", "la campana del otro lado (golpe)."]),
       ("Orden", ["Primero la campana con flecha (abre la", "reja); luego el haz sostenido al sello."]),
       ("Página", ["Con 3 huecos: una página de flecha y", "otra de haz. Cambiar de página es parte", "del examen."]),
       ("Premio", ["Final del nivel o cofre épico."])],
      [((7, 5), (6.12, 1.6), MORADO), ((7, 5), (7, 6.45), ROJO)], [(MORADO, "fuego + flecha: la campana"), (ROJO, "fuego + haz sostenido: la cera")],
      "Las piezas de las láminas 2 y 4 juntas: pulsador `modo=magia` lejos y `sello_cera` en la salida.",
      "Comprobar que se elige bien sin ayuda: cada pieza dice con su material qué forma pide.",
      "Un santuario con una campana al otro lado de una sima y la salida tapada con cera.",
      "Flecha de fuego a la campana (abre la reja de la salida) y haz sostenido al sello de cera.",
      "Qué falta: las dos piezas (láminas 2 y 4) y la plantilla.",
      {"existe": "Campana del pulsador de magia, simas, rejas; el gancho de calor.",
       "falta": "`sello_cera` y la flecha larga (dependen de las láminas 2 y 7).",
       "riesgo": "Si se monta antes de enseñar el sello y la campana por separado, es un muro: va después de las láminas 2 y 4 en el recorrido.",
       "mejora": "Que la sala muestre las dos piezas desde la entrada, una a cada lado: la pregunta «¿con qué cada una?» se ve sola.",
       "coste": "pequeño", "recomendacion": "aceptar"})


# 7 · lámina de la regla (texto) -----------------------------------------------------------------------------------------------
REGLA_TEXTOS = [
    ("La flecha GOLPEA y el haz CALIENTA (decisión de Pablo, 18/12)", [
        "Flecha: un impacto que empuja. Lejos. Toca lo primero que encuentra. Se tuerce (rebote, buscar). Te deja moverte.",
        "Haz: contacto que acumula calor mientras lo mantienes. Cerca (2 o 4 casillas). Toca toda la línea. Te deja quieta."]),
    ("Cómo se lee cada pieza (por su material)", [
        "Metal o piedra = GOLPE → flecha: campana, gong, diana, mazo colgado, palanca.",
        "Cera, resina, madera, cuerda = CALOR → haz: sello de cera, amarre de cuerda, escudo de tablas.",
        "Varias cosas en fila al mismo tiempo → haz.   Lejos, tras una esquina o moviéndose → flecha."]),
    ("PROPUESTA: la flecha más larga (hace falta para que la flecha sea «la de lejos»)", [
        "Hoy: 2 casillas con una flecha y +1 por cada flecha más (tope 6). Con 3 huecos: fuego + 2 flechas = 3 casillas.",
        "El haz con 2 rayas mide 4: la flecha llega MENOS que el haz.",
        "Propuesta: 4 casillas con una flecha y +1 por cada flecha más (tope 8). Fuego + flecha = 4; + flecha = 5.",
        "Riesgo: los puzles de rebote del Bosque 01 (cada rebote suma una flecha) y el farol móvil: repasarlos con el trazador."]),
    ("Medidas de esta tanda", [
        "Haz: 1 raya = 2 casillas, 2 rayas = 4. Sostener: no alarga, calienta (calentar(segundos, elemento) cada 0,25 s).",
        "Sello de cera: 1,5 s de calor seguido. Escudo de madera: 1 s. Amarre del mazo: 1 s."]),
]


def lamina_regla():
    img = Image.new("RGB", (base.W, base.H), base.FONDO)
    d = ImageDraw.Draw(img)
    d.text((18, 12), "7 · La regla y la flecha más larga", font=base.F_T, fill=base.TINTA)
    y = 56
    for cab, lineas in REGLA_TEXTOS:
        d.text((30, y), cab, font=base.F_N, fill=base.VERDE)
        y += 24
        for linea in lineas:
            d.text((40, y), linea, font=base.F_P, fill=base.TINTA)
            y += 21
        y += 12
    return img


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    for p in PUZLES:
        base.lamina(p["titulo"], p["filas"], p["textos"], p["flechas"], p["notas"]).save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": NIVEL, "sala": 0, "receta": p["receta"],
                          "objetivo": p["objetivo"], "antes": p["antes"], "solucion": p["solucion"],
                          "reutilizacion_y_trabajo_pendiente": p["falta"]})
        analisis[p["id"]] = p["an"]
    lamina_regla().save(os.path.join(DEST, "regla_flecha_larga.jpg"), quality=90)
    conceptos.append({"id": "regla_flecha_larga", "titulo": "7 · La regla y la flecha más larga", "nivel": "Todo el juego", "sala": 0,
                      "receta": "Sigils.GLIFOS «flecha»: `distancia_max` desde 3 (+1 por glifo, tope 8) en vez de desde 1 (tope 6).",
                      "objetivo": "Que la flecha sea la forma de lejos: hoy, con 3 huecos, llega menos que el haz.",
                      "antes": "Decisiones de Pablo del 18/12: «la flecha golpea, el haz calienta» y el haz de 2 a 4 casillas.",
                      "solucion": "Aceptar la regla de materiales y la flecha de 4 casillas con un glifo.",
                      "reutilizacion_y_trabajo_pendiente": "Qué falta: cambiar el número y repasar con el trazador los puzles de rebote y el farol móvil."})
    analisis["regla_flecha_larga"] = {
        "existe": "El alcance de la flecha es un dato (`Sigils.GLIFOS[\"flecha\"]`), y el rebote suma una flecha (`Hechizo.REBOTE_SUMA_FLECHA`).",
        "falta": "Cambiar el número, el texto del libro y las pruebas que miden el alcance; repasar los puzles que dependen de él.",
        "riesgo": "La antorcha escondida y la de los dos rebotes se diseñaron con tramos de 3 casillas: con 5 pueden aparecer tiros directos. El farol móvil pasaría a una sola flecha.",
        "mejora": "Que la flecha deje una estela más larga cuanto más lejos va: se lee que es la de lejos.",
        "coste": "medio", "recomendacion": "aceptar"}
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-18", "autor": "Claude", "titulo": "Haz y flecha: la flecha golpea, el haz calienta", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Seis puzles de solo fuego y la regla. 1 rehace «La fila que se apaga»; 2 y 3 enseñan el calor del haz; 4 la flecha de lejos; 5 el combate; "
                           "6 es el examen. La 7 pide la flecha más larga, sin la que la 4 y la 6 no caben en 3 huecos. Plano de arriba en casillas, el norte arriba; "
                           "esquema, no el aspecto final. «Aceptado» = se monta así; «A cambiar» con el comentario; lo rechazado no se monta.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
