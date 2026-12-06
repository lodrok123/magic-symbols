extends "res://herramientas/escenario_base.gd"
## Comprobación y capturas del concepto «PasadizoTerraFina» (6/12/2026). NECESITA VENTANA.
##   godot --path . --fixed-fps 60 --resolution 1600x900 -s res://herramientas/captura_pasadizo_terrafina.gd
## Comprueba que el mapa se lee sin avisos, que están las piezas clave y deja una foto por sala en docs/capturas/pasadizo_terrafina_2026-12-06/.
const DIR := "res://docs/capturas/pasadizo_terrafina_2026-12-06"
const VISTAS: Array = [
	["01_boca", Vector2i(17, 80)], ["02_braseros", Vector2i(17, 73)], ["03_linea", Vector2i(17, 65)], ["04_sellos", Vector2i(17, 57)],
	["05_galeria", Vector2i(17, 51)], ["06_santuario", Vector2i(17, 39)], ["07_saeteras_1", Vector2i(17, 31)], ["08_saeteras_2", Vector2i(21, 28)],
	["09_arena", Vector2i(16, 15)], ["10_despensa", Vector2i(26, 38)], ["11_ofrendas", Vector2i(9, 64)],
]
const CLAVE: Array = ["cofre_linea", "cofre_barrera", "reja_braseros", "reja_sellos", "reja_galeria", "reja_santuario", "sello_a", "sello_b",
	"saetera_1", "saetera_2", "jefe", "brasero_seco", "brasero_lejos", "vigia_galeria", "limo_1", "limo_2", "limo_3"]


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	LuzTitila3D.activo = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	root.size = Vector2i(1600, 900)
	var texto: String = FileAccess.get_file_as_string(HorneadorNivel.ruta_mapa("PasadizoTerraFina"))
	var leido: Variant = Puzle3D.parsear(texto)
	var avisos: Array = leido.get("avisos") if leido is Object or leido is Dictionary else []
	for a in avisos:
		print("AVISO ", a)
	_ok("el mapa se lee sin avisos (%d)" % avisos.size(), avisos.is_empty())
	Lanzador3D.sustituir_kit = {}
	await cargar("res://escenas/PruebaPasadizoTerraFina.tscn", false, 2400)
	if maqueta == null:
		return
	await avanzar(120)
	var puzles: Node = maqueta.get_node_or_null("Puzles")
	for id in CLAVE:
		var hay := false
		if puzles != null:
			for metodo in ["pieza", "nodo_de", "nodo"]:
				if puzles.has_method(metodo):
					hay = puzles.call(metodo, id) != null
					break
		_ok("pieza %s montada" % id, hay)
	_ok("la jugadora no tiene la barrera al empezar", not Repertoire.sigil_active("barrera"))
	_ok("la jugadora no tiene la línea al empezar", not Repertoire.sigil_active("linea"))
	print("KIT ", Lanzador3D.progresion_de(maqueta), " · kit_de_demo=", Repertoire.kit_de_demo)
	for e in get_nodes_in_group("combate3d"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	for v in VISTAS:
		colocar_jugador(v[1])
		maqueta.set("_camara_salto", true)
		await avanzar(70)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		_ok(String(v[0]) + ".png", img != null and img.save_png(ProjectSettings.globalize_path(DIR + "/" + v[0] + ".png")) == OK)
