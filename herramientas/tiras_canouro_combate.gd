extends SceneTree
## TIRAS DE COMBATE DEL CANOURO: una hoja de contacto por cada gesto del jefe (C01…C29) para revisar la animación a ojo.
## Fila A: vista lateral ortográfica (desde su lado derecho, mira a la derecha; rejilla de 1 u detrás).
## Fila B: vista de juego (perspectiva a 36° sobre el horizonte, tres cuartos de frente).
## 10 instantes por clip, numerados 0…9. Guarda las tiras en docs/conceptos/canouro_combate/hoy/ junto con clips.txt (medidas).
## No carga ningún nivel. NECESITA VENTANA (con --headless no se dibuja). Lanzar:
##   tools\Godot_v4.7.2-stable_win64.exe --path . --log-file <ruta absoluta>.log --script res://herramientas/tiras_canouro_combate.gd
## Opcional, solo algunos clips:  ... --script res://herramientas/tiras_canouro_combate.gd -- C01 C13
## ANTES / DESPUÉS del pulido (presentacion/canouro_pulido.gd):  ... --script res://herramientas/tiras_canouro_combate.gd -- despues [ZARPAZO …]
##   Hojas en docs/conceptos/canouro_combate/despues/<estado>.jpg, filas: hoy lateral · después lateral · hoy juego · después juego · después desde arriba
##   (marca gris a la izquierda = hoy, verde = después). El «después» se simula a 1/60 s para que los muelles tengan historia. El cilindro amarillo es la jugadora.
## GESTOS NUEVOS (mordisco y cojera, C34…C36):  ... --script res://herramientas/tiras_canouro_combate.gd -- gestos   → docs/conceptos/canouro_combate/gestos_nuevos/
## COMPARAR un gesto cojo con el sano, vista de juego, mismo encuadre e instantes (arriba el sano, marca gris; abajo el cojo, marca verde):
##   ... --script res://herramientas/tiras_canouro_combate.gd -- compara   → gestos_nuevos/COMPARA_galope.jpg y COMPARA_apunta.jpg

const SALIDA := "res://docs/conceptos/canouro_combate/hoy"
const SALIDA_GESTOS := "res://docs/conceptos/canouro_combate/gestos_nuevos"
## Instantes propios de un clip (si no, diez repartidos). El mordisco: retroceso, aviso, golpe (0,43–0,53) y vuelta.
const INSTANTES_DE := {"C34": [0.0, 0.09, 0.17, 0.30, 0.43, 0.50, 0.535, 0.63, 0.82, 1.0]}
const CELDA := Vector2i(384, 288)
const INSTANTES := 10
const FRANJA := 22                    ## alto de la franja con el número de fotograma
const MARGEN_CUERPO := 0.42           ## u que la piel sobresale de los huesos
const ELEVACION := 36.0               ## vista de juego: grados sobre el horizonte
const ACIMUT := -35.0                 ## vista de juego: grados desde el frente hacia su lado derecho (−x)
const FOV := 30.0
const CLARIDAD := 1.25
const TOPE_S := 900.0

var _vista: SubViewport
var _camara: Camera3D
var _rejilla_lateral: Node3D
var _actor: Node3D
var _sk: Skeleton3D
var _ap: AnimationPlayer
var _t0 := 0
var _salida := SALIDA


func _initialize() -> void:
	_t0 = Time.get_ticks_msec()
	_hacer.call_deferred()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() - _t0 > TOPE_S * 1000.0:
		printerr("TIRAS: tope de tiempo, se cierra")
		return true
	return false


