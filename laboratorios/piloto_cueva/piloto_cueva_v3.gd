extends "res://laboratorios/piloto_cueva/piloto_cueva_v2.gd"
## PILOTO DE ARTE DE LA CUEVA, V3 (7/12/2026). Decisión de Pablo (chat, 7/12): «Cueva V3», tras la revisión de cueva y bosque.
## Hereda de la V2 (que sigue intacta para comparar) y va sobre su propio mapa, CuevaTerrafinaLuzV3 (herramientas/mapa_piloto_cueva_v3.py):
## el de la cueva de prueba con tres afloramientos de roca con cuerpo en lo abierto de la galería y el río del este.
##
## QUÉ AÑADE:
##   1 · Un foco por sala y oscuridad alrededor: un brasero de cada sala alumbra el doble y más lejos; las antorchas de pared y sus rebotes
##       bajan, y el ambiente también. Cada sala tiene un charco de luz que llama y penumbra entre medias (Trine, Ori, Tunic).
##   2 · Presupuesto de sombras: medido el 7/12, las sombras de las luces puntuales eran el 80–90 % del coste (galería 24 ms, vista
##       general 65 ms de GPU). Ahora solo dan sombra las SOMBRAS_MAX luces de foco más cercanas a la jugadora; el resto alumbra sin sombra.
##   3 · Muros con alturas también al este y al oeste (la V2 solo las ponía al norte). Al sur no: taparían a la jugadora.
##   4 · Afloramientos vestidos: estalagmitas encima y derrubio con musgo al pie.
##   5 · Huecos de luz con forma: la mancha de luz deja de ser un círculo (máscara de roca rota) y debajo hay piedras caídas, musgo y
##       helechos. Dos pozos más (galería y mina).
##   6 · Musgo propio en lugar del trébol: cojines bajos de musgo de cueva, hechos aquí, en corros pegados a la orilla, al pie de las paredes,
##       alrededor de los cristales y bajo los pozos; el centro del suelo queda limpio. El trébol y la hoja redonda del mapa se esconden.
##   7 · Plantas del agua apagadas: helechos, juncos y matas de la orilla con una veladura más fuerte (iban verde vivo).
##   8 · Setas en corros: cada seta del mapa recibe compañeras menores alrededor.
##
## CARTA DE COLOR DE LA CUEVA (la mide herramientas/analisis_color_cueva_v3.py sobre las capturas):
##   suelo gris claro casi neutro · muros más oscuros y algo fríos · oscuridad verde azulada apagada · fuego naranja (nunca amarillo) ·
##   turquesa SOLO en agua, cristal y planta luminosa · musgo verde apagado tirando a azul.
##
## PABLO: se afina en las constantes de abajo. Teclas: las de la V1 (Ctrl+F1 piloto / base, Ctrl+1…7 salas, Ins cámara).

const LC3 := "res://arte/lostcave/piezas/"
const PN3 := "res://arte/pure_nature/juego/"
const PN3P := "res://arte/pure_nature/piezas/"

## --- 1 · Focos ---
## Dónde va el foco de cada sala: una antorcha de pie nueva en la primera casilla libre junto a esta (los braseros del mapa son de puzle y
## empiezan apagados, así que no sirven de foco).
const FOCOS: Array = [
	["boca", Vector2i(26, 33)], ["mina", Vector2i(36, 27)], ["galeria_oeste", Vector2i(21, 12)], ["galeria_este", Vector2i(34, 12)],
	["charca", Vector2i(27, 24)], ["setas", Vector2i(9, 14)], ["este", Vector2i(55, 21)], ["cristales", Vector2i(61, 31)],
	["santuario", Vector2i(39, 7)], ["santuario_este", Vector2i(48, 6)],
]
const FOCO_ENERGIA: float = 6.0                  ## energía de la luz del foco (las antorchas de pared llevan 3,6 de base)
const FOCO_ALCANCE: float = 13.0                 ## u
const FOCO_CAIDA: float = 0.9                    ## omni_attenuation
const SECUNDARIA_ENERGIA: float = 0.95           ## × la de origen para el resto del fuego (antorchas de pared)
const SECUNDARIA_ALCANCE: float = 0.85
const REBOTE_V3: float = 0.45                    ## × la energía de los rebotes de la V1
const LUZ_V3: Dictionary = {"nombre": "piloto_v3", "texto": "",
	"sol_color": Color(0.86, 0.90, 0.92), "sol_energia": 0.15, "sol_pitch": -70.0, "sol_yaw": 30.0, "sol_sombra": false,
	"ambiente_arriba": Color(0.30, 0.45, 0.50), "ambiente_abajo": Color(0.26, 0.25, 0.23), "ambiente_energia": 0.36,
	"puntuales": 1.0, "techo": true, "bruma_techo": false, "agua_brillo": 0.8,
	"niebla": 0.034, "niebla_color": Color(0.030, 0.062, 0.075), "glow": 1.25}
