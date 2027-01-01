extends "res://herramientas/escenario_base.gd"
## 31/12/2026 · CAPTURAS DE LA DESPENSA DE LOS GATIPEDROS (PtDespensaGatipedros): una por situación, con la cámara del juego y Mid donde empieza a
## resolverla. NECESITA VENTANA:
##   godot --path . --fixed-fps 60 --resolution 1600x900 --script res://herramientas/captura_pt_despensa_gatipedros.gd
## Salida: docs/capturas/pt_despensa_gatipedros/

const ESCENA: String = "res://escenas/PruebaPtDespensaGatipedros.tscn"
const DIR: String = "res://docs/capturas/pt_despensa_gatipedros"
## [nombre del PNG, casilla de Mid]
const VISTAS: Array = [["1_dormilon", Vector2i(7, 9)], ["2_dos_bocas", Vector2i(15, 10)], ["3_otra_orilla", Vector2i(23, 9)], ["4_aguador", Vector2i(32, 10)]]


func _escenario() -> void:
	kit_de_pruebas = false
	Partida.carpeta = "user://prueba_pt_despensa_gatipedros/"
	root.get_window().size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for v in VISTAS:
		if maqueta != null:
			maqueta.free()
			await avanzar(5)
		await cargar(ESCENA, true)
		maqueta.set_process_input(false)
		maqueta.set_process_unhandled_input(false)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		colocar_jugador(v[1])
		await avanzar_s(4.0)          # la cámara llega y se va el rótulo de la zona
		maqueta.set("_hud_oculto", true)
		var texto_cam: CanvasItem = maqueta.get("_hud_cp") as CanvasItem
		if texto_cam != null:
			texto_cam.visible = false
		await avanzar(3)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var img: Image = root.get_viewport().get_texture().get_image()
			img.save_png(ProjectSettings.globalize_path("%s/%s.png" % [DIR, v[0]]))
			print("foto: %s" % v[0])
		_ok("foto %s" % v[0], true)
