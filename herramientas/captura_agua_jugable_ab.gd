extends "res://herramientas/escenario_base.gd"
## COMPARATIVA A/B/C DEL AGUA (3/12/2026) en escenas/PruebaAguaReferencia.tscn, con las DOS luces. NECESITA VENTANA.
## C = agua oficial con el acabado C (presentacion/elementos/agua_acabado_c.gdshaderinc).
##   godot --path . --script res://herramientas/captura_agua_jugable_ab.gd -- <carpeta>
## A = agua oficial (BaseElementos), B = acabado del laboratorio de referencia. Luz «bosque» = la del juego; luz «ensayo» = el sol girado
## a −55°/165° que usa el nivel para que el reflejo entre en cámara. Por cada combinación: la vista entera desde el inicio, recortes
## ampliados ×2 de la piscina de vadeo y de la honda, y una toma vadeando (estela). Hace 3 fotogramas separados para ver el movimiento.
const RUTA: String = "res://escenas/PruebaAguaReferencia.tscn"
const VADEO_RECORTE := Rect2i(90, 250, 530, 380)
const HONDA_RECORTE := Rect2i(985, 265, 530, 365)

var _dir: String = ""


func _guardar(nombre: String) -> Image:
	await avanzar(4)
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(nombre + ".png"))
	return img


func _recorte(img: Image, r: Rect2i, nombre: String) -> void:
	var c: Image = img.get_region(r)
	c.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_NEAREST)
	c.save_png(_dir.path_join(nombre + ".png"))


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ProjectSettings.globalize_path("user://captura_agua_jugable_ab")
	DirAccess.make_dir_recursive_absolute(_dir)
	root.get_window().size = Vector2i(1600, 1000)
	await cargar(RUTA, false)
	for _i in 600:
		if bool(maqueta.get("_ref_lista")):
			break
		await avanzar(1)
	_ok("1 el nivel de agua jugable está listo", bool(maqueta.get("_ref_lista")))
	# El panel del ensayo tapa la piscina honda: fuera para las fotos.
	var hud: Label = maqueta.get("_hud_ref")
	if hud != null:
		hud.get_parent().get_parent().hide()
	var agua = maqueta.get("agua_ensayo")
	var inicio: Vector2i = celda_jugador()
	for luz in ["bosque", "ensayo"]:
		if (luz == "ensayo") != bool(maqueta.get("luz_ref")):
			maqueta.call("cambiar_luz_prueba")
		for modo in ["A", "B", "C"]:
			agua.call("poner_modo", ["A", "B", "C"].find(modo))
			colocar_jugador(inicio)
			await avanzar_s(1.2)
			for f in 3:
				var img: Image = await _guardar("%s_%s_vista_f%d" % [luz, modo, f])
				_recorte(img, VADEO_RECORTE, "%s_%s_vadeo_f%d" % [luz, modo, f])
				_recorte(img, HONDA_RECORTE, "%s_%s_honda_f%d" % [luz, modo, f])
				await avanzar_s(0.35)
			# Vadeando: de la orilla izquierda a la derecha de la piscina de vadeo.
			colocar_jugador(Vector2i(2, 6))
			await avanzar_s(0.4)
			await mover_hacia(Vector2i(5, 6), 5.0, 0.4)
			await _guardar("%s_%s_vadeando" % [luz, modo])
	print("capturas en ", _dir)
