# -*- coding: utf-8 -*-
"""MUESTRARIO DE REACTIVOS (12/12/2026, plan docs/PLAN_REACTIVOS_2026-12-12.md, fase 2).

Genera el nivel de PRUEBA `mundo/datos_nivel/mapas/MuestrarioReactivos.txt`: una rejilla de «sellos» de 7 x 7 casillas, cada uno
con UNA pieza reactiva (y lo mínimo que necesita alrededor: agua, cauce, pared, raíles...). Lo recorre
`herramientas/escenario_matriz_reactivos.gd`, que lanza a cada pieza fuego, agua, tierra, la tecla E y un pulso y anota qué pasa.

    python herramientas/matriz_reactivos/generar_muestrario.py

Escribe también `herramientas/matriz_reactivos/muestrario.json` (qué pieza hay en cada sello, a qué casilla se apunta y desde dónde)
y la lista de tipos de pieza que NO se miden aquí, con su motivo (`EXCLUIDOS`). Para añadir una pieza nueva: un `s(...)` más abajo.

Coordenadas de un sello: (0,0) arriba a la izquierda; por defecto todo es suelo, la pieza va en (3,3) y se le lanza desde (3,5).
Las coordenadas de las líneas (`x y` de la pieza y las claves de casillas: celdas=, de=, ruta=...) se escriben relativas al sello.
"""
import json
import os
import re

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.normpath(os.path.join(AQUI, "..", ".."))
MAPA = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", "MuestrarioReactivos.txt")
INDICE = os.path.join(AQUI, "muestrario.json")
LADO = 7            # casillas de un sello
PASO = LADO + 1     # un muro entre sellos
COLUMNAS = 10
CLAVES_CASILLAS = ("celdas", "de", "ruta", "en", "canal", "rieles", "sala", "sitios", "enlaces", "camino")
SUELO = ["......."] * LADO
LETRA_MAQUETA = {"tinaja": "u", "totem": "i", "emisor": "e", "brasero": "T", "seto": "z"}      # = Puzle3D.LETRA_MAQUETA

# Tipos de `Puzle3D.CLAVES` que este muestrario NO mide, con el motivo. El escenario falla si aparece un tipo que no está ni aquí ni en un sello.
EXCLUIDOS = {
    "cuenca": "solo datos del agua (sin nodo): se mide con nivel, compuerta, molino y balsa",
    "manantial": "solo datos del agua (sin nodo): se mide con compuerta y molino",
    "decorado": "adorno sin mecánica",
    "muestrario": "sala de muestra de piezas de arte, sin mecánica",
    "rostro": "pieza de escenario (rostro de Giamonios), sin reacción a hechizos",
    "entrada": "punto de llegada del nivel",
    "salida": "cambia de nivel: no se puede usar dentro de la prueba",
    "zona_recolectables": "sortea recolectables que ya se miden uno a uno",
    "vigia": "lógica de sala: depende de enemigos",
    "cerrojo": "lógica de sala: depende de enemigos",
    "limo": "enemigo (hoja Enemigos)", "golem": "enemigo (hoja Enemigos)", "gatopedro": "enemigo (hoja Enemigos)",
    "goblin_escudo": "enemigo (hoja Enemigos)", "goblin": "enemigo (hoja Enemigos)", "goblin_coraza": "enemigo (hoja Enemigos)",
    "chaman": "enemigo (hoja Enemigos)", "asesino": "enemigo (hoja Enemigos)", "loberno": "enemigo (hoja Enemigos)",
    "elemental_jefe": "jefe (hoja Enemigos)", "mouro": "enemigo (hoja Enemigos)", "compana": "enemigo (hoja Enemigos)",
    "dragon_jefe": "jefe de pruebas (hoja Enemigos)", "verraco": "enemigo (hoja Enemigos)", "coca": "jefe (hoja Enemigos)",
}

SELLOS = []


