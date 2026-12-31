extends "res://herramientas/escenario_base.gd"
## Fotos del valle de Terra Fina (escenas/PrototipoTerraFinaValle.tscn): la cámara A por todo el valle y en varias direcciones, los cuatro
## miradores y la presentación. Necesita ventana:
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_terrafina_valle -Ventana -Extra "--dir=C:/ruta/"
## Sin `--dir` van a user://captura_terrafina_valle/fotos/. Con `--solo=mirador` (o `toma`, o `viaje`: la bajada a la ciudad) solo esas.
## Para buscar encuadres: `--encuadres=midx,midz,ojox,ojoy,ojoz,mirax,miray,miraz,fov;…` (maqueta) hace una foto de cada uno y nada más.
## No escribe en la partida de Pablo: la carpeta de guardado se desvía.

const ESCENA := "res://escenas/PrototipoTerraFinaValle.tscn"
## [nombre, punto de la maqueta, giro de la cámara en grados (0 = norte, 90 = oeste)]
const TOMAS: Array = [
	["01_entrada_sur", Vector2(4.0, 17.75), 0.0],
	["02_entrada_sur_mira_sur", Vector2(4.0, 17.75), 180.0],
	["03_plaza_alta", Vector2(4.0, 6.0), 0.0],
	["04_templo", Vector2(4.0, -5.0), 0.0],
	["05_puente_norte", Vector2(-8.0, 1.0), 0.0],
	["06_puente_sur_mira_oeste", Vector2(-8.0, 16.0), 90.0],
	["07_cantera", Vector2(-18.0, -4.0), 0.0],
	["08_terraza_poniente", Vector2(-20.5, -15.5), 0.0],
	["09_terraza_levante", Vector2(21.0, -15.5), 0.0],
	["10_corredor_poniente_mira_oeste", Vector2(-33.5, 0.0), 90.0],
	["11_corredor_levante_mira_este", Vector2(33.5, -3.0), -90.0],
	["12_puerta_ciudad", Vector2(19.0, 15.0), 0.0],
	["13_bancales_mira_sur", Vector2(16.0, 0.0), 180.0],
	["14_poniente_sur", Vector2(-18.0, 18.0), 45.0],
	["15_levante_mira_este", Vector2(24.0, 14.0), -90.0],
]

var _dir := "user://captura_terrafina_valle/fotos/"
var _solo := ""
var _encuadres := ""


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6).trim_suffix("/") + "/"
		elif a.begins_with("--solo="):
			_solo = a.substr(7)
		elif a.begins_with("--encuadres="):
			_encuadres = a.substr(12)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://captura_terrafina_valle/"
	Flags.nuevo()
	Estado.nuevo()
	Flags.i().poner("terrafina.valle.presentacion")      # que no salte sola en las tomas
	root.size = Vector2i(1280, 720)
	await cargar(ESCENA)
	jugador.vida = 9999.0
	if _encuadres != "":
		var cam: Camera3D = maqueta.get("miradores").camara
		var n := 0
		for e in _encuadres.split(";", false):
			var v := e.split_floats(",")
			await _ir(Vector2(v[0], v[1]))
			maqueta.call("cerrar_recorte")
			cam.fov = v[8]
			cam.global_position = maqueta.call("de_maqueta", Vector3(v[2], v[3], v[4]))
			cam.look_at(maqueta.call("de_maqueta", Vector3(v[5], v[6], v[7])))
			cam.make_current()
			await avanzar_s(0.4)
			n += 1
			await _foto("encuadre_%02d" % n)
			(maqueta.get("_camara") as Camera3D).make_current()
		return
	if _solo == "" or _solo == "toma":
		for toma: Array in TOMAS:
			await _ir(toma[1], toma[2])
			await _foto(toma[0])
	if _solo == "" or _solo == "mirador":
		var mir: Node = maqueta.get("miradores")
		for i in mir.MIRADORES.size():
			await _ir(mir.MIRADORES[i][1], 0.0)
			mir.mirar(i)
			await avanzar_s(1.0)
			await _foto("2%d_mirador_%d" % [i, i + 1])
			mir.volver()
			await avanzar_s(1.0)
		# La presentación: se cruza el puente andando.
		Flags.nuevo()
		await _ir(Vector2(-10.0, 1.0), 0.0)
		_tecla(KEY_D, true)
		var t := Time.get_ticks_msec()
		while mir.estado == 0 and Time.get_ticks_msec() - t < 8000:
			await process_frame
		_tecla(KEY_D, false)
		await avanzar_s(1.0)
		await _foto("24_presentacion")
		mir.volver()
		await avanzar_s(1.0)
	if _solo == "" or _solo == "viaje":
		await _ir(Vector2(19.0, 15.0), 0.0)
		_tecla(KEY_W, true)
		var t := Time.get_ticks_msec()
		while not Niveles.en_curso and Time.get_ticks_msec() - t < 8000:
			await process_frame
		_tecla(KEY_W, false)
		while Niveles.en_curso and Time.get_ticks_msec() - t < 90000:
			await process_frame
		await avanzar_s(1.5)
		await _foto("25_llegada_a_la_ciudad")


func _ir(p: Vector2, giro: float = 0.0) -> void:
	var punto: Vector3 = maqueta.call("suelo_maqueta", p.x, p.y)
	maqueta.set("_giro_cam", giro)
	maqueta.set("_yaw_vista", giro)
	var pj := jugador.get("pj") as Node3D
	if pj != null:
		pj.position = punto
	jugador.position = punto
	maqueta.set("_camara_salto", true)
	await avanzar_s(0.8)


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var ok := root.get_texture().get_image().save_png(_dir + nombre + ".png") == OK
	_ok("foto " + nombre, ok)
