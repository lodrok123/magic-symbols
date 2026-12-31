extends "res://herramientas/escenario_base.gd"
const F=preload("res://nucleo/fire_rune.tres")
const A=preload("res://nucleo/water_rune.tres")
func foto(id):
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	_ok("foto "+id,im.save_png("user://"+id+".png")==OK)
func _escenario():
	kit_de_pruebas=false
	for i in range(1,7):
		await cargar("res://laboratorios/taller_v/Sala%d.tscn"%i)
		await avanzar(80)
		await foto("taller%d"%i)
		maqueta.queue_free()
		await avanzar(6)
