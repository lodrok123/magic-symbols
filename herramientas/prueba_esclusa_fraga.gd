extends "res://herramientas/escenario_base.gd"
## godot --headless --fixed-fps 60 --path . --script res://herramientas/prueba_esclusa_fraga.gd
## Suelta con animación en distintas fases de la vía. Mide la curva completa tras el choque.
var vuelo: HechizoVivo
var fin := Vector3.INF
var contacto := Vector3.INF
var inicio: int
var salida: int
var puntos := PackedVector3Array()
func observar(v: HechizoVivo) -> void:
	vuelo = v
	salida = Engine.get_physics_frames()
	v.rebotado.connect(func(q: Vector3,_d: Vector3): contacto = q)
	v.terminado.connect(func(_causa: String,q: Vector3,_n: Vector3,_m: String): fin = q)

func _escenario() -> void:
	await cargar("res://escenas/PruebaPtEsclusaFraga.tscn",true)
	if maqueta == null:
		return
	await avanzar_s(1.0)
	var pz := maqueta.get_node("Puzles") as Puzle3D
	var b := pz.nodo("cats1_br") as Reactivo3D
	var puente := pz.nodo("e_puente")
	_ok("puente recogido", not puente.tendido)
	if OS.get_cmdline_user_args().has("peso"):
		colocar_jugador(Vector2i(13,11))
		var roca := pz.nodo("e_roca")
		_ok("empuje", roca.empujar(Vector2i.RIGHT, true))
		await avanzar_s(3.0)
		print("Roca: ",roca.celda)
		_ok("roca sobre placa", pz.nodo("e_pl").activo)
		_ok("alternativa sin encender farol", puente.tendido and not b.is_lit)
		return
	lanzador.hechizo_vivo_creado.connect(observar)
	for caso in range(1):
		var fase: float = [0.0,0.25,0.6,0.9,1.2,1.6][caso % 6]
		b.apagar_llama()
		b.reiniciar_vaiven()
		await avanzar_s(fase)
		colocar_jugador(Vector2i(16,9))
		lanzador.select_page(0)
		lanzador.clear_sequence()
		lanzador.place_element("fuego")
		for g in ["flecha","rebote","buscar"]:
			lanzador.place_sigil(g)
		lanzador.cooldown_left[0] = 0.0
		lanzador.tinta.actual = lanzador.tinta.maxima
		lanzador.cast_page(0)
		var d := Vector3(1,0,-4).normalized() if caso < 6 else Vector3.FORWARD
		lanzador._punto_vivo = jugador.position + d*8
		lanzador._calcular_origen_vivo()
		var antes := b.position
		var celda := b.celda
		lanzador._pintar_marcadores()
		var pred := PrevisionHechizo.ultimo_recorrido
		var guia: PackedVector3Array = pred.caminos[0]
		var rombos: PackedVector3Array = pred.contactos[0]
		_ok("no modifica vía",antes==b.position and celda==b.celda and not b.is_lit)
		fin = Vector3.INF
		contacto = Vector3.INF
		puntos.clear()
		inicio = Engine.get_physics_frames()
		lanzador._soltar()
		for i in range(600):
			await physics_frame
			if fin != Vector3.INF:
				break
			if contacto != Vector3.INF and is_instance_valid(vuelo):
				puntos.append(vuelo.p)
		var err := 0.0
		for p in puntos:
			var dist := INF
			for i in range(1,guia.size()):
				dist = minf(dist,p.distance_to(Geometry3D.get_closest_point_to_segment(p,guia[i-1],guia[i])))
			err = maxf(err,dist)
		var final_u := fin.distance_to(guia[-1])
		var ok := b.is_lit and not puntos.is_empty() and rombos.size()==1 and contacto.distance_to(rombos[0])<0.002
		_ok("fase %.2f tiro %d" % [fase,caso],ok and err < 0.05 and final_u < 0.06,"salida=%d curva=%.4f final=%.4f esperado=%s real=%s" % [salida-inicio,err,final_u,guia[-1],fin])
		await avanzar_s(2.0)
		_ok("puente tendido por el farol", puente.tendido)