## Carta de color (medida el 7/12 con herramientas/galeria_piloto_cueva_v3.py): con el ambiente más bajo el suelo quedaba más oscuro que en la
## V2 y, junto a la charca, teñido de turquesa por las luces del agua. Se compensa aquí.
const SUELO_BRILLO_V3: float = 2.0               ## brillo del suelo (la V1 lleva 1,75)
const AGUA_LUZ_V3: float = 0.65                  ## × la energía de las luces del agua de la V1 (turquesa solo en el agua)
const FRIO_LUZ_V3: float = 0.75                  ## × la de los brillos de cristal y planta luminosa
## --- 2 · Presupuesto de sombras ---
const SOMBRAS_MAX: int = 4                       ## luces con sombra a la vez (las más cercanas a la jugadora)
const SOMBRAS_CADA: float = 0.3                  ## s entre repartos
## --- 3 · Gradas al este y al oeste ---
const GRADAS_LADO: int = 2
## --- 4 · Afloramientos ---
const ESTALAGMITAS: Array = [LC3 + "lost_stalagmite_a.tscn", LC3 + "lost_stalagmite_b.tscn"]
const DERRUBIO: Array = [PN3P + "pn_mountains_pebble1.tscn", LC3 + "lost_brokenparts.tscn"]
## --- 5 · Pozos de luz nuevos: [casilla x, casilla y, radio en casillas] (los tres de la V1 siguen) ---
const POZOS_V3: Array = [[30.0, 15.0, 1.2], [34.0, 28.5, 1.3]]
const POZO_MASCARA_RUIDO: float = 0.38           ## cuánto se rompe el borde de la mancha de luz (0 = círculo)
const POZO_V3_ENERGIA: float = 0.55              ## × la energía de los pozos (con la máscara, la mancha salía blanca)
const HELECHOS: Array = [LC3 + "lost_fern_a.tscn", PN3P + "pn_fantasyforest_largefern1.tscn"]
## --- 6 · Musgo ---
const MUSGO_COLOR: Color = Color(0.20, 0.29, 0.20)        ## verde apagado tirando a azul (sRGB)
const MUSGO_COLOR_PIE: Color = Color(0.07, 0.10, 0.08)    ## el pie del cojín, en sombra
const MUSGO_ORILLA_DESDE: float = 0.15           ## umbral del ruido en la orilla (más bajo = orilla más cubierta)
const MUSGO_PARED_DESDE: float = 0.58            ## umbral del ruido al pie de las paredes
const MUSGO_POR_CASILLA: int = 2                ## corros de musgo por casilla de orilla (cada corro, MUSGO_POR_CORRO cojines que se pisan unos a otros)
const MUSGO_POR_CORRO: Vector2i = Vector2i(14, 24)
const MUSGO_CORRO_ANCHO: Vector2 = Vector2(0.22, 0.17)   ## desviación (u) de los cojines alrededor del centro del corro, en x y en z
const MUSGO_TAM: Vector2 = Vector2(0.07, 0.20)   ## radio del cojín (u), mínimo y máximo
const MUSGO_ALTO: Vector2 = Vector2(1.3, 2.1)    ## alto del cojín respecto a su radio (la malla ya es baja)
const MUSGO_VARIA: float = 0.14                  ## variación de tono entre cojines
const MUSGO_TROZO: float = 16.0                  ## lado (u) de cada trozo de musgo: lo que cae fuera de cámara no se dibuja
const CUBIERTA_V3: Array = [LC3 + "lost_groundcover_a.tscn", LC3 + "lost_smallgroundcover.tscn", PN3 + "pn_fantasyforest_grassmoss.tscn"]
const ESCONDER: Array = ["lost_clover_cluster", "lost_roundleaf_cluster"]
## --- 7 · Plantas del agua ---
const ORILLA_DIST: float = 1.6                   ## casillas al agua
const ORILLA_VERDES: Array = ["fern", "helecho", "wallgrassclump", "grassmoss", "mossy_grass", "alga", "groundcover", "spiral_plant"]
const ORILLA_TINTE: Color = Color(0.20, 0.33, 0.34, 0.68)
## --- 8 · Setas en corros ---
const SETAS: Array = ["largemushrooms", "middlemushrooms", "setas_", "mushroomsstack"]   ## las setas grandes, que hacen de centro del corro
const SETAS_COMPANERAS: Array = ["lost_groundmushrooms_a", "lost_groundmushrooms_b", "lost_middlemushrooms_b"]   ## ids de atrezo (piezas de verdad)
const SETAS_POR_CORRO: Vector2i = Vector2i(2, 4)
## --- 9 · Suelo: la tierra pisada «g» deja de ser parda (la V2 tenía dos suelos: gris en la charca, pardo en galería y mina) ---
const SUELO_TIERRA_SAT: float = 0.30             ## saturación de la textura de tierra (1 = la de siempre)
const SUELO_TIERRA_BRILLO: float = 1.10

var v3_listo := false
var _v3: Node3D
var _v3_rng := RandomNumberGenerator.new()
var _v3_focos: Array = []                         ## Light3D de foco (pueden llevar sombra)
var _v3_sombra0: Dictionary = {}                  ## Light3D -> sombra de origen
var _v3_esconder: Array = []                      ## Node3D del mapa que la V3 esconde (trébol, hoja redonda)
var _v3_orilla: Array = []                        ## MeshInstance3D de plantas de orilla
var _v3_islas: Array = []                         ## [sala, Array[Vector2i]]
var _v3_luces_frias: Array = []                   ## casillas de plantas luminosas y cristales (para el musgo)
var _v3_t := 0.0
var _v3_luces: Array = []                         ## todas las Light3D de debajo (17/12: para no buscarlas cada 0,3 s)
var _v3_musgo: ArrayMesh
var _v3_tierra0: Texture2D                        ## textura de tierra de la base
var _v3_tierra: Texture2D                         ## la misma, apagada
var _v3_piezas: Dictionary = {}                   ## casillas exactas de las piezas del nivel


