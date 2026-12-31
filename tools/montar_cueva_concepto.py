"""Copia JUGABLE de la Cueva de Terra Fina con el concepto de GRAFOS (29/12/2026; Pablo: «si, monta la copia jugable de la cueva»).

Uso (desde la raíz del repo; solo librería estándar):   python tools/montar_cueva_concepto.py [concepto.json]

Lee el concepto (herramientas/generador_mapas/conceptos/Cueva_Terrafina.json) y el nivel de la ruta (Cueva_Terrafina.txt, de donde copia la arena del Xigantón)
y escribe CuevaTerrafinaConcepto01.txt y su vestido. El nivel de la ruta NO se toca.

Qué cambia respecto a lo que saca el generador:
  · la arena del Xigantón es la del juego (redonda, charcas, columnas, braseros, jefe de verdad y presentación), EN ESPEJO: aquí se entra por el este;
  · el elemental da el tercer hueco de glifo al caer y no hay cofre; la puerta del norte se abre entonces;
  · las raíces del haz usan la misma ventana (0.3) que la sala validada en el juego;
  · sin salida de vuelta a TerraFina, como el nivel de la ruta;
  · tras jugarla (29/12, Pablo): las lesmas van en la «Galería de las raíces» de PasadizoTerraFina (tres en fila en un paso de una casilla, reja al fondo) y
    el camino principal lleva losas de ruina rotas, con dos antorchas en la salida buena de cada cruce (`camino` y `guiar`);
  · las salas opcionales con cofre raro se anuncian con setas azules que dan luz (SETAS), y la placa de la vagoneta abre el paso a la sala del haz (VAGONETA).
Las casillas de la arena van con ESTE plano (semilla 133): si el concepto cambia de sitio las salas, el script lo dice y no escribe nada.
"""
import heapq
import importlib.util
import io
import json
import os
import random
import re
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPAS = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas")
NIVEL = "CuevaTerrafinaConcepto01"
RUTA = os.path.join(MAPAS, "Cueva_Terrafina.txt")
DESTINO = os.path.join(MAPAS, NIVEL + ".txt")
VESTIDO = os.path.join(MAPAS, NIVEL + "_vestido.txt")
FLAG = NIVEL.lower() + "."

# La arena: casilla (x, y) del nivel de la ruta -> (91 - x, y + 18) de la copia.
ARENA_RUTA = (71, 3, 80, 12)
A = lambda x, y: (91 - x, y + 18)
SALA_JEFE = "camara 11,20..20,29"           # donde el concepto pone la sala del jefe

TEMAS = {
	"claro_0": "boca", "pz_vagoneta_boton": "mina", "pz_barril_muro": "mina", "pz_vagoneta_pista": "mina", "pz_braseros_puerta": "santuario",
	"pz_lf_secreto_sombras": "santuario", "pz_pista_dos_piedras": "santuario", "pz_piedra_premio": "santuario", "pz_qe_galeria_cortada": "mina",
	"claro_24": "boca", "pz_muro_raices_dos": "setas",
}
# Salas que ya traen su propio decorado en el mapa: el vestido no les pone nada.
VESTIDAS = [(13, 69, 26, 74), (23, 43, 31, 47)]

# La galería de las lesmas, en el sitio de su sala: se entra por la puerta de siempre (8,61) a una antesala, y el pasillo sube recto al norte.
LESMAS_VIEJA = (2, 57, 7, 65)
LESMAS_SUELO = [(5, 60, 7, 62), (6, 54, 6, 59), (6, 53, 6, 53), (5, 50, 7, 52)]     # antesala, pasillo, reja, hueco del cofre
LESMAS_SALA = "5,50..7,62"
LESMAS = """
; pieza lesmas_reja puerta 6 53 modelo=reja
; pieza lesma_1 limo 6 56 elemento=tierra
; pieza lesma_2 limo 6 57 elemento=tierra
; pieza lesma_3 limo 6 58 elemento=tierra
; pieza vigia_15 vigia 6 56 de=5,50..7,62 sale=no flag=cueva_terrafina.sala_15.limpia
; pieza cerrojo_15 cerrojo 8 61 celdas=8,61 sala=5,50..7,62 hasta=cueva_terrafina.sala_15.limpia
; puzle abre_15 cuando=vigia_15.todos_derrotados hace=cerrojo_15.abrir
; puzle abre_lesmas cuando=vigia_15.todos_derrotados hace=lesmas_reja.abrir
; pieza cofre_m1 cofre 6 51 abierto=cueva_terrafina.cofre_m1.abierto modelo=epico da=fragmento_savia:1
; pieza brasero_s15_1 brasero 5 62 luz=2.4 modelo=cueva
; pieza jarron_s15_1 jarron 7 50 botin=oro
; zona 5,50..7,62 cueva mezcla=0.5 nombre=pz_lesmas_fila rotulo=Galería_de_las_raíces
""".strip().split("\n")

# El camino principal, de la entrada a la arena. Las salas de al lado (cofres) no llevan losas.
CAMINO = [(13, 114), (28, 90), (24, 76), (14, 67), (14, 56), (18, 48), (24, 41), (23, 30), (20, 25), (15, 22), (15, 17)]
SALIDAS_BUENAS = [(28, 91), (14, 57), (18, 49)]           # primera casilla de sala ante la salida buena de cada cruce (todas al norte)

