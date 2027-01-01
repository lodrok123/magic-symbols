extends SceneTree
## Ejecutar con --headless. Los guardados van a un directorio de prueba separado.
var fallos := 0

func _initialize() -> void:
	Engine.set_meta("lab_sin_raton",true)
	call_deferred("_prueba")

func comprobar(bien: bool, nombre: String) -> void:
	print("FRAGA ", "OK " if bien else "FALLO ", nombre)
	if not bien: fallos += 1

func _prueba() -> void:
	Partida.carpeta = "user://prueba_fraga_%d" % Time.get_ticks_usec()
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	Partida.nueva()
	for id in ["Bosque01Prototipo01","BosqueProto02"]:
		if current_scene==null:
			var inicial: Node = load(Niveles.escena_de(id)).instantiate()
			root.add_child(inicial)
			current_scene = inicial
		var m: Node = current_scene
		comprobar(m.get("nivel")==id, "Entrada real "+id)
		var f: Node = m.get_node("Fraga")
		var t := Time.get_ticks_msec()
		while not f.get("listo") and Time.get_ticks_msec()-t<150000:
			await process_frame
		if not f.get("listo"):
			comprobar(false,"No arranca "+id)
			quit(1)
			return
		for i in 12: await process_frame
		comprobar(m.get("cp_modo")==1 and m.get("cp_preset")==3 and is_equal_approx(m.get("cp_dist"),7.0) and is_equal_approx(m.get("cp_elev"),36.0) and is_equal_approx(m.get("cp_fov"),55.0),"Cámara A4 "+id)
		var puz: Node = m.get_node("Puzles")
		if id=="Bosque01Prototipo01":
			comprobar(f._n("pan")==1 and Partida.existe(101),"Pan y guardado inicial")
			comprobar(puz.nodo("fr_jabali") is Verraco3D and puz.nodo("fr_loberno")==null and puz.nodo("enemigo_m4")!=null,"Jabalí del camposanto y Garduño")
			comprobar(puz.nodo("cats10_cofre")!=null,"Cofre de Rebote")
			for c in [Vector2i(21,85),Vector2i(10,61),Vector2i(21,70)]:
				comprobar(not Terreno3D.bloqueada(c),"Paso de bosque "+str(c))
			f._usar("menta")
			comprobar(not f._receta("elixir") and f._n("menta")==1,"Sin consumo parcial")
			f._usar("sabugueiro")
			comprobar(f._receta("elixir") and not f._receta("elixir"),"Elixir y gasto único")
			f._usar("raiz")
			f._usar("caixa1")
			f._usar("caixa1")
			comprobar(f._n("vino")==1,"Caixa única")
			f._rezar("laxe")
			f.j._morir()
			comprobar(paused and f.decision,"Pregunta antes de morir")
			f._salvar(true)
			comprobar(f._n("pan")==0 and not f.j.muerto and not paused,"Pan usado")
		else:
			comprobar(puz.nodo("fr_caza")!=null and puz.nodo("fr_caza_este")!=null,"Vakamulos")
			comprobar(puz.nodo("b2_cofre_buscar")!=null and f._n("pan")==0,"Buscar y persistencia")
			for c in [Vector2i(14,35),Vector2i(71,13),Vector2i(79,14)]:
				comprobar(not Terreno3D.bloqueada(c),"Paso de bosque "+str(c))
			f._usar("molino")
			f._cerrar()
			puz.nodo("fr_caza").emit_signal("derrotado")
			comprobar(f._receta("estofado"),"Receta completa")
			puz.nodo("fr_caza_este").emit_signal("derrotado")
			await process_frame
			comprobar(Flags.i().tiene("fraga.caza.acorazado"),"Vakamulo acorazado registrado")
			Flags.i().poner("global.biosbardo.nota")
			await process_frame
			comprobar(not puz.nodo("cat1_porton").abierta and puz.nodo("cat1_porton").llave=="fraga.muralla.permiso","La nota no abre el portón")
			f._usar("mano")
			comprobar(not Flags.i().tiene("fraga.muralla.regreso"),"Visita previa")
			f._usar("guardias")
			f._cerrar()
			f._usar("guardias")
			f._cerrar()
			comprobar(f._n("saco")==1 and not Flags.i().tiene("fraga.muralla.permiso"),"Un saco y muralla cerrada")
			f._usar("mano")
			await f._ritual()
			comprobar(Flags.i().tiene("fraga.muralla.regreso"),"Regreso al puesto")
		if id=="Bosque01Prototipo01":
			comprobar(puz.nodo("a_salida_2").usar(),"Viaje 01 a 02")
			var inicio := Time.get_ticks_msec()
			while Niveles.en_curso and Time.get_ticks_msec()-inicio<180000:
				await process_frame
			if Niveles.en_curso:
				comprobar(false,"Tiempo de viaje agotado")
				quit(1)
				return
		else:
			f._diario()
			f._cargar("laxe")
			var inicio := Time.get_ticks_msec()
			while (not current_scene or current_scene.get("nivel")=="BosqueProto02" or not current_scene.get_node("Fraga").get("listo")) and Time.get_ticks_msec()-inicio<180000:
				await process_frame
			if not current_scene or not current_scene.get_node("Fraga").get("listo"):
				comprobar(false,"Tiempo de carga agotado")
				quit(1)
				return
			var regreso := current_scene.get_node("Fraga")
			comprobar(current_scene.get("cp_modo")==1 and current_scene.get("cp_preset")==3,"Cámara A4 al cargar")
			comprobar(current_scene.get("nivel")=="Bosque01Prototipo01" and regreso._n("pan")==1 and regreso._n("saco")==0,"REZAR restaura inventario y nivel")
			comprobar(Terreno3D.celda_de(regreso.j.position).distance_to(Vector2i(14,32))<1.6,"REZAR coloca en la Laxe")
	for i in 45: await process_frame
	current_scene.queue_free()
	for i in 12: await process_frame
	print("FRAGA FIN ",fallos)
	print("FALLOS: %d" % fallos)     # la línea que lee el corredor: sin ella la daba por SIN RESULTADO aunque pasara
	quit(fallos)