func _esperar_base() -> void:
	_v3_rng.seed = 71226
	_v3_musgo = _v3_malla_musgo()
	await super._esperar_base()
	if not v2_listo:
		return
	_v3 = Node3D.new()
	_v3.name = "VestidoPilotoCuevaV3"
	add_child(_v3)
	for d in _luces_base:
		if is_instance_valid(d[0]):
			_v3_sombra0[d[0]] = (d[0] as Light3D).shadow_enabled
	_v3_leer_piezas()
	_v3_poner_focos()
	_v3_leer_islas()
	_v3_gradas_lados()
	_v3_vestir_islas()
	_v3_rehacer_relleno()
	_v3_pozos()
	_v3_elegir_focos()
	_v3_setas()
	_v3_recoger()
	_v3_suelo()
	# Ningún lote de decorado da sombra: con el presupuesto de sombras, las rocas de las gradas eran lo que más pesaba en las que quedan.
	for raiz in [_v2, _v3]:
		for mmi in raiz.find_children("*", "MultiMeshInstance3D", true, false):
			(mmi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v3_listo = true
	poner_piloto(true)


func poner_piloto(activo: bool) -> void:
	super.poner_piloto(activo)
	if not v3_listo:
		return
	_v3.visible = activo
	if _v3_relleno_base != null and _v3_relleno != null:
		_v3_relleno_base.visible = not activo
	for nd in _v3_esconder:
		if is_instance_valid(nd):
			(nd as Node3D).visible = not activo
	var tinte: Material = _v2_tinte(ORILLA_TINTE) if activo else null
	for mi in _v3_orilla:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_overlay = tinte
	if activo:
		_pc_reglas.call("poner_luz_dict", LUZ_V3)
		for d in _luces_base:
			if not is_instance_valid(d[0]) or not bool(d[4]):
				continue
			var l: Light3D = d[0] as Light3D
			l.light_energy = float(d[1]) * SECUNDARIA_ENERGIA
			if l is OmniLight3D:
				(l as OmniLight3D).omni_range = float(d[2]) * SECUNDARIA_ALCANCE
		var reb: Node = _pc.get_node_or_null("RebotesFuego")
		if reb != null:
			for o in reb.get_children():
				(o as Light3D).light_energy = REBOTE_ENERGIA * REBOTE_V3
		_v3_repartir_sombras()
		_v3_poner_tierra(_v3_tierra)
		var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("brillo", SUELO_BRILLO_V3)
		_v3_escalar_grupo("LucesAgua", AGUA_ENERGIA * AGUA_LUZ_V3)
		_v3_escalar_grupo("BrilloNatural", -FRIO_LUZ_V3)
	else:
		_v3_poner_tierra(_v3_tierra0)
		for l in _v3_sombra0:
			if is_instance_valid(l):
				(l as Light3D).shadow_enabled = bool(_v3_sombra0[l])
		var reb2: Node = _pc.get_node_or_null("RebotesFuego")
		if reb2 != null:
			for o in reb2.get_children():
				(o as Light3D).light_energy = REBOTE_ENERGIA
	if _rotulo_pc != null and activo:
		_rotulo_pc.text = "PILOTO DE CUEVA V3\nCtrl+F1 piloto / base · Ctrl+1…7 salas · Ins cámara"


# ---------------------------------------------------------------------------------------------------------------------
#  1 y 2 · Focos y presupuesto de sombras
# ---------------------------------------------------------------------------------------------------------------------

func _v3_celda(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / Terreno3D.casilla)), int(floor(p.z / Terreno3D.casilla)))


func _v3_leer_piezas() -> void:
	var ruta: String = HorneadorNivel.ruta_mapa(nivel)
	if ruta == "" or not FileAccess.file_exists(ruta):
		return
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			for c in _v2_casillas_de(t):
				_v3_piezas[c] = true
		elif t.size() >= 4 and t[0] == "antorcha" and t[2].is_valid_int() and t[3].is_valid_int():
			_v3_piezas[Vector2i(int(t[2]), int(t[3]))] = true


## Una antorcha de pie encendida por sala, en la primera casilla de suelo libre junto a la de FOCOS. Sus luces entran en el reparto de sombras.
func _v3_poner_focos() -> void:
	for f in _pc_focos():
		var c: Vector2i = f[1]
		var sitio := Vector2i(-1, -1)
		for r in range(0, 3):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var q := c + Vector2i(dx, dy)
					if sitio.x < 0 and maxi(absi(dx), absi(dy)) == r and _pc_suelo(q) and not _v3_piezas.has(q):
						sitio = q
		if sitio.x < 0:
			push_warning("PilotoCuevaV3: sin sitio para el foco %s %s" % [f[0], c])
			continue
		_v3_piezas[sitio] = true
		var a: PiezaFuego3D = PiezaFuego3D.crear("antorcha_pie")
		a.name = "FocoV3_%s" % f[0]
		_v3.add_child(a)
		a.global_transform = Transform3D(Basis(Vector3.UP, _v3_rng.randf() * TAU), Terreno3D.centro_de(sitio, Terreno3D.y_pies(sitio)))
		a.poner_llama(true)
		for l in a.find_children("*", "OmniLight3D", true, false):
			var o: OmniLight3D = l as OmniLight3D
			o.light_energy = FOCO_ENERGIA
			o.omni_range = FOCO_ALCANCE
			o.omni_attenuation = FOCO_CAIDA
			o.light_color = FUEGO_COLOR
			o.light_specular = 0.3
			_v3_focos.append(o)


func _v3_elegir_focos() -> void:
	# Los focos de los pozos de luz (V1 y V3) también entran en el reparto de sombras.
	for nd in _pc.get_children():
		if nd is SpotLight3D:
			_v3_focos.append(nd)
	var pozos: int = _v3_focos.filter(func(x): return x is SpotLight3D).size()
	print("PilotoCuevaV3: %d luces de foco (%d antorchas de sala y %d pozos)" % [_v3_focos.size(), _v3_focos.size() - pozos, pozos])


## Solo las SOMBRAS_MAX luces de foco más cercanas a la jugadora dan sombra; el resto de luces, ninguna.
func _v3_repartir_sombras() -> void:
	if _jugador == null:
		return
	var p: Vector3 = _jugador.global_position
	var orden: Array = _v3_focos.filter(func(l): return is_instance_valid(l))
	orden.sort_custom(func(a, b): return (a as Node3D).global_position.distance_squared_to(p) < (b as Node3D).global_position.distance_squared_to(p))
	var con: Dictionary = {}
	for i in mini(SOMBRAS_MAX, orden.size()):
		con[orden[i]] = true
	# 17/12/2026: buscar las luces en toda la escena (28.000 nodos) costaba 11,6 ms y daba un tirón cada 0,3 s. Se buscan una vez y las
	# que nacen después se apuntan al entrar en el árbol (`_v3_luz_nueva`). Mismo resultado: las de foco elegidas con sombra, el resto sin ella.
	if _v3_luces.is_empty():
		_v3_luces = find_children("*", "Light3D", true, false)
		get_tree().node_added.connect(_v3_luz_nueva)
	var vivas: Array = []
	for nd in _v3_luces:
		if not is_instance_valid(nd) or not is_ancestor_of(nd):
			continue
		vivas.append(nd)
		if nd is DirectionalLight3D or nd.name == "LuzPortatilCueva":
			continue
		var sombra: bool = con.has(nd)
		if (nd as Light3D).shadow_enabled != sombra:
			(nd as Light3D).shadow_enabled = sombra
	_v3_luces = vivas


func _v3_luz_nueva(nd: Node) -> void:
	if nd is Light3D and is_ancestor_of(nd) and not _v3_luces.has(nd):
		_v3_luces.append(nd)


