extends SceneTree
## Ejecutar con --headless. Los guardados van a un directorio de prueba separado.
var fallos := 0

func _initialize() -> void:
	Engine.set_meta("lab_sin_raton",true)
	call_deferred("_prueba")

func comprobar(bien: bool, nombre: String) -> void:
	print("BIOSBARDO ", "OK " if bien else "FALLO ", nombre)
	if not bien: fallos += 1

func _prueba() -> void:
	Partida.carpeta = "user://prueba_fraga_%d" % Time.get_ticks_usec()
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	Partida.nueva()
	if not Niveles.existe(HiloDemo.N_PUESTO):
		Niveles.registrar(HiloDemo.N_PUESTO,"res://escenas/PuestoLeonardo.tscn")      # mientras no tenga su fila en Niveles.ESCENAS
	create_timer(300,true).timeout.connect(func(): quit(99))
	var inicial: Node = load(Niveles.escena_de("BosqueProto02")).instantiate()
	root.add_child(inicial)
	current_scene = inicial
	var f := inicial.get_node("Fraga")
	while not f.listo: await process_frame
	f.j.position = f._p(71,13)
	f._usar("mano")
	comprobar(not paused and not f.salida_puesto,"Cerrada sin peaje")
	f._usar("guardias")
	f._cerrar()
	CicloDia3D.HORA = 13
	f._usar("mano")
	comprobar(paused and f.panel.visible,"Ofrece el ritual")
	f._cerrar()
	comprobar(f._n("saco")==1 and not f.salida_puesto and not CicloDia3D.es_noche(),"Cancelar conserva saco y hora")
	f._poner("muralla","regreso")
	Misiones.i().objetivo_hecho("fraga_biosbardo",0)
	f._usar("mano")
	await f._ritual()
	comprobar(not paused and CicloDia3D.es_noche() and f.salida_puesto!=null and f._n("saco")==0,"Ritual en partida anterior")
	f._usar("mano")
	while Niveles.en_curso: await process_frame
	# 22/12/2026 (hilo de la demo): la mano roja lleva al puesto de Leonardo, no al Bosque 03. Lo que pasa dentro lo mira prueba_puesto_leonardo.gd.
	comprobar(current_scene.nivel==HiloDemo.N_PUESTO,"Entrada al puesto de Leonardo")
	if current_scene.nivel!=HiloDemo.N_PUESTO:
		quit(1)
		return
	var entrada: Node = Niveles._entrada(self,HiloDemo.ENTRADA_DESDE_FRAGA)
	var jug: Node3D = Niveles._jugador(self)
	comprobar(entrada!=null and Terreno3D.celda_de(jug.position).distance_to(entrada.celda)<2,"Llegada por la valla")
	comprobar(current_scene.cp_modo==1 and current_scene.cp_preset==3,"Cámara A4")
	for i in 60: await process_frame
	comprobar(Misiones.i().estado("fraga_refugio")=="activa","Buscar refugio")
	comprobar(current_scene.get_node("Puzles").nodo(HiloDemo.SALIDA_BOSQUE).usar(),"Salida al bosque 02")
	while Niveles.en_curso: await process_frame
	f = current_scene.get_node("Fraga")
	while not f.listo: await process_frame
	comprobar(current_scene.nivel=="BosqueProto02" and f.salida_puesto!=null and Terreno3D.celda_de(f.j.position).distance_to(Vector2i(71,14))<2,"Valla abierta al volver")
	f._usar("guardias")
	# Desde el 22/12 los guardias hablan en una conversación con voz, que pausa el juego hasta cerrarla.
	comprobar(f._n("saco")==0 and paused and is_instance_valid(f.conversacion),"Sin duplicar saco")
	f._cerrar()
	comprobar(not paused and f.conversacion==null,"Al cerrar la conversación sigue el juego")
	print("BIOSBARDO FIN ",fallos)
	quit(fallos)
