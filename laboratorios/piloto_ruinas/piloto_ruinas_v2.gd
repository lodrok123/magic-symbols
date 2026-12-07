extends "res://laboratorios/piloto_ruinas/piloto_ruinas_v1.gd"
## PILOTO DE ARTE DE LAS RUINAS, V2 (6/12/2026). Pablo, tras jugar la V1: «haría una versión más grande aprovechando todos los elementos del pack de
## ruinas; quiero ver si los colores están armonizados».
##
## BASE: un mapa nuevo y más grande, mundo/datos_nivel/mapas/PilotoRuinasV2.txt (lo escribe herramientas/mapa_piloto_ruinas_v2.py): un trozo de la
## Ciudadela de Gondemunde con capilla, corredor de la cárcel con tres celdas, claustro con jardín, torre derrumbada y patio de armas al aire libre.
## Todo el decorado es del pack Stylescape: Ruins, puesto con líneas `; ss` del mapa (la base las sabe dibujar): arcos, arquerías, pilares, barandillas,
## escaleras y balcón de madera, vigas, techo caído, puertas, marcos, ventanas, cresterías, cornisas, losas grandes, cajas, piedras.
##
## ENCIMA, lo mismo que la V1 (luz de tarde, charcos de sol con borde liso, rebote, verde donde da el sol, hiedra, polvo dorado) y además:
##   · Las piezas con `bloquea=si` en el mapa bloquean su casilla (pilares, lienzos sueltos, escaleras, cajas): la base no conoce esa marca.
##   · El patio y el jardín del claustro están al aire libre (fuera de todo `; techo`): ahí la vegetación cubre la casilla entera, no solo un charco.
## Ctrl+F1 alterna el piloto y la base, como en la V1; Ctrl+F2, la paleta armonizada y la luz de la V1.

## --- PALETA ARMONIZADA (Ctrl+F2 la quita y deja la luz de la V1, para comparar). Medido en las capturas de la ciudadela con la luz de la V1: la losa
##     al sol se iba al crema (H35 S0,22) y en los charcos al ocre (S0,44, el sol dorado más el rebote y el polvo dorados encima); la sombra salía gris
##     neutra (S0,04): el azul violáceo de la V1 no se notaba. Aquí el sol es más blanco y flojo, el calor del charco lo pone solo el sol (rebote y polvo
##     más neutros) y la sombra se enfría de verdad. La piedra sigue gris: al sol, gris cálido; a la sombra, gris frío. ---
const SOL2_COLOR: Color = Color(1.0, 0.92, 0.80)
const SOL2_ENERGIA: float = 0.85                 ## × la de la base
const TINTE2_ARRIBA: Color = Color(0.94, 0.97, 1.06)          ## × el ambiente que mira al cielo (muy sensible: la sombra la pone casi toda el cielo)
const TINTE2_ABAJO: Color = Color(0.97, 0.97, 1.01)           ## × el rebote del suelo
const REBOTE2: Color = Color(1.0, 0.87, 0.70)
## La sombra de la escena no la pone el cielo: la pone una luz direccional de relleno, blanca y sin sombra (diag del 6/12). Teñida, la sombra se enfría.
const RELLENO2_COLOR: Color = Color(0.70, 0.78, 1.0)
const RELLENO2_ENERGIA: float = 1.0              ## × la que trae
const REBOTE2_ENERGIA: float = 0.4
const POLVO2_COLOR: Color = Color(1.0, 0.97, 0.92)
## --- Vegetación al aire libre: [pieza, escala] ---
## (7/12: la hierba de bosque `shd_grassforest_*` al sol sale seca y amarilla: al aire libre manda el musgo y el trébol, que dan un verde de la misma
## familia que la hiedra del pack.)
const AIRE_HIERBAS: Array = [["shd_mossy_grass_01", 1.6], ["shd_mossy_grass_02", 1.5], ["shd_clover_01", 1.5], ["shd_clover_02", 1.5], ["shd_grassforest_01", 1.1]]
## El jardín del claustro (la hierba `,` dentro de un rectángulo de galerías): alfombra de trébol y musgo, matas y flores blancas.
const JARDIN: Rect2i = Rect2i(18, 15, 5, 5)
const JARDIN_ALFOMBRA: int = 6
## Las ruinas completas enlosan también la hierba `,`. Con el piloto, el jardín se queda sin losa (se ve la hierba pintada del suelo) y en el patio
## falta la losa en una de cada `PATIO_SIN_LOSA` casillas de hierba, a manchas.
const PATIO_SIN_LOSA: float = 0.55
## 7/12: APAGADO. Debajo de la losa del pack no hay hierba: hay el enlosado pintado del suelo (losas beige con grietas negras, de otro estilo). Para un
## jardín de verdad hace falta que las ruinas completas no enlosen la `,` (es de la base, no del piloto): queda anotado en el documento.
const LEVANTAR_LOSAS: bool = false
## Matas grandes del jardín: lo que hace masa verde sobre la losa.
const JARDIN_MATAS: Array = [["shd_bush_01", 0.5], ["shd_bush_03", 0.5], ["shd_forestbush_02", 0.6], ["shd_fern_02", 1.0], ["shd_mossy_grass_01", 2.4], ["shd_mossy_grass_02", 2.2]]
const AIRE_MATAS: Array = [["shd_fern_01", 0.8], ["shd_forestbush_01", 0.55], ["shd_forestplant_a_02", 0.8], ["shd_forestplant_b_01", 0.8]]
const AIRE_FLORES: Array = [["shd_flower_white_01", 1.0], ["shd_flower_white_02", 1.0], ["shd_flower_white_03", 1.0]]
const AIRE_HIERBAS_POR_CASILLA: int = 3
const AIRE_MATA_PROB: float = 0.4
const AIRE_FLOR_PROB: float = 0.22
const PIE_PIEZA_PROB: float = 0.6               ## mata al pie de cada pieza que bloquea

