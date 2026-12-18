"""Compone mundo/datos_nivel/mapas/CuevaTerrafinaLuz.txt: la PRUEBA DE LUZ Y COHERENCIA de la Cueva de Terra Fina (3/12/2026).

Uso (desde la raíz del repo; solo librería estándar):
    python tools/mapa_cueva_terrafina_luz.py

Qué hace:
  1. Copia la rejilla de mundo/datos_nivel/mapas/Cueva_Terrafina.txt (el nivel de verdad, que NO se toca) y sus piezas de puzle, jarrones,
     braseros y cofres. Quita enemigos (letras W, A y gatopedros), salidas, zonas de luz y los datos del generador: es una prueba para mirar.
  2. Viste cada sala con su PALETA de assets (los que pasaron el filtro: docs/CUEVA_TERRAFINA_LUZ_2026-12-03.md). Las piezas son `; atrezo`
     (decorado: no cierran casillas). Las de borde van pegadas a la pared y las grandes solo donde la sala es ancha, para no tapar el paso.
  3. Añade el techo de sombra con boquetes (lo usan las luces «tragaluces» de escenas/cueva_terrafina_luz.gd).
Mismo resultado cada vez (semilla fija). Para cambiar lo que sale, tocar SALAS, PALETAS, HEROES o BOQUETES y volver a lanzar.
"""
import io
import os
import random

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEN = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", "Cueva_Terrafina.txt")
DESTINO = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", "CuevaTerrafinaLuz.txt")
SEMILLA = 3122026

# ---------------------------------------------------------------------------------------------------------------------------------------------
# SALAS: nombre -> (x0, y0, x1, y1) inclusive, en casillas. Lo que no cae en ninguna usa «galeria».
# ---------------------------------------------------------------------------------------------------------------------------------------------
SALAS = {
	"boca": (20, 30, 28, 38),          # entrada desde Monte Sumicio: el exterior se mete dentro
	"mina": (29, 23, 45, 35),          # donde estaban los goblins: campamento de mina
	"charca": (13, 17, 32, 30),        # agua y cristales azules
	"setas": (3, 11, 12, 29),          # oeste: setas gigantes y bioluminiscencia
	"santuario": (31, 2, 52, 9),       # norte: tótems, arco y símbolos
	"este": (44, 13, 63, 31),          # río del este: raíces y cristales rojos junto a los braseros
	"cristales": (59, 6, 69, 34),      # rincones del este: geodas y hexágonos
	"galeria": (12, 3, 44, 22),        # el centro de tierra pisada: raíces, columnas, estalagmitas
}
ORDEN_SALAS = ["boca", "mina", "santuario", "cristales", "este", "setas", "charca", "galeria"]   # si se pisan, manda la primera

# ---------------------------------------------------------------------------------------------------------------------------------------------
# PALETAS por sala: [(id, peso)]. «borde» = pegado a una pared (mirando a la sala); «borde_bajo» = contra la pared SUR (delante de la cámara:
# solo cosas bajas); «centro» = piezas grandes donde la sala es ancha; «suelo» = menudo esparcido; «luz» = lo que alumbra (con su luz propia).
# Packs: lost_ (Stylized Lost Cave), pn_ (Pure Nature), shd_ (Stylescape HD), fe_ (Fantasy Environment, LICENCIA SIN CONFIRMAR: solo prueba)
# y sin prefijo el kit propio (arte/piezas). Ningún asset se deforma: todas a escala 1.
# ---------------------------------------------------------------------------------------------------------------------------------------------
def L(*ids, p=1):
	return [(i, p) for i in ids]