def s(nombre, tipo, params="", filas=None, extra=(), obj=(3, 3), desde=(3, 5), pieza=None, letra=None, sin_pieza=False):
    """Un sello. `pieza` = casilla de la pieza si no es `obj`; `letra` = letra de maqueta que se pone en `obj`; `sin_pieza` = solo letras."""
    f = [list(x) for x in (filas or SUELO)]
    assert len(f) == LADO and all(len(x) == LADO for x in f), nombre
    px, py = pieza or obj
    if letra is None and not sin_pieza:
        letra_pieza = LETRA_MAQUETA.get(tipo)       # la maqueta pone estas piezas por letra: la línea `; pieza` solo les da nombre y claves
        if letra_pieza:
            f[py][px] = letra_pieza
    if letra:
        f[obj[1]][obj[0]] = letra
    lineas = [] if sin_pieza else ["; pieza %s %s %d %d %s" % (nombre, tipo, px, py, params)]
    lineas += list(extra)
    SELLOS.append({"nombre": nombre, "tipo": tipo, "params": params, "filas": ["".join(x) for x in f], "lineas": lineas, "obj": obj, "desde": desde,
                   "sin_pieza": sin_pieza})


def filas(*parches):
    """Suelo con parches (x0, y0, x1, y1, letra)."""
    f = [list(x) for x in SUELO]
    for x0, y0, x1, y1, l in parches:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                f[y][x] = l
    return ["".join(x) for x in f]


# ---------------------------------------------------------------------------------------------------------------------
#  Letras de la maqueta (Marcador3D.LETRAS): reactivos que se ponen con una letra, sin línea `; pieza`
# ---------------------------------------------------------------------------------------------------------------------
for nombre, letra, tipo in [("l_seto", "z", "seto"), ("l_tronco", "l", "tronco"), ("l_totem_fuego", "j", "totem"), ("l_totem_agua", "k", "totem"),
                            ("l_totem_rayo", "i", "totem"), ("l_fogata", "F", "fogata"), ("l_brasero", "T", "brasero"), ("l_seta", "s", "seta"),
                            ("l_flor", "f", "flor"), ("l_raiz", "q", "raiz"), ("l_telarana", "r", "telarana"), ("l_setas", "h", "setas"),
                            ("l_emisor", "e", "emisor"), ("l_cofre", "Z", "cofre"), ("l_surtidor", "u", "surtidor"), ("l_cuenco", "C", "cuenco"),
                            ("l_puerta_goblin", "y", "puerta_goblin"), ("l_torre_goblin", "o", "torre_goblin"), ("l_placa", "K", "placa"),
                            ("l_hierba", "g", "hierba"), ("l_suelo", ".", "casilla_suelo")]:
    s(nombre, tipo, letra=letra, sin_pieza=True)
s("l_charca", "charca", filas=filas((2, 2, 4, 3, "~")), sin_pieza=True)

# ---------------------------------------------------------------------------------------------------------------------
#  Piezas sueltas (suelo, pieza en el centro)
# ---------------------------------------------------------------------------------------------------------------------
s("pulsador_magia", "pulsador", "modo=magia")
s("pulsador_agua", "pulsador", "modo=agua")
s("pulsador_presencia", "pulsador", "modo=presencia")
s("barril", "barril")
s("barril_pequeno", "barril", "tam=pequeno")
s("tinaja_fragil", "tinaja_fragil")
s("barril_almacen", "barril_almacen")
s("caldera", "caldera")
s("nexo", "nexo")
s("puerta", "puerta")
s("puerta_reja", "puerta", "modelo=reja")
s("puerta_llave", "puerta", "modelo=llave llave=mr.puerta_llave.llave gasta=no abierto=mr.puerta_llave.puerta")
s("brasero", "brasero")
s("brasero_cueva", "brasero", "modelo=cueva")
s("brasero_pie", "brasero", "modelo=pie")
s("brasero_pared", "brasero", "modelo=pared dura=6")
s("brasero_encendido", "brasero", "encendido=si")
s("seto", "seto")
s("seto_mojable", "seto", "mojable=si")
s("cofre", "cofre", "abierto=mr.cofre.abierto da=oro:5")
s("cofre_llave", "cofre", "abre_si=tener.llave gasta=si abierto=mr.cofre_llave.abierto da=oro:5")
s("cofre_epico", "cofre", "modelo=epico abierto=mr.cofre_epico.abierto da=oro:5")
s("muro", "muro", "golpes=2")
s("muro_termico", "muro", "termica=si")
s("lava", "lava", "celdas=3,2..3,3 vuelve=10", filas=filas((3, 2, 3, 3, "R")), pieza=(3, 2))
for t in ["seta", "flor", "raiz", "lavanda", "bayas", "helecho", "flor_silvestre", "musgo", "helecho_cueva", "seta_palida", "alga", "basalto",
          "tronco_resina", "ramas", "bejin", "brote_chispa", "cristal_escarcha"]:
    s(t, t)
