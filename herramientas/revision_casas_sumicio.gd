extends SceneTree
# Capturas de revisión con la cámara jugable, en perfil de prueba aislado.
func _initialize():
	Engine.set_meta("lab_sin_raton",true)
	await process_frame
	Flags.nuevo()
	Misiones.nuevo()
	var m=load("res://escenas/PruebaMonteSumicio.tscn").instantiate()
	root.add_child(m)
	current_scene=m
	for i in 80:
		await process_frame
	var v=m.get_node("Visita")
	Flags.i().poner(v.ADMISION)
	Flags.i().poner(v.COFRE_UNIFORME)
	v._fase=v.Fase.LIBRE
	for puerta in m.get_node("Maqueta").casas():
		v._entrar(puerta,true)
		var s=v._interior
		datos(s)
		await foto(puerta.name)
		v._colocar_mid(s.global_position+Vector3(0,.32,-.6),Vector3.FORWARD)
		await foto(puerta.name+"2")
		v._salir()
	v._entrar(m.get_node("Maqueta").torre,true)
	var torre=v._interior
	for n in 5:
		torre.ir_a_planta(n)
		datos(torre.get_node("Plantas").get_child(n))
		var pos=torre.llegada(1) if n>0 else torre.global_position+Vector3(0,0,2.3)
		v._colocar_mid(pos,Vector3.FORWARD)
		torre.seguir(pos,0.,true)
		await foto("T"+str(n))
		v._colocar_mid(torre.global_position+Vector3(0,0,-1.6),Vector3.FORWARD)
		torre.seguir(v._mid.position,0.,true)
		await foto("N"+str(n))
		v._colocar_mid(torre.global_position+Vector3(1.8,0,3.4),Vector3.FORWARD)
		torre.seguir(v._mid.position,0.,true)
		await foto("S"+str(n))
	v._salir()
	print("FIN INTERIORES")
	quit()
func datos(s):
	print("SALA ",s.name," ",s.global_position)
	for n in s.find_children("*","Node3D",true,false):
		var path=str(s.get_path_to(n))
		if path.count("/")<=1 and not path.begins_with("Suelo/") and not path.begins_with("Muro/"):
			print("PIEZA ",path," ",s.to_local(n.global_position).snapped(Vector3.ONE*.01))
func foto(id):
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(OS.get_environment("APPDATA")+"/"+id+".jpg",.95)
	print("VISTA ",id)