var _pr2_bloq: Array = []
var _pr2_losas: Array = []                          ## [multimesh, índice, transform de origen] de las losas que el piloto levanta
var paleta_armonizada := true
var _pr2_relleno: Array = []                       ## [luz, color, energía]


func _pr_leer_mapa() -> void:
	super._pr_leer_mapa()
	for linea in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % nivel).split("\n"):
		var t: PackedStringArray = linea.strip_edges().trim_prefix(";").strip_edges().split(" ", false)
		if t.size() >= 4 and t[0] == "ss" and t[2].is_valid_int() and t[3].is_valid_int() and t.has("bloquea=si"):
			var c := Vector2i(int(t[2]), int(t[3]))
			_pr_ocupadas[c] = true
			if not _pr2_bloq.has(c):
				_pr2_bloq.append(c)
				_bloquear(c)
	print("PilotoRuinasV2: %d casillas bloqueadas por piezas del pack" % _pr2_bloq.size())


## Levanta (escala 0) las losas del pack de las casillas de hierba al aire libre: todo el jardín y manchas del patio.
func _pr2_levantar_losas() -> void:
	var rng := RandomNumberGenerator.new()
	var quitar: Dictionary = {}
	for cy in _mapa.size():
		for cx in String(_mapa[cy]).length():
			var c := Vector2i(cx, cy)
			if _letra(c) != "," or not _pr2_al_aire(c):
				continue
			rng.seed = hash(Vector3i(cx / 2, cy / 2, 13))
			if JARDIN.has_point(c) or rng.randf() < PATIO_SIN_LOSA:
				quitar[c] = true
	for nd in find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (nd as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null or nd == _pr_techo or _pr_techos_base.has(nd):
			continue
		if not (String(nd.name).begins_with("rc_ss_floor") and String(nd.name).contains("topface")):
			continue           # solo los lotes de losas del pack de las ruinas completas (`rc_<id>_<trozo>`)
		var xf0: Transform3D = (nd as Node3D).global_transform
		for i in mm.instance_count:
			var xf: Transform3D = mm.get_instance_transform(i)
			if quitar.has(_pr_casilla(xf0 * xf.origin)):
				_pr2_losas.append([mm, i, xf])
	print("PilotoRuinasV2: %d losas levantadas en %d casillas de hierba" % [_pr2_losas.size(), quitar.size()])


func _pr2_poner_losas(levantadas: bool) -> void:
	for d in _pr2_losas:
		var xf: Transform3D = d[2]
		(d[0] as MultiMesh).set_instance_transform(int(d[1]), Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin) if levantadas else xf)


