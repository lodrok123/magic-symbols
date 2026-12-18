extends RefCounted

const Fundicion = preload("res://objetos/mecanismos/fundicion.gd")
const Soporte = preload("res://nucleo/materiales/elemento_estructural.gd")
const Polea = preload("res://objetos/mecanismos/sistema_poleas.gd")
const RUNAS := [preload("res://nucleo/water_rune.tres"),preload("res://nucleo/earth_rune.tres"),preload("res://nucleo/fire_rune.tres"),preload("res://nucleo/ice_rune.tres"),preload("res://nucleo/wind_rune.tres"),preload("res://nucleo/lightning_rune.tres"),preload("res://nucleo/naturaleza_rune.tres")]
const X := [-10.0,-6.5,-3.3,0.0,4.5,9.5]
const NOMBRES := ["Vado de hielo","Raíces","Pilar caído","Puente del vigía","Compuerta","Contrapeso"]
const PISTAS := ["Hiela el agua con 4.","Riega con 1 y haz brotar con 7.","Quema el soporte con 3 o golpéalo dos veces con 2.","1 y 3 crean vapor. O usa 1, 6 y 5 para apartar al vigía.","Moja el conductor con 1 y activa el rayo con 6.","Crea una roca con 2 y empújala con 5. Repite con otra."]
const SALIDA := Vector2(0,5.6)
const ALTAR := Vector2(0,-5.6)
const ORILLA := 1.9
const ANCHO := 0.79
const GUARDIA := Vector2i(3,1)
var suelo := EstadosSuelo3D.new()
var circuito := Fundicion.new()
var soporte := Soporte.new("madera",0.04,3)
var torno := Polea.new()
var vigia := Combate3D.new()
var pos := SALIDA
var cristal := false
var victoria := false
var tiempo := 0.0
var apartada := false
var alerta := 0.0
var retirada := 0.0
var caida := 0.0
var crecimiento := 0.0
var piedra := false
var cargas := 0
var lado := 1
var cruce := -1
var ruta_entrada := ""
var ruta_salida := ""
var rescates := 0
var aviso := ""
var duracion := 0.0
var pausa := false

func _init() -> void:
	for i in range(X.size()):
		suelo.poner_material(Vector2i(i,1),"tierra")
	soporte.tension = 2250
	vigia.fijo = true
	vigia.arquero = true
	torno.masa_b = 2.2
	torno.masa_a = 0.8

func _notification(que: int) -> void:
	if que==NOTIFICATION_PREDELETE and is_instance_valid(vigia):
		vigia.free()

func informar(texto: String) -> void:
	aviso = texto
	duracion = 2.2

func cercano() -> int:
	if absf(pos.y)>3.85:
		return -1
	for i in range(X.size()):
		if absf(pos.x-float(X[i]))<=1.35:
			return i
	return -1

func oculto() -> bool:
	return suelo.oculta_vision(GUARDIA)

func abierto(i: int) -> bool:
	match i:
		0: return suelo.tiene(Vector2i(0,1),EstadosSuelo3D.HELADA)
		1: return crecimiento>=1
		2: return caida>=1
		3: return apartada or oculto()
		4: return circuito.puerta>=0.95
		5: return torno.posicion>=1.43
	return false

func lanzar(indice: int) -> void:
	if pausa or victoria or indice<0 or indice>=RUNAS.size():
		return
	var i := cercano()
	if i<0:
		informar("Acércate a una de las seis marcas de la orilla.")
		return
	var runa: RuneData = RUNAS[indice]
	var el := Materia.via(Materia.de(runa))
	var c := Vector2i(i,1)
	var accion := String(ReaccionesSuelo3D.ACCION_DE.get(el,""))
	match i:
		0:
			if el=="hielo":
				suelo.poner(c,EstadosSuelo3D.HELADA,true,1,12)
				informar("Hielo firme durante 12 segundos.")
			elif el=="fuego":
				suelo.poner(c,EstadosSuelo3D.HELADA,false)
				informar("El hielo se derrite.")
			else:
				informar(PISTAS[i])
		1:
			suelo.aplicar(c,accion)
			if suelo.material_de(c)=="hierba":
				informar("Las raíces se extienden sobre el río.")
			elif suelo.tiene(c,"mojada"):
				informar("Tierra húmeda. Haz brotar las raíces con 7.")
			else:
				informar(PISTAS[i])
		2:
			if soporte.roto:
				return
			if el=="tierra":
				soporte.impacto(240)
			elif el in ["fuego","agua"]:
				soporte.material.aplicar(runa)
			informar("Soporte roto." if soporte.roto else ("La madera arde." if soporte.material.ardiendo else "Daño del soporte   %d %%" % roundi(soporte.desgaste*100)))
		3:
			if apartada:
				return
			if el=="viento" and vigia.stun_timer>0:
				apartada = true
				informar("El vigía ha perdido el puesto. Paso libre.")
				return
			suelo.aplicar(c,accion)
			vigia.reaccion_en_celda(suelo,c)
			if vigia.stun_timer>0:
				informar("¡Aturdido! Pulsa 5 antes de que se recupere.")
			elif oculto():
				informar("El vigía no te ve. ¡Cruza ahora!")
			elif suelo.tiene(c,"mojada"):
				informar("Suelo mojado. Usa fuego para ocultarte o rayo para aturdir.")
			else:
				informar(PISTAS[i])
		4:
			circuito.aplicar(runa)
			informar("La bobina mueve la compuerta." if circuito.bobina.electrificada else ("Falta corriente." if circuito.puente.humedad>0 else "El conductor está seco."))
		5:
			if el=="tierra" and cargas<2:
				piedra = true
			elif el=="viento" and piedra:
				piedra = false
				cargas += 1
				torno.masa_a = 0.8+cargas
			informar("Empuja la roca con 5." if piedra else "Contrapeso   %d / 2 rocas" % cargas)

