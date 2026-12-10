extends Node3D

## REVISIÓN DE TEXTURAS DEL CURSO EN LOS VFX (10/12/2026). Va aparte para que lab_vfx_comparativa_3d.gd solo lleve unas teclas.
## Pone en fila CUATRO copias del mismo efecto del juego (FuegoToy, AguaToy, TierraToy), en movimiento:
## la 1 tal como está hoy (texturas de Le Lu, assets/vfx/lelu_noise) y la 2, 3 y 4 con UNA de sus texturas cambiada por una
## del curso (arte/vfx_curso, ver su LEEME.md). No toca shaders ni toys: cambia la textura en los materiales de esa copia.
## Teclas (dentro de LabVfxComparativa3D):
##   Ctrl+T          pone / quita la revisión (esconde a la jugadora y los cubos; al quitarla vuelve todo como estaba)
##   ↑ / ↓           fila anterior / siguiente (qué efecto y qué textura se compara)
##   ← / →           otras tres candidatas de la misma fila
##   1               me quedo con la ACTUAL · 2 / 3 / 4  me quedo con esa candidata (se guarda en REVISION)
##   Tab             acercar: todas → 1 → 2 → 3 → 4 → todas
##   Espacio         relanzar los efectos
## Lo elegido se guarda en docs/vfx_curso/revision.json (fila → textura). Capturas: herramientas/captura_vfx_curso.gd.

const NOMBRE: String = "RevisionTexturasCurso"
const CENTRO: Vector3 = Vector3(0.0, 0.0, -4.0)     ## entre los cubos del mapa del lab
const SEP: float = 2.4                               ## m entre copias (fuego y agua)
const SEP_TIERRA: float = 3.6                        ## m entre copias de tierra: la marca del suelo mide unos 3 m
const LELU: String = "res://assets/vfx/lelu_noise/"
const CURSO: String = "res://arte/vfx_curso/"
const REVISION: String = "res://docs/vfx_curso/revision.json"

## [clave, título, efecto, textura actual (Le Lu), [candidatas del curso]]
const FILAS: Array = [
	["fuego_ruido", "FUEGO · ruido de la bola (forma del borde)", "fuego", "T_PerlinNoise_Tiled.png",
		["ruidos/sbs/perlin/perlin_10.png", "ruidos/sbs/voronoi/voronoi_1.png", "formas/t_voronoinoise001.tga",
		"ruidos/sbs/perlin/perlin_2.png", "ruidos/sbs/voronoi/voronoi_5.png", "ruidos/sbs/super_perlin/super_perlin_1.png",
		"ruidos/basicos/portal_08.png", "formas/t_gradientnoise002.tga", "ruidos/sbs/cracks/cracks_10.png"]],
	["fuego_lenguas", "FUEGO · lenguas de la llama", "fuego", "T_FirePanningCyl45.png",
		["ruidos/sbs/turbulence/turbulence_11.png", "ruidos/sbs/turbulence/turbulence_3.png", "patrones/vfx_pattern_0000.png",
		"ruidos/sbs/turbulence/turbulence_6.png", "ruidos/sbs/streak/streak_1.png", "ruidos/sbs/streak/streak_5.png",
		"patrones/vfx_pattern_0001.png", "ruidos/sbs/melt/melt_1.png", "ruidos/sbs/turbulence/turbulence_13.png"]],
	["agua_causticas", "AGUA · cáusticas (reflejos de luz)", "agua", "T_Noise_Wf4.png",
		["ruidos/basicos/portal_08.png", "formas/t_voronoinoise002.tga", "ruidos/sbs/vein/vein_1.png",
		"ruidos/sbs/vein/vein_5.png", "ruidos/sbs/voronoi/voronoi_3.png", "formas/t_voronoinoise003.tga",
		"ruidos/sbs/gabor/gabor_1.png", "ruidos/sbs/manifold/manifold_1.png", "ruidos/sbs/swirl/swirl_9.png"]],
	["agua_flujo", "AGUA · flujo (cómo se deforman los reflejos)", "agua", "T_Noise_W5i.png",
		["ruidos/luos_normales/t_noisenormal_01.png", "ruidos/luos_normales/t_noisenormal_03.png", "ruidos/sbs/swirl/swirl_1.png",
		"ruidos/luos_normales/t_noisenormal_24.png", "patrones/vfx_pattern_nrm_0002.png", "ruidos/sbs/swirl/swirl_4.png",
		"ruidos/sbs/turbulence/turbulence_11.png", "ruidos/sbs/melt/melt_1.png", "ruidos/sbs/milky/milky_1.png"]],
	["tierra_marca", "TIERRA · marca en el suelo del pilar", "tierra", "T_Groundmark19.png",
		["ruidos/sbs/cracks/cracks_2.png", "ruidos/sbs/cracks/cracks_4.png", "ruidos/sbs/cracks/cracks_1.png",
		"ruidos/sbs/cracks/cracks_3.png", "ruidos/sbs/cracks/cracks_7.png", "ruidos/sbs/cracks/cracks_8.png",
		"ruidos/sbs/craters/craters_1.png", "ruidos/sbs/cracks/cracks_11.png", "ruidos/sbs/cracks/cracks_12.png"]],
]

