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

	_comprobar_cama()
	_comprobar_tamanos()
	# Terra Fina es de antes del Canouro: con la mochila vacía, ni brazal en el antebrazo ni guardia.
	await avanzar(5)
	var brazal := (jugador.get("pj") as Node3D).call("pieza_equipo", Equipo3D.BRAZAL_ID) as Node3D
	_ok("11 sin el Brazal en la mochila no se ve en el antebrazo ni hay guardia", brazal != null and not brazal.visible and not jugador.guardia._activa())
	_comprobar_sin_arco()

	await _andar(0.0, 0.0, 8.0)
	_ok("3 anda hasta el centro de la sala", _en_maqueta().distance_to(Vector2.ZERO) < 0.4, str(_en_maqueta()))
	await _andar(0.0, -2.0, 8.0)
	await _andar(-4.0, -2.0, 5.0)
	# Llega hasta el costado de la cama (x = -2,68 en la sala) y se queda fuera.
	_ok("4 la cama la para", _en_maqueta().x > -2.68 and _en_maqueta().x < -1.8, str(_en_maqueta()))
	_poner(0.8, 1.5)
	await _andar(4.0, 1.5, 4.0)
	_ok("4 la mesa la para", _en_maqueta().x < 2.17, str(_en_maqueta()))
	_poner(3.4, -1.2)
	await _andar(3.4, -4.0, 4.0)
	_ok("4 el hogar la para", _en_maqueta().y > -2.45, str(_en_maqueta()))
	# Los costados, por donde no hay mueble delante: tiene que llegar hasta la pared y quedarse. Al fondo, todo son muebles.
	# Al oeste se sale ya de entre el arcón y el cesto: el margen de la jugadora no encoge con la sala y el paso queda cerrado.
	_poner(-5.0, 1.5)
	await _andar(-9.0, 1.5, 6.0)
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


## La cama de Meshy: está, con la misma escala en los tres ejes, mide de largo lo que dice el guion y apoya en la tarima.
func _comprobar_cama() -> void:
	var cama := maqueta.find_child("CamaMoura", true, false) as Node3D
	_ok("8 está la cama de Meshy", cama != null)
	if cama == null:
		return
	var escala := cama.global_transform.basis.get_scale()
	_ok("8 su escala es la misma en los tres ejes", absf(escala.x - escala.y) < 0.001 and absf(escala.x - escala.z) < 0.001, str(escala))
	var caja := _caja_mundo(cama)
	var largo: float = (maqueta.get_script() as Script).get_script_constant_map()["CAMA_LARGO_U"]
	_ok("8 mide de largo CAMA_LARGO_U (±2 %)", absf(caja.size.z - largo) < largo * 0.02, "%.3f de %.3f u; ancho %.3f, alto %.3f" % [caja.size.z, largo, caja.size.x, caja.size.y])
	var suelo := _tarima_en(Vector3(caja.get_center().x, caja.position.y, caja.end.z - 0.15))
	_ok("8 apoya en la tarima, ni hundida ni flotando", absf(caja.position.y - suelo) < 0.01, "cama %.4f, tarima %.4f" % [caja.position.y, suelo])


## Las medidas van escritas aquí y no salen del guion: son las que hacen que la casa no le quede grande a Mid.
func _comprobar_tamanos() -> void:
	# El suelo de la maqueta mide 12 × 9 m: es la malla más ancha que queda por debajo del piso (sin el plano negro de fuera).
	var ancho := 0.0
	var sala := maqueta.find_child("CasaMid", true, false)
	var piso: float = (maqueta.call("punto_maqueta", 0.0, 0.0) as Vector3).y
	for m: MeshInstance3D in sala.find_children("*", "MeshInstance3D", true, false):
		var c := m.global_transform * m.mesh.get_aabb()
		if c.end.y < piso + 0.005 and c.size.x < 20.0:
			ancho = maxf(ancho, c.size.x)
	var debe := 12.0 / 2.2
	_ok("9 la sala mide de ancho 12 m a 1/2,2 (±2 %)", absf(ancho - debe) < debe * 0.02, "%.3f de %.3f u" % [ancho, debe])
	var cama := maqueta.find_child("CamaMoura", true, false) as Node3D
	var caja := AABB() if cama == null else _caja_mundo(cama)
	_ok("9 la cama no pasa de 1,35 u de largo ni de 1,25 u de alto", cama != null and caja.size.z <= 1.35 and caja.size.y <= 1.25, "largo %.3f, ancho %.3f, alto %.3f" % [caja.size.z, caja.size.x, caja.size.y])


## El arco de caza de la maqueta no se exporta: en su hueco, sobre el cabecero, no queda geometría de la sala (la cama es otro nodo).
func _comprobar_sin_arco() -> void:
	var sala := maqueta.find_child("CasaMid", true, false) as Node3D
	var zona := AABB(Vector3(-5.3, 1.2, -3.5), Vector3(2.8, 0.9, 0.3))     # en metros de sala
	var dentro := 0
	for m: MeshInstance3D in sala.find_children("*", "MeshInstance3D", true, false):
		var t := sala.global_transform.affine_inverse() * m.global_transform
		var caras := m.mesh.get_faces()
		for i in range(0, caras.size(), 3):
			var cara := AABB(t * caras[i], Vector3.ZERO).expand(t * caras[i + 1]).expand(t * caras[i + 2])
			if zona.intersects(cara):
				dentro += 1
	_ok("10 no está el arco de caza sobre la cama", dentro == 0, "%d triángulos en su zona" % dentro)


func _caja_mundo(nodo: Node3D) -> AABB:
	var caja := AABB()
	for m: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
		var c := m.global_transform * m.mesh.get_aabb()
		caja = c if caja.size == Vector3.ZERO else caja.merge(c)
	return caja


## La cara más alta de la sala (sin la cama) justo debajo de `p`, mirando desde un palmo por encima.
func _tarima_en(p: Vector3) -> float:
	var sala := maqueta.find_child("CasaMid", true, false)
	var alto := -INF
	for m: MeshInstance3D in sala.find_children("*", "MeshInstance3D", true, false):
		var caras := m.mesh.get_faces()
		var t := m.global_transform
		for i in range(0, caras.size(), 3):
			var golpe: Variant = Geometry3D.ray_intersects_triangle(Vector3(p.x, p.y + 0.08, p.z), Vector3.DOWN, t * caras[i], t * caras[i + 1], t * caras[i + 2])
			if golpe != null:
				alto = maxf(alto, (golpe as Vector3).y)
	return alto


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
