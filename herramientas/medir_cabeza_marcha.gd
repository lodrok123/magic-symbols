extends "res://herramientas/escenario_base.gd"
## 15/12/2026 · MIDE EL CABECEO (Pablo: «hay cabeceos poco naturales»): con el Jugador3D real y las teclas reales hace una secuencia de maniobras y apunta,
## fotograma a fotograma, cómo está la CABEZA vista desde el cuerpo: inclinación adelante/atrás (cabeceo), de lado (ladeo) y giro, en grados, y el clip que suena.
## Resume por maniobra el recorrido de cada ángulo y lo más que cambia en un fotograma, al lado de lo que hace andando y corriendo en régimen.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_cabeza_marcha.gd [-- serie]
## Con «serie» imprime además la serie entera (f;maniobra;clip;cabeceo;ladeo;giro;tronco_cabeceo).

const RUTA: String = "res://escenas/PruebaBosque.tscn"
const DT: float = 1.0 / 30.0
var _casilla: Vector2i = Vector2i.ZERO
var _sk: Skeleton3D = null
var _cabeza: int = -1
var _tronco: int = -1
var _serie: bool = false
var _f: int = 0


func _escenario() -> void:
	Misiones.nuevo()
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	if maqueta == null or jugador == null:
		return
	_serie = OS.get_cmdline_user_args().has("serie")
	jugador.set_process(false)
	_casilla = celda_jugador()
	_sk = _pj().find_children("*", "Skeleton3D", true, false)[0]
	_cabeza = _sk.find_bone("mixamorig_Head")
	_tronco = _sk.find_bone("mixamorig_Spine2")
	# [nombre, [[fotogramas, [adelante, atrás, izquierda, derecha, correr]], …], fotogramas de preparación que no se miden]
	var A := [true, false, false, false, false]
	var AC := [true, false, false, false, true]
	var N := [false, false, false, false, false]
	var maniobras: Array = [
		["quieta", [[40, N]], 0],
		["andar_regimen", [[40, A], [40, A]], 1],
		["correr_regimen", [[40, AC], [40, AC]], 1],
		["arrancar_andar", [[10, N], [40, A]], 0],
		["frenar_andar", [[40, A], [45, N]], 1],
		["arrancar_correr", [[10, N], [40, AC]], 0],
		["frenar_correr", [[40, AC], [45, N]], 1],
		["vuelta_andar", [[40, A], [50, [false, true, false, false, false]]], 1],
		["vuelta_correr", [[40, AC], [45, [false, true, false, false, true]]], 1],
		["esquina_andar", [[40, A], [40, [false, false, false, true, false]]], 1],
		["esquina_correr", [[40, AC], [40, [false, false, false, true, true]]], 1],
		["andar_a_correr", [[40, A], [40, AC]], 1],
		["correr_a_andar", [[40, AC], [40, A]], 1],
		["parada_atras_andar", [[10, N], [40, [false, true, false, false, false]]], 0],
		["parada_atras_correr", [[10, N], [40, [false, true, false, false, true]]], 0],
		["parada_lado_andar", [[10, N], [40, [false, false, false, true, false]]], 0],
		["parada_lado_izq_correr", [[10, N], [40, [false, false, true, false, true]]], 0],
		["toques_cortos", [[6, A], [8, N], [6, A], [8, N], [6, A], [20, N]], 0],
	]
	print("maniobra;cabeceo_min;cabeceo_max;ladeo_min;ladeo_max;giro_min;giro_max;cambio_max_grados_por_fotograma;en_fotograma;clip;clips")
	for man in maniobras:
		await _preparar()
		var r: Dictionary = {"c": [999.0, -999.0], "l": [999.0, -999.0], "g": [999.0, -999.0], "cambio": 0.0, "f": -1, "clip": "", "clips": []}
		var antes: Vector3 = Vector3.INF
		_f = 0
		var n_tramo: int = 0
		for tramo in man[1]:
			var t: Array = tramo[1]
			_teclas(t[0], t[1], t[2], t[3], t[4])
			for i in int(tramo[0]):
				await _fotograma()
				var a: Vector3 = _angulos(_cabeza)
				if n_tramo >= int(man[2]):
					r["c"] = [minf(r["c"][0], a.x), maxf(r["c"][1], a.x)]
					r["l"] = [minf(r["l"][0], a.y), maxf(r["l"][1], a.y)]
					r["g"] = [minf(r["g"][0], a.z), maxf(r["g"][1], a.z)]
					if antes != Vector3.INF:
						var d: float = maxf(absf(a.x - antes.x), maxf(absf(a.y - antes.y), absf(a.z - antes.z)))
						if d > float(r["cambio"]):
							r["cambio"] = d
							r["f"] = _f
							r["clip"] = _pj().animacion_actual
					if not (r["clips"] as Array).has(_pj().animacion_actual):
						(r["clips"] as Array).append(_pj().animacion_actual)
					antes = a
				if OS.get_cmdline_user_args().has("rumbo") and String(man[0]).begins_with("parada"):
					print("R;%d;%s;%s;rumbo %.0f;v %.2f;pos %.2f %.2f;incl %.1f" % [_f, man[0], _pj().animacion_actual, rad_to_deg(_pj().rumbo()), (jugador.vel_suelo as Vector3).length(), jugador.position.x, jugador.position.z, rad_to_deg(_pj()._modelo.rotation.z)])
				if _serie:
					print("S;%d;%s;%s;%.1f;%.1f;%.1f;%.1f" % [_f, man[0], _pj().animacion_actual, a.x, a.y, a.z, _angulos(_tronco).x])
				_f += 1
			n_tramo += 1
		print("%s;%.1f;%.1f;%.1f;%.1f;%.1f;%.1f;%.1f;%d;%s;%s" % [man[0], r["c"][0], r["c"][1], r["l"][0], r["l"][1], r["g"][0], r["g"][1], float(r["cambio"]), int(r["f"]), r["clip"], " > ".join(PackedStringArray(r["clips"]))])
	_teclas(false, false, false, false, false)


## Ángulos de un hueso visto desde el cuerpo, en grados: x = cabeceo (+ = hacia delante), y = ladeo (+ = hacia su izquierda, +X), z = giro (+ = hacia +X).
func _angulos(hueso: int) -> Vector3:
	var b: Basis = (_pj().global_transform.affine_inverse() * _sk.global_transform * _sk.get_bone_global_pose(hueso)).basis.orthonormalized()
	var arriba: Vector3 = b.y
	var frente: Vector3 = b.z
	return Vector3(rad_to_deg(atan2(arriba.z, arriba.y)), rad_to_deg(atan2(arriba.x, arriba.y)), rad_to_deg(atan2(frente.x, frente.z)))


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


func _preparar() -> void:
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
	for i in 30:
		await _fotograma()