PALETAS = {
	"galeria": {   # tierra: raíces, musgo, columnas y estalagmitas
		"borde": L("lost_smallroot_a", "lost_smallroot_b", "lost_smallroot_c", "lost_smallroot_e", "raices_colgantes", "raices_musgo", "musgo_colgante", p=2)
			+ L("lost_wallgrassclump_a", "lost_wallgrassclump_b", "berrocal_musgo", "pn_fantasyforest_mossyrock_1", "lost_stonearray_c", "estalagmitas_a", "estalagmitas_b", "shd_forestrock_01", "shd_forestrock_03",
				"pn_fantasyforest_tinderfungus_1", "roca_est_1"),
		"borde_bajo": L("piedras", "pn_mountains_pebble1", "lost_groundcover_a", "piedra_est_0", "shd_forestrock_scatter_01", "pn_fantasyforest_smallroot1"),
		"centro": L("lost_stonecolumn_a", "lost_stalagmite_a", "lost_stalagmite_b", "estalagmitas_b", "lost_totemrock_a", "shd_rock_04"),
		"suelo": L("piedra_est_0", "piedra_est_1", "pn_fantasyforest_grassmoss", "lost_groundcover_a", "lost_groundcover_b", "pn_fantasyforest_smallroot1",
			"lost_smallgroundcover", "shd_forestrock_scatter_01"),
		"p_borde": 0.45, "p_centro": 0.10, "p_suelo": 0.16,
	},
	"mina": {      # campamento de mina de los goblins
		"borde": L("lost_barrel_a", "lost_barrel_c", "lost_barrel_e", "lost_box_a", "lost_box_c", "lost_box_e", "lost_brokenbox_a", "lost_bag_a", "lost_bag_c",
			"lost_woodsupport", "lost_sidesupport_a", "lost_toolbox", "lost_toolshelf", "lost_pickaxe", "lost_shovel", "lost_dynamite_b", "lost_barrier",
			"lost_ledder", "fe_woodenplanks01", "carro_fardos"),
		"borde_bajo": L("lost_woodenplank", "lost_rope_a", "lost_brokenparts", "lost_pickaxe", "piedras", "lost_dynamite_a"),
		"centro": L("lost_trolley_c", "lost_brokenrail_a", "lost_brokenrail_b"),
		"suelo": L("lost_brokenparts", "piedra_est_0", "lost_dynamite_a", "pn_mountains_pebble1", "lost_rope_b"),
		"p_borde": 0.55, "p_centro": 0.15, "p_suelo": 0.12,
	},
	"charca": {    # agua y cristales azules
		"borde": L("lost_crystal_blue_b", "lost_crystal_blue_c", "lost_singlecrystal_blue_a", "lost_singlecrystal_blue_b", "rocas_salpicadura", "alga_cueva",
			"lost_glowingplant_a", "lost_glowingplant_b", "lost_glowingplant_c", "lost_wallgrassclump_c", "lost_hex_f", "roca_cristal", "pn_islands_boulder_8"),
		"borde_bajo": L("lost_smallcrystals", "lost_singlecrystal_blue_d", "lost_hex_f", "rocas_pequenas"),
		"centro": L("lost_hex_e", "lost_hex_c", "roca_cristal"),
		"suelo": L("lost_smallcrystals", "esquirla_cristal", "lost_singlecrystal_blue_c", "piedra_est_1"),
		"p_borde": 0.45, "p_centro": 0.12, "p_suelo": 0.14,
	},
	"setas": {     # setas gigantes y bioluminiscencia
		"borde": L("setas_azules", "setas_rojas", "setas_marrones", "lost_largemushrooms_a", "lost_largemushrooms_c", "lost_middlemushrooms_a",
			"lost_middlemushrooms_b", "pn_fantasyforest_tinderfungus_1", "pn_fantasyforest_tinderfungus_2", "pn_fantasyforest_mushroomsstack_1",
			"pn_fantasyforest_mushroomsstack_3", "lost_smallmushrooms_a", "pn_fantasyforest_ivyheart01", "pn_fantasyforest_ivyheart05", "musgo_colgante",
			"lost_glowingplant_b"),
		"borde_bajo": L("lost_groundmushrooms_a", "lost_groundmushrooms_b", "lost_smallmushrooms_a", "lost_smallmushrooms_c", "pn_fantasyforest_smallmushroom_1",
			"lost_spiral_plant"),
		"centro": L("lost_largemushrooms_b", "lost_largemushrooms_a", "setas_rojas", "pn_fantasyforest_mossyrock_3"),
		"suelo": L("lost_groundmushrooms_b", "lost_smallmushrooms_c", "pn_fantasyforest_grassmoss", "lost_violetflowercluster", "lost_smallmushrooms_b"),
		"p_borde": 0.55, "p_centro": 0.15, "p_suelo": 0.22,
	},
	"santuario": { # tótems, velas y símbolos
		"borde": L("lost_totemrock_a", "lost_totemrock_b", "lost_totemrock_c", "lost_stonearray_c", "lost_totemstone_b", "shd_animalskull_02",
			"lost_wallgrassclump_b", "pn_fantasyforest_ivyheart01")
			+ L("lost_calca_symbol_a", "lost_calca_symbol_b", "lost_calca_symbol_c", "lost_calca_symbol_d", p=2),
		"borde_bajo": L("shd_animalskull_01", "piedras", "lost_groundcover_b"),
		"centro": L("lost_totemrock_b", "lost_stonecolumn_a"),
		"suelo": L("piedra_est_0", "shd_forestrock_scatter_01", "lost_groundcover_b"),
		"p_borde": 0.5, "p_centro": 0.10, "p_suelo": 0.10,
	},
	"este": {      # río del este: raíces y cristales rojos (fuego)
		"borde": L("raices_colgantes", "lost_root_d", "lost_smallroot_a", "lost_smallroot_d", "raices_musgo", "berrocal_musgo", "pn_fantasyforest_mossyrock_2",
			"lost_stonearray_c", "lost_crystal_red_a", "lost_crystal_red_c", "lost_singlecrystal_red_a", "shd_forestrock_03", "estalagmitas_a"),
		"borde_bajo": L("piedras", "lost_singlecrystal_red_b", "pn_fantasyforest_smallroot1", "shd_forestrock_scatter_01"),
		"centro": L("lost_stalagmite_b", "lost_stonearray_b", "pn_fantasyforest_mossyrock_4", "roca_est_0"),
		"suelo": L("piedra_est_1", "lost_groundcover_a", "lost_singlecrystal_red_b"),
		"p_borde": 0.45, "p_centro": 0.10, "p_suelo": 0.14,
	},
	"cristales": { # geodas y hexágonos
		"borde": L("lost_hex_c", "lost_hex_d", "lost_crystal_blue_b", "lost_crystal_red_a", "lost_singlecrystal_blue_a", "lost_singlecrystal_red_a", "lost_hex_b"),
		"borde_bajo": L("lost_hex_f", "lost_smallcrystals"),
		"centro": L("lost_hex_e", "lost_hex_a"),
		"suelo": L("lost_smallcrystals", "esquirla_cristal", "lost_singlecrystal_blue_d"),
		"p_borde": 0.5, "p_centro": 0.12, "p_suelo": 0.15,
	},
	"boca": {      # el exterior se mete dentro
		"borde": L("lost_fern_a", "shd_fern_01", "pn_fantasyforest_largefern1", "pn_fantasyforest_largefern3", "helechos_cueva", "lost_wallgrassclump_a",
			"lost_bush", "carro_fardos", "lost_smallroot_b", "pn_fantasyforest_ivyheart05", "tronco_musgoso", "berrocal_musgo"),
		"borde_bajo": L("shd_mossy_grass_01", "lost_clover_cluster", "pn_fantasyforest_deadleaves1", "lost_roundleaf_cluster", "shd_branches_01"),
		"centro": L("pn_fantasyforest_mossyrock_2"),
		"suelo": L("shd_mossy_grass_01", "pn_fantasyforest_deadleaves1", "lost_clover_cluster", "pn_fantasyforest_grassmoss", "lost_flowers_a"),
		"p_borde": 0.6, "p_centro": 0.1, "p_suelo": 0.3,
	},
}

