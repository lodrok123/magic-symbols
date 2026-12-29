extends "res://herramientas/escenario_base.gd"
## 27/12: capturas del loberno nuevo (arte/modelos/loberno_fraga.glb) en un nivel real (Bosque02Prototipo01, con su Combate3D y la cámara del juego), y del anterior
## (emberheart.glb) en el mismo sitio para comparar el tamaño. Guarda en docs/conceptos/loberno/juego/. Necesita ventana (no vale --headless):
##   tools\Godot_v4.7.2-stable_win64.exe --position -2500,-1500 --resolution 1600x900 --fixed-fps 30 --path . --script res://herramientas/captura_loberno_fraga.gd
## Con `-- arena` al final, lo mismo sobre el suelo despejado de la ArenaCombate (se ven los pies y la sombra); las fotos salen con el prefijo `arena_`.

const SALIDA: String = "res://docs/conceptos/loberno/juego/"

var _g: Combate3D = null
var _j: Jugador3D = null
var _arena: bool = false


func _escenario() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	_arena = "arena" in OS.get_cmdline_user_args()
	await cargar("res://escenas/PruebaArenaCombate.tscn" if _arena else "res://escenas/PruebaBosque02Prototipo01.tscn", true)
	if maqueta == null or lanzador == null:
		return
	_j = jugador as Jugador3D
	var lobos: Array = []
	for n in get_nodes_in_group("combate3d"):
		var c := n as Combate3D
		if c == null or c.pj == null:
			continue
		c.process_mode = Node.PROCESS_MODE_DISABLED
		if c.pj.id == "loberno":
			lobos.append(c)
	if _arena:
		var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
		for id in ["tumba_arena", "mouro_arena", "compana_arena"]:
			var m: Node = z.nodo(id) if z != null else null
			if m != null and not m is Combate3D:
				m.queue_free()
		for c in get_nodes_in_group("combate3d"):
			(c as Combate3D).retirar()
		await avanzar(5)
		lobos = [_nuevo_en_la_arena()]
	_ok("hay lobernos en el nivel", not lobos.is_empty(), "%d" % lobos.size())
	if lobos.is_empty():
		return
	_g = lobos[0]
	_g.process_mode = Node.PROCESS_MODE_DISABLED    # quieto para las poses (el de la arena se crea despues del bucle)
	_g.health = 1.0e6
	_g.vida_max = 1.0e6
	_j.vida = 1.0e6
	var base: Vector3 = _g.position
	var cel: Vector2i = Terreno3D.celda_de(base)
	_ok("la jugadora se coloca junto al loberno", true, "casilla del loberno %s" % str(cel))
	await _jugadora_a(3.0)
	await avanzar_s(2.0)
	var pj: Pj3D = _g.pj
	print("MEDIDA alto %.3f  escala %.4f  pos pj %s  combate %s  ojos %s" % [pj.alto_modelo() * pj.scale.y, pj.scale.y, pj.position, _g.position, str(pj.material_ojos() != null)])

	# --- poses (con la IA parada), de perfil respecto a la cámara
	var casos: Array = [
		["01_idle", "andar_marcha", "Idle", 0.0, 0.0, 0.8],
		["02_andando", "andar_marcha", "Run_Alt", 1.15, 0.0, 0.5],
		["03_acechando", "andar_acecho", "Creep", 0.32, 1.0, 0.9],
		["04_corriendo", "correr_marcha", "Gallop", 2.5, 0.0, 0.45],
	]
	for c in casos:
		await _pose(c)
		print("MEDIDA %s  hueso pie %s  suelo %.3f" % [c[0], str(pj.hueso_ahora("FF.L").origin), pj.global_position.y])
		await _foto(String(c[0]), false)
		await _foto(String(c[0]) + "_cerca", true)
	# de frente y en tres cuartos, quieto
	await _pose(casos[0])
	var yaw: float = pj.rotation.y
	pj.rotation.y = yaw - PI * 0.5
	await avanzar(3)
	await _foto("01b_idle_de_cara_cerca", true)
	pj.rotation.y = yaw + PI
	await avanzar(3)
	await _foto("01c_idle_otro_lado_cerca", true)
	pj.rotation.y = yaw

	# --- comparación de tamaño: el anterior en el mismo sitio y la misma cámara, y los dos juntos
	var viejo: Pj3D = maqueta.call("_personaje", ["emberheart"], base)
	if viejo != null:
		viejo.set_alto(0.75)
		viejo.set_rol_visual("enemigo")
		viejo.rotation.y = yaw
		viejo.visible = true
		pj.visible = false
		await avanzar(20)
		await _foto("00_anterior_idle", false)
		await _foto("00_anterior_idle_cerca", true)
		pj.visible = true
		var lado: Vector3 = root.get_camera_3d().global_transform.basis.z
		lado.y = 0.0
		viejo.position = base - lado.normalized() * 1.1
		await avanzar(10)
		await _foto("00_los_dos", false)
		await _foto("00_los_dos_cerca", true)
		viejo.queue_free()
	await avanzar(3)

	# --- con la IA de verdad: agazapado, salto, mordisco, golpe y muerte
	_g.process_mode = Node.PROCESS_MODE_INHERIT
	_g._salto.cd = 100.0                 # que no salte mientras se coloca a la jugadora
	await _jugadora_a(4.5)
	CoordinadorEncuentro.reiniciar()
	_g._salto.cd = 0.0
	if _g._salto.fase == LobernoSalto.Fase.LIBRE and not _g._salto.intentar(Vector2(_j.position.x - _g.position.x, _j.position.z - _g.position.z).length()):
		_aviso("el salto no sale solo aqui: se fuerza para la foto")
		_g._salto._empezar(_j)
	if await _hasta_fase(LobernoSalto.Fase.AGAZAPADO, 6.0):
		await avanzar(10)
		await _foto("05_agazapado", false)
		await _foto("05_agazapado_cerca", true)
	if await _hasta_fase(LobernoSalto.Fase.VUELO, 3.0):
		await avanzar(4)
		await _foto("06_salto", false)
		await _foto("06_salto_cerca", true)
	await _hasta_fase(LobernoSalto.Fase.DESCANSO, 2.0)
	await avanzar(3)
	await _foto("07_cae", false)
	await _hasta_fase(LobernoSalto.Fase.LIBRE, 3.0)
	_g._salto.cd = 100.0
	await _jugadora_a(1.0)
	var t0: float = reloj.t
	while reloj.t - t0 < 5.0 and not _g._golpe_pendiente:
		await avanzar(1)
	await avanzar(8)
	await _foto("08_mordisco", false)
	await _foto("08_mordisco_cerca", true)
	await avanzar_s(1.5)
	_g.receive_damage(5.0)
	await avanzar(5)
	await _foto("09_golpeado", false)
	await _foto("09_golpeado_cerca", true)
	await avanzar_s(1.0)
	_g.receive_damage(1.0e9)
	await avanzar(24)
	await _foto("10_muerto", false)
	await _foto("10_muerto_cerca", true)