func _hacer() -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		printerr("TIRAS: hace falta ventana (sin --headless)")
		quit(1)
		return
	var pedidos: PackedStringArray = OS.get_cmdline_user_args()
	var salida := SALIDA
	if not pedidos.is_empty() and pedidos[0] == "gestos":
		salida = SALIDA_GESTOS
		pedidos = PackedStringArray(["C34", "C35", "C36"])
	_salida = salida
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(salida))
	var ignorar := SALIDA.get_base_dir() + "/.gdignore"
	if not FileAccess.file_exists(ignorar):
		FileAccess.open(ignorar, FileAccess.WRITE).close()

	_montar_escena()
	var guion: GDScript = load("res://presentacion/canouro_actor.gd")
	_actor = guion.new()
	_vista.add_child(_actor)
	_actor.call("montar")
	_sk = _actor.get("sk")
	_ap = _actor.get("ap")
	_actor.call("claridad", CLARIDAD)
	_actor.call("ojos", 1.0)
	await process_frame

	var clips: Dictionary = _actor.get("_clips")
	var claves: Array = clips.keys()
	claves.sort()
	if not pedidos.is_empty() and pedidos[0] == "despues":
		await _despues(pedidos.slice(1))
		quit()
		return
	if not pedidos.is_empty() and pedidos[0] == "compara":
		_salida = SALIDA_GESTOS
		await _compara("C10", "C35", "COMPARA_galope")
		await _compara("C19", "C36", "COMPARA_apunta")
		quit()
		return
	var texto := _cabecera()
	for c: String in claves:
		if not pedidos.is_empty() and not pedidos.has(c):
			continue
		var nombre := String(clips[c])
		texto += _medir(c, nombre)
		await _tira(c, nombre)
		print("TIRAS: ", nombre)
	if pedidos.is_empty():
		var f := FileAccess.open(SALIDA + "/clips.txt", FileAccess.WRITE)
		f.store_string(texto)
		f.close()
	print("TIRAS: %d clips en %.1f s" % [claves.size(), (Time.get_ticks_msec() - _t0) / 1000.0])
	quit()


# --- escena ---

func _montar_escena() -> void:
	_vista = SubViewport.new()
	_vista.size = CELDA
	_vista.own_world_3d = true
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vista)

	var entorno := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.43, 0.45)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.82, 0.85, 0.92)
	e.ambient_light_energy = 0.85
	entorno.environment = e
	_vista.add_child(entorno)

	_luz(Vector3(-0.55, 0.8, 0.35), 1.7, true)
	_luz(Vector3(0.35, 0.45, 0.85), 0.55, false)
	_luz(Vector3(0.7, 0.5, -0.6), 0.9, false)    # contraluz: recorta el lomo

	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(80, 80)
	suelo.mesh = plano
	suelo.material_override = _mate(Color(0.36, 0.36, 0.35))
	suelo.position.y = -0.006
	_vista.add_child(suelo)

	var linea := _plano(Color(0.30, 0.30, 0.30))
	for i in range(-20, 21):
		_caja(_vista, Vector3(i, -0.004, 0), Vector3(0.025, 0.004, 40), linea)
		_caja(_vista, Vector3(0, -0.004, i), Vector3(40, 0.004, 0.025), linea)

	_rejilla_lateral = Node3D.new()
	_vista.add_child(_rejilla_lateral)
	var tenue := _plano(Color(0.53, 0.54, 0.56))
	var base := _plano(Color(0.22, 0.22, 0.22))
	for i in range(-20, 21):
		_caja(_rejilla_lateral, Vector3(6, 6, i), Vector3(0.004, 12, 0.018), tenue)
	for j in range(1, 13):
		_caja(_rejilla_lateral, Vector3(6, j, 0), Vector3(0.004, 0.018, 40), tenue)
	_caja(_rejilla_lateral, Vector3(6, -0.012, 0), Vector3(0.004, 0.024, 40), base)

	_camara = Camera3D.new()
	_camara.near = 0.1
	_camara.far = 200.0
	_vista.add_child(_camara)


func _luz(desde: Vector3, energia: float, sombra: bool) -> void:
	var l := DirectionalLight3D.new()
	l.light_energy = energia
	l.shadow_enabled = sombra
	l.directional_shadow_max_distance = 60.0
	_vista.add_child(l)
	l.look_at_from_position(desde.normalized() * 10.0, Vector3.ZERO, Vector3.UP)


