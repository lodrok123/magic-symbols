extends RefCounted

const Optica = preload("res://objetos/mecanismos/optica_alquimista.gd")
const Rampa = preload("res://objetos/mecanismos/rampa_alquimista.gd")
const Red = preload("res://objetos/mecanismos/presion_alquimista.gd")
const AGUA = preload("res://nucleo/water_rune.tres")
const HIELO = preload("res://nucleo/ice_rune.tres")
const FUEGO = preload("res://nucleo/fire_rune.tres")
const VIENTO = preload("res://nucleo/wind_rune.tres")
const SALAS := ["Galería de espejos","Sala de superficies","Cámara hidráulica","Invernadero abandonado","El corazón de la cámara"]
const INICIO := Vector2(0,4)
const DT := 1.0/120.0
var nivel := 0
var luz := Optica.new()
var rampa := Rampa.new()
var red := Red.new()
var pos := INICIO
var abierta := false
var victoria := false
var estable := 0.0
var brote := 0.0
var alerta := 0.0
var expulsiones := 0
var resto := 0.0
var sellos := 0

func _init() -> void:
	entrar(0)

func entrar(n: int) -> void:
	nivel = clampi(n,0,4)
	luz = Optica.new()
	rampa = Rampa.new()
	red = Red.new()
	pos = INICIO
	estable = 0
	abierta = false
	victoria = false
	brote = 0
	alerta = 0
	expulsiones = 0
	resto = 0
	sellos = 0
	if nivel==3:
		luz.vapor = 1
		luz.carril = true
		luz.giro_a = true
		luz.giro_b = true
		luz.pantalla = true
	luz.trazar()

func optica() -> bool:
	return nivel in [0,3,4]

func plano() -> bool:
	return nivel in [1,4]

func tuberia() -> bool:
	return nivel>=2

func lanzar(runa: RuneData) -> void:
	if runa==VIENTO:
		luz.vapor = 0
	elif runa==AGUA:
		if plano():
			rampa.mojado = true
		if tuberia():
			red.bomba = not red.bomba
	elif runa==HIELO:
		if plano():
			rampa.enfriar()
		if tuberia():
			red.sellada = true
			red.caldera = false
	elif runa==FUEGO:
		if plano():
			rampa.calentar()
		if tuberia():
			red.sellada = false
			red.caldera = true

func accion(k: int) -> void:
	if k==KEY_R:
		entrar(nivel)
		return
	if victoria:
		if k==KEY_ENTER:
			entrar(0)
		return
	match k:
		KEY_1: lanzar(AGUA)
		KEY_2: lanzar(HIELO)
		KEY_3: lanzar(FUEGO)
		KEY_4: lanzar(VIENTO)
		KEY_Q: luz.giro_a = not luz.giro_a
		KEY_E: luz.giro_b = not luz.giro_b
		KEY_T: luz.carril = not luz.carril
		KEY_Z: luz.pantalla = not luz.pantalla
		KEY_O: rampa.suelo = "aceite"
		KEY_B: rampa.suelo = "barro"
		KEY_J:
			rampa.resina = not rampa.resina
			if not rampa.resina and not rampa.hielo:
				rampa.unido = false
		KEY_X: rampa = Rampa.new()
		KEY_V: red.valvula = not red.valvula
		KEY_C: red.derivacion = not red.derivacion
		KEY_H: red.caldera = not red.caldera

func iluminado() -> bool:
	if not optica():
		return false
	for t in luz.tramos:
		var a := Vector2(t.a)
		var b := Vector2(t.b)
		if t.i>0.2 and Geometry2D.get_closest_point_to_segment(pos,a,b).distance_to(pos)<0.36:
			return true
	return false

func _paso(dir: Vector2) -> void:
	pos += dir.limit_length(1)*DT*3.6
	pos.x = clampf(pos.x,-6.45,6.45)
	pos.y = clampf(pos.y,-4.2,4.35)
	if tuberia():
		red.paso(DT)
	if plano():
		rampa.paso(DT)
	if optica():
		if red.vapor>0.05 and red.caldera:
			luz.vapor = minf(1,luz.vapor+DT*0.6)
		luz.paso(DT)
	if nivel==3 and red.riego>=1 and luz.resuelto():
		brote = minf(1,brote+DT*0.65)
	if nivel==0:
		alerta = move_toward(alerta,1.0 if iluminado() else 0.0,DT)
		if alerta>=1:
			pos = INICIO
			expulsiones += 1
			alerta = 0
	sellos = int(luz.resuelto())+int(rampa.placa())+int(red.piston>=0.99)
	var objetivos := [luz.resuelto(),rampa.placa(),red.piston>=0.99,brote>=1,sellos>=2]
	estable = minf(0.5,estable+DT) if objetivos[nivel] else 0.0
	if estable>=0.5:
		abierta = true
	if abierta and absf(pos.x)<0.94 and pos.y<=-4:
		if nivel==4:
			victoria = true
		else:
			entrar(nivel+1)

func avanzar(dt: float,dir: Vector2 = Vector2.ZERO) -> void:
	if not is_finite(dt) or dt<=0 or not dir.is_finite() or victoria:
		return
	resto += dt
	while resto>=DT-0.00000001 and not victoria:
		resto = maxf(0,resto-DT)
		_paso(dir)

