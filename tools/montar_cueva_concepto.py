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
CAMINO = [(13, 114), (28, 90), (24, 76), (14, 67), (14, 56), (18, 48), (24, 41), (23, 30)]
LOSAS = ["ss_floor_4x4_01", "ss_floor_4x4_01_alt", "ss_floor_4x4_01_dmg", "ss_floor_4x4_01_dmg"]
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
MURO_ROTO = ["ss_wall_dmg_02", "ss_wall_dmg_03", "ss_wall_dmg_04"]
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
				if filas[n[1]][n[0]] not in "#W":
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
	"""Guiado sutil: losas de ruina rotas por el camino principal (enteras en los pasos, a trozos dentro de las salas) y dos antorchas en cada salida buena."""
	azar = random.Random(15)
	ocupadas = set()
	for l in lineas:
		t = l.lstrip(";").split()
		if len(t) > 4 and t[0] == "pieza" and t[2] != "vigia" and t[3].isdigit() and t[4].isdigit():
			ocupadas.add((int(t[3]), int(t[4])))
			for a, b in re.findall(r"(\d+),(\d+)", " ".join(k for k in t[5:] if k.startswith(("rieles=", "celdas=")))):
				ocupadas.add((int(a), int(b)))
	def paso(x, y):
		m = lambda i, j: filas[j][i] == "#"
		return (m(x - 1, y) and m(x + 1, y)) or (m(x, y - 1) and m(x, y + 1))
	pasos = [c for c in camino(filas) if paso(*c)]
	res = ["; -- camino principal: losas de ruina rotas y antorchas en la salida buena de cada cruce --\n"]
	for x, y in camino(filas):
		if (x, y) in ocupadas or filas[y][x] not in ".g" or any(a <= x <= c and b <= y <= d for a, b, c, d in VESTIDAS):
			continue
		cerca = any(abs(x - a) + abs(y - b) <= 2 for a, b in pasos)
		if azar.random() < (0.85 if cerca else 0.45):
			res.append("; atrezo %s %d %d giro=%d sin_cuerpo=si\n" % (azar.choice(LOSAS), x, y, azar.choice((0, 90, 180, 270))))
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
			for a, b in re.findall(r"(\d+),(\d+)", " ".join(k for k in t[5:] if k.startswith(("rieles=", "celdas=")))):
				res.add((int(a), int(b)))
	return res


def forro(x, y, cara, pieza, hundida=0.0):
	"""Un tramo de muro de ruinas por delante de la roca, dentro de la casilla de muro que hay al lado `cara` de (x, y): no quita sitio de paso."""
	dx, dy, giro = CARAS[cara]
	entra = 1.15 - 0.145 + 0.02
	return "; atrezo %s %d %d giro=%d dx=%.2f dz=%.2f dy=%.2f sin_cuerpo=si\n" % (pieza, x + dx, y + dy, giro, -dx * entra, -dy * entra, -hundida - 0.02)