func _mate(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.metallic_specular = 0.0
	return m


func _plano(c: Color) -> StandardMaterial3D:
	var m := _mate(c)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _caja(padre: Node, p: Vector3, t: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	mi.mesh = b
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	padre.add_child(mi)


# --- posturas y medidas ---

func _poner(clip: String, frac: float) -> void:
	_actor.call("postura", clip, minf(frac, 0.999))
	_actor.call("_mirar_ojos")


func _punto(hueso: int) -> Vector3:
	return _sk.global_transform * _sk.get_bone_global_pose(hueso).origin


## Dónde están los huesos que dibujan al animal. Fuera «Body» (la raíz, a ras de suelo) y los «PoleTarget*» (guías de la IK, flotan 1 u por delante del morro).
func _huesos_del_cuerpo() -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in _sk.get_bone_count():
		var n := _sk.get_bone_name(i)
		if n != "Body" and not n.begins_with("PoleTarget"):
			r.append(_punto(i))
	return r


func _cabecera() -> String:
	var t := "CANOURO · gestos de combate. Unidades del mundo, actor a tamaño de combate (ALTO = %.3f u).\n" % float(_actor.get("ALTO"))
	t += "Ejes del animal: x = su izquierda, y = arriba, z = delante.\n"
	_sk.reset_bone_poses()
	t += "\nHUESOS (%d): índice · nombre · padre · posición en reposo (x, y, z)\n" % _sk.get_bone_count()
	for i in _sk.get_bone_count():
		var padre := _sk.get_bone_parent(i)
		var p := _punto(i)
		t += "%3d  %-22s  %-22s  (%.2f, %.2f, %.2f)\n" % [i, _sk.get_bone_name(i), "-" if padre < 0 else _sk.get_bone_name(padre), p.x, p.y, p.z]
	t += "\nCLIPS\ncadera = hueso «%s»; pata delantera = la más rápida de %s. Desplazamientos y avances respecto al primer instante del clip; @ = fracción del clip.\n" % [
		_sk.get_bone_name(_cadera()), ", ".join(_patas().map(func(i: int) -> String: return _sk.get_bone_name(i)))]
	return t


func _cadera() -> int:
	for n in ["Hips", "Pelvis", "Back", "Body"]:
		var i := _sk.find_bone(n)
		if i >= 0:
			return i
	return 0


func _patas() -> Array:
	var r: Array = []
	for i in _sk.get_bone_count():
		var n := _sk.get_bone_name(i)
		if n.begins_with("FrontLowerLeg") or n.begins_with("FF."):     # «FFB.*» son los pies traseros
			r.append(i)
	return r


func _medir(clip: String, nombre: String) -> String:
	var anim := _ap.get_animation(nombre)
	var largo := anim.length
	var n := maxi(1, roundi(largo * 30.0))
	var dt := largo / n
	var cadera := _cadera()
	var cabeza := _sk.find_bone("Head")
	var quijada := _sk.find_bone("Jaw")
	var patas := _patas()
	var reposo := _sk.get_bone_rest(quijada).basis.get_rotation_quaternion()
	var cad0 := Vector3.ZERO
	var cab0 := Vector3.ZERO
	var antes: Dictionary = {}
	var despl := 0.0
	var cad_min := INF
	var cad_max := -INF
	var cab_min := INF
	var cab_max := -INF
	var avance := -INF
	var boca := 0.0
	var boca_en := 0.0
	var v_cab := 0.0
	var v_cab_en := 0.0
	var v_pata := 0.0
	var v_pata_en := 0.0
	var pata_nombre := "-"
	for k in n + 1:
		_poner(clip, float(k) / n if k < n else 0.9999)
		var c := _punto(cadera)
		var h := _punto(cabeza)
		if k == 0:
			cad0 = c
			cab0 = h
		despl = maxf(despl, Vector2(c.x - cad0.x, c.z - cad0.z).length())
		cad_min = minf(cad_min, c.y)
		cad_max = maxf(cad_max, c.y)
		cab_min = minf(cab_min, h.y)
		cab_max = maxf(cab_max, h.y)
		avance = maxf(avance, h.z - cab0.z)
		var ang := rad_to_deg(reposo.angle_to(_sk.get_bone_pose_rotation(quijada).normalized()))
		if ang > boca:
			boca = ang
			boca_en = float(k) / n
		if k > 0:
			var v := h.distance_to(antes[cabeza]) / dt
			if v > v_cab:
				v_cab = v
				v_cab_en = (k - 0.5) / n
			for i: int in patas:
				var vp := _punto(i).distance_to(antes[i]) / dt
				if vp > v_pata:
					v_pata = vp
					v_pata_en = (k - 0.5) / n
					pata_nombre = _sk.get_bone_name(i)
		antes[cabeza] = h
		for i: int in patas:
			antes[i] = _punto(i)

	var faltan: PackedStringArray = []
	var con_pista: Dictionary = {}
	for p in anim.get_track_count():
		var ruta := anim.track_get_path(p)
		if ruta.get_subname_count() == 0:
			continue
		var hueso := String(ruta.get_subname(0))
		con_pista[hueso] = true
		if _sk.find_bone(hueso) < 0 and not faltan.has(hueso):
			faltan.append(hueso)
	var linea := "%s | %.2f s | cadera: despl %.2f, altura %.2f…%.2f | cabeza: altura %.2f…%.2f, avance %.2f | mandíbula %.0f° @%.2f | pico cabeza %.2f u/s @%.2f | pico pata %.2f u/s @%.2f (%s)" % [
		nombre, largo, despl, cad_min, cad_max, cab_min, cab_max, avance, boca, boca_en, v_cab, v_cab_en, v_pata, v_pata_en, pata_nombre]
	if not con_pista.has("Jaw"):
		linea += " | sin pista de Jaw"
	if not con_pista.has("Head"):
		linea += " | sin pista de Head"
	if not faltan.is_empty():
		linea += " | pistas de huesos que no existen: " + ", ".join(faltan)
	return linea + "\n"


# --- tiras ---

func _tira(clip: String, nombre: String) -> void:
	var puntos := PackedVector3Array()             # los huesos del cuerpo en los 10 instantes: el encuadre es fijo para todo el clip
	var cuando: Array = INSTANTES_DE.get(clip, range(INSTANTES).map(func(i: int) -> float: return float(i) / (INSTANTES - 1)))
	for k in INSTANTES:
		_poner(clip, cuando[k])
		puntos.append_array(_huesos_del_cuerpo())
	var caja := AABB(puntos[0], Vector3.ZERO)
	for p in puntos:
		caja = caja.expand(p)
	caja = caja.grow(MARGEN_CUERPO)
	if caja.position.y < 0.0:                      # bajo el suelo no hay nada que ver
		caja.size.y += caja.position.y
		caja.position.y = 0.0

	var hoja := Image.create(CELDA.x * INSTANTES, FRANJA + CELDA.y * 2, false, Image.FORMAT_RGB8)
	for fila in 2:
		if fila == 0:
			_camara_lateral(caja)
		else:
			_camara_juego(puntos)
		_rejilla_lateral.visible = fila == 0
		for k in INSTANTES:
			_poner(clip, cuando[k])
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var img := _vista.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			hoja.blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), Vector2i(k * CELDA.x, FRANJA + fila * CELDA.y))
	for k in INSTANTES:
		hoja.fill_rect(Rect2i(k * CELDA.x, 0, CELDA.x, FRANJA), Color(0.12, 0.12, 0.14) if k % 2 == 0 else Color(0.24, 0.22, 0.30))
		_cifra(hoja, k, Vector2i(k * CELDA.x + 8, 3))
		if k > 0:
			hoja.fill_rect(Rect2i(k * CELDA.x, FRANJA, 1, CELDA.y * 2), Color(0.1, 0.1, 0.1))
	hoja.fill_rect(Rect2i(0, FRANJA + CELDA.y, hoja.get_width(), 2), Color(0.1, 0.1, 0.1))
	var error := hoja.save_jpg("%s/%s.jpg" % [_salida, nombre.validate_filename()], 0.88)
	if error != OK:
		printerr("TIRAS: no se guardó ", nombre, " error ", error)


