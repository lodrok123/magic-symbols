extends Node3D

const Apoyo = preload("res://jugador/apoyo_movil.gd")
const Puente = preload("res://objetos/mecanismos/puente_navegable.gd")
const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const INICIO := Vector2i(2,3)
const DESTINO := Vector2i(8,3)
const TECLAS := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_R]
const BOTONES := ["1  Puente norte","2  Puente sur","3  Giro","4  Altura","5  Volver al inicio","R  Reiniciar"]
var mundo := Mundo3D.new()
var jugadora := Jugador3D.new()
var apoyo := Apoyo.new()
var enemigo: Combate3D
var norte := Puente.new()
var sur := Puente.new()
var plataforma := Node3D.new()
var ficha := Node3D.new()
var rival := Node3D.new()
var red: Caminos3D
var reloj := 0.0
var giro := true
var elevacion := false
var meta := DESTINO
var llego := false
var caidas := 0
var info := Label.new()
var pista := Label.new()
var marcas: Array[Node3D] = []
var lado := Terreno3D.casilla
var nivel := Terreno3D.alto_suelo

func _ready() -> void:
	var filas := PackedStringArray()
	var bloqueos := {}
	for y in range(11):
		var fila := ""
		for x in range(11):
			if x<1 or x>9 or y<2 or y>8:
				fila += "#"
				bloqueos[Vector2i(x,y)] = true
			else:
				fila += "~" if x>=4 and x<=6 else "."
		filas.append(fila)
	Terreno3D.cargar_datos(filas,bloqueos)
	Terreno3D.activar_fuente_casillas()
	add_child(mundo)
	red = Caminos3D.compartido()
	jugadora.pj = Pj3D.new()
	mundo.add_child(jugadora.pj)
	var modelo := Pj3D.new()
	modelo.id = "goblin_warrior"
	modelo.position = Terreno3D.centro_de(INICIO,nivel)
	mundo.add_child(modelo)
	enemigo = Combate3D.equipar(modelo,mundo,jugadora,null)
	enemigo.set_physics_process(false)
	enemigo.set_process(false)
	add_child(norte)
	add_child(sur)
	norte.montar(Vector2i(4,3),3)
	sur.montar(Vector2i(4,7),3)
	add_child(plataforma)
	plataforma.set_meta("semiejes",Vector2(1.48,1.12))
	_montar_vista()
	reiniciar()

func _exit_tree() -> void:
	Caminos3D.reiniciar()
	Terreno3D.olvidar_datos()
	if is_instance_valid(jugadora):
		jugadora.free()

func reiniciar() -> void:
	reloj = 0.0
	plataforma.rotation.y = 0.0
	plataforma.position.y = nivel
	elevacion = false
	giro = true
	caidas = 0
	meta = DESTINO
	for puente in [norte,sur]:
		puente.solicitado = false
		puente.avanzar(2.0,[])
	_mover_plataforma()
	_embarcar()
	_reponer_enemigo()

func _embarcar() -> void:
	apoyo.soltar()
	apoyo.pulsado = false
	jugadora.position = plataforma.position
	apoyo.apoyar(jugadora,plataforma)

func _reponer_enemigo() -> void:
	llego = false
	enemigo.position = Terreno3D.centro_de(INICIO,nivel)
	enemigo.casa = enemigo.position
	enemigo._ruta.clear()
	enemigo._t_ruta = 0

func _mover_plataforma(dt: float = 0.0) -> void:
	var centro := Terreno3D.centro_de(Vector2i(5,5),nivel)
	var alto := nivel + (0.65*(1-cos(reloj*1.7)) if elevacion else 0.0)
	var angulo := 0.52*sin(reloj*1.7) if giro else 0.0
	plataforma.position = Vector3(centro.x+2.15*sin(reloj*0.85),move_toward(plataforma.position.y,alto,1.3*dt),centro.z)
	plataforma.rotation.y = move_toward(plataforma.rotation.y,angulo,1.1*dt)

func piso(p: Vector3) -> float:
	var c := Terreno3D.celda_de(p)
	return Terreno3D.y_pies(c) if Caminos3D.transitable(c) else -INF

func avanzar_enemigo(dt: float) -> void:
	var fin := Terreno3D.centro_de(meta,nivel)
	var distancia := enemigo.position.distance_to(fin)
	llego = distancia<=0.12
	if llego:
		return
	# Solicitar espera en lugar del avance recto de emergencia al no haber ruta.
	var hacia := (fin-enemigo.position).normalized() if Terreno3D.celda_de(enemigo.position)==meta else Vector3.ZERO
	var dir := enemigo._seguir_ruta(fin,hacia,{},dt)
	var paso := dir*minf(3.2*dt,distancia)
	if Caminos3D.transitable(Terreno3D.celda_de(enemigo.position+paso)):
		enemigo._mover_paso(paso,false,true)
		enemigo._ajustar_al_suelo(dt)

func paso(dt: float, andar: Vector3, salto: bool) -> void:
	reloj += dt
	_mover_plataforma(dt)
	for puente in [norte,sur]:
		puente.avanzar(dt,[jugadora.position,enemigo.position])
	apoyo.paso(jugadora,dt,andar,salto,[plataforma],piso)
	if jugadora.position.y<nivel-1.6:
		caidas += 1
		_embarcar()
	avanzar_enemigo(dt)
	jugadora.pj.position = jugadora.position
	ficha.position = jugadora.position
	rival.position = enemigo.position
	enemigo.pj.position = enemigo.position

