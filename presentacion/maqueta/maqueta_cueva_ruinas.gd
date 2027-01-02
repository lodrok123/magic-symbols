@abstract
# Maqueta (prueba_test2), capa 7 de 12: estilo cueva, pack Lost Cave, estilo ruinas (muros finos, techos, atrezo, interior, exterior).
extends "res://presentacion/maqueta/maqueta_decorado_reactivos.gd"

## --- Estilo «cueva» (23/10, docs/PLAN_BOSQUE_EOW.md §6) ---
## Cada casilla `#` mira cuáles de sus cuatro vecinas son suelo y elige pieza y giro (el frente del modelo, +Z local, hacia el suelo):
##   una vecina                → pared de frente a ella
##   dos vecinas en ángulo     → esquina EXTERIOR (la roca que asoma)
##   dos vecinas opuestas      → pared (un tabique entre dos salas), de frente a una de ellas
##   tres o cuatro             → esquina exterior (un pilar)
##   ninguna, pero sí en diagonal → esquina INTERIOR, hacia esa diagonal
##   ninguna                   → roca maciza: una pared con giro al azar, para que no quede un hueco que parezca paso
## `GIRO_CUEVA` corrige hacia dónde mira cada modelo de Tripo (medido en las capturas de herramientas/captura_cueva.gd).
const GIRO_CUEVA: Dictionary = {"cueva_pared": 0.0, "cueva_esquina_ext": 0.0, "cueva_esquina_int": 0.0}

## Las piezas que `_pared_cueva` pone en una casilla `#`. En un nivel horneado bloquean su casilla entera (ver `_instanciar_nivel`).
const PAREDES_CUEVA: Array = ["cueva_pared", "cueva_esquina_ext", "cueva_esquina_int"]

## 28/11: cuánto de hondo (fondo, perpendicular a la cara que da al suelo) es ahora la pared de cueva respecto al modelo original: 1.0 = como era, 0.5 = la mitad
## (Pablo pidió «muros más estrechos» / mitad de masa visual). Solo el kit de cueva (`paredes: kit`). Con `ESTRECHAR_MUROS_GRUESOS = false` solo afecta a los tabiques (que quedan
## centrados en su casilla: su cara se retira ~0,5 u del borde, la colisión sigue en el borde); con true también a las caras de los muros gruesos (la cara se queda donde estaba).
const FONDO_PARED_CUEVA: float = 0.5

## 28/11: cuánto se alarga la pared a lo largo de su cara para solaparse con la contigua (1.0 = sin solape; con 1,08 no mejoraba nada: las rendijas de la silueta de las rocas son mayores). Medido: 1,0 → 261 juntas con hueco en la cara, 1,2 → 101. Solo las rectas.
const SOLAPE_PARED_CUEVA: float = 1.2

## 28/11: false = el estrechamiento solo vale para los TABIQUES (muro de 1 casilla entre dos suelos). En muros de 2+ casillas estrechar la cara deja un hueco con el suelo
## a la vista entre ella y la roca de detrás (fotos en docs/capturas/muros_cueva_2026-11-28/*opcion_todo_estrecho*). Ponerlo a true para ver ese resultado.
## Pablo (28/11, vistas las fotos con relleno): se queda en false, «tabiques finos». El objetivo es que la masa visual de los muros no sea elevada (es terreno no útil salvo para esconder
## tesoros): eso se consigue en el MAPA (menos casillas de muro macizo, más tabiques), no vaciando las piezas.
const ESTRECHAR_MUROS_GRUESOS: bool = false

const DECOR_CUEVA: Array =["estalagmitas_a", "estalagmitas_b", "rocas_pequenas", "estalagmitas_a", "piedras"]

func _pared_cueva(c: Vector2i) -> void:
	var dirs: Array = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]     # sur (+Z), este (+X), norte, oeste
	var giros: Array = [0.0, 90.0, 180.0, 270.0]                                              # el giro sobre Y que lleva +Z local a cada una
	var libres: Array = []
	for i in range(4):
		if _suelo_de_cueva(c + (dirs[i] as Vector2i)):
			libres.append(i)
	var h: int = _hash(c.x, c.y, 41)
	var id: String = "cueva_pared"
	var giro: float = float(h % 4) * 90.0
	match libres.size():
		1:
			giro = giros[libres[0]]
		2:
			var a: int = libres[0]
			var b: int = libres[1]
			if (a + 2) % 4 == b:
				giro = giros[a if h % 2 == 0 else b]           # tabique: de frente a una de las dos salas
			else:
				id = "cueva_esquina_ext"
				# Entre las dos vecinas: con (0, 1) = sur y este, la esquina mira a 45°; (3, 0) = oeste y sur da 315°.
				giro = 45.0 + 90.0 * float(a if (a + 1) % 4 == b else b)
		3, 4:
			id = "cueva_esquina_ext"
		0:
			var diag: Array = [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(-1, 1)]
			for i in range(4):
				if _suelo_de_cueva(c + (diag[i] as Vector2i)):
					id = "cueva_esquina_int"
					giro = 45.0 + 90.0 * float(i)
					break
	# 28/11 (Pablo: «ocupen la mitad de masa visual», «muros más estrechos» y «que enganchen unos con otros»): la pieza se estrecha en FONDO (z local, el eje
	# perpendicular a la cara que mira al suelo) y se ensancha un poco a lo LARGO (x local) para que las contiguas se solapen. El alto no se toca.
	# La cara que da al suelo se queda donde estaba (se escala alrededor del frente de la pieza y se compensa con `desp`): lo que se recorta es la parte de atrás.
	# Las casillas sin cara al suelo (roca maciza, pilares de 3-4 vecinas) se quedan como siempre: son las que tapan el vacío detrás de los muros estrechos.
	var f: float = FONDO_PARED_CUEVA
	var largo: float = SOLAPE_PARED_CUEVA if id == "cueva_pared" else 1.0          # las esquinas no se alargan: asoman en diagonal e invadirían el suelo
	var forma := Vector3(largo, 1.0, f)
	var desp: float = _frente_pared_cueva(id) * (1.0 - f)
	var tabique: bool = libres.size() == 2 and (int(libres[0]) + 2) % 4 == int(libres[1])
	if tabique:
		desp = 0.0          # tabique entre dos salas: queda centrado en la casilla (un trozo de roca de cada lado, no pegado a una de las dos caras)
	elif libres.size() >= 3 or (libres.size() == 0 and id == "cueva_pared"):
		forma = Vector3.ONE
		desp = 0.0
	elif not ESTRECHAR_MUROS_GRUESOS:
		# Probado el 28/11: en un muro de 2 o más casillas, estrechar solo la cara deja entre ella y la roca maciza de detrás (o entre las dos caras de un muro de 2) un
		# hueco por el que se ve el suelo; y las esquinas estrechadas abren más rendijas con sus vecinas. Solo se estrechan los
		# tabiques; aquí queda el solape a lo largo y el fondo de siempre.
		forma = Vector3(largo, 1.0, 1.0)
		desp = 0.0
	_poner(id, c, ALTO, true, false, fposmod(giro + float(GIRO_CUEVA.get(id, 0.0)), 360.0), forma, desp)