func _process(delta: float) -> void:
	super._process(delta)
	if not v3_listo or not piloto_activo:
		return
	_v3_t += delta
	if _v3_t >= SOMBRAS_CADA:
		_v3_t = 0.0
		_v3_repartir_sombras()


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Gradas al este y al oeste
# ---------------------------------------------------------------------------------------------------------------------

## Como las de la V2 (`_v2_gradas`), mirando al este o al oeste: una casilla de muro entra en la grada k si tiene suelo a k + 1 casillas hacia
## la sala (o una más o menos de lado) y ninguno más cerca.
func _v3_gradas_lados() -> void:
	var alto: float = _v2_alto(ROCA_MURO)
	if alto <= 0.0:
		return
	var total := 0
	for dir in [Vector2i(1, 0), Vector2i(-1, 0)]:
		var lado := Vector2i(0, 1)
		for k in range(1, GRADAS_LADO + 1):
			var xfs: Array = []
			for cy in _mapa.size():
				for cx in String(_mapa[cy]).length():
					var c := Vector2i(cx, cy)
					if _letra(c) != "#":
						continue
					var hacia := false
					for d in range(-1, 2):
						var q: Vector2i = c + dir * (k + 1) + lado * d
						if _pc_suelo(q) or _pc_agua(q):
							hacia = true
					if not hacia:
						continue
					var cerca := false
					for dy in range(-k, k + 1):
						for dx in range(-k, k + 1):
							var q2 := c + Vector2i(dx, dy)
							if _pc_suelo(q2) or _pc_agua(q2):
								cerca = true
					if cerca:
						continue
					# Que no tape la sala por el sur: solo si al sur de la casilla (una o dos más abajo) no hay suelo.
					if _pc_suelo(c + Vector2i(0, 1)) or _pc_suelo(c + Vector2i(0, 2)):
						continue
					for mitad in 2:
						var giro: float = 90.0 * float(_v3_rng.randi() % 4)
						var pos := Vector3((float(cx) + 0.5 - 0.2 * float(dir.x)) * Terreno3D.casilla,
							Terreno3D.alto_suelo + alto * GRADA_SUBE * float(k) + _v3_rng.randf_range(-0.12, 0.12),
							(float(cy) + 0.25 + 0.5 * float(mitad)) * Terreno3D.casilla)
						xfs.append(Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), pos))
			_v3_lote(ROCA_MURO, xfs, GRADA_TINTE[mini(k - 1, GRADA_TINTE.size() - 1)], true)
			total += xfs.size()
	print("PilotoCuevaV3: %d rocas en las gradas del este y del oeste" % total)


## `_v2_lote` deja sus lotes en el nodo de la V2; este los deja en el de la V3.
func _v3_lote(ruta: String, xfs: Array, tinte, de_muro: bool) -> void:
	var guarda: Node3D = _v2
	_v2 = _v3
	_v2_lote(ruta, xfs, tinte, de_muro)
	_v2 = guarda


# ---------------------------------------------------------------------------------------------------------------------
#  4 · Afloramientos
# ---------------------------------------------------------------------------------------------------------------------

func _v3_leer_islas() -> void:
	var ruta: String = HorneadorNivel.ruta_mapa(nivel)
	if ruta == "" or not FileAccess.file_exists(ruta):
		return
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == "v3_isla":
			var celdas: Array = []
			for i in range(2, t.size()):
				var xy: PackedStringArray = t[i].split(",")
				celdas.append(Vector2i(int(xy[0]), int(xy[1])))
			_v3_islas.append([t[1], celdas])
	print("PilotoCuevaV3: %d afloramientos en el mapa" % _v3_islas.size())


## Las piedras caídas al pie de los afloramientos y bajo los pozos (la V4 cambia cuáles).
func _v3_derrubio() -> Array:
	return DERRUBIO


## Escala de cada piedra de derrubio (la V3 las pone a escala 1).
func _v3_derrubio_escala(_ruta: String) -> float:
	return 1.0


func _v3_vestir_islas() -> void:
	var estal: Dictionary = {}
	var derr: Dictionary = {}
	var musgo: Array = []
	var derrubio: Array = _v3_derrubio()
	for r in ESTALAGMITAS:
		estal[r] = []
	for r in derrubio:
		derr[r] = []
	var S: float = Terreno3D.casilla
	for isla in _v3_islas:
		var celdas: Array = isla[1]
		var pie: Dictionary = {}
		# Una estalagmita en el centro del afloramiento (la pieza mide casi 5 u de ancho y 8 de alto: no caben más sin deformarla).
		var medio := Vector2.ZERO
		for c in celdas:
			medio += Vector2(c) + Vector2(0.5, 0.5)
		medio /= float(celdas.size())
		(estal[ESTALAGMITAS[_v3_rng.randi() % ESTALAGMITAS.size()]] as Array).append(Transform3D(Basis(Vector3.UP, _v3_rng.randf() * TAU),
			Vector3(medio.x * S, Terreno3D.alto_suelo - 0.6, medio.y * S)))
		for c in celdas:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = c + d
				if _pc_suelo(q) and not celdas.has(q):
					pie[q] = d
		# Al pie, por el lado de cada casilla de suelo que toca la roca: piedras caídas y musgo.
		for q in pie:
			var d: Vector2i = pie[q]
			for _j in 4:
				var a := _v3_rng.randf_range(0.0, 0.35)
				var lat := _v3_rng.randf_range(0.05, 0.95)
				var fx: float = (0.5 - 0.5 * float(d.x) + float(d.x) * a) if d.x != 0 else lat
				var fz: float = (0.5 - 0.5 * float(d.y) + float(d.y) * a) if d.y != 0 else lat
				var pos2 := Vector3((float(q.x) + fx) * S, Terreno3D.alto_suelo, (float(q.y) + fz) * S)
				if _v3_rng.randf() < 0.45:
					var rd: String = derrubio[_v3_rng.randi() % derrubio.size()]
					(derr[rd] as Array).append(Transform3D(Basis(Vector3.UP, _v3_rng.randf() * TAU).scaled(Vector3.ONE * _v3_derrubio_escala(rd)), pos2))
				else:
					musgo.append(_v3_xf_musgo(pos2))
	for r in estal:
		_v3_lote(r, estal[r], null, true)
	for r in derr:
		_v3_lote(r, derr[r], null, false)
	_v3_lote_musgo(musgo)


