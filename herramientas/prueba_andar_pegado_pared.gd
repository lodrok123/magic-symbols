extends "res://herramientas/escenario_base.gd"
## ANDAR PEGADA A UNA PARED (28/11, Pablo: «tiembla la pantalla y me desplaza» en PruebaPtNuevos1, estilo cueva con paredes del kit).
## Carga el nivel real con la jugadora real, la hace andar por la sala (campo abierto), a lo largo de las cuatro paredes y empujando contra ellas, y mide POR FOTOGRAMA:
## la posición (x, y, z), `en_suelo` y la cámara. Lo que no debe pasar al andar pegada a una pared:
##   · paradas con la tecla pulsada (fotogramas con paso casi 0 mientras la tecla sigue y NO se está topando de frente),
##   · cambios de altura (`y` de los pies) y saltos de la cámara en vertical,
##   · saltos bruscos de posición (un paso mucho mayor que el normal).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_andar_pegado_pared.gd -- [nivel=PtNuevos1] [csv=1]
## Con `csv=1` vuelca las series fotograma a fotograma (para mirarlas aparte).

const RUTA_NIVEL: String = "res://escenas/PruebaPtNuevos1.tscn"

var _csv: bool = false
var _series: Dictionary = {}     ## nombre de tramo → Array de [x, y, z, en_suelo, cam_x, cam_y, cam_z, foco_y]


func _escenario() -> void:
	# 15/12: sin el giro en parado ni el arranque girando: aquí se mide que la cámara siga a la jugadora mientras anda pegada a la pared, y con ellos
	# los dos primeros fotogramas del arranque son de giro, sin avanzar (la cámara, con razón, no se mueve).
	Jugador3D.MARCHA_GIRO_PARADO = false
	var ruta: String = RUTA_NIVEL
	for a in OS.get_cmdline_user_args():
		if a == "csv=1":
			_csv = true
		elif a.begins_with("escena="):
			ruta = a.substr(7)
	Misiones.nuevo()
	Flags.nuevo()
	Estado.nuevo()
	await cargar(ruta, false)
	if maqueta == null or jugador == null:
		return
	jugador.set_process(true)
	var giro: float = float(jugador.call("_giro_camara"))
	print("giro de cámara: %.1f · cámara por sala: %s" % [giro, str(maqueta.get("camara_por_sala"))])
	if _csv:
		var cuenta: Dictionary = {}
		_contar(maqueta, cuenta)
		print("NODOS ", str(cuenta))
	var cam: Camera3D = maqueta.get("_camara") as Camera3D
	_ok("0 hay cámara y el giro es 0 (las teclas son de pantalla = mundo)", cam != null and absf(giro) < 0.01, "giro %.1f" % giro)

	# Tramos: [nombre, casilla de salida, teclas, fotogramas, ¿termina topando de frente?, ¿se exige que la cámara la siga? (por defecto sí)]
	# Sala 1 del PtNuevos1: columnas 6..18, filas 3..9 (paredes en fila 2 y 10, columnas 5 y 19).
	var tramos: Array = [
		["campo_este", Vector2i(8, 6), ["mover_derecha"], 60, false],
		["campo_norte", Vector2i(12, 8), ["mover_adelante"], 30, false],
		["pared_norte_a_lo_largo_E", Vector2i(7, 3), ["mover_derecha"], 120, false],
		["pared_norte_a_lo_largo_O", Vector2i(17, 3), ["mover_izquierda"], 120, false],
		["pared_sur_a_lo_largo_E", Vector2i(7, 9), ["mover_derecha"], 120, false],
		["pared_oeste_a_lo_largo_N", Vector2i(6, 9), ["mover_adelante"], 60, false, false],
		["pared_este_a_lo_largo_S", Vector2i(18, 3), ["mover_atras"], 60, false, false],
		["empujando_pared_este", Vector2i(14, 6), ["mover_derecha"], 90, true],
		["empujando_pared_norte", Vector2i(12, 6), ["mover_adelante"], 90, true],
		["diagonal_pared_norte", Vector2i(8, 5), ["mover_derecha", "mover_adelante"], 120, true],
		["diagonal_pared_este", Vector2i(14, 8), ["mover_derecha", "mover_adelante"], 120, true],
	]
	var paso_normal: float = 0.0
	for t in tramos:
		await _tramo(String(t[0]), t[1] as Vector2i, t[2] as Array, int(t[3]), cam)
		var s: Dictionary = _resumen(String(t[0]), bool(t[4]))
		if String(t[0]) == "campo_este":
			paso_normal = float(s["paso_mediano"])
		_evaluar(String(t[0]), s, paso_normal, bool(t[4]), (t as Array).size() < 6 or bool(t[5]))
	print("COMPROBACIONES: %d" % _comprobaciones)


