extends "res://objetos/mecanismos/conjunto_mecanico_3d.gd"

const Campo = preload("res://mundo/campo_gas_3d.gd")
const Aire = preload("res://mundo/aire_compartido.gd")
var aire := Aire.new()
const COLECTOR := AABB(Vector3(1.05, 0, -0.75), Vector3(2.55,3.6,1.5))
const VISTA_A := Vector3(1.575,1.575,-2)
const VISTA_B := Vector3(1.575,1.575,2)
const META := 0.035
var gas = Campo.new()
var condensado := 0.0
var rafaga := 0.0
var fase := 0
var aperturas := 0
var opacidad := 0.0
var ultimo := ""
var _escarcha: Material

func _init() -> void:
	tipo = "agua"
	modelos = false

func _ready() -> void:
	_escarcha = Geo.material(Color("89ebff"))
	super._ready()
	cambio.connect(_cambio_reja)

func _cambio_reja(esta_abierta: bool) -> void:
	if esta_abierta:
		aperturas += 1

func reiniciar() -> void:
	gas = Campo.new()
	gas.configurar(Vector3i(16,8,3),0.45,Vector3(-3.6,0,-0.675))
	gas.viento = Vector3.ZERO
	gas.flujo_local = aire.velocidad
	gas.disipacion = 0.012
	condensado = 0.0
	rafaga = 0.0
	fase = 0
	aperturas = 0
	opacidad = 0.0
	ultimo = "Abre la válvula y espera a que se levante la reja."
	super.reiniciar()

func actualizar(delta: float) -> void:
	super.actualizar(delta)
	_agua_cubo.material_override = _escarcha if circuito.hielo > 0 else _liq
	rafaga = maxf(0.0,rafaga-delta)
	gas.viento = Vector3(5,0,0) if rafaga > 0 else Vector3.ZERO
	aire.definir(gas.viento)
	aire.campo.avanzar(delta)
	gas.paso(delta)
	opacidad = CoberturaVapor.cobertura_emision(VISTA_A,VISTA_B,[],1.0,gas)
	if fase == 0 and abierto and circuito.hielo > 0.256 and circuito.desague:
		fase = 1
		ultimo = "El hielo sostiene la reja. Cierra el desagüe y aplica calor dos veces."
	if fase == 2 and opacidad >= 1.0:
		fase = 3
		ultimo = "La nube tapa la vista. Condensa el vapor en el colector."
	if fase == 3 and condensado >= META and not abierto:
		fase = 4
		ultimo = "Resuelto. Has recuperado el agua y cerrado la reja."

func accionar(accion: String) -> void:
	match accion:
		"agua":
			poner_valvula(not circuito.valvula)
			ultimo = "Válvula abierta" if circuito.valvula else "Válvula cerrada"
		"desague":
			poner_desague(not circuito.desague)
			ultimo = "Desagüe abierto" if circuito.desague else "Desagüe cerrado"
		"hielo":
			if circuito.receptor <= 0.00001:
				ultimo = "El cubo está vacío."
				return
			circuito.hielo = circuito.receptor
			poner_valvula(false)
			ultimo = "Contenido helado. Comprueba el desagüe."
		"fuego":
			if circuito.hielo > 0:
				circuito.hielo = 0.0
				ultimo = "El hielo se ha fundido."
				return
			var cantidad := minf(0.18,circuito.liquido())
			var punto := Vector3(X_A,clampf(_a.position.y+1.35,1.35,2.8),0)
			var transferido: float = gas.anadir(punto,cantidad)
			circuito.receptor -= transferido
			if transferido > 0 and fase == 1:
				fase = 2
			ultimo = "Vapor liberado. Usa el viento hacia el colector." if transferido > 0 else "Falta líquido."
		"viento":
			rafaga = 1.8
			ultimo = "Ráfaga hacia el colector."
		"condensar":
			var cantidad: float = gas.recoger(COLECTOR,0.12-condensado)
			condensado += cantidad
			ultimo = "Recuperados %.1f L" % (cantidad*1000) if cantidad > 0 else "No entra vapor en el colector."
		"reiniciar":
			reiniciar()

func balance() -> float:
	return circuito.volumen_total() + gas.total() + gas.perdida + condensado - circuito.volumen_inicial

func guardar() -> Dictionary:
	var valores := {}
	for k in ["deposito","receptor","drenado","hielo","valvula","desague","caudal","caudal_salida"]:
		valores[k] = circuito.get(k)
	return {"version":1,"circuito":valores,"paquetes":circuito.paquetes.duplicate(true),
		"pos":sistema.posicion,"vel":sistema.velocidad,"fase":fase,"aperturas":aperturas,
		"condensado":condensado,"rafaga":rafaga,"gas":gas.concentracion.duplicate(),
		"perdida":gas.perdida,"inyectado":gas.inyectado,"tiempo_gas":gas._acumulado}

func restaurar(datos: Dictionary) -> bool:
	if datos.get("version") != 1 or not datos.has_all(guardar().keys()):
		return false
	if not datos.gas is PackedFloat32Array or datos.gas.size() != gas.concentracion.size():
		return false
	if not datos.circuito is Dictionary or not datos.paquetes is Array:
		return false
	var modelo := guardar()
	for k in modelo.circuito:
		if not datos.circuito.has(k) or typeof(datos.circuito[k]) != typeof(modelo.circuito[k]):
			return false
	for k in ["pos","vel","fase","aperturas","condensado","rafaga","perdida","inyectado","tiempo_gas"]:
		if typeof(datos[k]) != typeof(modelo[k]) or not is_finite(float(datos[k])):
			return false
	if datos.fase < 0 or datos.fase > 4 or datos.circuito.hielo < 0 or datos.circuito.hielo > datos.circuito.receptor + 0.00001:
		return false
	for paquete in datos.paquetes:
		if not paquete is Dictionary or not paquete.has_all(["volumen","desde","hasta","velocidad"]):
			return false
	for k in modelo.circuito:
		circuito.set(k,datos.circuito[k])
	circuito.paquetes = datos.paquetes.duplicate(true)
	sistema.posicion = datos.pos
	sistema.velocidad = datos.vel
	abierto = sistema.posicion > 1.3
	aperturas = datos.aperturas
	fase = datos.fase
	condensado = datos.condensado
	rafaga = datos.rafaga
	gas.concentracion = datos.gas.duplicate()
	gas.perdida = datos.perdida
	gas.inyectado = datos.inyectado
	gas._acumulado = datos.tiempo_gas
	gas.version += 1
	_ultima_posicion = -1.0
	actualizar(0.0)
	ultimo = "Estado recuperado."
	return true