# ---------------------------------------------------------------------------------------------------------------------
#  5 · Pozos de luz con forma
# ---------------------------------------------------------------------------------------------------------------------

func _v3_pozos() -> void:
	var sh := load("res://laboratorios/piloto_cueva/rayo_cueva.gdshader") as Shader
	var mascara: Texture2D = _v3_mascara_pozo()
	var todos: Array = _pc_pozos().duplicate()
	for p in _pc_pozos_v3():
		todos.append(p)
		# Los nuevos, igual que los de la V1 (mismos valores).
		var centro := Vector3(float(p[0]) * Terreno3D.casilla, Terreno3D.alto_suelo, float(p[1]) * Terreno3D.casilla)
		var radio: float = float(p[2]) * Terreno3D.casilla
		var foco := SpotLight3D.new()
		foco.light_color = POZO_COLOR
		foco.light_energy = POZO_ENERGIA
		foco.spot_range = POZO_ALTO + 3.0
		foco.spot_angle = rad_to_deg(atan(radio / POZO_ALTO))
		foco.spot_angle_attenuation = 0.6
		foco.spot_attenuation = 0.35
		foco.light_specular = 0.2
		foco.shadow_enabled = true
		_pc.add_child(foco)
		foco.position = centro + Vector3(0.6, POZO_ALTO, 0.4)
		foco.look_at(centro, Vector3.FORWARD)
		var cono := CylinderMesh.new()
		cono.top_radius = radio * 0.42
		cono.bottom_radius = radio * 0.95
		cono.height = POZO_ALTO
		cono.radial_segments = 24
		cono.rings = 1
		cono.cap_top = false
		cono.cap_bottom = false
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("color", Vector3(POZO_COLOR.r, POZO_COLOR.g, POZO_COLOR.b))
		mat.set_shader_parameter("fuerza", POZO_HAZ)
		mat.set_shader_parameter("altura", POZO_ALTO)
		var mi := MeshInstance3D.new()
		mi.mesh = cono
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pc.add_child(mi)
		mi.position = centro + Vector3(0.3, POZO_ALTO * 0.5, 0.2)
	# Todos los focos de pozo con la máscara de roca rota: la mancha de luz deja de ser un círculo.
	for nd in _pc.get_children():
		if nd is SpotLight3D:
			(nd as SpotLight3D).light_projector = mascara
			(nd as SpotLight3D).light_energy = POZO_ENERGIA * POZO_V3_ENERGIA
	# Debajo de cada pozo: piedras caídas del techo, un cojín de musgo grande y helechos al borde de la luz.
	var S: float = Terreno3D.casilla
	var piedras: Dictionary = {}
	var helechos: Dictionary = {}
	var derrubio: Array = _v3_derrubio()
	for r in derrubio:
		piedras[r] = []
	for r in HELECHOS:
		helechos[r] = []
	var musgo: Array = []
	for p in todos:
		var centro2 := Vector2(float(p[0]) * S, float(p[1]) * S)
		var radio2: float = float(p[2]) * S
		for _i in 22:
			var ang := _v3_rng.randf() * TAU
			var r: float = radio2 * sqrt(_v3_rng.randf()) * 0.95
			var q := centro2 + Vector2(cos(ang), sin(ang)) * r
			if not _v3_libre(q):
				continue
			var pos := Vector3(q.x, Terreno3D.alto_suelo, q.y)
			if _v3_rng.randf() < 0.35:
				var rp: String = derrubio[_v3_rng.randi() % derrubio.size()]
				(piedras[rp] as Array).append(Transform3D(Basis(Vector3.UP, _v3_rng.randf() * TAU).scaled(Vector3.ONE * _v3_derrubio_escala(rp)), pos))
			else:
				musgo.append(_v3_xf_musgo(pos, 1.25))
		for _k in 7:
			var ang2 := _v3_rng.randf() * TAU
			var q2 := centro2 + Vector2(cos(ang2), sin(ang2)) * radio2 * _v3_rng.randf_range(0.85, 1.25)
			if not _v3_libre(q2):
				continue
			var b := Basis(Vector3.UP, _v3_rng.randf() * TAU)
			(helechos[HELECHOS[_v3_rng.randi() % HELECHOS.size()]] as Array).append(Transform3D(b, Vector3(q2.x, Terreno3D.alto_suelo, q2.y)))
	for r in piedras:
		_v3_lote(r, piedras[r], null, false)
	for r in helechos:
		_v3_lote(r, helechos[r], MASA_TINTE, false)
	_v3_lote_musgo(musgo)


## Máscara de la mancha de luz: un borde que va y viene con el ángulo (roca rota) y se difumina hacia fuera.
func _v3_mascara_pozo() -> Texture2D:
	var N := 256
	var img := Image.create(N, N, false, Image.FORMAT_L8)
	var ruido := FastNoiseLite.new()
	ruido.seed = 991
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 1.0
	for y in N:
		for x in N:
			var v := Vector2(float(x) / float(N - 1) * 2.0 - 1.0, float(y) / float(N - 1) * 2.0 - 1.0)
			var ang := atan2(v.y, v.x)
			# Ruido sobre el círculo (seno y coseno del ángulo): el borde se cierra sin costura.
			var borde: float = 0.78 + POZO_MASCARA_RUIDO * 0.5 * ruido.get_noise_2d(cos(ang) * 1.6, sin(ang) * 1.6)
			var f: float = clampf((borde - v.length()) / 0.16, 0.0, 1.0)
			img.set_pixel(x, y, Color(f, f, f))
	return ImageTexture.create_from_image(img)


## Una posición (u) de suelo seco, lejos de las piezas de puzle.
func _v3_libre(q: Vector2) -> bool:
	var c := Vector2i(int(floor(q.x / Terreno3D.casilla)), int(floor(q.y / Terreno3D.casilla)))
	return _pc_suelo(c) and not _v2_ocupadas.has(c)