func _pr2_al_aire(c: Vector2i) -> bool:
	for rc in _pr_rect_techo:
		if c.x >= int(rc[0]) and c.x <= int(rc[2]) and c.y >= int(rc[1]) and c.y <= int(rc[3]):
			return false
	return true


func _pr_vegetacion() -> void:
	if LEVANTAR_LOSAS:
		_pr2_levantar_losas()
	super._pr_vegetacion()
	var grupo := Node3D.new()
	grupo.name = "AireLibre"
	_pr.add_child(grupo)
	var rng := RandomNumberGenerator.new()
	for cy in _mapa.size():
		for cx in String(_mapa[cy]).length():
			var c := Vector2i(cx, cy)
			if not _pr_suelo(c) or not _pr2_al_aire(c) or _pr_ocupadas.has(c):
				continue
			rng.seed = hash(Vector3i(cx, cy, 77))
			var hierba: bool = _letra(c) == ","
			var n: int = AIRE_HIERBAS_POR_CASILLA + (2 if hierba else -1) + (JARDIN_ALFOMBRA if JARDIN.has_point(c) else 0)
			for k in n:
				var p: Vector3 = _centro_celda(c, ALTO) + Vector3(rng.randf_range(-0.48, 0.48), 0.0, rng.randf_range(-0.48, 0.48)) * S
				if _pr_libre(p):
					var h: Array = AIRE_HIERBAS[rng.randi() % AIRE_HIERBAS.size()]
					_pr_pieza(grupo, String(h[0]), p, rng.randf() * 360.0, float(h[1]) * rng.randf_range(0.8, 1.25), false, 0.03)
			if JARDIN.has_point(c):
				for k in 3:
					var pj: Vector3 = _centro_celda(c, ALTO) + Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.4, 0.4)) * S
					if _pr_libre(pj):
						var jm: Array = JARDIN_MATAS[rng.randi() % JARDIN_MATAS.size()]
						_pr_pieza(grupo, String(jm[0]), pj, rng.randf() * 360.0, float(jm[1]) * rng.randf_range(0.85, 1.2), false, 0.03)
			if hierba and rng.randf() < (0.85 if JARDIN.has_point(c) else AIRE_MATA_PROB):
				var p2: Vector3 = _centro_celda(c, ALTO) + Vector3(rng.randf_range(-0.35, 0.35), 0.0, rng.randf_range(-0.35, 0.35)) * S
				if _pr_libre(p2):
					var m: Array = AIRE_MATAS[rng.randi() % AIRE_MATAS.size()]
					_pr_pieza(grupo, String(m[0]), p2, rng.randf() * 360.0, float(m[1]) * rng.randf_range(0.85, 1.2), false, 0.02)
			if hierba and rng.randf() < (0.6 if JARDIN.has_point(c) else AIRE_FLOR_PROB):
				var p3: Vector3 = _centro_celda(c, ALTO) + Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.4, 0.4)) * S
				if _pr_libre(p3):
					var f: Array = AIRE_FLORES[rng.randi() % AIRE_FLORES.size()]
					_pr_pieza(grupo, String(f[0]), p3, rng.randf() * 360.0, float(f[1]) * rng.randf_range(0.8, 1.2), false, 0.01)
	# Al pie de lo que bloquea (pilares, lienzos sueltos), una mata en la casilla de al lado.
	for c in _pr2_bloq:
		rng.seed = hash(Vector3i(c.x, c.y, 91))
		if rng.randf() > PIE_PIEZA_PROB:
			continue
		for v in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var n2: Vector2i = c + v
			if not _pr_suelo(n2) or _pr_ocupadas.has(n2):
				continue
			var p4: Vector3 = _centro_celda(c, ALTO) + Vector3(float(v.x), 0.0, float(v.y)) * S * 0.62 + Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3))
			if _pr_libre(p4):
				var lista: Array = HELECHOS if rng.randf() < 0.5 else HIERBAS
				var e: Array = lista[rng.randi() % lista.size()]
				_pr_pieza(grupo, String(e[0]), p4, rng.randf() * 360.0, float(e[1]) * rng.randf_range(0.8, 1.1), false, 0.02)
			break