## Dos clips en la vista de juego con la misma cámara: fila de arriba `sano`, fila de abajo `cojo`.
func _compara(sano: String, cojo: String, fichero: String) -> void:
	_rejilla_lateral.visible = false
	var puntos := PackedVector3Array()
	for c: String in [sano, cojo]:
		for k in INSTANTES:
			_poner(c, float(k) / (INSTANTES - 1))
			puntos.append_array(_huesos_del_cuerpo())
	_camara_juego(puntos)
	var hoja := Image.create(CELDA.x * INSTANTES / 2, (FRANJA + CELDA.y * 2) * 2, false, Image.FORMAT_RGB8)
	# dos bloques de cinco instantes, para que cada celda se vea grande
	for bloque in 2:
		var y0 := bloque * (FRANJA + CELDA.y * 2)
		for j in INSTANTES / 2:
			var k := bloque * (INSTANTES / 2) + j
			hoja.fill_rect(Rect2i(j * CELDA.x, y0, CELDA.x, FRANJA), Color(0.12, 0.12, 0.14))
			_cifra(hoja, k, Vector2i(j * CELDA.x + 8, y0 + 3))
			for fila in 2:
				_poner(sano if fila == 0 else cojo, float(k) / (INSTANTES - 1))
				await process_frame
				await process_frame
				await RenderingServer.frame_post_draw
				var img := _vista.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				var en := Vector2i(j * CELDA.x, y0 + FRANJA + fila * CELDA.y)
				hoja.blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), en)
				hoja.fill_rect(Rect2i(en.x, en.y, 6, CELDA.y), Color(0.6, 0.6, 0.6) if fila == 0 else Color(0.25, 0.8, 0.35))
			hoja.fill_rect(Rect2i(j * CELDA.x, y0 + FRANJA + CELDA.y, CELDA.x, 3), Color(0.1, 0.1, 0.1))
	hoja.save_jpg("%s/%s.jpg" % [_salida, fichero], 0.9)
	print("TIRAS: ", fichero)


