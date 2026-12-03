extends SceneTree
## CAPTURA de la herramienta del generador de mapas tras la fase 2 (3/12/2026, «el recorrido lo dibuja Pablo»), con la receta de ejemplo de la demo
## (recetas/ejemplo_ruinas.json). Necesita ventana:
##   godot --path . --script res://herramientas/captura_generador_fase2.gd
## Escribe dos imágenes y no exporta nada:
##   docs/capturas/generador_fase2.png       el EDITOR DEL RECORRIDO abierto (la unión con barrera elegida, su panel de propiedades) y el mapa debajo;
##   docs/capturas/generador_fase2_mapa.png  el mapa generado con «Ver recorrido» encendido (líneas, cierres, flechas y orden 1º, 2º…).

const ESCENA: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	root.get_window().size = Vector2i(2200, 1250)
	var ui: Node = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(ui)
	await _frames(20)
	var par: Dictionary = ui.get("_par")
	par["semilla"] = 2
	par["nombre"] = "EjemploRuinas"
	par["estilo"] = "ruinas"
	par["luz"] = "mazmorra"
	par["v"] = 2
	ui.set("_par", par)
	ui.call("_poner_controles")
	ui.call("_cambio", "algoritmo", "recorrido")
	await _frames(10)
	ui.call("_elegir_receta", "ejemplo_ruinas")
	await _frames(15)
	var ed: Node = ui.get("_editor")
	# La unión con barrera, elegida: se ve su panel («Cierre», «La abre») y la flecha punteada del puzle que la abre.
	var us: Array = (ed.get("receta") as Dictionary)["uniones"]
	for k in range(us.size()):
		if String((us[k] as Dictionary).get("cierre", "")) == "barrera":
			ed.call("seleccionar_union", k)
	await _frames(15)
	ed.call("encajar")                       # (cuando el panel de propiedades ya ha tomado su sitio)
	ui.get("_vista").call("ajustar")
	await _frames(10)
	_guardar("res://docs/capturas/generador_fase2.png")
	ui.call("_mostrar_editor", false)
	ui.call("_al_ver_recorrido", true)
	await _frames(15)
	ui.get("_vista").call("ajustar")
	await _frames(10)
	_guardar("res://docs/capturas/generador_fase2_mapa.png")
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _guardar(ruta: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(ruta))
	print("captura: ", ruta)