## 28/11: cuánto avanza hacia el suelo el frente de la pieza `id` desde su centro (z máxima de su caja, en u, a escala 1). Con eso se estrecha la pared sin mover su cara.
var _frente_cueva: Dictionary = {}

func _frente_pared_cueva(id: String) -> float:
	if _frente_cueva.has(id):
		return float(_frente_cueva[id])
	var zmax: float = -1e9
	for parte in _plantilla(id):
		var m: Mesh = (parte as Array)[0] as Mesh
		if m == null:
			continue
		zmax = maxf(zmax, (((parte as Array)[1] as Transform3D) * m.get_aabb()).end.z)
	if zmax < -1e8:
		zmax = 0.0
	_frente_cueva[id] = zmax
	return zmax

## Adornos junto a la pared (los mismos huecos que DECOR_CUEVA): piezas del pack bajas, que no cierran la casilla.
const DECOR_LC: Array = ["lost_smallmushrooms_a", "lost_smallmushrooms_b", "lost_groundmushrooms_b", "lost_smallcrystals", "lost_smallmushrooms_c",
	"lost_clover_cluster", "lost_groundmushrooms_a"]

func _paredes_lostcave(c: Vector2i) -> void:
	for r in PAREDES_LC.rocas(c, Callable(self, "_suelo_de_cueva"), ALTO):
		_poner_escena(String(r[0]), c, r[1], true)

func _decor_lostcave(c: Vector2i) -> void:
	var h: int = _hash(c.x, c.y, 5)
	var id: String = String(DECOR_LC[h % DECOR_LC.size()])
	var p: Vector3 = _centro_celda(c, ALTO) + Vector3(float(h % 61 - 30) / 100.0, 0.0, float((h >> 6) % 61 - 30) / 100.0) * S * 0.5
	_poner_escena(id, c, Transform3D(Basis(Vector3.UP, deg_to_rad(float(h % 360))), p), false)

## Musgo de ruina (el `musgo_ruina` del shader común, el mismo verde que el arco en ruinas del Bosque) en los muros del pack. El arco usa 0,92;
## en estos muros cubría casi todo y se perdía el beige: 0,5.
const MUSGO_SS: float = 0.15      ## 25/11 (Pablo: «los colores no casan» con el suelo): de 0,5 a 0,15; el verde del musgo era lo que más separaba el muro del suelo

## 2/12: el suelo OSCURO bajo la masa de muro de las ruinas de interior. Un único mallado de cuadrantes (media casilla) a ras de suelo, sin luz:
## tapa cada cuarto de casilla `#` que no da a suelo (ni de lado ni en diagonal). Los cuartos que dan a suelo quedan con la losa: el muro fino va
## por el eje de la casilla y la losa llega hasta él.
func _suelo_oscuro_interior() -> void:
	if not _interior():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 0
	# 7/12 (tarjeta «huecos verdes con plantas entre salas»): los huecos CERRADOS entre salas, en tierra oscura (ExteriorRuinas.material_hueco), no en hierba
	var huecos: Dictionary = ExteriorRuinas.huecos_cerrados(self) if _exterior_ruinas_activo() else {}
	var st_h := SurfaceTool.new()
	st_h.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_h: int = 0
	var es_suelo := func(q: Vector2i) -> bool: return _en_mapa(q) and _letra(q) != "#" and _letra(q) != " "
	for y in range(_lado):
		for x in range(_mapa[y].length()):
			var c := Vector2i(x, y)
			if _letra(c) != "#":
				continue
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					if es_suelo.call(c + Vector2i(sx, 0)) or es_suelo.call(c + Vector2i(0, sz)) or es_suelo.call(c + Vector2i(sx, sz)):
						continue
					var x0: float = (float(x) + (0.0 if sx < 0 else 0.5)) * S
					var z0: float = (float(y) + (0.0 if sz < 0 else 0.5)) * S
					var y0: float = ALTO + 0.02
					var a := Vector3(x0, y0, z0)
					var b := Vector3(x0 + S * 0.5, y0, z0)
					var d := Vector3(x0, y0, z0 + S * 0.5)
					var e := Vector3(x0 + S * 0.5, y0, z0 + S * 0.5)
					var en_h: bool = ExteriorRuinas.en_hueco(huecos, c)
					var sti: SurfaceTool = st_h if en_h else st
					for v in [a, b, e, a, e, d]:
						sti.set_normal(Vector3.UP)
						sti.set_uv(Vector2(v.x, v.z) / (S * ExteriorRuinas.CASILLAS_POR_REPETICION))
						sti.add_vertex(v)
					if en_h:
						n_h += 1
					else:
						n += 1
	if n_h > 0:
		var mi_h := MeshInstance3D.new()
		mi_h.name = "SueloHuecosInterior"
		mi_h.mesh = st_h.commit()
		mi_h.material_override = ExteriorRuinas.material_hueco()
		mi_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi_h)
		print("Ruinas de interior: ", n_h, " cuartos de casilla de huecos cerrados (tierra oscura)")
	if n == 0:
		return
	var mat: StandardMaterial3D = ExteriorRuinas.material_suelo() if _exterior_ruinas_activo() else null      # 3/12: la hierba del terreno, oscurecida y con luz
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = OSCURO_INTERIOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "SueloOscuroInterior"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	print("Ruinas de interior: ", n, " cuartos de casilla oscuros")

const ExteriorRuinas = preload("res://presentacion/exterior_ruinas_3d.gd")

var exterior_cuentas: Dictionary = {}

func _exterior_ruinas_activo() -> bool:
	return _interior() and ruinas_exterior_vegetal and decorado_por_lotes