s("rebusca", "rebusca", "bioma=bosque")
s("nenufar", "nenufar", filas=filas((4, 2, 6, 4, "~")))
s("espadana", "espadana", filas=filas((4, 2, 6, 4, "~")))
s("colmena", "colmena")
s("nido", "nido")
s("arbol", "arbol", "modelo=pino")
s("baba", "baba")
s("baba_seca", "baba", "seca=si")
s("condensador", "condensador", "agua=6 capacidad=4")
s("liquidos", "liquidos", "agua=1 aceite=1 salmuera=1")
s("bancal_tocon", "bancal", "flag=mr.bancal_tocon.germino modelo=tocon")
s("bancal_surco", "bancal", "flag=mr.bancal_surco.germino modelo=surco dir=n")
s("nube_veneno", "nube_veneno", "vida=0 radio=1")
s("respiradero", "respiradero", "cada=4 vida=3 radio=1")
s("mecanismo_pinchos", "mecanismo", "tipo=pinchos")
s("mecanismo_prensa", "mecanismo", "tipo=prensa cada=3 dura=1")
s("mecanismo_pendulo", "mecanismo", "tipo=pendulo dir=e")
s("mecanismo_roca", "mecanismo", "tipo=roca dir=n largo=3 cada=4", obj=(3, 4), desde=(3, 6))
s("colgante_contrapeso", "colgante", "tipo=contrapeso lado=n")
s("colgante_cesta", "colgante", "tipo=cesta lado=n")
s("colgante_cubo", "colgante", "tipo=cubo lado=n")
s("colgante_balanza", "colgante", "tipo=balanza en=4,3 lado=n", extra=["; pieza colgante_balanza_r roca_empujable 4 4 tam=mediana"])
s("mamoa", "mamoa")
s("atril", "atril", "pagina=fuego+linea_x permite=fuego sala=1,1..5,5 hasta=mr.atril.limpio")
s("jarron", "jarron")
for c in ["resina", "agua", "baba", "humo"]:
    s("jarron_" + c, "jarron", "contenido=" + c)
s("jarron_anfora", "jarron", "modelo=anfora_asas_a")
s("caja", "caja")
s("caja_pequena", "caja", "pequena=si")
s("bloque_piedra", "bloque", "material=piedra")
s("bloque_hielo", "bloque", "material=hielo")
s("roca_empujable", "roca_empujable")
s("roca_magma", "roca_empujable", "variante=magma")
s("guardian", "guardian", "en=3,1")

# ---------------------------------------------------------------------------------------------------------------------
#  Pulso (la Cueva)
# ---------------------------------------------------------------------------------------------------------------------
s("cristal", "cristal", "cada=0")
s("veta", "veta", "celdas=3,3..4,3")
s("receptor", "receptor", "elemento=fuego")
s("prisma", "prisma", "dir=o")
s("geoda", "geoda")
s("estalagmita", "estalagmita", "cae=s")
s("columna", "columna", "golpes=2 cae=n")
s("estatuas", "estatuas", "celdas=1,1+3,1+5,1 secuencia=fuego,agua,tierra flag=mr.estatuas.hecha", pieza=(1, 1), obj=(3, 1), desde=(3, 3))
s("pared_hueca", "pared_hueca", "flag=mr.pared_hueca.abierta mira=s", filas=filas((0, 0, 2, 2, "#"), (4, 0, 6, 2, "#")), obj=(3, 2), desde=(3, 4))
s("vagoneta", "vagoneta", "rieles=3,1..3,3")
s("aguja", "aguja", "a=o b=e tronco=s", extra=["; pieza aguja_vag vagoneta 3 5 rieles=3,3..3,5+1,3..2,3+4,3..5,3 sentido=n"], desde=(3, 1))