# Setas azules (dan luz: `BRILLOS` de piloto_cueva_v1.gd) en la boca y el pasillo de cada sala opcional: x, y, dx, dz, escala. Solo aquí, para que signifiquen «desvío con premio».
SETAS = [
	(15, 49, -0.10, -0.75, 0.8), (14, 47, 0.70, 0.0, 0.6), (14, 45, -0.70, 0.0, 0.6),                    # La pista de las dos piedras
	(24, 31, 0.30, -0.75, 0.8), (25, 30, 0.70, 0.0, 0.6), (25, 28, -0.70, 0.0, 0.6),                     # Peso de la piedra
	(27, 17, 0.0, -0.75, 0.8), (29, 17, 0.0, -0.75, 0.6), (28, 14, 0.70, 0.0, 0.6),                       # La galería cortada
]

# La placa de «La vía de la vagoneta» abre la puerta de la sala del haz, como en la cueva de la ruta. Queda abierta.
VAGONETA = """
; pieza puerta_haz puerta 24 76
; puzle resuelve_puerta_haz cuando=cats12_placa.pulsado hace=flag.poner(cueva_terrafina.puerta_haz.abierta)
; puzle abre_puerta_haz cuando=flag.cueva_terrafina.puerta_haz.abierta hace=puerta_haz.abrir
""".strip().split("\n")


# Un cofre común en la primera sala de «Dos braseros» (la de la puerta 1), al fondo a la derecha.
COFRES = ["; pieza cofre_braseros cofre 31 86 abierto=cueva_terrafina.cofre_braseros.abierto da=oro:30+pocion:1"]

# Raíces que cuelgan de una visera de roca: solo en paredes del norte (en las laterales la visera las tapaba).
COLGANTES = [(27, 109), (26, 34)]

# Ruinas (30/12/2026, Pablo: «la sala de Giamonios debería parecer de antiguas ruinas» y «aspecto de túnel deteriorado para guiar»). Piezas del pack Stylescape a su
# tamaño: los muros rotos no se encogen, se HUNDEN (dy negativo). Medidas (u): tramo 2,3 x 1,72 x 0,29; medio 0,86 de alto; pilar_04 0,61 x 1,78; arco 3,6 x 1,26.
ROSTRO = (24, 44, 31, 47)
ROSTRO_CARA = (26, 27, 28)                    # columnas que ocupa el rostro en la pared norte
# Las piezas tc_* son el KIT DEL TÚNEL DE LOS CUSTODIOS (arte/tunel_custodios/hacer_kit.py, sobre la lámina 37 de Terra-Fina.pdf).
MURO_ROTO = ["tc_muro_roto_a", "tc_muro_roto_b"]
# Casillas con pared al norte que se quedan sin muro de sillares: ahí el piloto V5 pone su arco de mina, y el muro le tapaba la boca (31/12/2026, Pablo: «Quita el muro»).
BOCAS_DE_MINA = {(20, 109)}
# 30/12/2026 (Pablo: «el recorrido principal, un antiguo túnel; los momentos clave, restos de un lugar poco transitado»). Cada sala única: zona, pieza que la distingue
# (arrimada a la pared del fondo), parte de esa pared que conserva muro, enlosado que queda y si lleva columnas.
RESTOS = [
	((27, 86, 31, 89), "tc_caldero", 1.0, 0.5, False),            # los dos braseros: el caldero frío
	((29, 77, 40, 84), None, 0.0, 0.3, False),                    # el secreto de las sombras: nada que haga sombra de más
	((13, 69, 26, 74), "tc_engranaje", 0.6, 0.35, True),          # la vena recta
	((2, 35, 14, 43), "tc_estela", 0.4, 0.25, False),             # la pista de las dos piedras
	((21, 34, 27, 36), None, 0.6, 0.5, True),                     # las raíces de dos
	((25, 17, 31, 25), "tc_estela", 0.4, 0.35, False),            # el peso de la piedra
	((23, 8, 35, 12), "tc_columna_caida", 0.8, 0.3, False),       # la galería cortada
	((11, 21, 20, 29), "tc_columna_caida", 0.5, 0.35, True),      # la guarida del Xigantón
]
VERDE = ["musgo_suelo", "helechos_cueva", "raices_musgo", "hojas_caidas", "musgo_suelo"]
TALLAS = ["calca_trisquel", "calca_hexapetala", "calca_triquetra", "calca_rueda", "calca_espiral"]
SALIDA = [("troncos_apilados", 17, 21, 20, 0.5, -0.6), ("ramas_suelo", 14, 21, 40, -0.4, -0.6), ("ramas_suelo", 16, 21, 200, 0.3, -0.7), ("tronco_seco", 14, 21, 70, -0.7, 0.2),
	("ramas_suelo", 14, 18, 90, -0.7, 0.6), ("ramas_suelo", 16, 18, 300, 0.7, 0.6),
	("helechos_cueva", 13, 17, 30, -0.6, 0.4), ("helechos_cueva", 17, 16, 160, 0.7, 0.0), ("helechos_cueva", 12, 15, 250, -0.7, 0.3), ("helechos_cueva", 16, 14, 80, 0.4, -0.4),
	("musgo_suelo", 13, 16, 0, 0.2, 0.3), ("musgo_suelo", 15, 14, 120, 0.5, 0.2), ("musgo_suelo", 16, 17, 210, 0.0, 0.0), ("musgo_suelo", 14, 17, 45, 0.3, 0.2)]