func _sembrar_exterior_ruinas() -> void:
	exterior_cuentas = {}
	if not _exterior_ruinas_activo():
		return
	var t0: int = Time.get_ticks_msec()
	exterior_cuentas = ExteriorRuinas.new().sembrar(self, S, ALTO, semilla_decorado)
	print("Exterior de las ruinas: ", exterior_cuentas, " en ", Time.get_ticks_msec() - t0, " ms")

func _enlosada(q: Vector2i) -> bool:
	return _en_mapa(q) and _letra(q) == "R"

func _muro_de_ruina(q: Vector2i) -> bool:
	if _en_muros_ruina(q) and _muretes_ruina.has(q):
		return true          # 19/12: un murete (`decorado … bajo=si`) dentro de `; muros_ruina` cuenta como muro para sus VECINAS: el muro llega hasta él sin media casilla de hueco (él no se viste: no es `#`)
	if _pasos_ruina.has(q) and _en_paso_cerrado(q):
		return true          # 22/12: lo mismo con un muro agrietado o una puerta, si el rectángulo lleva `cierra`
	return _en_mapa(q) and _letra(q) == "#" and (estilo == "ruinas" or _en_muros_ruina(q))

## 12/12/2026 (Pablo, la laxe del laberinto: «para los muros usa muros rectos de ruinas, que se siente más lógico si rebotan»): `; muros_ruina x0 y0 x1 y1` en el mapa.
## Los `#` de ese rectángulo de casillas se visten con los muros del pack de ruinas (los mismos del estilo «ruinas») aunque el mapa sea un bosque: el árbol no dice «aquí rebota», el muro sí.
## Solo cambia lo que se ve: la casilla sigue siendo pared entera. Sin el pack generado, se quedan como árboles.
var _rect_muros_ruina: Array = []

var _muretes_ruina: Dictionary = {}       ## 19/12: casillas de los `decorado … bajo=si` (ventanas, muretes) del mapa

var _muros_ruina_leidos: bool = false

## 22/12/2026 (puzles de física del Bosque 02): `; muros_ruina x0 y0 x1 y1 cierra`. El muro va por el centro de su casilla y dejaba media casilla de hueco a cada lado
## del muro agrietado o de la reja que cierra el recinto: parecía que se podía pasar. Con `cierra`, las piezas `muro` y `puerta` de dentro cuentan como muro para sus vecinas.
var _rect_ruina_cierra: Array = []

var _pasos_ruina: Dictionary = {}

func _en_paso_cerrado(q: Vector2i) -> bool:
	for r in _rect_ruina_cierra:
		if (r as Rect2i).has_point(q):
			return true
	return false

func _en_muros_ruina(q: Vector2i) -> bool:
	if not _muros_ruina_leidos:
		_muros_ruina_leidos = true
		var ruta: String = HorneadorNivel.ruta_mapa(nivel)
		if ruta != "" and FileAccess.file_exists(ruta):
			for linea in FileAccess.get_file_as_string(ruta).split("\n"):
				var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
				if t.size() >= 5 and t[0] == "muros_ruina":
					var a := Vector2i(mini(int(t[1]), int(t[3])), mini(int(t[2]), int(t[4])))
					var b := Vector2i(maxi(int(t[1]), int(t[3])), maxi(int(t[2]), int(t[4])))
					_rect_muros_ruina.append(Rect2i(a, b - a + Vector2i.ONE))
					if t.has("cierra"):
						_rect_ruina_cierra.append(Rect2i(a, b - a + Vector2i.ONE))
				elif t.size() >= 5 and t[0] == "pieza" and (t[2] == "muro" or t[2] == "puerta"):
					_pasos_ruina[Vector2i(int(t[3]), int(t[4]))] = true
				elif t.size() >= 5 and t[0] == "pieza" and t[2] == "decorado" and t.has("bajo=si"):
					_muretes_ruina[Vector2i(int(t[3]), int(t[4]))] = true
	for r in _rect_muros_ruina:
		if (r as Rect2i).has_point(q):
			return true
	return false

## 25/11: adornos del pack en una casilla de suelo de las ruinas: escombros, piedras y cajas junto a los muros (no en las que tienen una pieza del mapa).
func _adornos_ss(c: Vector2i, l: String) -> void:
	_contrafuerte_ss(Vector2i(-1, -1))          # lee las piezas del mapa una vez
	if _celdas_pieza_ss.has(c):
		if l == "R" and not ruinas_completas:      # (con `ruinas_completas`, el enlosado de la sala del tesoro es el del suelo, pintado, y no una losa lisa por casilla)
			var lp: Array = PAREDES_SS.losa_de(c, ALTO)
			_poner_escena(String(lp[0]), c, lp[1], false)      # bajo una pieza del mapa, solo la losa
		return
	var en: bool = _en_marcador
	_en_marcador = false
	for p in PAREDES_SS.adornos_suelo(c, l, Callable(self, "_muro_de_ruina"), ALTO):
		if ruinas_completas and String(p[0]).begins_with("ss_floor_4x4_topface"):
			continue          # 27/11: la losa lisa de la sala enlosada: ahora va pintada en el suelo (ver `ruinas_completas`)
		_poner_escena(String(p[0]), c, p[1], false)
	_en_marcador = en

## 25/11: casillas `#` con una trampa de pared (`; pieza <id> trampa_flechas|trampa_dragon x y mira=…`, sin `exenta=si`) -> hacia dónde mira.
## Se lee del mapa del nivel una vez; ahí la maqueta pone un CONTRAFUERTE del pack para que la trampa no flote delante del muro fino.
var _trampas_pared_ss: Dictionary = {}

## 22/12/2026 (Pablo, el lagar: una mancha de tierra en mitad del enlosado que «sobra»): `; suelo_entero` en el mapa = no falta ninguna losa (`RuinasCompletas.planificar`).
var _suelo_entero: bool = false

## 22/12/2026 (Pablo, el lagar de Gondemunde: «no hay un bloqueo físico, el puzle es ignorable»): las piezas que CIERRAN un paso entre dos muros finos (una reja, un muro que se
## rompe, unas raíces). El muro fino de cada casilla vecina solo llega hasta su centro: quedaba media casilla al aire a cada lado de la reja y la jugadora cabía. Ahí va un medio
## tramo de muro del pack (`RuinasCompletas.remates_cierre`, lo que se ve) y sus círculos en `huellas_muros` (lo que choca): siempre las dos cosas, en los mismos sitios.
const CIERRAN_PASO_SS: PackedStringArray = ["puerta", "muro", "seto", "pared_hueca"]