func _camara_lateral(caja: AABB) -> void:
	var centro := caja.get_center()
	var aspecto := float(CELDA.x) / CELDA.y
	_camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camara.size = maxf(caja.size.y, caja.size.z / aspecto) * 1.04
	_camara.look_at_from_position(centro + Vector3(-30, 0, 0), centro, Vector3.UP)


## Encuadre fijo y centrado: la distancia mínima (y el desplazamiento lateral y vertical) para que quepan todos los puntos, con lo que sobresale la piel.
func _camara_juego(puntos: PackedVector3Array) -> void:
	var el := deg_to_rad(ELEVACION)
	var az := deg_to_rad(ACIMUT)
	var hacia := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))    # del animal a la cámara
	_camara.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camara.fov = FOV
	_camara.look_at_from_position(hacia * 30.0, Vector3.ZERO, Vector3.UP)
	var eje := _camara.global_basis
	var tan_y := tan(deg_to_rad(FOV) * 0.5) * 0.95
	var tan_x := tan_y * CELDA.x / CELDA.y
	var der := -INF
	var izq := INF
	var alto := -INF
	var bajo := INF
	for p in puntos:
		var u := p.dot(eje.x)
		var v := p.dot(eje.y)
		var w := p.dot(eje.z)
		der = maxf(der, u + MARGEN_CUERPO + tan_x * w)
		izq = minf(izq, u - MARGEN_CUERPO - tan_x * w)
		alto = maxf(alto, v + MARGEN_CUERPO * 0.7 + tan_y * w)
		bajo = minf(bajo, v - MARGEN_CUERPO * 1.2 - tan_y * w)    # el hocico baja bastante más que el hueso de la cabeza
	var distancia := maxf((der - izq) / (2.0 * tan_x), (alto - bajo) / (2.0 * tan_y))
	var centro := eje.x * (der + izq) * 0.5 + eje.y * (alto + bajo) * 0.5
	_camara.position = centro + eje.z * distancia


# --- antes / después del pulido ---

## nombre: estado y clip, duración simulada (s), si es un gesto de una pasada, instantes (s), punto al que mira (local del animal) y estado previo de calentamiento.
const ESCENAS := {
	"GUARDIA": {"estado": "GUARDIA", "clip": "C01", "dur": 4.0, "gesto": false, "ver": [0.0, 0.3, 0.6, 1.0, 1.4, 1.9, 2.4, 2.9, 3.4, 3.9], "punto": Vector3(3.0, 0.8, 1.2), "antes": ["AVANCE", "C02"]},
	"ZARPAZO": {"estado": "ZARPAZO", "clip": "C03", "dur": 1.0377, "gesto": true, "ver": [0.0, 0.1, 0.19, 0.32, 0.45, 0.51, 0.551, 0.66, 0.8, 1.03], "punto": Vector3(0.0, 0.8, 3.0), "antes": ["GUARDIA", "C01"]},
	"FIJA": {"estado": "FIJA", "clip": "C13", "dur": 3.6, "gesto": true, "ver": [0.0, 0.8, 1.6, 2.4, 2.83, 3.0, 3.15, 3.3, 3.45, 3.58], "punto": Vector3(1.2, 0.3, 4.5), "antes": ["AMAGO", "C11"]},
	"FIJA_CARGA": {"estado": "FIJA_CARGA", "clip": "C20", "dur": 1.8, "gesto": true, "ver": [0.0, 0.2, 0.4, 0.6, 0.8, 1.0, 1.2, 1.35, 1.55, 1.78], "punto": Vector3(0.0, 0.8, 5.0), "antes": ["APUNTA", "C19"]},
	"RUGIDO": {"estado": "RUGIDO", "clip": "C12", "dur": 0.85, "gesto": true, "ver": [0.0, 0.1, 0.2, 0.3, 0.4, 0.48, 0.55, 0.65, 0.75, 0.84], "punto": Vector3(0.0, 0.8, 4.0), "antes": ["PATRULLA", "C10"]},
	"EXPUESTO": {"estado": "EXPUESTO", "clip": "C07", "dur": 3.2, "gesto": false, "ver": [0.0, 0.15, 0.3, 0.45, 0.75, 1.1, 1.5, 1.9, 2.5, 3.1], "punto": Vector3(2.0, 0.8, 2.0), "antes": ["SALTO", "C16"]},
	"GARRA": {"estado": "GARRA", "clip": "C15", "dur": 0.85, "gesto": true, "ver": [0.0, 0.05, 0.1, 0.17, 0.25, 0.34, 0.45, 0.57, 0.7, 0.84], "punto": Vector3(0.0, 0.8, 3.0), "antes": ["SALTO", "C14"]},
	"PATRULLA": {"estado": "PATRULLA", "clip": "C10", "dur": 1.7, "gesto": false, "ver": [0.0, 0.17, 0.34, 0.51, 0.68, 0.85, 1.02, 1.19, 1.36, 1.6], "punto": Vector3(3.0, 0.8, 0.5), "antes": ["RUGIDO", "C12"]},
}
const PASO_SIM := 1.0 / 60.0
var _pulido: SkeletonModifier3D
var _Pulido: GDScript
var _Actuacion: GDScript


