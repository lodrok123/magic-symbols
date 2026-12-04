extends "res://herramientas/escenario_base.gd"
## Escena real, selección del libro y proyectiles reales; sin llamar las
## reacciones de las piezas directamente.
func _escenario() -> void:
	Partida.AUTOGUARDADO=false
	root.size=Vector2i(1600,1000)
	await cargar("res://escenas/PruebaMuestraMateriales.tscn",false)
	var puzles: Node = maqueta.get_node("Puzles")
	for i in range(90):
		if puzles.listo: break
		await process_frame
	_ok("catálogo del nivel sin avisos",puzles.avisos.is_empty(),str(puzles.avisos))
	var baba: Node = puzles.nodo("baba")
	var con: Node = puzles.nodo("condensador")
	var dec: Node = puzles.nodo("decantador")
	_ok("tres materiales montados en el nivel",baba!=null and con!=null and dec!=null)
	await capturar("01_entrada")
	_ok("fuego de flecha sale del libro",await lanzar_a_celda("fuego",["flecha"],Vector2i(7,11),Vector2i(5,11)))
	await avanzar(100)
	_ok("proyectil real seca la baba",baba.esta_seca)
	_ok("tapón bloquea movimiento real",Terreno3D.bloqueada(Vector2i(7,11)))
	await capturar("02_baba_seca")
	await lanzar_a_celda("tierra",["flecha"],Vector2i(7,11),Vector2i(5,11))
	await avanzar(100)
	_ok("tierra rompe el tapón y abre el paso",baba.esta_rota and puzles.nodo("paso_baba").abierta)
	await capturar("03_paso_abierto")
	colocar_jugador(Vector2i(9,12))
	_ok("la jugadora atraviesa el paso liberado andando",await mover_hacia(Vector2i(11,12),6))
	for i in range(2):
		await lanzar_a_celda("fuego",["flecha"],Vector2i(16,11),Vector2i(14,11))
		await avanzar(85)
		await lanzar_a_celda("hielo",["flecha"],Vector2i(16,11),Vector2i(14,11))
		await avanzar(85)
	_ok("fuego y frío llenan receptor y abren puerta",con.esta_lleno and puzles.nodo("paso_vapor").abierta,str(con.a_dic()))
	await capturar("04_condensador")
	await lanzar_a_celda("viento",["flecha"],Vector2i(25,11),Vector2i(23,11))
	await avanzar(100)
	_ok("viento separa aceite y abre acceso al cofre",dec.esta_separado and puzles.nodo("paso_final").abierta,str(dec.a_dic()))
	await capturar("05_capas")
	var reglas: Node = maqueta.get_node("Muestra")
	_ok("guardado de muestra mediante Partida",reglas.guardar_muestra())
	var antes: Dictionary = dec.a_dic().duplicate(true)
	await lanzar_a_celda("viento",["flecha"],Vector2i(25,11),Vector2i(23,11))
	await avanzar(100)
	_ok("otra extracción modifica ambas cantidades",dec.a_dic()!=antes)
	_ok("restauración de archivo de muestra",reglas.restaurar_muestra())
	await avanzar(20)
	_ok("archivo devuelve mezcla y recogidos",dec.a_dic()==antes)
	_ok("gates y flags restaurados",puzles.nodo("paso_baba").abierta and puzles.nodo("paso_vapor").abierta and puzles.nodo("paso_final").abierta)
	await capturar("06_restaurado")
	_ok("salida enlazada con entrada real del bosque",puzles.nodo("volver_bosque").destino=="Bosque_02:regreso_materiales")
	if OS.get_cmdline_user_args().has("probar_viaje"):
		_ok("viaje de salida inicia",puzles.nodo("volver_bosque").usar())
		if await esperar_nivel("Bosque_02"):
			maqueta=current_scene
			var bosque: Node = maqueta.get_node("Puzles")
			_ok("entrada del bosque montada",bosque.nodo("regreso_materiales")!=null)
			_ok("acceso sobre celda transitable del bosque horneado",Terreno3D.letra_de(Vector2i(32,35)) not in ["#"," "])
			_ok("viaje de regreso inicia",bosque.nodo("patio_materiales").usar())
			if await esperar_nivel("MuestraMateriales"):
				maqueta=current_scene
				var vuelto: Node = maqueta.get_node("Puzles")
				_ok("baba conserva su estado al volver",vuelto.nodo("baba").esta_rota)
				_ok("receptor conserva cantidad al volver",vuelto.nodo("condensador").inventario.condensada==4)
				_ok("capas y recogidos sobreviven al viaje",vuelto.nodo("decantador").a_dic()==antes)
				_ok("pasos resueltos siguen abiertos",vuelto.nodo("paso_baba").abierta and vuelto.nodo("paso_vapor").abierta)
	maqueta.free()
	await process_frame

func esperar_nivel(nombre: String) -> bool:
	var inicio: int = Time.get_ticks_msec()
	while Time.get_ticks_msec()-inicio<90000:
		await process_frame
		if not Niveles.en_curso and current_scene!=null and current_scene.get("nivel")==nombre:
			_ok("llegada a "+nombre,true)
			return true
	_ok("llegada a "+nombre,false)
	return false

func capturar(nombre: String) -> void:
	if DisplayServer.get_name()=="headless": return
	var carpeta: String = "res://docs/capturas/muestra_materiales_2026-12-02"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(carpeta))
	await avanzar(15)
	await RenderingServer.frame_post_draw
	var resultado: Error = root.get_texture().get_image().save_png(carpeta+"/"+nombre+".png")
	_ok("captura "+nombre,resultado==OK)
