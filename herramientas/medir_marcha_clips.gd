extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · MIDE LOS CLIPS DE MARCHA EN EL JUEGO (frenadas, medias vueltas y arranques): sobre la escena real del Bosque (la sala de magia, despejada), con el Jugador3D real y las
## teclas reales, hace cada maniobra dos veces (clips de marcha encendidos y apagados) y mide, fotograma a fotograma:
##   · SALTO DE POSTURA: lo más que se mueve un hueso (cadera, cabeza, manos, pies) de un fotograma al siguiente, visto desde el cuerpo (sin contar que el
##     cuerpo gire o avance). Se compara con lo más que se mueve andando o corriendo normal: un tirón es un salto bastante mayor que ese.
##   · GIRO: lo más que gira el cuerpo en un fotograma (°).
##   · RESBALÓN: lo que se desliza por el suelo el pie apoyado (el más bajo) a lo largo de la maniobra (u).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_marcha_clips.gd
## Con ventana (sin --headless) guarda además los fotogramas en output/revision_anim/marcha/<maniobra>_<con|sin>/ para montarlos en GIF.

const RUTA_B02: String = "res://escenas/PruebaBosque.tscn"
var _casilla: Vector2i = Vector2i.ZERO      ## donde empieza cada maniobra: la casilla en la que nace la jugadora
const DT: float = 1.0 / 30.0
const HUESOS: PackedStringArray = ["Hips", "Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot"]
const TIRON: float = 1.6                     ## un salto de postura de más de esto × el máximo de la marcha normal cuenta como tirón

var _sk: Skeleton3D = null
var _idx: Array = []
var _fotos: bool = false
var _dir: String = ""
var _n_foto: int = 0
var _cam: Camera3D = null                    ## cámara propia de las fotos: baja y cerca, por debajo de las copas (la del juego la tapa el dosel)
var _ref: Dictionary = {}                    ## salto máximo de la marcha normal: {"andar": u, "correr": u}


