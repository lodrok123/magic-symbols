extends SceneTree
## 25/12/2026 · Para ver directamente «El Canouro en la cabaña»: abre la casa de Leonardo con las hojas leídas, justo antes de la escena. Partidas en una carpeta aparte.
##   godot --path . --script res://herramientas/jugar_canouro_cabana.gd [-- grabar]      R la repite · Espacio la omite. Lo abre tools\probar_canouro_cabana.cmd.
var _fin: float = -1.0
var _dentro: bool = false


func _initialize() -> void:
	_abrir.call_deferred()


func _abrir() -> void:
	Partida.carpeta = "user://partidas_probar_canouro_cabana/"
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Partida.AUTOGUARDADO = false
	Flags.nuevo()
	Estado.nuevo()
	for h in ["jornada1", "jornada2", "jornada3", "jornada4", "jornada5", "ultima"]:
		Flags.i().poner("fraga.leonardo." + h)
	for x in ["golpes", "pasos", "crujido", "ojos"]:
		Flags.i().poner("fraga.tension." + x)
	Flags.i().poner("fraga.puesto.refugio")
	_dentro = false
	change_scene_to_file("res://escenas/PuestoLeonardo.tscn")


func _process(delta: float) -> bool:
	if not _dentro and current_scene != null:                      # en cuanto el puesto está montado, dentro de la casa
		var pl: Node = current_scene.get_node_or_null("PuestoLeonardo")
		if pl != null and pl.is_processing() and pl.get("_jug") != null and current_scene.get("_velo") == null:
			_dentro = true
			current_scene.get_node("PuestoGuardabosques").call("entrar", "cabana")
	if OS.get_cmdline_user_args().has("grabar"):
		if Flags.i().tiene(HiloDemo.F_VIGAS):
			_fin += delta
			return _fin > 2.5
	elif Input.is_physical_key_pressed(KEY_R) and Flags.i().tiene(HiloDemo.F_VIGAS) and _fin < 0.0:
		_fin = 0.0
		_abrir()
		create_timer(2.0).timeout.connect(func() -> void: _fin = -1.0)
	return false