extends RefCounted

## Parámetros de juego. Capacidad nominal por sección, en N/m² del modelo.
const EstadoMaterial = preload("res://nucleo/materiales/estado_material.gd")
const RESISTENCIA := {"madera":80000.0,"tela":150000.0,"piedra":160000.0,"metal":240000.0,"cristal":60000.0,"vegetal":35000.0,"hielo":45000.0}
var material: EstadoMaterial
var seccion: float
var longitud: float
var tension := 0.0
var desgaste := 0.0
var quemado := 0.0
var roto := false
var causa := ""

func _init(id: String, area: float, largo: float) -> void:
	seccion = maxf(area,0) if is_finite(area) else 0.0
	longitud = maxf(largo,0) if is_finite(largo) else 0.0
	material = EstadoMaterial.new(id,seccion*longitud)
	if material.id.is_empty() or seccion==0 or longitud==0:
		romper("inválido")

func limite() -> float:
	if roto:
		return 0
	var frio := 0.35 if material.helado else 1.0
	return float(RESISTENCIA[material.id])*seccion*frio*(1.0-quemado)/(1.0+0.15*maxf(0,longitud-3))

func romper(motivo: String) -> void:
	if not roto:
		causa = motivo
		roto = true
		tension = 0

func impacto(j: float) -> void:
	if roto or not is_finite(j) or j<=0:
		return
	desgaste = minf(1,desgaste+pow(j/maxf(0.001,limite()*0.1),2))
	if desgaste>=1:
		romper("impacto")

func avanzar(dt: float) -> void:
	if roto or not is_finite(dt) or dt<=0:
		return
	if material.ardiendo:
		quemado = minf(1,quemado+0.19*dt)
		if quemado>=1:
			romper("fuego")
			return
	var exceso := maxf(0,tension/maxf(limite(),0.001)-1)
	desgaste = minf(1,desgaste+dt*exceso*2.5)
	if desgaste>=1:
		romper("sobrecarga")
