extends "res://herramientas/captura_niveles_cueva_ruinas.gd"
## Solo fotografía: no afirma que haya terminado el precalentado de hechizos.
## La jugabilidad se comprueba por separado en prueba_soluciones_ruinas.

func _escenario() -> void:
	_dir = ProjectSettings.globalize_path("res://output/ruinas_rehechas_2026-12-02/capturas")
	DirAccess.make_dir_recursive_absolute(_dir)
	_solo = ["arriba", "puzles"]
	root.size = Vector2i(1600, 900)
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://mundo/datos_nivel/ruinas_alternativas.json"))
	for ala in config["alas"]:
		var filtros: PackedStringArray = OS.get_cmdline_user_args()
		if not filtros.is_empty() and not filtros.has("ala=" + String(ala["nombre"]).right(1)): continue
		await _nivel(ala["nombre"])

func cargar(ruta: String = RUTA_BOSQUE, usar_escena: bool = false, fotogramas_max: int = 600) -> Node:
	if reloj == null:
		reloj = Reloj.new()
		root.add_child(reloj)
	var paquete: PackedScene = load(ruta)
	maqueta = paquete.instantiate()
	maqueta.set("usar_escena", usar_escena)
	root.add_child(maqueta)
	var fotogramas: int = 0
	while fotogramas < fotogramas_max and (get_first_node_in_group("spellcaster") == null or Terreno3D.agua_sim == null):
		await process_frame
		fotogramas += 1
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null
	_ok("escena preparada para fotografiar", jugador != null and Terreno3D.agua_sim != null)
	await avanzar(30)
	return maqueta