func _physics_process(dt: float) -> void:
	var v := Input.get_vector("mover_izquierda","mover_derecha","mover_adelante","mover_atras")
	paso(dt,Vector3(v.x,0,v.y)*4.5,Input.is_action_pressed("saltar"))

func accion(i: int) -> void:
	match i:
		0: norte.solicitado = not norte.solicitado
		1: sur.solicitado = not sur.solicitado
		2: giro = not giro
		3: elevacion = not elevacion
		4: _reponer_enemigo()
		5: reiniciar()

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var i := TECLAS.find(ev.keycode)
		if i>=0:
			accion(i)

func _estado(p: Puente) -> String:
	if p.esperando: return "ocupado"
	if p.transitable: return "abierto"
	if p.solicitado: return "bajando"
	return "cerrado"

func _process(_dt: float) -> void:
	var ia := "llegó" if llego else ("espera" if enemigo._ruta.is_empty() else "en ruta")
	var pies := "plataforma" if apoyo.soporte!=null else ("suelo" if jugadora.en_suelo else "aire")
	info.text = "Norte %s     /     Sur %s     /     Enemigo %s     /     Apoyo %s     /     Caídas %d" % [_estado(norte),_estado(sur),ia,pies,caidas]
	pista.text = "WASD para andar · Espacio para saltar     /     Giro %s    Altura %s" % ["sí" if giro else "no","sí" if elevacion else "no"]
	for i in range(marcas.size()):
		marcas[i].visible = not llego and i<enemigo._ruta.size()
		if marcas[i].visible:
			marcas[i].position = Terreno3D.centro_de(enemigo._ruta[i],nivel+0.07)

func _montar_vista() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("101e2b")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("dcefff")
	e.ambient_light_energy = 0.68
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-53,-32,0)
	sol.shadow_enabled = true
	add_child(sol)
	var centro := Terreno3D.centro_de(Vector2i(5,5),nivel)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	cam.position = centro+Vector3(0,29,17)
	cam.look_at(centro+Vector3.UP*0.8)
	cam.current = true
	var encuadrar := func():
		var tam := get_viewport().get_visible_rect().size
		cam.size = maxf(23,24*tam.y/maxf(tam.x,1))
	get_viewport().size_changed.connect(encuadrar)
	encuadrar.call()
	var piedra := Geo.material(Color("485e68"))
	var musgo := Geo.material(Color("4a8579"))
	var oro := Geo.material(Color("ffbd57"))
	Geo.caja(self,Vector3(3*lado,0.28,7*lado),centro-Vector3.UP*0.91,Geo.material(Color("156890")))
	for signo in [-1,1]:
		var banco: Vector3 = centro+Vector3.RIGHT*signo*3*lado
		Geo.caja(self,Vector3(3*lado,1,7*lado),banco-Vector3.UP*0.52,piedra)
		for franja in range(-3,4):
			Geo.caja(self,Vector3(3*lado-0.09,0.12,lado-0.045),banco+Vector3(0,-0.06,franja*lado),musgo)
	for i in range(7):
		Geo.caja(plataforma,Vector3(0.39,0.28,2.24),Vector3((i-3)*0.42,-0.14,0),oro)
	for z in [-0.95,0.95]:
		Geo.caja(plataforma,Vector3(2.98,0.055,0.09),Vector3(0,0,z),piedra)
	var meta_p := Terreno3D.centro_de(DESTINO,nivel)
	Geo.tubo(self,meta_p,meta_p+Vector3.UP*0.065,0.82,oro)
	for actor in [ficha,rival]:
		add_child(actor)
		var color := Geo.material(Color("8bf7ff") if actor==ficha else Color("ff6958"))
		Geo.tubo(actor,Vector3.ZERO,Vector3.UP*0.85,0.37,color)
		Geo.caja(actor,Vector3(0.58,0.52,0.58),Vector3.UP*1.03,color)
		Geo.caja(actor,Vector3(0.42,0.14,0.08),Vector3(0,1.08,0.3),piedra)
	for i in range(20):
		marcas.append(Geo.caja(self,Vector3(0.23,0.08,0.23),Vector3.ZERO,oro))
	var capa := CanvasLayer.new()
	add_child(capa)
	var marco := MarginContainer.new()
	capa.add_child(marco)
	marco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for borde in ["left","right","top","bottom"]:
		marco.add_theme_constant_override("margin_"+borde,16)
	var col := VBoxContainer.new()
	marco.add_child(col)
	var titulo := Label.new()
	titulo.text = "PASOS DEL RÍO     /     Tú en azul · Enemigo en rojo · Ruta en oro"
	titulo.add_theme_font_size_override("font_size",22)
	titulo.modulate = Color("ffce87")
	col.add_child(titulo)
	col.add_child(info)
	var espacio := Control.new()
	espacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(espacio)
	col.add_child(pista)
	var fila := HFlowContainer.new()
	col.add_child(fila)
	for i in range(BOTONES.size()):
		var boton := Button.new()
		boton.text = BOTONES[i]
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(accion.bind(i))
		fila.add_child(boton)
