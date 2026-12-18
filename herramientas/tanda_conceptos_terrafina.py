# -*- coding: utf-8 -*-
"""Tanda de conceptos «terrafina_1612»: puzles nuevos del prototipo de la Cueva de Terra Fina (16/12/2026).

Guion de Pablo del 16/12 y sus respuestas a las dudas del prototipo (DIARIO, 16/12). Una lámina por puzle: plano de
arriba en casillas (el norte arriba), leyenda y, a la derecha, qué enseña, solución y premio. La última lámina es el
recorrido entero, para aceptar el orden antes de escribir la receta.
Genera docs/conceptos/terrafina_1612: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_terrafina.py
Abrir: tools\\revisar_conceptos_terrafina.cmd
"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(RAIZ, "docs", "conceptos", "terrafina_1612")

W, H = 1560, 600
FONDO, TINTA, GRIS = (243, 234, 214), (58, 44, 34), (120, 104, 90)
VERDE = (84, 150, 84)


def fuente(t):
    for n in ("arialbd.ttf", "arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(n, t)
        except OSError:
            pass
    return ImageFont.load_default()


F_T, F_N, F_P, F_C = fuente(22), fuente(16), fuente(15), fuente(13)

# Casillas: color de fondo, símbolo encima y texto de la leyenda. Fuego rojo-naranja, nunca amarillo.
CASILLAS = {
    "#": ((96, 84, 74), "", "roca / muro"),
    ".": ((214, 204, 184), "", ""),
    "_": ((40, 34, 30), "", "grieta / sima"),
    "F": ((214, 204, 184), "fuego", "brasero encendido"),
    "B": ((214, 204, 184), "brasero", "brasero apagado"),
    "P": ((150, 120, 84), "", "puerta / reja de salida"),
    "O": ((132, 128, 120), "", "puerta circular"),
    "S": ((170, 166, 156), "S", "estatua"),
    "r": ((150, 112, 66), "", "raíces secas (arden)"),
    "x": ((92, 70, 52), "", "raíces medio quemadas (pista)"),
    "h": ((214, 204, 184), "ceniza", "restos de hoguera (pista)"),
    "p": ((150, 146, 138), "", "piedra (no arde)"),
    "C": ((214, 204, 184), "cofre", "cofre normal"),
    "E": ((214, 204, 184), "epico", "cofre épico"),
    "J": ((214, 204, 184), "J", "jugadora"),
    "m": ((176, 92, 52), "", "mecha de resina (arde y corre)"),
    "o": ((214, 204, 184), "hueco", "hueco en la mecha"),
    "H": ((214, 204, 184), "reja", "reja: para los hechizos"),
    "c": ((214, 204, 184), "cuerda", "poste con cuerda"),
    "u": ((178, 132, 84), "", "puente levantado"),
    "k": ((120, 114, 106), "", "roca que tapa la vista"),
    "v": ((214, 204, 184), "vagoneta", "vagoneta (atrezo)"),
    "L": ((214, 204, 184), "limo", "limo de agua"),
    "X": ((70, 60, 54), "", "boca que se cierra"),
}


def simbolo(d, cx, cy, s, t):
    r = t * 0.32
    if s == "fuego" or s == "brasero":
        d.polygon([(cx - r, cy - r * 0.2), (cx + r, cy - r * 0.2), (cx + r * 0.6, cy + r), (cx - r * 0.6, cy + r)], fill=(92, 96, 104), outline=TINTA)
        if s == "fuego":
            d.polygon([(cx - r * 0.6, cy - r * 0.2), (cx, cy - r * 1.5), (cx + r * 0.6, cy - r * 0.2)], fill=(226, 92, 40), outline=TINTA)
    elif s in ("cofre", "epico"):
        col = (178, 132, 84) if s == "cofre" else (128, 70, 150)
        d.rectangle([cx - r, cy - r * 0.7, cx + r, cy + r * 0.7], fill=col, outline=TINTA, width=2)
        d.line([cx - r, cy - r * 0.1, cx + r, cy - r * 0.1], fill=TINTA, width=2)
    elif s == "J":
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(196, 70, 52), outline=TINTA, width=2)
    elif s == "limo":
        d.ellipse([cx - r, cy - r * 0.7, cx + r, cy + r * 0.8], fill=(82, 150, 220), outline=TINTA, width=2)
    elif s == "ceniza":
        d.ellipse([cx - r, cy - r * 0.5, cx + r, cy + r * 0.5], fill=(110, 104, 98), outline=TINTA)
    elif s == "hueco":
        d.line([cx - r, cy, cx + r, cy], fill=(176, 92, 52), width=2)
        d.text((cx - 4, cy - 9), "?", font=F_C, fill=TINTA)
    elif s == "reja":
        for k in (-2, -1, 0, 1, 2):
            d.line([cx + k * r * 0.5, cy - t / 2 + 2, cx + k * r * 0.5, cy + t / 2 - 2], fill=(92, 96, 104), width=3)
    elif s == "cuerda":
        d.ellipse([cx - r * 0.5, cy - r * 0.5, cx + r * 0.5, cy + r * 0.5], fill=(92, 70, 52))
        d.line([cx, cy, cx, cy + t / 2], fill=(150, 120, 84), width=3)
    elif s == "vagoneta":
        d.rectangle([cx - r, cy - r * 0.6, cx + r, cy + r * 0.6], fill=(92, 96, 104), outline=TINTA)
    elif s:
        d.text((cx - 5, cy - 9), s, font=F_N, fill=TINTA)


def plano(d, filas, x0, y0, t, flechas=()):
    usados = []
    for j, fila in enumerate(filas):
        for i, ch in enumerate(fila):
            if ch == " ":
                continue
            col, s, ley = CASILLAS[ch]
            d.rectangle([x0 + i * t, y0 + j * t, x0 + (i + 1) * t, y0 + (j + 1) * t], fill=col, outline=(186, 176, 158))
            simbolo(d, x0 + i * t + t / 2, y0 + j * t + t / 2, s, t)
            if ley and ch not in usados and ch != ".":
                usados.append(ch)
    for (a, b, c) in flechas:
        pa = (x0 + a[0] * t + t / 2, y0 + a[1] * t + t / 2)
        pb = (x0 + b[0] * t + t / 2, y0 + b[1] * t + t / 2)
        d.line([pa, pb], fill=c, width=4)
        d.ellipse([pb[0] - 6, pb[1] - 6, pb[0] + 6, pb[1] + 6], fill=c)
    return usados


def lamina(titulo, filas, textos, flechas=(), notas_plano=()):
    img = Image.new("RGB", (W, H), FONDO)
    d = ImageDraw.Draw(img)
    d.text((18, 12), titulo, font=F_T, fill=TINTA)
    cols, rows = max(len(f) for f in filas), len(filas)
    t = int(min(560 / cols, 470 / rows))
    usados = plano(d, filas, 24, 56, t, flechas)
    # leyenda
    lx, ly = 24 + cols * t + 24, 60
    d.text((lx, ly - 4), "Leyenda", font=F_N, fill=GRIS)
    ly += 24
    for ch in usados:
        col, s, ley = CASILLAS[ch]
        d.rectangle([lx, ly, lx + 22, ly + 22], fill=col, outline=(186, 176, 158))
        simbolo(d, lx + 11, ly + 11, s, 22)
        d.text((lx + 30, ly + 3), ley, font=F_C, fill=TINTA)
        ly += 28
    for col, txt in notas_plano:
        d.line([lx, ly + 11, lx + 22, ly + 11], fill=col, width=4)
        d.text((lx + 30, ly + 3), txt, font=F_C, fill=TINTA)
        ly += 28
    # textos
    tx, ty = 1000, 60
    d.line([(tx - 20, 50), (tx - 20, H - 20)], fill=(200, 188, 166), width=2)
    for cab, lineas in textos:
        d.text((tx, ty), cab, font=F_N, fill=VERDE)
        ty += 24
        for linea in lineas:
            d.text((tx, ty), linea, font=F_P, fill=TINTA)
            ty += 20
        ty += 10
    return img


NARANJA, AZUL = (226, 92, 40), (82, 150, 220)

# ---------------------------------------------------------------------------------------------------------------- puzles
PUZLES = []


def puzle(pid, titulo, filas, textos, flechas, notas, receta, objetivo, antes, solucion, falta, an):
    PUZLES.append(dict(id=pid, titulo=titulo, filas=filas, textos=textos, flechas=flechas, notas=notas, receta=receta,
                       objetivo=objetivo, antes=antes, solucion=solucion, falta=falta, an=an))


puzle("grieta_brasero", "1 · El brasero al otro lado de la grieta (fuego + flecha)",
      ["###########",
       "###.PPP.###",
       "#.F.....B.#",
       "#_________#",
       "#.........#",
       "#....J....#",
       "#####.#####"],
      [("Qué enseña", ["Lanzar un hechizo, que el fuego toca el", "escenario y que un brasero abre cosas."]),
       ("Cómo se lee sin texto", ["El brasero encendido junto a la puerta es", "la pista: el otro, igual pero apagado."]),
       ("Solución", ["Fuego + flecha al brasero apagado.", "La puerta se abre."]),
       ("Premio", ["Paso y unos pocos recursos."]),
       ("Medida", ["La flecha llega a 2 casillas: la grieta", "mide 1 y el brasero está justo detrás."])],
      [((5, 5), (8, 2), NARANJA)], [(NARANJA, "fuego + flecha")],
      "Plantilla nueva pequeña, de `braseros_puerta` (aceptada): un brasero encendido de pista y una sima `_`.",
      "Primer hechizo del juego, sin texto: el brasero encendido enseña qué hay que hacer con el apagado.",
      "Sala pequeña cerrada por una puerta de piedra. Junto a la puerta, un brasero encendido; al otro lado de una grieta, otro apagado.",
      "Lanzar fuego + flecha al brasero apagado; la puerta se abre.",
      "Qué falta: la plantilla (copia de braseros_puerta con la grieta) y comprobar que la grieta de 1 casilla no se salta.",
      {"existe": "Brasero de puzle con `encendido=si`, puerta que abre con braseros, sima `_` en las plantillas, `braseros_puerta` aceptada.",
       "falta": "La plantilla nueva y su línea `; prueba` para el comprobador.",
       "riesgo": "La flecha de fuego llega a 2 casillas: si la grieta es más ancha no se alcanza; si mide 1, que no se pueda saltar.",
       "mejora": "Que el brasero encendido ilumine la puerta y el apagado quede en penumbra: el contraste guía la mirada.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("raices_dormidas", "2 · Raíces dormidas (materiales que arden) y el secreto de la tinta",
      ["######...######",
       "######rrr######",
       "#.............#",
       "#.hx.......p..##",
       "#............rE#",
       "#.............##",
       "#......J......#",
       "######...######"],
      [("Qué enseña", ["Que unas cosas arden y otras no, y que", "el fuego se propaga por lo que arde."]),
       ("Pista", ["Restos de hoguera y raíces medio", "quemadas junto a la entrada."]),
       ("Solución", ["Fuego a las raíces que cierran el paso:", "la llama corre por ellas y lo despeja.", "La piedra no reacciona."]),
       ("Secreto (épico)", ["Unas raíces en la pared este parecen", "decorado. Quemadas, abren un hueco con", "el cofre épico: fragmento de tinta."]),
       ("Materiales", ["Prototipo: raíces secas y piedra.", "Húmedas y madera vieja, más adelante."])],
      [((7, 6), (7, 1), NARANJA), ((7, 6), (13, 4), NARANJA)], [(NARANJA, "fuego + flecha")],
      "Plantilla nueva con piezas `seto` (raíces que arden) y `decorado` de piedra; cofre épico colocado a mano.",
      "Introducir los materiales inflamables y premiar la curiosidad en los primeros minutos.",
      "Raíces secas cierran un pasadizo; cerca, restos de hoguera y raíces medio quemadas. En la pared este, raíces que parecen decorado.",
      "Fuego a las raíces del paso: arden y desaparecen. Las del lateral esconden un hueco con el cofre épico del fragmento de tinta.",
      "Qué falta: la plantilla, el fragmento de tinta como premio (como la savia, 3 = mejora de tinta) y que las raíces del secreto no se distingan a primera vista de las de decorado.",
      {"existe": "Pieza `seto` que arde y propaga (con `rebrota` si hace falta), decorado de raíces de Lost Cave, cofres épicos, `roca_tras_seto` como idea parecida.",
       "falta": "Premio `fragmento_tinta` (no existe: copiar el de la savia) y la plantilla.",
       "riesgo": "Si las raíces del secreto se ven distintas, no es secreto; si son idénticas al decorado, nadie las quema. Hace falta una marca mínima (un hilo de aire, un brillo dentro).",
       "mejora": "Que el decorado de raíces de toda la cueva sea de otra pieza que no arde: así la jugadora aprende a probar con fuego.",
       "coste": "medio", "recomendacion": "aceptar"})

puzle("puente_suspendido", "3 · El puente suspendido (uso indirecto del fuego)",
      ["#####...#####",
       "#...........#",
       "#..c.uuu.c..#",
       "#____...____#",
       "#____...____#",
       "#.......k...#",
       "#...........#",
       "#.....J.....#",
       "#####...#####"],
      [("Qué enseña", ["Que el fuego cambia el escenario, que", "importa desde dónde se lanza y que se", "llega a lo que está fuera de alcance."]),
       ("Solución", ["Quemar las dos cuerdas: el puente cae", "y tiende el paso sobre la sima.", "La roca tapa la cuerda derecha desde el", "centro: hay que moverse a un lado."]),
       ("Premio", ["Paso a la sala del rostro."]),
       ("Base", ["Es la plantilla `lf_puente_suspendido`", "(pendiente de validar)."])],
      [((3, 6), (3, 2), NARANJA), ((10, 6), (9, 2), NARANJA)], [(NARANJA, "fuego + flecha")],
      "`lf_puente_suspendido` (catálogo, pendiente), con una roca que tapa una cuerda.",
      "Fuego indirecto: las cuerdas sujetan el puente; quemarlas lo tiende.",
      "Un puente de madera levantado al otro lado de una sima, sujeto por dos cuerdas.",
      "Fuego + flecha a cada cuerda; una solo se ve desde un lado.",
      "Qué falta: añadir la roca que tapa una cuerda a la plantilla y medir el alcance (la sima mide 2: hacen falta 2 flechas en la página, que llegan a 3 casillas).",
      {"existe": "Plantilla `lf_puente_suspendido` (fuego + flecha), `puente_cuerda` (aceptada), regla `hace=puente.tender`.",
       "falta": "La roca que obliga a cambiar de ángulo y validar la plantilla.",
       "riesgo": "Alcance: con una sola flecha (2 casillas) no se llega a cuerdas tras una sima de 2. O sima de 1, o la página ya permite dos flechas.",
       "mejora": "Que cada cuerda quemada baje un lado del puente (queda torcido con una): se ve que falta la otra.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("guardia_limos", "4 · La guardia y los limos (tras el Brazal)",
      ["#####PPP#####",
       "#...........#",
       "#..L.....L..#",
       "#...........#",
       "#...........#",
       "#.....J.....#",
       "#####XXX#####"],
      [("Qué enseña", ["Usar la guardia del Brazal en combate."]),
       ("Cómo va", ["La boca se cierra. Dos limos de agua.", "El fuego los divide: dos pequeños por", "cada uno, que saltan a la vez. La", "guardia para la andanada; otro fuego", "remata a los pequeños."]),
       ("Solución", ["Fuego + flecha a los limos, cubrirse", "cuando saltan juntos, rematar."]),
       ("Premio", ["Se abre la salida hacia la sala central."]),
       ("Regla", ["Nacen teñidos de agua (decisión 16/12):", "el fuego no los tiñe ni los cura."])],
      [], [],
      "Sala de combate nueva con `limo elemento=agua` y boca que se cierra; sustituye a las salas de guardia del 10/12.",
      "La única sala de énfasis de la guardia (decisión 16/12), con limos y resoluble con fuego.",
      "Sala cerrada tras la del rostro, con dos limos de agua.",
      "El fuego divide a los limos; los pequeños saltan a la vez y la guardia para la andanada; el fuego los remata.",
      "Qué falta: la plantilla de combate y comprobar que la guardia para la acometida del limo.",
      {"existe": "Limo3D (acometida con aviso, el fuego lo divide si está teñido de otro elemento), `limo elemento=` en los mapas, cierre de boca, guardia del Brazal.",
       "falta": "La plantilla y comprobar en una prueba que la guardia para la acometida (si solo para proyectiles, la sala no enseña nada).",
       "riesgo": "Rodar también esquiva la acometida: la guardia puede no hacer falta. Si pasa, que los pequeños salten desde dos lados a la vez.",
       "mejora": "Que la guardia perfecta contra un limo lo rebote y lo deje aturdido: premia cubrirse en el momento justo.",
       "coste": "pequeño", "recomendacion": "aceptar"})

puzle("sala_central", "5 · La sala central: el mecanismo incompleto (lugar único)",
      ["#######OOO#######",
       "#######S.S#######",
       "#.......m.......#",
       "#.......o.......#",
       "#.......o.......#",
       "#..mmmmmmmmoommm#",
       "...m....m.....m.#",
       "#..m....o.....m.#",
       "#..m....m.....m.#",
       "#..B....B.....B.#",
       "#...............#",
       "#.......J.......#",
       "########.########"],
      [("Primera visita", ["Fuego + flecha enciende los braseros de", "abajo: la llama corre por la mecha de", "resina y se para en cada hueco.", "La salida oeste está abierta: lleva al", "santuario del Haz y a la galería minera."]),
       ("Al volver con el Haz", ["Fuego + haz a lo largo de la mecha: el", "haz salta el hueco (2 casillas con 1", "trazo) y la llama sigue hasta la puerta."]),
       ("Inscripción", ["«Una chispa puede iniciar el camino.", "Una llama debe recorrerlo.»"]),
       ("Premio", ["La puerta circular: paso a Xigantón."])],
      [((8, 11), (8, 9), NARANJA), ((8, 8), (8, 6), NARANJA), ((8, 4), (8, 2), (196, 70, 52))],
      [(NARANJA, "fuego + flecha"), ((196, 70, 52), "fuego + haz")],
      "Lugar único nuevo (decisión 16/12): plantilla `lugar_sala_central` con mechas de resina (aceptado el 16/12: son el puzle, no una señal).",
      "Que la jugadora vea enseguida que le falta una herramienta, y que al volver con el Haz lo use en grande.",
      "Gran sala con puerta circular, estatuas y tres mechas que llevan a la puerta, cortadas por huecos.",
      "Primera visita: encender los braseros y ver que la llama se para. Con el Haz: fuego + haz cruza los huecos y la llama llega a la puerta.",
      "Qué falta: la resina como pieza (mecha que arde y propaga), el hueco que el haz salta y el lugar único.",
      {"existe": "Resina de `lf_eje_resina` (aceptado), propagación del fuego por casillas, haz de fuego (2 casillas con 1 trazo, 4 con 2), puerta que abre con flags, lugares únicos en el generador.",
       "falta": "Mecha de resina como pieza que propaga a lo largo y se para en un hueco; que el haz encienda la mecha al otro lado; el arte de la puerta circular.",
       "riesgo": "Si los tres huecos piden el haz, es repetitivo. Recomiendo dos huecos que pida el haz y el tercero ya cerrado (la mecha derecha lleva a un cofre).",
       "mejora": "Que la inscripción solo se ilumine cuando la llama se para en un hueco: la pista llega en el momento justo.",
       "coste": "grande", "recomendacion": "aceptar"})

puzle("galeria_minera", "6 · La galería minera: la reja y la resina",
      ["#########P###",
       "#.....B.....#",
       "#.....m.....#",
       "#..v..m..v..#",
       "#HHHHHmHHHHH#",
       "#.....m.....#",
       "#.....m.....#",
       "#.....mm....#",
       "#.....J.....#",
       "######...####"],
      [("Qué enseña", ["Reacción en cadena: el fuego recorre un", "camino continuo. Prepara para el Haz."]),
       ("Solución", ["La reja para los hechizos, pero la", "resina pasa por debajo. Encender la", "resina de este lado: la llama corre", "hasta el brasero y abre la puerta."]),
       ("Premio", ["Paso al santuario del Haz."]),
       ("Ambiente", ["Mina antigua: vagonetas, puntales."])],
      [((6, 8), (6, 7), NARANJA)], [(NARANJA, "fuego (toque o flecha)")],
      "Plantilla nueva desde `lf_eje_resina` (aceptado): la resina es inflamable (decisión 16/12) y pasa bajo una reja.",
      "Último paso antes del Haz: ver que el fuego recorre un camino continuo.",
      "Galería de mina; un brasero detrás de una reja que para los proyectiles; un reguero de resina cruza bajo la reja.",
      "Prender la resina del lado de la jugadora; la llama corre hasta el brasero.",
      "Qué falta: la reja que para hechizos pero deja pasar la llama de la resina, y la resina como pieza (la misma que en la sala central).",
      {"existe": "Resina inflamable de `lf_eje_resina`, rejas de puzle, atrezo de mina (vagonetas, puntales) del piloto de cueva.",
       "falta": "Que la reja pare los proyectiles (hoy, ¿los para?) y la pieza mecha de resina compartida con la sala central.",
       "riesgo": "Si la flecha pasa entre los barrotes, se salta el puzle. Hay que comprobar la colisión de la reja con proyectiles.",
       "mejora": "Que la resina humee un poco junto al brasero: se ve adónde lleva antes de encenderla.",
       "coste": "medio", "recomendacion": "aceptar"})

RECORRIDO_TEXTOS = [
    ("Camino principal (ruinas)", [
        "Boca  →  1 Grieta y brasero  →  Galería de los gatipedros",
        "→  2 Raíces dormidas  →  3 Puente suspendido",
        "→  Sala del rostro: el Brazal  (lugar único)",
        "→  4 La guardia y los limos",
        "→  5 Sala central, primera visita  (lugar único)",
        "     ↳ oeste: 6 Galería minera  →  Vena recta: el Haz  (lugar único)",
        "     ↳ vuelta a la sala central con el Haz",
        "→  Arena de Xigantón  →  Salida a Bosque 01"]),
    ("Épicos (colocados a mano)", [
        "Fragmento de tinta: secreto de las raíces dormidas",
        "Fragmento de tinta: pared explosiva oculta (barril_muro)",
        "Página del libro: cofre junto a la vena recta",
        "Savia: la fila que se apaga (haz_fila_braseros), ramal tras el Haz"]),
    ("8 cofres normales (ramales de roca, una interacción)", [
        "vagoneta_boton · escondite_muro · piedra_premio · cofre_balsa",
        "contrafuego · limos_entre_columnas · pista_dos_piedras · cristal_receptor"]),
    ("Enemigos", ["Gatipedros en la galería y sueltos; limos de agua en ramales y en la sala 4."]),
]


def lamina_recorrido():
    img = Image.new("RGB", (W, H), FONDO)
    d = ImageDraw.Draw(img)
    d.text((18, 12), "Recorrido del prototipo: orden de las salas", font=F_T, fill=TINTA)
    y = 56
    for cab, lineas in RECORRIDO_TEXTOS:
        d.text((30, y), cab, font=F_N, fill=VERDE)
        y += 24
        for linea in lineas:
            d.text((40, y), linea, font=F_P, fill=TINTA)
            y += 21
        y += 10
    return img


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    for p in PUZLES:
        lamina(p["titulo"], p["filas"], p["textos"], p["flechas"], p["notas"]).save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": "Cueva de Terra Fina (prototipo)", "sala": 0, "receta": p["receta"],
                          "objetivo": p["objetivo"], "antes": p["antes"], "solucion": p["solucion"],
                          "reutilizacion_y_trabajo_pendiente": p["falta"]})
        analisis[p["id"]] = p["an"]
    lamina_recorrido().save(os.path.join(DEST, "recorrido.jpg"), quality=90)
    conceptos.append({"id": "recorrido", "titulo": "Recorrido: orden de las salas y reparto de premios", "nivel": "Cueva de Terra Fina (prototipo)", "sala": 0,
                      "receta": "Receta nueva `cueva_terrafina_v3` (desde `cueva_terrafina_recorrido`) con tres lugares únicos.",
                      "objetivo": "Aceptar el orden antes de escribir la receta.",
                      "antes": "Guion de Pablo del 16/12 y respuestas a las dudas del prototipo.",
                      "solucion": "Pasillo lineal de ruinas con ramales de roca; la sala central se visita dos veces.",
                      "reutilizacion_y_trabajo_pendiente": "Qué falta: comprobar que el generador acepta una puerta que abre una sala posterior (la vuelta con el Haz)."})
    analisis["recorrido"] = {
        "existe": "Receta del 11/12 con la sala del rostro, la vena recta y la arena; tema «obra» en el camino y roca en los ramales; 8 plantillas de cofre aceptadas.",
        "falta": "Tercer lugar único (sala central), cierre que abre un nodo posterior, enemigos por sala (MS-537), fragmento de tinta.",
        "riesgo": "Duración: la versión del 11/12 dio 165 s de camino puro (objetivo 60-90). Con la sala central dos veces hay que acortar pasillos.",
        "mejora": "Que desde la sala central se vea la puerta circular desde el principio: es la meta del nivel.",
        "coste": "grande", "recomendacion": "aceptar"}
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-16", "autor": "Claude", "titulo": "Prototipo de la Cueva de Terra Fina: puzles nuevos", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Puzles nuevos del guion del 16/12 y el recorrido entero. Plano de arriba en casillas, el norte arriba; esquema, no el aspecto final. "
                           "«Aceptado» = se monta así; «A cambiar» con el comentario; lo rechazado no se monta.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
