extends "res://herramientas/escenario_base.gd"
## PERFIL DE CPU DE LOS SCRIPTS (7/12/2026). Cuánto cuesta por fotograma el `_process` / `_physics_process` de cada script de una escena, medido
## sin ventana y sin tocar lo que hace el juego. Reutilizable: sirve para cualquier escena de `escenas/`.
##
##   godot --headless --path . --script res://herramientas/perfil_cpu_scripts.gd -- <escena.tscn> [fotogramas=300] [desglose=si|no]
##
## Qué hace:
##   1 · BASE: carga la escena (`escenario_base.cargar`), deja que se asiente y mide la media de Performance.TIME_PROCESS / TIME_PHYSICS_PROCESS.
##       OJO (26/12/2026): el motor pone en esos monitores el PEOR fotograma de cada segundo, no la media: en el Bosque 01 marcan 25 ms cuando el árbol tarda 2,8.
##       No sirven para saber cuánto cuesta un fotograma. Para eso, herramientas/medir_reparto_fotograma.gd (reloj propio).
##   2 · POR SCRIPT: a cada nodo con script que procesa le APAGA el proceso del motor y lo llama la herramienta, una vez por fotograma (en la señal
##       `process_frame` / `physics_frame` del árbol, justo antes de que el motor procese los nodos), con el mismo delta, y cronometra la llamada
##       (Time.get_ticks_usec). Cada nodo sigue avanzando UNA vez por fotograma, como jugando: lo único que cambia es el orden respecto a los demás.
##       Limitación: si un nodo se apaga a sí mismo (`set_process(false)`) la herramienta no lo ve y lo sigue llamando; si se vuelve a encender, se le
##       apaga otra vez (y se cuenta en «reencendidos»). Los nodos que aparecen después del arranque (hechizos, botín) no se miden.
##       Salida: ms por fotograma de cada script (suma de todas sus copias), copias y µs por copia, ordenado de más caro a más barato.
##   3 · DESGLOSE (si no se pide `desglose=no`): para los scripts que se sabe que pesan, cronometra sus piezas por separado llamándolas a mano
##       (mejor de 5 tandas). Ojo: llamarlas a mano avanza su estado; sirve para saber DÓNDE está el coste, no como cifra del juego.
##
## Las cifras dependen de la máquina y de lo que haga en paralelo: comparar antes/después en la misma máquina y con el mismo número de fotogramas.

const RUTA_COMBATE: String = "res://enemigos/combate_3d.gd"

## Nodo → [script, procesa, procesa_fisica]
var _medidos: Array = []
## script → {"proc": µs acumulados, "fis": µs, "n": copias, "llamadas_p": int, "llamadas_f": int}
var _acum: Dictionary = {}
var _fotogramas_p: int = 0
var _fotogramas_f: int = 0
var _reencendidos: int = 0


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	var escena: String = a[0] if a.size() > 0 else RUTA_BOSQUE
	var n_fot: int = int(a[1]) if a.size() > 1 else 300
	var desglose: bool = not (a.size() > 2 and a[2] == "no")
	await cargar(escena)
	if maqueta == null:
		return
	await avanzar(120)
	print("@@ESCENA %s  nodos=%d" % [escena, _todos().size()])
	var base: Vector2 = await _medir_motor(n_fot)
	print("@@BASE (motor) process=%.3f ms  fisica=%.3f ms  por fotograma (media de %d)" % [base.x, base.y, n_fot])
	_tomar_control()
	_fotogramas_p = 0
	_fotogramas_f = 0
	for s in _acum:
		_acum[s] = {"proc": 0, "fis": 0, "n": int(_acum[s]["n"])}
	var con: Vector2 = await _medir_motor(n_fot)
	print("@@CON LA HERRAMIENTA (motor) process=%.3f ms  fisica=%.3f ms  (incluye las llamadas cronometradas)" % [con.x, con.y])
	_soltar_control()
	_informe()
	if desglose:
		await _desglose()
	print("@@FIN")


func _todos() -> Array:
	var r: Array = []
	var pila: Array = [root]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		for h in n.get_children(true):
			pila.append(h)
		r.append(n)
	return r


func _medir_motor(n: int) -> Vector2:
	var sp: float = 0.0
	var sf: float = 0.0
	for i in n:
		await process_frame
		sp += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		sf += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	return Vector2(sp / n, sf / n)


# ---------------------------------------------------------------------------------------------------------------------
#  2 · Por script
# ---------------------------------------------------------------------------------------------------------------------

