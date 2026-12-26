# -*- coding: utf-8 -*-
"""22/12/2026 · Tanda «gondemunde_salas2»: seis salas nuevas para Gondemunde, solo láminas (Pablo, playtest del 22/12: «Faltarian mas salas de puzzles por implementar»).

Nada de esto está montado: se valida antes en el laboratorio. Lo ya montado se llena o se vacía casi siempre; estas usan el agua para otra cosa: proteger, abrir camino, dar vapor,
arrastrar, medir y hacer crecer. Sin pesos (Pablo descartó la balanza) y sin sumar salas que el haz resuelva solo.
Usa el dibujo de tanda_conceptos_terrafina.py. Genera docs/conceptos/gondemunde_salas2: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_gondemunde_salas2.py
Abrir: tools\\revisar_puzles_gondemunde2.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (solo el dibujo: su main no corre al importarlo)

DEST = os.path.join(base.RAIZ, "docs", "conceptos", "gondemunde_salas2")
SUELO = (214, 204, 184)
AGUA = (90, 140, 190)
base.CASILLAS.update({
    "~": (AGUA, "", "agua"),
    "u": ((60, 66, 78), "", "canal seco"),
    "v": ((178, 132, 84), "tablas", "pasarela de tablas (arde)"),
    "z": ((112, 128, 66), "raiz", "raíces secas (arden)"),
    "b": ((150, 70, 44), "brasa", "suelo de brasas: quema"),
    "l": ((150, 70, 44), "limof", "limo de fuego"),
    "k": (SUELO, "caldera", "caldera con su hogar apagado"),
    "w": (SUELO, "rueda", "rueda de latón, con cadena a la reja"),
    "T": (AGUA, "tronco", "tronco que flota, encallado"),
    "g": ((112, 76, 46), "", "compuerta atada con una soga"),
    "c": (SUELO, "cuerda", "poste con la soga"),
    "D": ((92, 70, 52), "", "tapón del desagüe (madera, arde)"),
    "e": ((60, 66, 78), "", "desagüe"),
    "V": (AGUA, "marca", "vaso con dos marcas"),
    "a": (SUELO, "placa", "losa que abre el desagüe"),
    "q": (SUELO, "cantaro", "cántaro"),
    "A": ((112, 128, 66), "arbol", "árbol seco y sus raíces"),
    "Z": (AGUA, "pozo", "pozo del claustro"),
    "n": ((150, 144, 134), "", "sillar"),
})
_base = base.simbolo


def simbolo(d, cx, cy, s, t):
    r, T = t * 0.32, base.TINTA
    if s == "tablas":
        for k in (-0.9, -0.3, 0.3, 0.9):
            d.line([cx + k * r, cy - t / 2 + 2, cx + k * r, cy + t / 2 - 2], fill=(120, 82, 50), width=2)
    elif s == "raiz":
        d.line([cx - r, cy + r, cx - r * 0.2, cy - r * 0.2, cx - r * 0.6, cy - r], fill=(92, 70, 52), width=3)
        d.line([cx + r * 0.2, cy + r, cx + r * 0.6, cy, cx + r, cy - r], fill=(92, 70, 52), width=3)
    elif s in ("brasa", "limof"):
        for k, m in ((-0.8, 0.5), (0.1, -0.7), (0.8, 0.6)):
            d.ellipse([cx + k * r - 4, cy + m * r - 4, cx + k * r + 4, cy + m * r + 4], fill=(236, 130, 60))
        if s == "limof":
            d.ellipse([cx - r, cy - r * 0.7, cx + r, cy + r * 0.8], fill=(226, 92, 40), outline=T, width=2)
    elif s == "caldera":
        d.ellipse([cx - r, cy - r * 1.1, cx + r, cy + r * 0.5], fill=(176, 110, 70), outline=T, width=2)
        d.rectangle([cx - r * 0.7, cy + r * 0.6, cx + r * 0.7, cy + r * 1.2], fill=(70, 60, 54), outline=T)
    elif s == "rueda":
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(196, 160, 84), outline=T, width=2)
        d.line([cx - r, cy, cx + r, cy], fill=T, width=2)
        d.line([cx, cy - r, cx, cy + r], fill=T, width=2)
    elif s == "tronco":
        d.rounded_rectangle([cx - r * 1.3, cy - r * 0.6, cx + r * 1.3, cy + r * 0.6], 6, fill=(120, 82, 50), outline=T, width=2)
    elif s == "marca":
        d.line([cx - r, cy - r * 0.5, cx + r, cy - r * 0.5], fill=(236, 200, 120), width=3)
        d.line([cx - r, cy + r * 0.3, cx + r, cy + r * 0.3], fill=(236, 200, 120), width=3)
    elif s == "placa":
        d.ellipse([cx - r * 1.1, cy - r * 0.7, cx + r * 1.1, cy + r * 0.7], fill=(190, 186, 176), outline=T, width=2)
    elif s == "cantaro":
        d.ellipse([cx - r * 0.7, cy - r * 0.5, cx + r * 0.7, cy + r], fill=(190, 110, 60), outline=T, width=2)
        d.rectangle([cx - r * 0.3, cy - r, cx + r * 0.3, cy - r * 0.4], fill=(190, 110, 60), outline=T)
    elif s == "arbol":
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(92, 70, 52), outline=T, width=2)
        d.ellipse([cx - r * 0.5, cy - r * 0.5, cx + r * 0.5, cy + r * 0.5], outline=(178, 132, 84), width=2)
    elif s == "pozo":
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(236, 236, 236), width=3)
    else:
        _base(d, cx, cy, s, t)


base.simbolo = simbolo
FUEGO, AZUL, VERDE = base.NARANJA, (40, 90, 170), (40, 120, 110)
KIT = ["Fuego y agua; flecha, haz, muro y raido.", "De cofre: rebote, buscar y suelo."]
P = []


def puzle(pid, titulo, sitio, filas, textos, flechas, notas, receta, objetivo, sala, solucion, an):
    assert all(len(f) == len(filas[0]) for f in filas), pid
    P.append(dict(id=pid, titulo=titulo, sitio=sitio, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta, objetivo=objetivo, sala=sala, solucion=solucion, an=an))


puzle("gt_vigas", "1 · La pasarela y las raíces (el agua protege)", "Torre de Hedra, entre las dos tomas y la hiedra",
      ["####P####",
       "#..zzz..#",
       "#..zzz..#",
       "#___v___#",
       "#___v___#",
       "#___v___#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Qué se ve", ["Raíces secas cierran la puerta. Tocan la", "única pasarela, que es de tablas viejas."]),
       ("A · Mojar y quemar", ["Mojar las tablas y prender las raíces:", "el fuego llega a la pasarela y se para."]),
       ("B · Quemar y apagar", ["Prender las raíces y apagar las tablas", "antes de que caigan. Con prisa."]),
       ("Lo que enseña fallar", ["La pasarela arde y cae. Vuelve a su sitio", "al salir y entrar."])],
      [((3.7, 6), (3.7, 4), AZUL), ((4.3, 6), (4.3, 2), FUEGO)],
      [(AZUL, "A · mojar las tablas"), (FUEGO, "A y B · fuego a las raíces")],
      "Recoge T3 del inventario del 19/12 («primero mojar, luego quemar»). Pariente de `contrafuego` (aceptado).",
      "El agua no llena nada: protege lo que no quieres que arda.",
      "Pasarela de tablas sobre un vacío y, pegadas a su final, raíces secas que tapan la puerta.",
      "Mojar las tablas y quemar, o quemar y apagar a tiempo.",
      dict(existe="Raíces que arden y pasan el fuego, casillas mojadas que lo paran, vacío y pasarela.",
           falta="Una pasarela de tablas que arda y vuelva al recargar la sala. Medir si da tiempo a la vía B.",
           riesgo="Son dos ideas, no tres. Y si la pasarela cae, tiene que volver sola: es el camino de subida.",
           mejora="Que las tablas mojadas se vean oscuras y goteen.", coste="medio", recomendacion="aceptar"))

puzle("gt_cocinas", "2 · Las cocinas (el agua abre camino)", "Prisión Moura, puerta nueva en la galería sur",
      ["#########",
       "####C####",
       "#.......#",
       "#bbbbbbb#",
       "#bbblbbb#",
       "#bbbbbbb#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Qué se ve", ["El hogar se desbordó y el suelo son", "brasas. Un limo de fuego vive en ellas."]),
       ("La idea", ["Las brasas mojadas se apagan, pero las", "de al lado las vuelven a prender en 6 s."]),
       ("A · Una franja", ["Dos muros de agua seguidos hacen un", "pasillo ancho: tarda más en cerrarse."]),
       ("B · A saltos", ["Flecha, avanzar, flecha. Barato en tinta,", "pero el limo te alcanza en medio."]),
       ("C · Quitar la causa", ["Matar al limo con agua: sin él, las", "brasas apagadas ya no se reavivan."])],
      [((3, 6.6), (3, 3), AZUL), ((5, 6.6), (4.2, 4.3), VERDE)],
      [(AZUL, "A y B · apagar brasas"), (VERDE, "C · agua al limo")],
      "C7 del inventario. Usa `brasa_y_agua` y `cb_brasa_placa_pinchos` (aceptados).",
      "Elegir la forma del hechizo por el camino que deja, con un enemigo que aprieta.",
      "Cocina de la prisión con tres filas de brasas y un limo de fuego que las reaviva. El cofre, detrás.",
      "Franja de muros, avanzar a flechas, o eliminar al limo y apagar con calma.",
      dict(existe="Brasas que queman y se apagan con agua, limo de fuego al que daña el agua.",
           falta="Que las brasas vecinas y el limo reaviven las apagadas a los 6 s.",
           riesgo="El haz puede abrir un pasillo entero de una vez. Con el pasillo de una casilla y 6 s, hay que correr: medirlo.",
           mejora="Vapor corto al apagar cada brasa.", coste="medio", recomendacion="aceptar"))

puzle("gt_caldera", "3 · La caldera de la torre (agua y fuego hacen vapor)", "Torre de Hedra, planta nueva sobre el tapón de cal",
      ["####P####",
       "#..kw...#",
       "#.......#",
       "#.......#",
       "#.......#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Qué se ve", ["Una caldera vacía, un caño que va a una", "rueda y una cadena de la rueda a la reja."]),
       ("A · Como se hacía", ["Agua a la caldera y fuego al hogar: hierve,", "el vapor mueve la rueda y sube la reja."]),
       ("B · Tu propio vapor", ["Agua en el suelo bajo la rueda y fuego", "encima: la nube también la empuja."]),
       ("Lo que enseña fallar", ["Fuego sin agua: el hogar arde y no pasa", "nada. Agua sin fuego: solo está llena."]),
       ("Glifos", KIT)],
      [((3.2, 5.6), (2.8, 1.4), AZUL), ((3.7, 5.6), (3.2, 1.5), FUEGO), ((4.6, 5.6), (4.2, 1.8), VERDE)],
      [(AZUL, "A · agua a la caldera"), (FUEGO, "A · fuego al hogar"), (VERDE, "B · agua y fuego bajo la rueda")],
      "T4 del inventario. Sale de `lf_molinillo_vapor`, que solo pide fuego.",
      "Combinar los dos elementos en vez de usarlos por turnos.",
      "Una caldera con su hogar, un caño de cobre, una rueda y la reja, en fila y a la vista contra el fondo.",
      "Llenar y encender la caldera, o hacer vapor bajo la rueda.",
      dict(existe="Hogar, caño, rueda de latón con cadena y reja (`lf_molinillo_vapor`). El vapor de agua y fuego ya existe en el suelo.",
           falta="Que la caldera empiece vacía y haya que llenarla, y que la nube de vapor del suelo empuje la rueda.",
           riesgo="Son dos ideas, no tres. Si hiciera falta otra, un cántaro de agua en la sala.",
           mejora="Que se oiga hervir antes de que gire.", coste="medio", recomendacion="aceptar"))

puzle("gt_tronco", "4 · El tronco a la deriva (el agua arrastra)", "Exterior, la acequia del molino",
      ["#####P#####",
       "#.........#",
       "#.........#",
       "g~~~~~n~~D#",
       "g~T~~~~~~De",
       "#c........#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Qué se ve", ["Un canal que no se vadea y, encallado", "arriba, un tronco. A la mitad, el canal se", "estrecha entre dos sillares."]),
       ("A · Soltar la acequia", ["Quemar la soga: la corriente lleva el", "tronco hasta los sillares y ahí se cruza."]),
       ("B · Hacer tú la corriente", ["Agua en la cabecera: empuja el tronco", "a golpes, un poco cada vez."]),
       ("C · Vaciar el canal", ["Quemar el tapón del desagüe y cruzar", "por el fondo."]),
       ("Lo que enseña fallar", ["Con el desagüe abierto antes, el tronco", "queda en seco donde estaba."])],
      [((3.6, 6.6), (1.2, 5), FUEGO), ((4.6, 6.4), (1, 3.9), AZUL), ((6.2, 6.4), (9, 4), VERDE)],
      [(FUEGO, "A · fuego a la soga"), (AZUL, "B · agua en la cabecera"), (VERDE, "C · fuego al tapón")],
      "Nuevo. Une el flotador con corriente y la compuerta atada.",
      "Mover una cosa con el agua, no llenar.",
      "Acequia ancha con un tronco encallado, una compuerta atada arriba y un desagüe tapado abajo.",
      "Soltar la acequia, empujar el tronco con agua propia o vaciar el canal.",
      dict(existe="Troncos que flotan y a los que arrastra la corriente (probado en `prueba_flotador`), compuerta con soga, desagüe con tapón de madera.",
           falta="Que el tronco se detenga en los sillares y se pueda pisar. Medir si el agua propia hace corriente bastante para la vía B.",
           riesgo="Es la más incierta: si el tronco no para siempre en el mismo sitio, falla el cruce.",
           mejora="Que el tronco gire y encaje con un golpe sordo.", coste="grande", recomendacion="aceptar"))

puzle("gt_vaso", "5 · El vaso del aljibero (medir)", "Barrio, quinta puerta: la casa del aljibero",
      ["#########",
       "##C######",
       "##P######",
       "#.......#",
       "#..V#e..#",
       "#.......#",
       "#....a..#",
       "#...J...#",
       "####.####"],
      [("Qué se ve", ["Un vaso con dos marcas y un flotador. La", "reja abre si el agua queda entre las dos."]),
       ("A · Con mano", ["Toques o flechas de agua: cada uno sube", "un dedo. Se cuenta."]),
       ("B · Pasarse y bajar", ["Llenar de golpe y pisar la losa: el", "desagüe baja el agua. Soltar a tiempo."]),
       ("C · Que lo baje el calor", ["Fuego al vaso pasado: se evapora un", "poco con cada golpe."]),
       ("Lo que enseña fallar", ["Un haz largo se pasa siempre: aquí", "gana el hechizo pequeño."])],
      [((3.4, 6.7), (3, 4.4), AZUL), ((4.4, 6.8), (5, 6), VERDE)],
      [(AZUL, "A · agua, poco a poco"), (VERDE, "B · pisar la losa")],
      "Mejora `lm_ni_una_gota` (lámina de Pablo del 8/12, pendiente), con el sensor nuevo de flotador.",
      "La medida justa que tenía la balanza, pero con agua y sin pesos.",
      "Casa pequeña: un vaso de piedra con dos marcas de bronce, su desagüe y una losa.",
      "Contar toques, o pasarse y bajar el nivel con la losa o con fuego.",
      dict(existe="Casi todo: vaso, desagüe con losa, sensor con flotador que abre solo dentro de la medida.",
           falta="Pintar la segunda marca en el sensor y que el fuego evapore el vaso.",
           riesgo="Si el margen es estrecho, cansa. Se empieza ancho y se ajusta jugando.",
           mejora="Que el flotador tiemble dentro de la medida.", coste="pequeño", recomendacion="aceptar"))

puzle("gt_arbol", "6 · El árbol del claustro (el agua hace crecer)", "Claustro de Gondemunde, a la vista desde el principio",
      ["###########",
       "#C..___...#",
       "#...___...#",
       "#...___.A.#",
       "####___...#",
       "#.........#",
       "#..Z.n....#",
       "#.....J.q.#",
       "#####.#####"],
      [("Qué se ve", ["Un árbol seco junto a un derrumbe, con", "las raíces asomadas al vacío. Detrás, un", "cofre al que no se llega."]),
       ("A · Agua tuya", ["Regar las raíces: crecen y tienden un", "puente vivo sobre el derrumbe."]),
       ("B · Agua del pozo", ["Con la prisión arreglada, llenar el", "cántaro en el pozo y llevarlo."]),
       ("C · Agua que corre", ["El pozo lleno rebosa: apartar el", "sillar y el agua llega sola al árbol."]),
       ("Lo que cambia", ["El árbol florece y se queda así: el", "claustro ya no está muerto."])],
      [((6.4, 6.6), (8, 3.5), AZUL), ((3.5, 6), (8, 6.8), VERDE)],
      [(AZUL, "A · regar"), (VERDE, "B · cántaro lleno en el pozo")],
      "H4 del inventario (árbol joven de Giamonios).",
      "Una recompensa que se ve en el centro del nivel y lo cambia para siempre.",
      "El árbol seco del claustro, un derrumbe y un cofre al otro lado.",
      "Regar con cualquier forma, llevar el agua en el cántaro o dejar que rebose el pozo.",
      dict(existe="Raíces que al regarlas tienden el paso (la hiedra de la torre), cántaro, pozo que se llena.",
           falta="El árbol que pasa de seco a florido, y decidir el sitio exacto en el claustro.",
           riesgo="Con cualquier agua se resuelve: es una sorpresa agradable, no un reto.",
           mejora="Pájaros y pétalos al volver a pasar.", coste="medio", recomendacion="aceptar"))


def main():
    os.makedirs(DEST, exist_ok=True)
    con = []
    for p in P:
        base.lamina(p["titulo"], p["filas"], p["textos"], p["flechas"], p["notas"]).save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        con.append(dict(id=p["id"], titulo=p["titulo"], nivel="Gondemunde · " + p["sitio"], sala=0, receta=p["receta"], objetivo=p["objetivo"], antes=p["sala"], solucion=p["solucion"],
                        reutilizacion_y_trabajo_pendiente="Falta: " + p["an"]["falta"]))
    for n, d in (("conceptos", dict(puzzles=con)),
                 ("analisis", dict(fecha="2026-12-22", autor="Claude", titulo="Gondemunde: seis salas nuevas", juego=False, etiqueta_recomendacion="Claude recomienda",
                                   nota="Solo láminas: no hay nada montado ni medido. En ninguna se llena una pila sin más: el agua protege, abre camino, da vapor, arrastra, se mide o hace crecer. "
                                        "Plano de arriba en casillas, el norte arriba.", puzles={p["id"]: p["an"] for p in P}))):
        with open(os.path.join(DEST, n + ".json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(d, f, ensure_ascii=False, indent=1)
    print(len(P), "láminas en", DEST)


if __name__ == "__main__":
    main()