# ---------------------------------------------------------------------------------------------------------------------
#  6 · Musgo propio (sustituye a las masas de cubierta de la V2)
# ---------------------------------------------------------------------------------------------------------------------

## Cojín de musgo: una cúpula baja de radio 1 con el borde irregular y el pie oscuro (color por vértice). Malla propia: se escala sin problema.
func _v3_malla_musgo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ruido := FastNoiseLite.new()
	ruido.seed = 515
	ruido.frequency = 1.3
	var SEG := 14
	var ANI := 5
	var pts: Array = []
	for a in ANI:
		var fila: Array = []
		var t: float = float(a) / float(ANI)                       # 0 = borde, 1 = cima
		for s in SEG:
			var ang: float = TAU * float(s) / float(SEG)
			var r: float = cos(t * PI * 0.5) * (1.0 + 0.22 * ruido.get_noise_2d(cos(ang) * 2.0, sin(ang) * 2.0 + float(a)))
			var y: float = sin(t * PI * 0.5) * 0.32 * (1.0 + 0.25 * ruido.get_noise_2d(cos(ang) * 3.0 + 7.0, sin(ang) * 3.0))
			fila.append(Vector3(cos(ang) * r, y - 0.02, sin(ang) * r))
		pts.append(fila)
	# Vértices compartidos (con índices) para que las normales salgan suaves; la cima es un solo vértice.
	for a in ANI:
		for s in SEG:
			var t2: float = float(a) / float(ANI)
			st.set_color(MUSGO_COLOR_PIE.lerp(MUSGO_COLOR, clampf(t2 * 2.2, 0.0, 1.0)))
			st.add_vertex(pts[a][s])
	st.set_color(MUSGO_COLOR)
	st.add_vertex(Vector3(0.0, 0.33, 0.0))
	var cima: int = ANI * SEG
	for a in ANI:
		for s in SEG:
			var s2: int = (s + 1) % SEG
			var i0: int = a * SEG + s
			var i1: int = a * SEG + s2
			if a == ANI - 1:
				st.add_index(i0)
				st.add_index(i1)
				st.add_index(cima)
			else:
				var j0: int = (a + 1) * SEG + s
				var j1: int = (a + 1) * SEG + s2
				for i in [i0, i1, j1, i0, j1, j0]:
					st.add_index(i)
	st.generate_normals()
	var ruido_t := FastNoiseLite.new()
	ruido_t.frequency = 0.08
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = ruido_t
	tex.color_ramp = Gradient.new()
	tex.color_ramp.set_color(0, Color(0.62, 0.66, 0.60))
	tex.color_ramp.set_color(1, Color(1.08, 1.10, 1.0))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(1.6, 1.6, 1.6)
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	st.set_material(m)
	return st.commit()


func _v3_xf_musgo(pos: Vector3, mas: float = 1.0) -> Transform3D:
	var r: float = _v3_rng.randf_range(MUSGO_TAM.x, MUSGO_TAM.y) * mas
	var b := Basis(Vector3.UP, _v3_rng.randf() * TAU).scaled(Vector3(r, r * _v3_rng.randf_range(MUSGO_ALTO.x, MUSGO_ALTO.y), r * _v3_rng.randf_range(0.75, 1.0)))
	return Transform3D(b, pos)


func _v3_lote_musgo(xfs: Array) -> void:
	if xfs.is_empty():
		return
	# Cada cojín, un poco más claro u oscuro y algo más amarillo o más azul: la masa deja de ser de un solo verde.
	# Los colores se sortean en el orden de siempre (el generador sigue usando el mismo dado después).
	var colores: Array = []
	for i in xfs.size():
		var v: float = _v3_rng.randf_range(1.0 - MUSGO_VARIA, 1.0 + MUSGO_VARIA)
		var h: float = _v3_rng.randf_range(-1.0, 1.0) * MUSGO_VARIA
		colores.append(Color(v * (1.0 + h), v, v * (1.0 - h)))
	# 17/12/2026: una multimalla se recorta entera o nada; con todo el musgo en una sola (11.503 cojines, 2,25 M de triángulos) se dibujaba
	# el de toda la cueva aunque se viera una sala. Ahora va en trozos de MUSGO_TROZO unidades: los que quedan fuera de cámara no se dibujan.
	var trozos: Dictionary = {}
	for i in xfs.size():
		var o: Vector3 = (xfs[i] as Transform3D).origin
		var clave := Vector2i(floori(o.x / MUSGO_TROZO), floori(o.z / MUSGO_TROZO))
		if not trozos.has(clave):
			trozos[clave] = []
		trozos[clave].append(i)
	var claves: Array = trozos.keys()
	claves.sort()
	for clave in claves:
		var ids: Array = trozos[clave]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _v3_musgo
		mm.instance_count = ids.size()
		for k in ids.size():
			mm.set_instance_transform(k, xfs[ids[k]])
			mm.set_instance_color(k, colores[ids[k]])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "MusgoCueva_%d_%d" % [clave.x, clave.y]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(_v3 if _v3 != null else _v2).add_child(mmi, true)