func _despues(solo: PackedStringArray) -> void:
	_Pulido = load("res://presentacion/canouro_pulido.gd")
	_Actuacion = load("res://presentacion/canouro_actuacion.gd")
	var carpeta := SALIDA.get_base_dir() + "/despues"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(carpeta))
	_pulido = _Pulido.new()
	_pulido.call("montar", _sk, _actor.get("pj"), load("res://presentacion/canouro_acciones.res"))
	_sk.skeleton_updated.connect(func() -> void: _actor.call("_mirar_ojos"))       # los ojos, con la cabeza ya girada
	var muneco := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.16
	cilindro.bottom_radius = 0.2
	cilindro.height = 1.0
	muneco.mesh = cilindro
	muneco.material_override = _plano(Color(0.95, 0.78, 0.2))
	_vista.add_child(muneco)
	for nombre: String in ESCENAS:
		if not solo.is_empty() and not solo.has(nombre):
			continue
		var e: Dictionary = ESCENAS[nombre]
		muneco.position = Vector3(e.punto.x, 0.5, e.punto.z)
		muneco.visible = nombre in ["GUARDIA", "PATRULLA", "EXPUESTO", "ZARPAZO"]
		await _hoja_despues(carpeta + "/" + nombre + ".jpg", e)
		print("TIRAS: ", nombre)


## Simula el gesto hasta el segundo `hasta` (desde donde estaba) y deja la pose puesta.
func _simular(e: Dictionary, desde: float, hasta: float, pulir: bool) -> float:
	var t := desde
	while true:
		var paso := minf(PASO_SIM, hasta - t)
		t += maxf(paso, 0.0)
		_poner_escena(e, t, pulir)
		if pulir and paso > 0.0:
			_pulido.call("avanzar", paso)
		if t >= hasta - 0.00001:
			return t
	return t


func _poner_escena(e: Dictionary, t: float, pulir: bool) -> void:
	var clip: String = e.clip
	var nombre := String((_actor.get("_clips") as Dictionary)[clip])
	var id := clip.substr(1).to_int()
	var largo := _ap.get_animation(nombre).length
	var k := clampf(t / float(e.dur), 0.0, 1.0)
	var frac := fposmod(t / largo, 1.0)
	if e.gesto:
		frac = k
		if pulir and bool(_Pulido.get("RITMO")) and (_Actuacion.get("RITMOS") as Dictionary).has(id):
			frac = _Actuacion.call("ritmo_fraccion", id, k)
	_actor.call("postura", clip, minf(frac, 0.999))
	if pulir:
		_pulido.call("fijar", e.estado, {"clip": id, "k": k, "resta": float(e.dur) - t, "t_estado": t, "destino": "GARRA", "fase": 2,
			"punto": e.punto, "distancia": Vector2(e.punto.x, e.punto.z).length()})