var _cierres_ss: Dictionary = {}

var _celdas_pieza_ss: Dictionary = {}      ## casillas con una pieza del mapa (`; pieza … x y`): ahí no van adornos

var _trampas_pared_leidas: bool = false

## 3/12/2026 (Pablo: «hay colisiones fantasma porque estás colisionando por casilla, no por asset»): en las ruinas con el pack, la jugadora choca
## con el MURO QUE SE VE, no con la casilla `#` entera. El muro fino del pack va por el EJE de la casilla (`paredes_stylescape.gd`): su casilla
## lleva HUELLAS (Terreno3D.huellas, círculos en planta) en el centro y a lo largo de cada tramo hacia una vecina que también se viste, con la
## misma regla con la que se ponen los tramos. Así se llega hasta la cara del muro (la media casilla del lado del suelo). Solo la jugadora usa las
## huellas (Jugador3D._puede_estar): enemigos, hechizos y rutas siguen viendo la casilla entera. Sin huella (masa de muro, contrafuertes de las
## trampas de pared, casillas con pieza): la casilla entera, como antes. Lo llama Terreno3D.calcular_huellas (que antes las borra).
const HUELLA_PASO: float = 0.23          ## u entre círculos a lo largo de un tramo

var _huellas_atrezo: Dictionary = {}     ## 7/12: casilla `#` -> [Vector3(x, z, radio)] de las piezas `; atrezo … bloquea=si` puestas en su franja

## 20/12/2026 (Pablo: «todas las colisiones deben ser visibles, relativas al modelo»): las piezas `; atrezo … bloquea=si` en una casilla de SUELO bloqueaban la
## casilla entera (2,3 u) aunque fueran una mesa o un barril: no son lotes ni tienen `celda`, así que la fuente no encontraba su forma. [casilla, nodo].
var _atrezo_suelo: Array = []

func huellas_muros() -> int:
	# 20/12: cada atrezo sólido de suelo dice «esta casilla la bloqueo yo» (Terreno3D.bloquear_celda con su nodo): la jugadora choca con el casco de SU modelo;
	# hechizos, enemigos y rutas siguen viendo la casilla. Aquí y no al montarla: la fuente de solidez aún no existe cuando se lee el mapa.
	for e in _atrezo_suelo:
		if is_instance_valid(e[1]) and (e[1] as Node3D).is_inside_tree():
			Terreno3D.bloquear_celda(e[0] as Vector2i, e[1] as Node3D)
	# 20/12: los NPC quietos (el guardabosques `m`, la librera `M`…) bloqueaban su casilla ENTERA en los mapas de letras (BosqueCabana (12,33)). Ahora, como en
	# los horneados (`_poner_contorno`), solo el círculo de RADIO_CONTORNO_NPC en sus pies.
	for npc in _npcs_contorno:
		if is_instance_valid(npc):
			var pn: Vector3 = (npc as Node3D).global_position
			var cn: Vector2i = _celda_de(pn)
			if Terreno3D.bloqueada(cn) and _letra(cn) != "#":
				if not Terreno3D.huellas.has(cn):
					Terreno3D.huellas[cn] = []
				(Terreno3D.huellas[cn] as Array).append(Vector3(pn.x, pn.z, RADIO_CONTORNO_NPC))
	# 02/01/2027: los rodeos de las puertas (`; cierra_recintos si`). Aquí porque `calcular_huellas` acaba de vaciar las jambas.
	if cierre_recintos != null:
		cierre_recintos.poner(_mapa, Callable(self, "_en_muros_ruina"))
	if not _ruinas_ss():
		return 0
	_contrafuerte_ss(Vector2i(-1, -1))
	var r: float = PAREDES_SS.MEDIO_GRUESO * (2.0 if PAREDES_SS.gruesos else 1.0)
	var es_suelo := Callable(self, "_suelo_de_cueva")
	var es_muro := Callable(self, "_muro_de_ruina")
	var n: int = 0
	for y in range(_lado):
		for x in range(_mapa[y].length()):
			var c := Vector2i(x, y)
			if not PAREDES_SS.se_viste(c, es_suelo, es_muro) or _celdas_pieza_ss.has(c) or _contrafuerte_ss(c) != Vector2i.ZERO:
				continue
			var centro: Vector3 = _centro_celda(c, ALTO)
			var lista: Array = [Vector3(centro.x, centro.z, r)]
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not (PAREDES_SS.se_viste(c + d, es_suelo, es_muro) and PAREDES_SS._tramo_con_suelo(c, d, es_suelo)) and not RuinasCompletas.remata(self, c, d):
					continue
				var k: float = HUELLA_PASO
				while k <= S * 0.5 + 0.001:
					lista.append(Vector3(centro.x + float(d.x) * k, centro.z + float(d.y) * k, r))
					k += HUELLA_PASO
			lista.append_array(_huellas_atrezo.get(c, []) as Array)       # 7/12: las piezas de atrezo con `bloquea=si` en la franja de este muro
			if not Terreno3D.huellas.has(c):
				Terreno3D.huellas[c] = []
			(Terreno3D.huellas[c] as Array).append_array(lista)
			n += 1
	# 7/12 (Pablo, MS-174 A): las jambas del marco de cada puerta del pack se cierran al paso (solo la jugadora; ver RuinasCompletas.jambas_puerta).
	if _ruinas_completas_activas():
		for y in range(_lado):
			for x in range(_mapa[y].length()):
				var cp := Vector2i(x, y)
				var js: Array = RuinasCompletas.jambas_puerta(self, cp, S, r)
				if not js.is_empty():
					Terreno3D.jambas[cp] = js
	return n