## Sustituye las masas de la V2. El musgo va PEGADO a algo: a la orilla del agua, al pie de las paredes y alrededor de los cristales y plantas
## luminosas; cada corro se arrima hacia eso. El centro del suelo queda limpio (referencia Fae Farm: suelo claro y liso, plantas agrupadas).
func _v2_masas() -> void:
	var frias: Array = []                       ## posiciones (u, en el plano) de cristales y plantas luminosas
	for a in _pc_reglas.get("atrezo"):
		var id: String = String(a[1])
		if id.contains("glowingplant") or id.contains("crystal") or id.contains("setas_azules"):
			frias.append(Vector2((a[0] as Node3D).global_position.x, (a[0] as Node3D).global_position.z))
			_v3_luces_frias.append(a[2])
	var ruido := FastNoiseLite.new()
	ruido.seed = 7337
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.12                      ## bajo: masas largas, no lunares
	var musgo: Array = []
	var cubierta: Dictionary = {}
	for r in CUBIERTA_V3:
		cubierta[r] = []
	var S: float = Terreno3D.casilla
	var vecinas: Array = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	var centros: Array = []
	for cy in _mapa.size():
		for cx in String(_mapa[cy]).length():
			var c := Vector2i(cx, cy)
			if not _pc_suelo(c) or _v2_ocupadas.has(c):
				continue
			var medio := Vector2((float(cx) + 0.5) * S, (float(cy) + 0.5) * S)
			var n: float = ruido.get_noise_2d(float(cx), float(cy)) * 0.5 + 0.5
			# Hacia dónde está el agua y hacia dónde la pared (media de las vecinas).
			var al_agua := Vector2.ZERO
			var a_pared := Vector2.ZERO
			for d in vecinas:
				if _pc_agua(c + d):
					al_agua += Vector2(d)
				elif _letra(c + d) == "#":
					a_pared += Vector2(d)
			if al_agua != Vector2.ZERO and n > MUSGO_ORILLA_DESDE:
				for _i in MUSGO_POR_CASILLA:
					centros.append(medio + al_agua.normalized() * S * 0.22 + Vector2(_v2_rng.randfn(0.0, 0.22), _v2_rng.randfn(0.0, 0.22)) * S)
			elif a_pared != Vector2.ZERO and n > MUSGO_PARED_DESDE:
				centros.append(medio + a_pared.normalized() * S * 0.38 + Vector2(_v2_rng.randfn(0.0, 0.18), _v2_rng.randfn(0.0, 0.18)) * S)
	# Alrededor de cada cristal o planta luminosa, un corro (o dos) al pie.
	for f in frias:
		for _k in _v2_rng.randi_range(1, 2):
			var ang := _v2_rng.randf() * TAU
			centros.append((f as Vector2) + Vector2(cos(ang), sin(ang)) * _v2_rng.randf_range(0.3, 0.7))
	for centro in centros:
		for _j in _v2_rng.randi_range(MUSGO_POR_CORRO.x, MUSGO_POR_CORRO.y):
			var q: Vector2 = (centro as Vector2) + Vector2(_v2_rng.randfn(0.0, MUSGO_CORRO_ANCHO.x), _v2_rng.randfn(0.0, MUSGO_CORRO_ANCHO.y))
			if _v3_libre(q):
				musgo.append(_v3_xf_musgo(Vector3(q.x, Terreno3D.alto_suelo, q.y)))
		if _v2_rng.randf() < 0.35 and _v3_libre(centro):
			var ruta: String = CUBIERTA_V3[_v2_rng.randi() % CUBIERTA_V3.size()]
			(cubierta[ruta] as Array).append(Transform3D(Basis(Vector3.UP, _v2_rng.randf() * TAU), Vector3(centro.x, Terreno3D.alto_suelo, centro.y)))
	for ruta in cubierta:
		_v2_lote(ruta, cubierta[ruta], MASA_TINTE, false)
	# El musgo de las masas va con la V2 (_v3 aún no existe): el lote cae en el nodo de la V2.
	_v3_lote_musgo(musgo)
	print("PilotoCuevaV3: %d corros, %d cojines de musgo y %d matas, pegados a orilla, pared y cristales" % [centros.size(), musgo.size(),
		cubierta.values().reduce(func(a, b): return a + (b as Array).size(), 0)])


# ---------------------------------------------------------------------------------------------------------------------
#  7 y 8 · Lo que ya estaba: plantas del agua, trébol que se esconde, setas en corros
# ---------------------------------------------------------------------------------------------------------------------

func _v3_cerca_agua(c: Vector2i, dist: float) -> bool:
	var r: int = int(ceil(dist))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if _pc_agua(c + Vector2i(dx, dy)) and Vector2(dx, dy).length() <= dist:
				return true
	return false


func _v3_recoger() -> void:
	for a in _pc_reglas.get("atrezo"):
		if not is_instance_valid(a[0]):
			continue
		var nd: Node3D = a[0] as Node3D
		var id: String = String(a[1])
		for k in ESCONDER:
			if id.contains(String(k)):
				_v3_esconder.append(nd)
		if _v3_cerca_agua(a[2], ORILLA_DIST) and not id.contains("glowing"):
			for k in ORILLA_VERDES:
				if id.contains(String(k)):
					var mallas: Array = nd.find_children("*", "MeshInstance3D", true, false)
					_v3_orilla.append_array(mallas)
					for mi in mallas:
						_v2_verdes.erase(mi)         # que la veladura de la V2 no la pise
					break
	print("PilotoCuevaV3: %d piezas escondidas (trébol y hoja redonda), %d mallas de orilla apagadas" % [_v3_esconder.size(), _v3_orilla.size()])


func _v3_setas() -> void:
	var props: Node3D = get("_props") as Node3D
	var corros := 0
	var puestas := 0
	for a in _pc_reglas.get("atrezo"):
		if not is_instance_valid(a[0]):
			continue
		var id: String = String(a[1])
		var es := false
		for k in SETAS:
			if id.contains(String(k)):
				es = true
		if not es:
			continue
		var base: Vector3 = (a[0] as Node3D).global_position
		corros += 1
		for _i in _v3_rng.randi_range(SETAS_POR_CORRO.x, SETAS_POR_CORRO.y):
			var ang := _v3_rng.randf() * TAU
			var q := Vector2(base.x, base.z) + Vector2(cos(ang), sin(ang)) * _v3_rng.randf_range(0.35, 0.95)
			if not _v3_libre(q):
				continue
			var id2: String = SETAS_COMPANERAS[_v3_rng.randi() % SETAS_COMPANERAS.size()]
			var c := Vector2i(int(floor(q.x / Terreno3D.casilla)), int(floor(q.y / Terreno3D.casilla)))
			var centro := Vector3((float(c.x) + 0.5) * Terreno3D.casilla, 0.0, (float(c.y) + 0.5) * Terreno3D.casilla)
			var t := PackedStringArray(["atrezo", id2,str(c.x), str(c.y), "giro=%.1f" % (_v3_rng.randf() * 360.0),
				"dx=%.3f" % (q.x - centro.x), "dz=%.3f" % (q.y - centro.z)])
			var antes: int = props.get_child_count()
			call("_atrezo_del_mapa", t)
			if props.get_child_count() > antes:
				var nd: Node = props.get_child(props.get_child_count() - 1)
				nd.reparent(_v3)
				puestas += 1
	print("PilotoCuevaV3: %d corros de setas, %d setas nuevas" % [corros, puestas])