func _tomar_control() -> void:
	for n in _todos():
		var nodo: Node = n as Node
		if nodo == reloj or nodo == root:
			continue
		var s: Script = nodo.get_script() as Script
		if s == null or s.resource_path == "":
			continue
		var p: bool = nodo.is_processing() and nodo.has_method("_process")
		var f: bool = nodo.is_physics_processing() and nodo.has_method("_physics_process")
		if not p and not f:
			continue
		if p:
			nodo.set_process(false)
		if f:
			nodo.set_physics_process(false)
		_medidos.append([nodo, s.resource_path, p, f])
		if not _acum.has(s.resource_path):
			_acum[s.resource_path] = {"proc": 0, "fis": 0, "n": 0}
		_acum[s.resource_path]["n"] = int(_acum[s.resource_path]["n"]) + 1
	process_frame.connect(_tic_proceso)
	physics_frame.connect(_tic_fisica)


func _soltar_control() -> void:
	process_frame.disconnect(_tic_proceso)
	physics_frame.disconnect(_tic_fisica)
	for e in _medidos:
		if is_instance_valid(e[0]):
			(e[0] as Node).set_process(e[2])
			(e[0] as Node).set_physics_process(e[3])


func _tic_proceso() -> void:
	_fotogramas_p += 1
	var dt: float = root.get_process_delta_time()
	for e in _medidos:
		if not e[2]:
			continue
		if not is_instance_valid(e[0]):          # 13/12: un nodo ya liberado cortaba el bucle entero (asignarlo a una variable con tipo es un error) y el resto quedaba sin medir
			continue
		var nodo: Node = e[0]
		if not is_instance_valid(nodo) or not nodo.is_inside_tree() or not nodo.can_process():
			continue
		if nodo.is_processing():
			nodo.set_process(false)
			_reencendidos += 1
		var t0: int = Time.get_ticks_usec()
		nodo.call("_process", dt)
		var d: Dictionary = _acum[e[1]]
		d["proc"] = int(d["proc"]) + Time.get_ticks_usec() - t0


func _tic_fisica() -> void:
	_fotogramas_f += 1
	var dt: float = root.get_physics_process_delta_time()
	for e in _medidos:
		if not e[3]:
			continue
		if not is_instance_valid(e[0]):          # 13/12: un nodo ya liberado cortaba el bucle entero (asignarlo a una variable con tipo es un error) y el resto quedaba sin medir
			continue
		var nodo: Node = e[0]
		if not is_instance_valid(nodo) or not nodo.is_inside_tree() or not nodo.can_process():
			continue
		if nodo.is_physics_processing():
			nodo.set_physics_process(false)
			_reencendidos += 1
		var t0: int = Time.get_ticks_usec()
		nodo.call("_physics_process", dt)
		var d: Dictionary = _acum[e[1]]
		d["fis"] = int(d["fis"]) + Time.get_ticks_usec() - t0


func _informe() -> void:
	var filas: Array = []
	var total: float = 0.0
	for s in _acum:
		var d: Dictionary = _acum[s]
		var ms_p: float = float(d["proc"]) / 1000.0 / maxf(float(_fotogramas_p), 1.0)
		var ms_f: float = float(d["fis"]) / 1000.0 / maxf(float(_fotogramas_f), 1.0)
		filas.append([s, ms_p, ms_f, int(d["n"])])
		total += ms_p + ms_f * float(_fotogramas_f) / maxf(float(_fotogramas_p), 1.0)
	filas.sort_custom(func(x, y): return float(x[1]) + float(x[2]) > float(y[1]) + float(y[2]))
	print("@@SCRIPTS fotogramas: process=%d fisica=%d  reencendidos=%d  total cronometrado ≈ %.3f ms por fotograma de process" % [_fotogramas_p, _fotogramas_f, _reencendidos, total])
	print("@@   ms/fot process | ms/tic fisica | copias | µs por copia | script")
	for f in filas:
		if float(f[1]) + float(f[2]) < 0.005:
			continue
		print("@@   %8.3f | %8.3f | %4d | %8.1f | %s" % [f[1], f[2], f[3], (float(f[1]) + float(f[2])) * 1000.0 / float(f[3]), String(f[0]).trim_prefix("res://")])


# ---------------------------------------------------------------------------------------------------------------------
#  3 · Desglose de los scripts que pesan (llamadas a mano: avanzan su estado)
# ---------------------------------------------------------------------------------------------------------------------