# ---------------------------------------------------------------------------------------------------------------------
#  Con contexto: agua, cauce, pared, braseros
# ---------------------------------------------------------------------------------------------------------------------
CAUCE = filas((3, 0, 3, 4, "c"))
s("compuerta", "compuerta", "abre_con=fuego vertical=no", filas=CAUCE, desde=(5, 3),      # de lado: una flecha de fuego se apaga si cruza el agua del cauce
  extra=["; pieza compuerta_m manantial 3 0 caudal=1.5 rampa=no", "; pieza compuerta_c cuenca 3 1 celdas=3,1..3,2", "; pieza compuerta_d cuenca 3 4 fijo=0.02"])
s("molino", "molino", "umbral=0.3", filas=CAUCE, obj=(3, 2), desde=(5, 2),
  extra=["; pieza molino_m manantial 3 0 caudal=1.5 rampa=no", "; pieza molino_c cuenca 3 1 celdas=3,1..3,3", "; pieza molino_d cuenca 3 4 fijo=0.02"])
s("nivel", "nivel", "objetivo=0.5", filas=filas((2, 2, 4, 4, "c")), desde=(3, 6), extra=["; pieza nivel_c cuenca 2 2 celdas=2,2..4,4 nivel=0.3 estable=si"])
s("tinaja", "tinaja", "canal=2,3+2,4", filas=filas((2, 3, 2, 4, "c")), letra="u")
s("totem", "totem", letra="i")
s("emisor", "emisor", letra="e")
s("balsa", "balsa", "ruta=3,1+4,1+4,2+4,3 calado=0.5 vel=1.5", filas=filas((2, 1, 4, 3, "c")), obj=(2, 1), desde=(2, 5),
  extra=["; pieza balsa_c cuenca 2 1 celdas=2,1..4,3 nivel=0.35 estable=si"])
RIO = filas((0, 2, 6, 3, "~"))
s("puente_losas", "puente", "celdas=3,3+3,2", filas=RIO)
s("puente_barro", "puente", "celdas=3,3+3,2 estilo=barro", filas=RIO)
s("puente_arde", "puente", "celdas=3,3+3,2 arde=si", filas=RIO)
s("puente_raices", "puente", "celdas=3,3+3,2 estilo=raices tendido_si=flag.mr.puente_raices.germino", filas=RIO,
  extra=["; pieza puente_raices_b bancal 3 4 flag=mr.puente_raices.germino modelo=tocon"], desde=(3, 6))
s("puente_zarcillos", "puente", "celdas=3,3+3,2 estilo=zarcillos dir=n tendido_si=flag.mr.puente_zarcillos.germino", filas=RIO,
  extra=["; pieza puente_zarcillos_b bancal 3 4 flag=mr.puente_zarcillos.germino modelo=surco dir=n"], desde=(3, 6))
s("cuerda", "cuerda", "sostiene=cuerda_p", filas=RIO, obj=(2, 4), desde=(2, 6), extra=["; pieza cuerda_p puente 3 3 celdas=3,3+3,2"])
s("trampa_dragon", "trampa_dragon", "mira=e ciclo=90,1 alcance=4", filas=filas((0, 0, 0, 6, "#")), obj=(0, 3), desde=(2, 3))
s("trampa_flechas", "trampa_flechas", "mira=e cada=1 alcance=4 elemento=ninguno", filas=filas((0, 0, 0, 6, "#")), obj=(0, 3), desde=(2, 3))
BRASAS = [list(x) for x in SUELO]
for bx, by in [(5, 3), (3, 0), (1, 3)]:
    BRASAS[by][bx] = "T"
