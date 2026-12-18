extends RefCounted

## El taller comparte un solo pasado. Los índices son estables hasta reiniciar.
const Banco = preload("res://objetos/mecanismos/ensamblaje_magico.gd")
const Tiempo = preload("res://magia/cronica_temporal.gd")
const VENTANA := 8.0
const MAXIMO := Tiempo.CAPACIDAD+1
var cuadros: Array[Dictionary] = []
var tiempo := 0.0
var cursor := 0.0
var indice := -1
var presente := {}
var activa := false
var pausa := false
var origen := 0.0

func capturar(s) -> Dictionary:
	var b: Banco = s.banco
	var piezas := []
	for i in range(b.cuerpos.size()):
		var c := b.cuerpos[i]
		var p := b.red.piezas[i]
		piezas.append({"t":c.transform,"v":c.linear_velocity,"w":c.angular_velocity,
			"fijo":c.freeze,"dormido":c.sleeping,"material":Tiempo.capturar_material(p),
			"cubierta":p.cubierta})
	var aristas := {}
	for par: Vector2i in b.uniones:
		# Solo valores. Ningún Joint3D, RID, recurso o nodo pertenece a la historia.
		var datos: Dictionary = b.uniones[par].duplicate()
		datos.erase("nodo")
		aristas[par] = datos
	return {"t":tiempo,"piezas":piezas,"aristas":aristas,"anclas":b.anclas.duplicate(),
		"mano":b.mano.duplicate(),"elegido":b.elegido,"marca":b.marca,
		"energia":b.energia,"coste":b.ultimo_coste,"mensaje":b.mensaje,
		"fuentes":b.red.fuentes.duplicate(),"contactos":b.red.enlaces.duplicate(),
		"clima":b.red.clima,"exterior":b.red.exterior,
		"actor":s.actor.transform,"vel_actor":s.actor.velocity,"eje":s.rotacion,
		"carga":s.carga,"circuito":s.circuito,"estable":s.estable,
		"abierta":s.abierta,"puerta":s.puerta.transform,"victoria":s.victoria}

func registrar(s,dt: float) -> void:
	if activa or not is_finite(dt) or dt<0:
		return
	tiempo += dt
	if not cuadros.is_empty() and tiempo-float(cuadros.back().t)<1.0/Tiempo.HZ-0.000001:
		return
	cuadros.append(capturar(s))
	while cuadros.size()>MAXIMO or tiempo-float(cuadros[0].t)>VENTANA+0.000001:
		cuadros.pop_front()

func iniciar(s) -> bool:
	if activa or cuadros.is_empty():
		return false
	var b: Banco = s.banco
	if cuadros[0].piezas.size()!=b.cuerpos.size():
		return b.fallo("El inventario cambió. Reinicia la sala.")
	presente = capturar(s)
	activa = true
	pausa = false
	origen = tiempo
	cursor = tiempo
	indice = cuadros.size()
	for par: Vector2i in b.uniones:
		b._desmontar(par)
	for cuerpo in b.cuerpos:
		cuerpo.freeze = true
		cuerpo.linear_velocity = Vector3.ZERO
		cuerpo.angular_velocity = Vector3.ZERO
	return true

func _aplicar(s,f: Dictionary,soltar: bool) -> void:
	var b: Banco = s.banco
	b.mano.assign(f.mano)
	b.anclas.assign(f.anclas)
	b.elegido = f.elegido
	b.marca = f.marca
	b.energia = f.energia
	b.ultimo_coste = f.coste
	b.mensaje = f.mensaje
	b.uniones.clear()
	for par: Vector2i in f.aristas:
		var dato: Dictionary = f.aristas[par].duplicate()
		dato["nodo"] = null
		b.uniones[par] = dato
	for i in range(b.cuerpos.size()):
		var c := b.cuerpos[i]
		var guardado: Dictionary = f.piezas[i]
		c.transform = guardado.t
		var p := b.red.piezas[i]
		for campo in Tiempo.CAMPOS:
			p.set(campo,guardado.material[campo])
		p.cubierta = guardado.cubierta
		p.posicion_ambiente = c.position
	b.red.enlaces.assign(f.contactos)
	b.red.fuentes.assign(f.fuentes)
	b.red.exterior = f.exterior
	if b.red.clima!=f.clima:
		b.red.cambiar_clima(f.clima)
	b.red.resolver_corriente()
	b.actualizar_materiales()
	s.actor.transform = f.actor
	s.actor.velocity = f.vel_actor
	s.rotacion = f.eje
	s.puerta.transform = f.puerta
	s.carga = f.carga
	s.circuito = f.circuito
	s.estable = f.estable
	s.abierta = f.abierta
	s.victoria = f.victoria
	s._limites()
	if not soltar:
		return
	# Restaurar todas las poses antes de resolver cualquier restricción.
	for i in range(b.cuerpos.size()):
		var c := b.cuerpos[i]
		var guardado: Dictionary = f.piezas[i]
		c.freeze = guardado.fijo
		c.linear_velocity = guardado.v
		c.angular_velocity = guardado.w
	for par: Vector2i in b.uniones:
		if par.x not in b.mano:
			b._montar(par)
	for i in range(b.cuerpos.size()):
		if not b.cuerpos[i].freeze:
			b.cuerpos[i].sleeping = f.piezas[i].dormido

func mostrar(s,i: int) -> void:
	if not activa:
		return
	indice = clampi(i,0,cuadros.size())
	var f: Dictionary = presente if indice==cuadros.size() else cuadros[indice]
	cursor = f.t
	_aplicar(s,f,false)

func paso(s,sentido: int) -> void:
	if activa:
		pausa = true
		mostrar(s,indice+clampi(sentido,-1,1))

func avanzar(s,dt: float) -> void:
	if not activa or pausa or not is_finite(dt) or dt<=0:
		return
	cursor = maxf(cuadros[0].t,cursor-2*dt)
	var i := indice
	while i>0 and float(cuadros[i-1].t)>=cursor-0.000001:
		i -= 1
	if i!=indice:
		var objetivo := cursor
		mostrar(s,i)
		cursor = objetivo
	if indice==0:
		pausa = true

func finalizar(s,aceptar: bool) -> void:
	if not activa:
		return
	var f: Dictionary = presente
	if aceptar and indice<cuadros.size():
		f = cuadros[indice]
		cuadros.resize(indice+1)
		tiempo = f.t
	_aplicar(s,f,true)
	activa = false
	pausa = false
	presente = {}
	indice = -1
	cursor = tiempo
