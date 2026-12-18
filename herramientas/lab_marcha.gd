extends SceneTree
## 15/12/2026 · LAB DE MARCHA: abre una escena del juego (por defecto la sala de magia, despejada) con un panel encima para encender y apagar cada bloque de
## los clips de marcha mientras se juega (herramientas/lab_marcha_panel.gd).
##   <godot> --path . --script res://herramientas/lab_marcha.gd [-- res://escenas/Otra.tscn]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var ruta: String = args[0] if args.size() > 0 else "res://escenas/PruebaBosque.tscn"
	change_scene_to_file(ruta)
	var panel: CanvasLayer = (load("res://herramientas/lab_marcha_panel.gd") as GDScript).new()
	root.add_child.call_deferred(panel)
