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
		"borde": L("lost_smallroot_a", "lost_smallroot_b", "lost_smallroot_c", "lost_smallroot_e", "lost_root_c", "raices_musgo", "musgo_colgante", p=2)
			+ L("lost_wallgrassclump_a", "lost_wallgrassclump_b", "roca_musgosa", "pn_fantasyforest_mossyrock_1", "pn_fantasyforest_mossyrock_2",
				"pn_fantasyforest_mossyrock_3", "lost_stonearray_c", "estalagmitas_a", "estalagmitas_b", "shd_forestrock_01", "shd_forestrock_03",
				"pn_fantasyforest_tinderfungus_1", "roca_est_1"),
		"borde_bajo": L("piedras", "pn_mountains_pebble1", "lost_groundcover_a", "piedra_est_0", "shd_forestrock_scatter_01", "pn_fantasyforest_smallroot1"),
		"centro": L("lost_stonecolumn_a", "lost_stalagmite_a", "lost_stalagmite_b", "estalagmitas_b", "lost_totemrock_a", "pn_fantasyforest_mossyrock_4", "shd_rock_04"),
		"suelo": L("piedra_est_0", "piedra_est_1", "pn_fantasyforest_grassmoss", "lost_groundcover_a", "lost_groundcover_b", "pn_fantasyforest_smallroot1",
			"lost_smallgroundcover", "shd_forestrock_scatter_01", "pn_savanna_rubblesparse_1"),
		"luz": L("fe_bigtorch_01b", "lost_crystal_blue_c", "lost_glowingplant_a"), "sep_luz": 6,
		"p_borde": 0.45, "p_centro": 0.10, "p_suelo": 0.16,
	},
	"mina": {      # campamento de mina de los goblins
		"borde": L("lost_barrel_a", "lost_barrel_c", "lost_barrel_e", "lost_box_a", "lost_box_c", "lost_box_e", "lost_brokenbox_a", "lost_bag_a", "lost_bag_c",
			"lost_woodsupport", "lost_sidesupport_a", "lost_toolbox", "lost_toolshelf", "lost_pickaxe", "lost_shovel", "lost_dynamite_b", "lost_barrier",
			"lost_ledder", "fe_woodenplanks01", "fe_barrel01"),
		"borde_bajo": L("lost_woodenplank", "lost_rope_a", "lost_brokenparts", "lost_pickaxe", "piedras", "lost_dynamite_a"),
		"centro": L("lost_trolley_c", "lost_brokenrail_a", "lost_brokenrail_b"),
		"suelo": L("lost_brokenparts", "piedra_est_0", "lost_dynamite_a", "pn_mountains_pebble1", "lost_rope_b"),
		"luz": L("lost_standinglantern", p=2) + L("lost_lantern"), "sep_luz": 5,
		"p_borde": 0.55, "p_centro": 0.15, "p_suelo": 0.12,
	},
	"charca": {    # agua y cristales azules
		"borde": L("lost_crystal_blue_b", "lost_crystal_blue_c", "lost_singlecrystal_blue_a", "lost_singlecrystal_blue_b", "rocas_salpicadura", "alga_cueva",
			"lost_glowingplant_a", "lost_glowingplant_b", "lost_glowingplant_c", "lost_wallgrassclump_c", "lost_hex_f", "roca_cristal", "pn_islands_boulder_8"),
		"borde_bajo": L("lost_smallcrystals", "lost_singlecrystal_blue_d", "lost_hex_f", "rocas_pequenas"),
		"centro": L("lost_hex_e", "lost_hex_c", "roca_cristal"),
		"suelo": L("lost_smallcrystals", "esquirla_cristal", "lost_singlecrystal_blue_c", "piedra_est_1"),
		"luz": L("lost_crystal_blue_a", "lost_singlecrystal_blue_b"), "sep_luz": 5,
		"p_borde": 0.45, "p_centro": 0.12, "p_suelo": 0.14,
	},
	"setas": {     # setas gigantes y bioluminiscencia
		"borde": L("setas_azules", "setas_rojas", "setas_marrones", "lost_largemushrooms_a", "lost_largemushrooms_c", "lost_middlemushrooms_a",
			"lost_middlemushrooms_b", "pn_fantasyforest_tinderfungus_1", "pn_fantasyforest_tinderfungus_2", "pn_fantasyforest_mushroomsstack_1",
			"pn_fantasyforest_mushroomsstack_3", "lost_smallmushrooms_a", "pn_fantasyforest_ivyheart01", "pn_fantasyforest_ivyheart05", "musgo_colgante",
			"lost_glowingplant_b"),
		"borde_bajo": L("lost_groundmushrooms_a", "lost_groundmushrooms_b", "lost_smallmushrooms_a", "lost_smallmushrooms_c", "pn_fantasyforest_smallmushroom_1",
			"lost_spiral_plant"),
		"centro": L("pn_fantasyforest_bigmushroom_2_1", "pn_fantasyforest_bigmushroom_2_3", "lost_largemushrooms_b", "pn_fantasyforest_mossyrock_3"),
		"suelo": L("lost_groundmushrooms_b", "lost_smallmushrooms_c", "pn_fantasyforest_grassmoss", "lost_violetflowercluster", "lost_smallmushrooms_b"),
		"luz": L("lost_glowingplant_a", "lost_glowingplant_b", "lost_glowingplant_c"), "sep_luz": 4,
		"p_borde": 0.55, "p_centro": 0.15, "p_suelo": 0.22,
	},
	"santuario": { # tótems, velas y símbolos
		"borde": L("lost_totemrock_a", "lost_totemrock_b", "lost_totemrock_c", "lost_stonearray_c", "lost_totemstone_b", "shd_animalskull_02",
			"lost_wallgrassclump_b", "pn_fantasyforest_ivyheart01", "lost_candle_a", "lost_candle_e")
			+ L("lost_calca_symbol_a", "lost_calca_symbol_b", "lost_calca_symbol_c", "lost_calca_symbol_d", p=2),
		"borde_bajo": L("lost_candle_b", "shd_animalskull_01", "piedras", "lost_groundcover_b"),
		"centro": L("lost_totemrock_b", "lost_stonecolumn_a"),
		"suelo": L("piedra_est_0", "shd_forestrock_scatter_01", "lost_groundcover_b"),
		"luz": L("lost_candle_c", "lost_candle_d", "lost_calca_glowingdots"), "sep_luz": 4,
		"p_borde": 0.5, "p_centro": 0.10, "p_suelo": 0.10,
	},
	"este": {      # río del este: raíces y cristales rojos (fuego)
		"borde": L("lost_root_c", "lost_root_d", "lost_smallroot_a", "lost_smallroot_d", "raices_musgo", "roca_musgosa", "pn_fantasyforest_mossyrock_2",
			"lost_stonearray_c", "lost_crystal_red_a", "lost_crystal_red_c", "lost_singlecrystal_red_a", "shd_forestrock_03", "estalagmitas_a"),
		"borde_bajo": L("piedras", "lost_singlecrystal_red_b", "pn_fantasyforest_smallroot1", "shd_forestrock_scatter_01"),
		"centro": L("lost_stalagmite_b", "lost_stonearray_b", "pn_fantasyforest_mossyrock_4", "roca_est_0"),
		"suelo": L("piedra_est_1", "pn_savanna_rubblesparse_2", "lost_groundcover_a", "lost_singlecrystal_red_b"),
		"luz": L("lost_crystal_red_b", "fe_bigtorch_01b"), "sep_luz": 6,
		"p_borde": 0.45, "p_centro": 0.10, "p_suelo": 0.14,
	},
	"cristales": { # geodas y hexágonos
		"borde": L("lost_hex_c", "lost_hex_d", "lost_crystal_blue_b", "lost_crystal_red_a", "lost_singlecrystal_blue_a", "lost_singlecrystal_red_a", "lost_hex_b"),
		"borde_bajo": L("lost_hex_f", "lost_smallcrystals"),
		"centro": L("lost_hex_e", "lost_hex_a"),
		"suelo": L("lost_smallcrystals", "esquirla_cristal", "lost_singlecrystal_blue_d"),
		"luz": L("lost_crystal_blue_a", "lost_crystal_red_b"), "sep_luz": 4,
		"p_borde": 0.5, "p_centro": 0.12, "p_suelo": 0.15,
	},
	"boca": {      # el exterior se mete dentro
		"borde": L("lost_fern_a", "shd_fern_01", "pn_fantasyforest_largefern1", "pn_fantasyforest_largefern3", "helechos_cueva", "lost_wallgrassclump_a",
			"lost_bush", "shd_stump_old_02", "lost_smallroot_b", "pn_fantasyforest_ivyheart05", "tronco_musgoso", "roca_musgosa"),
		"borde_bajo": L("shd_mossy_grass_01", "lost_clover_cluster", "pn_fantasyforest_deadleaves1", "lost_roundleaf_cluster", "shd_branches_01"),
		"centro": L("pn_fantasyforest_mossyrock_2"),
		"suelo": L("shd_mossy_grass_01", "pn_fantasyforest_deadleaves1", "lost_clover_cluster", "pn_fantasyforest_grassmoss", "lost_flowers_a"),
		"luz": L("lost_standinglantern"), "sep_luz": 5,
		"p_borde": 0.6, "p_centro": 0.1, "p_suelo": 0.3,
	},
}

