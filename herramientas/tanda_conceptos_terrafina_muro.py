# -*- coding: utf-8 -*-
"""Tanda de conceptos «terrafina_muro»: el Muro se gana en la Cueva de Terra Fina (20/12/2026).

Decisiones de Pablo del 20/12 (DIARIO): el Brazal pasa a la cabaña del guardabosques y el Muro a la cueva, para que la pelea
con el Xigantón use el muro. En la cueva hay 2 huecos: el muro es de 2 glifos y los puzles van con 2 piezas («reduciendo
cantidades o distancias»). Propuesta: docs/PROPUESTA_MURO_TERRAFINA_2026-12-20.md (puzles 1-4, los que Pablo pidió).
Usa el dibujo de herramientas/tanda_conceptos_terrafina.py (plano en casillas, el norte arriba).
Genera docs/conceptos/terrafina_muro: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_terrafina_muro.py
Abrir: tools\\revisar_conceptos_terrafina_muro.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_terrafina as base  # noqa: E402  (solo el dibujo: su main no corre al importarlo)

from PIL import Image, ImageDraw  # noqa: E402

DEST = os.path.join(base.RAIZ, "docs", "conceptos", "terrafina_muro")
NIVEL = "Cueva de Terra Fina (recorrido del guion, cueva_terrafina_v3)"

SUELO = (214, 204, 184)
base.CASILLAS.update({
    "z": ((150, 112, 66), "", "raíz seca que rebrota (arde)"),
    "e": ((70, 120, 64), "", "enredadera (para la flecha, arde)"),
    "T": (SUELO, "T", "tótem que cuenta los braseros"),
    "M": ((232, 170, 140), "", "marca en el suelo: ponte aquí"),
    "N": ((120, 96, 120), "", "nicho alto de sillería"),
    "Q": ((120, 96, 120), "legendario", "cofre legendario (el Muro)"),
    "R": ((170, 166, 156), "R", "rostro de Giamonios"),
    "~": ((90, 140, 190), "", "pila de agua"),
    "n": ((176, 164, 140), "", "escalones al nicho"),
    "a": ((120, 114, 106), "", "arco medio enterrado (atrezo)"),
})

_simbolo_base = base.simbolo


def simbolo(d, cx, cy, s, t):
    if s == "legendario":
        r = t * 0.32
        d.rectangle([cx - r, cy - r * 0.7, cx + r, cy + r * 0.7], fill=(212, 160, 60), outline=base.TINTA, width=2)
        d.line([cx - r, cy - r * 0.1, cx + r, cy - r * 0.1], fill=base.TINTA, width=2)
    else:
        _simbolo_base(d, cx, cy, s, t)


base.simbolo = simbolo  # plano() y lamina() lo buscan en el módulo

ROJO = (196, 46, 36)          # muro de fuego (2 glifos)
NARANJA = base.NARANJA        # flecha de fuego
GRIS_TACHADO = (120, 104, 90)  # lo que no funciona

PUZLES = []


def puzle(pid, titulo, filas, textos, flechas, notas, receta, objetivo, antes, solucion, falta, an):
    PUZLES.append(dict(id=pid, titulo=titulo, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta,
                       objetivo=objetivo, antes=antes, solucion=solucion, falta=falta, an=an))


MURO = (ROJO, "muro de fuego (2 glifos)")
FLECHA = (NARANJA, "fuego + flecha")

# ------------------------------------------------------------------------------------------------ 1 · el cofre del rostro
puzle("rostro_muro", "1 · La sala del rostro: el cofre del nicho alto da el Muro",
      ["####...########",
       "####...#RR#####",
       "#.......~~...N#",
       "#.......~~..nQ#",
       "..a.........nN#",
       "#.............#",
       "#.............#",
       "###############"],
      [("Qué cambia", ["El cofre legendario del nicho alto daba", "el Brazal (ahora va a la cabaña).", "Ahora da el Muro (glifo=muro)."]),
       ("Cómo se lee", ["La ceremonia del cofre enseña el glifo", "y su trazo. La salida norte queda a", "un paso: la sala siguiente lo pide."]),
       ("Se va de aquí", ["La prueba de la guardia (3 rachas)", "se va con el Brazal a la cabaña."]),
       ("Nada más cambia", ["Rostro, pila, arco, escalones y luz", "del nicho, como en SalaCaraGiamonios."])],
      [], [],
      "Lugar único `lugar_sala_cara` (mapa SalaCaraGiamonios.txt): el cofre pasa de `da=brazal_resguardo:1` a `glifo=muro`.",
      "Dar el Muro en el centro de la cueva, en el cofre más solemne, antes de los puzles que lo piden y del Xigantón.",
      "Sala del rostro dormido de Giamonios con su pila; el cofre legendario en un nicho alto al que se sube por escalones.",
      "Subir al nicho y abrir el cofre: se gana el Muro.",
      "Qué falta: cambiar el `da` del cofre; quitar de aquí la prueba de la guardia (MS-532) y llevar el Brazal a la cabaña.",
      {"existe": "La sala como lugar único (SalaCaraGiamonios.txt) con su cofre legendario; cofres con `glifo=muro` (b1_piedra_muro lo usa en el Bosque 01).",
       "falta": "Cambiar el premio del cofre. El nicho alto (MS-532) sigue pendiente: pide altura +1 o una pieza de escalera.",
       "riesgo": "Ninguno de diseño. Si el nicho alto no llega a tiempo, el cofre en el suelo vale igual.",
       "mejora": "Que al abrirlo el chorro de la pila se aparte un instante y deje ver una línea de fuego en vertical tallada en la pared: el dibujo del glifo en la propia sala.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 2 · enseñar
puzle("raices_dos", "2 · Las raíces que rebrotan, de dos (enseñar el Muro)",
      ["###...###",
       "###.zz###",
       "###.MM###",
       "#.......#",
       "#.......#",
       "#...J...#",
       "####.####"],
      [("Qué enseña", ["El Muro recién ganado. No se sigue sin él."]),
       ("Cómo va", ["Dos raíces secas cierran el paso. Si no", "arden juntas (menos de 1 s), la que", "ardió rebrota. Con flechas, una a una,", "siempre rebrotan."]),
       ("Solución", ["Ponerse en la marca, pegada a las raíces,", "y lanzar fuego + muro de 2 glifos:", "prende las dos a la vez y caen."]),
       ("Pista", ["La marca del suelo, de 2 casillas, dice", "dónde ponerse (como la cortina de zarzas)."]),
       ("Premio", ["Paso hacia la sala central."])],
      [((3.6, 1), (5.4, 1), ROJO)], [MURO],
      "`muro_fuego_raices` (cueva, en «ajustes») con 2 raíces y la marca de `b1_cortina_zarzas` (aceptada). Va en el sitio de `tf_guardia_limos`, que pedía la guardia.",
      "Primer uso del Muro, justo después de ganarlo, con lo mínimo: dos raíces y dónde ponerse.",
      "Un paso de dos casillas cerrado por dos raíces secas; delante, una marca en el suelo.",
      "Fuego + muro de 2 glifos desde la marca: las dos raíces arden a la vez y no rebrotan.",
      "Qué falta: que el muro de 2 rayas cubra 2 casillas (hoy cubre 1); la plantilla de 2 raíces con su `; prueba` (solución con muro y `nada_flechas_rapidas`).",
      {"existe": "Pieza `seto … rebrota=$ID`, la plantilla de cueva `muro_fuego_raices` y la cortina del bosque con la marca en el suelo (aceptada el 17/12).",
       "falta": "El muro de 2 casillas en el código. Hoy 2 rayas dan 1 casilla (medido el 20/12): el puzle no se puede resolver hasta cambiarlo.",
       "riesgo": "Un muro de 2 no tiene centro. Hay que fijar hacia qué lado sale la segunda casilla; si no, se lanza bien y prende una sola raíz. La marca de 2 casillas debe coincidir con esa regla.",
       "mejora": "Que la raíz que rebrota lo haga con un chasquido y un brote verde visible: se entiende que hay que quemarlas juntas sin texto.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 3 · practicar
puzle("dos_braseros", "3 · Los dos braseros que se apagan (practicar, cofre común)",
      ["#######",
       "##BB###",
       "##MM..#",
       "#T....#",
       "#....C#",
       "#.....#",
       "...J...",
       "#######"],
      [("Qué practica", ["El Muro sin la pista del paso cerrado:", "en un ramal, con premio."]),
       ("Cómo va", ["Dos braseros de pie, juntos, que se", "apagan a los 1,5 s. El tótem los cuenta."]),
       ("Solución", ["Fuego + muro de 2 glifos delante de los", "dos: se encienden a la vez y aparece", "el cofre común."]),
       ("Por qué no vale otra cosa", ["Con flechas no da tiempo (1,5 s).", "El haz va en fila y el primer brasero", "de pie lo corta."])],
      [((1.6, 1), (3.4, 1), ROJO)], [MURO],
      "`b1_tres_braseros` (aceptada, bosque) pasada a cueva con 2 braseros `dura=1.5`, tótem y cofre común en vez del épico de tinta.",
      "Volver a usar el Muro sin que el puzle lo pida a gritos, y premiarlo.",
      "Ramal con dos braseros apagados juntos contra la pared norte y un tótem a un lado.",
      "Muro de 2 glifos delante de los braseros; el tótem cuenta dos y aparece el cofre.",
      "Qué falta: el muro de 2 casillas; la plantilla de cueva con su `; prueba`. Medir que dos flechas seguidas no llegan en 1,5 s.",
      {"existe": "`b1_tres_braseros` aceptada, braseros con `dura`, contador `modelo=totem`, cofres comunes `tabla:cofre_pequeno`.",
       "falta": "La plantilla de cueva y el muro de 2 casillas.",
       "riesgo": "Con solo 2 braseros, dos flechas muy rápidas podrían bastar (el comprobador mide 1 s entre flechas, más duro que lo real). Si pasa, bajar `dura` a 1,2 s.",
       "mejora": "Que los braseros se vean ya humeando (recién apagados): se entiende que se apagan solos antes de probar.",
       "coste": "pequeño", "recomendacion": "aceptar"})

# ------------------------------------------------------------------------------------------------ 4 · examinar y ensayar el jefe
puzle("brasero_enredaderas", "4 · El brasero tras las enredaderas (examinar, ensayo del Xigantón)",
      ["####...####",
       "####.P.####",
       "#....B....#",
       "#...ee....#",
       "#...MM....#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Qué enseña", ["La regla de la pelea con el Xigantón:", "la flecha se para en la enredadera;", "el muro la quema."]),
       ("Cómo va", ["Dos enredaderas como las del jefe tapan", "el brasero que abre la puerta. Una", "flecha choca contra ellas («¡Enredadera!»)."]),
       ("Solución", ["1. Muro de 2 glifos pegado a ellas:", "   las quema.", "2. Fuego + flecha al brasero:", "   la puerta se abre."]),
       ("Combina", ["Dos páginas seguidas: muro y flecha.", "Es lo que hará falta en la arena."])],
      [((3.6, 3), (5.4, 3), ROJO), ((5, 6), (5, 2), NARANJA)], [MURO, FLECHA],
      "Plantilla nueva de cueva: brasero que abre puerta (`braseros_puerta`, aceptada) y dos `Enredadera3D` del jefe como pieza de puzle.",
      "Llegar a la arena sabiendo ya qué hacer con las enredaderas del Xigantón, y combinar muro y flecha.",
      "Sala con una puerta al norte y su brasero apagado; delante del brasero, dos enredaderas vivas del jefe.",
      "Muro de 2 glifos contra las enredaderas (arden y caen); después, fuego + flecha al brasero.",
      "Qué falta: que `Enredadera3D` se pueda poner como pieza de mapa (hoy solo la saca el jefe), que no reviva y que pare la flecha fuera de la pelea; el muro de 2 casillas.",
      {"existe": "Enredaderas del jefe (`Enredadera3D`, `EnlaceEnredadera` es un reactivo que para la flecha y el muro las quema: `elemental_jefe.gd` §6), aviso «¡Enredadera!», `braseros_puerta` aceptada.",
       "falta": "Pieza de mapa `enredadera` (hoy solo la crea el jefe en `_brotar_enredaderas`), su `; prueba` y el muro de 2 casillas.",
       "riesgo": "Fuera del jefe la enredadera puede depender de él (curarle, el texto del aviso). Hay que separarla. Si el haz también las quema, el puzle se salta con el haz: está bien (es línea), pero entonces no examina solo el muro.",
       "mejora": "Usar las mismas enredaderas y el mismo sonido que en la arena: el reconocimiento al llegar al jefe es el premio.",
       "coste": "medio", "recomendacion": "aceptar"})

RECORRIDO_TEXTOS = [
    ("Camino principal con el Muro (20/12)", [
        "Boca  →  Grieta y brasero  →  Galería  →  Raíces dormidas  →  Puente",
        "→  Sala del rostro: el MURO  (puzle 1)",
        "→  Las raíces que rebrotan, de dos  (puzle 2, en lugar de La guardia y los limos)",
        "     ↳ ramal: Los dos braseros que se apagan  (puzle 3, cofre común)",
        "→  Sala central, primera visita",
        "     ↳ oeste: Galería minera  →  Vena recta: el Haz  →  vuelta con el Haz",
        "→  El brasero tras las enredaderas  (puzle 4, antes de la arena)",
        "→  Arena del Xigantón: muro de 2 glifos para aturdirlo, no dejarle beber",
        "     y quemar sus enredaderas  →  su cofre: el tercer hueco"]),
    ("Enseñar → practicar → examinar", [
        "2 enseña (no se sigue sin el muro) · 3 practica (ramal con premio)",
        "4 examina y combina con la flecha · la arena lo pide en combate"]),
    ("Lo que sale de la cueva", [
        "El Brazal y la prueba de la guardia: a la cabaña del guardabosques.",
        "La guardia y los limos (tf_guardia_limos): fuera; pedía la guardia."]),
    ("Antes de montar", [
        "El muro de 2 rayas tiene que cubrir 2 casillas (hoy cubre 1)."]),
]


def lamina_recorrido():
    img = Image.new("RGB", (base.W, base.H), base.FONDO)
    d = ImageDraw.Draw(img)
    d.text((18, 12), "Recorrido de la cueva con el Muro: dónde va cada puzle", font=base.F_T, fill=base.TINTA)
    y = 56
    for cab, lineas in RECORRIDO_TEXTOS:
        d.text((30, y), cab, font=base.F_N, fill=base.VERDE)
        y += 24
        for linea in lineas:
            d.text((40, y), linea, font=base.F_P, fill=base.TINTA)
            y += 21
        y += 10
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
    lamina_recorrido().save(os.path.join(DEST, "recorrido.jpg"), quality=90)
    conceptos.append({"id": "recorrido", "titulo": "5 · Recorrido: dónde va cada puzle del Muro", "nivel": NIVEL, "sala": 0,
                      "receta": "Receta `cueva_terrafina_v3`: el nodo `guar` pasa a las raíces de dos, un ramal nuevo con los dos braseros y una sala nueva antes del nodo `jefe`.",
                      "objetivo": "Aceptar el orden antes de tocar la receta.",
                      "antes": "Recorrido del guion del 16/12 con el Brazal en el rostro y la sala de la guardia.",
                      "solucion": "Muro en el rostro; enseñar justo después, practicar en un ramal, examinar antes de la arena.",
                      "reutilizacion_y_trabajo_pendiente": "Qué falta: la cueva de la ruta (Cueva_Terrafina) aún es la del 11/12 y no tiene la sala del rostro; esto se monta sobre el recorrido del guion."})
    analisis["recorrido"] = {
        "existe": "Receta `cueva_terrafina_v3` con el rostro, la sala central y la vena recta; la arena del Xigantón con charcas y enredaderas.",
        "falta": "El muro de 2 casillas; tres plantillas nuevas de cueva; quitar `tf_guardia_limos`.",
        "riesgo": "La cueva gana dos glifos seguidos (muro en el centro, haz al final): la vena recta y la sala central deben seguir pidiendo el haz para que no se olvide.",
        "mejora": "Que la arena del Xigantón tenga una marca de 2 casillas delante de cada charca, como la de los puzles: se entiende sin texto que el muro ahí le impide beber.",
        "coste": "medio", "recomendacion": "aceptar"}
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-20", "autor": "Claude", "titulo": "Cueva de Terra Fina: puzles del Muro", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "El Muro se gana en la cueva (decisión de Pablo, 20/12) y es de 2 glifos: los puzles van con 2 piezas. Plano de arriba en casillas, "
                           "el norte arriba; esquema, no el aspecto final. «Aceptado» = se monta así; «A cambiar» con el comentario; lo rechazado no se monta.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
