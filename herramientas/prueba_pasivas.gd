extends SceneTree

var fallos := 0

func _initialize() -> void:
	call_deferred("probar")

func mirar(etiqueta: String, ok: bool) -> void:
	print(("OK " if ok else "FALLO ") + etiqueta)
	if not ok:
		fallos += 1

func probar() -> void:
	Estado.nuevo()
	Flags.nuevo()
	var e := Estado.i()
	var j := Jugador3D.new()
	j.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(j)
	j.pj = Pj3D.new()
	j.add_child(j.pj)
	var pj := j.pj
	mirar("modelo intermedio",pj.cargar("jugadora_intermedia"))
	e.agregar("atuendo_lobo",1)
	e.agregar("atuendo_sumicio",1)
	e.agregar("pocion",1)
	var objeto := BotinObjeto3D.new()
	var oro := Combate3D.Botin3D.new()
	objeto.jugador = j
	oro.jugador = j
	for b in [objeto,oro]:
		b.position = Vector3(2.65,0,0)
	mirar("radio normal",not objeto._cerca_para_iman() and not oro._cerca_para_iman())
	for id in Atuendos.ids():
		mirar(id,Atuendos.poner(pj,id) and pj.atuendo_actual() == id)
		var total := 0
		for otro in Atuendos.ids():
			if j.factor_atuendo(otro)!=1.0:
				total+=1
		mirar("una sola pasiva",total==1)
		mirar("radio",is_equal_approx(j.radio_botin(2.4),2.76 if id=="atuendo_verde" else 2.4))
		if id=="atuendo_verde":
			mirar("atracción de objetos y oro",objeto._cerca_para_iman() and oro._cerca_para_iman())
			oro.position.x=2.8
			mirar("límite",not oro._cerca_para_iman())
		var guardia := Guardia.new(j)
		guardia.aguante=0
		guardia.t_baja=0
		guardia.paso(0.5)
		mirar("espera sin cambios",guardia.aguante==0)
		guardia.t_baja=1
		guardia.paso(1.0)
		mirar("guardia",is_equal_approx(guardia.aguante,16.1 if id=="atuendo_aventurera" else 14.0))
		var enemigo := Node.new()
		j.tinta.actual=0
		mirar("tinta",is_equal_approx(j.tinta.premiar_reaccion(enemigo,"congelado"),23.0 if id=="atuendo_sumicio" else 20.0))
		mirar("sin repetir",j.tinta.premiar_reaccion(enemigo,"congelado")==0.0)
		j.tinta.actual=99
		mirar("tope",j.tinta.premiar_reaccion(enemigo,"hundido")==1.0)
		enemigo.free()
		if id=="atuendo_teja":
			j.vida=45
			j.en_suelo=true
			mirar("beber",j.usar_pocion() and is_equal_approx(j._t_beber,1.2))
			Atuendos.poner(pj,"atuendo_verde")
			mirar("tiempo de bebida fijado",is_equal_approx(j._t_beber,1.2))
			j._cancelar_beber()
			mirar("interrupción",j.vida==45 and e.cuenta("pocion")==1)
		if id=="atuendo_lobo":
			j._iniciar_voltereta(Vector3.RIGHT)
			mirar("recarga",is_equal_approx(j.roll_cd(),1.35) and is_equal_approx(j.roll_cooldown_fraction(),1))
			Atuendos.poner(pj,"atuendo_verde")
			mirar("recarga fijada",is_equal_approx(j.roll_cd(),1.35) and is_equal_approx(j.roll_cooldown_fraction(),1))
	objeto.free()
	oro.free()
	j.free()
	print("FALLOS: ",fallos)
	quit(fallos)
