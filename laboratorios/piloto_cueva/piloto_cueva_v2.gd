extends "res://laboratorios/piloto_cueva/piloto_cueva_v1.gd"
## PILOTO DE ARTE DE LA CUEVA, V2 (6/12/2026). Decisión de Pablo (chat, 6/12): «Seguir en Terra Fina».
## La V1 arregló la luz; lo que quedaba era composición. Esta V2 hereda de la V1 (que sigue intacta para comparar) y añade, sobre el mismo mapa:
##   1 · Muros con altura: detrás de las paredes del norte de cada sala, dos gradas más de la misma roca (sin deformar, a escala 1), cada una
##       más alta y más oscura, para que el muro deje de parecer una fila de rocas sobre un llano. Solo al norte: al sur taparían la cámara.
##   2 · El suelo deja de mandar: masas de cubierta baja (musgo, trébol, hoja redonda) arrimadas a los muros y en islas dentro de lo abierto.
##       Son decorado sin cuerpo: se pisan como la hierba. No se ponen sobre el agua ni junto a las piezas de los puzles.
##   3 · Muros más oscuros que el suelo: vuelve un tinte suave sobre la roca de muro (la V1 lo quitaba del todo).
##   4 · Vegetación en la paleta: helechos y matas verde vivo teñidos hacia el verde azulado de la cueva.
##   5 · Fuera el confeti: las piedrecitas sueltas en medio del suelo abierto se esconden (las del pie de los muros se quedan).
##
## PABLO: se afina en las constantes de abajo. Teclas: las de la V1 (Ctrl+F1 piloto / base).

const LC2 := "res://arte/lostcave/piezas/"
const PN2 := "res://arte/pure_nature/juego/"

## --- 1 · Gradas de muro ---
const ROCA_MURO: String = LC2 + "lost_stonearray_c.tscn"
const GRADAS: int = 2                            ## cuántas filas de más hacia dentro del muro
const GRADA_SUBE: float = 0.55                   ## cada grada sube esta fracción del alto de la roca
const GRADA_TINTE: Array = [Color(0.62, 0.66, 0.72), Color(0.40, 0.45, 0.52)]     ## cada grada, más oscura
## --- 2 · Masas de cubierta baja ---
const CUBIERTA: Array = [LC2 + "lost_groundcover_a.tscn", LC2 + "lost_groundcover_b.tscn", LC2 + "lost_clover_cluster.tscn",
	LC2 + "lost_roundleaf_cluster.tscn", LC2 + "lost_smallgroundcover.tscn", PN2 + "pn_fantasyforest_grassmoss.tscn"]
const MASA_PARED_DESDE: float = 0.42             ## umbral del ruido junto a los muros (más bajo = más masas)
const MASA_ISLA_DESDE: float = 0.66              ## umbral del ruido en suelo abierto
const MASA_POR_CASILLA: int = 10                 ## piezas por casilla junto al muro (en isla, la mitad)
const MASA_TINTE: Color = Color(0.24, 0.39, 0.40, 0.62)       ## veladura (con alfa): lleva el verde jardín al verde azulado apagado
## --- 3 · Muros ---
const MUROS_TINTE: Color = Color(0.74, 0.77, 0.82)
## --- 4 · Vegetación que ya estaba ---
const VERDES: Array = ["fern", "helecho", "wallgrassclump", "grassmoss", "mossy_grass", "clover", "roundleaf", "groundcover"]
const VERDE_TINTE: Color = Color(0.28, 0.46, 0.46, 0.50)
## --- 5 · Confeti ---
const CONFETI: Array = ["piedra_est_", "pn_mountains_pebble", "piedras", "rocas_pequenas", "shd_forestrock_scatter"]
const CONFETI_LEJOS: float = 1.5                 ## casillas a la pared a partir de las cuales una piedrecita suelta se esconde

var v2_listo := false
var _v2: Node3D
var _v2_verdes: Array = []                       ## MeshInstance3D de las plantas que se tiñen
var _v2_confeti: Array = []                      ## Node3D de las piedrecitas que se esconden
var _v2_mat: Dictionary = {}                     ## Color -> material de tinte
var _v2_ocupadas: Dictionary = {}                ## casillas con pieza de puzle (y sus vecinas)
var _v2_rng := RandomNumberGenerator.new()


func _esperar_base() -> void:
	await super._esperar_base()
	if not piloto_listo:
		return
	_v2_rng.seed = 61206
	_v2 = Node3D.new()
	_v2.name = "VestidoPilotoCuevaV2"
	add_child(_v2)
	_v2_casillas_de_puzle()
	_v2_gradas()
	_v2_masas()
	_v2_recoger()
	v2_listo = true
	poner_piloto(true)


