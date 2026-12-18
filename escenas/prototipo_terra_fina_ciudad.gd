extends "res://presentacion/prueba_test2.gd"

const GRANITO := Color("#817f71")
const JUNTA := Color("#55564b")
const TEJA := Color("#a44f35")
const MADERA := Color("#554032")
const MUSGO_CIUDAD := Color("#566638")
const FAROL := Color("#ffb85a")
const CUEVAS_OESTE := [
	Vector2i(4, 5), Vector2i(5, 7), Vector2i(4, 9), Vector2i(3, 11),
	Vector2i(4, 13), Vector2i(5, 17), Vector2i(5, 19), Vector2i(4, 21),
	Vector2i(7, 25), Vector2i(8, 27),
]
const CUEVAS_ESTE := [
	Vector2i(27, 5), Vector2i(29, 7), Vector2i(28, 9), Vector2i(28, 11),
	Vector2i(30, 13), Vector2i(30, 15), Vector2i(30, 18), Vector2i(31, 20),
	Vector2i(28, 25),
]
# (x, altura, z), desde la boca oeste hasta la este por detrás de Giamonios.
const CRESTA_VALLE := [
	Vector3(13, 3, 70), Vector3(6, 9, 58), Vector3(-1, 14, 47),
	Vector3(-3, 20, 35), Vector3(-7, 23, 22), Vector3(-4, 25, 7),
	Vector3(10, 28, -10), Vector3(22, 24, -19), Vector3(35, 29, -23),
	Vector3(48, 34, -22), Vector3(62, 28, -15), Vector3(75, 24, -4),
	Vector3(82, 20, 11), Vector3(84, 23, 25), Vector3(83, 18, 38),
	Vector3(80, 14, 49), Vector3(76, 8, 60), Vector3(70, 3, 70),
]
const CASAS_TEJA := [
	Vector2i(12, 20), Vector2i(8, 17), Vector2i(12, 12), Vector2i(6, 10),
	Vector2i(24, 6), Vector2i(29, 11), Vector2i(27, 19), Vector2i(26, 22),
	Vector2i(12, 27), Vector2i(10, 20), Vector2i(10, 12), Vector2i(11, 9),
	Vector2i(11, 6), Vector2i(22, 6), Vector2i(20, 11), Vector2i(30, 12),
	Vector2i(26, 17), Vector2i(29, 22),
]
const ACADEMIA := Vector2i(25, 11)
const BANCALES_CIUDAD := [
	Vector2i(6, 24), Vector2i(7, 24), Vector2i(6, 23), Vector2i(7, 23),
	Vector2i(5, 16), Vector2i(6, 16), Vector2i(7, 16),
	Vector2i(24, 20), Vector2i(25, 20), Vector2i(24, 19), Vector2i(25, 19),
	Vector2i(24, 25), Vector2i(25, 25), Vector2i(24, 26),
]
const ROBLE := preload("res://arte/piloto_v7/roble_hito.glb")
const HELECHO := preload("res://arte/piezas/helecho.tscn")
const ROSTRO := preload("res://arte/identidad_cueva/rostro_giamonios.glb")

var _materiales_ciudad: Dictionary = {}
var _panoramica: Camera3D


func _ready() -> void:
	super._ready()
	var ciudad := Node3D.new()
	ciudad.name = "Ciudad"
	add_child(ciudad)
	_montar_montana(ciudad)
	for celda in CUEVAS_OESTE:
		_cueva_en_ladera(ciudad, celda, Vector2i.RIGHT)
	for celda in CUEVAS_ESTE:
		_cueva_en_ladera(ciudad, celda, Vector2i.LEFT)
	for celda in CASAS_TEJA:
		_casa_teja(_solar(ciudad, celda, "CasaTeja"))
	var academia := _solar(ciudad, ACADEMIA, "Academia")
	for x in [-1, 1]:
		_bloqueadas[ACADEMIA + Vector2i(x, 0)] = true
	_montar_academia(academia)
	_vestir_plaza(ciudad)
	for celda in BANCALES_CIUDAD:
		_bancal(_solar(ciudad, celda, "Bancal"))
	_vestir_riberas(ciudad)
	_montar_giamonios(ciudad)
	_montar_panoramica()


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_M and _panoramica != null:
		if _panoramica.current:
			_camara.make_current()
		else:
			_panoramica.make_current()
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(evento)