func _contrafuerte_ss(c: Vector2i) -> Vector2i:
	if not _trampas_pared_leidas:
		_trampas_pared_leidas = true
		var ruta: String = HorneadorNivel.ruta_mapa(nivel)
		if ruta != "" and FileAccess.file_exists(ruta):
			for linea in FileAccess.get_file_as_string(ruta).split("\n"):
				var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
				if t.size() >= 1 and t[0] == "suelo_entero":
					_suelo_entero = true
				if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
					_celdas_pieza_ss[Vector2i(int(t[3]), int(t[4]))] = true
					if CIERRAN_PASO_SS.has(t[2]):
						_cierres_ss[Vector2i(int(t[3]), int(t[4]))] = true
					if t[2] == "muestrario":
						# 27/11: una sala muestrario de piezas (`; pieza … muestrario … celdas=x0,y0..x1,y1`): ni escombros ni piedras del decorado automático entre las piezas que se quieren revisar.
						for k in t:
							if k.begins_with("celdas="):
								var ab: PackedStringArray = k.substr(7).split("..")
								if ab.size() == 2:
									var a0: PackedStringArray = ab[0].split(",")
									var a1: PackedStringArray = ab[1].split(",")
									if a0.size() == 2 and a1.size() == 2:
										for yy in range(int(a0[1]), int(a1[1]) + 1):
											for xx in range(int(a0[0]), int(a1[0]) + 1):
												_celdas_pieza_ss[Vector2i(xx, yy)] = true
				if t.size() < 5 or t[0] != "pieza" or not t[2] in ["trampa_flechas", "trampa_dragon"] or linea.contains("exenta=si"):
					continue
				var mira: String = "s"
				for k in t:
					if k.begins_with("mira="):
						mira = k.substr(5)
				_trampas_pared_ss[Vector2i(int(t[3]), int(t[4]))] = TrampaPared3D.DIRS_CELDA.get(mira, Vector2i(0, 1))
	return _trampas_pared_ss.get(c, Vector2i.ZERO)

## 26/11 (Pablo: «pon en el nivel todos los assets nuevos para ver cómo casan»): líneas del mapa para el estilo «ruinas»:
##   ; ss <Malla> x y [giro=grados] [dx=u] [dz=u] [dy=u]   una pieza del pack (SM_…) en la casilla (x, y), desplazada (dx, dz) del centro y girada
##   ; muestrario_ss x0 y0 x1 y1                             todas las piezas del pack en filas dentro de ese rectángulo de casillas
## Son decorado: no bloquean (lo que bloquea es la letra de la casilla).
func _extras_ss() -> void:
	var ruta: String = HorneadorNivel.ruta_mapa(nivel)
	if ruta == "" or not FileAccess.file_exists(ruta):
		return
	var en: bool = _en_marcador
	_en_marcador = false
	_huellas_atrezo.clear()
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 4 and t[0] == "ss" and t[2].is_valid_int() and t[3].is_valid_int():
			var c := Vector2i(int(t[2]), int(t[3]))
			var giro: float = 0.0
			var off := Vector3.ZERO
			for k in t:
				var kv: PackedStringArray = k.split("=")
				if kv.size() != 2:
					continue
				match kv[0]:
					"giro": giro = float(kv[1])
					"dx": off.x = float(kv[1])
					"dz": off.z = float(kv[1])
					"dy": off.y = float(kv[1])
			_poner_escena(PAREDES_SS.id_de(t[1]), c, Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), _centro_celda(c, ALTO) + off), false)
		elif t.size() >= 5 and t[0] == "muestrario_ss":
			var desde := Vector2i(int(t[1]), int(t[2]))
			for p in PAREDES_SS.muestrario(desde, Vector2i(int(t[3]), int(t[4])), ALTO):
				_poner_escena(String(p[0]), desde, p[1], false)
		elif t.size() >= 4 and t[0] == "atrezo" and t[2].is_valid_int() and t[3].is_valid_int():
			_atrezo_del_mapa(t)
	_techos_del_mapa(FileAccess.get_file_as_string(ruta).split("\n"))
	_en_marcador = en

## 3/12/2026 (Pablo, tras la lámina de iluminaciones: «prueba metiéndole un techo; puede después ser transparente o pasado la cámara» y «Sí, pásalo»):
## TECHO DE SOMBRA. Sin techo el sol entra por todas partes y no hay haces de luz. El techo NO se dibuja (la cámara sigue viendo la sala):
## solo proyecta sombra, y por sus boquetes el sol cae a chorros. La bruma (polvo en el aire) va SOLO por debajo del techo: puesta en toda la
## escena, la que queda entre la cámara y el techo se ilumina entera y lo tapa todo.
##   ; techo x0 y0 x1 y1 [alto=u sobre el muro] [bruma=densidad] [polvo=rrggbb]     rectángulo de casillas que cubre (bruma=0: sin bruma)
##   ; boquete cx cy radio                                                            agujero del techo, en casillas con decimales
const TECHO_SUB: int = 6               ## losetas de techo por casilla y lado: el borde del boquete sale irregular, no en cuadros de casilla

const TECHO_ALTO: float = 0.9          ## u por encima del muro (más bajo, la sombra se pierde sobre la coronación del muro)

const TECHO_BRUMA: float = 0.2

