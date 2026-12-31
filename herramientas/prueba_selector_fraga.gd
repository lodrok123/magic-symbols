extends SceneTree
const T = preload("res://nucleo/tramos_fraga.gd")
var errores := 0

func _initialize() -> void:
	_prueba.call_deferred()

func comprobar(bien: bool,nombre: String) -> void:
	if not bien: errores+=1
	print(("OK " if bien else "FALLO ")+nombre)

func foto(id: String) -> void:
	if DisplayServer.get_name()=="headless":return
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("user://"+id+".jpg",.95)

func tecla(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode=k
	ev.pressed=true
	Input.parse_input_event(ev)
	await process_frame
	var soltar := InputEventKey.new()
	soltar.keycode=k
	Input.parse_input_event(soltar)
	await process_frame

func _prueba() -> void:
	var hogar := "user://revision_prueba_%d/"%Time.get_ticks_usec()
	Partida.carpeta=hogar
	Partida.ruta_flags_v1=hogar+"flags.json"
	Partida.ruta_misiones_v1=hogar+"misiones.json"
	Partida.nueva()
	Flags.i().poner("prueba.normal.marca")
	Partida.guardar(1,{"mapa_actual":"Cueva_Terrafina"})
	var copia := FileAccess.get_file_as_string(Partida.ruta(1))
	change_scene_to_file("res://escenas/MenuPrincipal.tscn")
	await scene_changed
	for i in 22:await process_frame
	var r = root.get_node_or_null("RevisionFraga")
	var perfil := OS.get_cmdline_user_args().has("--fraga")
	comprobar(current_scene.ids().has("tramos")==perfil and is_instance_valid(r)==perfil,"visibilidad del perfil")
	if not perfil or not r:
		print("FALLOS: ",errores)
		quit(errores)
		return
	await foto("menu")
	current_scene.fila = current_scene.ids().find("tramos")
	await tecla(KEY_ENTER)
	comprobar(r.fondo.visible,"abrir desde el menú")
	await tecla(KEY_RIGHT)
	comprobar(r.capitulo.selected==1,"navegación por capítulo")
	await tecla(KEY_DOWN)
	comprobar(r.lista.get_selected_items()[0]==1,"navegación por sala")
	await tecla(KEY_ESCAPE)
	comprobar(not r.fondo.visible and current_scene.is_processing_input(),"cancelar")
	r.abrir()
	for i in T.SALAS.size():
		var s: Array=T.SALAS[i]
		r._grupo(s[0],i)
		var bien: bool = r.indice==i and ResourceLoader.exists(Niveles.escena_de(T.mapa(s))) and r.titulo.text==s[1]
		T.preparar(s)
		for g in T.GANADOS:
			bien = bien and Flags.i().tiene("global.glifo."+String(g[1]))==(s[4]>=g[0]) and Flags.i().tiene(g[2])==(s[4]>=g[0])
		bien = bien and Flags.i().tiene(HiloDemo.F_PERMISO)==(s[4]==12) and Estado.i().cuenta("brazal_resguardo")==int(s[4]>=11)
		bien = bien and Mejoras.nivel("huecos_glifo")==int(s[4]>=3)
		if String(s[5]).begins_with("jefe") and s[5]!="jefe4":
			bien = bien and int(Flags.i().valor(HiloDemo.F_FASE,0))==int(String(s[5]).right(1))
		comprobar(bien,"estado "+str(i)+" "+s[1])
	var idx := -1
	for i in T.SALAS.size():
		if T.SALAS[i][5]=="esclusa":idx=i
	r._grupo(2,idx)
	await foto("selector")
	r.cerrar()
	await tecla(KEY_F6)
	for i in 25:await process_frame
	comprobar(r.visor.visible and r.visor.text.contains("P95"),"medición F6")
	await foto("medicion")
	if not OS.get_cmdline_user_args().has("corto"):
		r.abrir()
		await tecla(KEY_ENTER)
		for i in 4:await process_frame
		comprobar(Partida.carpeta!=hogar and Niveles.entrando,"carpeta de ensayo")
		while Niveles.entrando: await process_frame
		for i in 35:await process_frame
		var j = Niveles._jugador(self)
		comprobar(j!=null and Terreno3D.celda_de(j.position)==Vector2i(68,64) and Repertoire.sigil_active("buscar") and not Repertoire.sigil_active("suelo"),"aparición y libro de la esclusa")
		comprobar(Partida.guardar(1,{"mapa_actual":"BosqueProto02"}),"guardar el ensayo")
		await foto("juego")
		await Niveles.entrar(self,MenuPausa.RUTA_MENU_PRINCIPAL,true,false)
		comprobar(Partida.carpeta==hogar and copia==FileAccess.get_file_as_string(Partida.ruta(1)) and Partida.leer(1).flags.has("prueba.normal.marca"),"partida intacta al volver")
		comprobar(current_scene.ids().has("continuar") and not Partida.existe(0),"Continuar original")
	print("FALLOS: ",errores)
	quit(errores)

