extends RefCounted

const Elemento = preload("res://nucleo/materiales/elemento_estructural.gd")
const EstadoMaterial = preload("res://nucleo/materiales/estado_material.gd")
const AGUA = preload("res://nucleo/water_rune.tres")
const FUEGO = preload("res://nucleo/fire_rune.tres")
const HIELO = preload("res://nucleo/ice_rune.tres")
const G := 9.81
const LARGO := 5.0
const FONDO := 3.3
var pilares: Array[Elemento] = []
var cables: Array[Elemento] = []
var tableros: Array[EstadoMaterial] = []
var demandas := PackedFloat64Array([0,0,0])
var descenso := PackedFloat64Array([0,0,0])
var caido := [false,false]
var extremos: Array[Vector2] = [Vector2.ZERO,Vector2.ZERO]
var velocidades: Array[Vector2] = [Vector2.ZERO,Vector2.ZERO]
var carga := 1
var posicion := 0.5
var tramo := 0
var apoyo := 1

func _init() -> void:
	reparar()

func reparar() -> void:
	pilares.clear()
	cables.clear()
	tableros.clear()
	for i in range(3):
		pilares.append(Elemento.new("madera",0.04,3))
		cables.append(Elemento.new("tela",0.01,3))
		descenso[i] = 0
	for i in range(2):
		tableros.append(EstadoMaterial.new("madera",0.2))
		caido[i] = false
		extremos[i] = Vector2.ZERO
		velocidades[i] = Vector2.ZERO
	repartir()

func disponible(i: int) -> bool:
	return not pilares[i].roto or not cables[i].roto

func peso(i: int) -> float:
	return G*(tableros[i].masa()+(180.0*carga if i==tramo else 0.0))

func mover(valor: float) -> void:
	if is_finite(valor):
		posicion = clampf(valor,0.1,0.9)

func repartir() -> void:
	demandas.fill(0)
	for i in range(2):
		if not disponible(i) or not disponible(i+1):
			caido[i] = true
		var propio := tableros[i].masa()*G*0.5
		var extra := 180.0*carga*G if i==tramo else 0.0
		# El extremo suelto cae por gravedad. Al tocar fondo, el cauce
		# absorbe su parte y el pivote que sigue en pie conserva la suya.
		if disponible(i):
			demandas[i] += propio+extra*(1-posicion)
		if disponible(i+1):
			demandas[i+1] += propio+extra*posicion
	for i in range(3):
		var p := pilares[i]
		var c := cables[i]
		var factor := 0.0 if p.roto else (1.0 if c.roto else 0.75)
		p.tension = demandas[i]*factor
		c.tension = 0.0 if c.roto else demandas[i]*(1-factor)

func avanzar(dt: float) -> void:
	if not is_finite(dt) or dt<=0:
		return
	var pendiente := dt
	while pendiente>0.0000001:
		var h := minf(1.0/120.0,pendiente)
		repartir()
		for i in range(3):
			pilares[i].avanzar(h)
			cables[i].avanzar(h)
		repartir()
		for i in range(3):
			var rigidez := (0.0 if pilares[i].roto else 16500.0)+(0.0 if cables[i].roto else 5500.0)
			var objetivo := minf(0.65,demandas[i]/maxf(rigidez,1))
			descenso[i] = lerpf(descenso[i],objetivo,1-exp(-8*h))
		for i in range(2):
			var y: Vector2 = extremos[i]
			var v: Vector2 = velocidades[i]
			for lado in range(2):
				if disponible(i+lado):
					y[lado] = descenso[i+lado]
					v[lado] = 0
				else:
					v[lado] += G*h
					var siguiente := y[lado]+v[lado]*h
					if siguiente>=FONDO:
						y[lado] = FONDO
						v[lado] = 0
					else:
						y[lado] = siguiente
			extremos[i] = y
			velocidades[i] = v
		pendiente -= h

func angulo(i: int) -> float:
	var y: Vector2 = extremos[i]
	return asin(clampf((y.x-y.y)/LARGO,-1,1))

func centro(i: int) -> Vector3:
	var y: Vector2 = extremos[i]
	var ajuste := 0.5*LARGO*(1-cos(angulo(i)))
	var dx := 0.0
	if disponible(i) != disponible(i+1):
		dx = -ajuste if disponible(i) else ajuste
	return Vector3((i-0.5)*LARGO+dx,-(y.x+y.y)*0.5,0)