## Un loberno en el sur despejado de la arena (como `prueba_loberno_salto`).
func _nuevo_en_la_arena() -> Combate3D:
	var c := Vector2i(14, 11)
	var r: Dictionary = {"clase": "combate", "id": "loberno", "casa": Terreno3D.centro_de(c, Terreno3D.y_pies(c)), "nombre_nodo": "P_loberno", "nombre": "loberno",
		"debil": "", "resiste": "", "fijo": false, "quieto": false, "premia_tinta": true, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": false, "coraza": ""}
	return Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)


## Deja a la jugadora a `dist` u del loberno, en la primera dirección de las cuatro con suelo libre.
func _jugadora_a(dist: float) -> void:
	var p: Vector3 = _g.position
	for d in [Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		var q: Vector3 = p + (d as Vector3) * dist
		if Terreno3D.linea_libre(p, q) and _g._puede_estar(p + (d as Vector3) * minf(dist, 1.0)):
			colocar_jugador(Terreno3D.celda_de(q))
			_j.global_position = Vector3(q.x, _j.global_position.y, q.z)
			break
	await avanzar(20)


func _pose(c: Array) -> void:
	var pj: Pj3D = _g.pj
	var vista: Vector3 = -root.get_camera_3d().global_transform.basis.z
	vista.y = 0.0
	var lateral: Vector3 = vista.normalized().cross(Vector3.UP)
	pj.rotation.y = atan2(lateral.x, lateral.z)
	var m: MarchaCuadrupedo3D = _g._marcha
	if m != null:
		m.velocidad = float(c[3])
		m.agachado = float(c[4])
		m.mirar_yaw = 0.0
	pj.arbol().pedir(String(c[1]), String(c[2]), {"mezcla": 0.05, "ya": true})
	pj.animacion_actual = String(c[2])
	pj.set_velocidad_animacion(1.0, false)
	await avanzar_s(float(c[5]))


func _hasta_fase(f: int, max_s: float) -> bool:
	var t0: float = reloj.t
	while reloj.t - t0 < max_s:
		if _g._salto.fase == f:
			return true
		await avanzar(1)
	_aviso("no llegó a la fase %d" % f)
	return false


## `cerca`: la misma inclinación de la cámara del juego, acercada al loberno (no avanza el tiempo del juego más que dos fotogramas).
func _foto(nombre: String, cerca: bool) -> void:
	var juego: Camera3D = root.get_camera_3d()
	var cam: Camera3D = null
	if cerca:
		cam = Camera3D.new()
		maqueta.add_child(cam)
		cam.fov = 30.0
		var hacia: Vector3 = juego.global_transform.basis.z
		var meta: Vector3 = _g.pj.global_position + Vector3.UP * 0.35
		cam.global_transform = Transform3D(juego.global_transform.basis, meta + hacia * 4.2)
		cam.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(SALIDA) + ("arena_" if _arena else "") + nombre + ".png")
	print("FOTO " + nombre)
	if cam != null:
		juego.current = true
		cam.queue_free()
