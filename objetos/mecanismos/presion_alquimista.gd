extends RefCounted

var reserva := 12.0
var camara := 0.0
var vapor := 0.0
var perdido := 0.0
var riego := 0.0
var bomba := false
var sellada := false
var valvula := false
var derivacion := false
var caldera := false
var piston := 0.0
var fuerza := 0.0

func balance() -> float:
	return reserva+camara+vapor+perdido+riego

func presion() -> float:
	return camara+vapor*2.0

func extraer(q: float) -> float:
	var cantidad := minf(q,camara+vapor)
	var gas := minf(vapor,cantidad)
	vapor -= gas
	camara = maxf(0,camara-(cantidad-gas))
	return cantidad

func paso(dt: float) -> void:
	if bomba:
		var entra := minf(reserva,minf(2.0*dt,maxf(0,5.0-presion())))
		camara += entra
		reserva -= entra
	if caldera:
		var hervor := minf(camara,dt*1.2)
		camara -= hervor
		vapor += hervor
	else:
		var vuelve := minf(vapor,dt*0.6)
		vapor -= vuelve
		camara += vuelve
	if not sellada:
		perdido += extraer(dt*presion()*1.25)
	var ramas := int(derivacion)+int(valvula)
	var reparto := presion()/maxi(1,ramas)
	fuerza = reparto if valvula else 0.0
	if derivacion:
		riego += extraer(dt*reparto*0.36)
	var nuevo := move_toward(piston,1.0 if fuerza>=3.0 else 0.0,dt*0.75)
	if nuevo>piston:
		reserva += extraer((nuevo-piston)*0.45)
	piston = nuevo

