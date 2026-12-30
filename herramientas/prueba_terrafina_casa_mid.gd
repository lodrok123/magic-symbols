extends "res://herramientas/escenario_base.gd"
## La Casa de Mid (fase 2 de Terra Fina): se entra andando desde la plaza por la puerta, dentro no se atraviesan paredes ni muebles,
## el agua queda en el suelo y al salir se aparece delante de la casa, sin rebotar.
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_terrafina_casa_mid
## No escribe en la partida de Pablo: la carpeta de guardado se desvía (los viajes autoguardan).

const PLAZA := "res://escenas/PrototipoTerraFinaPlaza.tscn"


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	Partida.carpeta = "user://prueba_terrafina_casa_mid/"
	Flags.nuevo()
	Estado.nuevo()
	await cargar(PLAZA)
	if jugador == null:
		return
	jugador.vida = 9999.0

	_ok("1 en la plaza está la salida a la casa", _salida_a("TerraFinaCasaMid:inicio"))
	await _andar(-11.45, -12.0, 6.0)
	var dentro := await _esperar_nivel("TerraFinaCasaMid")
	_ok("1 andando hasta la puerta se entra en la Casa de Mid", dentro)
	if not dentro:
		return
	_ok("2 se aparece delante de la puerta, por dentro", _en_maqueta().distance_to(Vector2(0.0, 3.3)) < 0.3, str(_en_maqueta()))
	await avanzar_s(1.0)
	_ok("2 no rebota a la calle", _nivel() == "TerraFinaCasaMid")
	var sala := maqueta.find_child("CasaMid", true, false)
	var triangulos := 0
	if sala != null:
		for m: MeshInstance3D in sala.find_children("*", "MeshInstance3D", true, false):
			triangulos += m.mesh.get_faces().size() / 3
	_ok("2 la sala cuelga y tiene geometría", triangulos > 10000, "%d triángulos" % triangulos)

	await _andar(0.0, 0.0, 8.0)
	_ok("3 anda hasta el centro de la sala", _en_maqueta().distance_to(Vector2.ZERO) < 0.4, str(_en_maqueta()))
	await _andar(0.0, -2.0, 8.0)
	await _andar(-4.0, -2.0, 5.0)
	_ok("4 la cama la para", _en_maqueta().x > -2.72, str(_en_maqueta()))
	_poner(0.8, 1.5)
	await _andar(4.0, 1.5, 4.0)
	_ok("4 la mesa la para", _en_maqueta().x < 2.17, str(_en_maqueta()))
	_poner(3.4, -1.2)
	await _andar(3.4, -4.0, 4.0)
	_ok("4 el hogar la para", _en_maqueta().y > -2.45, str(_en_maqueta()))
	# Los costados, por donde no hay mueble delante: tiene que llegar hasta la pared y quedarse. Al fondo, todo son muebles.
	_poner(-2.0, 1.4)
	await _andar(-9.0, 1.4, 6.0)
	_ok("5 la pared oeste la para", _en_maqueta().x > -5.9 and _en_maqueta().x < -5.0, str(_en_maqueta()))
	_poner(2.0, 0.0)
	await _andar(9.0, 0.0, 6.0)
	_ok("5 la pared este la para", _en_maqueta().x < 5.9 and _en_maqueta().x > 5.0, str(_en_maqueta()))
	_poner(-1.2, -2.0)
	await _andar(-1.2, -6.0, 5.0)
	_ok("5 el fondo la para", _en_maqueta().y > -4.45, str(_en_maqueta()))
	_poner(3.0, 3.0)
	await _andar(3.0, 6.0, 4.0)
	_ok("5 la fachada, al lado de la puerta, la para", _en_maqueta().y < 4.62 and _nivel() == "TerraFinaCasaMid", str(_en_maqueta()))

	_poner(0.5, 0.5)
	await avanzar(10)
	var antes := Terreno3D.estados.cuantas(EstadosSuelo3D.MOJADA)
	lanzador.tinta.actual = lanzador.tinta.maxima
	lanzar("agua", ["suelo"], Vector3.RIGHT)
	await avanzar_s(1.5)
	_ok("6 el agua moja el suelo de la casa", Terreno3D.estados.cuantas(EstadosSuelo3D.MOJADA) > antes)

	_ok("7 dentro está la salida a la plaza", _salida_a("TerraFinaPlaza:casa_mid"))
	_poner(0.0, 2.6)
	await _andar(0.0, 6.0, 6.0)
	var fuera := await _esperar_nivel("TerraFinaPlaza")
	_ok("7 por la puerta se vuelve a la plaza", fuera)
	if not fuera:
		return
	_ok("7 se aparece delante de la Casa de Mid", _en_maqueta().distance_to(Vector2(-11.45, -9.3)) < 0.3, str(_en_maqueta()))
	await avanzar_s(1.0)
	_ok("7 no rebota dentro", _nivel() == "TerraFinaPlaza")


func _salida_a(destino: String) -> bool:
	for s in get_nodes_in_group("salida_nivel"):
		if String(s.get("destino")) == destino:
			return true
	return false


func _nivel() -> String:
	return String(maqueta.get("nivel")) if is_instance_valid(maqueta) else ""


## Espera a que termine el viaje y vuelve a coger la escena, la jugadora y el lanzador. false si no hubo viaje a ese nivel.
func _esperar_nivel(nombre: String) -> bool:
	var t := Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t < 90000:
		await process_frame
	for hijo in root.get_children():
		if not hijo.is_queued_for_deletion() and "nivel" in hijo and String(hijo.get("nivel")) == nombre:
			maqueta = hijo
			lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
			jugador = lanzador.jugador
			await avanzar(10)
			return true
	return false


## Anda con las teclas hacia un punto de la maqueta (cámara mirando al norte), hasta llegar, agotar `max_s` o empezar un viaje.
func _andar(x: float, z: float, max_s: float) -> void:
	var inicio: float = reloj.t
	while reloj.t - inicio < max_s and not Niveles.en_curso:
		var d := Vector2(x, z) - _en_maqueta()
		if d.length() < 0.25:
			break
		_tecla(KEY_W, d.y < -0.15)
		_tecla(KEY_S, d.y > 0.15)
		_tecla(KEY_A, d.x < -0.15)
		_tecla(KEY_D, d.x > 0.15)
		await process_frame
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_tecla(k, false)
	await avanzar(2)


func _poner(x: float, z: float) -> void:
	var p: Vector3 = maqueta.call("punto_maqueta", x, z)
	(jugador.get("pj") as Node3D).position = p
	jugador.position = p


func _en_maqueta() -> Vector2:
	var cero: Vector3 = maqueta.call("punto_maqueta", 0.0, 0.0)
	var uno: Vector3 = maqueta.call("punto_maqueta", 1.0, 0.0)
	var k := uno.x - cero.x
	return Vector2((jugador.position.x - cero.x) / k, (jugador.position.z - cero.z) / k)