func poner_piloto(activo: bool) -> void:
	super.poner_piloto(activo)
	if not v2_listo:
		return
	_v2.visible = activo
	if activo:
		_pc_lab.call("_tenir_paredes", MUROS_TINTE)
	var tinte: Material = _v2_tinte(VERDE_TINTE) if activo else null
	for mi in _v2_verdes:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).material_overlay = tinte
	for nd in _v2_confeti:
		if is_instance_valid(nd):
			(nd as Node3D).visible = not activo
	if _rotulo_pc != null and activo:
		_rotulo_pc.text = "PILOTO DE CUEVA V2\nCtrl+F1 piloto / base · Ctrl+1…7 salas · Ins cámara"


func _v2_tinte(color: Color) -> StandardMaterial3D:
	if not _v2_mat.has(color):
		var m := StandardMaterial3D.new()
		if color.a < 1.0:
			# Veladura: una capa del color encima, que SÍ recibe la luz de la escena (no brilla en lo oscuro).
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 1.0
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		else:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.albedo_color = color
		_v2_mat[color] = m
	return _v2_mat[color]


## Casillas con una pieza del nivel (puzles, cofres, braseros…) y sus ocho vecinas: ahí no se siembra nada.
func _v2_casillas_de_puzle() -> void:
	var ruta: String = HorneadorNivel.ruta_mapa(nivel)
	if ruta == "" or not FileAccess.file_exists(ruta):
		return
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
			for c in _v2_casillas_de(t):
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						_v2_ocupadas[c + Vector2i(dx, dy)] = true


## Las casillas que ocupa la pieza de una línea `; pieza id tipo x y …`: una, salvo la vena, que sigue `largo` casillas hacia `dir` (28/12: salía un cristal encima del surco).
func _v2_casillas_de(t: PackedStringArray) -> Array:
	var c0 := Vector2i(int(t[3]), int(t[4]))
	if t[2] != "vena":
		return [c0]
	var largo: int = 1
	var paso := Vector2i.RIGHT
	for k in range(5, t.size()):
		if t[k].begins_with("largo="):
			largo = maxi(1, int(t[k].trim_prefix("largo=")))
		elif t[k].begins_with("dir="):
			paso = {"n": Vector2i.UP, "s": Vector2i.DOWN, "o": Vector2i.LEFT}.get(t[k].trim_prefix("dir="), Vector2i.RIGHT)
	return range(largo).map(func(i: int) -> Vector2i: return c0 + paso * i)


