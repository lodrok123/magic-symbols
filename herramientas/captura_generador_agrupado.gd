extends SceneTree
## CAPTURA de la herramienta tras AGRUPAR las acciones (11/12/2026; Pablo: «revisa que el generador sea fácil de usar; aglutina acciones si se puede»).
## Tres fotos en Documents\magic-symbols\revision_generador_agrupado_2026-12-11\:
##   1_receta_sin_elegir.png   CuevaTerrafinaRecorrido01 abierto, nada elegido: barra de nueve controles, inspector del nivel con «Volver todo a automático…»,
##                             avisos de cámara juntos en una línea, la pestaña Mapa sin dados ni controles anulados por la receta;
##   2_menu_ver.png            el menú «Ver ▾» desplegado;
##   3_menu_dados.png          el menú «⚄ Una parte ▾» desplegado, con una etapa ya tirada.
## Necesita ventana:
##   godot --path . --script res://herramientas/captura_generador_agrupado.gd
## No exporta nada.

const ESCENA: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"
const SALIDA: String = "C:/Users/pablo/Documents/magic-symbols/revision_generador_agrupado_2026-12-11/"


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	root.get_window().size = Vector2i(1800, 1000)
	DirAccess.make_dir_recursive_absolute(SALIDA)
	var ui: Node = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(ui)
	await _frames(20)
	ui.call("_abrir_mapa", "CuevaTerrafinaRecorrido01")
	await _asentar(ui)
	(ui.get("_vista") as Control).call("ajustar")
	await _frames(6)
	await _guardar(SALIDA + "1_receta_sin_elegir.png")
	var ver: MenuButton = ui.get("_menu_ver")
	ver.show_popup()
	await _frames(6)
	await _guardar(SALIDA + "2_menu_ver.png")
	ver.get_popup().hide()
	ui.call("_tirar_etapa", "enemigos", false)
	await _asentar(ui)
	var dados: MenuButton = ui.get("_btn_dados")
	dados.show_popup()
	await _frames(6)
	await _guardar(SALIDA + "3_menu_dados.png")
	dados.get_popup().hide()
	ui.call("_tirar_etapa", "enemigos", true)                  # (solo en memoria; no se exporta)
	quit()


func _asentar(ui: Node) -> void:
	await _frames(2)
	if bool(ui.get("_sucio")):
		ui.call("_regenerar")
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _guardar(ruta: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(ruta)
	print("guardada ", ruta)