# Piezas protagonistas (a mano): (id, x, y, {giro, dx, dz}). Casillas comprobadas sobre la rejilla de Cueva_Terrafina.
HEROES = [
	# boca
	("lost_arch", 25, 32, {}), ("shd_fallenlog_01", 23, 34, {"giro": 20}), ("shd_stump_old_02", 27, 35, {}),
	# galería de tierra
	("lost_stalagmite_a", 16, 14, {}), ("lost_stonecolumn_b", 30, 13, {}), ("lost_root_b", 26, 12, {}), ("lost_stonearray_c", 34, 16, {"giro": 30}),
	("lost_root_a", 21, 10, {}), ("roca_musgosa", 19, 18, {}),
	# charca
	("lost_crystal_blue_a", 29, 20, {}), ("lost_crystal_blue_b", 29, 22, {"giro": 40}), ("lost_hex_c", 28, 18, {}), ("lost_glowingplant_a", 27, 23, {}),
	("lost_glowingplant_c", 28, 24, {}),
	# mina
	("lost_straightrail_b", 38, 28, {"giro": 90}), ("lost_straightrail_b", 38, 30, {"giro": 90}), ("lost_straightrail_b", 38, 32, {"giro": 90}),
	("lost_trolley_a", 38, 30, {"giro": 90}), ("lost_beamsupport_a", 31, 27, {}), ("lost_supportbeam", 33, 30, {}), ("lost_cart", 36, 30, {"giro": 200}),
	("lost_toolshelf", 39, 29, {"giro": 270}),
	# santuario
	("lost_shrinearch", 34, 5, {}), ("lost_totem_a", 36, 7, {}), ("lost_totemstone_b", 32, 6, {"giro": 70}), ("lost_calca_symbol_a", 32, 4, {}),
	("lost_calca_symbol_c", 47, 3, {}), ("lost_totemrock_c", 48, 4, {}), ("lost_totemrock_b", 49, 6, {}),
	# setas oeste
	("lost_largemushrooms_b", 8, 13, {}), ("lost_largemushrooms_b", 10, 18, {}), ("lost_largemushrooms_a", 6, 26, {}),
	# este
	("lost_root_a", 51, 17, {}), ("lost_crystal_red_b", 49, 27, {}), ("lost_stalagmite_b", 58, 19, {}), ("lost_stonecolumn_a", 53, 20, {}),
	# cristales
	("lost_hex_a", 64, 8, {}), ("lost_crystal_blue_a", 67, 11, {}), ("lost_hex_d", 61, 27, {}), ("lost_crystal_red_c", 63, 26, {}),
]

