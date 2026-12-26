extends Node3D

## COMPARATIVA DE LA TRAMPA DEL GLIFO DE SUELO (modo de LabVfxComparativa3D). La versión ACTUAL (`GlifoSueloVfx`, la del juego) frente a cuatro nuevas
## (laboratorios/glifo_suelo/variantes.gd), en fuego (fila de atrás) y agua (fila de delante). Solo aspecto; el juego no se toca.
## Teclas (dentro del lab):
##   Ctrl+G    pone / quita el modo (al quitarlo todo queda como estaba)
##   S         suelo: hierba / piedra lisa / tierra          N  día / noche
##   Tab       acercar: todas → 1 → 2 → 3 → 4 → 5 → todas
##   Espacio   dispararlas todas, con la explosión real (se replantan solas)      E  dispararlas sin la explosión
##   K         caducan y se replantan                        J  la jugadora encima: fila de fuego → fila de agua → fuera
## Abrir directo: tools\probar_glifo_suelo_vfx.cmd. Capturas: herramientas/captura_glifo_suelo_lab.gd.

const NOMBRE: String = "ComparativaGlifoSuelo"
const ARG: String = "glifo-suelo"
const Variantes = preload("res://laboratorios/glifo_suelo/variantes.gd")
const RUTA: String = "res://laboratorios/lab_glifo_suelo.gd"

const ELEMENTOS: PackedStringArray = ["fuego", "agua"]
const COLUMNAS: PackedStringArray = ["1 ACTUAL", "2 · A runa viva", "3 · B suelo abierto", "4 · C onda", "5 · D casilla viva"]
const SUELOS: PackedStringArray = ["hierba", "piedra", "tierra"]
const SEP_X: float = 2.25                    ## entre columnas (u); la casilla del juego mide 2,3 y la trampa visible ~2
const TAM_TODAS: float = 6.4                 ## cámara ortográfica con las cinco columnas
const FILA_Z: PackedFloat32Array = [-1.45, 1.45]
const T_REPLANTA_S: float = 1.5

var suelo: int = 0
var noche: bool = false
var zoom: int = 0
var jugadora: int = 0                        ## 0 fuera · 1 sobre la fila de fuego · 2 sobre la de agua
var trampas: Array = []                      ## [{nodo, elemento, col}]
var efectos: Node3D = null                   ## lo que sueltan las explosiones

var _lab: Node3D = null
var _cam: Camera3D = null
var _soporte: Node3D = null                  ## las trampas
var _suelo_nodo: Node3D = null
var _hierba: Hierba3D = null
var _rotulo: Label = null
var _capa: CanvasLayer = null
var _replanta: float = -1.0
var _guardado: Dictionary = {}


# ------------------------------------------------------------------ desde el lab ------------------------------------------------------------------

static func de(lab: Node3D) -> Node:
	return lab.get_node_or_null(NOMBRE)


static func alternar(lab: Node3D) -> Node:
	var r: Node = de(lab)
	if r != null:
		r.call("quitar")
		return null
	r = (load(RUTA) as GDScript).new()
	r.name = NOMBRE
	r.set("_lab", lab)
	lab.add_child(r)
	return r


static func texto(lab: Node3D) -> String:
	return "\nCtrl+G COMPARATIVA de la trampa del glifo de Suelo (actual frente a cuatro versiones, fuego y agua)" + (" · PUESTA" if de(lab) != null else "")


func tecla(t: InputEventKey) -> bool:
	match t.keycode:
		KEY_S:
			poner_suelo((suelo + 1) % SUELOS.size())
		KEY_N:
			poner_noche(not noche)
		KEY_TAB:
			acercar((zoom + 1) % (COLUMNAS.size() + 1))
		KEY_SPACE:
			disparar(true)
		KEY_E:
			disparar(false)
		KEY_K:
			caducar()
		KEY_J:
			poner_jugadora((jugadora + 1) % 3)
		_:
			return false
	_actualizar_rotulo()
	return true


# ------------------------------------------------------------------ montaje ------------------------------------------------------------------

