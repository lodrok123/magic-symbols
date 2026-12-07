extends "res://herramientas/escenario_base.gd"
## BABA (MS-205, 7/12): fotos de la mancha del tarro de baba en el suelo. NECESITA VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_baba_pegajosa.gd -- [carpeta]
## (por defecto res://docs/capturas/baba_pegajosa). En PruebaPtCombate4 (la sala con tarros): suelo seco, la baba de un tarro de verdad
## (`Lanzables._baba`) a los 0,15 s (fundido) y a 1 s, lavada con agua en la casilla central, y el suelo pasado el reloj (6 s).

var _dir: String = "res://docs/capturas/baba_pegajosa"
var _cam: Camera3D = null


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	await cargar("res://escenas/PruebaPtCombate4.tscn", true)
	if maqueta == null:
		return
	for h in root.find_children("*", "CanvasLayer", true, false):
		if not (h is TiltShift3D):
			(h as CanvasLayer).visible = false
	_cam = maqueta.get("_camara") as Camera3D
	var c: Vector2i = _casilla_libre(celda_jugador())
	_ok("hay una casilla libre con sus cuatro vecinas", c.x >= 0, str(c))
	if c.x < 0:
		return
	colocar_jugador(c + Vector2i(1, 1))
	maqueta.set("_tam_camara", 5.0)
	if _cam != null:
		_cam.size = 5.0
	await avanzar_s(0.8)
	await _foto("1_seco")
	var n: int = Lanzables._baba(c, 6.0)
	print("baba en %s: %d casillas" % [str(c), n])
	await avanzar_s(0.15)
	await _foto("2_baba_fundido")
	await avanzar_s(1.0)
	await _foto("3_baba")
	Mundo3D.aplicar_accion(AccionElemental.nueva("agua", Terreno3D.centro_de(c, 0.0)))
	await _foto("4_lavada_centro")
	await avanzar_s(5.0)
	await _foto("5_pasado_el_reloj")
	_ok("fotos hechas", true)


func _casilla_libre(desde: Vector2i) -> Vector2i:
	for r in range(1, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var cand: Vector2i = desde + Vector2i(dx, dy)
				var ok: bool = true
				for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1)]:
					var cc: Vector2i = cand + (d as Vector2i)
					if not Terreno3D.en_mapa(cc) or Terreno3D.es_agua(cc) or Terreno3D.bloqueada(cc):
						ok = false
				if ok:
					return cand
	return Vector2i(-1, -1)


func _foto(nombre: String) -> void:
	await avanzar(3)
	root.get_viewport().get_texture().get_image().save_png(_dir.path_join(nombre + ".png"))
	print("foto " + nombre)