var _comprobaciones: int = 0


func _contar(n: Node, c: Dictionary) -> void:
	var s: Variant = n.get_script()
	var clave: String = (s as Script).resource_path.get_file() if s is Script else n.get_class()
	c[clave] = int(c.get(clave, 0)) + 1
	for h in n.get_children():
		_contar(h, c)


func _okc(nombre: String, bien: bool, info: String = "") -> void:
	_comprobaciones += 1
	_ok(nombre, bien, info)


## Suelta las teclas, coloca a la jugadora, la deja asentarse y registra `n` fotogramas con las teclas pulsadas.
func _tramo(nombre: String, c: Vector2i, teclas: Array, n: int, cam: Camera3D) -> void:
	for a in ["mover_derecha", "mover_izquierda", "mover_adelante", "mover_atras"]:
		Input.action_release(a)
	maqueta.call("ir_a", c)
	jugador.set("vel_suelo", Vector3.ZERO)
	await avanzar(20)
	var serie: Array = []
	for t in teclas:
		Input.action_press(String(t))
	for _i in range(n):
		await process_frame
		var p: Vector3 = jugador.position
		if _csv:
			var e: Array = []
			for k in ["bloqueado", "_t_golpe", "_t_beber", "_lanzando", "_t_gesto", "_t_pegar", "_t_enraizada", "_t_roll", "_acoplada", "vel_suelo", "_empuje"]:
				e.append("%s=%s" % [k, str(jugador.get(k))])
			e.append("ts=%s hs=%s" % [str(Engine.time_scale), str(jugador.get("_t_hitstop"))])
			print("DBG %s %d paused=%s pressed=%s velo=%s carga=%s %s" % [nombre, serie.size(), str(paused), str(Input.is_action_pressed(String(teclas[0]))), str(maqueta.get("_velo") != null), str(jugador.get("carga")), " ".join(e)])
		serie.append([p.x, p.y, p.z, 1 if bool(jugador.get("en_suelo")) else 0, cam.global_position.x, cam.global_position.y, cam.global_position.z, (maqueta.get("_foco") as Vector3).y])
	for t in teclas:
		Input.action_release(String(t))
	_series[nombre] = serie
	if _csv:
		print("CSV %s" % nombre)
		for k in range(serie.size()):
			var f: Array = serie[k]
			print("CSV %d %.4f %.4f %.4f %d %.4f %.4f %.4f" % [k, f[0], f[1], f[2], f[3], f[4], f[5], f[6]])


