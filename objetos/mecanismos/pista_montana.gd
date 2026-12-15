extends RefCounted

const EstadoMaterial = preload("res://nucleo/materiales/estado_material.gd")      # 15/12: `Estado` chocaba con una clase global del repo
const Catalogo = preload("res://nucleo/materiales/catalogo.gd")
const G := 9.81
const RAMPA := 9.0
const FIN := 16.0
const TOPE := 11.5
const META := 13.0
const MASA_CARRO := 80.0
const RADIO := 0.36
const K := 0.4 # I/(m R²) para una esfera maciza
var pieza: EstadoMaterial
var pista := "piedra"
var angulo := 0.0
var rueda := false
var s := 0.0
var v := 0.0
var omega := 0.0
var giro := 0.0
var carro := TOPE
var velocidad_carro := 0.0
var impulso := 0.0
var contactos := 0
var maxima := 0.0
var libre := false
var rozamiento: Dictionary

func _init(material: String = "madera", grados: float = 26, esfera: bool = false) -> void:
	pieza = EstadoMaterial.new(material,4.0*PI*pow(RADIO,3)/3.0 if esfera else pow(2*RADIO,3))
	angulo = deg_to_rad(clampf(grados,0,45))
	rueda = esfera
	rozamiento = pieza.contacto(pista)

func aplicar(runa: RuneData) -> String:
	var accion := pieza.aplicar(runa)
	rozamiento = pieza.contacto(pista)
	return accion

func empujar(j: float) -> void:
	if pieza.masa()>0 and not pieza.fundido and is_finite(j):
		v += j/pieza.masa()
		libre = true

func avanzar(dt: float) -> void:
	if not libre or not is_finite(dt) or dt<=0 or rozamiento.is_empty():
		return
	var restante := dt
	while restante>0.0000001:
		var h := minf(1.0/240.0,restante)
		_paso(h)
		restante -= h

func _paso(dt: float) -> void:
	velocidad_carro = move_toward(velocidad_carro,0.0,0.24*G*dt)
	carro = minf(FIN,carro+velocidad_carro*dt)
	if carro>=FIN:
		velocidad_carro = 0
	if pieza.fundido:
		v = 0
		omega = 0
		return
	var pendiente := angulo if s<RAMPA else 0.0
	var normal := G*cos(pendiente)
	var gravedad := G*sin(pendiente)
	if rueda:
		# Impulso de adherencia necesario para que v = omega R.
		# Si el contacto no lo admite, se limita por fricción dinámica.
		v = move_toward(v+gravedad*dt,0.0,normal*float(rozamiento.rodadura)*dt)
		var correccion := (v-omega*RADIO)/(1.0+1.0/K)
		if absf(correccion)>normal*float(rozamiento.estatica)*dt:
			correccion = signf(correccion)*normal*float(rozamiento.dinamica)*dt
		v -= correccion
		omega += correccion/(K*RADIO)
		giro += omega*dt
	elif absf(v)<0.00001 and gravedad<=normal*float(rozamiento.estatica):
		v = 0.0
	else:
		v = move_toward(v+gravedad*dt,0.0,normal*float(rozamiento.dinamica)*dt)
	maxima = maxf(maxima,absf(v))
	s += v*dt
	if s<0:
		s = 0
		v = 0
		omega = 0
	if s>=carro-RADIO-0.3:
		s = carro-RADIO-0.3
		if carro>=FIN:
			v = 0
			omega = 0
		elif v>velocidad_carro:
			var masa := pieza.masa()
			var rebote := float(Catalogo.contacto(pieza.id,"madera").restitucion)
			var j := (1+rebote)*(v-velocidad_carro)/(1/masa+1/MASA_CARRO)
			v -= j/masa
			velocidad_carro += j/MASA_CARRO
			impulso += j
			contactos += 1

func punto(distancia: float) -> Vector3:
	var tramo := minf(distancia,RAMPA)
	return Vector3((tramo-RAMPA)*cos(angulo)+maxf(0,distancia-RAMPA),(RAMPA-tramo)*sin(angulo),0)

func resuelto() -> bool:
	return carro>=META