func _solar(ciudad: Node3D, celda: Vector2i, nombre: String) -> Node3D:
	_bloqueadas[celda] = true
	var solar := Node3D.new()
	solar.name = "%s_%d_%d" % [nombre, celda.x, celda.y]
	solar.position = _centro_celda(celda, ALTO)
	ciudad.add_child(solar)
	return solar


func _material_ciudad(color: Color) -> StandardMaterial3D:
	if not _materiales_ciudad.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.87
		material.emission_enabled = color == FAROL
		material.emission = color
		_materiales_ciudad[color] = material
	return _materiales_ciudad[color]


func _malla_ciudad(padre: Node3D, malla: Mesh, centro: Vector3, color: Color) -> MeshInstance3D:
	var pieza := MeshInstance3D.new()
	pieza.mesh = malla
	pieza.position = centro
	pieza.material_override = _material_ciudad(color)
	padre.add_child(pieza)
	return pieza


func _bloque_ciudad(padre: Node3D, centro: Vector3, tamano: Vector3, color: Color) -> MeshInstance3D:
	var caja := BoxMesh.new()
	caja.size = tamano
	return _malla_ciudad(padre, caja, centro, color)


func _roca_ciudad(padre: Node3D, centro: Vector3, radios: Vector3, semilla: int) -> MeshInstance3D:
	var roca := MeshInstance3D.new()
	roca.mesh = Titan3D.malla_blob(radios, semilla, 0.16, 16, MUSGO_CIUDAD, GRANITO)
	var material := _material_ciudad(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	roca.material_override = material
	roca.position = centro
	padre.add_child(roca)
	return roca


func _tejado(padre: Node3D, centro: Vector3, ancho: float, fondo: float, alto: float) -> void:
	var prisma := PrismMesh.new()
	prisma.size = Vector3(ancho, alto, fondo)
	_malla_ciudad(padre, prisma, centro, TEJA)
	for fila in range(5):
		var fraccion := (float(fila) + 0.5) / 5.0
		for lado in [-1.0, 1.0]:
			var desplazamiento := Vector3(lado * ancho * fraccion * 0.5, alto * (0.5 - fraccion) + 0.035, 0)
			var hilada := _bloque_ciudad(padre, centro + desplazamiento, Vector3(0.055, 0.04, fondo + 0.04), TEJA.lightened(0.12))
			hilada.rotation.z = -lado * atan2(alto, ancho * 0.5)


func _casa_teja(casa: Node3D) -> void:
	_bloque_ciudad(casa, Vector3(0, 0.83, 0), Vector3(2.0, 1.66, 1.8), GRANITO)
	for fila in range(1, 5):
		_bloque_ciudad(casa, Vector3(0, fila * 0.30, 0.903), Vector3(1.98, 0.027, 0.018), JUNTA)
	_tejado(casa, Vector3(0, 2.0, 0), 2.25, 2.06, 0.72)
	_bloque_ciudad(casa, Vector3(-0.43, 0.48, 0.93), Vector3(0.44, 0.96, 0.10), MADERA)
	_bloque_ciudad(casa, Vector3(0.47, 1.08, 0.94), Vector3(0.34, 0.38, 0.11), JUNTA)
	_bloque_ciudad(casa, Vector3(0.47, 1.08, 1.0), Vector3(0.23, 0.27, 0.025), FAROL.darkened(0.25))
	_bloque_ciudad(casa, Vector3(0.66, 2.02, -0.51), Vector3(0.25, 0.75, 0.28), GRANITO.darkened(0.12))


func _cueva_en_ladera(ciudad: Node3D, celda: Vector2i, hacia_valle: Vector2i) -> void:
	var casa := _solar(ciudad, celda, "CasaCueva")
	casa.rotation.y = hacia_valle.x * PI * 0.5
	for fondo in [1, 2]:
		var trasera: Vector2i = celda - hacia_valle * fondo
		if _letra(trasera) in [".", "v", "g"]:
			_bloqueadas[trasera] = true
	var semilla := celda.x * 17 + celda.y
	# Los afloramientos suben hacia la falda. La boca queda abierta hasta la puerta retranqueada.
	_roca_ciudad(casa, Vector3(0, 1.5, -3.60), Vector3(3.0, 3.8, 3.0), semilla)
	_roca_ciudad(casa, Vector3(0.15, 2.24, -0.70), Vector3(1.72, 0.94, 1.46), semilla + 1)
	_bloque_ciudad(casa, Vector3(0, 0.62, -0.66), Vector3(1.31, 1.24, 0.16), JUNTA.darkened(0.22))
	_bloque_ciudad(casa, Vector3(-0.12, 0.55, -0.54), Vector3(0.71, 1.10, 0.09), MADERA)
	_bloque_ciudad(casa, Vector3(0, 0.04, 0.05), Vector3(1.18, 0.09, 1.42), GRANITO.darkened(0.18))
	_bloque_ciudad(casa, Vector3(0.48, 0.82, 0.16), Vector3(0.13, 0.23, 0.10), FAROL)
	for lado in [-1.0, 1.0]:
		_roca_ciudad(casa, Vector3(lado * 1.07, 0.68, -0.59), Vector3(0.53, 1.13, 1.48), semilla + int(lado) * 2)
		_bloque_ciudad(casa, Vector3(lado * 0.68, 0.40, 0.69), Vector3(0.24, 0.81, 0.27), GRANITO)
	for tramo in range(7):
		var angulo := (float(tramo) + 0.5) * PI / 7.0
		var centro := Vector3(cos(angulo) * 0.68, 0.77 + sin(angulo) * 0.71, 0.69)
		var dovela := _bloque_ciudad(casa, centro, Vector3(0.33, 0.27, 0.31), GRANITO.lightened(0.08))
		dovela.rotation.z = angulo - PI * 0.5


func _montar_academia(academia: Node3D) -> void:
	_bloque_ciudad(academia, Vector3(0, 1.29, -0.38), Vector3(5.4, 2.58, 2.75), GRANITO)
	_tejado(academia, Vector3(0, 2.96, -0.38), 5.7, 2.95, 0.81)
	_bloque_ciudad(academia, Vector3(0, 2.30, -0.85), Vector3(1.60, 4.60, 1.36), GRANITO.darkened(0.06))
	_bloque_ciudad(academia, Vector3(0, 0.94, 1.12), Vector3(1.05, 1.60, 0.26), MADERA)
	_tejado(academia, Vector3(0, 1.98, 1.02), 1.65, 1.13, 0.44)
	for escalon in range(4):
		var altura := (4 - escalon) * 0.085
		_bloque_ciudad(academia, Vector3(0, altura * 0.5, 1.23 + escalon * 0.26), Vector3(1.7 + escalon * 0.11, altura, 0.27), GRANITO.lightened(0.12))
	for lado in [-1.0, 1.0]:
		_bloque_ciudad(academia, Vector3(lado * 0.38, 3.92, -0.155), Vector3(0.34, 0.63, 0.06), JUNTA)
		_bloque_ciudad(academia, Vector3(lado * 1.81, 1.54, 1.02), Vector3(0.41, 0.58, 0.08), JUNTA)
		_bloque_ciudad(academia, Vector3(lado * 0.61, 4.71, -0.38), Vector3(0.32, 0.32, 0.42), GRANITO)
	_tejado(academia, Vector3(0, 4.81, -0.84), 1.65, 1.43, 0.39)


func _vestir_plaza(ciudad: Node3D) -> void:
	var plaza := Node3D.new()
	plaza.name = "PlazaAcademia"
	plaza.position = _centro_celda(Vector2i(25, 14), ALTO)
	ciudad.add_child(plaza)
	for fila in range(-4, 5):
		for columna in range(-4, 5):
			var tono := float(posmod(fila * 5 + columna * 7, 6)) * 0.018
			var centro := Vector3((columna + 0.20 * posmod(fila, 2)) * 0.66, 0.015, fila * 0.53)
			_bloque_ciudad(plaza, centro, Vector3(0.64, 0.035, 0.51), GRANITO.lightened(tono))
	for celda in [Vector2i(23, 13), Vector2i(28, 14)]:
		var puesto := _solar(ciudad, celda, "Puesto")
		_bloque_ciudad(puesto, Vector3(0, 0.44, 0), Vector3(1.35, 0.80, 0.68), MADERA)
		for lado in [-1.0, 1.0]:
			_bloque_ciudad(puesto, Vector3(lado * 0.64, 0.82, 0), Vector3(0.09, 1.64, 0.10), MADERA)
		_bloque_ciudad(puesto, Vector3(0, 1.61, 0), Vector3(1.57, 0.06, 1.08), TEJA.lightened(0.16)).rotation.x = 0.18
		for cesta in range(3):
			_bloque_ciudad(puesto, Vector3((cesta - 1) * 0.37, 0.91, 0.16), Vector3(0.30, 0.15, 0.28), MADERA.lightened(0.27))


func _bancal(huerto: Node3D) -> void:
	_bloque_ciudad(huerto, Vector3(0, 0.12, 0), Vector3(2.17, 0.25, 2.12), JUNTA)
	_bloque_ciudad(huerto, Vector3(0, 0.25, 0), Vector3(1.99, 0.10, 1.95), MADERA)
	for hilada in range(4):
		var x := (hilada - 1.5) * 0.52
		var piedra := GRANITO.lightened(hilada * 0.028)
		_bloque_ciudad(huerto, Vector3(x, 0.24, 1.04), Vector3(0.50, 0.23, 0.18), piedra)
		var surco := Color("#6a7c43").lightened(hilada * 0.025)
		for planta in range(3):
			_bloque_ciudad(huerto, Vector3(x, 0.35, (planta - 1) * 0.60), Vector3(0.31, 0.20, 0.35), surco).rotation.y = 0.22 * (planta - 1)


func _poner_puente_fijo(celda: Vector2i) -> void:
	# Las casillas b conservan el tránsito y el cauce inferior del motor.
	# Una sola malla de puente cubre cada hilera contigua.
	if _letra(celda + Vector2i.LEFT) == "b":
		return
	var ancho := 1
	while _letra(celda + Vector2i(ancho, 0)) == "b":
		ancho += 1
	var puente := Node3D.new()
	puente.name = "PuentePiedra_%d" % celda.y
	puente.position = _centro_celda(celda, ALTO) + Vector3((ancho - 1) * S * 0.5, 0, 0)
	_props.add_child(puente)
	var luz := ancho * S * 0.5 + 0.20
	_bloque_ciudad(puente, Vector3(0, -0.14, 0), Vector3(luz * 2.0, 0.27, S), GRANITO)
	for tramo in range(13):
		var x := lerpf(-luz, luz, (float(tramo) + 0.5) / 13.0)
		var arco := sqrt(1.0 - pow(x / luz, 2.0))
		var base := -0.95 + arco * 0.66
		var alto_piedra := -0.25 - base
		_bloque_ciudad(puente, Vector3(x, base + alto_piedra * 0.5, 0), Vector3(luz * 2.0 / 13.0, alto_piedra, S * 0.91), GRANITO.darkened(0.17))
		for lado in [-1.0, 1.0]:
			_bloque_ciudad(puente, Vector3(x, 0.14, lado * 1.05), Vector3(luz * 2.0 / 13.0 - 0.025, 0.29, 0.22), GRANITO.lightened(0.08))


func _vestir_riberas(ciudad: Node3D) -> void:
	for celda in [Vector2i(11, 25), Vector2i(13, 21), Vector2i(20, 21), Vector2i(16, 14), Vector2i(19, 8), Vector2i(11, 5),
			Vector2i(10, 27), Vector2i(12, 24), Vector2i(12, 18), Vector2i(9, 14), Vector2i(8, 9),
			Vector2i(8, 5), Vector2i(21, 18), Vector2i(22, 24), Vector2i(23, 27), Vector2i(26, 25),
			Vector2i(28, 19), Vector2i(29, 16), Vector2i(27, 8), Vector2i(23, 4)]:
		var helecho := HELECHO.instantiate() as Node3D
		helecho.position = _centro_celda(celda, ALTO)
		ciudad.add_child(helecho)
	for celda in [Vector2i(6, 22), Vector2i(28, 13), Vector2i(10, 5), Vector2i(7, 13), Vector2i(22, 25), Vector2i(27, 7)]:
		var arbol := ROBLE.instantiate() as Node3D
		arbol.position = _centro_celda(celda, ALTO)
		ciudad.add_child(arbol)


func _montar_montana(ciudad: Node3D) -> void:
	# Una banda continua de roca con ladera exterior y talud interior. Los dos
	# extremos bajan hacia la entrada del valle, sin cerrar la boca del sur.
	var perfil := [
		Vector2(-1.25, 0.0), Vector2(-0.88, 0.24), Vector2(-0.53, 0.64),
		Vector2(-0.19, 0.89), Vector2(0.0, 1.0), Vector2(0.28, 0.78),
		Vector2(0.49, 0.51), Vector2(0.72, 0.23), Vector2(1.0, 0.0),
	]
	var eje := PackedVector3Array()
	for i in range(CRESTA_VALLE.size() - 1):
		var inicio: Vector3 = CRESTA_VALLE[i]
		var fin: Vector3 = CRESTA_VALLE[i + 1]
		var antes: Vector3 = CRESTA_VALLE[maxi(i - 1, 0)]
		var despues: Vector3 = CRESTA_VALLE[mini(i + 2, CRESTA_VALLE.size() - 1)]
		for tramo in range(3):
			eje.append(inicio.cubic_interpolate(fin, antes, despues, float(tramo) / 3.0))
	eje.append(CRESTA_VALLE.back())
	var ruido := FastNoiseLite.new()
	ruido.seed = 813
	ruido.frequency = 0.13
	var superficie := SurfaceTool.new()
	superficie.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Caras planas sobre planos anchos para que la montaña conserve la lectura de granito estilizado.
	superficie.set_smooth_group(-1)
	for fila in range(eje.size()):
		var centro := eje[fila]
		var direccion := eje[mini(fila + 1, eje.size() - 1)] - eje[maxi(fila - 1, 0)]
		var interior := Vector3(-direccion.z, 0, direccion.x).normalized()
		var ancho := lerpf(14.5, 6.0, smoothstep(13.0, 70.0, centro.z))
		for punto: Vector2 in perfil:
			var pos := Vector3(centro.x, ALTO - 0.45, centro.z) + interior * punto.x * ancho
			var relieve := ruido.get_noise_2d(pos.x, pos.z)
			pos.y += (centro.y + 3.2 * relieve) * punto.y
			var vegetacion := clampf(0.32 + punto.y * 0.25 + 0.65 * relieve, 0.08, 0.86)
			superficie.set_color(GRANITO.lerp(MUSGO_CIUDAD, vegetacion))
			superficie.add_vertex(pos)
	var columnas := perfil.size()
	for fila in range(eje.size() - 1):
		for columna in range(columnas - 1):
			var a := fila * columnas + columna
			var b := a + columnas
			for indice in [a, b, b + 1, a, b + 1, a + 1]:
				superficie.add_index(indice)
	superficie.generate_normals()
	var montana := _malla_ciudad(ciudad, superficie.commit(), Vector3.ZERO, Color.WHITE)
	montana.name = "MontanaDelValle"
	# La roca de las laderas y las cabezas de granito comparten el material de color por vértice.
	_material_ciudad(Color.WHITE).vertex_color_use_as_albedo = true


func _montar_giamonios(ciudad: Node3D) -> void:
	var titan := Node3D.new()
	titan.name = "Giamonios"
	titan.position = Vector3(35, ALTO, -4.5)
	ciudad.add_child(titan)
	# La cadera queda atrás, el torso se adelanta y la mano descansa sobre la rodilla del este.
	_roca_ciudad(titan, Vector3(-1, 6, -16), Vector3(13, 9, 12), 72)
	_roca_ciudad(titan, Vector3(0, 13, -12), Vector3(12, 12, 10), 85).rotation.z = -0.18
	_roca_ciudad(titan, Vector3(2, 21, -8), Vector3(13, 10, 9), 101).rotation.z = -0.23
	_roca_ciudad(titan, Vector3(-14, 10, -5), Vector3(10, 10, 12), 54).rotation.x = 0.35
	_roca_ciudad(titan, Vector3(16, 9, -1), Vector3(10, 12, 11), 108).rotation.x = -0.30
	_roca_ciudad(titan, Vector3(12, 20, -8), Vector3(4, 5, 8), 42).rotation.x = -0.32
	_roca_ciudad(titan, Vector3(16, 20, -2), Vector3(4, 1.9, 4), 20)
	for dedo in range(4):
		_roca_ciudad(titan, Vector3(13.4 + dedo * 1.7, 19.5, 1.0), Vector3(0.8, 0.9, 2.25), 90 + dedo).rotation.x = 0.46
	_roca_ciudad(titan, Vector3(4, 27, -5), Vector3(6, 6, 5), 84)
	var rostro := ROSTRO.instantiate() as Node3D
	rostro.position = Vector3(5, 21, -1.95)
	rostro.rotation_degrees = Vector3(18, 19, -10)
	rostro.scale = Vector3.ONE * 3.5
	titan.add_child(rostro)


func _montar_panoramica() -> void:
	_panoramica = Camera3D.new()
	_panoramica.name = "PanoramicaCiudad"
	_panoramica.fov = 51.0
	add_child(_panoramica)
	_panoramica.position = Vector3(37, 58, 112)
	_panoramica.look_at(Vector3(39, 9, 25))