def ruinas(filas, lineas):
	azar = random.Random(1230)
	ocupadas = casillas_con_pieza(lineas)
	m = lambda i, j: filas[j][i] == "#"
	res = ["; -- la sala de Giamonios: antiguas ruinas --\n"]
	x0, y0, x1, y1 = ROSTRO
	for x in range(x0, x1 + 1):
		if m(x, y0 - 1) and x not in ROSTRO_CARA:
			hundida = azar.choice((0.0, 0.0, 0.35))
			res.append(forro(x, y0, "n", azar.choice(["ss_wall_04", "ss_wall_windows_01"] + MURO_ROTO[:1]), hundida))
			if hundida == 0.0:
				res.append("; atrezo ss_hangingivy_0%d %d %d dx=%.2f dz=-1.10 dy=%.2f sin_cuerpo=si\n" % ((k := azar.choice((1, 3, 5))), x, y0, azar.uniform(-0.5, 0.5), 1.68 - {1: 0.59, 3: 0.56, 5: 1.03}[k]))
		if m(x, y1 + 1):
			res.append(forro(x, y1, "s", "ss_wall_half_04", azar.choice((0.0, 0.2, 0.4))))
	for y in range(y0, y1 + 1):
		for x, cara in ((x0, "o"), (x1, "e")):
			if m(x + CARAS[cara][0], y):
				res.append(forro(x, y, cara, azar.choice(MURO_ROTO + ["ss_wall_04"]), azar.choice((0.0, 0.3, 0.6))))
	# pilares arrimados a la pared del fondo, a los lados del rostro, y dos rotos en las esquinas de delante
	for x, y, dx, dz, pieza in ((25, y0, 1.15, -0.82, "ss_pillar_02"), (29, y0, 0.0, -0.95, "ss_pillar_04"), (31, y0, 0.72, -0.72, "ss_pillar_01_dmg"),
			(24, y1, -0.78, 0.78, "ss_pillar_03"), (30, y1, 0.6, 0.78, "ss_pillar_03")):
		if (x, y) in ocupadas and pieza == "ss_pillar_04":
			x, dx = x + 1, 0.0
		res.append("; atrezo %s %d %d dx=%.2f dz=%.2f sin_cuerpo=si\n" % (pieza, x, y, dx, dz))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if (x, y) not in ocupadas and azar.random() < 0.9:
				res.append("; atrezo %s %d %d giro=%d sin_cuerpo=si\n" % (azar.choice(LOSAS + LOSAS[:2]), x, y, azar.choice((0, 90, 180, 270))))
	res.append("; atrezo calca_trisquel_suelo 27 46 dx=1.15 dz=0.00\n")
	for x, y, dx, dz in ((31, 45, 0.70, 0.2), (24, 45, -0.70, 0.3), (28, 47, 0.3, 0.80), (30, 44, 0.75, -0.80)):
		res.append("; atrezo ss_rubble_0%d %d %d giro=%d dx=%.2f dz=%.2f sin_cuerpo=si\n" % (azar.choice((1, 2)), x, y, azar.randrange(360), dx, dz))
	res += ["; antorcha pared %d %d giro=0 dx=0.00 dz=-0.97\n" % (x, y0) for x in (30,)]

	res.append("; -- túnel deteriorado: restos de galería solo por el camino principal --\n")
	ruta = camino(filas)
	pasos = [c for c in ruta if (m(c[0] - 1, c[1]) and m(c[0] + 1, c[1])) or (m(c[0], c[1] - 1) and m(c[0], c[1] + 1))]
	portales = tallas = 0
	for x, y in pasos:
		for cara in "noe":                    # la del sur no se ve: queda de espaldas a la cámara
			dx, dy, _ = CARAS[cara]
			if (x, y) in ocupadas or not m(x + dx, y + dy) or azar.random() > 0.8:
				continue
			res.append(forro(x, y, cara, azar.choice(MURO_ROTO + ["ss_wall_04"]), azar.choice((0.0, 0.25, 0.5, 0.8))))
			if azar.random() < 0.4:
				res.append("; atrezo ss_rubble_0%d %d %d giro=%d dx=%.2f dz=%.2f escala=0.70 sin_cuerpo=si\n" % (azar.choice((1, 2)), x, y, azar.randrange(360),
					dx * 0.85 + (azar.uniform(-0.5, 0.5) if dx == 0 else 0), dy * 0.85 + (azar.uniform(-0.5, 0.5) if dy == 0 else 0)))
		# portal: dos pilares (y su arco, si no se ha caído) en la boca sur del paso, la que mira a la cámara; así se ve por dónde se sigue
		boca = [(x + k, y + 1) for k in (-1, 0, 1)]
		if m(x - 1, y) and m(x + 1, y) and not any(m(*c) for c in boca) and not any(c in ocupadas for c in boca):
			entero = portales % 3 != 2
			portales += 1
			res.append("; atrezo ss_pillar_04 %d %d dx=0.75 dz=-0.84 sin_cuerpo=si\n" % (x - 1, y + 1))
			res.append("; atrezo %s %d %d dx=-0.75 dz=-0.84 sin_cuerpo=si\n" % ("ss_pillar_04" if entero else "ss_pillar_03", x + 1, y + 1))
			if entero:
				res.append("; atrezo ss_arch_01 %d %d dz=-0.84 dy=1.78 sin_cuerpo=si\n" % (x, y + 1))
			# fachada de los custodios (lámina 37 de Terra-Fina.pdf): muro de obra a los lados, con su talla, antorchas y un círculo grabado delante
			for lado in (-1, 1):
				for k in (1, 2):
					c = (x + lado * k, y + 1)
					if m(*c) or not m(c[0], c[1] - 1) or c in ocupadas:
						break
					res.append(forro(c[0], c[1], "n", "ss_wall_04" if k == 1 or entero else "ss_wall_dmg_02"))
					if k == 1 and (x, y + 1) not in SALIDAS_BUENAS:
						res.append("; antorcha pared %d %d giro=0 dx=0.00 dz=-0.97\n" % c)
					if k == 2:
						res.append("; atrezo %s %d %d dz=-1.0\n" % (TALLAS[tallas % len(TALLAS)] + "_muro", c[0], c[1]))
						tallas += 1
			if not m(x, y + 2) and (x, y + 2) not in ocupadas:
				res.append("; atrezo %s_suelo %d %d\n" % (TALLAS[portales % len(TALLAS)], x, y + 2))
	res.append("; -- la salida: leña seca y ramas donde se levanta el Xigantón, y verde donde llega el aire de fuera --\n")
	for pieza, x, y, giro, dx, dz in SALIDA:
		if m(x, y) or (x, y) in ocupadas:
			sys.exit("El vestido de la salida en %d,%d no cabe: hay que recolocarlo." % (x, y))
		res.append("; atrezo %s %d %d giro=%d dx=%.2f dz=%.2f sin_cuerpo=si\n" % (pieza, x, y, giro, dx, dz))
	print("ruinas: %d pasos, %d portales" % (len(pasos), portales))
	return res


def vestir(filas, lineas):
	"""El vestido de la escena, con las reglas de tools/vestido_cueva_terra_fina.py sobre este mapa."""
	spec = importlib.util.spec_from_file_location("vestido_tf", os.path.join(RAIZ, "tools", "vestido_cueva_terra_fina.py"))
	v = importlib.util.module_from_spec(spec)
	spec.loader.exec_module(v)
	v.MAPA, v.DESTINO, v.TEMA_DE_ZONA = DESTINO, VESTIDO, TEMAS
	v.main()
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
	res += guiar(filas, lineas)
	res += ruinas(filas, lineas)
	io.open(VESTIDO, "w", encoding="utf-8", newline="\n").write("".join(res))


if __name__ == "__main__":
	f, l = montar(sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, "herramientas", "generador_mapas", "conceptos", "Cueva_Terrafina.json"))
	io.open(DESTINO, "w", encoding="utf-8", newline="\n").write("\n".join(["".join(x) for x in f] + l) + "\n")
	print("escrito", DESTINO)
	vestir(f, l)