## Deja el pulido como recién montado y lo calienta 1,5 s en el estado anterior, para que entre con historia.
func _calentar(e: Dictionary) -> void:
	seed(1)
	_pulido.free()
	_pulido = _Pulido.new()
	_pulido.call("montar", _sk, _actor.get("pj"), load("res://presentacion/canouro_acciones.res"))
	var previo := {"estado": e.antes[0], "clip": e.antes[1], "dur": 1.5, "gesto": false, "punto": e.punto}
	_simular(previo, 0.0, 1.5, true)


func _hoja_despues(ruta: String, e: Dictionary) -> void:
	var ver: Array = e.ver
	var puntos := PackedVector3Array()
	for t: float in ver:
		_poner_escena(e, t, false)
		puntos.append_array(_huesos_del_cuerpo())
	var caja := AABB(puntos[0], Vector3.ZERO)
	for p in puntos:
		caja = caja.expand(p)
	var cima := caja.end.y
	for p in puntos.duplicate():                   # sitio para la cola alzada, que el clip solo no tiene
		if p.z < -0.8 and p.y > cima - 0.9:
			puntos.append(p + Vector3.UP * 0.7)
			caja = caja.expand(p + Vector3.UP * 0.7)
	caja = caja.grow(MARGEN_CUERPO + 0.25)
	caja.size.y += minf(caja.position.y, 0.0)
	caja.position.y = maxf(caja.position.y, 0.0)

	var hoja := Image.create(CELDA.x * INSTANTES, FRANJA + CELDA.y * 5, false, Image.FORMAT_RGB8)
	for fila in 5:
		var pulir := fila == 1 or fila >= 3
		_Pulido.set("ACTIVO", pulir)
		if pulir:
			_calentar(e)
		if fila < 2:
			_camara_lateral(caja)
		elif fila < 4:
			_camara_juego(puntos)
		else:
			_camara_arriba(caja)
		_rejilla_lateral.visible = fila < 2
		var t := 0.0
		for k in INSTANTES:
			if pulir:
				t = _simular(e, t, ver[k], true)
			else:
				_poner_escena(e, ver[k], false)
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var img := _vista.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			var en := Vector2i(k * CELDA.x, FRANJA + fila * CELDA.y)
			hoja.blit_rect(img, Rect2i(Vector2i.ZERO, CELDA), en)
			if k == 0:
				hoja.fill_rect(Rect2i(en, Vector2i(10, CELDA.y)), Color(0.2, 0.85, 0.3) if pulir else Color(0.75, 0.75, 0.75))
	for k in INSTANTES:
		hoja.fill_rect(Rect2i(k * CELDA.x, 0, CELDA.x, FRANJA), Color(0.12, 0.12, 0.14) if k % 2 == 0 else Color(0.24, 0.22, 0.30))
		_cifra(hoja, k, Vector2i(k * CELDA.x + 8, 3))
		if k > 0:
			hoja.fill_rect(Rect2i(k * CELDA.x, FRANJA, 1, CELDA.y * 5), Color(0.1, 0.1, 0.1))
	for fila in range(1, 5):
		hoja.fill_rect(Rect2i(0, FRANJA + CELDA.y * fila, hoja.get_width(), 2), Color(0.1, 0.1, 0.1))
	_Pulido.set("ACTIVO", true)
	hoja.save_jpg(ruta, 0.88)


## Desde arriba, mirando hacia la derecha (su izquierda, arriba).
func _camara_arriba(caja: AABB) -> void:
	var centro := caja.get_center()
	_camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camara.size = maxf(caja.size.x, caja.size.z * CELDA.y / CELDA.x) * 1.04
	_camara.look_at_from_position(centro + Vector3(0, 30, 0), centro, Vector3.RIGHT)


## Cifra 0…9 en 3×5 puntos.
func _cifra(hoja: Image, cifra: int, origen: Vector2i) -> void:
	const FORMAS := ["111101101101111", "010110010010111", "111001111100111", "111001111001111", "101101111001001",
		"111100111001111", "111100111101111", "111001001001001", "111101111101111", "111101111001111"]
	for i in 15:
		if FORMAS[cifra][i] == "1":
			@warning_ignore("integer_division")
			hoja.fill_rect(Rect2i(origen + Vector2i(i % 3, i / 3) * 3, Vector2i(3, 3)), Color.WHITE)