func interactuar() -> void:
	if pausa or victoria:
		return
	if not cristal and pos.distance_to(ALTAR)<=1.05:
		cristal = true
		informar("Cristal recuperado. Regresa al círculo dorado.")
	elif cristal and pos.distance_to(SALIDA)<=1.05:
		victoria = true
		duracion = 0
	else:
		informar("Acércate al círculo de salida." if cristal else "El cristal está en las ruinas del norte.")

func _rescatar(detectado: bool = false) -> void:
	pos.y = lado*2.65
	cruce = -1
	rescates += 1
	alerta = 0
	informar("El vigía te ha descubierto. Crea vapor o apártalo." if detectado else "El paso se cerró. Has vuelto a la orilla.")

func avanzar(dt: float, direccion: Vector2) -> void:
	if victoria or pausa or not is_finite(dt) or dt<=0 or not direccion.is_finite():
		return
	var restante := dt
	var dir := direccion.limit_length(1)
	while restante>0.0000001:
		var h := minf(1.0/120.0,restante)
		_paso(h,dir)
		restante -= h

func _paso(dt: float, dir: Vector2) -> void:
	tiempo += dt
	duracion = maxf(0,duracion-dt)
	suelo.avanzar(dt)
	vigia.stun_timer = maxf(0,vigia.stun_timer-dt)
	if apartada:
		retirada = move_toward(retirada,1,dt*2.7)
	if not apartada:
		vigia.reaccion_en_celda(suelo,GUARDIA)
		if vigia.stun_timer<=0 and suelo.tiene(GUARDIA,"electrificada"):
			suelo.poner(GUARDIA,"electrificada",false)
			vigia.reaccion_en_celda(suelo,GUARDIA)
	circuito.avanzar(dt)
	torno.avanzar(dt)
	soporte.avanzar(dt)
	if soporte.roto:
		caida = move_toward(caida,1,dt*1.35)
	if suelo.material_de(Vector2i(1,1))=="hierba":
		crecimiento = move_toward(crecimiento,1,dt)
	if cruce==3 and not abierto(3):
		alerta = minf(1,alerta+dt*(3.6 if cristal else 2.6))
		if alerta>=1:
			_rescatar(true)
			return
	else:
		alerta = 0
	if cruce>=0 and cruce!=3 and not abierto(cruce):
		_rescatar()
		return
	var destino := pos+dir*dt*5.2
	destino.x = clampf(destino.x,-11.6,11.6)
	destino.y = clampf(destino.y,-6.25,6.25)
	if cruce>=0:
		var eje := float(X[cruce])
		destino.x = clampf(destino.x,eje-ANCHO,eje+ANCHO)
		if absf(destino.y)>=ORILLA:
			var nuevo := int(signf(destino.y))
			if nuevo!=lado:
				var ruta := String(NOMBRES[cruce])
				if cruce==3:
					ruta = "Combate" if apartada else "Sigilo"
				if nuevo<0:
					ruta_entrada = ruta
				elif cristal:
					ruta_salida = ruta
			lado = nuevo
			cruce = -1
	elif absf(destino.y)<ORILLA:
		var i := cercano()
		if i>=0 and absf(destino.x-float(X[i]))<=ANCHO and (i==3 or abierto(i)):
			cruce = i
		else:
			destino.y = lado*ORILLA
	pos = destino
