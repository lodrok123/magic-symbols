extends Node
## Abre el generador de mapas con un nivel ya cargado y, si tiene grafo (algoritmo «recorrido»), con la pantalla de tarjetas delante. Lo usa GRAFOS.cmd:
##   godot --path . res://herramientas/generador_mapas/AbrirNivel.tscn -- Cueva_Terrafina
## Si hay un concepto guardado de ese nivel (Resultados/conceptos/<nivel>.json), abre ese; si no, el de partida (herramientas/generador_mapas/conceptos/<nivel>.json); con «original» detrás del nombre, el del juego.
## No escribe nada: solo abre. Guardar o exportar sigue siendo cosa de la herramienta.

const Pantalla = preload("res://herramientas/generador_mapas/tarjetas/pantalla_tarjetas.gd")

var ui: Control = null
var pantalla: Pantalla = null


func _ready() -> void:
	ui = (load("res://herramientas/generador_mapas/GeneradorMapas.tscn") as PackedScene).instantiate()
	add_child(ui)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		await get_tree().process_frame
		await get_tree().process_frame
		abrir(args[0], args.size() > 1 and args[1] == "original")


func abrir(nivel: String, original: bool = false) -> void:
	var ruta: String = Pantalla.ruta_concepto(nivel)
	var de_partida: bool = not FileAccess.file_exists(ruta)
	if de_partida:
		ruta = ProjectSettings.globalize_path("res://herramientas/generador_mapas/conceptos/%s.json" % nivel)
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta)) if not original and FileAccess.file_exists(ruta) else null
	var de_concepto: bool = j is Dictionary and (j as Dictionary).has("mapa_txt")
	if de_concepto:
		if not ui._abrir_texto("\n".join(PackedStringArray(j["mapa_txt"])), nivel):
			return
	elif not ui._abrir_mapa(nivel):
		return
	ui._regenerar()
	if not ui._receta_actual().is_empty():
		pantalla = Pantalla.new()
		pantalla.montar(ui)
		if de_concepto:
			pantalla.decir("Concepto de partida. Al guardar, el tuyo va a Resultados/conceptos." if de_partida else "Sigues con tu concepto guardado (Resultados/conceptos/%s)" % ruta.get_file())