# Boquetes del techo de sombra (luces «tragaluces»): (cx, cy, radio) en casillas, uno o dos por sala.
BOQUETES = [(24.5, 33.0, 1.6), (17.0, 13.5, 1.4), (30.0, 15.0, 1.2), (26.5, 21.0, 1.5), (34.0, 28.5, 1.4), (34.5, 5.5, 1.3), (8.0, 13.0, 1.1),
	(8.0, 26.5, 1.1), (54.0, 18.0, 1.6), (49.0, 27.0, 1.2), (65.5, 9.0, 1.2), (62.0, 27.5, 1.2)]

OCUPADAS_ORIGINAL = set()   # casillas de las piezas del nivel original (se rellena en main)
BRASEROS_ORIGINAL = set()   # braseros del nivel original: cuentan como fuego para separar las antorchas

# Antorchas: separación mínima entre dos fuegos (casillas) y cuánto se arrima la de pared a su muro (casillas desde el centro de su casilla).
SEP_ANTORCHA = 6.0
# Cuánto se arriman a su pared las piezas de borde (casillas desde el centro de su casilla). Con los muros homogéneos la roca llena la
# casilla de muro entera: con 0,5 quedaban enterradas dentro.
BORDE_ARRIMO = 0.18
# Grupos de plantas también en suelo abierto: probabilidad = la de la sala × esto.
GRUPO_ABIERTO = 0.35
ANTORCHA_PARED_DESP = 0.42

