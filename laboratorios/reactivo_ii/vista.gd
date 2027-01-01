extends "res://herramientas/escenario_base.gd"
const F=preload("res://nucleo/fire_rune.tres")
const A=preload("res://nucleo/water_rune.tres")
func foto(id):
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	_ok("foto "+id,im.save_png("user://"+id+".png")==OK)
func _escenario():
	kit_de_pruebas=false
	await cargar("res://laboratorios/reactivo_ii/Sala11.tscn")
	await avanzar(40)
	var s=maqueta.get_node("Reactivo")
	var ps=s.piezas
	await foto("fibras")
	ps[3].on_spell_hit(A)
	ps[3].on_spell_hit(F)
	_ok("secado previo",not ps[3].estado.base.ardiendo and ps[3].estado.base.humedad==0)
	await avanzar(45)
	for i in [0,2,3,4]:
		Lanzador3D.ultimo_impacto=ps[i].global_position+Vector3(-.44,1,.48)
		ps[i].on_spell_hit(F)
		Lanzador3D.ultimo_impacto=Vector3.INF
	await avanzar(69)
	await foto("llamas")
	_ok("origen de llama en mitad izquierda",ps[3].fuego.frente.origen.x<-.3 and ps[3].fuego.frente.ardiendo)
	await avanzar(292)
	await foto("restos")
	for i in [0,2,3,4]:
		_ok("restos de "+ps[i].estado.tipo,ps[i].fuego.restos.get_child_count()>=13 and not ps[i].dibujo.visible)
	maqueta.queue_free()
	await avanzar(6)
	await cargar("res://laboratorios/reactivo_ii/Sala3.tscn")
	await avanzar(50)
	await foto("fragua")
	maqueta.queue_free()
	await avanzar(6)

	for i in [1,2,4,8]:
		await cargar("res://laboratorios/reactivo_ii/Sala%d.tscn"%i)
		await avanzar(40)
		await foto("sala%d"%i)
		maqueta.queue_free()
		await avanzar(6)
