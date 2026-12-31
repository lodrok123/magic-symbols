extends "res://herramientas/escenario_base.gd"
## Fotos de la Mourindade (escenas/PrototipoTerraFinaPlaza.tscn) con la cámara A. Necesita ventana:
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_terrafina_plaza -Ventana -Extra "--dir=C:/ruta/"
## Sin `--dir` van a user://captura_terrafina_plaza/fotos/.
## No escribe en la partida de Pablo: la carpeta de guardado se desvía.

const ESCENA := "res://escenas/PrototipoTerraFinaPlaza.tscn"
## [nombre, punto de la maqueta, giro de la cámara en grados (0 = norte, 90 = oeste)]
const TOMAS: Array = [
	["02_alta_oeste", Vector2(-12.0, -3.4), 0.0],
	["03_puente_alto", Vector2(0.0, -5.0), 0.0],
	["04_alta_este", Vector2(12.0, -3.4), 0.0],
	["05_escalera_oeste", Vector2(-5.4, 2.2), 0.0],
	["06_escalera_este", Vector2(5.4, 2.2), 0.0],
	["07_baja_hogar", Vector2(-12.0, 13.0), 0.0],
	["08_baja_puente", Vector2(0.0, 10.0), 0.0],
	["09_baja_mercado", Vector2(12.0, 11.5), 0.0],
	["10_extremo_oeste", Vector2(-19.0, 16.0), 0.0],
	["11_extremo_este", Vector2(19.0, 16.0), 0.0],
	["12_tunel_cerrado", Vector2(19.5, 12.5), 0.0],
	["13_alta_oeste_mira_sur", Vector2(-12.0, -3.4), 180.0],
	["14_alta_este_mira_sur", Vector2(12.0, -3.4), 180.0],
	["15_escalera_mira_sur", Vector2(5.4, 1.0), 180.0],
	["16_baja_hogar_mira_sur", Vector2(-12.0, 14.0), 180.0],
	["17_baja_puente_mira_sur", Vector2(0.0, 10.0), 180.0],
	["18_baja_mercado_mira_sur", Vector2(12.0, 13.0), 180.0],
	["19_extremo_oeste_mira_oeste", Vector2(-19.0, 14.0), 90.0],
	["20_extremo_este_mira_este", Vector2(19.0, 14.0), -90.0],
	["21_alta_extremo_oeste", Vector2(-19.5, -4.0), 90.0],
	["22_alta_extremo_este", Vector2(19.5, -4.0), -90.0],
	["23_baja_borde_sur_mira_norte", Vector2(-8.0, 18.5), 0.0],
	["24_baja_pie_talud_mira_sur", Vector2(10.0, 6.5), 180.0],
	["25_baja_centro_este_mira_oeste", Vector2(6.0, 15.0), 90.0],
]

var _dir := "user://captura_terrafina_plaza/fotos/"


func _escenario() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6).trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_dir))
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://captura_terrafina_plaza/"
	Flags.nuevo()
	Estado.nuevo()
	root.size = Vector2i(1280, 720)
	await cargar(ESCENA)
	jugador.vida = 9999.0
	await _ir(Vector2(-11.45, -9.4))
	await _foto("01_inicio_casa_de_mid")
	for toma: Array in TOMAS:
		await _ir(toma[1], toma[2])
		await _foto(toma[0])

	# La Casa de Mid: se entra andando por la puerta.
	await _ir(Vector2(-11.45, -9.4))
	await _viajar(KEY_W, "TerraFinaCasaMid")
	await _foto("26_casa_mid_entrada")
	await _ir(Vector2(0.2, -2.2))
	await _foto("27_casa_mid_fondo")
	await _ir(Vector2(0.0, 2.8))
	await _viajar(KEY_S, "TerraFinaPlaza")
	await _foto("28_plaza_al_salir")


func _ir(p: Vector2, giro: float = 0.0) -> void:
	var punto: Vector3 = maqueta.call("punto_maqueta", p.x, p.y)
	punto.y += Terreno3D.relieve_terreno_en(punto)
	maqueta.set("_giro_cam", giro)
	maqueta.set("_yaw_vista", giro)
	var pj := jugador.get("pj") as Node3D
	if pj != null:
		pj.position = punto
	jugador.position = punto
	maqueta.set("_camara_salto", true)
	await avanzar_s(0.8)


## Mantiene la tecla hasta que empieza el viaje y coge la escena nueva.
func _viajar(tecla: Key, nivel: String) -> void:
	var t := Time.get_ticks_msec()
	_tecla(tecla, true)
	while not Niveles.en_curso and Time.get_ticks_msec() - t < 8000:
		await process_frame
	_tecla(tecla, false)
	while Niveles.en_curso and Time.get_ticks_msec() - t < 90000:
		await process_frame
	var llegado := false
	for hijo in root.get_children():
		if not hijo.is_queued_for_deletion() and "nivel" in hijo and String(hijo.get("nivel")) == nivel:
			maqueta = hijo
			lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
			jugador = lanzador.jugador
			llegado = true
	_ok("viaje a " + nivel, llegado)
	await avanzar_s(1.5)


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var ok := root.get_texture().get_image().save_png(_dir + nombre + ".png") == OK
	_ok("foto " + nombre, ok)
