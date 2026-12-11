extends SceneTree
## 11/12/2026 · LA RUTA DE LA DEMO DE PRINCIPIO A FIN (Niveles.RUTA_DEMO). Empieza en el nivel inicial y, tramo a tramo, busca la salida de la tabla, comprueba
## su destino, la usa (el viaje de verdad: Niveles.ir_a, fundido, cargar, colocar) y mira que se llega al nivel siguiente, a la entrada con ese nombre.
## Al final, la vuelta del Guardabosques a Monte Sumicio. El túnel de Terra Fina se da por abierto (su flag): los gatopedros los prueba prueba_terra_fina.
##   godot --headless --path . --script res://herramientas/prueba_ruta_demo.gd

const TerraFina = preload("res://escenas/terra_fina_3d.gd")
const ESPERA_MS: int = 120000
const VUELTA: Array = [["BosqueCabana", "a_salida_1", "MonteSumicio:desde_guardabosques"]]

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	_ok("0 Nueva partida empieza en TerraFina", Niveles.NIVEL_INICIAL == "TerraFina" and Niveles.existe("TerraFina"), Niveles.NIVEL_INICIAL)
	Flags.i().poner(TerraFina.F_SALIDA_ABIERTA)
	var escena: Node = (load(Niveles.escena_de(Niveles.NIVEL_INICIAL)) as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	await _esperar_lista(escena)
	var tramos: Array = Niveles.RUTA_DEMO.duplicate()
	tramos.append_array(VUELTA)
	for i in range(tramos.size()):
		var t: Array = tramos[i]
		var nivel: String = t[0]
		var id: String = t[1]
		var destino: String = t[2]
		var n: String = "%d %s" % [i + 1, nivel]
		_ok(n + " es el nivel en pantalla", String(current_scene.get("nivel")) == nivel, String(current_scene.get("nivel")))
		var sa: Node = null
		for s in get_nodes_in_group("salida_nivel"):
			if is_instance_valid(s) and String(s.name) == id:
				sa = s
		_ok(n + " tiene la salida «%s»" % id, sa != null)
		if sa == null:
			break
		_ok(n + " su salida lleva a %s" % destino, String(sa.get("destino")) == destino, String(sa.get("destino")))
		Niveles.ultimo_aviso = ""
		var partes: PackedStringArray = Niveles.partir(destino)
		var empezo: bool = sa.call("usar")
		_ok(n + " el viaje empieza", empezo, Niveles.ultimo_aviso)
		if not empezo:
			break
		var t0: int = Time.get_ticks_msec()
		while Niveles.en_curso and Time.get_ticks_msec() - t0 < ESPERA_MS:
			await process_frame
		var llego: bool = not Niveles.en_curso and current_scene != null and current_scene.scene_file_path == Niveles.escena_de(partes[0])
		_ok(n + " → llega a %s" % partes[0], llego, "%s en %.1f s" % [current_scene.scene_file_path.get_file() if current_scene != null else "nada", (Time.get_ticks_msec() - t0) / 1000.0])
		if not llego:
			break
		var e: Node = Niveles._entrada(self, partes[1])
		var j: Node3D = Niveles._jugador(self) as Node3D
		var junto: bool = e != null and j != null and Terreno3D.celda_de(j.global_position).distance_to(e.get("celda")) <= 1.5
		_ok(n + " → aparece en la entrada «%s»" % partes[1], junto and not Niveles.ultimo_aviso.contains("no tiene la entrada"),
			"%s · %s" % [str(Terreno3D.celda_de(j.global_position)) if j != null else "sin jugadora", Niveles.ultimo_aviso])
		for _k in range(20):
			await process_frame
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _esperar_lista(escena: Node) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_MS and not Niveles._lista(self, escena):
		await process_frame
	for _k in range(30):
		await process_frame