var fila: int = 0
var pagina: int = 0
var zoom: int = 0                                    ## 0 = las cuatro; 1..4 = esa copia de cerca
var _lab: Node3D = null
var _cam: Camera3D = null
var _escenario: Node3D = null
var _efectos: Node3D = null
var _rotulo: Label = null
var _items: Array = []                               ## [{pos, nodo, textura (null = actual), ruta}]
var _eleccion: Dictionary = {}                       ## clave de fila → ruta elegida («ACTUAL» o la del curso)
var _pj_visible: bool = true
var _panel_lab: bool = true


# ------------------------------------------------------------------ desde el lab ------------------------------------------------------------------

static func de(lab: Node3D) -> Node:
	return lab.get_node_or_null(NOMBRE)


## Ctrl+T del lab: pone o quita la revisión.
static func alternar(lab: Node3D) -> Node:
	var r: Node = de(lab)
	if r != null:
		r.call("quitar")
		return null
	r = (load("res://laboratorios/lab_texturas_curso.gd") as GDScript).new()
	r.name = NOMBRE
	r.set("_lab", lab)
	lab.add_child(r)
	return r


static func texto(lab: Node3D) -> String:
	return "\nCtrl+T REVISIÓN de texturas del curso en los VFX (fuego, agua, tierra: actual frente a 3 candidatas)" + (" · PUESTA" if de(lab) != null else "")


## Teclas sin Ctrl mientras está puesta. Devuelve true si la ha usado.
func tecla(t: InputEventKey) -> bool:
	match t.keycode:
		KEY_UP:
			poner_fila((fila + FILAS.size() - 1) % FILAS.size())
		KEY_DOWN:
			poner_fila((fila + 1) % FILAS.size())
		KEY_LEFT:
			poner_pagina(pagina - 1)
		KEY_RIGHT:
			poner_pagina(pagina + 1)
		KEY_1, KEY_2, KEY_3, KEY_4:
			elegir(t.keycode - KEY_1)
		KEY_TAB:
			zoom = (zoom + 1) % 5
			_encuadrar()
		KEY_SPACE:
			for it in _items:
				_lanzar(it)
		_:
			return false
	_actualizar_rotulo()
	return true


# ------------------------------------------------------------------ montaje ------------------------------------------------------------------

func _ready() -> void:
	var pj: Node3D = _lab.get("_pj") if _lab != null else null
	if pj != null:
		_pj_visible = pj.visible
		pj.visible = false
	if _lab != null:
		_panel_lab = bool(_lab.get("_panel_visible"))
		_lab.set("_panel_visible", false)
		for h in _lab.get_children():                    # los cubos del mapa tapan la fila
			if h is MeshInstance3D and String(h.name).begins_with("Cubo"):
				(h as MeshInstance3D).visible = false
	_escenario = Node3D.new()
	add_child(_escenario)
	_efectos = Node3D.new()
	add_child(_efectos)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	_cam.make_current()
	var capa: CanvasLayer = CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	_rotulo = Label.new()
	_rotulo.position = Vector2(16, 16)
	_rotulo.add_theme_font_size_override("font_size", 17)
	_rotulo.add_theme_color_override("font_color", Color(1, 1, 1))
	_rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_rotulo.add_theme_constant_override("outline_size", 5)
	capa.add_child(_rotulo)
	_eleccion = _leer_revision()
	poner_fila(fila)


