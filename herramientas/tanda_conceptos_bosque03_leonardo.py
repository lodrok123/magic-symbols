# -*- coding: utf-8 -*-
"""Tanda de conceptos «bosque03_leonardo» (19/12/2026): puzles del Bosque 03 (la senda del guardabosques) sin flecha.

Pablo (chat, 19/12): «Enemigos de esta zona jabalíes con madera y limos elementales (no de fuego). Crea puzzles acordes a la
zona evitan que se tengan que usar flecha.» Parte de docs/CONCEPTO_BOSQUE03_2026-12-19.md: se entra con fuego (el agua se da
después del Canouro, Pablo 19/12), flecha, haz, muro, rebote y buscar, 3 huecos; el suelo se gana al principio. Ningún puzle pide flecha ni agua:
usan el haz (calienta) y el suelo (se planta a los pies).
Usa las láminas de la tanda de Terra Fina (`tanda_conceptos_terrafina.py`). Genera docs/conceptos/bosque03_leonardo:
conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_bosque03_leonardo.py
Abrir: tools\\revisar_conceptos_bosque03.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (láminas, leyenda y colores)

from PIL import Image, ImageDraw  # noqa: E402

RAIZ = base.RAIZ
DEST = os.path.join(RAIZ, "docs", "conceptos", "bosque03_leonardo")
NIVEL = "Bosque 03 (la senda del guardabosques, en diseño)"

HIERBA = (196, 206, 160)
base.CASILLAS.update({
    "#": ((70, 96, 62), "", "árboles / maleza (no se pasa)"),
    ".": (HIERBA, "", ""),
    "~": ((96, 150, 176), "", "arroyo (no se pisa)"),
    "u": ((124, 154, 78), "", "puente de zarcillos (se teje)"),
    "s": (HIERBA, "s", "semilla de zarcillos en su piedra"),
    "J": (HIERBA, "J", "jugadora"),
    "q": ((150, 118, 88), "", "pista en el suelo: ponte aquí"),
    "=": ((168, 140, 104), "", "raíl del espantajo"),
    "Y": ((168, 140, 104), "Y", "espantajo de paja con capote mojado"),
    "N": (HIERBA, "N", "papel de Leonardo"),
    "d": ((150, 146, 138), "", "caz de piedra seco (se llena)"),
    "o": ((120, 128, 132), "", "pozo seco (lo más hondo)"),
    "M": (HIERBA, "M", "rueda del molino (parada)"),
    "K": ((132, 100, 64), "", "caseta cerrada (se abre al girar la rueda)"),
    "a": ((214, 104, 52), "", "zarza que arde sin consumirse"),
    "L": ((132, 100, 64), "", "leñera de Leonardo"),
    "V": (HIERBA, "V", "colmena vacía (atrezo)"),
    "X": (HIERBA, "X", "arcón sellado con cera"),
    "G": (HIERBA, "G", "jabalí de madera (embiste en recta)"),
    "p": ((150, 146, 138), "", "piedra (no se pasa)"),
    "E": (HIERBA, "epico", "cofre épico"),
    "C": (HIERBA, "cofre", "cofre legendario: SUELO"),
    "t": ((132, 100, 64), "", "tronco caído"),
    "H": ((120, 84, 60), "ceniza", "boca del hogar del sequeiro"),
    "D": ((132, 100, 64), "", "puerta: abierta solo mientras el hogar arde"),
    "n": ((206, 210, 214), "", "niebla del lago (no deja ver)"),
    "_": ((70, 84, 96), "", "poza escondida bajo la niebla (caes)"),
    "B": ((206, 210, 214), "brasero", "brasero apagado entre la niebla"),
    "O": ((70, 60, 54), "", "boca en la peña: de ahí ruedan los limos"),
    "^": ((176, 160, 120), "", "cuesta de tierra"),
    "l": ((176, 160, 120), "limo", "limo de tierra rodando"),
    "h": ((214, 196, 120), "", "hierba seca (arde y lo propaga)"),
    "z": ((112, 84, 58), "", "zarzal (no se pasa; arde y deja paso para siempre)"),
    "T": (HIERBA, "T", "castaño de Leonardo (la llave)"),
})

AZUL, NARANJA, ROJO = (82, 150, 220), (226, 92, 40), (196, 70, 52)

PUZLES = []


def puzle(pid, titulo, filas, textos, flechas, notas, receta, objetivo, antes, solucion, falta, an):
    PUZLES.append(dict(id=pid, titulo=titulo, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta,
                       objetivo=objetivo, antes=antes, solucion=solucion, falta=falta, an=an))


puzle("trampa_espantajo", "1 · La trampa en la senda (fuego + suelo) · papel 1",
      ["#############",
       "#Y=====q====#",
       "#...........#",
       "#......J....#",
       "#...........#",
       "######.######"],
      [("Qué pide", ["El SUELO recién ganado: el espantajo de", "Leonardo va y viene por su raíl. Lleva un", "capote mojado: un golpe de fuego no prende."]),
       ("Sin flecha", ["Ponerse en el raíl delante de él (la tierra", "quemada marca el sitio), fuego + suelo a", "los pies y apartarse. Al pisarlo, arde."]),
       ("Lo que enseña", ["Lo mismo que el jefe: el Canouro se para", "en el fuego del suelo. Es la idea de", "Leonardo, y la dice su papel."]),
       ("Premio", ["Papel 1, prendido en el espantajo:", "«Fuego en el suelo, justo donde va a pisar».", ""])],
      [((7, 3), (7, 1), NARANJA)], [(NARANJA, "fuego + suelo (se planta a tus pies)")],
      "`suelo_trampa_senda` (concepto aceptado el 28/11), sin plantilla todavía.",
      "Primer uso del suelo, justo después del cofre, y la lección que se usa contra el Canouro.",
      "Un claro con un raíl de madera de lado a lado. El espantajo de paja lo recorre despacio, ida y vuelta.",
      "Pisar el raíl delante del espantajo, fuego + suelo a los pies y apartarse: al pasar por las brasas arde y suelta el papel.",
      "Qué falta: la pieza del espantajo (sobre `ruta=` como el farol que va y viene), que solo prenda con fuego en el suelo y la plantilla.",
      {"existe": "Glifo suelo (se planta a los pies, 28/11), objetos que van y vienen por una ruta (`brasero ruta= vel=`, el farol del Bosque 02), pieza `nota`.",
       "falta": "El espantajo: pieza que recorre la ruta y arde al pisar fuego del suelo, no con un golpe (capote mojado). Plantilla y `; prueba`.",
       "riesgo": "Que el haz de fuego sostenido también lo prenda (calienta). Si pasa, que el capote solo ceda al fuego que pisa, o aceptarlo como otra solución.",
       "mejora": "Que el capote eche vapor al recibir un golpe de fuego: se ve que «está mojado» y que hay que buscar otra forma.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("sequeiro", "2 · El sequeiro de las castañas (fuego + suelo) · papel 2",
      ["###########",
       "#pppppppp##",
       "#p..N...p##",
       "#p......p##",
       "#ppppDppp##",
       "#.........#",
       "#.H.......#",
       "#.J.......#",
       "#####.#####"],
      [("Qué pide", ["El SUELO como fuego que DURA: la puerta del", "sequeiro donde Leonardo secaba castañas solo", "se abre mientras arde su hogar."]),
       ("Sin flecha", ["Fuego + suelo en la boca del hogar y andar", "a la puerta mientras las brasas duran. Un", "golpe de fuego se apaga al momento."]),
       ("Con haz no", ["El haz sostenido también lo calienta, pero", "hay que quedarse quieta: al soltar para ir", "a la puerta, se apaga y la puerta se cierra."]),
       ("Premio", ["Papel 2, en el canizo de las castañas:", "«El Canouro bebe en el lago de noche».", "Y castañas para vender en Sumicio."])],
      [((2, 6), (5, 4), NARANJA)], [(NARANJA, "fuego + suelo en el hogar; luego, a la puerta")],
      "Plantilla nueva: un hogar que cuenta como encendido mientras tiene fuego encima y una puerta que se abre solo mientras dura (`abre_si` con la señal del hogar).",
      "Segundo uso del suelo, con otra idea: el fuego del suelo se queda cuando te vas.",
      "Un sequeiro de piedra (casa baja para secar castañas) con la puerta cerrada; fuera, a cuatro casillas, la boca del hogar.",
      "Fuego + suelo de pie en la boca del hogar y andar a la puerta: mientras arden las brasas está abierta.",
      "Qué falta: medir cuánto duran las brasas del suelo y poner la puerta a la distancia justa, y la pieza del hogar.",
      {"existe": "Glifo suelo (se planta a los pies), puertas con `abre_si`, braseros con `dura=` (encendidos un tiempo), suelo quemado (8 s, relojes del 6/11).",
       "falta": "Un hogar que diga «encendido» mientras tiene fuego del suelo encima. Medir lo que dura el fuego del suelo y fijar la distancia de la puerta con margen.",
       "riesgo": "Si las brasas duran mucho, la puerta queda abierta y no se nota el puzle; si duran poco, frustra. Que la puerta empiece a bajar despacio, no de golpe.",
       "mejora": "Humo por la chimenea del sequeiro mientras el hogar arde: se ve desde la puerta cuánto le queda.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("arcon_cera", "3 · El arcón de las colmenas (fuego + haz sostenido) · papel 4 y la llave",
      ["#########",
       "#V.V.V..#",
       "#.......#",
       "#...X...#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Qué pide", ["El HAZ de fuego, que CALIENTA (regla del", "18/12): el arcón de Leonardo, junto a sus", "colmenas vacías, está sellado con cera."]),
       ("Sin flecha", ["Sostener fuego + haz sobre el arcón unos", "segundos: la cera se derrite y la tapa", "se abre. Un golpe no la funde."]),
       ("De la zona", ["Leonardo tenía colmenas: el arcón guarda", "su miel (para vender en Sumicio) y el", "papel."]),
       ("Premio", ["Papel 4: «Marimanta me ha prohibido volver", "a la cabaña… La llave, donde siempre:", "bajo el castaño»."])],
      [((4, 5), (4, 3), ROJO)], [(ROJO, "fuego + haz, sostenido (calienta)")],
      "Pieza nueva: sello de cera que cede tras unos segundos de calor (DIARIO 18/12: las piezas de calor pasan por el laboratorio).",
      "El uso del haz de fuego que pide la regla «la flecha golpea, el haz calienta», con una pieza propia de la zona.",
      "Un claro con colmenas de corcho vacías. En medio, un arcón de madera con la tapa sellada con cera.",
      "Fuego + haz sostenido sobre el arcón: la cera gotea y se funde; el arcón se abre con el papel y miel.",
      "Qué falta: la pieza «sello de cera» (cuánto calor pide) y la plantilla.",
      {"existe": "El haz de fuego sostenido acumula calor (`calentar(segundos, elemento)`, ×1/×2/×3 por glifo), cofres con `abre_si`, pieza `nota`.",
       "falta": "La pieza del sello de cera (calor necesario, aspecto al fundirse) y que el arcón no arda (si arde, se pierde el papel).",
       "riesgo": "Que el toque de fuego sostenido o el fuego del suelo también calienten: si lo hacen, que cuenten menos o aceptarlo.",
       "mejora": "Que la cera brille y gotee mientras se calienta, con una barra que no se ve: se nota que va funcionando aunque no se abra aún.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("paso_niebla", "4 · El paso de la niebla (fuego + haz) · papel 3",
      ["###########",
       "#...N.....#",
       "#_nnnBn_n_#",
       "#n_nnnnn_n#",
       "#_nn_n_nn_#",
       "#nn_nnn_nn#",
       "#n_nnnB_nn#",
       "#_nn_n_nn_#",
       "#n_nnnnn_n#",
       "#.........#",
       "#.....J...#",
       "#####.#####"],
      [("Qué pide", ["La LUZ abre la niebla (lo que contará el", "papel y lo que pide el jefe): la orilla del", "lago está tapada y hay pozas escondidas."]),
       ("Sin flecha", ["Fuego + haz (4 casillas) al brasero que se", "adivina en la niebla: al prender, despeja", "su alrededor y enseña el paso y el siguiente."]),
       ("A ciegas no", ["Se puede andar sin luz, pero las pozas no", "se ven y caer quita vida. El toque obliga", "a pegarse al brasero, pasando a ciegas."]),
       ("Premio", ["Papel 3, junto a la última antorcha:", "«Cuando encendí las antorchas, la niebla", "se abrió y le vi los ojos»."])],
      [((6, 10), (6, 6), ROJO), ((5, 6), (5, 2), ROJO)], [(ROJO, "fuego + haz (4 casillas), de brasero en brasero")],
      "Pieza nueva «niebla» que tapa casillas y se aparta alrededor de la luz (`Mundo3D.iluminada` y el fuego, como el sigilo del asesino). Pozas: casillas de caída.",
      "Ensayar con el fuego lo que el jefe pide (la luz le quita el velo), en el camino a la cabaña.",
      "La orilla del lago tapada por la niebla. Entre la bruma se adivinan dos braseros; debajo hay pozas.",
      "Desde lo claro, fuego + haz al primer brasero: despeja el paso. Andar hasta él y repetir con el segundo. Al final, el papel.",
      "Qué falta: la pieza de niebla (que se vea densa pero se lea dónde está el brasero) y medir el radio que despeja cada brasero.",
      {"existe": "El fuego y la luz ya revelan (sigilo del goblin asesino, `R_LUZ_FUEGO` 2,5 casillas; `Mundo3D.iluminada`), el haz se para en el primer brasero de pie, caer a una sima quita 10 de vida (18/12).",
       "falta": "La niebla como pieza de puzle (no solo bruma de ambiente) que se aparta con la luz y vuelve si se apaga; braseros sin `dura` para que no se apaguen.",
       "riesgo": "Que la niebla tape también a la jugadora con la cámara A. Que el brasero se adivine poco: darle un brillo de rescoldo.",
       "mejora": "Huellas grandes del Canouro que salen de la niebla al despejar: anuncia al jefe sin enseñarlo.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("cuesta_limos", "5 · La cuesta de los limos (fuego + muro) · opcional",
      ["#########",
       "###EO.###",
       "###^^^###",
       "###^l^###",
       "###l^l###",
       "###...###",
       "###.J.###",
       "#.......#",
       "####.####"],
      [("Qué pide", ["El MURO contra los limos de tierra que", "bajan rodando en grupo por una cuesta de", "tres de ancho, desde una boca en la peña."]),
       ("Sin flecha", ["Al pie de la cuesta, fuego + muro de lado", "a lado: los limos lo cruzan, arden (×2 al", "fuego) y no llegan abajo. Se sube entre tanda y tanda."]),
       ("Otra forma", ["El haz a lo largo de la cuesta quema a", "todos los de esa columna: también vale.", "Uno a uno con toque no da tiempo."]),
       ("Premio", ["Cofre arriba, junto a la boca (qué da,", "con el mapa jugado)."])],
      [((3, 5), (5, 5), NARANJA)], [(NARANJA, "fuego + muro (3 de ancho) al pie de la cuesta")],
      "Plantilla nueva con una boca que suelta limos de tierra cada pocos segundos cuesta abajo y un cofre arriba.",
      "Usar el muro con los enemigos de la zona (limos que no son de fuego), en un desvío opcional.",
      "Una cuesta de tierra de tres de ancho que sube a una boca en la peña; de ella bajan limos de tierra rodando, en tandas.",
      "Muro de fuego al pie de la cuesta: arden al cruzarlo. Entre tanda y tanda se sube y se abre el cofre.",
      "Qué falta: la boca que suelta limos en tandas y que rueden cuesta abajo, y que el muro les haga daño al cruzarlo.",
      {"existe": "Limos de tierra (débiles al fuego, ×2 sin partirse, del kit del Bosque 01), muro de 3 casillas que nace pegado.",
       "falta": "La boca que suelta limos en tandas y su rodar cuesta abajo (hoy los limos van a por la jugadora). Comprobar el daño del muro de fuego al cruzarlo.",
       "riesgo": "Que la boca no pare nunca y se haga pesado: un número fijo de tandas, o que se cierre al abrir el cofre.",
       "mejora": "Un retumbo y polvo en la boca antes de cada tanda: se sabe cuándo levantar el muro.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("contrafuego", "6 · El contrafuego (fuego + haz) · abre la cabaña",
      ["###########",
       "#zzzzzzzzz#",
       "#hhhhhhhhh#",
       "#pphhhhppp#",
       "#hhhhhhhhT#",
       "#hhhhhhhhh#",
       "#....J....#",
       "#####.#####"],
      [("Qué pide", ["DOMINAR el fuego: un zarzal cierra el paso a la", "cabaña, pero entre él y el castaño de Leonardo", "hay hierba seca. Si arde sin más, llega al castaño."]),
       ("Sin flecha", ["Primero el cortafuegos: haz de fuego a lo ancho", "del paso de hierba (4 casillas). Luego fuego al", "zarzal y retirarse: el incendio para en lo quemado."]),
       ("Si no", ["El fuego cruza la hierba y chamusca el castaño:", "la jugadora tiene que escapar y la hojarasca", "rebrota para volver a probar. Nada se pierde."]),
       ("Lo que cambia", ["El zarzal quemado queda quemado: el paso a la", "cabaña se abre para siempre y el prado se", "queda negro, con brotes, al volver."])],
      [((3, 3), (6, 3), ROJO), ((5, 2), (5, 1), NARANJA)],
      [(ROJO, "1 · haz a lo ancho del paso: cortafuegos"), (NARANJA, "2 · fuego al zarzal y retirarse")],
      "Plantilla nueva: zarzal que bloquea y arde, prado de hierba seca que propaga y el castaño que se chamusca (y se rehace) si el fuego le llega.",
      "Cerrar el Bosque 03 con lo que da nombre a la zona: el fuego transforma el escenario y la jugadora decide hasta dónde llega.",
      "Un prado de hierba seca entre un zarzal que cierra el paso a la cabaña y el castaño de Leonardo; el prado se estrecha en un paso de cuatro casillas.",
      "Haz de fuego a lo ancho del paso estrecho (cortafuegos), fuego al zarzal y salir del prado: el incendio quema el zarzal y se para en lo quemado.",
      "Qué falta: el zarzal como pieza, que la hierba quemada no vuelva a prender mientras dura el incendio y que la propagación se lea (humo que avanza).",
      {"existe": "Hierba que arde y propaga por ticks (estados del suelo: `PROPAGA_POR_TICK`, `MAX_ARDIENDO`), rastrojo quemado que se queda (fase 14.2), troncos que arden, propagan y dejan carbón, persistencia por banderas (colmena, árbol talable), enredadera que arde y se deshace.",
       "falta": "Zarzal: pieza que bloquea, arde y deja paso para siempre (bandera). Que la hierba quemada no prenda otra vez durante el incendio (hoy el suelo quemado dura 8 s). Castaño que se chamusca y rebrota. Topes de propagación propios del puzle.",
       "riesgo": "Los topes globales de propagación (rendimiento, 6/11) pueden cortar el incendio a medias y hacerlo ilegible: medir cuántas casillas arden a la vez. Que el incendio alcance a la jugadora sin aviso.",
       "mejora": "Viento suave hacia el norte (las copas ya se mecen): el humo enseña hacia dónde irá el fuego antes de encenderlo.",
       "coste": "alto", "recomendacion": "aceptar: es el que mejor cuenta la transformación del escenario"})

puzle("jabali_suelo", "E · El jabalí y el suelo (fuego + suelo) · épico",
      ["#############",
       "#ppppppppppp#",
       "#G....q....E#",
       "#ppppp.ppppp#",
       "#.....J.....#",
       "######.######"],
      [("Qué pide", ["El SUELO contra un enemigo: un jabalí de", "madera guarda un callejón de piedra y", "embiste siempre en recta por él."]),
       ("Sin flecha", ["Entrar al callejón, fuego + suelo a los pies", "y salir antes de que embista: al cruzar las", "brasas, la barda prende y cae aturdido."]),
       ("Lo que enseña", ["La trampa del Canouro con un enemigo de", "verdad. El muro de fuego también lo para,", "pero de frente y gastando más tinta."]),
       ("Premio", ["Cofre épico al fondo del callejón (qué da,", "cuando esté el mapa jugado)."])],
      [((6, 4), (6, 2), NARANJA)], [(NARANJA, "fuego + suelo (se planta a tus pies)")],
      "Plantilla nueva con un `jabali_madera` en un callejón de una casilla y un cofre épico detrás.",
      "Repetir la trampa del espantajo contra un enemigo antes del jefe.",
      "Un callejón de piedra. El jabalí espera en un extremo y el cofre está en el otro; se entra por un hueco a mitad.",
      "Fuego + suelo en el hueco y apartarse: el jabalí embiste, pisa las brasas, se le prende la barda y se le remata.",
      "Qué falta: que el fuego del suelo prenda la barda de madera al pisarlo y la plantilla.",
      {"existe": "`jabali_madera` (Verraco3D con barda de madera, débil al fuego), embestida en recta; el muro de fuego ya lo para (19/12).",
       "falta": "Que pisar fuego del suelo le prenda la barda y lo aturda (hoy el muro sí; el suelo no está comprobado). Plantilla y pruebas.",
       "riesgo": "Si embiste antes de que la jugadora salga del callejón, la arrolla: medir el tiempo entre que la ve y embiste.",
       "mejora": "Huellas de embestida y tierra levantada en el callejón: se lee por dónde va a pasar antes de entrar.",
       "coste": "medio", "recomendacion": "aceptar"})

ORDEN_TEXTOS = [
    ("Orden en el Bosque 03 (entra con fuego; flecha, haz, muro, rebote, buscar; 3 huecos)", [
        "Llegada por la senda de Sumicio  →  el arroyo se cruza por la pontella de Leonardo (sin puzle)",
        "→  cofre legendario: el SUELO (primer tercio)  →  1 La trampa en la senda (suelo, papel 1)",
        "→  cruce: 2 El sequeiro (suelo que dura, papel 2) y 3 El arcón de las colmenas (haz que calienta, papel 4)",
        "     desvíos: 5 La cuesta de los limos (muro) y E El jabalí y el suelo (épico)",
        "→  4 El paso de la niebla (haz y luz, papel 3)  →  con los cuatro papeles, la llave bajo el castaño",
        "→  6 El contrafuego: quemar el zarzal sin quemar el castaño  →  la cabaña (papel 5)  →  Cueva del Canouro"]),
    ("El arco de los bosques (Pablo, 19/12)", [
        "Bosque 01: usar los glifos  ·  Bosque 02: combinarlos  ·  Bosque 03 y Canouro: transformar el escenario y dominar el fuego.",
        "Aquí lo que se quema queda quemado: braseros de la niebla, arcón, zarzal. El mapa cambia y la jugadora decide hasta dónde."]),
    ("Cada forma, su uso", [
        "Suelo: trampa para lo que se mueve (1, E) y fuego que dura cuando te vas (2).",
        "Haz: calor sostenido (3) y alcance de 4 casillas para encender sin acercarse (4). Muro: tres de ancho contra un grupo (5)."]),
    ("Sin agua ni flecha (Pablo, 19/12)", [
        "El agua se da después del Canouro. Ningún puzle pide flecha; la flecha, el rebote y el buscar siguen para los combates."]),
    ("Enemigos (Pablo, 19/12)", [
        "Jabalíes de madera y limos elementales de agua y de tierra, ninguno de fuego. Sin goblins. Del Canouro, solo su rastro."]),
]


def lamina_orden():
    img = Image.new("RGB", (base.W, base.H), base.FONDO)
    d = ImageDraw.Draw(img)
    d.text((18, 12), "Bosque 03: orden de los puzles sin flecha", font=base.F_T, fill=base.TINTA)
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
    conceptos.append({"id": "orden", "titulo": "Orden: dónde va cada puzle, el suelo y los papeles", "nivel": NIVEL, "sala": 0,
                      "receta": "Receta nueva del Bosque 03 (algoritmo de bosque de molde, 60 × 44, lago al norte, cabaña a mano).",
                      "objetivo": "Aceptar el orden antes de montar el prototipo.",
                      "antes": "Propuesta del 19/12 (docs/CONCEPTO_BOSQUE03_2026-12-19.md) con los cambios de Pablo del mismo día.",
                      "solucion": "Suelo en el primer tercio, cuatro puzles con papel, dos desvíos y la cabaña al final. Sin agua.",
                      "reutilizacion_y_trabajo_pendiente": "Qué falta: la receta del nivel, la senda de Sumicio y el interior de la cabaña."})
    analisis["orden"] = {
        "existe": "Generador de bosque con ramales y lugares, salida con plantilla (la subida a Sumicio del Bosque 02), pieza `nota`, cofres con `glifo=`.",
        "falta": "La receta del Bosque 03, la llave que aparece con los cuatro papeles, el interior de la cabaña.",
        "riesgo": "Tres de los seis usan el suelo: si se sienten iguales, el sequeiro (suelo que dura) es el que más se aleja de la trampa.",
        "mejora": "Que desde el claro del suelo se vean a lo lejos las colmenas y el humo de la cabaña: se sabe adónde ir sin texto.",
        "coste": "grande", "recomendacion": "aceptar"}
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-19", "autor": "Claude", "titulo": "Bosque 03: puzles de fuego sin flecha (la senda del guardabosques)", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Siete puzles del Bosque 03 de fuego, sin flecha y sin agua (el agua se da tras el Canouro), y el orden. Plano de arriba en casillas, "
                           "el norte arriba; esquema, no el aspecto final. «Aceptado» = se monta así; «A cambiar» con el comentario; lo rechazado no se monta.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
