extends SceneTree
const Escena = preload("res://laboratorios/LabElementosIntegrados.tscn")
const Destinos = preload("res://enemigos/muestreador_destinos.gd")
var fallos: int = 0
var comprobaciones: int = 0
func _initialize() -> void: call_deferred("ejecutar")
func verificar(si: bool, texto: String) -> void:
	comprobaciones+=1
	if not si: fallos+=1; print("FALLO: ",texto)
func ejecutar() -> void:
	root.size=Vector2i(1600,1000)
	var lab := Escena.instantiate()
	root.add_child(lab)
	verificar(lab.pestañas.get_tab_count()==2,"laboratorio reúne comparación y taller")
	var comparacion: Node = lab.comparacion
	comparacion.set_process(false)
	for modo in range(5):
		comparacion.cambiar_modo(modo)
		for i in range(8): comparacion._process(0.05)
		verificar(comparacion.bancos.size()==2,"modo A/B "+str(modo))
		if modo in [0,4]:
			verificar(comparacion.bancos[1].agua.get_script().resource_path=="res://presentacion/elementos/agua_base_3d.gd","compara la base instalada")
			verificar(is_equal_approx(comparacion.bancos[0].sim.volumen_total(),comparacion.bancos[1].sim.volumen_total()),"simulación igual en A/B")
	lab.pestañas.current_tab=1
	var taller: Node = lab.taller
	for modo in range(6):
		taller.cambiar(modo)
		verificar(taller.mundo.get_child_count()>2,"taller construye estación "+str(modo))
		if modo==0:
			taller.hechizo("calor",taller.reactor)
			taller.hechizo("frio",taller.reactor)
			verificar(taller.reactor.inventario.condensada==2,"botones usan contrato de runas")
			taller.ocupada=true
			taller.hechizo("calor",taller.baba)
			verificar(taller.baba.inventario.solido==0,"ocupación bloquea tapón real")
		if modo==2: verificar(taller.greedy.rectangulos<taller.greedy.caras_sin_fusionar,"taller muestra reducción real")
	var muestreador := Destinos.new()
	var encontrado: Dictionary = muestreador.buscar(Vector3.ZERO,3,func(p: Vector3) -> Vector3: return p,func(p: Vector3) -> bool: return p.x<0)
	verificar(not encontrado.is_empty() and encontrado.posicion.x<0,"destino pasa proyección y ocupación")
	verificar(muestreador.buscar(Vector3.ZERO,3,func(p: Vector3) -> Vector3: return p,func(_p: Vector3) -> bool: return false).is_empty(),"sin espacio no hay teletransporte")
	lab.free()
	await process_frame
	print("Laboratorio integrado: ",comprobaciones," comprobaciones. TOTAL DE FALLOS: ",fallos)
	quit(1 if fallos>0 else 0)
