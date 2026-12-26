# -*- coding: utf-8 -*-
"""Tanda de conceptos «cuestas» (22/12/2026): puzles de pesos, rampas y caídas.

Pablo (chat, 22/12): «Prepara puzzles que aprovechen sistemas de pesos y rampas. Prepara los sistemas y el terreno para aprovechar desniveles y rampas.» y
«Prepara tambien el proyecto para admitir caidas por desnivel y un sistema de fisicas a varios niveles.» Los siete están montados en el nivel de prueba
PtCuestas (tools\\probar_puzles_cuestas.cmd). El plano de cada lámina sale de su plantilla (herramientas/generador_mapas/catalogo/cu_*.txt); las soluciones
las comprueba herramientas/prueba_cuestas.gd y las fotos del nivel 2 las hace herramientas/captura_salas_montados.gd.
Genera docs/conceptos/cuestas: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_cuestas.py
Abrir: tools\\revisar_conceptos_cuestas.cmd
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_criba_2112 as criba  # noqa: E402  (dibujo y símbolos: su main no corre al importarlo)

base = criba.base
DEST = os.path.join(base.RAIZ, "docs", "conceptos", "cuestas")
CATALOGO = os.path.join(base.RAIZ, "herramientas", "generador_mapas", "catalogo")

FONDOS = {
    "muro": ((96, 84, 74), "bosque o ruina: no se pasa"),
    "suelo": ((214, 204, 184), ""),
    "alto1": ((176, 200, 132), "terraza, un nivel arriba"),
    "alto2": ((128, 168, 96), "terraza, dos niveles arriba"),
    "vacio": ((58, 50, 58), "socavón"),
    "rampa": ((222, 160, 110), "rampa (la flecha apunta arriba)"),
}
PIEZAS = {
    "barril": "barril de pólvora (pesa 1)",
    "roca": "roca pequeña (pesa 1)",
    "rocon": "roca grande (pesa 2)",
    "cofre": "cofre",
    "reja": "reja",
    "grieta": "muro agrietado",
    "seto": "seto seco (arde)",
    "placa": "placa de peso",
    "bascula": "báscula",
    "plataforma": "plataforma que sube",
    "plato": "plato de la plataforma",
    "jarron": "jarrón",
    "W": "goblin",
    "escudo": "goblin con escudo",
    "cubo": "cubo colgado (pesa lleno)",
}
LADOS = {"n": (0, -1), "s": (0, 1), "e": (1, 0), "o": (-1, 0)}
_anterior = base.simbolo


def simbolo(d, cx, cy, s, t):
    r = t * 0.32
    T = base.TINTA
    if s.startswith("rampa_"):
        x, y = LADOS[s[-1]]
        d.line([cx - x * r, cy - y * r, cx + x * r, cy + y * r], fill=(150, 92, 52), width=3)
        p = (cx + x * r, cy + y * r)
        d.polygon([(p[0] + x * 5, p[1] + y * 5), (p[0] - x * 5 + y * 6, p[1] - y * 5 + x * 6), (p[0] - x * 5 - y * 6, p[1] - y * 5 - x * 6)], fill=(150, 92, 52))
    elif s == "rocon":
        d.polygon([(cx - r * 1.2, cy + r), (cx - r * 0.7, cy - r), (cx + r * 0.6, cy - r * 1.1), (cx + r * 1.2, cy + r)], fill=(150, 146, 138), outline=T, width=2)
    elif s == "seto":
        for k in (-0.6, 0, 0.6):
            d.line([cx, cy + r, cx + k * r * 1.6, cy - r], fill=(120, 82, 50), width=3)
    elif s == "bascula":
        d.rectangle([cx - t / 2 + 3, cy - t / 2 + 5, cx + t / 2 - 3, cy + t / 2 - 5], fill=(166, 118, 78), outline=T, width=2)
    elif s in ("plataforma", "plato"):
        d.rectangle([cx - r * 1.1, cy - r * 1.1, cx + r * 1.1, cy + r * 1.1], fill=(190, 140, 90) if s == "plataforma" else (170, 166, 156), outline=T, width=2)
        if s == "plataforma":
            d.line([cx, cy + r * 0.7, cx, cy - r * 0.7], fill=T, width=3)
            d.line([cx - r * 0.5, cy - r * 0.1, cx, cy - r * 0.7, cx + r * 0.5, cy - r * 0.1], fill=T, width=3)
    elif s == "escudo":
        _anterior(d, cx, cy, "W", t)
        d.ellipse([cx - r * 0.55, cy + r * 0.1, cx + r * 0.55, cy + r * 1.2], fill=(150, 92, 52), outline=T, width=2)
    elif s == "cubo":
        d.line([cx, cy - r * 1.3, cx, cy - r * 0.4], fill=(190, 150, 80), width=3)
        d.polygon([(cx - r * 0.9, cy - r * 0.4), (cx + r * 0.9, cy - r * 0.4), (cx + r * 0.6, cy + r), (cx - r * 0.6, cy + r)], fill=(150, 104, 66), outline=T, width=2)
    elif s == "jarron":
        d.ellipse([cx - r * 0.7, cy - r * 0.4, cx + r * 0.7, cy + r], fill=(188, 104, 72), outline=T, width=2)
        d.rectangle([cx - r * 0.4, cy - r * 0.9, cx + r * 0.4, cy - r * 0.3], fill=(188, 104, 72), outline=T, width=2)
    else:
        _anterior(d, cx, cy, s, t)


base.simbolo = simbolo
_chars = {}
_con_leyenda = set()


def _casilla(fondo, pieza):
    """Un carácter propio para cada pareja suelo + pieza (la leyenda se escribe una sola vez por pieza)."""
    clave = (fondo, pieza)
    if clave not in _chars:
        _chars[clave] = chr(0xE000 + len(_chars))
    ch = _chars[clave]
    if ch in _con_leyenda:
        return ch
    _con_leyenda.add(ch)
    grupo = pieza if pieza and not pieza.startswith("rampa_") else fondo
    ley = PIEZAS.get(pieza, "") if pieza and not pieza.startswith("rampa_") else FONDOS[fondo][1]
    base.CASILLAS[ch] = (FONDOS[fondo][0], pieza, "" if grupo in _con_leyenda else ley)
    _con_leyenda.add(grupo)
    return ch


def plano_de(pid, jugadora):
    filas, fondo, pieza = [], {}, {}
    pared = set()
    with open(os.path.join(CATALOGO, pid + ".txt"), encoding="utf-8") as f:
        for linea in f.read().splitlines():
            if linea and not linea.startswith(";"):
                filas.append(linea)
                continue
            t = linea[1:].split()
            if not t:
                continue
            if t[0] in ("desnivel", "rampa"):
                x0, y0, x1, y1 = map(int, t[1:5])
                for y in range(y0, y1 + 1):
                    for x in range(x0, x1 + 1):
                        if t[0] == "rampa":
                            fondo[x, y] = "rampa"
                            pieza[x, y] = "rampa_" + t[5]
                        elif fondo.get((x, y)) != "rampa":
                            fondo[x, y] = "alto2" if len(t) > 5 and t[5] == "2" else "alto1"
            elif t[0] == "muros_ruina":
                pass
            elif t[0] == "pieza":
                tipo, x, y = t[2], int(t[3]), int(t[4])
                op = dict(k.split("=", 1) for k in t[5:] if "=" in k)
                if tipo == "roca_empujable":
                    pieza[x, y] = "roca" if op.get("tam") == "pequena" else "rocon"
                elif tipo == "pulsador" and "bandeja" in op:
                    a, b = op["bandeja"].split("..")
                    for xx in range(int(a.split(",")[0]), int(b.split(",")[0]) + 1):
                        pieza[xx, y] = "bascula"
                elif tipo == "ascensor":
                    pieza[x, y] = "plataforma"
                    px, py = map(int, op["plato"].split(","))
                    pieza[px, py] = "plato"
                elif tipo != "vigia":
                    pieza[x, y] = {"muro": "grieta", "puerta": "reja", "pulsador": "placa", "colgante": "cubo", "goblin_escudo": "escudo"}.get(tipo, tipo)
    _con_leyenda.clear()              # cada lámina se dibuja nada más leer su plano: la leyenda es suya
    res = []
    for y, fila in enumerate(filas):
        s = ""
        for x, ch in enumerate(fila):
            f = "muro" if ch == "#" and (x, y) not in pieza else ("vacio" if ch == "_" else fondo.get((x, y), "suelo"))
            p = "J" if (x, y) == jugadora else ("W" if ch == "W" else pieza.get((x, y), ""))
            s += _casilla(f, p)
        res.append(s)
    return res


A, B, C = criba.A_COL, criba.B_COL, criba.C_COL
PUZLES = []


def puzle(pid, titulo, jugadora, textos, flechas, notas, objetivo, sala, solucion, an):
    img = base.lamina(titulo, plano_de(pid, jugadora), textos, flechas, notas)
    PUZLES.append(dict(id=pid, titulo=titulo, img=img, objetivo=objetivo, sala=sala, solucion=solucion, an=an))


HECHO = "Montado en PtCuestas y comprobado en el nivel con empujones, golpes y hechizos reales (prueba_cuestas, 0 fallos). Sin jugar todavía."
GLIFOS = " Solo pide lo que ya hay en el bosque: fuego y flecha."

puzle("cu_calzo", "1 · El calzo", (6, 6),
      [("Qué se ve", ["Una roca parada en mitad de una cuesta: la", "sujeta un seto seco. Abajo, una placa."]),
       ("A · Quitar el calzo", ["Quemar el seto. La roca baja sola y se", "queda en la placa."]),
       ("B · Por el lado", ["Empujarla de lado en la cuesta: baja por", "la otra fila. De ahí, a la placa."]),
       ("Lo que enseña fallar", ["Cuesta arriba, la roca grande no se mueve."])],
      [((3, 4), (5, 4), A), ((2.8, 3.4), (2.8, 5.2), B), ((3.2, 5.2), (5, 5.2), B), ((5.3, 5.2), (5.3, 4.3), B)],
      [(A, "A · se quema el seto"), (B, "B · de lado y empujar")],
      "Ver que en una cuesta las cosas bajan solas si nada las sujeta.",
      "Una rampa de tierra con una roca a medias, un seto seco debajo y una placa de peso al pie.",
      "Quemar el seto, o sacar la roca de lado.",
      {"existe": HECHO + GLIFOS, "falta": "Jugarlo.",
       "riesgo": "Es corto: sirve de primera sala, para presentar la cuesta.",
       "mejora": "Ninguna antes de jugarlo.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cu_vallecito", "2 · El vallecito", (5, 6),
      [("Qué se ve", ["Un barril en una terraza y, en la de", "enfrente, un muro agrietado. En medio,", "un valle con dos cuestas."]),
       ("A · Carrerilla", ["Toque de fuego y golpe F: baja, cruza,", "sube y explota contra el muro."]),
       ("B · En dos veces", ["Golpe sin encender: se queda junto al", "muro. Luego, flecha desde el valle."]),
       ("Lo que enseña fallar", ["Desde el fondo no hay fuerza: sube un", "poco y vuelve a bajar."])],
      [((2.4, 2.8), (8, 2.8), A), ((2.4, 3.3), (7.8, 3.3), B), ((5, 4), (7.7, 3.6), B)],
      [(A, "A · encendido y golpe"), (B, "B · golpe y luego flecha")],
      "Usar la bajada para coger la fuerza que hace falta para subir.",
      "Dos terrazas enfrentadas con un valle estrecho en medio, un barril a un lado y el muro agrietado al otro.",
      "Mandar el barril desde lo alto, encendido o no.",
      {"existe": HECHO + GLIFOS + " Con el toque se puede tardar 0,7 s en golpear.", "falta": "Jugarlo.",
       "riesgo": "Se parece a la corredoira de la pólvora del Bosque 02. Aquí lo nuevo es la carrerilla.",
       "mejora": "Si se repite demasiado, dejar solo uno de los dos en la ruta.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cu_caida", "3 · Desde arriba", (7, 6),
      [("Qué se ve", ["Un muro agrietado al pie de una terraza y", "un barril arriba, cerca del borde."]),
       ("A · Que caiga encendido", ["Toque de fuego y golpe hacia el borde: al", "dar abajo explota, junto al muro."]),
       ("B · De vuelta", ["Tirarlo apagado, bajar y devolverlo de un", "golpe: el pie de la terraza lo para junto", "al muro. Luego, flecha."]),
       ("Lo que enseña fallar", ["Apagado, cae y sigue rodando. Explotar", "arriba no llega al muro."])],
      [((2.4, 2.9), (5, 2.9), A), ((2.4, 3.5), (10.5, 3.5), B), ((10.5, 4.1), (5.2, 4.1), B)],
      [(A, "A · encendido, cae y explota"), (B, "B · apagado, de ida y vuelta")],
      "Descubrir que un barril encendido no aguanta la caída.",
      "Una terraza con un barril cerca del borde y, justo debajo, un muro agrietado.",
      "Tirarlo encendido, o apagado y devolverlo.",
      {"existe": HECHO + GLIFOS + " Encendido con el toque explota siempre al caer, se tarde 0,1 o 0,8 s en golpear.", "falta": "Jugarlo.",
       "riesgo": "Que explote al caer hay que descubrirlo; si falla, el barril vuelve a su sitio.",
       "mejora": "Ninguna antes de jugarlo.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cu_no_sube", "4 · Lo que pesa no sube", (7, 9),
      [("Qué se ve", ["Una báscula en lo alto, contra un muro,", "pide 2. Abajo, dos rocas: grande y", "pequeña. Arriba, un barril."]),
       ("A · Primero la roca", ["Subir la pequeña, ponerla al fondo y", "mandar el barril contra ella."]),
       ("B · Primero el barril", ["El barril al fondo, contra el muro, y la", "roca arrimada detrás."]),
       ("Lo que enseña fallar", ["La grande pesa lo justo, pero no hay", "quien la suba."])],
      [((6, 6.8), (6, 3.2), A), ((6.2, 2.8), (11, 2.8), A), ((4.4, 3.3), (9.8, 3.3), B)],
      [(A, "A · la roca pequeña arriba"), (B, "B · el barril al fondo")],
      "Sumar pesos: ninguna de las dos cosas basta sola.",
      "Una terraza con una báscula de madera al fondo, un barril a media altura y dos rocas abajo, junto a la rampa.",
      "Juntar la roca pequeña y el barril en la báscula, en el orden que se quiera.",
      {"existe": HECHO + GLIFOS + " La báscula enciende una piedra por cada peso: se ve cuánto falta.", "falta": "Jugarlo.",
       "riesgo": "Empujar la roca cuesta arriba es lento: unos 3 s por casilla.",
       "mejora": "Si se hace pesado, acercar la roca pequeña a la rampa.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cu_contrapeso", "5 · El contrapeso", (7, 6),
      [("Qué se ve", ["Una plataforma que solo sube con peso en", "su plato, y el cofre dos niveles arriba."]),
       ("A · Correr", ["Subir la roca por la cuesta, soltarla y", "llegar a la plataforma antes que ella."]),
       ("B · Calzarla", ["Dejar un jarrón en la cuesta: la roca se", "queda parada. Desde la plataforma, una", "flecha rompe el jarrón y la roca baja."]),
       ("Lo que enseña fallar", ["Con la roca ya en el plato, la plataforma", "sube vacía."])],
      [((8, 3.4), (2, 3.4), A), ((2, 1.7), (5.8, 1.7), A), ((6, 2.3), (4, 2.8), B), ((3, 3), (5.9, 3), B)],
      [(A, "A · subir la roca y correr"), (B, "B · calzo y flecha")],
      "Conseguir que el peso llegue cuando ella ya está encima.",
      "Una rampa que acaba en el plato de una plataforma de contrapeso, una roca pequeña, dos jarrones y el cofre en una terraza de dos niveles.",
      "Correr más que la roca, o calzarla con un jarrón y romperlo de lejos.",
      {"existe": HECHO + GLIFOS + " Corriendo se llega con la plataforma a menos de un nivel de altura.", "falta": "Jugarlo.",
       "riesgo": "Es el más largo: subir la roca cuesta unos 18 s. La A pide correr; andando no se llega.",
       "mejora": "Si la A resulta justa, hacer la plataforma aún más lenta.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cu_hondonada", "6 · La hondonada", (6, 7),
      [("Qué se ve", ["Una báscula de tres casillas en el fondo,", "entre dos cuestas. Pide 4: hace falta todo", "lo que hay arriba."]),
       ("A · El barril en medio", ["La roca grande de tope, el barril contra", "ella y la pequeña detrás."]),
       ("B · Las rocas primero", ["Las dos rocas juntas y el barril contra", "ellas."]),
       ("Lo que enseña fallar", ["El barril solo pasa de largo y vuelve: sin", "tope no se queda."])],
      [((1.4, 3.8), (5, 3.8), A), ((10.6, 3.8), (6.2, 3.8), A), ((9.6, 5), (7, 5), A), ((7, 5), (7, 4.4), A), ((7, 5.3), (6, 5.3), B), ((6, 5.3), (6, 4.4), B)],
      [(A, "A · grande, barril y pequeña"), (B, "B · la pequeña junto a la grande")],
      "Pensar en qué orden bajan las cosas y qué para a qué.",
      "Una hondonada con una terraza a cada lado: una roca grande a un lado; al otro, un barril y una roca pequeña.",
      "Bajar los tres pesos a la báscula sin que el barril se pase.",
      {"existe": HECHO + GLIFOS, "falta": "Jugarlo.",
       "riesgo": "Si el barril se manda el último sin hueco, hay que recolocar una roca. No se bloquea: todo se puede volver a empujar.",
       "mejora": "Ninguna antes de jugarlo.", "coste": "hecho", "recomendacion": "aceptar"})

puzle("cu_cornisa", "7 · La cornisa (combate)", (6, 7),
      [("Qué se ve", ["Dos goblins guardan una cornisa; otro anda", "por debajo. Una roca en el borde y un", "barril arriba."]),
       ("A · Por el borde", ["Subir por la rampa y tirarlos a golpes: la", "caída les quita vida y los aturde."]),
       ("B · Desde lejos", ["El barril contra la fila de arriba y la", "roca encima del de abajo."]),
       ("Lo que enseña fallar", ["Los de abajo suben por la rampa, no por el", "corte: se les puede esperar arriba."])],
      [((10, 6), (10, 3.3), A), ((6, 2.4), (6, 4.4), A), ((9.6, 2), (3.6, 2), B), ((3, 3), (3, 4.4), B)],
      [(A, "A · tirarlos por el borde"), (B, "B · barril y roca")],
      "Usar la altura como arma.",
      "Una cornisa larga con una rampa a un lado, dos goblins arriba, uno abajo, una roca y un barril.",
      "Empujarlos, aplastarlos o volarlos: el combate normal también vale.",
      {"existe": HECHO + " Caer un nivel quita 10 de vida y aturde 0,9 s; la roca grande aplasta por 14.", "falta": "Jugarlo.",
       "riesgo": "Que los goblins la empujen a ella: un nivel no le hace daño; dos, 8 de vida, y nunca la mata.",
       "mejora": "Ajustar las cifras después de jugarlo.", "coste": "hecho", "recomendacion": "aceptar"})


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos, analisis = [], {}
    for n, p in enumerate(PUZLES):
        p["img"].save(os.path.join(DEST, p["id"] + ".jpg"), quality=90)
        conceptos.append({"id": p["id"], "titulo": p["titulo"], "nivel": "PtCuestas", "sala": n + 1, "receta": "Nuevo.", "objetivo": p["objetivo"],
                          "antes": p["sala"], "solucion": p["solucion"], "reutilizacion_y_trabajo_pendiente": "Montado. Falta que Pablo lo juegue."})
        analisis[p["id"]] = p["an"]
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-22", "autor": "Claude", "titulo": "Pesos, rampas y caídas", "juego": True,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Fuego, flecha, golpe F y empujar. Los siete están montados en PtCuestas (tecla J: fotos del juego; "
                           "tools\\probar_puzles_cuestas.cmd para jugarlos). Plano visto desde arriba, en casillas, con el norte arriba.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(conceptos), "láminas")


if __name__ == "__main__":
    main()