func _ready() -> void:
	var pj: Node3D = _lab.get("_pj")
	var sol: DirectionalLight3D = _lab.get_node_or_null("Sol") as DirectionalLight3D
	var we: WorldEnvironment = _lab.get_node_or_null("Ambiente") as WorldEnvironment
	_guardado = {"panel": bool(_lab.get("_panel_visible")), "ocultos": []}
	_lab.set("_panel_visible", false)
	if pj != null:
		_guardado["pj_t"] = pj.global_transform
		_guardado["pj_v"] = pj.visible
		pj.visible = false
	for h in _lab.get_children():
		if h is MeshInstance3D and (h.name == "Suelo" or String(h.name).begins_with("Cubo")) and (h as MeshInstance3D).visible:
			(h as MeshInstance3D).visible = false
			_guardado["ocultos"].append(h)
	var efectos_lab: Node3D = _lab.get("_efectos")
	if efectos_lab != null:
		_guardado["efectos_v"] = efectos_lab.visible
		efectos_lab.visible = false
	if sol != null:
		_guardado["sol"] = [sol.light_energy, sol.light_color]
	if we != null:
		_guardado["env"] = we.environment
	_soporte = Node3D.new()
	_soporte.name = "Trampas"
	add_child(_soporte)
	efectos = Node3D.new()
	efectos.name = "Efectos"
	add_child(efectos)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	_cam.make_current()
	_capa = CanvasLayer.new()
	_capa.layer = 5
	add_child(_capa)
	_rotulo = Label.new()
	_rotulo.position = Vector2(12, 8)
	_rotulo.add_theme_font_size_override("font_size", 15)
	_rotulo.add_theme_color_override("font_color", Color(1, 1, 1))
	_rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_rotulo.add_theme_constant_override("outline_size", 4)
	_capa.add_child(_rotulo)
	for c in COLUMNAS.size():
		var l := Label3D.new()
		l.text = COLUMNAS[c]
		l.font_size = 30
		l.pixel_size = 0.0045
		l.outline_size = 10
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.position = Vector3(_x(c), 0.05, FILA_Z[1] + 1.55)
		add_child(l)
	poner_suelo(suelo)
	poner_noche(noche)
	plantar()
	acercar(0)
	_actualizar_rotulo()


func quitar() -> void:
	var pj: Node3D = _lab.get("_pj")
	if pj != null and _guardado.has("pj_t"):
		pj.global_transform = _guardado["pj_t"]
		pj.visible = _guardado["pj_v"]
	_lab.set("_panel_visible", _guardado["panel"])
	for h in _guardado["ocultos"]:
		if is_instance_valid(h):
			(h as MeshInstance3D).visible = true
	var efectos_lab: Node3D = _lab.get("_efectos")
	if efectos_lab != null and _guardado.has("efectos_v"):
		efectos_lab.visible = _guardado["efectos_v"]
	var sol: DirectionalLight3D = _lab.get_node_or_null("Sol") as DirectionalLight3D
	if sol != null and _guardado.has("sol"):
		sol.light_energy = _guardado["sol"][0]
		sol.light_color = _guardado["sol"][1]
	var we: WorldEnvironment = _lab.get_node_or_null("Ambiente") as WorldEnvironment
	if we != null and _guardado.has("env"):
		we.environment = _guardado["env"]
	var cam_lab: Camera3D = _lab.get("_cam")
	if cam_lab != null:
		cam_lab.make_current()
	_lab.remove_child(self)
	queue_free()


func _x(col: int) -> float:
	return (float(col) - float(COLUMNAS.size() - 1) * 0.5) * SEP_X


func posicion(elemento: String, col: int) -> Vector3:
	return Vector3(_x(col), Variantes.ALTO_ORIGEN, FILA_Z[ELEMENTOS.find(elemento)])


static func lado_juego() -> float:
	return Terreno3D.casilla * GlifoSueloVfx.LADO_SIMBOLO_CAS


## Quita lo que haya plantado y lo pone todo de nuevo.
func plantar() -> void:
	_replanta = -1.0
	for h in _soporte.get_children():
		_soporte.remove_child(h)
		h.queue_free()
	trampas.clear()
	for el in ELEMENTOS:
		for c in COLUMNAS.size():
			var n: Node3D
			if c == 0:
				n = GlifoSueloVfx.simbolo(Combate3D.COLORES[el], lado_juego())
			else:
				n = Variantes.crear(el, Variantes.VERSIONES[c - 1], lado_juego())
			_soporte.add_child(n)
			n.global_position = posicion(el, c)
			trampas.append({"nodo": n, "elemento": el, "col": c})


func disparar(con_explosion: bool) -> void:
	if _replanta >= 0.0:
		plantar()
	for t in trampas:
		var n: Node3D = t["nodo"]
		if not is_instance_valid(n):
			continue
		var el: String = t["elemento"]
		if int(t["col"]) == 0:
			GlifoSueloVfx.iluminar(n, Combate3D.COLORES[el], lado_juego())
		else:
			Variantes.activar(n, lado_juego())
		if con_explosion:
			var p: Vector3 = posicion(el, int(t["col"]))
			GlifoSueloVfx.explosion(el, Vector3(p.x, 0.0, p.z), GlifoSuelo.RADIO_TRAMPA_CAS * Terreno3D.casilla, Combate3D.COLORES[el], efectos)
	_replanta = T_REPLANTA_S


