extends "res://herramientas/escenario_base.gd"
## Escena real: movimiento por teclado, agua de hechizo, hielo y vuelta a A/B.
## Con ventana añade -- --capturas <carpeta> para guardar la revisión visual.
const RUTA_REF="res://escenas/PruebaAguaReferencia.tscn"
const AguaRef=preload("res://laboratorios/agua_efecto_referencia/agua_jugable.gd")
var _capturas_ref:String=""

func foto_ref(nombre:String) -> void:
	if _capturas_ref.is_empty():return
	await avanzar(4)
	await RenderingServer.frame_post_draw
	var img:Image=root.get_texture().get_image()
	img.save_png(_capturas_ref.path_join(nombre+".png"))
	print("CAPTURA ",nombre)

func _escenario() -> void:
	var args=OS.get_cmdline_user_args()
	if args.size()>=2 and args[0]=="--capturas":
		_capturas_ref=ProjectSettings.globalize_path(args[1])
		DirAccess.make_dir_recursive_absolute(_capturas_ref)
		root.size=Vector2i(1600,1000)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_REF,false)
	for i in range(120):
		if maqueta._ref_lista:break
		await process_frame
	var agua=maqueta.agua_ensayo
	var sim:AguaSim3D=Terreno3D.agua_sim
	var pz:Puzle3D=maqueta.get_node("Puzles")
	_ok("mapa sin avisos",pz.avisos.is_empty(),str(pz.avisos))
	_ok("ensayo listo y enlazado a la misma simulación del lanzador",maqueta._ref_lista and agua.sim==sim and Lanzador3D.agua_sim==sim and Mundo3D.actual.agua==sim)
	_ok("contrato del vértice oficial reconocido",AguaRef.marcas_validas(AguaRef.SH_ORILLA_GPU.code))
	_ok("B conserva el campo de orilla y usa fragmento propio",agua.material_efecto().shader.code.contains("campo_orilla") and agua.material_efecto().shader.code.contains("fragmento_jugable"))
	var p_vadeo:=Terreno3D.centro_de(Vector2i(4,6),0.0)
	var p_honda:=Terreno3D.centro_de(Vector2i(11,5),0.0)
	_ok("piscina izquierda vadeable desde el inicio",sim.profundidad_en(p_vadeo)>0.15 and sim.profundidad_en(p_vadeo)<AguaSim3D.UMBRAL_AGUA,str(sim.profundidad_en(p_vadeo)))
	_ok("piscina derecha honda",sim.profundidad_en(p_honda)>0.7,str(sim.profundidad_en(p_honda)))
	var masa:float=sim.volumen_total()
	var estado:PackedFloat32Array=sim.prof.duplicate()
	var cuerpos:Array=maqueta.flotantes_ref.duplicate()
	agua.poner_efecto(false)
	_ok("A usa exactamente el shader oficial",agua.material_efecto().shader==AguaRef.SH_ORILLA_GPU)
	agua.poner_efecto(true)
	for id in range(3):agua.poner_perfil(id)
	agua.poner_micro(false)
	agua.poner_micro(true)
	agua.poner_perfil(0)
	_ok("A/B y perfiles no escriben volumen ni reinician objetos",sim.prof==estado and is_equal_approx(sim.volumen_total(),masa) and maqueta.flotantes_ref==cuerpos)
	var ev:=InputEventKey.new()
	ev.keycode=KEY_V
	ev.pressed=true
	ev.alt_pressed=true
	root.push_input(ev)
	_ok("Alt+V cambia A/B a través de la interfaz",not agua.efecto)
	maqueta.alternar_agua()
	await avanzar_s(3)
	_ok("caja y tronco flotan; piedra descansa en el fondo",cuerpos[0].position.y>sim.superficie_en(cuerpos[0].position)-0.25 and cuerpos[1].position.y>sim.superficie_en(cuerpos[1].position)-0.3 and cuerpos[2].position.y<sim.superficie_en(cuerpos[2].position)-0.35,str(cuerpos.map(func(f):return f.position.y)))
	await foto_ref("01_nivel_agua_nueva")
	agua.poner_efecto(false)
	await foto_ref("02_nivel_agua_actual")
	agua.poner_efecto(true)
	var llegada:bool=await mover_hacia(Vector2i(4,8),14,0.4)
	_ok("WASD lleva a la jugadora a la orilla",llegada,str(celda_jugador()))
	llegada=await mover_hacia(Vector2i(4,6),12,0.4)
	_ok("la jugadora baja y vadea el agua nueva",llegada and sim.profundidad_en(jugador.position)>0.12,str(celda_jugador()))
	await foto_ref("03_vadeando")
	var estela:Dictionary=AguaOndas3D.actual.datos_estela()
	_ok("el vadeo conserva la estela del juego",(estela.cuantos as Vector2i).x>=2,str(estela.cuantos))
	_ok("las huellas alimentan la espuma temporal",agua.espuma_ref!=null and agua.material_efecto().get_shader_parameter("ref_espuma")!=null)
	llegada=await mover_hacia(Vector2i(7,6),12,0.4)
	_ok("la jugadora sale trepando del vaso",llegada and not Terreno3D.es_hueco_cauce(celda_jugador()),str(celda_jugador()))
	var antes:float=sim.volumen_total()
	var salio:bool=await lanzar_a_celda("agua",["flecha"],Vector2i(5,5),Vector2i(7,5))
	await avanzar_s(2)
	_ok("el hechizo de agua aumenta el volumen real",salio and sim.volumen_total()>antes+0.01,"%.3f -> %.3f" % [antes,sim.volumen_total()])
	await foto_ref("04_tras_hechizo_agua")
	# El frío/calor entra por la fachada real de acciones del mundo. La flecha
	# de hielo tiene su propia lógica de materia, fuera de esta prueba visual.
	colocar_jugador(Vector2i(9,6))
	maqueta.helar_fundir_prueba()
	await avanzar_s(1.5)
	_ok("el frío de prueba congela el agua física",sim.helado.count(1)>0,"trocitos helados: %d" % sim.helado.count(1))
	_ok("el material recibe la textura de hielo",agua.material_efecto().get_shader_parameter("hielo_t")!=null)
	await foto_ref("05_hielo")
	maqueta.helar_fundir_prueba()
	await avanzar_s(0.4)
	_ok("el calor de prueba devuelve el hielo a agua",sim.helado.count(1)==0)
	_ok("la prueba mantiene el balance de masa",absf(float(sim.balance().descuadre))<0.005,str(sim.balance().descuadre))
	if not _capturas_ref.is_empty():
		var f:=FileAccess.open(_capturas_ref.path_join("estado.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify({"balance":sim.balance(),"celda":str(celda_jugador()),"fallos":_fallos},"\t"))
	maqueta.queue_free()
	await avanzar(8)
