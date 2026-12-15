extends RefCounted

const Aire = preload("res://mundo/aire_compartido.gd")
const Gas = preload("res://mundo/campo_gas_3d.gd")
const ANCLA := Vector3(-2.6,3.55,-1.15)
const PASO := 0.14
const TRAMOS := 10
const LIMITE := 2.85
const EMISOR := Vector3(0,0.6,1.35)
var aire := Aire.new()
var gas := Gas.new()
var x := 0.0
var velocidad := 0.0
var fuerza := 0.0
var presion := 0.0
var angulo := 0.0
var desplegada := true
var viento := 4.0
var altura := 0.0
var tiempo := 0.0
var angulos := PackedFloat64Array()
var giros := PackedFloat64Array()
var tela := PackedVector3Array()

func _init() -> void:
	reiniciar()

func reiniciar() -> void:
	x = 0
	velocidad = 0
	fuerza = 0
	presion = 0
	angulo = 0
	desplegada = true
	tiempo = 0
	angulos.resize(TRAMOS)
	angulos.fill(0)
	giros.resize(TRAMOS)
	giros.fill(0)
	tela.resize(TRAMOS+1)
	for i in range(TRAMOS+1):
		tela[i] = ANCLA + Vector3.DOWN*PASO*i
	aire = Aire.new()
	regular(4.0,0)
	gas = Gas.new()
	gas.configurar(Vector3i(21,6,3),0.4,Vector3(-4.2,0,0.75))
	gas.disipacion = 0.025
	gas.flujo_local = aire.velocidad
	emitir()

func emitir() -> void:
	gas.anadir(EMISOR,0.15)

func regular(nuevo: float, muro: float) -> void:
	viento = clampf(nuevo,-6,6)
	altura = clampf(muro,0,4.2)
	aire.definir(Vector3.RIGHT*viento)
	aire.pantallas.clear()
	if altura > 0:
		var lado := 4.65 if viento < 0 else -4.65
		aire.pantallas.append(AABB(Vector3(lado-0.09,0,-2.0),Vector3(0.18,altura,4.1)))

func avanzar(dt: float) -> void:
	if not is_finite(dt) or dt <= 0:
		return
	var restante := dt
	while restante>0.0000001:
		var h := minf(1.0/120.0,restante)
		_paso(h)
		restante -= h

func _paso(dt: float) -> void:
	tiempo += dt
	aire.campo.avanzar(dt)
	var normal := Vector3.RIGHT.rotated(Vector3.UP,angulo)
	var total := Vector3.ZERO
	# Tres franjas de vela. La guía del canal absorbe la componente transversal.
	if desplegada:
		for i in range(3):
			var p := Vector3(x,0.95+0.6*i,0)
			total += aire.fuerza_vela(p,normal,Vector3.RIGHT*velocidad,0.6)
	fuerza = total.x
	presion = lerpf(presion,total.dot(normal),1.0-exp(-8.0*dt))
	var freno := velocidad*(1.9+0.65*absf(velocidad))
	velocidad += (fuerza-freno)*dt/3.2
	x = clampf(x+velocidad*dt,-LIMITE,LIMITE)
	if absf(x)>=LIMITE and x*velocidad>0:
		velocidad = 0
	# Péndulos amortiguados. Cada tramo conserva longitud y recibe el aire local.
	for i in range(TRAMOS):
		var v := aire.velocidad(tela[i]).x
		var vecina := angulos[i-1] if i>0 else angulos[i]
		var oscilacion := 0.7*absf(v)*sin(tiempo*8.0-i*0.65)
		var par := 3.2*v*absf(v)*cos(angulos[i])-13.0*sin(angulos[i])
		giros[i] += (par+oscilacion+12.0*(vecina-angulos[i])-6.0*giros[i])*dt
		angulos[i] = clampf(angulos[i]+giros[i]*dt,-1.65,1.65)
		tela[i+1] = tela[i]+Vector3(sin(angulos[i]),-cos(angulos[i]),0)*PASO
	gas.paso(dt)

func centro_vapor() -> float:
	var suma := 0.0
	for i in range(gas.concentracion.size()):
		suma += (gas.origen.x+(i%gas.tam.x+0.5)*gas.lado)*gas.concentracion[i]
	return suma/maxf(gas.total(),0.0000001)
