extends Node
## Abre el generador de mapas con un nivel ya cargado y, si tiene grafo (algoritmo «recorrido»), con la pantalla de tarjetas delante. Lo usa GRAFOS.cmd:
##   godot --path . res://herramientas/generador_mapas/AbrirNivel.tscn -- Cueva_Terrafina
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
		abrir(args[0])


func abrir(nivel: String) -> void:
	if not ui._abrir_mapa(nivel):
		return
	ui._regenerar()
	if not ui._receta_actual().is_empty():
		pantalla = Pantalla.new()
		pantalla.montar(ui)