func _escenario() -> void:
	Misiones.nuevo()
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_B02, true)
	if maqueta == null or jugador == null:
		return
	jugador.set_process(false)
	_casilla = celda_jugador()
	_fotos = DisplayServer.get_name() != "headless"
	if _fotos:
		_cam = Camera3D.new()
		_cam.fov = 40.0
		root.add_child(_cam)
	_sk = _pj().find_children("*", "Skeleton3D", true, false)[0]
	for h in HUESOS:
		_idx.append(_sk.find_bone("mixamorig_" + h))
	# Referencia: lo que se mueven los huesos andando y corriendo en régimen.
	Pj3D.clips_marcha = false
	for modo in ["andar", "correr"]:
		await _a_la_pradera()
		_teclas(true, false, false, false, modo == "correr")
		for i in 30:
			await _fotograma()
		var m: Dictionary = await _medir(30, "")
		_ref[modo] = float(m["salto"])
		print("REFERENCIA %s: salto de postura máximo %.3f u por fotograma" % [modo, float(m["salto"])])
	var maniobras: Array = [
		["frenar_andar", "andar", [[36, [true, false, false, false, false]], [36, [false, false, false, false, false]]]],
		["frenar_correr", "correr", [[36, [true, false, false, false, true]], [36, [false, false, false, false, false]]]],
		["vuelta_andar", "andar", [[30, [true, false, false, false, false]], [45, [false, true, false, false, false]]]],
		["vuelta_correr", "correr", [[30, [true, false, false, false, true]], [36, [false, true, false, false, true]]]],
		["arrancar_andar", "andar", [[10, [false, false, false, false, false]], [36, [true, false, false, false, false]]]],
		["arrancar_correr", "correr", [[10, [false, false, false, false, false]], [36, [true, false, false, false, true]]]],
		# 15/12: giro en parado (quieta, pulsa hacia atrás en diagonal: un lado y el otro, que es el clip espejado) y arranque hacia un lado.
		["pivote_izq", "andar", [[10, [false, false, false, false, false]], [30, [false, true, true, false, false]]]],
		["pivote_der", "andar", [[10, [false, false, false, false, false]], [30, [false, true, false, true, false]]]],
		["arrancar_lado", "correr", [[10, [false, false, false, false, false]], [30, [false, false, false, true, true]]]],
	]
	print("maniobra;clips;salto_max_u;veces_la_marcha;en_fotograma;clip_en_ese_fotograma;giro_max_grados;resbalon_u;clips_que_sonaron")
	for man in maniobras:
		for con in [true, false]:
			Pj3D.clips_marcha = con
			await _a_la_pradera()
			_dir = ProjectSettings.globalize_path("res://output/revision_anim/marcha/%s_%s" % [man[0], "con" if con else "sin"])
			_n_foto = 0
			if _fotos:
				DirAccess.make_dir_recursive_absolute(_dir)
				for viejo in DirAccess.get_files_at(_dir):
					DirAccess.remove_absolute(_dir.path_join(viejo))
			var tot: Dictionary = {"salto": 0.0, "f": -1, "clip": "", "giro": 0.0, "resbalon": 0.0, "clips": []}
			var base: int = 0
			for tramo in man[2]:
				var t: Array = tramo[1]
				_teclas(t[0], t[1], t[2], t[3], t[4])
				var m: Dictionary = await _medir(int(tramo[0]), _dir if _fotos else "")
				if float(m["salto"]) > float(tot["salto"]):
					tot["salto"] = m["salto"]
					tot["f"] = base + int(m["f"])
					tot["clip"] = m["clip"]
				tot["giro"] = maxf(float(tot["giro"]), float(m["giro"]))
				tot["resbalon"] = float(tot["resbalon"]) + float(m["resbalon"])
				for c in m["clips"]:
					if not (tot["clips"] as Array).has(c):
						(tot["clips"] as Array).append(c)
				base += int(tramo[0])
			var veces: float = float(tot["salto"]) / maxf(float(_ref[man[1]]), 0.0001)
			print("%s;%s;%.3f;%.2f;%d;%s;%.0f;%.2f;%s" % [man[0], "con" if con else "sin", float(tot["salto"]), veces, int(tot["f"]), tot["clip"], float(tot["giro"]), float(tot["resbalon"]), " > ".join(PackedStringArray(tot["clips"]))])
			if con and String(man[0]).begins_with("vuelta") and Jugador3D.MARCHA_VUELTA_CURVA:
				_ok("%s: en curva, sin clip de vuelta" % man[0], not (tot["clips"] as Array).has("marcha_" + String(man[0])), " > ".join(PackedStringArray(tot["clips"])))
				_ok("%s: sin tirón de postura (%.2f veces la marcha normal, tope %.1f)" % [man[0], veces, TIRON], veces <= TIRON, "fotograma %d, clip %s" % [int(tot["f"]), tot["clip"]])
			elif con and (String(man[0]).begins_with("pivote") or String(man[0]) == "arrancar_lado"):
				var esperado: String = "marcha_vuelta_parada" if String(man[0]).begins_with("pivote") else "marcha_arrancar_correr"
				_ok("%s: suena %s" % [man[0], esperado], " ".join(PackedStringArray(tot["clips"])).contains(esperado), " > ".join(PackedStringArray(tot["clips"])))
				_ok("%s: sin tirón de postura (%.2f veces la marcha normal, tope %.1f)" % [man[0], veces, TIRON], veces <= TIRON, "fotograma %d, clip %s" % [int(tot["f"]), tot["clip"]])
			elif con:
				_ok("%s: suena su clip de marcha" % man[0], (tot["clips"] as Array).has("marcha_" + String(man[0])), " > ".join(PackedStringArray(tot["clips"])))
				_ok("%s: sin tirón de postura (%.2f veces la marcha normal, tope %.1f)" % [man[0], veces, TIRON], veces <= TIRON, "fotograma %d, clip %s" % [int(tot["f"]), tot["clip"]])
	Pj3D.clips_marcha = true
	_teclas(false, false, false, false, false)