func _techos_del_mapa(lineas: PackedStringArray) -> void:
	var boquetes: Array = []
	var techos: Array = []
	for linea in lineas:
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 4 and t[0] == "boquete" and t[1].is_valid_float() and t[2].is_valid_float() and t[3].is_valid_float():
			boquetes.append(Vector3(float(t[1]), float(t[2]), float(t[3])))
		elif t.size() >= 5 and t[0] == "techo" and t[1].is_valid_int() and t[2].is_valid_int() and t[3].is_valid_int() and t[4].is_valid_int():
			techos.append(t)
	for t in techos:
		var x0: int = mini(int(t[1]), int(t[3]))
		var x1: int = maxi(int(t[1]), int(t[3]))
		var y0: int = mini(int(t[2]), int(t[4]))
		var y1: int = maxi(int(t[2]), int(t[4]))
		var alto: float = TECHO_ALTO
		var bruma: float = TECHO_BRUMA
		var polvo := Color(0.95, 0.95, 0.92)
		for k in t:
			var kv: PackedStringArray = k.split("=")
			if kv.size() != 2:
				continue
			match kv[0]:
				"alto": alto = float(kv[1])
				"bruma": bruma = maxf(float(kv[1]), 0.0)
				"polvo": polvo = Color.html(kv[1]) if Color.html_is_valid(kv[1]) else polvo
		var y_techo: float = ALTO + PAREDES_SS.ALTO_MURO + alto
		var lado: float = S / TECHO_SUB
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector4i(x0, y0, x1, y1))
		# 17/12 (plan de capacidades F0, medido): antes era UNA loseta por instancia (436 536 en la cueva de Terra Fina) y costaba 15 ms de GPU
		# en las salas con techo. Ahora cada tira de losetas seguidas de una fila es UNA caja estirada en X: la sombra es la misma loseta a loseta
		# (los bordes de los boquetes siguen igual de irregulares) y las instancias bajan a unos pocos miles.
		var xfs: Array = []
		var i0: int = x0 * TECHO_SUB
		var i1: int = (x1 + 1) * TECHO_SUB
		for j in range(y0 * TECHO_SUB, (y1 + 1) * TECHO_SUB):
			var cz: float = (float(j) + 0.5) / TECHO_SUB
			var tira: int = -1                                   # primera loseta de la tira abierta (-1 = ninguna)
			for i in range(i0, i1 + 1):
				var hueco: bool = i == i1                       # la columna de después del borde cierra la última tira
				if not hueco:
					var cx: float = (float(i) + 0.5) / TECHO_SUB       # en casillas: el centro de la casilla (x, y) es x + 0,5
					for b in boquetes:
						if Vector2(cx - 0.5 - b.x, cz - 0.5 - b.y).length() < b.z + rng.randf_range(-0.16, 0.16):
							hueco = true
							break
				if not hueco and tira < 0:
					tira = i
				elif hueco and tira >= 0:
					var n_tira: int = i - tira
					var centro_x: float = (float(tira) + float(n_tira) * 0.5) / TECHO_SUB
					xfs.append(Transform3D(Basis.from_scale(Vector3(float(n_tira), 1.0, 1.0)), Vector3(centro_x * S, y_techo, cz * S)))
					tira = -1
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var caja := BoxMesh.new()
		caja.size = Vector3(lado, 0.25, lado)
		mm.mesh = caja
		mm.instance_count = xfs.size()
		for k in range(xfs.size()):
			mm.set_instance_transform(k, xfs[k])
		var mi := MultiMeshInstance3D.new()
		mi.name = "TechoSombra"
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY     # no se ve: solo da sombra
		add_child(mi)
		if bruma > 0.0:
			var vol := FogVolume.new()
			vol.name = "BrumaTecho"
			vol.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
			var fondo: float = PAREDES_SS.ALTO_MURO + alto - 0.1
			vol.size = Vector3(float(x1 - x0 + 1) * S, fondo, float(y1 - y0 + 1) * S)
			vol.position = Vector3(float(x0 + x1 + 1) * 0.5 * S, ALTO + fondo * 0.5, float(y0 + y1 + 1) * 0.5 * S)
			var fm := FogMaterial.new()
			fm.density = bruma
			fm.albedo = polvo
			vol.material = fm
			add_child(vol)
			_bruma_techo_entorno.call_deferred()

## La bruma del techo necesita la niebla volumétrica del entorno encendida, pero con densidad global 0: solo hay polvo dentro de los `BrumaTecho`.
func _bruma_techo_entorno() -> void:
	if _env == null:
		return
	_env.volumetric_fog_enabled = true
	_env.volumetric_fog_density = 0.0
	_env.volumetric_fog_anisotropy = 0.5
	_env.volumetric_fog_length = 90.0
	_env.volumetric_fog_ambient_inject = 0.0

const LUZ_FAROL_COLOR: Color = Color(1.0, 0.64, 0.32)

const LUZ_FAROL_ENERGIA: float = 1.6

const LUZ_FAROL_ALCANCE: float = 4.2

const LUZ_FAROL_ALTO: float = 0.75     ## u sobre el pie de la pieza (la llama del farol de pared)

var _luces_farol: int = 0

const RUTAS_ATREZO: Array = ["res://arte/sh_assets/atrezo/%s.glb", "res://arte/pure_nature/piezas/%s.tscn", "res://arte/piezas/%s.tscn", "res://arte/meshy/piezas/%s.glb",
	"res://arte/fantasy_env/piezas/%s.tscn", "res://arte/stylescape_hd/piezas/%s.tscn", "res://arte/gondemunde/%s.glb"]      # 25/12: los restos y candiles de Gondemunde

