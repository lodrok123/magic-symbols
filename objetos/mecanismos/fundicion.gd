extends RefCounted

const Red = preload("res://nucleo/materiales/red_ambiental.gd")
const EstadoMaterial = preload("res://nucleo/materiales/estado_material.gd")
const AGUA = preload("res://nucleo/water_rune.tres")
const HIELO = preload("res://nucleo/ice_rune.tres")
const FUEGO = preload("res://nucleo/fire_rune.tres")
const RAYO = preload("res://nucleo/lightning_rune.tres")
const RECORRIDO := 2.0
var red := Red.new()
var emisor := EstadoMaterial.new("metal",0.002)
var puente: EstadoMaterial
var bobina := EstadoMaterial.new("metal",0.002)
var carro := EstadoMaterial.new("metal",0.001)
var x := 0.0
var velocidad := 0.0
var polaridad := 1
var puerta := 0.0
var contacto := true
var horno := false

func _init(material: String = "madera") -> void:
	puente = EstadoMaterial.new(material,0.002)
	red.agregar(emisor)
	red.agregar(puente)
	red.agregar(bobina)
	red.conectar(0,1)
	red.conectar(1,2)

func aplicar(runa: RuneData) -> void:
	var m := Materia.de(runa)
	if Materia.conduce(m):
		if red.fuentes.is_empty():
			red.fuentes.append(0)
		else:
			red.fuentes.clear()
	elif Materia.enfria(m):
		puente.temperatura = -25
		puente.helado = puente.humedad>0
		puente.ardiendo = false
	elif Materia.calienta(m):
		horno = not horno
	elif Materia.riega(m):
		puente.temperatura = minf(25,puente.temperatura)
		puente.aplicar(runa)
	red.resolver_corriente()

func separar() -> void:
	contacto = not contacto
	red.conectar(1,2,contacto)
	red.resolver_corriente()

func avanzar(dt: float) -> void:
	if not is_finite(dt) or dt<=0:
		return
	var pendiente := dt
	while pendiente>0.0000001:
		var h := minf(1.0/120.0,pendiente)
		if horno:
			emisor.temperatura = move_toward(emisor.temperatura,410,230*h)
		red.avanzar(h)
		var intensidad := float(polaridad) if bobina.electrificada else 0.0
		var fuerza := carro.fuerza_magnetica(RECORRIDO+0.15-x,intensidad)
		# Muelle de retorno y freno viscoso del carril.
		velocidad += (fuerza-5*x-9*velocidad)*h/maxf(0.01,carro.masa())
		x = clampf(x+velocidad*h,0,RECORRIDO)
		if x==0 or x==RECORRIDO:
			velocidad = 0
		puerta = move_toward(puerta,1.0 if x>=1.9 else 0.0,h*1.6)
		pendiente -= h