CARAS = {"n": (0, -1, 0), "s": (0, 1, 180), "o": (-1, 0, 90), "e": (1, 0, 270)}      # hacia el muro y giro de la pieza


def partir(texto):
	filas, lineas = [], []
	for l in texto:
		l = l.rstrip("\r\n")
		if l.startswith(";"):
			lineas.append(l)
		elif l.strip():
			filas.append(list(l))
	return filas, lineas


def leer(ruta):
	return partir(io.open(ruta, encoding="utf-8"))


def pasar(par):
	x, y = (int(n) for n in par.split(","))
	return "%d,%d" % A(x, y)


def arena():
	"""Las líneas de la arena del nivel de la ruta, con las casillas en espejo. Sin su cofre: el premio es el hueco, y lo suelta el jefe."""
	res = []
	for l in leer(RUTA)[1]:
		t = l.lstrip(";").split()
		if len(t) < 4 or t[0] not in ("pieza", "puzle") or not t[1].startswith("jefe1") or t[1] == "jefe1_cofre":
			continue
		if t[0] == "pieza":
			t[3], t[4] = (str(n) for n in A(int(t[3]), int(t[4])))
			for i, k in enumerate(t):
				if k.startswith("cierra="):
					t[i] = "cierra=" + "+".join(pasar(p) for p in k[7:].split("+"))
				elif k.startswith("de="):
					x0, y0, x1, y1 = ARENA_RUTA
					t[i] = "de=%d,%d..%d,%d" % (A(x1, y0) + A(x0, y1))
		res.append("; " + " ".join(t))
	return res


def montar(concepto):
	j = json.load(io.open(concepto, encoding="utf-8"))
	filas, lineas = partir(j["mapa_txt"])
	if not any("elemental_jefe" in l for l in leer(RUTA)[1]):
		sys.exit("Cueva_Terrafina.txt no tiene al Xigantón (¿rama antigua?): lanza el script en la rama del juego. No se ha escrito nada.")
	if "; " + SALA_JEFE not in lineas or "".join(filas[26][20:23]) != ".g.":
		sys.exit("El concepto ha cambiado de sitio la sala del jefe: hay que recolocar la arena (constantes de este script). No se ha escrito nada.")
	# Plano: la sala del jefe fuera y la arena del juego en su sitio, una casilla más abajo; al norte, el paso a la sala de la salida.
	ruta_f = leer(RUTA)[0]
	for y in range(19, 31):
		for x in range(11, 21):
			filas[y][x] = "#"
	x0, y0, x1, y1 = ARENA_RUTA
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			nx, ny = A(x, y)
			filas[ny][nx] = ruta_f[y][x]
	filas[20][15] = "."
	filas[19][15] = "g"
	filas[25][21] = "g"                          # la boca, de dos casillas, como en el juego
	filas[26][21] = "g"
	x0, y0, x1, y1 = LESMAS_VIEJA
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			filas[y][x] = "#"
	for x0, y0, x1, y1 in LESMAS_SUELO:
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				filas[y][x] = "."
	filas[62][5] = "T"                           # la letra de su brasero
	res = []
	for l in lineas:
		t = l.lstrip(";").split()
		cl = t[0] if t else ""
		if cl in ("pieza", "puzle") and (t[1].startswith("jefe1") or t[1] in ("a_salida_1", "jarron_s23_1", "brasero_s23_1", "resuelve_jefe1")):
			continue
		if cl in ("pieza", "puzle") and (t[1].endswith("_15") or "_s15_" in t[1] or t[1] in ("enemigo_m5", "enemigo_m6", "enemigo_m7", "cofre_m1")):
			continue                                 # la sala vieja de las lesmas
		if cl == "camara" and t[1] == "2,57..7,65":
			l = "; camara " + LESMAS_SALA
		if l.startswith(";  GENERADO"):
			l = "; HECHO A MANO sobre el concepto de GRAFOS por tools/montar_cueva_concepto.py (cambiar allí y volver a lanzar). Copia para jugar: no está en la ruta."
		elif l.startswith(";  este archivo") or "salas," in l and "puertas," in l:
			continue
		elif cl == "generador":
			l = l.replace('"nombre":"Cueva_Terrafina"', '"nombre":"%s"' % NIVEL)
		elif cl == "camara" and l == "; " + SALA_JEFE:
			l = "; camara 11,21..20,30"
		elif "claro_23" in l:
			l = "; zona 11,21..20,30 cueva mezcla=0.5 nombre=claro_23 rotulo=La_guarida_del_Xigantón tema=mina"
		elif cl == "pieza" and "rebrota=raices_vena" in l:
			l = re.sub(r"ventana=\S+", "ventana=0.3", l)
		elif cl == "pieza" and t[1] == "a_salida_2":
			l = "; pieza a_salida_2 salida 14 13 a=Bosque01Prototipo01:inicio"
		elif cl == "pieza" and t[1] == "llegada_m1":
			l = "; pieza llegada_m1 entrada 14 15"
		res.append(l)
	res.append("; La «Galería de las raíces» (sala 5 de PasadizoTerraFina): tres lesmas en fila en un paso de una casilla, juntas para que el haz (4 casillas) llegue a las tres desde la antesala. Esperan dentro (sale=no); caídas, se abre la reja del cofre.")
	res.extend(LESMAS)
	res.append("; Cofre común de los dos braseros.")
	res.extend(COFRES)
	res.append("; La placa de la vagoneta abre el paso a la sala del haz.")
	res.extend(VAGONETA)
	res.append("; La arena del Xigantón, copiada del nivel de la ruta en espejo (aquí se entra por el este). Al caer suelta el tercer hueco de glifo (botin_tablas.tsv): sin cofre.")
	res.extend(arena())
	res = [l if l.startswith("; generador") else l.replace("cueva_terrafina.", FLAG) for l in res]
	return filas, res