# Familias de plantas para los GRUPOS (Pablo: «puedes poner grupos de plantas porque quedan bien»). Cada grupo usa una sola familia.
GRUPOS = {
	"helechos": ["lost_fern_a", "helechos_cueva", "shd_fern_01", "pn_fantasyforest_largefern1", "pn_fantasyforest_largefern3"],
	"setas": ["lost_largemushrooms_a", "lost_largemushrooms_c", "lost_middlemushrooms_a", "lost_middlemushrooms_b", "lost_smallmushrooms_a",
		"lost_smallmushrooms_b", "lost_smallmushrooms_c", "lost_groundmushrooms_a", "setas_marrones", "pn_fantasyforest_mushroomsstack_1"],
	"setas_azules": ["setas_azules", "lost_smallmushrooms_a", "lost_smallmushrooms_b", "lost_groundmushrooms_b", "pn_fantasyforest_tinderfungus_1"],
	"matas": ["lost_wallgrassclump_a", "lost_wallgrassclump_b", "lost_wallgrassclump_c", "lost_roundleaf_cluster", "lost_clover_cluster",
		"shd_mossy_grass_01", "pn_fantasyforest_grassmoss"],
	"brillantes": ["lost_glowingplant_a", "lost_glowingplant_b", "lost_glowingplant_c", "lost_spiral_plant", "lost_violetflowercluster"],
	"raices": ["lost_smallroot_a", "lost_smallroot_b", "lost_smallroot_c", "lost_smallroot_e", "raices_musgo", "pn_fantasyforest_smallroot1"],
}
GRUPOS_SALA = {
	"galeria": (["raices", "matas", "setas", "helechos"], 0.30), "boca": (["helechos", "matas", "helechos"], 0.45),
	"setas": (["setas", "setas_azules", "brillantes"], 0.40), "charca": (["brillantes", "matas"], 0.30), "este": (["raices", "matas", "setas"], 0.30),
	"santuario": (["matas"], 0.15), "mina": (["matas"], 0.08), "cristales": (["brillantes"], 0.20),
}
for _s, (_g, _p) in GRUPOS_SALA.items():
	PALETAS[_s]["grupos"] = _g
	PALETAS[_s]["p_grupo"] = _p
	PALETAS[_s]["p_borde"] = min(0.85, PALETAS[_s]["p_borde"] + 0.2)     # más densidad junto a las paredes
	PALETAS[_s]["p_suelo"] = PALETAS[_s]["p_suelo"] + 0.1


def leer_origen():
	rejilla, notas = [], []
	for linea in io.open(ORIGEN, encoding="utf-8"):
		linea = linea.rstrip("\n")
		if linea.startswith(";"):
			notas.append(linea)
		elif linea.strip():
			rejilla.append(list(linea))
	return rejilla, notas