# ---------------------------------------------------------------------------------------------------------------------
#  9 · Suelo: la tierra pisada en gris
# ---------------------------------------------------------------------------------------------------------------------

func _v3_suelo() -> void:
	var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial
	if mat == null:
		return
	_v3_tierra0 = mat.get_shader_parameter("t_tierra") as Texture2D
	if _v3_tierra0 == null:
		return
	var img: Image = _v3_tierra0.get_image()
	if img == null:
		return
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.adjust_bcs(SUELO_TIERRA_BRILLO, 1.0, SUELO_TIERRA_SAT)
	img.generate_mipmaps()
	_v3_tierra = ImageTexture.create_from_image(img)


func _v3_poner_tierra(tex: Texture2D) -> void:
	var mat: ShaderMaterial = _pc_lab.get("_mat") as ShaderMaterial
	if mat != null and tex != null:
		mat.set_shader_parameter("t_tierra", tex)


## Pone la energía de las luces de un grupo de la V1: `e` > 0 = esa energía; `e` < 0 = × la energía que tenía al montarse (se guarda la primera vez).
func _v3_escalar_grupo(nombre: String, e: float) -> void:
	var g: Node = _pc.get_node_or_null(nombre)
	if g == null:
		return
	for o in g.get_children():
		var l: Light3D = o as Light3D
		if l == null:
			continue
		if not l.has_meta("e0"):
			l.set_meta("e0", l.light_energy)
		l.light_energy = e if e > 0.0 else float(l.get_meta("e0")) * -e


# ---------------------------------------------------------------------------------------------------------------------
#  4b · Relleno oscuro bajo los muros, sin los afloramientos
# ---------------------------------------------------------------------------------------------------------------------

## La escena de prueba pone bajo los muros gruesos un plano de roca oscura (cueva_terrafina_luz.gd, `_relleno_muros`). Bajo un afloramiento
## suelto ese plano asoma como un cuadrado de bordes rectos. La V3 lo esconde y pone uno igual sin las casillas de los afloramientos.
const RELLENO_FUNDIDO: float = 1.1               ## u desde el borde que da al suelo en las que el plano oscuro se funde (0 = junta recta)
const RELLENO_TROZOS: int = 6                    ## subdivisiones por casilla (más = fundido más suave)
var _v3_relleno_base: Node3D
var _v3_relleno: MeshInstance3D


func _v3_rehacer_relleno() -> void:
	_v3_relleno_base = get_node_or_null("RellenoMuros") as Node3D
	if _v3_relleno_base == null or not _v3_relleno_base is MeshInstance3D:
		return
	var mat: Material = (_v3_relleno_base as MeshInstance3D).mesh.surface_get_material(0)
	var de_isla: Dictionary = {}
	for isla in _v3_islas:
		for c in isla[1]:
			de_isla[c] = true
	var S: float = Terreno3D.casilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var su: Callable = func(q: Vector2i) -> bool: return bool(call("_suelo_de_cueva", q))
	var N: int = RELLENO_TROZOS
	for cy in _mapa.size():
		for cx in String(_mapa[cy]).length():
			var c := Vector2i(cx, cy)
			if _letra(c) != "#" or de_isla.has(c):
				continue
			if (su.call(c + Vector2i(0, 1)) and su.call(c - Vector2i(0, 1))) or (su.call(c + Vector2i(1, 0)) and su.call(c - Vector2i(1, 0))):
				continue
			var y: float = Terreno3D.y_pies(c) + 0.04
			var x0: float = float(cx) * S
			var z0: float = float(cy) * S
			# Junta difuminada (Pablo, 7/12: «esa junta no me gusta»): por cada lado o esquina que da al suelo, el plano se aclara hasta
			# desaparecer en el borde; ya no corta recto contra el suelo.
			var bordes: Array = []          # direcciones de los lados que dan al suelo
			for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				if su.call(c + d):
					bordes.append(d)
			var esquinas: Array = []
			for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				if su.call(c + d) and not su.call(c + Vector2i(d.x, 0)) and not su.call(c + Vector2i(0, d.y)):
					esquinas.append(Vector2(x0 + (S if d.x > 0 else 0.0), z0 + (S if d.y > 0 else 0.0)))
			var malla: Array = []
			for j in N + 1:
				for i in N + 1:
					var p := Vector2(x0 + S * float(i) / float(N), z0 + S * float(j) / float(N))
					var dist := 99.0
					for d in bordes:
						if d.x < 0: dist = minf(dist, p.x - x0)
						elif d.x > 0: dist = minf(dist, x0 + S - p.x)
						elif d.y < 0: dist = minf(dist, p.y - z0)
						else: dist = minf(dist, z0 + S - p.y)
					for e in esquinas:
						dist = minf(dist, p.distance_to(e))
					var a: float = smoothstep(0.0, RELLENO_FUNDIDO, dist)
					malla.append([Vector3(p.x, y, p.y), a])
			for j in N:
				for i in N:
					var k: int = j * (N + 1) + i
					for idx in [k, k + 1, k + N + 2, k, k + N + 2, k + N + 1]:
						var v: Vector3 = malla[idx][0]
						st.set_color(Color(1, 1, 1, float(malla[idx][1])))
						st.set_normal(Vector3.UP)
						st.set_uv(Vector2(v.x, v.z) / (S * 2.0))
						st.add_vertex(v)
	if mat is StandardMaterial3D:
		mat = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		(mat as StandardMaterial3D).vertex_color_use_as_albedo = true
		(mat as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	st.set_material(mat)
	_v3_relleno = MeshInstance3D.new()
	_v3_relleno.name = "RellenoMurosV3"
	_v3_relleno.mesh = st.commit()
	_v3_relleno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_v3.add_child(_v3_relleno)


## 9/12/2026 · GANCHO para otros mapas (escenas/cueva_terra_fina.gd, la escena completa sobre el nivel rehecho): devuelve la
## constante; una escena hija lo redefine con las casillas y salas de SU mapa. El piloto no cambia.
func _pc_focos() -> Array:
	return FOCOS


func _pc_pozos_v3() -> Array:
	return POZOS_V3