EVITA = set()                  # casillas con una pieza que no se pisa (braseros, contadores…): el camino las rodea

def camino(filas):
	"""Casillas del camino principal: por tramos entre los puntos de CAMINO, el más corto y con menos giros."""
	todo = []
	for a, b in zip(CAMINO, CAMINO[1:]):
		cola, visto, fin = [(0, a, (0, 0), None)], {}, None
		while cola:
			coste, c, d, antes = heapq.heappop(cola)
			if (c, d) in visto:
				continue
			visto[(c, d)] = antes
			if c == b:
				fin = (c, d)
				break
			for e in ((1, 0), (-1, 0), (0, 1), (0, -1)):
				n = (c[0] + e[0], c[1] + e[1])
				if filas[n[1]][n[0]] not in "#W" and n not in EVITA:
					heapq.heappush(cola, (coste + (1 if e == d else 3), n, e, (c, d)))
		if fin is None:
			sys.exit("El camino principal no llega de %s a %s." % (a, b))
		tramo = []
		while fin is not None:
			tramo.append(fin[0])
			fin = visto[fin]
		todo += [c for c in reversed(tramo) if c not in todo]
	return todo


def guiar(filas, lineas):
	"""Guiado sutil: dos antorchas en cada salida buena (el enlosado lo pone `tunel`)."""
	azar = random.Random(15)
	ocupadas = casillas_con_pieza(lineas)
	res = ["; -- camino principal: antorchas en la salida buena de cada cruce --\n"]
	for x, y in SALIDAS_BUENAS:
		if filas[y - 1][x] == "#" or filas[y - 1][x - 1] != "#" or filas[y - 1][x + 1] != "#":
			sys.exit("La salida buena de %d,%d ya no está ahí." % (x, y))
		res += ["; antorcha pared %d %d giro=0 dx=0.00 dz=-0.97\n" % (x + k, y) for k in (-1, 1)]
	res.append("; -- setas azules: la boca de cada sala opcional con cofre raro --\n")
	for x, y, dx, dz, k in SETAS:
		if filas[y][x] not in ".g" or (x, y) in ocupadas:
			sys.exit("Las setas de %d,%d no caben: hay que recolocarlas." % (x, y))
		res.append("; atrezo setas_azules %d %d giro=%d dx=%.2f dz=%.2f escala=%.2f sin_cuerpo=si\n" % (x, y, azar.randrange(360), dx, dz, k))
	return res


def casillas_con_pieza(lineas):
	res = set()
	for l in lineas:
		t = l.lstrip(";").split()
		if len(t) > 4 and t[0] == "pieza" and t[2] != "vigia" and t[3].isdigit() and t[4].isdigit():
			res.add((int(t[3]), int(t[4])))
			for a, b in re.findall(r"(\d+),(\d+)", " ".join(k for k in t[5:] if k.startswith(("rieles=", "celdas=", "molde=", "figuras=")))):
				res.add((int(a), int(b)))
			largo = next((int(k[6:]) for k in t[5:] if k.startswith("largo=") and k[6:].isdigit()), 0) if t[2] == "vena" else 0
			dx, dy = {"e": (1, 0), "o": (-1, 0), "n": (0, -1), "s": (0, 1)}[next((k[4:] for k in t[5:] if k.startswith("dir=")), "e")] if largo else (0, 0)
			res |= {(int(t[3]) + dx * i, int(t[4]) + dy * i) for i in range(largo + 1)}
	return res


def forro(x, y, cara, pieza, hundida=0.0):
	"""Un tramo de muro de sillares por delante de la roca, dentro de la casilla de muro que hay al lado `cara` de (x, y): no quita sitio de paso."""
	dx, dy, giro = CARAS[cara]
	entra = 1.15 - 0.16 + 0.04
	return "; atrezo %s %d %d giro=%d dx=%.2f dz=%.2f dy=%.2f sin_cuerpo=si\n" % (pieza, x + dx, y + dy, giro, -dx * entra, -dy * entra, -hundida - 0.01)


def poner(pieza, x, y, giro=0, dx=0.0, dz=0.0, extra=""):
	return "; atrezo %s %d %d giro=%d dx=%.2f dz=%.2f%s sin_cuerpo=si\n" % (pieza, x, y, giro, dx, dz, extra)


def escombro(azar, x, y, dx, dz):
	return poner(azar.choice(("tc_escombro_a", "tc_escombro_b")), x, y, azar.randrange(360), dx, dz)


