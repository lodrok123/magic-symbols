extends RefCounted

const EstadoMaterial = preload("res://nucleo/materiales/estado_material.gd")
var pieza: EstadoMaterial
var combustible := 1.0
var exposicion := 0.0
var demora: float
var ritmo: float
var drenado := 0.0
var evaporado := 0.0

func _init(segundos: float = 1.0, consumo: float = 0.2, material: String = "madera") -> void:
	pieza = EstadoMaterial.new(material,0.004)
	demora = maxf(0.01,segundos)
	ritmo = maxf(0.0,consumo)

func mojar(dosis: float) -> void:
	if not is_finite(dosis) or dosis<=0:
		return
	var agua := minf(dosis,1.0-pieza.humedad)
	drenado += dosis-agua
	pieza.humedad += agua
	pieza.temperatura = maxf(20,pieza.temperatura-agua*140)
	if pieza.humedad>=0.25:
		pieza.ardiendo = false
		exposicion = 0

func paso(dt: float, calor: float) -> void:
	if combustible<=0:
		calor = 0
	var potencia := maxf(calor,140.0 if pieza.ardiendo else 0.0)
	pieza.temperatura = clampf(pieza.temperatura+dt*(potencia-0.42*(pieza.temperatura-20)),20,260)
	var vapor := minf(pieza.humedad,dt*maxf(0,pieza.temperatura-60)*0.0015)
	pieza.humedad -= vapor
	evaporado += vapor
	pieza.temperatura -= vapor*110
	if pieza.temperatura>=145 and pieza.humedad<0.05 and combustible>0:
		exposicion = minf(demora,exposicion+dt)
	else:
		exposicion = maxf(0,exposicion-dt*2)
	if exposicion>=demora:
		pieza.ardiendo = true
	if pieza.ardiendo:
		combustible = maxf(0,combustible-ritmo*dt)
		if combustible<=0:
			pieza.ardiendo = false
			exposicion = 0

func guardar() -> Array:
	return [pieza.humedad,pieza.temperatura,pieza.ardiendo,combustible,exposicion,drenado,evaporado]

func restaurar(datos: Array) -> void:
	pieza.humedad = datos[0]
	pieza.temperatura = datos[1]
	pieza.ardiendo = datos[2]
	combustible = datos[3]
	exposicion = datos[4]
	drenado = datos[5]
	evaporado = datos[6]

