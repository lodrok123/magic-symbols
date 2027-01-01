extends "res://herramientas/escenario_base.gd"
## 28/12/2026 · AVANZA CUBIERTO (`Escudo3D.AVANZA_CUBIERTO`): el goblin del garrote recibiendo un haz de fuego de verdad, en la ArenaCombate. Deja en output/escudo_avanza/:
##   avanza.png    columnas: antes, parando, 1 s, 2 s, 3 s de arder, golpeando y al quemarse la mano. Arriba, de cerca en tres cuartos; abajo, con la inclinación de la cámara del juego.
##   postura.png   sin haz: arriba la guardia normal, abajo la de avanzar cubierto (de frente, tres cuartos, sus dos lados y la cámara del juego).
## La fila de arriba (y las cinco vistas de postura.png, salvo la última) enseña solo al goblin y su escudo, sobre gris.
## CON VENTANA:  powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 captura_escudo_avanza -Ventana
## Con `-- postura` solo la segunda hoja.

const SALIDA: String = "res://output/escudo_avanza/"
const CELDA := Vector2i(520, 620)
const ALTO_U: float = 1.6
const CAPA_SOLO: int = 1 << 19           ## la vista de cerca: solo él y su escudo, sobre gris
const CASILLA_G := Vector2i(17, 6)
const HACIA_ELLA := Vector3(-1.0, 0.0, 0.0)     ## ella, al oeste (el haz va por casillas: en diagonal no le da)

var _vps: Array = []        ## [SubViewport, Camera3D] ×2
var _cam_juego: Camera3D = null
var _j: Jugador3D = null
var _t_haz: float = -1.0     ## hora del último haz (-1 = sin haz)
var _ella: Vector3 = Vector3.ZERO


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaArenaCombate.tscn", true)
	if maqueta == null or lanzador == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	_j = jugador as Jugador3D
	Realce3D.activo = false      # (falla al liberarse algo que tenía realzado; ajeno a esta captura)
	_cam_juego = root.get_camera_3d()
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	for id in ["escudo_a", "escudo_b", "coraza_arena", "limo_brasa_arena"]:
		var n: Node = z.nodo(id) if z != null else null
		if n is Combate3D:
			(n as Combate3D).retirar()
	for id in ["compana_arena", "mouro_arena", "tumba_arena"]:
		var n: Node = z.nodo(id) if z != null else null
		if n != null:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 2:
		var vp := SubViewport.new()
		vp.size = CELDA
		vp.world_3d = root.world_3d
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = ALTO_U
		vp.add_child(cam)
		cam.current = true
		_vps.append([vp, cam])
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.4, 0.44)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.75)
	(_vps[0][1] as Camera3D).environment = env
	(_vps[0][1] as Camera3D).cull_mask = CAPA_SOLO
	for n in maqueta.find_children("*", "MultiMeshInstance3D", true, false):
		(n as Node3D).visible = false                   # las matas tapan la postura
	Escudo3D.AVANZA_CUBIERTO = true
	if not OS.get_cmdline_user_args().has("postura"):
		await _secuencia()
	await _postura()
	Escudo3D.AVANZA_CUBIERTO = false


func _goblin(dist: float) -> Combate3D:
	var p: Vector3 = Terreno3D.centro_de(CASILLA_G, Terreno3D.y_pies(CASILLA_G))
	var ella: Vector3 = p + HACIA_ELLA.normalized() * dist
	colocar_jugador(Terreno3D.celda_de(ella))
	_j.position = Vector3(ella.x, _j.position.y, ella.z)
	_j.pj.position = _j.position
	_j.vida = 1.0e6
	await avanzar_s(1.5)
	var r: Dictionary = {"clase": "combate", "id": "goblin_warrior_chibi", "casa": p, "nombre_nodo": "Foto%d" % Time.get_ticks_msec(), "nombre": "foto", "debil": "", "resiste": "", "fijo": false,
		"quieto": true, "premia_tinta": false, "suelta_recogibles": false, "puestos_disparo": [], "puesto_cubierto": Vector3.ZERO, "escudo": true, "coraza": ""}
	var g: Combate3D = Combate3D.recrear(r, maqueta as Node3D, _j, lanzador)
	g.health = 1.0e6
	g.vida_max = 1.0e6
	g.mirada = HACIA_ELLA.normalized()
	g.pj.mirar(g.mirada, 1.0)
	await avanzar_s(0.8)
	return g


func _encuadrar(cam: Camera3D, g: Combate3D, desde: Vector3) -> void:
	var c: Vector3 = g.pj.global_position + Vector3(0.0, 0.5, 0.0)
	cam.look_at_from_position(c + desde.normalized() * 4.0, c)
	cam.near = 2.4


## Él y su escudo, también en la capa de la vista limpia.
func _marcar(g: Combate3D) -> void:
	for raiz in [g.pj, g.escudo._entero, g.escudo._quemado]:       # sin las llamas, que tapan la postura
		for n in (raiz as Node).find_children("*", "GeometryInstance3D", true, false):
			(n as GeometryInstance3D).layers |= CAPA_SOLO


