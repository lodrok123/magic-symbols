extends SceneTree
## 17/12/2026: comprueba el enganche del horneado (`Lotes.comprobar_camino`): lanza prueba_camino_transitable en otro Godot y lee su resultado.
##   godot --headless --path . --script res://herramientas/prueba_hook_camino.gd -- <Nivel>
const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var nivel: String = args[0] if not args.is_empty() else "Bosque01Prototipo01"
	var r: Dictionary = Lotes.comprobar_camino(nivel)
	print("resultado: ", r)
	print("FALLOS: %d" % (0 if bool(r["ok"]) and int(r["fallos"]) == 0 else 1))
	quit(0)
