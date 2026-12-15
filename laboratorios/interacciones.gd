extends Node2D

## Escena de diagnóstico independiente. El mapa y el enemigo usan las reglas del juego.
const RUNAS := [preload("res://nucleo/water_rune.tres"),preload("res://nucleo/earth_rune.tres"),preload("res://nucleo/fire_rune.tres"),preload("res://nucleo/ice_rune.tres"),preload("res://nucleo/wind_rune.tres"),preload("res://nucleo/lightning_rune.tres"),preload("res://nucleo/naturaleza_rune.tres")]
const TONOS := {"electrificada":"ffce52","ventisca":"dbf4ff","helada":"7ec9e9","ascuas":"ff7948","zarzas":"94ce73","barro":"b98963","arcilla":"eaac87","vapor":"c5d6e0","escombro":"cc9275","mojada":"64b8da","quemada":"967871"}
const META := Vector2i(9,5)
const INICIO := Vector2i(1,5)
const PASO := 59
const ORIGEN := Vector2(40,61)
const CLARO := Color("e6f4f4")
const ORO := Color("ffcb69")
var enemigo: Combate3D
var suelo := EstadosSuelo3D.new()
var seleccion := Vector2i(5,5)
var marcha := false
var pausa := false
var mensaje := "Elige una casilla y pulsa una runa."
var rumbo := Vector3.RIGHT

func _ready() -> void:
	EstadosSuelo3D.interacciones = true        # 15/12: en la campaña está apagado
	var mapa := PackedStringArray()
	var limites := {}
	for y in range(11):
		var fila := ""
		for x in range(11):
			var pared := x==0 or x==10 or y==0 or y==10
			if pared:
				limites[Vector2i(x,y)] = true
			fila += "#" if pared else "."
		mapa.append(fila)
	Terreno3D.cargar_datos(mapa,limites)
	Terreno3D.activar_fuente_casillas()
	Terreno3D.estados = suelo
	Caminos3D.reiniciar()
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()
	reiniciar()

func _exit_tree() -> void:
	EstadosSuelo3D.interacciones = false
	if is_instance_valid(enemigo):
		enemigo.free()
	Caminos3D.reiniciar()
	Terreno3D.olvidar_datos()
	Terreno3D.estados = EstadosSuelo3D.new()

func _ajustar() -> void:
	var tam := get_viewport_rect().size
	scale = Vector2.ONE*minf(tam.x/1200,tam.y/760)
	position = (tam-Vector2(1200,760)*scale)*0.5

func reiniciar() -> void:
	suelo.limpiar()
	suelo.olvidar_materiales()
	if is_instance_valid(enemigo):
		enemigo.free()
	enemigo = Combate3D.new()
	enemigo.position = Terreno3D.centro_de(INICIO,Terreno3D.y_pies(INICIO))
	marcha = false
	pausa = false
	seleccion = Vector2i(5,5)
	rumbo = Vector3.RIGHT
	mensaje = "Selecciona una casilla y combina runas."

func lanzar(indice: int) -> void:
	var pasos := ReaccionesSuelo3D.encadenar(seleccion,[RUNAS[indice]],rumbo)
	if not pasos.is_empty():
		var r := pasos[0]
		mensaje = str(r.elemento).capitalize()+"  →  "+(str(r.reaccion).capitalize() if r.cambio else "sin cambio")

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
		var c := Vector2i(((get_local_mouse_position()-ORIGEN)/PASO).floor())
		if Rect2i(1,1,9,9).has_point(c):
			seleccion = c
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode>=KEY_1 and ev.keycode<=KEY_7:
			lanzar(ev.keycode-KEY_1)
		match ev.keycode:
			KEY_SPACE: marcha = not marcha
			KEY_R: reiniciar()
			KEY_P: pausa = not pausa
			KEY_F: enemigo.quemando = 6
			KEY_G:
				seleccion = Terreno3D.celda_de(enemigo.position)
			KEY_LEFT: rumbo = Vector3.LEFT
			KEY_RIGHT: rumbo = Vector3.RIGHT
			KEY_UP: rumbo = Vector3.FORWARD
			KEY_DOWN: rumbo = Vector3.BACK
			KEY_I:
				if enemigo.inmune_estados.has("rayo"):
					enemigo.inmune_estados.erase("rayo")
				else:
					enemigo.inmune_estados.append("rayo")
	queue_redraw()

