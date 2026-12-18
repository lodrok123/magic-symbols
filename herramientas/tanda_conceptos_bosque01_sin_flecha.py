# -*- coding: utf-8 -*-
"""Tanda de conceptos «bosque01_sin_flecha» (17/12/2026): puzles del Bosque 01 que NO se pasan con flecha.

Pablo (chat, 17/12; DIARIO «Kit del Bosque 01»): solo fuego; el Bosque 01 da el MURO (primer tercio) y el REBOTE (a mitad);
la cueva ya dio el HAZ y el tercer hueco (el elemental). Puzles «adecuados para esas geometrías» que las pidan expresamente,
dos de ellos con los cofres épicos (vida = savia, tinta = tintero), y muros físicos solo después del rebote.
Usa las láminas de la tanda de Terra Fina (`tanda_conceptos_terrafina.py`). Genera docs/conceptos/bosque01_sin_flecha:
conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_bosque01_sin_flecha.py
Abrir: tools\\revisar_conceptos_bosque01.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (láminas, leyenda y colores)

from PIL import Image, ImageDraw  # noqa: E402

RAIZ = base.RAIZ
DEST = os.path.join(RAIZ, "docs", "conceptos", "bosque01_sin_flecha")
NIVEL = "Bosque 01 (oficial, en diseño)"

# Casillas del bosque, además de las de la tanda de la cueva.
base.CASILLAS.update({
    "#": ((70, 96, 62), "", "árboles / maleza (no se pasa)"),
    ".": ((196, 206, 160), "", ""),
    "z": ((120, 92, 52), "", "zarzas secas que rebrotan"),
    "A": ((196, 206, 160), "brasero", "antorcha que se apaga sola"),
    "B": ((196, 206, 160), "brasero", "brasero que se apaga solo"),
    "K": ((196, 206, 160), "T", "tótem: cuenta las encendidas"),
    "E": ((196, 206, 160), "epico", "cofre épico (aparece)"),
    "C": ((196, 206, 160), "cofre", "cofre normal (aparece)"),
    "J": ((196, 206, 160), "J", "jugadora"),
    "q": ((150, 118, 88), "", "tierra quemada (pista: ponte aquí)"),
    "~": ((96, 150, 176), "", "arroyo (no se pisa)"),
    "t": ((132, 100, 64), "", "tronco caído"),
    "R": ((176, 164, 142), "", "muro de ruina (recto)"),
    "w": ((40, 34, 30), "", "ventana / hueco: pasa el hechizo, no se pisa"),
    "p": ((150, 146, 138), "", "roca"),
})

NARANJA, ROJO, MORADO = (226, 92, 40), (196, 70, 52), (150, 70, 120)

PUZLES = []


def puzle(pid, titulo, filas, textos, flechas, notas, receta, objetivo, antes, solucion, falta, an):
    PUZLES.append(dict(id=pid, titulo=titulo, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta,
                       objetivo=objetivo, antes=antes, solucion=solucion, falta=falta, an=an))


puzle("vereda_zarzas", "1 · La vereda de las zarzas (haz)",
      ["####...####",
       "#####z#####",
       "#####z#####",
       "#####J#####",
       "#.........#",
       "#.........#",
       "#####.#####"],
      [("Qué pide", ["El HAZ: dos zarzas seguidas en una vereda", "de una casilla. Solo caen si arden a la", "vez; la que arde sola rebrota."]),
       ("Con flecha no", ["La flecha para en la primera zarza:", "arde, la de atrás no, y rebrota."]),
       ("Solución", ["Fuego + haz (una raya: 2 casillas)", "desde la boca de la vereda."]),
       ("Premio", ["El paso. Recuerda el haz al llegar", "de la cueva."])],
      [((5, 3), (5, 1), ROJO)], [(ROJO, "fuego + haz (1 raya, 2 casillas)")],
      "Plantilla nueva de bosque con dos `seto … rebrota=$ID` en fila (la pieza de `muro_fuego_raices`).",
      "Que el haz siga haciendo falta en el bosque desde el principio, con lo que trae la jugadora de la cueva.",
      "Una vereda estrecha entre maleza, cerrada por dos zarzas secas una detrás de otra.",
      "Fuego + haz de una raya desde la boca: prende las dos a la vez y caen.",
      "Qué falta: la plantilla y su `; prueba` (solución con haz y `nada_flecha`).",
      {"existe": "`seto … rebrota=` (familia que solo cae entera), haz de 2 casillas con una raya, vereda de una casilla en el generador de bosque.",
       "falta": "La plantilla de bosque y sus pruebas.",
       "riesgo": "Si la vereda tiene más de una casilla de ancho se rodea. Que la maleza de los lados no se queme (no inflamable).",
       "mejora": "Que la zarza que rebrota lo haga con un crujido y unas hojas: se entiende que falta prender la otra a la vez.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("antorchas_tronco", "2 · Las cuatro antorchas del tronco (haz) · épico de vida",
      ["#############",
       "#.....K.....#",
       "#...........#",
       "#JAAAA......#",
       "#ttttt......#",
       "#....E......#",
       "######.######"],
      [("Qué pide", ["El HAZ largo: cuatro antorchas clavadas", "en fila junto a un tronco. Cada una se", "apaga a los 2 s; el tótem quiere las 4."]),
       ("Con flecha no", ["Entre flecha y flecha pasa más de 1 s:", "cuando prende la tercera, la primera", "ya se ha apagado."]),
       ("Solución", ["Fuego + haz de dos rayas (4 casillas)", "desde la punta de la fila."]),
       ("Premio", ["Cofre épico: fragmento de savia", "(vida). Sin sostener la tecla."])],
      [((1, 3), (5, 3), ROJO)], [(ROJO, "fuego + haz (2 rayas, 4 casillas)")],
      "Plantilla nueva desde `haz_fila_braseros` (a cambiar): 4 antorchas `dura=2` y tótem; cofre épico `da=fragmento_savia:1`.",
      "El examen del haz en el bosque, que cabe en el haz normal (Pablo no descubrió el haz sostenido, 17/12).",
      "Claro con un tronco caído y cuatro antorchas apagadas clavadas a lo largo; un tótem al fondo.",
      "Fuego + haz de dos rayas desde la punta: prende las cuatro juntas; el tótem hace aparecer el cofre épico.",
      "Qué falta: la plantilla y medir que el haz de 2 rayas llega a la cuarta desde la punta.",
      {"existe": "Antorchas `brasero … dura= modelo=pared`, tótem `contador`, cofre épico con `aparece_si`, `fragmento_savia`.",
       "falta": "La plantilla de bosque y la medida del alcance (en `haz_fila_braseros` el haz de 3 rayas desde la punta prendía cinco).",
       "riesgo": "Que se pueda prender desde un lado con el muro (si llega a 3 de ancho). Poner la fila de 4: el muro solo cubre 3.",
       "mejora": "Una antorcha de muestra ya encendida al lado del tótem: enseña que se apagan solas.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("cortina_zarzas", "3 · La cortina de zarzas (muro)",
      ["###...###",
       "###zzz###",
       "###qJq###",
       "#.......#",
       "#.......#",
       "####.####"],
      [("Qué pide", ["El MURO: tres zarzas de lado a lado", "cierran el paso. Solo caen si arden a", "la vez."]),
       ("Con flecha no", ["Prende una y rebrota. El haz va a lo", "largo: también una sola."]),
       ("Solución", ["Pegarse a la fila (la tierra quemada", "marca dónde) y fuego + muro de tres", "rayas: tres casillas de ancho."]),
       ("Primer uso", ["Justo después del cofre del muro: es", "la puerta que lo enseña."])],
      [((3, 1), (5, 1), NARANJA)], [(NARANJA, "fuego + muro (3 rayas, 3 casillas)")],
      "`muro_fuego_raices` (a cambiar: «no puedo pasar el puzzle») pasado a bosque, con la marca de dónde ponerse.",
      "Enseñar el muro recién ganado, sin poder seguir sin él.",
      "Un paso de tres casillas entre maleza cerrado por zarzas secas en fila de lado a lado.",
      "Ponerse pegada a la fila y lanzar fuego + muro de tres rayas: arden juntas y caen.",
      "Qué falta: la versión de bosque y la pista de dónde ponerse.",
      {"existe": "`muro_fuego_raices` con sus pruebas (solución con 3 rayas de muro, nada con flechas), `rebrota`.",
       "falta": "La pista en el suelo y averiguar por qué no lo pasaste en el playtest del 8/12.",
       "riesgo": "Lo más probable del «no puedo pasar»: el muro nace pegado a la jugadora y desde dos casillas no llega. Necesita los 3 huecos (el tercero lo da el elemental).",
       "mejora": "Que el muro lanzado demasiado lejos deje humo justo antes de la fila: se ve que se quedó corto.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("tres_braseros", "4 · Los tres braseros del santuario (muro) · épico de tinta",
      ["#########",
       "#p.BBB.p#",
       "#p.qJq.p#",
       "#.......#",
       "#...E...#",
       "####.####"],
      [("Qué pide", ["El MURO: tres braseros de lado a lado", "que se apagan a los 1,5 s. El", "santuario se abre con los tres."]),
       ("Con flecha no", ["Uno cada vez: el primero se apaga antes", "del tercero. El haz va a lo largo: uno."]),
       ("Solución", ["Delante del brasero del centro,", "fuego + muro de tres rayas."]),
       ("Premio", ["Cofre épico: fragmento de tintero", "(tinta)."])],
      [((3, 1), (5, 1), NARANJA)], [(NARANJA, "fuego + muro (3 rayas, 3 casillas)")],
      "Plantilla nueva: tres `brasero dura=1.5` y tótem `contador`; cofre épico `da=fragmento_tintero:1`.",
      "Segundo uso del muro, ahora para encender (no para despejar), con premio.",
      "Un pequeño santuario entre rocas con tres braseros en fila de lado a lado.",
      "Fuego + muro de tres rayas delante del centro: los tres prenden a la vez y aparece el cofre épico.",
      "Qué falta: la plantilla y comprobar que el muro de fuego enciende braseros (hasta ahora se ha usado contra setos).",
      {"existe": "Braseros con `dura=`, tótem `contador`, cofre épico, `fragmento_tintero`.",
       "falta": "Comprobar que el muro enciende braseros de pie y la plantilla.",
       "riesgo": "Que las rocas de los lados no dejen ponerse en diagonal (el muro saldría torcido).",
       "mejora": "Que el santuario tenga tres marcas en el suelo que se iluminan al prender: refuerza que son «los tres a la vez».",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("antorcha_oculta", "5 · La antorcha escondida tras la ruina (rebote)",
      ["#############",
       "#C.....RRRRR#",
       "#......R.A.R#",
       "#......R...R#",
       "#......w...R#",
       "#......w...R#",
       "#...J..RRRRR#",
       "#.......#####",
       "######.######"],
      [("Qué pide", ["El REBOTE: una antorcha en una capilla", "de ruina cerrada. Por la ventana no se", "la ve desde ningún sitio."]),
       ("Con flecha no", ["La flecha directa muere en la pared", "del fondo de la capilla."]),
       ("Solución", ["Fuego + flecha + rebote por la ventana,", "contra la pared del fondo: vuelve hacia", "arriba y prende la antorcha."]),
       ("Muros", ["Los únicos muros de ruina del nivel, y", "después de la laxe (el rebote)."]),
       ("Premio", ["Aparece un cofre normal."])],
      [((4, 6), (10, 4), MORADO), ((10, 4), (9, 2), MORADO)], [(MORADO, "fuego + flecha + rebote")],
      "`rebote_brasero_pared` (pendiente, ya en BosqueProto01) con muros de ruina rectos (`; muros_ruina`) en vez de roca.",
      "Usar el rebote recién ganado en la laxe; Pablo: «antorcha oculta que solo se pueda encender rebotando una llama».",
      "Claro con una capilla de ruina cerrada; dos casillas de ventana dejan ver solo su parte baja.",
      "Flecha de fuego con rebote por la ventana contra la pared del fondo: rebota hasta la antorcha; aparece un cofre.",
      "Qué falta: pasar las paredes de la capilla a ruina y medir el alcance (hoy pide cinco flechas + rebote: 6 glifos, más que los 3 huecos).",
      {"existe": "`rebote_brasero_pared` con 14 pruebas de «no se puede sin rebote», `; muros_ruina`, la laxe que da el rebote.",
       "falta": "ACORTAR: hoy necesita fuego + cinco flechas + rebote (6 glifos) y la página tendrá 3 huecos. Capilla más pequeña para que baste flecha + flecha + rebote.",
       "riesgo": "Al acortar, que aparezca un tiro directo: repetir las pruebas «nd_*» de la plantilla.",
       "mejora": "Una chispa o un hilo de humo saliendo por encima de la capilla: se sabe que dentro hay algo que encender.",
       "coste": "medio", "recomendacion": "aceptar"})

ORDEN_TEXTOS = [
    ("Orden en el Bosque 01 (lo que trae la jugadora: fuego, flecha, haz, 3 huecos)", [
        "1 La vereda de las zarzas (haz)  →  2 Las cuatro antorchas (haz, épico de vida)",
        "→  cofre legendario: el MURO (primer tercio)",
        "→  3 La cortina de zarzas (muro, primer uso)  →  4 Los tres braseros (muro, épico de tinta)",
        "→  la laxe: el REBOTE (mitad del nivel)",
        "→  5 La antorcha escondida tras la ruina (rebote; los únicos muros de ruina)"]),
    ("Fuera de esta tanda", [
        "Cofres normales repartidos por el mapa (exploración), combates de limos de agua y tierra",
        "y grupos de goblins (guerrero, arquero, chamán), lugares únicos ya montados."]),
    ("Medidas", [
        "Haz: 2 casillas por raya (1 raya = 2, 2 rayas = 4). Muro: 3 rayas = 3 casillas de ancho, nace pegado.",
        "Flecha: 2 casillas con una raya, 3 con dos, 4 con tres. Página: 3 huecos tras el elemental."]),
]


def lamina_orden():
    img = Image.new("RGB", (base.W, base.H), base.FONDO)
    d = ImageDraw.Draw(img)
    d.text((18, 12), "Bosque 01: orden de los puzles sin flecha", font=base.F_T, fill=base.TINTA)
    y = 56
    for cab, lineas in ORDEN_TEXTOS:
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
    lamina_orden().save(os.path.join(DEST, "orden.jpg"), quality=90)
    conceptos.append({"id": "orden", "titulo": "Orden: dónde va cada puzle y dónde se ganan el muro y el rebote", "nivel": NIVEL, "sala": 0,
                      "receta": "Receta nueva del Bosque 01 (algoritmo de bosque, mapa más extenso).",
                      "objetivo": "Aceptar el orden antes de montar el nivel.",
                      "antes": "Decisión de Pablo del 17/12 (kit del Bosque 01).",
                      "solucion": "Haz primero (lo que trae de la cueva), muro en el primer tercio, rebote a mitad.",
                      "reutilizacion_y_trabajo_pendiente": "Qué falta: el cofre legendario del muro (qué puzle lo guarda) y la receta del nivel."})
    analisis["orden"] = {
        "existe": "Laxe que da el rebote (lugar único de BosqueProto01), cofres legendarios con `glifo=`, generador de bosque con claros y lugares.",
        "falta": "Decidir qué guarda el cofre del muro; recortar los hechizos de la ruta (tarjeta 4/5).",
        "riesgo": "Con solo fuego, el combate y los puzles pueden sentirse iguales: los cofres normales del mapa deberían premiar mirar, no lanzar.",
        "mejora": "Que el cofre del muro esté a la vista desde el claro de inicio, inalcanzable: es la meta del primer tercio.",
        "coste": "grande", "recomendacion": "aceptar"}
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-17", "autor": "Claude", "titulo": "Bosque 01: puzles que no se pasan con flecha", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Cinco puzles de solo fuego para el Bosque 01: dos de haz, dos de muro y uno de rebote, y el orden. Plano de arriba en casillas, "
                           "el norte arriba; esquema, no el aspecto final. «Aceptado» = se monta así; «A cambiar» con el comentario; lo rechazado no se monta.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