## Las dos vistas a la vez (mismo instante): [tres cuartos frontal, cámara del juego].
func _foto(g: Combate3D) -> Array:
	_marcar(g)
	var frente := Vector3(g.mirada.x, 0.0, g.mirada.z).normalized()
	_encuadrar(_vps[0][1], g, frente.rotated(Vector3.UP, deg_to_rad(38.0)) + Vector3(0.0, 0.25, 0.0))
	_encuadrar(_vps[1][1], g, _cam_juego.global_transform.basis.z)
	for _i in 2:
		await _paso(g)
	await RenderingServer.frame_post_draw
	var r: Array = []
	for v in _vps:
		var img: Image = (v[0] as SubViewport).get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		r.append(img)
	return r


## Un fotograma; con el haz puesto, otro haz sobre él cada 1,2 s.
func _paso(g: Combate3D) -> void:
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	if _t_haz >= 0.0 and reloj.t - _t_haz >= 1.2:
		_t_haz = reloj.t
		lanzar("fuego", ["linea_x"], g.position - _j.position)
	await process_frame
	if _t_haz >= 0.0:
		_j.position = Vector3(_ella.x, _j.position.y, _ella.z)       # cada haz la hace recular: aquí no se mueve
		_j.pj.position = _j.position


func _secuencia() -> void:
	var g: Combate3D = await _goblin(4.0)
	var e: Escudo3D = g.escudo
	var fotos: Array = [await _foto(g)]                  # antes
	g.quieto = false
	g.objetivo = _j
	g.estado = "persigue"
	# Sin ratón (con ventana manda el cursor de verdad): el haz sale hacia él por código.
	lanzar("fuego", ["linea_x"], g.position - _j.position)
	_t_haz = reloj.t
	_ella = _j.position
	var n: int = 0
	while e.estado != "ardiendo" and n < 60:
		await _paso(g)
		n += 1
	print("prende: %s" % e.estado)
	var t0: float = reloj.t
	for t in [0.12, 1.0, 2.0, 3.0]:
		while reloj.t - t0 < float(t):
			await _paso(g)
		fotos.append(await _foto(g))
		print("foto %.2f s: %s · %s · a %.2f u" % [reloj.t - t0, e.estado, g.pj.animacion_actual, Vector2(g.position.x - _j.position.x, g.position.z - _j.position.z).length()])
	# golpeando: cuando el garrote cae
	var vida: float = _j.vida
	while _j.vida >= vida and reloj.t - t0 < 7.0:
		if g._ataque > 0.0 and g.pj.animacion_actual == "attack" and g._aviso != null and is_instance_valid(g._aviso) and g._aviso.t_impacto - g._aviso.t < 0.04:
			break
		await _paso(g)
	fotos.append(await _foto(g))
	print("foto golpe %.2f s: %s · %s" % [reloj.t - t0, e.estado, g.pj.animacion_actual])
	while e.estado != "quemado" and reloj.t - t0 < 9.0:
		await _paso(g)
	var t1: float = reloj.t
	while reloj.t - t1 < 0.35:
		await _paso(g)
	fotos.append(await _foto(g))
	_t_haz = -1.0
	print("foto mano: %s · %s · stun %.2f" % [e.estado, g.pj.animacion_actual, g.stun_timer])
	var hoja := Image.create(CELDA.x * fotos.size(), CELDA.y * 2, false, Image.FORMAT_RGBA8)
	for i in fotos.size():
		for f in 2:
			hoja.blit_rect(fotos[i][f], Rect2i(Vector2i.ZERO, CELDA), Vector2i(i * CELDA.x, f * CELDA.y))
	hoja.save_png(ProjectSettings.globalize_path(SALIDA + "avanza.png"))
	print("hoja avanza.png")
	g.retirar()
	for zona in lanzador._zonas_v2:
		if is_instance_valid(zona):
			(zona as Node).queue_free()
	lanzador._zonas_v2 = []
	await avanzar_s(1.0)


func _postura() -> void:
	var g: Combate3D = await _goblin(4.0)
	var filas: Array = []
	var frente := Vector3(g.mirada.x, 0.0, g.mirada.z).normalized()
	for cubierto in [false, true]:
		if cubierto:
			g.escudo.prender()
			g.escudo.arde_t = 1000.0
			await avanzar_s(0.8)
		var fila: Array = []
		for v in [frente, frente.rotated(Vector3.UP, deg_to_rad(38.0)), frente.rotated(Vector3.UP, deg_to_rad(90.0)), frente.rotated(Vector3.UP, deg_to_rad(-90.0)), Vector3.ZERO]:
			var desde: Vector3 = _cam_juego.global_transform.basis.z if v == Vector3.ZERO else (v as Vector3) + Vector3(0.0, 0.15, 0.0)
			_marcar(g)
			_encuadrar(_vps[0][1], g, desde)
			(_vps[0][1] as Camera3D).size = 1.2
			for _i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = (_vps[0][0] as SubViewport).get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			fila.append(img)
		filas.append(fila)
	var hoja := Image.create(CELDA.x * 5, CELDA.y * 2, false, Image.FORMAT_RGBA8)
	for f in 2:
		for i in 5:
			hoja.blit_rect(filas[f][i], Rect2i(Vector2i.ZERO, CELDA), Vector2i(i * CELDA.x, f * CELDA.y))
	hoja.save_png(ProjectSettings.globalize_path(SALIDA + "postura.png"))
	print("hoja postura.png")
