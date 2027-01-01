extends "res://herramientas/escenario_base.gd"
## Fotos de Terra Fina entera (escenas/PrototipoTerraFinaUnida.tscn) con la cámara A: la plaza, la escalera tramo a tramo, la puerta del
## muro, el valle, la casa-cantera y el túnel de los custodios. Necesita ventana:
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_terrafina_unida -Ventana -Extra "--dir=C:/ruta/"
## Sin `--dir` van a user://captura_terrafina_unida/fotos/.
## Para buscar encuadres: `--encuadres=midx,midz,ojox,ojoy,ojoz,mirax,miray,miraz,fov[,capa];…` en mm (metros de la maqueta de la ciudad;
## capa 0 = valle, 1 = ciudad (las dos llevan la escalera); sin ella, la que toque donde está Mid) hace una foto de cada uno y nada más.
## No escribe en la partida de Pablo: la carpeta de guardado se desvía.

const ESCENA := "res://escenas/PrototipoTerraFinaUnida.tscn"
const ESCALA := 1.0 / 2.2
const DEL_VALLE := Vector2(1.95, -53.45)
## [nombre, punto en mm, giro de la cámara en grados (0 = norte), true si el punto va en la maqueta del valle]
const TOMAS: Array = [
	["01_casa_de_mid", Vector2(-11.45, -9.4), 0.0, false],
	["02_puente_alto", Vector2(0.0, -5.0), 0.0, false],
	["03_plaza_oeste", Vector2(-7.0, -6.0), 0.0, false],
	["04_plaza_este", Vector2(12.0, -5.0), 0.0, false],
	["05_a_unos_pasos", Vector2(6.0, -6.0), 0.0, false],
	["06_pie_de_la_escalera", Vector2(6.0, -10.0), 0.0, false],
	["07_tramo", Vector2(6.0, -16.0), 0.0, false],
	["08_rellano", Vector2(6.0, -20.4), 0.0, false],
	["09_boca_del_tunel", Vector2(6.0, -21.3), 0.0, false],
	["09b_dentro_del_tunel", Vector2(6.0, -23.0), 0.0, false],
	["10_tramo_alto", Vector2(6.0, -26.0), 0.0, false],
	["10b_arriba", Vector2(6.0, -28.7), 0.0, false],
	["11_puerta_del_muro", Vector2(4.05, 23.0), 0.0, true],
	["12_delante_del_muro", Vector2(4.05, 21.0), 0.0, true],
	["13_delante_del_muro_mira_sur", Vector2(4.05, 21.0), 180.0, true],
	["14_entrada_sur", Vector2(4.0, 17.75), 0.0, true],
	["15_plaza_del_arbol", Vector2(4.0, 6.5), 0.0, true],
	["16_casa_cantera", Vector2(19.0, 15.0), 0.0, true],
	["17_tunel_de_los_custodios", Vector2(21.45, 10.9), 0.0, false],
]

var _dir := "user://captura_terrafina_unida/fotos/"
var _encuadres := ""


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6).trim_suffix("/") + "/"
		elif a.begins_with("--encuadres="):
			_encuadres = a.substr(12)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://captura_terrafina_unida/"
	Flags.nuevo()
	Estado.nuevo()
	Flags.i().poner("terrafina.valle.presentacion")      # que no salte sola en las tomas
	root.size = Vector2i(1280, 720)
	var t := Time.get_ticks_msec()
	await cargar(ESCENA)
	jugador.vida = 9999.0
	print("      carga con ventana: %.1f s" % ((Time.get_ticks_msec() - t) / 1000.0))
	if _encuadres != "":
		var cam: Camera3D = maqueta.get("miradores").camara
		var origen: Vector3 = maqueta.get("origen")
		var n := 0
		for e in _encuadres.split(";", false):
			var v := e.split_floats(",")
			maqueta.set("capas_activas", true)
			await _ir(Vector2(v[0], v[1]), 0.0)
			if v.size() > 9:
				maqueta.call("fijar_capa", int(v[9]))
			(maqueta.get("bloque_valle") as Node).call("cerrar_recorte")
			cam.fov = v[8]
			cam.global_position = origen + Vector3(v[2], v[3], v[4]) * ESCALA
			cam.look_at(origen + Vector3(v[5], v[6], v[7]) * ESCALA)
			cam.make_current()
			await avanzar_s(0.4)
			n += 1
			await _foto("encuadre_%02d" % n)
			(maqueta.get("_camara") as Camera3D).make_current()
		return
	for toma: Array in TOMAS:
		var p: Vector2 = toma[1]
		if toma[3]:
			p += DEL_VALLE
		await _ir(p, toma[2])
		await _foto(toma[0])
	print("      memoria de vídeo: %.0f MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0))


func _ir(p: Vector2, giro: float) -> void:
	var punto: Vector3 = maqueta.call("punto_maqueta", p.x, p.y)
	punto.y += Terreno3D.relieve_terreno_en(punto)
	maqueta.set("_giro_cam", giro)
	maqueta.set("_yaw_vista", giro)
	var pj := jugador.get("pj") as Node3D
	if pj != null:
		pj.position = punto
	jugador.position = punto
	maqueta.set("_camara_salto", true)
	maqueta.call("actualizar_capa")
	await avanzar_s(0.8)


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var ok := root.get_texture().get_image().save_png(_dir + nombre + ".png") == OK
	_ok("foto " + nombre, ok)
