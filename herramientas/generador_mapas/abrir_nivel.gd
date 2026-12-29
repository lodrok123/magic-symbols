extends Node
## Abre el generador de mapas con un nivel ya cargado y, si tiene grafo (algoritmo «recorrido»), con el editor de recorrido a la vista. Lo usa GRAFOS.cmd:
##   godot --path . res://herramientas/generador_mapas/AbrirNivel.tscn -- Cueva_Terrafina
## No escribe nada: solo abre. Guardar o exportar sigue siendo cosa de la herramienta.


func _ready() -> void:
	var ui: Node = (load("res://herramientas/generador_mapas/GeneradorMapas.tscn") as PackedScene).instantiate()
	add_child(ui)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if ui._abrir_mapa(args[0]):
		await get_tree().process_frame
		await get_tree().process_frame
		ui._mostrar_editor(true)