func _atrezo_del_mapa(t: PackedStringArray) -> void:
	var id: String = t[1]
	var c := Vector2i(int(t[2]), int(t[3]))
	var giro: float = 0.0
	var giro_x: float = 0.0          # 10/12: inclinación sobre el eje X (grados): los sillares tumbados de la sala del rostro
	var off := Vector3.ZERO
	var escala: float = 1.0
	var color_calca := Color(0, 0, 0, 0)
	var bloquea_at: bool = false
	var radio_at: float = 0.35
	var ancho_at: float = 0.0
	var sin_sombra: bool = false
	var sin_cuerpo: bool = false      # 10/12: `sin_cuerpo=si` quita los cuerpos de colisión de la pieza (solo aspecto: lo que pisa la jugadora)
	var con_luz: bool = false
	for k in t:
		var kv: PackedStringArray = k.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"giro": giro = float(kv[1])
			"giro_x": giro_x = float(kv[1])
			"dx": off.x = float(kv[1])
			"dz": off.z = float(kv[1])
			"dy": off.y = float(kv[1])
			"escala": escala = maxf(float(kv[1]), 0.01)
			"color": color_calca = Color.html(kv[1]) if Color.html_is_valid(kv[1]) else Color(0, 0, 0, 0)
			"bloquea": bloquea_at = kv[1] == "si"
			"r": radio_at = maxf(float(kv[1]), 0.05)
			"ancho": ancho_at = maxf(float(kv[1]), 0.0)
			"sombra": sin_sombra = kv[1] == "no"
			"sin_cuerpo": sin_cuerpo = kv[1] == "si"
			"luz": con_luz = kv[1] == "si"
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(giro)) * Basis(Vector3.RIGHT, deg_to_rad(giro_x)) * Basis.from_scale(Vector3.ONE * escala), _centro_celda(c, ALTO) + off)
	# 7/12/2026 (Pablo: «que no sean salas vacías»; el vestido de ruinas del generador): `bloquea=si` hace sólida la pieza. En una casilla de suelo, la
	# casilla entera. En una casilla `#` con muro fino (la pieza va en la media casilla libre entre la cara del muro y el suelo), solo un círculo de radio `r`
	# alrededor de la pieza: se añade a las huellas del muro (`huellas_muros`), así la casilla de suelo de delante sigue libre para el juego.
	# 7/12/2026 (Pablo: «1 a 6»; propuesta 6): `luz=si` = el farol da luz de verdad. OmniLight cálida SIN sombra (las luces sin sombra del renderizador
	# por agrupación cuestan poco; el generador pone una de cada dos y como mucho `VEST_LUZ_TOPE` por mapa).
	if con_luz:
		var luz := OmniLight3D.new()
		luz.name = "LuzFarol"
		luz.light_color = LUZ_FAROL_COLOR
		luz.light_energy = LUZ_FAROL_ENERGIA
		luz.omni_range = LUZ_FAROL_ALCANCE
		luz.omni_attenuation = 1.4
		luz.shadow_enabled = false
		luz.position = xf.origin + Vector3(0.0, LUZ_FAROL_ALTO * escala, 0.0)
		_props.add_child(luz)
		_luces_farol += 1
	if bloquea_at:
		if _letra(c) == "#":
			if not _huellas_atrezo.has(c):
				_huellas_atrezo[c] = []
			# `ancho=` (u, ya escalado): una pieza alargada (mesa, estante, banco) lleva una fila de círculos de radio `r` a lo largo de su eje X
			var mitad: float = maxf(ancho_at * 0.5 - radio_at, 0.0)
			var eje: Vector3 = xf.basis.x.normalized()
			var k: float = -mitad
			while k <= mitad + 0.001:
				var q: Vector3 = xf.origin + eje * k
				(_huellas_atrezo[c] as Array).append(Vector3(q.x, q.z, radio_at))
				k += maxf(radio_at, 0.1)
		else:
			_bloquear(c)
	var en_suelo_solido: bool = bloquea_at and _letra(c) != "#"
	if id.begins_with("lost_") or id.begins_with("ss_"):
		var puesta: Node3D = _poner_escena(id, c, xf, false)
		if puesta != null and en_suelo_solido:
			_atrezo_suelo.append([c, puesta])
		if puesta != null and sin_cuerpo:
			for cuerpo in puesta.find_children("*", "CollisionObject3D", true, false):
				(cuerpo as Node).queue_free()
		if puesta != null and sin_sombra:
			for h in puesta.find_children("*", "GeometryInstance3D", true, false):
				(h as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if puesta == null:
			push_warning("atrezo: no está la pieza «%s» (¿pack sin generar?)" % id)
		elif color_calca.a > 0.0:
			# `color=rrggbb`: tinte de una CALCA (las pintadas: el trazo del pack es gris oscuro y sobre el ladrillo no se lee)
			for dn in puesta.find_children("*", "Decal", true, false):
				(dn as Decal).modulate = color_calca
				(dn as Decal).albedo_mix = 1.0
		return
	for plantilla in RUTAS_ATREZO:
		var ruta: String = String(plantilla) % id
		if not ResourceLoader.exists(ruta):
			continue
		var paquete_at: PackedScene = _escenas_pieza.get(ruta) as PackedScene      # 20/12: retenida, como las de pack (comparten malla y material entre copias)
		if paquete_at == null:
			paquete_at = load(ruta) as PackedScene
			_escenas_pieza[ruta] = paquete_at
		var n: Node3D = paquete_at.instantiate() as Node3D
		n.transform = xf
		if transparencia_jugador:
			for h in n.find_children("*", "MeshInstance3D", true, false):
				var mi: MeshInstance3D = h as MeshInstance3D
				if mi.mesh == null or mi.material_override != null:      # tapado por el general: la copia no se vería
					continue
				for s in range(mi.mesh.get_surface_count()):
					var m: Material = mi.get_active_material(s)
					if m != null and not (m is ShaderMaterial):
						# 20/12 (optimización, punto 3): como en `_instanciar_escena_pack`, una conversión por (material, malla, pieza) para todas las copias.
						var clave_at: String = "%d|%d|%s" % [m.get_instance_id(), mi.mesh.get_instance_id(), id]
						var conv_at: Material = _conv_pieza.get(clave_at) as Material
						if conv_at == null:
							conv_at = Ocluso3D.convertir(m.duplicate() as Material)
							if estilo == "ruinas":
								ESTILO_COMUN.aplicar(conv_at, id, mi.mesh.resource_name, ESTILO_COMUN.CARTA_RUINAS)     # 7/12: materiales unificados
							if COMPARTIR_MATERIALES_PIEZA:
								_conv_pieza[clave_at] = conv_at
						mi.set_surface_override_material(s, conv_at)
		if sin_sombra:
			for h in n.find_children("*", "GeometryInstance3D", true, false):
				(h as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if sin_cuerpo:      # 10/12: `sin_cuerpo=si` también en las piezas de arte/piezas, meshy… (las raíces gigantes de la sala de la vena recta)
			for cuerpo in n.find_children("*", "CollisionObject3D", true, false):
				(cuerpo as Node).queue_free()
		_props.add_child(n)
		if en_suelo_solido:
			_atrezo_suelo.append([c, n])
		return
	push_warning("atrezo: no está la pieza «%s»" % id)

## true si la casilla `#` se ha vestido con muros del pack (si no, la maqueta le pone su árbol como en el bosque).
func _paredes_ss(c: Vector2i) -> bool:
	var piezas: Array = PAREDES_SS.muros(c, Callable(self, "_suelo_de_cueva"), Callable(self, "_muro_de_ruina"), ALTO, _contrafuerte_ss(c), _en_muros_ruina(c))      # 17/12: muros de rebote, lisos
	for p in piezas:
		_poner_escena(String(p[0]), c, p[1], true)
	if not piezas.is_empty():
		# 25/11: bajo el muro de una sala enlosada, también la losa del pack (el suelo llega hasta la base del muro).
		# 26/11: por CUARTOS (losas de 2×2 m del pack), solo los del lado enlosado: la losa entera asomaba media casilla al otro lado del muro
		# (sobre la hierba, en la puerta sur del patio).
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				if ruinas_completas:
					break         # 27/11: con `ruinas_completas`, el suelo bajo el muro ya va pintado (`RuinasCompletas.planificar`)
				if _enlosada(c + Vector2i(0, sz)) or _enlosada(c + Vector2i(sx, 0)):
					var h: int = _hash(c.x * 2 + (sx + 1) / 2, c.y * 2 + (sz + 1) / 2, 11)
					var pos: Vector3 = _centro_celda(c, ALTO) + Vector3(float(sx), 0.0, float(sz)) * S * 0.25 + Vector3(0.0, 0.015, 0.0)
					_poner_escena(PAREDES_SS.id_de("SM_Floor_2x2_0%d_TopFace" % (1 + h % 3)), c, Transform3D(Basis(Vector3.UP, deg_to_rad(90.0 * float((h >> 2) % 4))), pos), false)
	return not piezas.is_empty()

## Una pieza con ESCENA propia ya a su medida (las lost_* del pack: arte/lostcave/piezas/<id>.tscn) en la transformación `t`. Se apunta en el
## registro como las de `_poner` (así sale en el nivel horneado: HorneadorNivel busca las lost_* en su carpeta) y sus materiales pasan por
## Ocluso3D como el decorado en lotes.
## 27/11: las escenas de pieza ya cargadas (ruta -> PackedScene), con una referencia FUERTE. Antes `_poner_escena` hacía `load(ruta).instantiate()` y soltaba la escena: al cambiar el material
## de cada copia por el de `Ocluso3D` (que solo se queda con las texturas de color y normal), el material y las texturas de AO/rugosidad de la pieza se quedaban sin dueño, se liberaban y la copia
## siguiente los volvía a leer del disco y a subir a la GPU: un nivel de ruinas de 76 × 66 (3.700 piezas) gastaba 43 s y hasta 8 GB de RAM solo en esto. Con la escena guardada, sus recursos se cargan una vez.
var _escenas_pieza: Dictionary = {}

## 20/12: material ya convertido de cada (material de origen, malla, pieza): ver `_instanciar_escena_pack`. El interruptor vuelve a una copia por pieza (A/B).
var _conv_pieza: Dictionary = {}

static var COMPARTIR_MATERIALES_PIEZA: bool = true

func _poner_escena(id: String, c: Vector2i, t: Transform3D, bloquea: bool) -> Node3D:
	_registro.append([id, c, t, bloquea, "marcador" if _en_marcador else "decor"])
	if _modo_escena or (_modo_nivel and not _en_marcador):
		return null
	if bloquea:
		_bloqueadas[c] = true
	return _instanciar_escena_pack(id, t)

## La pieza de pack (`ss_` Stylescape, `lost_` Lost Cave) en `t`, con sus materiales del juego. La usan las letras (`_poner_escena`) y el nivel horneado (17/12).
func _instanciar_escena_pack(id: String, t: Transform3D) -> Node3D:
	var ruta: String = (PAREDES_SS.RUTA if id.begins_with("ss_") else PAREDES_LC.RUTA) + id + ".tscn"     # 25/11: ss_ = muros del pack Stylescape
	if not ResourceLoader.exists(ruta):
		return null
	var paquete: PackedScene = _escenas_pieza.get(ruta) as PackedScene
	if paquete == null:
		paquete = load(ruta) as PackedScene
		_escenas_pieza[ruta] = paquete
	var n: Node3D = paquete.instantiate() as Node3D
	# El muro horneado conserva la colisión, la altura y el material de oclusión.
	if nivel == "Bosque01Prototipo01" and id in ["ss_wall_02","ss_wall_04"]:
		var longitud := 1.15 if id=="ss_wall_02" else 2.30
		var coronacion := preload("res://laboratorios/piedra_viva_bosque.gd").new()
		coronacion.banco([1,1] if longitud<2.0 else [1,1,1,1],int(t.origin.x*317+t.origin.z*71))
		coronacion.scale=Vector3(longitud/roundf(longitud/0.575)/0.84,0.65,0.43)
		coronacion.position.y=1.47
		n.add_child(coronacion)
	n.transform = t
	if transparencia_jugador:
		for h in n.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = h as MeshInstance3D
			if mi.mesh == null or mi.material_override != null:      # tapado por el general: la copia no se vería
				continue
			for s in range(mi.mesh.get_surface_count()):
				var m: Material = mi.get_active_material(s)
				if m is ShaderMaterial:
					continue          # 2/12: el material maestro del pack (piedra_stylescape.gdshader) ya trae el círculo de transparencia: se queda tal cual (y compartido)
				if m != null:
					# 20/12 (optimización, punto 3): la conversión depende solo del material de origen, la malla y la pieza: se hace UNA vez y la
					# comparten todas las copias (la cueva tenía un material distinto por pieza). Lo que cambia una pieza suelta (quemarse, romperse)
					# ya hace su propia copia (Reactivo3D, CombustionObjeto3D); el tinte de piedra marca el material y no lo tiñe dos veces.
					var clave_conv: String = "%d|%d|%s" % [m.get_instance_id(), mi.mesh.get_instance_id(), id]
					var conv: Material = _conv_pieza.get(clave_conv) as Material
					if conv == null:
						conv = Ocluso3D.convertir(m.duplicate() as Material)
						if id.begins_with("ss_") and String(n.get_meta("categoria", "")) == "muro" and conv is ShaderMaterial:      # 25/11: el musgo, solo en los muros (no en losas, hiedra ni cajas)
							var caja: AABB = mi.mesh.get_aabb()
							(conv as ShaderMaterial).set_shader_parameter("musgo_ruina", MUSGO_SS)
							(conv as ShaderMaterial).set_shader_parameter("musgo_altura", Vector2(caja.position.y, caja.size.y))
						elif estilo == "ruinas" and not id.begins_with("ss_"):
							ESTILO_COMUN.aplicar(conv, id, mi.mesh.resource_name, ESTILO_COMUN.CARTA_RUINAS)     # 7/12: Lost Cave se acerca al material del pack
						if COMPARTIR_MATERIALES_PIEZA:
							_conv_pieza[clave_conv] = conv
					mi.set_surface_override_material(s, conv)
	_props.add_child(n)
	return n

## 7/12: piedra cálida de Terra Fina (`piedra_calida`). Tiñe la piedra de todo lo montado y el suelo; quien añada piezas después (pilotos,
## muestras) puede volver a llamarla: lo ya teñido no se tiñe dos veces.
func poner_piedra_calida(fuerza: float) -> void:
	if fuerza <= 0.0:
		return
	TINTE_PIEDRA.aplicar(self, fuerza)
	TINTE_PIEDRA.suelo(_mat_suelo, fuerza)
	print("Piedra cálida: ", TINTE_PIEDRA.recuento)

func _junto_a_pared(c: Vector2i) -> bool:
	for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
		if _en_mapa(c + d) and _letra(c + d) == "#":
			return true
	return false
