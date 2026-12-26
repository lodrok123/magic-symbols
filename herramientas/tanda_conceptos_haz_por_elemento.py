# -*- coding: utf-8 -*-
"""Tanda de conceptos «haz_por_elemento» (18/12/2026): puzles para lo que hace el haz con cada elemento.

Decisión de Pablo del 18/12 (DIARIO): «Para el haz: con fuego, acumulación de calor; con agua, llenar de agua un sitio; con tierra, púas como
ahora; viento: ráfaga (por definir). Hay que definir los puzzles en base a eso. También permite el lanzamiento sostenido para esta forma.»
El fuego ya tiene sus láminas en la tanda `haz_y_flecha` (sello de cera, mazo, escudo de madera): aquí van agua, tierra, una de fuego + agua,
la ráfaga de viento (opciones) y la regla del haz sostenido por elemento. Medidas: haz de 4 casillas fijo, flecha de 4 (+1 por flecha).
Usa las láminas de la tanda de Terra Fina (`tanda_conceptos_terrafina.py`). Genera docs/conceptos/haz_por_elemento:
conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_haz_por_elemento.py
Abrir: tools\\revisar_conceptos_haz_por_elemento.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (láminas, leyenda y colores)

from PIL import Image, ImageDraw  # noqa: E402

RAIZ = base.RAIZ
DEST = os.path.join(RAIZ, "docs", "conceptos", "haz_por_elemento")
NIVEL = "Demo (fuego, agua y tierra); el viento queda fuera de la demo"

base.CASILLAS.update({
    "~": ((96, 150, 205), "", "agua"),
    "f": ((120, 104, 88), "", "foso seco (se puede llenar)"),
    "Y": ((214, 204, 184), "Y", "cubo colgado de una cuerda (contrapeso)"),
    "R": ((214, 204, 184), "reja", "reja (la sube el contrapeso o la placa)"),
    "b": ((168, 150, 128), "B", "roca que se empuja"),
    "l": ((198, 190, 160), "", "placa de peso"),
    "T": ((214, 204, 184), "T", "tinaja en un plato de la balanza"),
    "t": ((214, 204, 184), "t", "pesa de piedra en el otro plato"),
    "K": ((150, 118, 80), "K", "caja flotante con el cofre"),
    "i": ((190, 220, 235), "", "tapón de hielo"),
    "n": ((214, 204, 184), "N", "boca del manantial (seca)"),
    "V": ((214, 204, 184), "V", "veleta o molino de viento"),
    "z": ((214, 204, 184), "brasero", "vela o brasero encendido"),
})

AZUL, MARRON, ROJO, GRIS = (60, 120, 200), (150, 100, 50), (196, 70, 52), (120, 120, 130)

PUZLES = []


def puzle(pid, titulo, filas, textos, flechas, notas, receta, objetivo, antes, solucion, falta, an):
    PUZLES.append(dict(id=pid, titulo=titulo, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta,
                       objetivo=objetivo, antes=antes, solucion=solucion, falta=falta, an=an))


# 1 · agua ---------------------------------------------------------------------------------------------------------------------
puzle("cubo_contrapeso", "1 · El cubo del contrapeso (agua: llenar)",
      ["###########",
       "#####R#####",
       "#.........#",
       "#..Y......#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Qué pide", ["El HAZ DE AGUA sostenido: un cubo vacío", "cuelga de una cuerda que pasa por una", "polea y sujeta la reja de arriba."]),
       ("Sostener = llenar", ["Mientras mantienes el haz, el cubo se", "llena (se ve el nivel). Lleno, baja y la", "reja sube."]),
       ("Con flecha no", ["Una flecha de agua lo salpica: entra un", "poco y se vacía por un agujero."]),
       ("Qué enseña", ["Que el haz de agua no solo moja: llena.", "Primera pieza «de llenar»."])],
      [((5, 5), (3.6, 3.4), AZUL)], [(AZUL, "agua + haz sostenido: llena el cubo")],
      "`peso_colgante_3d.gd` en modo cubo (ya tiene `llenar()` y `verter()`) con el torno de `sistema_poleas.gd`; reja de salida.",
      "Enseñar el verbo del haz de agua (llenar) con una pieza que ya existe y que se lee sola: un cubo vacío.",
      "Una sala con la salida cerrada por una reja; de su cuerda cuelga un cubo vacío junto a la pared.",
      "Agua + haz al cubo y mantener ≈ 2 s: se llena, baja y sube la reja.",
      "Qué falta: que el haz de agua sostenido vierta (`llenar_por(segundos)` en el cubo) y que una flecha solo salpique.",
      {"existe": "El cubo colgante con `llenar()` / `verter()` y el sistema de poleas (aceptado en el banco de conjuntos mecánicos, 8/12), rejas, el gancho por paso del haz sostenido.",
       "falta": "Un gancho de LLENAR por paso (como `calentar`): `llenar(segundos, elemento)` que el haz de agua sostenido llame; que el cubo se llene por fracciones y se vea el nivel.",
       "riesgo": "Si se llena de golpe con un haz corto, sostener no se aprende: que pida ≈ 2 s. El agujero del cubo (para que la flecha no valga) no se debe ver como un fallo.",
       "mejora": "Que el agua rebose un poco cuando ya está lleno: se ve que ya basta.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# 2 · agua ---------------------------------------------------------------------------------------------------------------------
puzle("foso_del_cofre", "2 · El cofre en el foso (agua: llenar un sitio)",
      ["#############",
       "#...........#",
       "#...fffff...#",
       "#...ffKff...#",
       "#...fffff...#",
       "#...........#",
       "#.....J.....#",
       "######.######"],
      [("Qué pide", ["LLENAR UN SITIO: un foso seco y hondo con", "el cofre en una caja de madera al fondo.", "No se puede bajar."]),
       ("Solución", ["Agua + haz sostenido al foso: el agua", "sube y la caja flota hasta el borde.", "Se abre desde la orilla."]),
       ("Con flecha no", ["Cada flecha deja un charco que se seca:", "no llega a subir el nivel."]),
       ("Lo que se aprende", ["Sostener más = más agua. El nivel se ve", "subir, así que se sabe cuándo parar."])],
      [((6, 6), (6, 4.6), AZUL)], [(AZUL, "agua + haz sostenido: sube el nivel")],
      "Foso (`cuenca` de Puzle3D) con agua de `AguaSim3D` (`llenar_casilla`) y una caja flotante con el cofre encima (como la `balsa` de cofre_balsa).",
      "Que «llenar un sitio» se vea con el agua de verdad del juego (la simulación), no con una barra.",
      "Un foso cuadrado de paredes lisas en medio de la sala; en el fondo, una caja de madera con un cofre.",
      "Agua + haz sostenido dentro del foso unos 3 s: el agua sube, la caja flota a ras del borde y se abre el cofre.",
      "Qué falta: que el haz de agua sostenido eche agua en la simulación (hoy solo moja el suelo) y una caja que flote con el nivel.",
      {"existe": "`AguaSim3D` (agua con volumen que llena huecos, `llenar_casilla`), las cuencas y la balsa de `cofre_balsa`, el agua aprobada de las piezas.",
       "falta": "El vertido del haz de agua en la simulación (volumen por paso del sostén) y que la caja flotante siga el nivel.",
       "riesgo": "El coste de la simulación si el foso es grande: 3 × 3 casillas como mucho. Que el agua del haz no inunde la sala si se apunta fuera del foso (se va por el suelo y se seca).",
       "mejora": "Que se oiga el agua caer y cambie el tono al subir el nivel.",
       "coste": "medio", "recomendacion": "aceptar"})

# 3 · agua ---------------------------------------------------------------------------------------------------------------------
puzle("balanza_justa", "3 · La balanza justa (agua: cuánto sostener)",
      ["###########",
       "#####R#####",
       "#.........#",
       "#..T...t..#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Qué pide", ["MEDIR: una balanza con una tinaja vacía", "en un plato y una pesa en el otro. La", "reja sube solo con los platos iguales."]),
       ("Solución", ["Agua + haz sostenido a la tinaja y SOLTAR", "a tiempo (≈ 2 s). Si te pasas, baja de", "más y la reja vuelve a cerrar."]),
       ("Arreglo", ["Si te pasas: una flecha de fuego a la", "tinaja la evapora un poco."]),
       ("Lo que se aprende", ["Que soltar también cuenta. Sostener deja", "de ser «más es mejor»."])],
      [((5, 5), (3.6, 3.4), AZUL), ((5, 5), (3.6, 2.4), ROJO)], [(AZUL, "agua + haz sostenido (y soltar)"), (ROJO, "fuego + flecha: quita agua")],
      "Balanza de `sistema_poleas.gd` (rv_balanza) con una tinaja que se llena (`llenar(segundos)`) y una pesa fija; reja con margen de igualdad.",
      "Un segundo paso del agua: no basta con sostener, hay que soltar a tiempo.",
      "Una balanza de piedra con dos platos: en uno, una tinaja vacía; en el otro, una pesa labrada.",
      "Agua + haz a la tinaja hasta que los platos se igualan (≈ 2 s) y soltar: la reja sube y se queda arriba mientras están iguales.",
      "Qué falta: la tinaja que se llena por fracciones y la regla «iguales con margen» en la balanza.",
      {"existe": "La balanza y el sistema de poleas (rv_balanza), tinajas, el gancho por paso del haz sostenido.",
       "falta": "Llenar por fracciones; que el fuego evapore algo (o vaciarla volcándola); la regla de igualdad con margen.",
       "riesgo": "Si el margen es estrecho, frustra. Que la aguja de la balanza se vea grande, y que se pueda vaciar para volver a empezar.",
       "mejora": "Un fiel con dos marcas en el pórtico: entre las dos, la reja sube.",
       "coste": "medio", "recomendacion": "a cambiar (decidir si va en la demo o después)"})

# 4 · tierra -------------------------------------------------------------------------------------------------------------------
puzle("fila_de_rocas", "4 · Las dos rocas en fila (tierra: púas)",
      ["######R######",
       "#...........#",
       "#..l........#",
       "#..b........#",
       "#..l........#",
       "#..b........#",
       "#...........#",
       "#..J........#",
       "######.######"],
      [("Qué pide", ["Dos rocas EN LA MISMA LÍNEA, cada una a", "una casilla de su placa. La reja sube con", "las dos placas pisadas."]),
       ("Haz de púas", ["Las púas recorren el suelo y empujan TODO", "lo de la línea a la vez: las dos rocas", "avanzan una casilla y caen en sus placas."]),
       ("Con flecha no", ["La flecha golpea la primera roca: avanza", "a su placa, pero la de atrás no se mueve", "y ya no hay sitio para empujarla."]),
       ("Lo que se aprende", ["Haz = toda la línea; flecha = lo primero", "que toca. Si fallas, las rocas vuelven", "con una palanca junto a la entrada."])],
      [((2.7, 7), (2.7, 1.6), MARRON)], [(MARRON, "tierra + haz: púas que empujan la fila")],
      "Rocas empujables y placas de peso de Puzle3D; el haz de tierra (púas, `SOLIDOS_CON_HAZ`) que ya empuja lo de su recorrido.",
      "Enseñar que las púas mueven toda la fila a la vez, y que la flecha solo mueve lo primero.",
      "Una sala con dos rocas sueltas en fila, cada una delante de su placa; la reja al fondo.",
      "Tierra + haz desde la entrada, en la línea de las rocas: las dos avanzan una casilla a la vez y pisan sus placas.",
      "Qué falta: comprobar que el haz de púas mueve una casilla a cada roca de la línea, el reinicio de las rocas y la plantilla.",
      {"existe": "El haz de púas (tierra, empuja con `fuerza_golpe` la más alta, perfora), rocas empujables, placas, rejas con varias placas.",
       "falta": "Medir cuánto mueve el haz a cada roca (una casilla) y que empuje también a la de atrás; reinicio de las rocas; plantilla y `; prueba`.",
       "riesgo": "Si las púas empujan la primera roca contra la segunda antes de moverla, se atascan: tienen que moverse juntas. Hay que medirlo en el juego.",
       "mejora": "Que las púas dejen un surco que se ve un momento: se lee por dónde han ido.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# 5 · tierra (combate) ---------------------------------------------------------------------------------------------------------
puzle("limos_al_agua", "5 · Los limos en fila (tierra: combate)",
      ["#############",
       "#~~~~~~~~~~~#",
       "#...........#",
       "#.....L.....#",
       "#.....L.....#",
       "#.....L.....#",
       "#...........#",
       "#.....J.....#",
       "######.######"],
      [("Qué pide", ["En combate: tres limos que vienen en fila", "por un pasillo, con agua honda detrás."]),
       ("Haz de púas", ["Las púas golpean a LOS TRES y los empujan", "hacia atrás: los que caen al agua se van."]),
       ("Con flecha", ["La flecha golpea solo al primero: los", "otros dos siguen viniendo."]),
       ("Lo que se aprende", ["Haz = toda la fila; flecha = uno. En", "combate, colocarse en la línea vale."])],
      [((6, 7), (6, 2.4), MARRON)], [(MARRON, "tierra + haz: empuja a toda la fila")],
      "Limos (`L`) que se acercan en fila; agua honda al fondo; el haz de púas que ya golpea y empuja a todo lo de la línea.",
      "Que el haz de tierra tenga su papel en combate: la fila entera, contra la flecha que golpea a uno.",
      "Un pasillo ancho que acaba en un estanque; por él vienen limos uno detrás de otro.",
      "Ponerse en su línea y tierra + haz: los tres reculan y los de atrás caen al agua.",
      "Qué falta: que los enemigos empujados al agua honda se pierdan (o se ahoguen) y medir el combate con el registro.",
      {"existe": "El haz de púas que perfora y empuja, limos, agua honda (`~`).",
       "falta": "Qué pasa con un enemigo empujado al agua (hoy se queda en el borde o nada) y que los limos vengan en fila.",
       "riesgo": "Los limos no van en fila solos: si se abren, el haz pierde su sentido. Un pasillo estrecho los alinea.",
       "mejora": "Que las púas suban más altas en el enemigo que golpean: se ve a quién ha tocado.",
       "coste": "medio", "recomendacion": "aceptar"})

# 6 · fuego + agua (examen) ----------------------------------------------------------------------------------------------------
puzle("manantial_helado", "6 · El manantial helado (examen: calor y agua)",
      ["#############",
       "#.....n.....#",
       "#.....i.....#",
       "#.....f.....#",
       "#.....f.....#",
       "#....fff....#",
       "#....fKf..J.#",
       "#....fff....#",
       "######.######"],
      [("Qué pide", ["Calor y agua, en orden. Un manantial", "tapado por hielo arriba; abajo, un foso", "seco con el cofre en su caja."]),
       ("Paso 1 · fuego", ["Haz de fuego sostenido al tapón de hielo", "(≈ 2 s): se funde y el manantial corre por", "el surco hacia el foso."]),
       ("Paso 2 · agua", ["El manantial llena despacio. Agua + haz", "sostenido al foso lo termina antes de que", "el surco vuelva a helarse."]),
       ("Página", ["Una página de fuego y otra de agua, las", "dos con haz. Cambiar a tiempo es la prueba."])],
      [((10, 6), (6.6, 2.4), ROJO), ((10, 6), (7.4, 6.2), AZUL)], [(ROJO, "fuego + haz sostenido: funde"), (AZUL, "agua + haz sostenido: llena")],
      "Tapón de hielo con `calentar` (como el sello de cera de la tanda haz_y_flecha), manantial y surco (`abrir_cauce`), foso con caja flotante (lámina 2).",
      "Examen de los dos verbos del haz: calor y llenar, con dos páginas de haz.",
      "Una boca de manantial cegada por hielo al fondo; un surco seco baja hasta un foso con el cofre.",
      "Fuego + haz sostenido al hielo; el agua corre y empieza a llenar; agua + haz sostenido al foso para acabar antes de que se hiele.",
      "Qué falta: el tapón de hielo que se funde con calor, el foso de la lámina 2 y que el surco se vuelva a helar a los pocos segundos.",
      {"existe": "Manantiales y surcos (`abrir_cauce` reabre manantiales), el gancho de calor del haz, la simulación de agua.",
       "falta": "El tapón de hielo (pieza de calor), el foso con caja flotante (lámina 2) y el reloj del surco que se hiela.",
       "riesgo": "Depende de las láminas 1 y 2: va después en el recorrido. El hielo es una reacción, no un elemento de la demo: aquí es solo un material del mundo.",
       "mejora": "Que el surco humee cuando el agua corre por él después de fundir: se ve que el calor sigue.",
       "coste": "medio", "recomendacion": "aceptar"})

# 7 · viento (opciones) --------------------------------------------------------------------------------------------------------
puzle("viento_rafaga", "7 · Viento: la ráfaga (por definir, fuera de la demo)",
      ["#############",
       "#..V.....z..#",
       "#...........#",
       "#...........#",
       "#.....J.....#",
       "######.######"],
      [("A · empuja ligero", ["La ráfaga mueve lo ligero de la línea", "(hojas, cajas de paja, limos pequeños) y", "apaga velas. Sostener = sigue empujando."]),
       ("B · mueve molinos", ["Sostener la ráfaga hace girar un molino", "o una veleta: mientras gira, algo se", "mueve (puente, noria). Al soltar, para."]),
       ("C · tira hacia ti", ["La ráfaga aspira: trae lo ligero hacia la", "jugadora (una llave, un fruto). La", "flecha de viento sería la que empuja."]),
       ("Claude recomienda", ["A + B: un solo verbo («empujar con aire»)", "que, sostenido, mueve mecanismos. C se", "confunde con la flecha."])],
      [((6, 4), (3.4, 1.4), GRIS), ((6, 4), (8.6, 1.4), GRIS)], [(GRIS, "viento + haz: ráfaga")],
      "Propuesta, sin pieza: veleta o molino que gira mientras la ráfaga la toca (gancho por paso, como `calentar`), y braseros o velas que se apagan.",
      "Definir la ráfaga para que el viento siga la misma regla que los demás: un verbo, y sostener = más de lo mismo.",
      "Una sala con una veleta en un lado y un brasero en el otro.",
      "Según la opción: la ráfaga gira la veleta (y abre algo) o apaga el brasero.",
      "Qué falta: que elijas la opción. El viento no está en la demo: no se monta hasta después.",
      {"existe": "El haz de viento dibujado (VFX aceptado), el gancho por paso del haz sostenido.",
       "falta": "Elegir el verbo; luego la veleta o el molino y lo ligero que se empuja.",
       "riesgo": "Si la ráfaga empuja igual que las púas de tierra, los dos haces se parecen: la ráfaga solo mueve lo ligero y no hace daño.",
       "mejora": "Que la ráfaga levante polvo y hojas del suelo por donde pasa.",
       "coste": "pequeño (decidir), medio (montar)", "recomendacion": "a cambiar (elige A, B o C en el comentario)"})


# 8 · lámina de la regla (texto) -----------------------------------------------------------------------------------------------
REGLA_TEXTOS = [
    ("El haz según el elemento (decisión de Pablo, 18/12)", [
        "Fuego: acumula CALOR. Cera, cuerda, madera, hielo ceden tras un rato de haz.",
        "Agua: LLENA un sitio. Cubos, tinajas, fosos: el nivel sube mientras se sostiene.",
        "Tierra: PÚAS como ahora. Recorren el suelo, golpean y empujan todo lo de la línea.",
        "Viento: RÁFAGA, por definir (lámina 7)."]),
    ("Sostener vale para todos: sostener = más de lo mismo", [
        "Fuego: más calor (ya hecho: calentar(segundos, elemento) cada 0,25 s; cada ᛁ de más, ×2, ×3).",
        "Agua: más agua. Falta el gancho llenar(segundos, elemento) y que vierta en la simulación del agua.",
        "Tierra: PROPUESTA, que cada paso vuelva a empujar lo de la línea una casilla (hoy golpea una sola vez).",
        "Viento: según la opción que elijas, sigue empujando o hace girar el molino."]),
    ("Medidas", [
        "Haz: 4 casillas siempre; más ᛁ = más intensidad, no más largo. Flecha: 4 casillas, +1 por flecha, tope 8.",
        "Cubo: ≈ 2 s de agua. Foso 3 × 3: ≈ 3 s. Tapón de hielo: ≈ 2 s de fuego."]),
    ("El fuego ya tiene sus láminas", [
        "Tanda haz_y_flecha: sello de cera, el mazo colgado, el escudo de madera y el santuario de los dos ritos."]),
]


def lamina_regla():
    img = Image.new("RGB", (base.W, base.H), base.FONDO)
    d = ImageDraw.Draw(img)
    d.text((18, 12), "8 · El haz según el elemento y el haz sostenido", font=base.F_T, fill=base.TINTA)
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
    lamina_regla().save(os.path.join(DEST, "regla_haz_sostenido.jpg"), quality=90)
    conceptos.append({"id": "regla_haz_sostenido", "titulo": "8 · El haz según el elemento y el haz sostenido", "nivel": "Todo el juego", "sala": 0,
                      "receta": "Ganchos por paso del haz sostenido: `calentar(segundos, elemento)` (hecho) y `llenar(segundos, elemento)` (nuevo); púas que vuelven a empujar en cada paso (propuesta).",
                      "objetivo": "Que cada elemento tenga un verbo de haz y que sostener sea siempre «más de lo mismo».",
                      "antes": "Decisión de Pablo del 18/12: fuego calor, agua llenar, tierra púas, viento ráfaga; el haz se sostiene con todos.",
                      "solucion": "Aceptar la regla y, sobre todo, la propuesta de las púas sostenidas.",
                      "reutilizacion_y_trabajo_pendiente": "Qué falta: el gancho de llenar y el vertido del haz de agua; las púas sostenidas; la ráfaga (lámina 7)."})
    analisis["regla_haz_sostenido"] = {
        "existe": "El haz sostenido en el lanzamiento rápido con todos los elementos, y su gancho de calor (`Lanzador3D._calentar_tocados`).",
        "falta": "El gancho de llenar (agua), que las púas empujen en cada paso (tierra) y la ráfaga (viento).",
        "riesgo": "Púas que empujan en cada paso pueden mandar una roca muy lejos en 3 s: que empuje solo lo que sigue en la línea y pare en lo que bloquea.",
        "mejora": "Un sonido distinto por elemento mientras se sostiene (chisporroteo, chorro, crujido, silbido).",
        "coste": "medio", "recomendacion": "aceptar"}
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-18", "autor": "Claude", "titulo": "El haz según el elemento: calor, llenar, púas y ráfaga", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Tres de agua (llenar: cubo, foso, balanza), dos de tierra (púas: rocas y limos en fila), un examen de fuego + agua, las opciones "
                           "de la ráfaga y la regla del haz sostenido. El fuego tiene sus láminas en la tanda haz_y_flecha. Plano de arriba en casillas, el "
                           "norte arriba; esquema, no el aspecto final. «Aceptado» = se monta así; «A cambiar» con el comentario; lo rechazado no se monta.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