func _t(nombre: String, c: Callable, reps: int = 8) -> float:
	var mejor: float = 1.0e12
	for b in 5:
		var ini: int = Time.get_ticks_usec()
		for i in reps:
			c.call()
		mejor = minf(mejor, float(Time.get_ticks_usec() - ini) / float(reps))
	print("@@D %8.1f µs  %s" % [mejor, nombre])
	return mejor


func _hereda_de(nodo: Node, ruta: String) -> bool:
	var s: Script = nodo.get_script() as Script
	while s != null:
		if s.resource_path == ruta:
			return true
		s = s.get_base_script()
	return false


func _desglose() -> void:
	var dt: float = 1.0 / 60.0
	for n in _todos():
		var nodo: Node = n as Node
		if not is_instance_valid(nodo):
			continue
		var s: Script = nodo.get_script() as Script
		if s == null:
			continue
		var ruta: String = s.resource_path
		# Combate3D y sus hijos que usan su `_physics_process` (con Pj3D): el limo y otros sin Pj3D no pasan por `_animar`.
		if _hereda_de(nodo, RUTA_COMBATE) and nodo.get("pj") != null and not nodo.get("muerto"):
			var pj: Node = nodo.get("pj")
			print("@@DESGLOSE %s (%s, pj=%s)" % [nodo.name, ruta.get_file(), str(pj.get("id"))])
			_t("  _physics_process entero", func(): nodo.call("_physics_process", dt))
			_t("  _animar", func(): nodo.call("_animar"))
			_t("    pj.duracion(walk)", func(): pj.call("duracion", "walk"))
			_t("    pj.duracion(run)", func(): pj.call("duracion", "run"))
			_t("    pj.jugar(idle) (ya puesto)", func(): pj.call("jugar", String(pj.get("animacion_actual")) if String(pj.get("animacion_actual")) != "" else "idle"))
			_t("    pj.set_velocidad_animacion", func(): pj.call("set_velocidad_animacion", 1.0))
			_t("    pj.mirar", func(): pj.call("mirar", Vector3(0.3, 0.0, 1.0), 0.0))
			_t("    pj._buscar_clip(walk)", func(): pj.call("_buscar_clip", "walk"))
			_t("    pj._ap.get_animation_list()", func(): (pj.get("_ap") as AnimationPlayer).get_animation_list() if pj.get("_ap") != null else null)
			if pj.get("_ap") != null:
				print("@@    clips en el AnimationPlayer: %d" % (pj.get("_ap") as AnimationPlayer).get_animation_list().size())
			for m in ["_efectos", "_ia", "_ajustar_al_suelo", "_dibujar_estado"]:
				if nodo.has_method(m):
					_t("  " + m, func(): nodo.call(m, dt))
			_t("  _sonar_pasos", func(): nodo.call("_sonar_pasos"))
		elif ruta == "res://mundo/mundo_3d.gd":
			print("@@DESGLOSE Mundo3D")
			_t("  _process entero", func(): nodo.call("_process", dt))
			_t("  estados.avanzar", func(): nodo.get("estados").call("avanzar", dt))
			_t("  avanzar_iluminadas", func(): nodo.call("avanzar_iluminadas", dt))
		elif ruta == "res://presentacion/prueba_test2.gd":
			print("@@DESGLOSE prueba_test2")
			_t("  _process entero", func(): nodo.call("_process", dt))
			for m in ["_cartografiar_nivel", "_actualizar_pozos", "_vigilar_alturas", "_avanzar_estado"]:
				if nodo.has_method(m):
					_t("  " + m, func(): nodo.call(m, dt))
			for m in ["_colocar_camara", "_actualizar_diorama", "_subir_estado_juego", "_actualizar_hud", "_objetivo_foco"]:
				if nodo.has_method(m):
					_t("  " + m, func(): nodo.call(m))
	var pilares: Array = []
	for n in _todos():
		if is_instance_valid(n) and (n as Node).get_script() != null and ((n as Node).get_script() as Script).resource_path == "res://presentacion/vfx/toy/pilar_adorno_toy.gd":
			pilares.append(n)
	if not pilares.is_empty():
		print("@@DESGLOSE pilar_adorno_toy (%d copias)" % pilares.size())
		_t("  _process de una copia", func(): pilares[0].call("_process", dt))
		_t("  intensidad()", func(): pilares[0].call("intensidad"))
