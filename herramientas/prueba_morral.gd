extends SceneTree

var fallos := 0
var m := MenuPestanas.new()

func _initialize() -> void:
	call_deferred("probar")

func comprobar(bien: bool, mensaje: String) -> void:
	if not bien:
		fallos += 1
	print("OK    " if bien else "FALLO ",mensaje)

func elegir(id: String) -> void:
	for i in m.pilas().size():
		if m.pilas()[i][0] == id:
			m._elegir(i)
			return
	comprobar(false,"Falta "+id)

func tecla(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = true
	m._input(ev)

func raton(h: Control,accion: String) -> void:
	var ev: InputEventMouse
	if accion == "mover":
		ev = InputEventMouseMotion.new()
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = accion == "pulsar"
	ev.position = h.get_global_transform_with_canvas()*(h.size/2)
	m._input(ev)

func probar() -> void:
	Estado.nuevo()
	Flags.nuevo()
	var e := Estado.i()
	e.capacidad = 24
	for id in ["pocion","antidoto","tonico_tinta","balsamo_protector","pocion_grande","lavanda","baya"]:
		e.agregar(id,2)
	e.consumible_equipado = "pocion"
	root.add_child(m)
	await process_frame
	m.abrir()
	await create_timer(0.35).timeout
	m.cambiar_filtro(1)
	elegir("lavanda")
	tecla(KEY_V)
	m.orden = 4
	m._refrescar(false)
	comprobar(m._huecos[0].id=="lavanda" and m._huecos[0].favorito,"Favoritos primero")
	m.cambiar_filtro(2)
	m.cambiar_filtro(1)
	comprobar(m.detalle().id=="lavanda" and m.orden_id()=="favoritos","Recuerdo de filtro")
	var conocidas := Partida.recetas_conocidas.duplicate()
	tecla(KEY_ENTER)
	tecla(KEY_DOWN)
	tecla(KEY_ENTER)
	tecla(KEY_F)
	comprobar(e.receta_fijada=="infusion_brezo" and Partida.recetas_conocidas==conocidas,"Fijar sin revelar recetas")
	comprobar(not m.ficha.progreso(e.receta_fijada).ok,"Falta la base")
	e.almacen["helecho"] = 1
	comprobar(m.ficha.progreso(e.receta_fijada).ok,"El cofre aporta la base")
	tecla(KEY_ESCAPE)
	tecla(KEY_ESCAPE)
	comprobar(m.abierta and m.ficha.nivel==0,"Volver sin cerrar")
	m.cambiar_filtro(2)
	elegir("pocion_grande")
	var origen := m.hueco(m.elegido())
	raton(origen,"pulsar")
	raton(m._hebillas[1],"mover")
	comprobar(m.ficha.destino==1 and e.bolsillo[1]=="antidoto","Arrastrar solo anticipa")
	raton(m._hebillas[1],"soltar")
	comprobar(e.bolsillo[1]=="pocion_grande" and e.cuenta("antidoto")==2 and e.consumible_equipado=="pocion_grande","Soltar sustituye y equipa")
	raton(m._hebillas[1],"pulsar")
	raton(m._hebillas[2],"mover")
	raton(m._hebillas[2],"soltar")
	comprobar(e.bolsillo[2]=="pocion_grande" and e.bolsillo[1]=="tonico_tinta" and e.consumible_equipado=="pocion_grande","Intercambio conserva equipado")
	elegir("tonico_tinta")
	tecla(KEY_Z)
	tecla(KEY_ENTER)
	comprobar(e.bolsillo[1]=="pocion_grande","Reordenar con teclado")
	m.cerrar()
	e.registrar_uso("pocion_grande")
	var copia := Estado.new()
	copia.desde_dic(e.a_dic())
	comprobar(copia.usos_morral==e.usos_morral and copia.favoritos==e.favoritos and copia.receta_fijada==e.receta_fijada,"Persistencia")
	comprobar(Sintesis.hacer("infusion_brezo",Sintesis.sugerir("infusion_brezo"),"hoguera") and e.receta_fijada=="" and e.usos_morral.has("lavanda"),"Síntesis completa el objetivo")
	m.queue_free()
	await process_frame
	print("FALLOS: ",fallos)
	quit(1 if fallos else 0)