func _pr_luz(activo: bool = true) -> void:
	super._pr_luz(activo)
	if not activo or not paleta_armonizada:
		_pr2_poner_relleno(false)
		return
	_sol.light_color = SOL2_COLOR
	_sol.light_energy = float(_pr_base["sol_energia"]) * SOL2_ENERGIA
	_pr2_poner_relleno(true)
	var mat: ProceduralSkyMaterial = _env.sky.sky_material as ProceduralSkyMaterial if _env.sky != null else null
	if mat == null or not _pr_base.has("arriba"):
		return
	var a0: Color = _pr_base["arriba"]
	var b0: Color = _pr_base["abajo"]
	var arriba := Color(a0.r * TINTE2_ARRIBA.r, a0.g * TINTE2_ARRIBA.g, a0.b * TINTE2_ARRIBA.b)
	var abajo := Color(b0.r * TINTE2_ABAJO.r, b0.g * TINTE2_ABAJO.g, b0.b * TINTE2_ABAJO.b)
	var medio: Color = arriba.lerp(abajo, 0.5)
	mat.sky_top_color = arriba
	mat.sky_horizon_color = medio
	mat.ground_horizon_color = medio
	mat.ground_bottom_color = abajo


func _pr2_poner_relleno(teñido: bool) -> void:
	if _pr2_relleno.is_empty():
		for nd in find_children("*", "DirectionalLight3D", true, false):
			var l := nd as DirectionalLight3D
			if l != _sol and not l.shadow_enabled:
				_pr2_relleno.append([l, l.light_color, l.light_energy])
	for d in _pr2_relleno:
		if is_instance_valid(d[0]):
			(d[0] as DirectionalLight3D).light_color = RELLENO2_COLOR if teñido else d[1]
			(d[0] as DirectionalLight3D).light_energy = float(d[2]) * (RELLENO2_ENERGIA if teñido else 1.0)


func poner_paleta(armonizada: bool) -> void:
	paleta_armonizada = armonizada
	var reb: Node = _pr.get_node_or_null("Rebotes")
	if reb != null:
		for o in reb.get_children():
			(o as OmniLight3D).light_color = REBOTE2 if armonizada else REBOTE_COLOR
			(o as OmniLight3D).light_energy = REBOTE2_ENERGIA if armonizada else REBOTE_ENERGIA
	if piloto_activo:
		for b in _pr_brumas:
			(b[0] as FogMaterial).albedo = POLVO2_COLOR if armonizada else POLVO_COLOR
	_pr_luz(piloto_activo)
	_pr2_rotulo()


func _pr2_rotulo() -> void:
	if _rotulo_pr != null:
		_rotulo_pr.text = (("PILOTO DE RUINAS V2 · paleta " + ("armonizada" if paleta_armonizada else "de la V1")) if piloto_activo
			else "BASE (ciudadela, luz «mazmorra_techada»)") + "\nCtrl+F1 piloto / base · Ctrl+F2 paleta · Ins cámara"


func poner_piloto(activo: bool) -> void:
	super.poner_piloto(activo)
	_pr2_poner_losas(activo)
	if piloto_listo:
		poner_paleta(paleta_armonizada)


func _unhandled_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and k.ctrl_pressed and k.keycode == KEY_F2 and piloto_listo:
		poner_paleta(not paleta_armonizada)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(ev)
