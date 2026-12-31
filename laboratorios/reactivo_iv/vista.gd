extends "res://herramientas/escenario_base.gd"
const F=preload("res://nucleo/fire_rune.tres")
const A=preload("res://nucleo/water_rune.tres")
func foto(id):
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	_ok("foto "+id,im.save_png("user://"+id+".png")==OK)
func _escenario():
	kit_de_pruebas=false
	for i in [1,2,3,4,5]:
		if not OS.get_cmdline_user_args().is_empty() and not str(i) in OS.get_cmdline_user_args():continue
		await cargar("res://laboratorios/reactivo_iv/Sala%d.tscn"%i)
		await avanzar(92)
		await foto("gondIV%d"%i)
		var s=maqueta.get_node("Reactivo")
		if i==2:
			s.piezas.cuba.on_spell_hit(F)
			await avanzar(40)
			await foto("Aceite")
		if i==5:
			s.piezas.tela.on_spell_hit(A)
			s.piezas.horno.on_spell_hit(F)
			s.piezas.cuba.on_spell_hit(A)
			await avanzar(116)
			await foto("Presion")
			s.piezas.frio.on_spell_hit(A)
			s.piezas.llave.on_spell_hit(A)
			await avanzar(70)
			await foto("Retorno")
			await avanzar(165)
			_ok("Ciclo con cámara",s.resuelta and s.logro==100)
		maqueta.queue_free()
		await avanzar(6)