# Piezas protagonistas (a mano): (id, x, y, {giro, dx, dz}). Casillas comprobadas sobre la rejilla de Cueva_Terrafina.
HEROES = [
	# boca
	("lost_arch", 25, 32, {}), ("shd_fallenlog_01", 23, 34, {"giro": 20}), ("shd_stump_old_02", 27, 35, {}),
	# galería de tierra
	("lost_stalagmite_a", 16, 14, {}), ("lost_stonecolumn_b", 30, 13, {}), ("lost_root_b", 26, 12, {}), ("lost_stonearray_c", 34, 16, {"giro": 30}),
	("lost_root_a", 21, 10, {}), ("pn_fantasyforest_mossyrock_5", 19, 18, {}),
	# charca
	("lost_crystal_blue_a", 29, 20, {}), ("lost_crystal_blue_b", 29, 22, {"giro": 40}), ("lost_hex_c", 28, 18, {}), ("lost_glowingplant_a", 27, 23, {}),
	("lost_glowingplant_c", 28, 24, {}),
	# mina
	("lost_straightrail_b", 38, 28, {"giro": 90}), ("lost_straightrail_b", 38, 30, {"giro": 90}), ("lost_straightrail_b", 38, 32, {"giro": 90}),
	("lost_trolley_a", 38, 30, {"giro": 90}), ("lost_beamsupport_a", 31, 27, {}), ("lost_supportbeam", 33, 30, {}), ("lost_cart", 36, 30, {"giro": 200}),
	("lost_toolshelf", 39, 29, {"giro": 270}),
	# santuario
	("lost_shrinearch", 34, 5, {}), ("lost_totem_a", 36, 7, {}), ("lost_totemstone_b", 32, 6, {"giro": 70}), ("lost_calca_symbol_a", 32, 4, {}),
	("lost_calca_symbol_c", 47, 3, {}), ("lost_candle_a", 37, 6, {}), ("lost_totemrock_c", 48, 4, {}), ("lost_totemrock_b", 49, 6, {}),
	# setas oeste
	("pn_fantasyforest_bigmushroom_2_2", 8, 13, {}), ("lost_largemushrooms_b", 10, 18, {}), ("pn_fantasyforest_bigmushroom_2_1", 6, 26, {}),
	# este
	("lost_root_a", 51, 17, {}), ("lost_crystal_red_b", 49, 27, {}), ("lost_stalagmite_b", 58, 19, {}), ("lost_stonecolumn_a", 53, 20, {}),
	# cristales
	("lost_hex_a", 64, 8, {}), ("lost_crystal_blue_a", 67, 11, {}), ("lost_hex_d", 61, 27, {}), ("lost_crystal_red_c", 63, 26, {}),
]

