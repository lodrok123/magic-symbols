extends "res://herramientas/escenario_base.gd"
## 14/12/2026 · RF09: FOTOS de la tala en el muestrario de reactivos (sello «arbol_talable»), con la cámara del juego.
##   en_pie.png · talado.png (tocón y tronco) · ardiendo.png · quemado.png (el tronco ardió). NECESITA VENTANA.
##   godot --path . --resolution 1600x900 --script res://herramientas/captura_arbol_talable.gd

const DIR: String = "E:/magic-symbols/output/rf09"
const TIERRA := preload("res://nucleo/earth_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")


func _foto(nombre: String) -> void:
	await avanzar(3)
	root.get_viewport().get_texture().get_image().save_png(DIR + "/" + nombre + ".png")
	print("[foto] ", nombre)


func _escenario() -> void:
	kit_de_pruebas = true
	DirAccess.make_dir_recursive_absolute(DIR)
	root.get_window().size = Vector2i(1600, 900)
	await cargar("res://escenas/PruebaMuestrarioReactivos.tscn", true, 3000)
	if maqueta == null:
		return
	var rev: Node = maqueta.get_node_or_null("RevisionReactivos")
	if rev != null:
		rev.set("demo_activa", false)
	var arbol: ArbolTalable3D = null
	for a in maqueta.find_children("*", "ArbolTalable3D", true, false):
		arbol = a
	_ok("el muestrario tiene un árbol talable", arbol != null)
	if arbol == null:
		return
	Flags.i().quitar(arbol.flag())
	colocar_jugador(arbol.celda + Vector2i(1, 1))
	for capa in root.find_children("*", "CanvasLayer", true, false):
		(capa as CanvasLayer).visible = false
	await avanzar_s(2.0)
	await _foto("en_pie")
	for g in range(3):
		arbol.on_spell_hit(TIERRA, Vector3(0, 0, -1))
		await avanzar_s(0.3)
		if g == 2:
			await _foto("cayendo")
		await avanzar_s(0.8)
	await avanzar_s(1.0)
	_ok("tras tres golpes de tierra está talado y hay tronco", arbol.esta_talado and arbol.tronco != null, "golpes %d" % arbol.golpes)
	await _foto("talado")
	if arbol.tronco != null:
		var c: Vector2i = arbol.celda_tronco
		print("[tronco] casilla ", c, " · árbol ", arbol.celda, " · jugadora ", Terreno3D.celda_de(jugador.global_position))
		arbol.tronco.on_spell_hit(FUEGO)
		await avanzar_s(2.0)
		await _foto("ardiendo")
		var m: int = 0
		while arbol.tronco != null and m < 30 * 40:
			await process_frame
			m += 1
		await avanzar_s(1.5)
		_ok("el tronco se consume y deja libre su casilla", arbol.tronco == null and not Terreno3D.bloqueada(c))
		await _foto("quemado")