func quitar() -> void:
	var pj: Node3D = _lab.get("_pj") if _lab != null else null
	if pj != null:
		pj.visible = _pj_visible
	if _lab != null:
		_lab.set("_panel_visible", _panel_lab)
		for h in _lab.get_children():
			if h is MeshInstance3D and String(h.name).begins_with("Cubo"):
				(h as MeshInstance3D).visible = true
	var cam_lab: Camera3D = _lab.get("_cam") if _lab != null else null
	if cam_lab != null:
		cam_lab.make_current()
	queue_free()


func poner_fila(i: int) -> void:
	fila = clampi(i, 0, FILAS.size() - 1)
	pagina = 0
	zoom = 0
	_montar()


func poner_pagina(p: int) -> void:
	var n: int = paginas()
	pagina = (p + n) % n
	_montar()


func paginas() -> int:
	return maxi(1, ceili(float((FILAS[fila][4] as Array).size()) / 3.0))


## Columna 0 = la actual; 1..3 = candidatas de la página.
func _columnas() -> Array:
	var cands: Array = FILAS[fila][4]
	var r: Array = ["ACTUAL"]
	for k in 3:
		var i: int = pagina * 3 + k
		if i < cands.size():
			r.append(String(cands[i]))
	return r


func _montar() -> void:
	for h in _escenario.get_children():
		h.queue_free()
	for h in _efectos.get_children():
		h.queue_free()
	_items.clear()
	var cols: Array = _columnas()
	var alto_rotulo: float = 0.05
	for k in cols.size():
		var pos: Vector3 = CENTRO + Vector3((float(k) - 1.5) * _sep(), 0.0, 0.0)
		var ruta: String = cols[k]
		var tex: Texture2D = null
		var ruta_tex: String = LELU + String(FILAS[fila][3])
		if ruta != "ACTUAL":
			ruta_tex = CURSO + ruta
			tex = load(ruta_tex) as Texture2D
			if tex == null:
				push_warning("no carga %s (¿falta importar? godot --headless --path . --import)" % ruta_tex)
		# Rótulo y miniatura de la textura, a ras de suelo, delante.
		var l3: Label3D = Label3D.new()
		l3.text = "%d · %s" % [k + 1, "ACTUAL (" + String(FILAS[fila][3]).get_basename() + ")" if ruta == "ACTUAL" else ruta.get_file().get_basename()]
		l3.font_size = 40
		l3.pixel_size = 0.0035
		l3.outline_size = 10
		l3.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l3.no_depth_test = true
		l3.position = pos + Vector3(0, alto_rotulo, _sep() * 0.6)
		_escenario.add_child(l3)
		var mini: Sprite3D = Sprite3D.new()
		mini.texture = load(ruta_tex) as Texture2D
		if mini.texture != null:
			mini.pixel_size = 0.45 / float(maxi(1, mini.texture.get_width()))
		mini.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mini.no_depth_test = true
		mini.shaded = false
		mini.position = pos + Vector3(0, 0.05, _sep() * 0.6 - 0.75)      # detrás del rótulo: en pantalla queda encima
		_escenario.add_child(mini)
		var it: Dictionary = {"pos": pos, "nodo": null, "textura": tex, "ruta": ruta, "rotulo": l3}
		_items.append(it)
		_lanzar(it)
	_marcar_elegida()
	_encuadrar()
	_actualizar_rotulo()


func _lanzar(it: Dictionary) -> void:
	var viejo: Node = it["nodo"]
	if viejo != null and is_instance_valid(viejo):
		viejo.queue_free()
	var cual: String = FILAS[fila][2]
	var e: Node3D
	match cual:
		"fuego":
			var f := FuegoToy.new()
			f.definir(FuegoToy.Figura.BOLA, 0.4, 0.4, 0.4, false)
			e = f
		"agua":
			var w := AguaToy.new()
			w.definir(AguaToy.Figura.BOLA, 0.4, 0.4, 0.4, false)
			e = w
		_:
			var t := TierraToy.new()
			t.definir(TierraToy.Figura.PILAR, 0.5, 1.5, 0.5, false)
			e = t
	_efectos.add_child(e)
	e.global_position = (it["pos"] as Vector3) + (Vector3.ZERO if cual == "tierra" else Vector3(0, 1.0, 0))
	if e.has_method("lanzar"):
		e.call("lanzar", -1.0)
	it["nodo"] = e


func _process(_d: float) -> void:
	# Los toys crean materiales al lanzar y algunos después: se cambia la textura en cada fotograma (cada copia tiene los suyos).
	var original: String = LELU + String(FILAS[fila][3])
	for it in _items:
		var e: Node = it["nodo"]
		if it["textura"] != null and e != null and is_instance_valid(e):
			_cambiar(e, original, it["textura"])