def tunel(filas, lineas):
	"""El recorrido principal, un túnel antiguo: en cada paso estrecho, enlosado, muros de sillares y los arcos de una bóveda que se cayó; en las salas, solo el enlosado gastado.
	Devuelve las líneas y las casillas de paso (de ahí se quita el vestido de cueva)."""
	azar = random.Random(1230)
	ocupadas = casillas_con_pieza(lineas)
	m = lambda i, j: filas[j][i] == "#"
	ruta = camino(filas)
	ns = lambda x, y: m(x - 1, y) and m(x + 1, y)
	eo = lambda x, y: m(x, y - 1) and m(x, y + 1)
	pasos = [c for c in ruta if ns(*c) or eo(*c)]
	res = ["; -- el túnel de los custodios: solo por el camino principal --\n"]
	hueco = False
	for x, y in ruta:
		if (x, y) in ocupadas or filas[y][x] not in ".g" or (ROSTRO[0] <= x <= ROSTRO[2] and ROSTRO[1] <= y <= ROSTRO[3]):
			continue
		lejos = min(abs(x - a) + abs(y - b) for a, b in pasos)
		hueco = lejos > 2 and not hueco and azar.random() > 0.6              # nunca dos huecos seguidos: el camino se tiene que poder seguir
		if not hueco:
			res.append(poner(azar.choice(("tc_suelo_a", "tc_suelo_a", "tc_suelo_b") if lejos == 0 else ("tc_suelo_b", "tc_suelo_b", "tc_suelo_d") if lejos <= 2 else ("tc_suelo_b", "tc_suelo_c", "tc_suelo_d", "tc_suelo_e")),
				x, y, azar.choice((0, 90, 180, 270))))
	muros = {"n": ["tc_muro_a", "tc_muro_trisquel", "tc_muro_roto_b", "tc_muro_a", "tc_muro_espiral", "tc_muro_roto_a"], "o": ["tc_muro_a", "tc_muro_roto_a", "tc_muro_a", "tc_muro_roto_b", "tc_muro_bajo"]}
	muros["e"] = muros["o"][2:] + muros["o"][:2]
	cuenta = {"n": 0, "o": 0, "e": 0}
	portales = tallas = 0
	portal_en, frentes, forrados = set(), set(), set()
	for x, y in pasos:
		if (x, y) not in ocupadas:
			for cara in "noe":                    # la del sur no se ve: queda de espaldas a la cámara
				if m(x + CARAS[cara][0], y + CARAS[cara][1]):
					forrados.add((x, y, cara))
					res.append(forro(x, y, cara, muros[cara][cuenta[cara] % len(muros[cara])]))
					cuenta[cara] += 1
		# portal en la boca sur, la que mira a la cámara: el arco de doble rosca, su muro a los lados, las antorchas y un círculo grabado delante. Uno de cada tres se ha caído.
		boca = [(x + k, y + 1) for k in (-1, 0, 1)]
		if ns(x, y) and not any(m(*c) for c in boca) and not any(c in ocupadas for c in boca):
			entero = portales % 3 != 2
			portal_en.add((x, y + 1))
			res.append(poner("tc_arco" if entero else "tc_arco_roto", x, y + 1, 0, 0.0, -1.10))
			if not entero:
				res.append(escombro(azar, x + 1, y + 1, -0.3, -0.45))
			for lado in (-1, 1):
				for k in (1, 2):
					c = (x + lado * k, y + 1)
					if m(*c) or not m(c[0], c[1] - 1) or c in ocupadas:
						break
					frentes.add(c)
					if c + ("n",) in forrados:
						continue
					forrados.add(c + ("n",))
					if c not in BOCAS_DE_MINA:
						res.append(forro(c[0], c[1], "n", "tc_muro_a" if k == 1 else ("tc_muro_trisquel", "tc_muro_espiral", "tc_muro_roto_b")[tallas % 3]))
					if k == 1 and (x, y + 1) not in SALIDAS_BUENAS:
						res.append("; antorcha pared %d %d giro=0 dx=0.00 dz=-0.97\n" % c)
					tallas += k == 2
			if not m(x, y + 2) and (x, y + 2) not in ocupadas:
				res.append("; atrezo %s_suelo %d %d\n" % (TALLAS[portales % len(TALLAS)], x, y + 2))
			portales += 1
	# los arcos de la bóveda, uno cada dos casillas del tramo: unos enteros, de otros quedan los arranques a los lados
	formas = [("tc_arco",), ("tc_costilla", "tc_costilla_baja"), ("tc_arco",), ("tc_arco_roto",), ("tc_costilla_rota", "tc_costilla")]
	arcos, vistos = 0, set()
	for x, y in pasos:
		if (x, y) in vistos:
			continue
		if ns(x, y):
			y1 = y
			while (x, y1 + 1) in pasos and ns(x, y1 + 1):
				y1 += 1
			tramo = []
			while (x, y1) in pasos and ns(x, y1):
				tramo.append((x, y1))
				y1 -= 1
			vistos.update(tramo)
			ultimo = tramo[0][1] + (1 if (x, tramo[0][1] + 1) in portal_en else 2)
			en_tramo, libres = 0, []
			for c in tramo:
				if c in ocupadas or filas[c[1]][c[0]] != "." or ultimo - c[1] < 2:
					if c not in ocupadas and filas[c[1]][c[0]] == ".":
						libres.append(c)
					continue
				ultimo = c[1]
				f = formas[en_tramo % len(formas)]
				en_tramo += 1
				arcos += 1
				res.append(poner(f[0], c[0], c[1]))
				if len(f) == 2:
					res.append(poner(f[1], c[0], c[1], 180))
				if f[0] != "tc_arco":
					res.append(escombro(azar, c[0], c[1], azar.choice((-0.72, 0.72)), azar.uniform(0.5, 0.8)))
			if len(tramo) >= 5 and libres:              # una antorcha en cada tramo largo, entre dos arcos
				res.append("; antorcha pared %d %d giro=90 dx=-0.97 dz=0.00\n" % libres[len(libres) // 2])
		else:
			vistos.add((x, y))
			if (x, y) in ocupadas or (x, y) in frentes:
				continue
			if not {(x - 1, y), (x + 1, y)} & set(pasos):       # un paso suelto de lado a lado: su arco entero, visto de canto
				res.append(poner("tc_arco", x, y, 90))
				arcos += 1
			elif (x + y) % 2 == 0 and filas[y][x] == ".":
				res.append(poner(azar.choice(("tc_costilla", "tc_costilla_baja")), x, y, 270))
				arcos += 1
	# pasillos de dos casillas de ancho (el que lleva a la guarida): muro a los dos lados y arranques de una bóveda más grande, ya caída
	anchos = []
	for x, y in ruta:
		izq = x if m(x - 1, y) else x - 1
		if m(izq - 1, y) and not m(izq, y) and not m(izq + 1, y) and m(izq + 2, y) and (izq, y) not in anchos:
			anchos.append((izq, y))
	for i, (x, y) in enumerate(anchos):
		for c, cara, giro in (((x, y), "o", 0), ((x + 1, y), "e", 180)):
			if c in ocupadas or c + (cara,) in forrados:
				continue
			forrados.add(c + (cara,))
			res.append(forro(c[0], c[1], cara, muros[cara][i % 5]))
			if i % 2 == 0:
				res.append(poner(("tc_costilla", "tc_costilla_baja", "tc_costilla_rota")[(i // 2 + (cara == "e")) % 3], c[0], c[1], giro))
				arcos += 1
	print("túnel: %d pasos, %d portales, %d arcos de bóveda" % (len(pasos), portales, arcos))
	return res, set(pasos) | frentes, forrados


def sin_cortar(filas, tapadas, c):
	"""¿Se puede cerrar la casilla `c` sin partir el suelo que la rodea?"""
	libre = lambda q: filas[q[1]][q[0]] not in "#W~" and q not in tapadas and q != c
	al = [(c[0] + i, c[1] + j) for i in (-1, 0, 1) for j in (-1, 0, 1) if (i, j) != (0, 0)]
	al = [q for q in al if libre(q)]
	if not al:
		return False
	vistas, cola = {al[0]}, [al[0]]
	while cola:
		q = cola.pop()
		for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
			n = (q[0] + d[0], q[1] + d[1])
			if n in al and n not in vistas:
				vistas.add(n)
				cola.append(n)
	return len(vistas) == len(al)


def restos(filas, lineas, antorchas, forrados):
	"""Las salas únicas: lo que queda de un sitio al que ya casi no va nadie. Muro a trozos en la pared del fondo, columnas rotas, un corro de enlosado comido por el verde y una pieza propia."""
	azar = random.Random(3012)
	ocupadas = casillas_con_pieza(lineas) | {(x, y) for _, x, y, *_ in SALIDA}
	ruta = set(camino(filas))
	escena = io.open(os.path.join(RAIZ, "escenas", "cueva_terrafina_concepto.gd"), encoding="utf-8").read()
	depie = {(int(a), int(b)) for a, b in re.findall(r"Vector2i\((\d+), (\d+)\)\]", escena[escena.index("const SALAS_TF"):escena.index("const HITOS_TF")])}
	m = lambda i, j: filas[j][i] == "#"
	res, limpias = ["; -- salas únicas: restos de un lugar poco transitado --\n"], set()
	for (x0, y0, x1, y1), suya, p_muro, p_losa, columnas in RESTOS:
		suelo = [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) if filas[y][x] == "."]
		fondo = [c for c in suelo if m(c[0], c[1] - 1)]
		libres = [c for c in fondo if c not in ocupadas and c not in depie]
		puesta = None
		if suya:
			sitios = [c for c in libres if c not in ruta and c not in antorchas and not any((c[0] + i, c[1] + j) in ocupadas for i in (-1, 0, 1) for j in (0, 1)) and sin_cortar(filas, ocupadas, c)]
			if not sitios:                              # sala pequeña: vale cualquier casilla suelta junto a una pared de los lados
				sitios = [c for c in suelo if c not in ocupadas and c not in depie and c not in ruta and (m(c[0] - 1, c[1]) or m(c[0] + 1, c[1])) and sin_cortar(filas, ocupadas, c)]
			if not sitios:
				sys.exit("No hay sitio para %s en la sala %s." % (suya, (x0, y0, x1, y1)))
			puesta = min(sitios, key=lambda c: abs(c[0] - (x0 + x1) / 2 - 0.3) + 0.6 * (c[1] - y0))
			res.append("; atrezo %s %d %d giro=%d dx=0.00 dz=%.2f sin_cuerpo=si bloquea=si\n" % (suya, puesta[0], puesta[1], 0, 0.0 if not m(puesta[0], puesta[1] - 1) else -0.70 if suya == "tc_estela" else -0.55))
			limpias.add(puesta)
		con_columna = {}                                # metidas a medias en la pared: solo asoman, no estorban
		for x, y in libres if columnas else ():
			if (x, y) != puesta and (x, y) not in antorchas:
				lado = -1 if m(x - 1, y) else 1 if m(x + 1, y) else 0
				if lado or (x - x0) % 4 == 2:
					con_columna[(x, y)] = lado
					res.append(poner(azar.choice(("tc_columna", "tc_columna_rota", "tc_columna_rota")), x, y, azar.choice((0, 90, 180, 270)), lado * 0.95, -1.0))
		# el muro que queda va por paños de dos o tres casillas, rotos en las puntas y con lo caído al pie
		sitio = [c for c in fondo if c != puesta and c not in ocupadas and c + ("n",) not in forrados]
		while sitio:
			if azar.random() > p_muro:
				sitio.pop(0)
				continue
			pano = [sitio.pop(0)]
			largo = azar.choice((2, 3))
			while sitio and len(pano) < largo and sitio[0] == (pano[-1][0] + 1, pano[-1][1]):
				pano.append(sitio.pop(0))
			for i, (x, y) in enumerate(pano):
				punta = "tc_muro_bajo" if len(pano) == 1 else "tc_muro_roto_b" if i == 0 else "tc_muro_roto_a" if i == len(pano) - 1 else None
				res.append(forro(x, y, "n", punta or ("tc_muro_a" if (x, y) in con_columna else azar.choice(("tc_muro_trisquel", "tc_muro_espiral")))))
				if punta and (x, y) not in antorchas and (x, y) not in con_columna:
					res.append(escombro(azar, x, y, azar.uniform(-0.5, 0.5), -0.75))
			if sitio and sitio[0] == (pano[-1][0] + 1, pano[-1][1]):
				sitio.pop(0)                               # un hueco: se ve la roca
		cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
		for x, y in suelo:
			if (x, y) in ocupadas or (x, y) in ruta or (x, y) in limpias:
				continue
			centro = 1.0 - max(abs(x - cx) / (x1 - x0 + 1), abs(y - cy) / (y1 - y0 + 1)) * 1.4
			if azar.random() < p_losa * 1.6 * max(centro, 0.15):
				res.append(poner(azar.choice(("tc_suelo_b", "tc_suelo_c", "tc_suelo_d", "tc_suelo_e") if centro > 0.5 else ("tc_suelo_c", "tc_suelo_e")), x, y, azar.choice((0, 90, 180, 270))))
			pared = [d for d in ((-1, 0), (1, 0), (0, -1)) if m(x + d[0], y + d[1])]
			if pared and (x, y) not in depie and azar.random() < 0.28:
				d = azar.choice(pared)
				res.append(poner(azar.choice(VERDE), x, y, azar.randrange(360), d[0] * 0.75 + (0 if d[0] else azar.uniform(-0.6, 0.6)), d[1] * 0.75 + (0 if d[1] else azar.uniform(-0.6, 0.6))))
	return res, limpias


def ruinas(filas, lineas):
	azar = random.Random(1230)
	ocupadas = casillas_con_pieza(lineas)
	m = lambda i, j: filas[j][i] == "#"
	res = ["; -- la sala de Giamonios: el santuario de los custodios, en ruinas --\n"]
	x0, y0, x1, y1 = ROSTRO
	fondo = {24: "tc_muro_trisquel", 25: "tc_muro_a", 29: "tc_muro_a", 30: "tc_muro_espiral", 31: "tc_muro_roto_a"}
	for x in range(x0, x1 + 1):
		if m(x, y0 - 1) and x not in ROSTRO_CARA:
			res.append(forro(x, y0, "n", fondo.get(x, "tc_muro_a")))
			res.append("; atrezo ss_hangingivy_0%d %d %d dx=%.2f dz=-1.06 dy=%.2f sin_cuerpo=si\n" % ((k := azar.choice((1, 3, 5))), x, y0, azar.uniform(-0.5, 0.5), 1.72 - {1: 0.59, 3: 0.56, 5: 1.03}[k]))
		if m(x, y1 + 1):
			res.append(forro(x, y1, "s", "tc_muro_bajo", azar.choice((0.0, 0.2, 0.35))))
	for y in range(y0, y1 + 1):
		for x, cara in ((x0, "o"), (x1, "e")):
			if m(x + CARAS[cara][0], y):
				res.append(forro(x, y, cara, azar.choice(MURO_ROTO + ["tc_muro_a"])))
	# dos columnas enteras escoltan el rostro; las demás, rotas o por el suelo
	for x, y, dx, dz, pieza in ((25, y0, 0.95, -0.95, "tc_columna"), (29, y0, -0.35, -0.95, "tc_columna"), (31, y0, 0.85, -0.90, "tc_columna_rota"),
			(24, y1, -0.90, 0.90, "tc_columna_rota"), (31, y1, 0.90, 0.90, "tc_columna_rota")):
		res.append(poner(pieza, x, y, 0, dx, dz))
	caida = next(((x, y) for x, y in ((30, 47), (30, 46), (29, 47), (25, 47)) if (x, y) not in ocupadas and sin_cortar(filas, ocupadas, (x, y))), None)
	if caida:
		res.append("; atrezo tc_columna_caida %d %d giro=15 dx=0.00 dz=0.30 sin_cuerpo=si bloquea=si\n" % caida)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if (x, y) not in ocupadas and (x, y) != caida and azar.random() < 0.9:
				res.append(poner(azar.choice(("tc_suelo_a", "tc_suelo_b", "tc_suelo_b", "tc_suelo_d", "tc_suelo_c")), x, y, azar.choice((0, 90, 180, 270))))
	res.append("; atrezo calca_trisquel_suelo 27 46 dx=1.15 dz=0.00\n")
	for x, y, dx, dz in ((31, 45, 0.70, 0.2), (24, 45, -0.70, 0.3), (28, 47, 0.3, 0.80), (30, 44, 0.75, -0.80)):
		res.append(escombro(azar, x, y, dx, dz))
	res += ["; antorcha pared %d %d giro=0 dx=0.00 dz=-0.97\n" % (x, y0) for x in (30,)]
	res.append("; -- la salida: leña seca y ramas donde se levanta el Xigantón, y verde donde llega el aire de fuera --\n")
	for pieza, x, y, giro, dx, dz in SALIDA:
		if m(x, y) or (x, y) in ocupadas:
			sys.exit("El vestido de la salida en %d,%d no cabe: hay que recolocarlo." % (x, y))
		res.append(poner(pieza, x, y, giro, dx, dz))
	return res


def vestir(filas, lineas):
	"""El vestido de la escena, con las reglas de tools/vestido_cueva_terra_fina.py sobre este mapa."""
	spec = importlib.util.spec_from_file_location("vestido_tf", os.path.join(RAIZ, "tools", "vestido_cueva_terra_fina.py"))
	v = importlib.util.module_from_spec(spec)
	spec.loader.exec_module(v)
	v.MAPA, v.DESTINO, v.TEMA_DE_ZONA = DESTINO, VESTIDO, TEMAS
	v.main()
	EVITA.clear()
	for l in lineas:
		t = l.lstrip(";").split()
		if len(t) > 4 and t[0] == "pieza" and t[2] in ("brasero", "contador", "cofre", "totem", "columna", "estatua", "tintero", "caja", "barril") and (int(t[3]), int(t[4])) not in CAMINO:
			EVITA.add((int(t[3]), int(t[4])))
	res = []
	for l in io.open(VESTIDO, encoding="utf-8"):
		t = l.lstrip(";").split()
		if len(t) > 3 and t[0] == "atrezo" and any(a <= int(t[2]) <= c and b <= int(t[3]) <= d for a, b, c, d in VESTIDAS):
			continue
		if len(t) > 3 and t[1] == "raices_colgantes":
			continue                                 # se recolocan abajo, en paredes que miran a la cámara
		res.append(l)
	for x, y in COLGANTES:
		if filas[y][x] not in ".g" or filas[y - 1][x] != "#":
			sys.exit("Las raíces colgantes de %d,%d necesitan suelo y muro al norte." % (x, y))
		res.append("; atrezo raices_colgantes %d %d giro=0 dx=0.00 dz=-0.60 sin_cuerpo=si\n" % (x, y))
	res[0] = "; VESTIDO de la copia jugable del concepto (%s). Lo GENERA tools/montar_cueva_concepto.py: cambiar allí y volver a lanzar.\n" % NIVEL
	res[1] = "; Lo lee escenas/Prueba%s.tscn. El mapa es %s.txt.\n" % (NIVEL, NIVEL)
	res.append("; atrezo calca_espiral_suelo 23 33 dx=1.15 dz=0.00\n")
	guia = guiar(filas, lineas)
	piedra, pasos, forrados = tunel(filas, lineas)
	antorchas = set()
	for l in res + guia + piedra:
		t = l.lstrip(";").split()
		if len(t) > 4 and t[:2] == ["antorcha", "pared"] and t[4] == "giro=0":
			antorchas.add((int(t[2]), int(t[3])))
	sueltos, limpias = restos(filas, lineas, antorchas, forrados)
	limpias |= pasos | set(camino(filas))
	def estorba(l):                                       # plantas y rocas de cueva donde ahora hay obra
		t = l.lstrip(";").split()
		return len(t) > 3 and t[0] == "atrezo" and (int(t[2]), int(t[3])) in limpias and "raices_colgantes" not in l and "calca" not in l
	res = [l for l in res if not estorba(l)] + guia + piedra + sueltos + ruinas(filas, lineas)
	io.open(VESTIDO, "w", encoding="utf-8", newline="\n").write("".join(res))
	# las piezas que cierran su casilla se declaran también en el mapa (la escena las pone solo desde el vestido): así las cuentan las comprobaciones del nivel
	solidas = [l for l in res if l.startswith("; atrezo tc_") and "bloquea=si" in l]
	with io.open(DESTINO, "a", encoding="utf-8", newline="\n") as f:
		f.write("".join(solidas))
	print("piezas que cierran su casilla: %d" % len(solidas))


if __name__ == "__main__":
	f, l = montar(sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, "herramientas", "generador_mapas", "conceptos", "Cueva_Terrafina.json"))
	io.open(DESTINO, "w", encoding="utf-8", newline="\n").write("\n".join(["".join(x) for x in f] + l) + "\n")
	print("escrito", DESTINO)
	vestir(f, l)
