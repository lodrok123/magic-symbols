extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · LA HUIDA SIN TEMBLOR, en la sala de verdad (PtGatipedro):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gatipedro_huida.gd
## Un impacto de fuego asusta a un gato; 15 s con Mid quieta y 15 s persiguiéndole. En ninguna ventana de 1 s hay más de 3 cambios de estado ni
## más de 2 cambios de animación, y el cuerpo no gira a un lado y a otro fotograma a fotograma.

const ESCENA: String = "res://escenas/PruebaPtGatipedro.tscn"
const FUEGO: RuneData = preload("res://nucleo/fire_rune.tres")
const VENTANA: int = 30                     ## fotogramas de 1 s a 30 fps
const GIRO_MINIMO: float = 0.02             ## rad por fotograma que cuentan como giro


func _escenario() -> void:
	kit_de_pruebas = false
	for apodo in ["hambriento", "tramposo", "paseante"]:
		await _caso(apodo)


func _caso(apodo: String) -> void:
	if maqueta != null:
		maqueta.free()
		await avanzar(5)
	await cargar(ESCENA, true)
	await avanzar(10)
	var g: Gatopedro3D = null
	for x in maqueta.get_node("Gatipedro").gatos():
		if x.apodo == apodo:
			g = x
	var celda_mid: Dictionary = {"hambriento": Vector2i(16, 4), "tramposo": Vector2i(25, 5), "paseante": Vector2i(2, 8)}
	colocar_jugador(celda_mid[apodo])
	await avanzar(5)
	g.golpe(Hechizo.construir(FUEGO, {}), Vector3.RIGHT)
	var estados: PackedByteArray = []
	var clips: PackedByteArray = []
	var vaivenes: PackedByteArray = []
	var estado: String = g.estado
	var clip: String = g.pj.animacion_actual
	var yaw: float = g.pj.rumbo()
	var giro_antes: float = 0.0
	var huyo: bool = false
	var vigilo: bool = false
	for i in range(900):
		await process_frame
		if not is_instance_valid(g) or g.muerto:
			break
		if i >= 450:                          # persiguiéndole
			var a: Vector3 = g.position - jugador.position
			a.y = 0.0
			if a.length() > 1.6:
				var p: Vector3 = jugador.position + a.normalized() * 1.1 / 30.0
				if Terreno3D.pisable(Terreno3D.celda_de(p), 0, false, 0, false):
					jugador.position = p
					(jugador.get("pj") as Node3D).position = p
		if i < 6:                             # el propio impacto para lo que estuviera haciendo: la cuenta empieza cuando ya ha encajado el golpe
			estado = g.estado
			clip = g.pj.animacion_actual
		estados.append(1 if g.estado != estado else 0)
		clips.append(1 if g.pj.animacion_actual != clip else 0)
		var giro: float = angle_difference(yaw, g.pj.rumbo())
		vaivenes.append(1 if absf(giro) > GIRO_MINIMO and absf(giro_antes) > GIRO_MINIMO and signf(giro) != signf(giro_antes) else 0)
		huyo = huyo or g.estado == "huye"
		vigilo = vigilo or g.estado == "vigila"
		estado = g.estado
		clip = g.pj.animacion_actual
		yaw = g.pj.rumbo()
		giro_antes = giro
	var me: int = _peor(estados)
	var mc: int = _peor(clips)
	var mv: int = _peor(vaivenes)
	_ok("%s: el fuego le hace huir" % apodo, huyo, "vigiló: %s" % vigilo)
	_ok("%s: como mucho 3 cambios de estado en cualquier segundo" % apodo, me <= 3, "peor %d, total %d" % [me, _suma(estados)])
	_ok("%s: como mucho 2 cambios de animación en cualquier segundo" % apodo, mc <= 2, "peor %d, total %d" % [mc, _suma(clips)])
	_ok("%s: el cuerpo no gira a un lado y a otro" % apodo, mv <= 1, "peor %d, total %d" % [mv, _suma(vaivenes)])


func _peor(v: PackedByteArray) -> int:
	var peor: int = 0
	for i in range(v.size()):
		var n: int = 0
		for j in range(i, mini(i + VENTANA, v.size())):
			n += v[j]
		peor = maxi(peor, n)
	return peor


func _suma(v: PackedByteArray) -> int:
	var n: int = 0
	for x in v:
		n += x
	return n