func caducar() -> void:
	if _replanta >= 0.0:
		return
	for t in trampas:
		var n: Node3D = t["nodo"]
		if not is_instance_valid(n):
			continue
		if int(t["col"]) == 0:
			GlifoSueloVfx.apagar(n)
		else:
			Variantes.apagar(n)
	_replanta = T_REPLANTA_S * 0.7


func poner_suelo(i: int) -> void:
	suelo = i
	if _suelo_nodo != null:
		remove_child(_suelo_nodo)
		_suelo_nodo.queue_free()
	_suelo_nodo = Node3D.new()
	add_child(_suelo_nodo)
	_hierba = null
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30.0, 30.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.roughness = 0.95
	match SUELOS[suelo]:
		"hierba":
			m.albedo_texture = load("res://arte/suelo_meshy/hierba_arriba.png") as Texture2D
			m.albedo_color = Color(0.52, 0.56, 0.45)
			m.uv1_scale = Vector3(30.0 / Terreno3D.casilla, 30.0 / Terreno3D.casilla, 1.0)
		"piedra":
			m.albedo_color = Color(0.50, 0.49, 0.47)
		_:
			m.albedo_color = Color(0.46, 0.33, 0.21)
	mi.material_override = m
	_suelo_nodo.add_child(mi)
	if SUELOS[suelo] == "hierba":
		_hierba = Hierba3D.new()
		_hierba.brillo = 0.52                          # el verde del bosque del juego es más hondo que el que da este sol
		_hierba.casilla = Terreno3D.casilla
		_suelo_nodo.add_child(_hierba)
		# Como el suelo llano del juego (HIERBA_RALA de la maqueta): corros tupidos y altos, y entre medias hierba rala y baja.
		var ruido := FastNoiseLite.new()
		ruido.seed = 26122026
		ruido.frequency = 0.45
		var corro: Callable = func(px: float, pz: float) -> bool: return ruido.get_noise_2d(px, pz) > 0.18
		_hierba.sembrar(Rect2(-7.0, -5.5, 14.0, 11.0), 0.0, func(px: float, pz: float) -> float: return 0.85 if corro.call(px, pz) else 0.16,
			false, func(px: float, pz: float) -> float: return 0.85 if corro.call(px, pz) else 0.40)


func poner_noche(v: bool) -> void:
	noche = v
	var sol: DirectionalLight3D = _lab.get_node_or_null("Sol") as DirectionalLight3D
	var we: WorldEnvironment = _lab.get_node_or_null("Ambiente") as WorldEnvironment
	if sol != null:
		sol.light_energy = 0.22 if noche else float(_guardado["sol"][0])
		sol.light_color = Color(0.55, 0.66, 1.0) if noche else _guardado["sol"][1]
	if we != null:
		if noche:
			var env: Environment = (_guardado["env"] as Environment).duplicate()
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.02, 0.03, 0.07)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.20, 0.27, 0.48)
			env.ambient_light_energy = 0.55
			we.environment = env
		else:
			we.environment = _guardado["env"]


func acercar(z: int) -> void:
	zoom = z
	var foco := Vector3(0.0, 0.1, 0.25) if zoom == 0 else Vector3(_x(zoom - 1), 0.05, 0.1)
	var el: float = deg_to_rad(float(_lab.get_script().get_script_constant_map()["ELEVACION_JUEGO"]))
	_cam.size = TAM_TODAS if zoom == 0 else 3.7
	_cam.global_position = foco + Vector3(0.0, sin(el), cos(el)) * 20.0
	_cam.look_at(foco, Vector3.UP)


func poner_jugadora(v: int) -> void:
	jugadora = v


func _process(delta: float) -> void:
	var pj: Node3D = _lab.get("_pj")
	if pj != null and _guardado.has("pj_t"):
		pj.visible = jugadora > 0
		if jugadora > 0:
			var col: int = zoom - 1 if zoom > 0 else COLUMNAS.size() - 1
			var p: Vector3 = posicion(ELEMENTOS[jugadora - 1], col)
			pj.global_position = Vector3(p.x, 0.0, p.z)
			pj.rotation = Vector3.ZERO
		else:
			pj.global_transform = _guardado["pj_t"]
	if _replanta >= 0.0:
		_replanta -= delta
		if _replanta < 0.0:
			plantar()


func _actualizar_rotulo() -> void:
	_rotulo.text = "TRAMPA DEL GLIFO DE SUELO · fuego (atrás) y agua (delante)\nS suelo: %s · N %s · Tab acercar (%s) · Espacio disparar · E disparar sin explosión · K caducan · J jugadora (%s) · Ctrl+G salir" % [
		SUELOS[suelo], "noche" if noche else "día", "todas" if zoom == 0 else str(zoom), ["no", "en fuego", "en agua"][jugadora]]
