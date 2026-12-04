extends SceneTree
const Escena=preload("res://laboratorios/LabAguaVaporCompleto.tscn")
var fallos:int=0
var comprobaciones:int=0


func _ok(v:bool,texto:String)->void:
	comprobaciones+=1
	if not v:fallos+=1;print("FALLO: ",texto)


func _initialize()->void:
	call_deferred("_ejecutar")


func _ejecutar()->void:
	root.size=Vector2i(1600,1000)
	var lab:=Escena.instantiate()
	root.add_child(lab)
	lab.set_process(false)
	_ok(lab.bancos.size()==2,"la escena monta dos mundos independientes")
	_ok(lab.bancos[0].viewport.world_3d!=lab.bancos[1].viewport.world_3d,"cada lado tiene World3D propio")
	for accion in ["agua","calor","hielo","deshielo","presa","presa"]:
		lab.accion(accion)
		for i in range(4):lab._process(1.0/30.0)
		_ok(absf(lab.bancos[0].sim.volumen_total()-lab.bancos[1].sim.volumen_total())<0.00001,"misma física tras "+accion)
	lab._girar()
	lab._proyeccion()
	_ok(lab.bancos[0].camara.global_transform==lab.bancos[1].camara.global_transform,"las cámaras conservan la misma posición")
	lab.cambiar_modo(1)
	for variante in range(3):
		lab.opcion_vapor=variante
		lab.reiniciar()
		lab.accion("vapor")
		_ok(lab.bancos[1].vapor.get_child_count()>0,"variante de vapor "+str(variante)+" emite")
	lab.cambiar_modo(2)
	for i in range(8):lab._process(0.05)
	_ok(lab.gas.total()>0.0 and lab.bancos[1].gas.subidas>1,"la nube usa una densidad dinámica")
	lab.cambiar_modo(3)
	for i in range(10):lab._process(0.05)
	_ok(lab.particulas.posiciones.size()>0 and lab.superficie.triangulos>0,"el chorro construye una malla desde sus gotas")
	lab.cambiar_modo(4)
	for i in range(12):lab._process(0.05)
	_ok(lab.bancos[0].agua!=null and lab.bancos[1].gas!=null and lab.bancos[1].chorro!=null,"el conjunto compone las mejoras simultáneamente")
	_ok(absf(lab.bancos[0].sim.volumen_total()-lab.bancos[1].sim.volumen_total())<0.00001,"el conjunto mantiene iguales los volúmenes del agua")
	lab.free()
	await process_frame
	print("Agua/vapor escena: %d comprobaciones; TOTAL DE FALLOS: %d"%[comprobaciones,fallos])
	quit(1 if fallos>0 else 0)