## Un lote (MultiMesh) por cada malla de la escena `ruta`, con una copia en cada transformación de `xfs`.
func _v2_lote(ruta: String, xfs: Array, tinte, de_muro: bool) -> void:
	if xfs.is_empty():
		return
	if not ResourceLoader.exists(ruta):
		push_warning("PilotoCuevaV2: no está la pieza %s" % ruta)
		return
	var raiz: Node = (load(ruta) as PackedScene).instantiate()
	var mallas: Array = raiz.find_children("*", "MeshInstance3D", true, false)
	if raiz is MeshInstance3D:
		mallas.append(raiz)
	for h in mallas:
		var mi: MeshInstance3D = h as MeshInstance3D
		if mi.mesh == null:
			continue
		var rel := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != raiz:
			if n is Node3D:
				rel = (n as Node3D).transform * rel
			n = n.get_parent()
		var mesh: Mesh = mi.mesh
		var cambia := false
		for s in mesh.get_surface_count():
			if mi.get_surface_override_material(s) != null:
				cambia = true
		if cambia:
			mesh = mesh.duplicate() as Mesh
			for s in mesh.get_surface_count():
				var m: Material = mi.get_surface_override_material(s)
				if m != null:
					mesh.surface_set_material(s, m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		print("PilotoCuevaV2:   %s · %d copias · tamaño %s" % [ruta.get_file(), xfs.size(), mesh.get_aabb().size.snappedf(0.01)])
		for i in xfs.size():
			mm.set_instance_transform(i, (xfs[i] as Transform3D) * rel)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if mi.material_override != null:
			mmi.material_override = mi.material_override
		if tinte is Color:
			mmi.material_overlay = _v2_tinte(tinte)
		if de_muro:
			mmi.set_layer_mask_value(CAPA_MUROS, true)
		else:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_v2.add_child(mmi)
	raiz.free()


## Alto (u) de la pieza `ruta` a escala 1.
func _v2_alto(ruta: String) -> float:
	if not ResourceLoader.exists(ruta):
		return 0.0
	var raiz: Node = (load(ruta) as PackedScene).instantiate()
	var alto := 0.0
	for h in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = h as MeshInstance3D
		if mi.mesh != null:
			var caja: AABB = mi.transform * mi.mesh.get_aabb()
			alto = maxf(alto, caja.end.y)
	raiz.free()
	return alto


# ---------------------------------------------------------------------------------------------------------------------
#  1 · Gradas de muro al norte de las salas
# ---------------------------------------------------------------------------------------------------------------------

## Una casilla de muro entra en la grada k (1, 2…) si tiene suelo justo a k + 1 casillas hacia el SUR (o en diagonal) y ninguno más cerca
## en ninguna dirección: queda detrás de la pared norte de una sala, nunca entre la cámara y la jugadora.
func _v2_gradas() -> void:
	var alto: float = _v2_alto(ROCA_MURO)
	if alto <= 0.0:
		push_warning("PilotoCuevaV2: sin roca de muro, no hay gradas")
		return
	var total := 0
	for k in range(1, GRADAS + 1):
		var xfs: Array = []
		for cy in _mapa.size():
			for cx in String(_mapa[cy]).length():
				var c := Vector2i(cx, cy)
				if _letra(c) != "#":
					continue
				var al_sur := false
				for dx in range(-1, 2):
					if _pc_suelo(c + Vector2i(dx, k + 1)) or _pc_agua(c + Vector2i(dx, k + 1)):
						al_sur = true
				if not al_sur:
					continue
				var cerca := false
				for dy in range(-k, k + 1):
					for dx in range(-k, k + 1):
						var q := c + Vector2i(dx, dy)
						if _pc_suelo(q) or _pc_agua(q):
							cerca = true
				if cerca:
					continue
				for mitad in 2:
					var giro: float = 90.0 * float(_v2_rng.randi() % 4)
					var pos := Vector3((float(cx) + 0.5 + (0.5 if mitad == 1 else 0.0)) * Terreno3D.casilla,
						Terreno3D.alto_suelo + alto * GRADA_SUBE * float(k) + _v2_rng.randf_range(-0.12, 0.12),
						(float(cy) + 0.5 + (0.25 if mitad == 1 else 0.0)) * Terreno3D.casilla)
					xfs.append(Transform3D(Basis(Vector3.UP, deg_to_rad(giro)), pos))
		_v2_lote(ROCA_MURO, xfs, GRADA_TINTE[mini(k - 1, GRADA_TINTE.size() - 1)], true)
		total += xfs.size()
	print("PilotoCuevaV2: %d rocas en %d gradas (alto de la roca %.2f u)" % [total, GRADAS, alto])


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Masas de cubierta baja
# ---------------------------------------------------------------------------------------------------------------------

func _v2_masas() -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 4177
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.16
	var por_pieza: Dictionary = {}
	for ruta in CUBIERTA:
		por_pieza[ruta] = []
	var n := 0
	for cy in _mapa.size():
		for cx in String(_mapa[cy]).length():
			var c := Vector2i(cx, cy)
			if not _pc_suelo(c) or _v2_ocupadas.has(c) or ".gz,".find(_letra(c)) < 0:
				continue
			var d: float = float(_pc_lab.call("dist_pared", c))
			var r: float = ruido.get_noise_2d(float(cx), float(cy)) * 0.5 + 0.5
			var cuantas := 0
			if d <= 1.7 and r > MASA_PARED_DESDE:
				cuantas = MASA_POR_CASILLA
			elif d > 2.3 and r > MASA_ISLA_DESDE:
				cuantas = MASA_POR_CASILLA / 2
			# Una masa es de UNA especie dominante: la elige un ruido mucho más ancho.
			var especie: int = int((ruido.get_noise_2d(float(cx) * 0.3 + 90.0, float(cy) * 0.3) * 0.5 + 0.5) * float(CUBIERTA.size())) % CUBIERTA.size()
			for _i in cuantas:
				var ruta2: String = CUBIERTA[especie] if _v2_rng.randf() < 0.75 else CUBIERTA[_v2_rng.randi() % CUBIERTA.size()]
				var pos := Vector3((float(cx) + _v2_rng.randf_range(0.1, 0.9)) * Terreno3D.casilla, Terreno3D.alto_suelo,
					(float(cy) + _v2_rng.randf_range(0.1, 0.9)) * Terreno3D.casilla)
				var b := Basis(Vector3.UP, _v2_rng.randf() * TAU).scaled(Vector3.ONE * _v2_rng.randf_range(1.1, 1.7))
				(por_pieza[ruta2] as Array).append(Transform3D(b, pos))
				n += 1
	for ruta in por_pieza:
		_v2_lote(ruta, por_pieza[ruta], MASA_TINTE, false)
	print("PilotoCuevaV2: %d piezas de cubierta baja" % n)


# ---------------------------------------------------------------------------------------------------------------------
#  4 y 5 · Lo que ya estaba: plantas que se tiñen y piedrecitas que se esconden
# ---------------------------------------------------------------------------------------------------------------------

func _v2_recoger() -> void:
	for a in _pc_reglas.get("atrezo"):
		if not is_instance_valid(a[0]):
			continue
		var nd: Node3D = a[0] as Node3D
		var id: String = String(a[1])
		for k in VERDES:
			if id.contains(String(k)):
				_v2_verdes.append_array(nd.find_children("*", "MeshInstance3D", true, false))
				break
		for k in CONFETI:
			if id.contains(String(k)) and float(_pc_lab.call("dist_pared", a[2])) >= CONFETI_LEJOS:
				_v2_confeti.append(nd)
				break
	print("PilotoCuevaV2: %d mallas de planta teñidas, %d piedrecitas escondidas" % [_v2_verdes.size(), _v2_confeti.size()])
