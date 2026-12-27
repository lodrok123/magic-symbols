extends SceneTree
## Genera SOLO `arte/piezas/cofre_raro.tscn` (nunca `generar_todas`: pisaría retoques). Antes hay que importar el GLB:
##   godot --headless --path . --import
##   godot --headless --path . --script res://herramientas/generar_cofre_raro.gd


func _initialize() -> void:
	await process_frame
	var glb: String = "res://arte/meshy/piezas/cofre_raro.glb"
	if not ResourceLoader.exists(glb):
		print("FALLO no está ", glb, " (o falta importarlo)")
		quit(1)
		return
	var bien: bool = GeneradorPiezas.generar("cofre_raro")
	print(("OK " if bien else "FALLO ") + "arte/piezas/cofre_raro.tscn")
	quit(0 if bien else 1)