func _cambiar(n: Node, original: String, nueva: Texture2D) -> void:
	var mats: Array = []
	if n is GeometryInstance3D:
		mats.append((n as GeometryInstance3D).material_override)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			mats.append(mi.get_surface_override_material(s))
			mats.append(mi.mesh.surface_get_material(s))
	if n is GPUParticles3D:
		var p := n as GPUParticles3D
		for k in p.draw_passes:
			var me: Mesh = p.get("draw_pass_%d" % (k + 1))
			if me != null:
				for s in me.get_surface_count():
					mats.append(me.surface_get_material(s))
	for m in mats:
		var sm := m as ShaderMaterial
		while sm != null:
			if sm.shader != null:
				for u in sm.shader.get_shader_uniform_list():
					var v: Variant = sm.get_shader_parameter(u["name"])
					if v is Texture2D and (v as Texture2D).resource_path == original:
						sm.set_shader_parameter(u["name"], nueva)
			sm = sm.next_pass as ShaderMaterial
	for h in n.get_children():
		_cambiar(h, original, nueva)


func _sep() -> float:
	return SEP_TIERRA if FILAS[fila][2] == "tierra" else SEP


func _encuadrar() -> void:
	var tierra: bool = FILAS[fila][2] == "tierra"
	var mira: Vector3 = CENTRO + Vector3(0, 0.4 if tierra else 0.9, 0)
	var lejos: Vector3 = Vector3(0, 6.0, 8.6) if tierra else Vector3(0, 1.6, 7.4)
	if zoom > 0 and zoom <= _items.size():
		mira = (_items[zoom - 1]["pos"] as Vector3) + Vector3(0, 0.4 if tierra else 1.0, 0)
		lejos = Vector3(0, 2.6, 2.8) if tierra else Vector3(0, 0.5, 2.2)
	_cam.global_position = mira + lejos
	_cam.look_at(mira, Vector3.UP)


# ------------------------------------------------------------------ elección ------------------------------------------------------------------

func elegir(col: int) -> void:
	if col >= _items.size():
		return
	var clave: String = FILAS[fila][0]
	_eleccion[clave] = {"textura": String(_items[col]["ruta"]), "actual": String(FILAS[fila][3]),
		"fecha": Time.get_datetime_string_from_system(false, true)}
	_guardar_revision()
	_marcar_elegida()


func _marcar_elegida() -> void:
	var clave: String = FILAS[fila][0]
	var elegida: String = String((_eleccion.get(clave, {}) as Dictionary).get("textura", ""))
	for it in _items:
		var l3: Label3D = it["rotulo"]
		var si: bool = elegida != "" and String(it["ruta"]) == elegida
		l3.modulate = Color(1.0, 0.82, 0.3) if si else Color(1, 1, 1)
		l3.text = l3.text.trim_prefix("★ ")
		if si:
			l3.text = "★ " + l3.text


func _leer_revision() -> Dictionary:
	if not FileAccess.file_exists(REVISION):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(REVISION))
	return v if v is Dictionary else {}


func _guardar_revision() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REVISION.get_base_dir()))
	var f: FileAccess = FileAccess.open(REVISION, FileAccess.WRITE)
	if f == null:
		push_warning("no puedo escribir " + REVISION)
		return
	f.store_string(JSON.stringify(_eleccion, "\t", true))
	f.close()


func _actualizar_rotulo() -> void:
	if _rotulo == null:
		return
	var clave: String = FILAS[fila][0]
	var elegida: String = String((_eleccion.get(clave, {}) as Dictionary).get("textura", "—"))
	var hechas: int = 0
	for k in FILAS:
		if _eleccion.has(String(k[0])):
			hechas += 1
	_rotulo.text = "REVISIÓN DE TEXTURAS DEL CURSO   fila %d/%d · %s\n" % [fila + 1, FILAS.size(), FILAS[fila][1]] + \
		"candidatas %d/%d (← →) · ↑ ↓ fila · 1 me quedo con la actual · 2 3 4 me quedo con esa · Tab acercar (%s) · Espacio relanzar · Ctrl+T salir\n" \
		% [pagina + 1, paginas(), "todas" if zoom == 0 else str(zoom)] + \
		"elegida en esta fila: %s   ·   filas revisadas: %d/%d (se guarda en docs/vfx_curso/revision.json)" % [elegida, hechas, FILAS.size()]