# Boquetes del techo de sombra (luces «tragaluces»): (cx, cy, radio) en casillas, uno o dos por sala.
BOQUETES = [(24.5, 33.0, 1.6), (17.0, 13.5, 1.4), (30.0, 15.0, 1.2), (26.5, 21.0, 1.5), (34.0, 28.5, 1.4), (34.5, 5.5, 1.3), (8.0, 13.0, 1.1),
	(8.0, 26.5, 1.1), (54.0, 18.0, 1.6), (49.0, 27.0, 1.2), (65.5, 9.0, 1.2), (62.0, 27.5, 1.2)]

OCUPADAS_ORIGINAL = set()   # casillas de las piezas del nivel original (se rellena en main)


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
	# Piezas del original que se quedan (puzles, braseros, jarrones, cofres, puente).
	quitar = ("salida", "gatopedro", "vigia")
	piezas = []
	for n in notas:
		t = n.lstrip(";").split()
		if len(t) >= 3 and t[0] == "pieza" and not any(q in t[2] for q in quitar) and not t[1].startswith("llegada_"):
			piezas.append(n)
			if len(t) >= 5 and t[3].isdigit() and t[4].isdigit():
				OCUPADAS_ORIGINAL.add((int(t[3]), int(t[4])))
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
	lineas.append("; -- relleno por reglas (borde, suelo, centro, luces) --")
	luces = []
	for y in range(alto):
		for x in range(ancho):
			if not libre(x, y) or (x, y) in ocupadas:
				continue
			pal = PALETAS[sala_de(x, y)]
			paredes = [(dx, dy, g) for (dx, dy, g) in DIRS if not suelo(x + dx, y + dy) and rejilla[y + dy][x + dx] == "#"]
			anchura = sum(1 for j in range(-2, 3) for i in range(-2, 3) if suelo(x + i, y + j))
			# Luces: pegadas a una pared que no sea la sur (la de delante de la cámara), separadas.
			pared_buena = [p for p in paredes if p[1] != 1]
			if pared_buena and pal.get("luz") and all((x - a) ** 2 + (y - b) ** 2 >= pal["sep_luz"] ** 2 for a, b in luces) and rnd.random() < 0.5:
				dx, dy, g = pared_buena[0]
				poner(elegir(pal["luz"]), x, y, giro=g + rnd.uniform(-15, 15), dx=dx * 0.55 * S_U, dz=dy * 0.55 * S_U)
				luces.append((x, y))
				continue
			if paredes and rnd.random() < pal["p_borde"]:
				dx, dy, g = paredes[0]
				lista = pal["borde_bajo"] if dy == 1 else pal["borde"]     # contra la pared sur, solo cosas bajas (no tapan a la jugadora)
				poner(elegir(lista), x, y, giro=g + rnd.uniform(-25, 25), dx=dx * 0.5 * S_U + rnd.uniform(-0.3, 0.3), dz=dy * 0.5 * S_U + rnd.uniform(-0.3, 0.3))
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