def main():
	rejilla, notas = leer_origen()
	alto, ancho = len(rejilla), len(rejilla[0])
	# 1. Sin enemigos de letra (W goblin, A arquero, G elemental): suelo.
	for y in range(alto):
		for x in range(ancho):
			if rejilla[y][x] in "WAG":
				rejilla[y][x] = "."
			elif rejilla[y][x] in "TS":
				OCUPADAS_ORIGINAL.add((x, y))
	# 1b. Muros interiores finos (Pablo, 3/12): un muro de DOS casillas entre dos suelos pasa a tabique de una (la casilla del norte o del oeste se
	# vuelve suelo). La maqueta viste los tabiques con lajas finas (PAREDES_LC.MODO = "homogeneo"). No abre pasos: la otra casilla sigue siendo muro.
	def es_suelo0(x, y):
		return 0 <= x < ancho and 0 <= y < alto and rejilla[y][x] in ".gTS~"
	cambios = []
	for y in range(1, alto - 1):
		for x in range(1, ancho - 1):
			if rejilla[y][x] != "#":
				continue
			for dx, dy in ((1, 0), (0, 1)):
				if es_suelo0(x - dx, y - dy) and rejilla[y - dy][x - dx] != "~" and 0 <= y + dy < alto and 0 <= x + dx < ancho \
						and rejilla[y + dy][x + dx] == "#" and es_suelo0(x + 2 * dx, y + 2 * dy) and 0 < x + dx < ancho - 1 and 0 < y + dy < alto - 1:
					cambios.append((x, y, dx, dy, "g" if rejilla[y - dy][x - dx] == "g" else "."))
					break
	protegidas = set()     # la casilla que queda de tabique no puede volverse suelo después (abriría un paso)
	hechos = 0
	for x, y, dx, dy, l in cambios:
		if (x, y) in protegidas or rejilla[y + dy][x + dx] != "#":
			continue
		rejilla[y][x] = l
		protegidas.add((x + dx, y + dy))
		hechos += 1
	cambios = [None] * hechos
	print("muros de 2 casillas que pasan a tabique:", len(cambios))
	# Piezas del original que se quedan (puzles, braseros, jarrones, cofres, puente).
	quitar = ("salida", "gatopedro", "vigia")
	piezas = []
	for n in notas:
		t = n.lstrip(";").split()
		if len(t) >= 3 and t[0] == "pieza" and not any(q in t[2] for q in quitar) and not t[1].startswith("llegada_"):
			piezas.append(n)
			if len(t) >= 5 and t[3].isdigit() and t[4].isdigit():
				OCUPADAS_ORIGINAL.add((int(t[3]), int(t[4])))
				if t[2] == "brasero":
					BRASEROS_ORIGINAL.add((int(t[3]), int(t[4])))
		elif len(t) >= 2 and t[0] == "puzle":
			piezas.append(n)
	salida = []
	salida.append("; PRUEBA DE LUZ Y COHERENCIA de la Cueva de Terra Fina (3/12/2026). Lo GENERA tools/mapa_cueva_terrafina_luz.py: cambiar allí y volver a lanzar.")
	salida.append("; Escena: escenas/PruebaCuevaTerrafinaLuz.tscn (reglas: escenas/cueva_terrafina_luz.gd; Alt+1..7 luces, Ctrl+1..7 salas).")
	salida.append("; La rejilla es la de Cueva_Terrafina.txt (el nivel de verdad no se toca) sin enemigos ni salidas. Filtro de assets: docs/CUEVA_TERRAFINA_LUZ_2026-12-03.md.")
	salida.append("; # pared (rocas del pack Lost Cave) · . suelo · ~ agua honda · S inicio · T brasero · g tierra pisada · « » precipicio")
	for fila in rejilla:
		salida.append("".join(fila))
	salida.append(";")
	salida.append("; --- piezas del nivel original (puzles, braseros, jarrones, cofres) ---")
	salida.extend(piezas)
	salida.append(";")
	salida.append("; --- techo de sombra (solo lo enseñan las luces con techo: tragaluces) ---")
	salida.append("; techo -12 -12 %d %d alto=9 bruma=0.08 polvo=d8c8a8" % (ancho + 11, alto + 11))
	for b in BOQUETES:
		salida.append("; boquete %.1f %.1f %.1f" % b)
	salida.append(";")
	salida.append("; --- atrezo por sala ---")
	salida.extend(vestir(rejilla))
	io.open(DESTINO, "w", encoding="utf-8", newline="\n").write("\n".join(salida) + "\n")
	print("escrito", DESTINO)


DIRS = [(0, -1, 0.0), (-1, 0, 90.0), (0, 1, 180.0), (1, 0, 270.0)]     # pared al N, O, S, E -> giro que hace mirar la pieza al lado contrario
S_U = 2.3      # lado de la casilla en u


def sala_de(x, y):
	for n in ORDEN_SALAS:
		x0, y0, x1, y1 = SALAS[n]
		if x0 <= x <= x1 and y0 <= y <= y1:
			return n
	return "galeria"