BRASAS = ["".join(x) for x in BRASAS]
s("mural", "mural", "de=5,3+3,0+1,3 flag=mr.mural.limpio", filas=BRASAS, obj=(3, 2), desde=(3, 5))
s("secuencia", "secuencia", "de=5,3+3,0+1,3 flag=mr.secuencia.hecha", filas=BRASAS, pieza=(3, 4), obj=(5, 3), desde=(5, 5))
UNA_BRASA = [list(x) for x in SUELO]
UNA_BRASA[1][3] = "T"
s("contador", "contador", "de=3,1", filas=["".join(x) for x in UNA_BRASA])
s("vena", "vena", "largo=4 dir=e", pieza=(1, 3), obj=(2, 3), desde=(2, 5))
s("tintero", "tintero", "vena=tintero_v glifo=haz abierto=mr.tintero.escrito", obj=(5, 3), desde=(5, 5), extra=["; pieza tintero_v vena 1 3 largo=4 dir=e"])


def _mover(linea, ox, oy):
    m = re.match(r"(; pieza \S+ \S+) (\d+) (\d+)(.*)", linea)
    cab, x, y, resto = m.group(1), int(m.group(2)) + ox, int(m.group(3)) + oy, m.group(4)

    def par(mm):
        return "%d,%d" % (int(mm.group(1)) + ox, int(mm.group(2)) + oy)
    trozos = []
    for t in resto.split():
        k, _, v = t.partition("=")
        if k in CLAVES_CASILLAS:
            v = re.sub(r"(\d+),(\d+)", par, v)
            t = k + "=" + v
        trozos.append(t)
    return ("%s %d %d %s" % (cab, x, y, " ".join(trozos))).rstrip()


def generar():
    n_filas = (len(SELLOS) + COLUMNAS - 1) // COLUMNAS
    ancho, alto = COLUMNAS * PASO + 1, n_filas * PASO + 1 + 3      # 3 filas abajo: pasillo de entrada
    plano = [["#"] * ancho for _ in range(alto)]
    lineas, indice = [], []
    for i, se in enumerate(SELLOS):
        ox, oy = 1 + (i % COLUMNAS) * PASO, 1 + (i // COLUMNAS) * PASO
        for y in range(LADO):
            for x in range(LADO):
                plano[oy + y][ox + x] = se["filas"][y][x]
        for l in se["lineas"]:
            lineas.append(_mover(l, ox, oy))
        indice.append({"nombre": se["nombre"], "tipo": se["tipo"], "params": se["params"], "sin_pieza": se["sin_pieza"],
                       "obj": [se["obj"][0] + ox, se["obj"][1] + oy], "desde": [se["desde"][0] + ox, se["desde"][1] + oy]})
    for x in range(1, ancho - 1):
        plano[alto - 3][x] = "."
        plano[alto - 2][x] = "."
    plano[alto - 2][2] = "S"
    texto = "\n".join("".join(f) for f in plano) + "\n"
    texto += "; MUESTRARIO DE REACTIVOS. Nivel de PRUEBA generado por herramientas/matriz_reactivos/generar_muestrario.py: NO editar a mano.\n"
    texto += "; Un sello de 7 x 7 por pieza reactiva; lo mide herramientas/escenario_matriz_reactivos.gd. Lo abre escenas/PruebaMuestrarioReactivos.tscn.\n"
    texto += "; pieza inicio entrada 2 %d\n" % (alto - 2)
    texto += "\n".join(lineas) + "\n"
    with open(MAPA, "w", encoding="utf-8", newline="\n") as f:
        f.write(texto)
    with open(INDICE, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"sellos": indice, "excluidos": EXCLUIDOS}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("%d sellos, mapa de %d x %d casillas -> %s" % (len(SELLOS), ancho, alto, MAPA))


if __name__ == "__main__":
    generar()