func _physics_process(dt: float) -> void:
	if pausa:
		return
	suelo.avanzar(dt)
	var g := enemigo
	g._reaccion_suelo()
	g.quemando = maxf(0,g.quemando-dt)
	g.mojado = maxf(0,g.mojado-dt)
	g.stun_timer = maxf(0,g.stun_timer-dt)
	g._t_patina_inmune = maxf(0,g._t_patina_inmune-dt)
	g.moviendo = 0
	if g.patina>0:
		g._ia(dt)
	elif marcha and g.stun_timer<=0:
		var destino := Terreno3D.centro_de(META)
		if Terreno3D.celda_de(g.position)==META:
			marcha = false
			mensaje = "Meta alcanzada. Pulsa R para repetir."
		elif not g._buscar_agua(dt,g.vel_mult()):
			var dir := g._dir_hacia(destino,dt)
			g.mirada = dir
			if g._mover_paso(dir*3.5*g.vel_mult()*dt,false,true):
				g.moviendo = 1
	queue_redraw()

func _texto(x: float,y: float,s: String,tam: int=19,color: Color=CLARO) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,tam,color)

func _draw() -> void:
	var g := enemigo
	draw_rect(Rect2(0,0,1200,760),Color("102230"))
	_texto(40,42,"INTERACCIONES   /   MAGIA Y TERRENO",24,ORO)
	for y in range(11):
		for x in range(11):
			var c := Vector2i(x,y)
			var pos := ORIGEN+Vector2(c)*PASO
			var rect := Rect2(pos,Vector2.ONE*(PASO-3))
			var color := Color("304957") if not Terreno3D.bloqueada(c) else Color("1d3443")
			var sigla := ""
			for k in TONOS:
				if suelo.tiene(c,k):
					color = Color(String(TONOS[k]))
					sigla = String(k).left(3).to_upper()
					break
			draw_rect(rect,color)
			_texto(pos.x+9,pos.y+34,sigla,16,Color("162b36"))
			if c==META:
				draw_rect(rect,Color("72efba"),false,4)
			if c==seleccion:
				draw_rect(rect,ORO,false,3)
	var centro := ORIGEN+Vector2(g.position.x,g.position.z)/Terreno3D.casilla*PASO
	draw_circle(centro,17,Color("132433"))
	draw_circle(centro,12,Color("ff693f") if g.quemando>0 else CLARO)
	_texto(716,98,"01   ELIGE UNA CASILLA",20,ORO)
	_texto(716,134,"Clic en el mapa    ·    G bajo el enemigo")
	_texto(716,164,"Flechas para el viento    "+("→" if rumbo.x>0 else "←" if rumbo.x<0 else "↑" if rumbo.z<0 else "↓"))
	_texto(716,218,"02   COMBINA EN ORDEN",20,ORO)
	_texto(716,253,"1 Agua   2 Tierra   3 Fuego   4 Hielo")
	_texto(716,285,"5 Viento   6 Rayo   7 Naturaleza")
	_texto(716,327,mensaje,19,Color("91ddee"))
	var filas := PackedStringArray()
	for k in TONOS:
		if suelo.tiene(seleccion,k):
			filas.append("%s %.1f s" % [k,suelo.queda(seleccion,k)])
	_texto(716,360,"  ·  ".join(filas) if not filas.is_empty() else "Sin capas activas",16)
	_texto(716,418,"03   OBSERVA AL ENEMIGO",20,ORO)
	_texto(716,454,"Espacio marcha / alto    ·    F prender")
	_texto(716,486,"I inmunidad al rayo    ·    P pausa    ·    R reinicio")
	_texto(716,531,"Velocidad ×%.2f    ·    Aturdido %.1f s" % [g.vel_mult(),g.stun_timer])
	_texto(716,567,"Fuego %.1f s    ·    Mojado %.1f s" % [g.quemando,g.mojado])
	_texto(716,604,("Inmune al rayo" if g.inmune_a("rayo") else "Sensible al rayo")+"    ·    "+("PAUSA" if pausa else ("En marcha" if marcha else "Quieto")),18,ORO)
	_texto(42,738,"Prueba   1 + 6 para desviar al enemigo   /   2 + 1 + 7 para frenarlo   /   2 + 3 + 5 para mover una brasa",18)