def vestir(rejilla):
	alto, ancho = len(rejilla), len(rejilla[0])
	rnd = random.Random(SEMILLA)

	def suelo(x, y):
		return 0 <= x < ancho and 0 <= y < alto and rejilla[y][x] in ".gTS"

	def libre(x, y):
		return 0 <= x < ancho and 0 <= y < alto and rejilla[y][x] in ".g"

	ocupadas = set()
	for (x, y) in OCUPADAS_ORIGINAL:
		for dx in (-1, 0, 1):
			for dy in (-1, 0, 1):
				ocupadas.add((x + dx, y + dy))
	for h in HEROES:
		ocupadas.add((h[1], h[2]))
	lineas = []
	cuenta = {}

	def poner(pid, x, y, **kw):
		extra = "".join(" %s=%s" % (k, ("%.2f" % v) if isinstance(v, float) else v) for k, v in kw.items())
		lineas.append("; atrezo %s %d %d%s" % (pid, x, y, extra))
		cuenta[pid] = cuenta.get(pid, 0) + 1

	def elegir(lista):
		total = sum(p for _, p in lista)
		r = rnd.uniform(0, total)
		for pid, p in lista:
			r -= p
			if r <= 0:
				return pid
		return lista[-1][0]

	# Héroes (a mano)
	lineas.append("; -- piezas protagonistas de cada sala (a mano) --")
	for pid, x, y, kw in HEROES:
		if not suelo(x, y):
			print("AVISO: la pieza %s cae en (%d, %d), que no es suelo ('%s')" % (pid, x, y, rejilla[y][x]))
		poner(pid, x, y, **kw)
	def tabique(x, y):
		return any(suelo(x + dx, y + dy) and suelo(x - dx, y - dy) for dx, dy in ((1, 0), (0, 1)))

	# Antorchas (Pablo, 3/12: «la iluminación la darán antorchas repartidas; de pared o de suelo; no grupos de antorchas»). Dos pasadas: primero
	# de pared (pared norte, este u oeste GRUESA: la sur queda de espaldas a la cámara y los tabiques son finos), luego de pie donde aún falte luz.
	# Ninguna a menos de SEP_ANTORCHA casillas de otra ni de un brasero del nivel. Línea: «; antorcha pared|pie x y [giro=] [dx=] [dz=]».
	lineas.append("; -- antorchas (las monta escenas/cueva_terrafina_luz.gd con PiezaFuego3D: antorcha_pared / antorcha_pie) --")
	fuegos = [(x, y) for (x, y) in OCUPADAS_ORIGINAL if rejilla[y][x] == "T"]
	fuegos += [(x, y) for (x, y) in BRASEROS_ORIGINAL]
	celdas = [(x, y) for y in range(alto) for x in range(ancho) if libre(x, y) and (x, y) not in ocupadas]
	rnd.shuffle(celdas)
	n_ant = {"pared": 0, "pie": 0}
	for pasada in ("pared", "pie"):
		for (x, y) in celdas:
			if any((x - a) ** 2 + (y - b) ** 2 < SEP_ANTORCHA ** 2 for a, b in fuegos):
				continue
			if pasada == "pared":
				buenas = [(dx, dy, g) for (dx, dy, g) in DIRS if dy != 1 and rejilla[y + dy][x + dx] == "#" and not tabique(x + dx, y + dy)]
				if not buenas:
					continue
				dx, dy, g = buenas[0]
				lineas.append("; antorcha pared %d %d giro=%.0f dx=%.2f dz=%.2f" % (x, y, g, dx * ANTORCHA_PARED_DESP * S_U, dy * ANTORCHA_PARED_DESP * S_U))
			else:
				if sum(1 for j in range(-1, 2) for i in range(-1, 2) if suelo(x + i, y + j)) < 9:
					continue
				lineas.append("; antorcha pie %d %d giro=%.0f" % (x, y, rnd.uniform(0, 360)))
			fuegos.append((x, y))
			n_ant[pasada] += 1
			for i in (-1, 0, 1):
				for j in (-1, 0, 1):
					ocupadas.add((x + i, y + j))
	print("antorchas:", n_ant)

	lineas.append("; -- relleno por reglas (grupos de plantas, borde, centro, suelo) --")
	for y in range(alto):
		for x in range(ancho):
			if not libre(x, y) or (x, y) in ocupadas:
				continue
			pal = PALETAS[sala_de(x, y)]
			paredes = [(dx, dy, g) for (dx, dy, g) in DIRS if not suelo(x + dx, y + dy) and rejilla[y + dy][x + dx] == "#"]
			anchura = sum(1 for j in range(-2, 3) for i in range(-2, 3) if suelo(x + i, y + j))
			# Grupo de plantas de una misma familia, pegado a la pared: 3-6 piezas repartidas por la casilla y las vecinas de suelo.
			if paredes and pal.get("grupos") and rnd.random() < pal.get("p_grupo", 0.0):
				fam = GRUPOS[rnd.choice(pal["grupos"])]
				dx, dy, g = paredes[0]
				for _k in range(rnd.randint(3, 6)):
					ox, oz = rnd.uniform(-1.3, 1.3), rnd.uniform(-1.3, 1.3)
					ox += dx * BORDE_ARRIMO * S_U
					oz += dy * BORDE_ARRIMO * S_U
					cx, cy = x + int(round(ox / S_U)), y + int(round(oz / S_U))
					if not suelo(cx, cy) and not (cx, cy) == (x + dx, y + dy):
						continue
					poner(rnd.choice(fam), x, y, giro=rnd.uniform(0, 360), dx=ox, dz=oz)
				ocupadas.add((x, y))
				continue
			if paredes and rnd.random() < pal["p_borde"]:
				dx, dy, g = paredes[0]
				lista = pal["borde_bajo"] if dy == 1 else pal["borde"]     # contra la pared sur, solo cosas bajas (no tapan a la jugadora)
				hondo = BORDE_ARRIMO + (0.35 if tabique(x + dx, y + dy) else 0.0)     # junto a un tabique fino (laja en el centro de su casilla), se arrima más
				poner(elegir(lista), x, y, giro=g + rnd.uniform(-25, 25), dx=dx * hondo * S_U + rnd.uniform(-0.3, 0.3), dz=dy * hondo * S_U + rnd.uniform(-0.3, 0.3))
				continue
			# Grupo de plantas en suelo abierto (más densidad sin tapar el paso: son plantas bajas, sin cuerpo).
			if not paredes and anchura >= 18 and pal.get("grupos") and rnd.random() < pal.get("p_grupo", 0.0) * GRUPO_ABIERTO:
				fam = GRUPOS[rnd.choice(pal["grupos"])]
				for _k in range(rnd.randint(3, 5)):
					poner(rnd.choice(fam), x, y, giro=rnd.uniform(0, 360), dx=rnd.uniform(-1.0, 1.0), dz=rnd.uniform(-1.0, 1.0))
				ocupadas.add((x, y))
				continue
			if not paredes and anchura >= 23 and rnd.random() < pal["p_centro"]:
				poner(elegir(pal["centro"]), x, y, giro=rnd.uniform(0, 360))
				for i in (-1, 0, 1):
					for j in (-1, 0, 1):
						ocupadas.add((x + i, y + j))
				continue
			if rnd.random() < pal["p_suelo"]:
				poner(elegir(pal["suelo"]), x, y, giro=rnd.uniform(0, 360), dx=rnd.uniform(-0.7, 0.7), dz=rnd.uniform(-0.7, 0.7))
	lineas.append("; -- recuento: %s" % ", ".join("%s %d" % (k, v) for k, v in sorted(cuenta.items())))
	print("atrezo:", sum(cuenta.values()), "piezas,", len(cuenta), "distintas")
	return lineas


if __name__ == "__main__":
	main()