## Medidas del tramo. `paso` = desplazamiento horizontal de la jugadora por fotograma; `cam` = el de la cámara (proyectado, no se pide nada a su altura).
func _resumen(nombre: String, topa: bool) -> Dictionary:
	var s: Array = _series[nombre]
	var pasos: Array = []
	var pasos_cam: Array = []
	var dys: Array = []
	var dcam_y: float = 0.0
	var max_y: float = -1e9
	var min_y: float = 1e9
	for k in range(1, s.size()):
		var a: Array = s[k - 1]
		var b: Array = s[k]
		pasos.append(Vector2(b[0] - a[0], b[2] - a[2]).length())
		pasos_cam.append(Vector2(b[4] - a[4], b[6] - a[6]).length())
		dys.append(absf(b[1] - a[1]))
		dcam_y = maxf(dcam_y, absf(b[5] - a[5]))
	for f in s:
		max_y = maxf(max_y, f[1])
		min_y = minf(min_y, f[1])
	var orden: Array = pasos.duplicate()
	orden.sort()
	var med: float = float(orden[orden.size() / 2])
	var paradas: int = 0
	var saltos: int = 0
	var cambios_y: int = 0
	var primeros: int = 8                # los primeros fotogramas son la aceleración
	for k in range(pasos.size()):
		if k >= primeros and float(pasos[k]) < 0.5 * med and not topa:
			paradas += 1
		if float(pasos[k]) > 2.0 * maxf(med, 0.001) and k >= 1:
			saltos += 1
		if float(dys[k]) > 0.005:
			cambios_y += 1
	var bajos_cam: int = 0
	for k in range(primeros, pasos_cam.size()):
		if float(pasos_cam[k]) < 0.5 * med and float(pasos[k]) >= 0.5 * med:
			bajos_cam += 1
	var res: Dictionary = {"paso_mediano": med, "paradas": paradas, "saltos": saltos, "cambios_y": cambios_y, "rango_y": max_y - min_y, "max_dy": (dys.max() if not dys.is_empty() else 0.0), "cam_y_max": dcam_y,
		"paso_max": (pasos.max() if not pasos.is_empty() else 0.0), "cam_parada": bajos_cam, "recorrido": Vector2(float((s[s.size() - 1] as Array)[0]) - float((s[0] as Array)[0]), float((s[s.size() - 1] as Array)[2]) - float((s[0] as Array)[2])).length()}
	print("TRAMO %-28s paso_med=%.4f paso_max=%.4f paradas=%d saltos=%d cambios_y=%d rango_y=%.4f max_dy=%.4f cam_y_max=%.4f cam_parada=%d recorrido=%.2f" % [nombre, med, float(res["paso_max"]), paradas, saltos, cambios_y, float(res["rango_y"]), float(res["max_dy"]), dcam_y, bajos_cam, float(res["recorrido"])])
	return res


func _evaluar(nombre: String, s: Dictionary, paso_normal: float, topa: bool, cam_sigue: bool = true) -> void:
	_okc("%s: la jugadora avanza" % nombre, float(s["recorrido"]) > 0.5, "%.2f u" % float(s["recorrido"]))
	_okc("%s: sin cambios de altura" % nombre, float(s["rango_y"]) < 0.01 and int(s["cambios_y"]) == 0, "rango y %.4f, %d cambios" % [float(s["rango_y"]), int(s["cambios_y"])])
	_okc("%s: sin saltos de posición" % nombre, int(s["saltos"]) == 0, "%d saltos, paso máx %.4f" % [int(s["saltos"]), float(s["paso_max"])])
	_okc("%s: la cámara no sube ni baja" % nombre, float(s["cam_y_max"]) < 0.01, "máx %.4f" % float(s["cam_y_max"]))
	if not topa:
		_okc("%s: sin paradas con la tecla pulsada" % nombre, int(s["paradas"]) == 0, "%d paradas" % int(s["paradas"]))
		if cam_sigue:      # andando a lo largo del eje Z de esta sala, la cámara por sala (`camara_por_sala`) ya está en su tope y se queda quieta A PROPÓSITO
			_okc("%s: la cámara no se para si ella anda" % nombre, int(s["cam_parada"]) == 0, "%d fotogramas" % int(s["cam_parada"]))
		if paso_normal > 0.0:
			_okc("%s: va casi tan deprisa como en campo abierto" % nombre, float(s["paso_mediano"]) >= 0.9 * paso_normal, "%.4f vs %.4f" % [float(s["paso_mediano"]), paso_normal])