## Avanza `n` fotogramas midiendo. Devuelve {salto, f, clip, giro, resbalon, clips}.
func _medir(n: int, dir_fotos: String) -> Dictionary:
	var r: Dictionary = {"salto": 0.0, "f": -1, "clip": "", "giro": 0.0, "resbalon": 0.0, "clips": []}
	var antes: Array = _postura()
	var yaw: float = _pj().rotation.y
	var pies: Array = _pies_mundo()
	for i in n:
		await _fotograma()
		var ahora: Array = _postura()
		for k in ahora.size():
			var d: float = (ahora[k] as Vector3).distance_to(antes[k])
			if d > float(r["salto"]):
				r["salto"] = d
				r["f"] = i
				r["clip"] = _pj().animacion_actual
		antes = ahora
		r["giro"] = maxf(float(r["giro"]), absf(rad_to_deg(angle_difference(yaw, _pj().rotation.y))))
		yaw = _pj().rotation.y
		var p: Array = _pies_mundo()
		var bajo: int = 0 if (p[0] as Vector3).y <= (p[1] as Vector3).y else 1
		var bajo_antes: int = 0 if (pies[0] as Vector3).y <= (pies[1] as Vector3).y else 1
		if bajo == bajo_antes:
			r["resbalon"] = float(r["resbalon"]) + Vector2((p[bajo] as Vector3).x - (pies[bajo] as Vector3).x, (p[bajo] as Vector3).z - (pies[bajo] as Vector3).z).length()
		pies = p
		if not (r["clips"] as Array).has(_pj().animacion_actual):
			(r["clips"] as Array).append(_pj().animacion_actual)
		if dir_fotos != "":
			var foco: Vector3 = jugador.position + Vector3(0, 0.45, 0)
			_cam.look_at_from_position(foco + Vector3(1.6, 1.6, 2.4), foco)
			_cam.make_current()
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png(dir_fotos.path_join("%03d.png" % _n_foto))
			_n_foto += 1
	return r


## Los huesos medidos, vistos desde el cuerpo (sin su rumbo ni su posición).
func _postura() -> Array:
	var inv: Transform3D = _pj().global_transform.affine_inverse()
	var r: Array = []
	for i in _idx:
		r.append(inv * (_sk.global_transform * _sk.get_bone_global_pose(i).origin))
	return r


func _pies_mundo() -> Array:
	return [_sk.global_transform * _sk.get_bone_global_pose(_idx[4]).origin, _sk.global_transform * _sk.get_bone_global_pose(_idx[5]).origin]


func _teclas(adel: bool, atras: bool, izq: bool, der: bool, corre: bool) -> void:
	for par in [["mover_adelante", adel], ["mover_atras", atras], ["mover_izquierda", izq], ["mover_derecha", der], ["correr", corre]]:
		if bool(par[1]):
			Input.action_press(String(par[0]))
		else:
			Input.action_release(String(par[0]))


func _fotograma() -> void:
	jugador._process(DT)
	await process_frame


func _pj() -> Pj3D:
	return jugador.get("pj") as Pj3D


func _a_la_pradera() -> void:
	_teclas(false, false, false, false, false)
	# Que todas las maniobras empiecen mirando al frente (la anterior puede haberla dejado de espaldas).
	_teclas(true, false, false, false, false)
	for i in 20:
		await _fotograma()
	_teclas(false, false, false, false, false)
	for i in 20:
		await _fotograma()
	colocar_jugador(_casilla)
	jugador.vel_suelo = Vector3.ZERO
	jugador.vel_marcha = -1.0
	jugador.corre_real = false
	jugador.corriendo = false
	jugador._vel_hielo = Vector3.ZERO
	jugador.en_suelo = true
	jugador.vy = 0.0
	jugador._t_roll = 0.0
	jugador._marcha_tipo = ""
	jugador._v_reciente = 0.0
	jugador._mov_antes = Vector3.ZERO
	jugador._dir_marcha = Vector3.ZERO
	for i in 12:
		await _fotograma()
