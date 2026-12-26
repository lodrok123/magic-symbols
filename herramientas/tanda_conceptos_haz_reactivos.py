# -*- coding: utf-8 -*-
"""Tanda de conceptos «haz_reactivos» (19/12/2026): puzles con ELEMENTOS REACTIVOS que ya existen, pensados para el haz.

Pablo (19/12): «Crea conceptos para elementos reactivos con haz para añadirlos como puzzles». Parte de la regla del haz (DIARIO 18/12):
haz de 4 casillas fijo que toca TODO lo de su línea; sostenido = más de lo mismo (fuego calienta, agua llena, tierra vuelve a empujar).
Las piezas salen de docs/MATRIZ_REACTIVOS.md (lo que cada reactivo hace con cada elemento, medido). No repite lo que ya tiene lámina o plantilla:
sello de cera, mazo, escudo de madera, fila que se apaga (haz_y_flecha); cubo, foso, balanza, rocas, limos (haz_por_elemento); choque térmico y raíz
sedienta (catálogo). Dos ideas de fondo: «toda la fila a la vez» (lo que la flecha no puede) y «sostener cambia el resultado» (secar antes de
arder, mantener el molino, alargar el vapor).
Usa las láminas de `tanda_conceptos_terrafina.py`. Genera docs/conceptos/haz_reactivos: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_haz_reactivos.py
Abrir: tools\\revisar_conceptos_haz_reactivos.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (láminas, leyenda y colores)

RAIZ = base.RAIZ
DEST = os.path.join(RAIZ, "docs", "conceptos", "haz_reactivos")
NIVEL = "Demo (fuego, agua y tierra): cueva, bosque o ruinas según la pieza"

base.CASILLAS.update({
    "~": ((96, 150, 205), "", "agua"),
    "w": ((70, 120, 80), "S", "seto empapado (gotea)"),
    "g": ((150, 170, 90), "b", "baba (blanda; seca se rompe)"),
    "M": ((214, 204, 184), "M", "molino de agua"),
    "R": ((214, 204, 184), "R", "reja (la sube un mecanismo)"),
    "n": ((120, 96, 70), "n", "bancal con semilla (se riega)"),
    "q": ((150, 120, 80), "", "tramo del puente de raíces (crece)"),
    "V": ((120, 170, 90), "V", "respiradero: seta que exhala veneno"),
    "Z": ((180, 200, 230), "Z", "cristal que late al golpearlo"),
    "T": ((214, 204, 184), "T", "tinaja con agua (la tierra la vuelca)"),
    "Q": ((140, 128, 110), "", "canal seco"),
    "U": ((214, 204, 184), "U", "cuenco que se llena (abre la reja)"),
    "K": ((170, 120, 90), "K", "caldera de niebla"),
    "D": ((214, 204, 184), "D", "trampa de flechas (dispara a lo largo de la fila)"),
})

AZUL, MARRON, ROJO = (60, 120, 200), (150, 100, 50), (196, 70, 52)

PUZLES = []


def puzle(pid, titulo, filas, textos, flechas, notas, receta, objetivo, antes, solucion, falta, an):
    PUZLES.append(dict(id=pid, titulo=titulo, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta,
                       objetivo=objetivo, antes=antes, solucion=solucion, falta=falta, an=an))


# 1 · fuego: sostener para secar ----------------------------------------------------------------------------------------------
puzle("seto_empapado", "1 · El seto empapado (fuego: secar y luego arder)",
      ["#############",
       "#####C#######",
       "#####w#######",
       "#...........#",
       "#...........#",
       "#....J......#",
       "######.######"],
      [("Qué pide", ["Un seto chorreando tapa el paso al cofre.", "Mojado no arde: una flecha de fuego solo", "lo hace humear."]),
       ("Sostener = secar", ["Haz de fuego sostenido: primero suelta", "vapor y deja de gotear (≈ 1,5 s); si sigues,", "prende y se consume."]),
       ("Se lee", ["Gotea = mojado. Vapor = secándose. Sin", "gotas y con chispas = ya arde."]),
       ("Qué enseña", ["Que el calor del haz se acumula y cambia", "las cosas por pasos, no solo enciende."])],
      [((5, 5), (5, 2.1), ROJO)], [(ROJO, "fuego + haz sostenido: seca y quema")],
      "Seto `mojable=si` (`Reactivo3D` de tipo seto) que empieza empapado; el gancho de calor del haz sostenido (`calentar(segundos, elemento)`).",
      "Dar al calor del haz un paso intermedio visible (secar) en una pieza que ya existe y se entiende sola.",
      "Un pasillo estrecho al norte tapado por un seto que gotea; detrás asoma un cofre.",
      "Fuego + haz al seto y mantener ≈ 2,5 s: se seca y arde; el paso queda libre.",
      "Qué falta: el estado «empapado» de inicio en el seto y que el calor acumulado lo seque antes de prender.",
      {"existe": "El seto que arde, el seto `mojable=si` (2 plantillas: dragon_seto_cofre, lf_mecha_bifurcada), el gancho de calor del haz sostenido.",
       "falta": "Clave `empapado=si` (gotea, no arde); `calentar(segundos, elemento)` en el seto: los primeros ≈ 1,5 s lo secan (vapor) y luego arde como siempre. La flecha de fuego solo humea.",
       "riesgo": "La matriz dice que hoy el seto mojable «dice que reacciona al agua y no cambia nada»: hay que arreglar esa previsión, o la jugadora verá que el agua tampoco hace nada.",
       "mejora": "Si lo vuelves a mojar a medio secar, vuelve a gotear: el agua y el fuego se contestan.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# 2 · fuego + tierra: la fila de babas ------------------------------------------------------------------------------------------
puzle("babas_en_fila", "2 · El pasillo de baba (fuego seca, tierra rompe)",
      ["#############",
       "#####.C.#####",
       "######g######",
       "######g######",
       "######g######",
       "#...........#",
       "#.....J.....#",
       "######.######"],
      [("Qué pide", ["Tres babas taponan un pasillo, una detrás", "de otra. Blandas, la tierra rebota en", "ellas; secas, se rompen."]),
       ("Paso 1 · fuego", ["Haz de fuego por el pasillo: seca las", "TRES a la vez (se agrietan y se aclaran)."]),
       ("Paso 2 · tierra", ["Haz de tierra: las púas recorren el", "pasillo y rompen las tres secas de golpe."]),
       ("Con flechas no", ["La flecha seca o rompe la primera; las de", "detrás quedan tapadas y se ablandan."])],
      [((6, 6), (6, 2.1), ROJO), ((5.7, 6), (5.7, 2.1), MARRON)], [(ROJO, "1 · fuego + haz: seca la fila"), (MARRON, "2 · tierra + haz: rompe la fila")],
      "Baba (`baba`: el fuego la seca, la tierra rompe la seca) y el haz de fuego y el de púas, que tocan todo lo de su línea.",
      "Usar dos páginas de haz seguidas sobre la misma fila: la flecha no llega a las de detrás.",
      "Un pasillo de una casilla con tres tapones de baba verde uno tras otro; al fondo, el cofre.",
      "Fuego + haz por el pasillo (secas las tres) y luego tierra + haz (rotas las tres).",
      "Qué falta: comprobar que el haz seca y rompe cada baba de la línea, que la baba seca vuelva a ablandarse a los ≈ 15 s y la plantilla con `; prueba`.",
      {"existe": "La baba (seca con fuego, rota con tierra si está seca; plantilla humo_y_baba), el haz de fuego y el de púas, que atraviesan.",
       "falta": "Que una baba seca vuelva a ablandarse con el tiempo (así la flecha no basta). Medir que el haz toca las tres. Plantilla y pruebas.",
       "riesgo": "Si la baba seca no se ablanda, tres flechas de fuego y tres de tierra también lo resuelven: hace falta el reloj.",
       "mejora": "Que la baba seca cruja al pisar cerca: se oye que ya está lista.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# 3 · agua: mantener el molino --------------------------------------------------------------------------------------------------
puzle("molino_sube_reja", "3 · El molino que sube la reja (agua: mantener)",
      ["######R######",
       "#...........#",
       "#..~~~~~....#",
       "#..~~M~~....#",
       "#..~~~~~....#",
       "#...........#",
       "#....J......#",
       "######.######"],
      [("Qué pide", ["Un molino en una poza quieta (sin", "corriente). Su eje enrolla la cuerda de la", "reja: mientras gira, la reja sube."]),
       ("Sostener = girar", ["Haz de agua sostenido a las palas: el", "chorro lo hace girar y la reja sube poco a", "poco (≈ 3 s hasta arriba)."]),
       ("Al soltar", ["El molino frena y la reja baja despacio.", "Arriba del todo se traba (un pestillo)."]),
       ("Con flecha", ["Cada flecha da medio giro: la reja sube", "un palmo y vuelve a bajar."])],
      [((5, 6), (5, 3.1), AZUL)], [(AZUL, "agua + haz sostenido: hace girar el molino")],
      "Molino de agua (`Molino3D`, `molino_partes hechizo=si`: un golpe de agua lo engrana) con el torno de la reja; el haz de agua sostenido como chorro.",
      "Que el agua sostenida sirva también para mover mecanismos, no solo para llenar.",
      "Una poza en medio de la sala con un molino parado; su eje sale hasta el pórtico de la reja.",
      "Agua + haz a las palas y mantener ≈ 3 s: la reja sube hasta el pestillo y se queda.",
      "Qué falta: que el haz de agua sostenido empuje la rueda como una corriente (por paso) y que el molino enrolle la reja con pestillo arriba.",
      {"existe": "El molino con giro realista por corriente y el molino por partes que engrana con un golpe de agua; el torno de dos marchas y las rejas de cuerda.",
       "falta": "El chorro del haz como corriente del molino (gancho por paso, como `llenar_chorro`), la reja enrollada en el eje y el pestillo arriba.",
       "riesgo": "Se parece al cubo del contrapeso (llenar y sube la reja): aquí lo nuevo es que al soltar se para. Si la reja baja rápido, frustra: que baje en ≈ 6 s.",
       "mejora": "Que la poza haga espuma donde pega el chorro: se ve dónde apuntar.",
       "coste": "medio", "recomendacion": "aceptar"})

# 4 · agua: regar la fila -------------------------------------------------------------------------------------------------------
puzle("bancales_en_fila", "4 · Las tres raíces del puente (agua: regar la fila)",
      ["#############",
       "#.....C.....#",
       "#_____q_____#",
       "#_____q_____#",
       "#...........#",
       "#.J.nnn.....#",
       "######.######"],
      [("Qué pide", ["Una sima. Un puente de raíces solo crece", "si sus TRES bancales germinan a la vez", "(sostienen el puente entre los tres)."]),
       ("Haz de agua", ["Los bancales están en fila: el haz de", "agua los riega a la vez y el puente crece", "sobre la sima."]),
       ("Con flecha no", ["Un bancal regado solo brota y se seca a", "los pocos segundos si los otros no brotan."]),
       ("Qué enseña", ["Haz = toda la fila a la vez, también con", "agua. Sale después de «La raíz sedienta»."])],
      [((2, 5), (6.1, 5), AZUL)], [(AZUL, "agua + haz: riega los tres bancales")],
      "Bancales (`bancal`: el agua los hace germinar) y el puente de raíces (`puente ... estilo=raices tendido_si=…`), como en raiz_sedienta.",
      "Llevar el «toda la fila a la vez» al agua con piezas que ya tienen plantilla.",
      "Una sima ancha; en la orilla de este lado, tres bancales con semilla en fila; el cofre, enfrente.",
      "Agua + haz a lo largo de los bancales: germinan los tres y el puente cruza la sima.",
      "Qué falta: la condición «los tres germinados» del puente y que un bancal solo se marchite si los otros no brotan en ≈ 4 s.",
      {"existe": "El bancal que germina con agua y el puente de raíces que crece con su bandera (plantillas puente_raices y raiz_sedienta).",
       "falta": "Que el puente pida varias banderas a la vez (`tendido_si` con «y») y que un bancal regado se marchite si no lo acompañan los demás a tiempo.",
       "riesgo": "Hay que comprobar que el haz de agua no se corta en el primer bancal (se corta en enemigos y muros, no en piezas del suelo).",
       "mejora": "Que las tres raíces se trencen al crecer: se ve que las tres sostienen el puente.",
       "coste": "medio", "recomendacion": "aceptar"})

# 5 · agua: apagar la fila de respiraderos -------------------------------------------------------------------------------------
puzle("respiraderos_en_fila", "5 · El pasillo de las setas venenosas (agua: apagar la fila)",
      ["######P######",
       "######.######",
       "######V######",
       "######V######",
       "######V######",
       "#...........#",
       "#.....J.....#",
       "######.######"],
      [("Qué pide", ["Tres setas venenosas en un pasillo que", "exhalan por turnos: siempre hay nube en", "alguna casilla."]),
       ("Haz de agua", ["El haz apaga las TRES a la vez (se oscurecen", "y dejan de hincharse) durante ≈ 5 s: da", "tiempo a cruzar."]),
       ("Con flecha", ["Apaga una; las otras dos siguen. Se puede", "cruzar con mucho tino, pero cuesta vida."]),
       ("Fuego no", ["Prende el gas de la primera, pero las", "otras siguen exhalando."])],
      [((6, 6), (6, 2.1), AZUL)], [(AZUL, "agua + haz: apaga las tres setas")],
      "Respiraderos (`respiradero`: el agua los apaga y vuelven solos; el fuego prende su gas), en el pasillo de una casilla.",
      "Un paso de travesía con el haz de agua: toda la fila apagada da una ventana para pasar.",
      "Un pasillo largo con tres setas verdes que se hinchan y sueltan nubes por turnos.",
      "Agua + haz por el pasillo: las tres se apagan unos 5 s; cruzar andando.",
      "Qué falta: medir que el haz apaga las tres, ajustar el tiempo apagado (≈ 5 s) y la plantilla con `; prueba` (con flecha cuesta vida).",
      {"existe": "El respiradero completo (apagado por agua, vuelve solo, aviso al hincharse) y tres plantillas que lo usan (setas_veneno, rv14_setas_veneno, rg_puerta_escucha).",
       "falta": "Solo la sala y medir el tiempo apagado con el haz; quizá una clave para el tiempo apagado por sala.",
       "riesgo": "Si el tiempo apagado es largo, tres flechas seguidas también valen: que ≈ 5 s sea justo para tres flechas y holgado para el haz.",
       "mejora": "Que al apagarse las setas goteen y bajen el sombrero: se ve de lejos cuáles están apagadas.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# 6 · cualquier elemento: los cristales a la vez -------------------------------------------------------------------------------
puzle("cristales_a_la_vez", "6 · Los tres cristales a la vez (haz: simultáneo)",
      ["######R######",
       "#...........#",
       "#.....Z.....#",
       "#.....Z.....#",
       "#.....Z.....#",
       "#...........#",
       "#.....J.....#",
       "######.######"],
      [("Qué pide", ["Tres cristales en fila. Cada uno late un", "momento (≈ 1 s) al recibir un golpe. La", "reja sube si laten LOS TRES a la vez."]),
       ("Haz", ["Cualquier haz por la fila los toca a la", "vez: laten juntos y la reja sube. Vale con", "fuego, agua o tierra."]),
       ("Con flecha no", ["La flecha da en el primero; cuando llega", "la siguiente, ya se ha apagado."]),
       ("Qué enseña", ["La regla pura del haz: toda la línea a la", "vez. Va pronto, antes de las de calor."])],
      [((6, 6), (6, 2.1), (120, 120, 130))], [((120, 120, 130), "cualquier elemento + haz: laten a la vez")],
      "Cristales (`cristal`: laten con cualquier golpe) y una regla de Puzle3D que pide los tres latiendo a la vez.",
      "Enseñar en limpio que el haz toca toda la línea a la vez, sin depender del elemento.",
      "Una sala con tres cristales en columna delante de la reja; al tocarlos se iluminan un instante.",
      "Cualquier elemento + haz por la columna: laten juntos y la reja sube.",
      "Qué falta: la condición «laten a la vez» (ventana de 1 s) y comprobar que el agua no se para en el primero.",
      {"existe": "El cristal que late con fuego, agua y tierra (`cristal cada=0`, señal `late`).",
       "falta": "Una condición de simultaneidad: los tres con `late` dentro de una ventana corta (un contador con plazo o una regla `a_la_vez`).",
       "riesgo": "Si el haz de agua se corta en el primer cristal, solo vale con fuego y tierra. Si los cristales están muy juntos, una explosión los toca a los tres.",
       "mejora": "Que los tres latan con un tono musical que sube: juntos suenan como un acorde.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# 7 · tierra: volcar la fila de tinajas ----------------------------------------------------------------------------------------
puzle("tinajas_al_canal", "7 · Las tinajas del canal (tierra: volcar la fila)",
      ["######R######",
       "#.....U.....#",
       "#.....Q.....#",
       "#.....T.....#",
       "#.....T.....#",
       "#.....T.....#",
       "#...........#",
       "#.....J.....#",
       "######.######"],
      [("Qué pide", ["Tres tinajas de agua en fila sobre un", "canal seco que baja a un cuenco. La reja", "sube con el cuenco lleno (tres tinajas)."]),
       ("Haz de púas", ["Las púas vuelcan las TRES hacia delante a", "la vez: el agua corre por el canal y llena", "el cuenco."]),
       ("Con flecha", ["Vuelca la primera hacia la segunda: se", "derrama fuera y el cuenco no se llena."]),
       ("Qué enseña", ["Las púas no solo empujan rocas: vuelcan", "cosas, y el agua hace el resto."])],
      [((6.3, 7), (6.3, 3.1), MARRON)], [(MARRON, "tierra + haz: vuelca las tres tinajas")],
      "Tinajas que la tierra vuelca hacia donde golpeas (`tinaja vuelca=si canal=…`), un canal y un cuenco o nivel que abre la reja.",
      "Que el haz de púas tenga otro verbo con reactivos: volcar, y encadenar con el agua.",
      "Un canal seco que baja hacia un cuenco junto a la reja; encima del canal, tres tinajas en fila.",
      "Tierra + haz a lo largo de las tinajas: las tres se vuelcan, el agua llega al cuenco y la reja sube.",
      "Qué falta: que las púas vuelquen todas las tinajas de la línea, que el agua de las tres sume en el cuenco y que la flecha no baste.",
      {"existe": "La tinaja que vuelca con tierra (`tinaja_vuelca`) y echa agua a su canal; el cuenco y el nivel que abren cosas.",
       "falta": "Que el haz de púas vuelque cada tinaja de la línea, el cuenco que pide tres porciones de agua y el derrame fuera si se vuelca una contra otra.",
       "riesgo": "Se parece a «Las dos rocas en fila» (misma idea con otra pieza). La regla de la flecha (vuelca la primera contra la segunda) es nueva y hay que hacerla legible.",
       "mejora": "Que el canal se oscurezca al mojarse: se ve cuánta agua ha llegado.",
       "coste": "medio", "recomendacion": "a cambiar (decidir si aporta frente a la fila de rocas)"})

# 8 · fuego: alargar el vapor --------------------------------------------------------------------------------------------------
puzle("cortina_de_vapor", "8 · La cortina de vapor (fuego: cuanto más, más dura)",
      ["#############",
       "######P######",
       "######.######",
       "#D..........#",
       "#....K......#",
       "#...........#",
       "#....J......#",
       "######.######"],
      [("Qué pide", ["Una trampa de flechas barre la fila que", "hay que cruzar. Al lado, una caldera fría", "que suelta niebla cuando está caliente."]),
       ("Sostener = más vapor", ["Haz de fuego sostenido a la caldera: la", "niebla dura tanto como el calor (≈ 2 s de", "haz = ≈ 6 s de niebla)."]),
       ("La trampa", ["Dentro de la niebla la trampa no ve: no", "dispara. Se cruza antes de que se disipe."]),
       ("Con flecha", ["La caldera se templa: un soplo de vapor", "que no da tiempo a cruzar."])],
      [((5, 6), (5, 4.1), ROJO)], [(ROJO, "fuego + haz sostenido: calienta la caldera")],
      "Caldera de niebla (`caldera niebla=si`: el fuego la calienta y suelta niebla al enfriarse) y la trampa de flechas.",
      "Que el calor acumulado se mida en tiempo de ayuda: cuanto más sostienes, más dura la niebla.",
      "Un pasillo que cruza una fila barrida por una trampa de flechas; junto a la trampa, una caldera de hierro.",
      "Fuego + haz a la caldera ≈ 2 s; la niebla tapa la fila y se cruza sin que dispare.",
      "Qué falta: que la niebla dure según el calor acumulado y que la trampa no dispare dentro de la niebla.",
      {"existe": "La caldera de niebla (se calienta con fuego, suelta niebla; tierra la abolla) y la trampa de flechas (el agua la apaga un rato).",
       "falta": "`calentar(segundos, elemento)` en la caldera con la niebla proporcional, y que la trampa de flechas no vea a través de la niebla.",
       "riesgo": "El agua apaga la trampa de flechas: hay otra salida (agua + flecha a la trampa). Vale si se acepta como segunda solución; si no, trampa de piedra que el agua no apaga.",
       "mejora": "Que el silbido de la caldera suba de tono mientras se calienta: se oye cuánta niebla habrá.",
       "coste": "medio", "recomendacion": "aceptar (con la trampa de agua como segunda solución)"})


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    for p in PUZLES:
        base.lamina(p["titulo"], p["filas"], p["textos"], p["flechas"], p["notas"]).save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": NIVEL, "sala": 0, "receta": p["receta"],
                          "objetivo": p["objetivo"], "antes": p["antes"], "solucion": p["solucion"],
                          "reutilizacion_y_trabajo_pendiente": p["falta"]})
        analisis[p["id"]] = p["an"]
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-19", "autor": "Claude", "titulo": "Reactivos con haz: toda la fila a la vez y sostener", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Ocho puzles con reactivos que ya existen (docs/MATRIZ_REACTIVOS.md): cinco de «toda la fila a la vez» (babas, bancales, setas, "
                           "cristales, tinajas) y tres de «sostener cambia el resultado» (seto empapado, molino, caldera de niebla). No repite las tandas "
                           "haz_y_flecha y haz_por_elemento ni el choque térmico. Plano de arriba en casillas, el norte arriba; esquema, no el aspecto final. "
                           "Haz de 4 casillas. «Aceptado» = se monta así; «A cambiar» con el comentario; lo rechazado no se monta.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
