extends "res://herramientas/escenario_base.gd"
## Fotos de la BARDA del verraco (30/11) en la Sala del Verraco, con la cámara cerca: piedra entera, piedra agrietada (1.er golpe de tierra),
## pieza cayendo (2.º golpe), en el suelo, después (la piedra se desmorona; la madera arde y el jabalí queda chamuscado), madera entera,
## madera chamuscada (1.er golpe de fuego) y galopando con la barda puesta (las piezas siguen a los huesos).
## NECESITA VENTANA:
##   godot --path . --resolution 1280x720 --script res://herramientas/captura_verraco_barda.gd -- [carpeta]   (por defecto res://docs/capturas/verraco_barda)

var _dir: String = "res://docs/capturas/verraco_barda"


func _foto(archivo: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	var w: int = img.get_width()
	var h: int = img.get_height()
	img = img.get_region(Rect2i(int(w * 0.2), int(h * 0.05), int(w * 0.6), int(h * 0.8)))   # el centro: sin los paneles del HUD
	img.save_png(_dir.path_join(archivo + ".png"))
	print("foto ", archivo)


## Avanza `s` segundos llevando a mano el chamuscado del jabalí (su _physics_process está apagado para que no embista).
func _avanzar_con(v: Verraco3D, s: float) -> void:
	var t: float = 0.0
	while t < s:
		var d: float = await avanzar_s(1.0 / 30.0)
		v._seguir_quemado(d)
		v._animar(d)
		t += d


func _golpe(v: Verraco3D, runa: String) -> void:
	var rd: RuneData = load("res://nucleo/%s_rune.tres" % runa) as RuneData
	v.on_spell_hit(rd, Vector3.LEFT, Hechizo.construir(rd, {"flecha": 1}))


func _escenario() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] != "":
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaSalaVerraco.tscn", true)
	if maqueta == null:
		return
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var vr: Verraco3D = z.nodo("verraco") as Verraco3D
	vr.set_physics_process(false)
	vr.visible = false
	(jugador as Jugador3D).vida = 1.0e9
	maqueta.set("_tam_camara", 6.0)
	(maqueta.get("_camara") as Camera3D).size = 6.0
	colocar_jugador(Vector2i(6, 4))
	maqueta.set("_tam_camara", 4.5)
	(maqueta.get("_camara") as Camera3D).size = 4.5
	await avanzar_s(0.3)
	var centro: Vector3 = jugador.global_position                # la cámara sigue a la jugadora: el jabalí va donde está ella
	jugador.visible = false
	for b in ["piedra", "madera"]:
		var v := Verraco3D.new()
		v.name = "Foto_" + b
		maqueta.add_child(v)
		v.preparar(Vector2i(6, 4), "o", 90.0, maqueta, b)
		v.set_physics_process(false)
		v.global_position = centro
		v.rotation.y = deg_to_rad(-125.0)                     # tres cuartos hacia la cámara
		await avanzar_s(0.5)
		await _foto("%s_1_entera" % b)
		_golpe(v, "earth" if b == "piedra" else "fire")
		await avanzar_s(0.3)
		await _foto("%s_2_%s" % [b, "agrietada" if b == "piedra" else "chamuscada"])
		_golpe(v, "earth" if b == "piedra" else "fire")
		await _avanzar_con(v, 0.22)
		await _foto("%s_3_cae" % b)
		await _avanzar_con(v, 0.7)
		await _foto("%s_4_en_suelo" % b)
		await _avanzar_con(v, 0.9)
		await _foto("%s_5_%s" % [b, "se_desmorona" if b == "piedra" else "arde_y_chamuscado"])
		await _avanzar_con(v, 3.0)
		await _foto("%s_6_sin_armadura" % b)
		v.reiniciar()
		v._poner_clip("Gallop")
		v._ap.speed_scale = 0.0
		v._ap.seek(0.25, true)                                # medio galope: las piezas tienen que ir con el cuerpo
		await avanzar_s(0.2)
		await _foto("%s_7_galope" % b)
		v.queue_free()
		await avanzar_s(0.2)
