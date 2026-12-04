extends Node
## Una cola por escena. Deduplica por dueño/clave y envejece prioridades
## para que una región lejana no quede esperando indefinidamente.
const Calidad = preload("res://nucleo/calidad_elementos.gd")
var pendientes: Dictionary = {}
var ejecutados: int = 0
var descartados: int = 0
var ultimo_us: int = 0
var medias: Dictionary = {}


static func obtener(nodo: Node) -> Node:
	var raiz: Node = nodo.get_tree().root
	var servicio: Node = raiz.get_node_or_null("PresupuestoElementos")
	if servicio == null:
		servicio = load("res://presentacion/elementos/presupuesto_elementos.gd").new()
		servicio.name = "PresupuestoElementos"
		servicio.process_priority = 100
		raiz.add_child(servicio)
	return servicio


func pedir(dueno: Object, clave: String, trabajo: Callable, prioridad: float = 0.0) -> void:
	var id: String = "%d/%s" % [dueno.get_instance_id(), clave]
	if pendientes.has(id):
		pendientes[id].trabajo = trabajo
		pendientes[id].prioridad = prioridad
		return
	pendientes[id] = {"dueno": weakref(dueno), "trabajo": trabajo, "prioridad": prioridad, "espera": 0.0, "clave": clave}


func cancelar(dueno: Object) -> void:
	var prefijo: String = str(dueno.get_instance_id()) + "/"
	for id in pendientes.keys():
		if String(id).begins_with(prefijo): pendientes.erase(id)


func _process(delta: float) -> void:
	procesar(delta)


func procesar(delta: float) -> void:
	var perfil: Dictionary = Calidad.valores()
	for id in pendientes:
		pendientes[id].espera += delta
	var inicio: int = Time.get_ticks_usec()
	var n: int = 0
	while not pendientes.is_empty() and n < int(perfil.trabajos):
		var mejor: String = ""
		var puntuacion: float = -INF
		for id in pendientes:
			var p: Dictionary = pendientes[id]
			var valor: float = float(p.prioridad) + float(p.espera) * 20.0
			if valor > puntuacion:
				puntuacion = valor
				mejor = id
		var pedido: Dictionary = pendientes[mejor]
		pendientes.erase(mejor)
		if pedido.dueno.get_ref() == null or not pedido.trabajo.is_valid():
			descartados += 1
			continue
		var t: int = Time.get_ticks_usec()
		pedido.trabajo.call()
		var coste: float = float(Time.get_ticks_usec() - t)
		medias[pedido.clave] = lerpf(float(medias.get(pedido.clave, coste)), coste, 0.2)
		ejecutados += 1
		n += 1
		if Time.get_ticks_usec() - inicio >= int(perfil.presupuesto_us): break
	ultimo_us = Time.get_ticks_usec() - inicio
