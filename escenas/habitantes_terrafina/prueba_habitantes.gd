extends SceneTree
var errores:=0
var eventos:=0
func comprobar(ok:bool,t:String):
	print("OK " if ok else "FALLO ",t)
	if not ok:errores+=1
func _initialize():
	iniciar.call_deferred()
func iniciar():
	var sc=load("res://escenas/habitantes_terrafina/Prueba.tscn")
	if sc==null:quit(1);return
	var n=sc.instantiate()
	root.add_child(n)
	current_scene=n
	for i in 60:await process_frame
	var p=n.get_node("Poblacion")
	comprobar(p.registrados.size()==2,"dos vecinos existentes")
	comprobar(p.jugador!=null,"jugadora")
	p.conversacion.connect(func(_id,_accion):eventos+=1)
	var j=p.jugador
	var pos=j.global_position
	for h in p.get_children():
		if not h.has_method("abrir"):continue
		j.global_position=h.global_position+Vector3(0,0,0.7)
		comprobar(p.cerca()==h,"cerca "+str(h.name))
		comprobar(p.interactuar() and h.charlando and h.estado=="hablar","diálogo "+str(h.name))
		var a=h.position
		for i in 4:await process_frame
		comprobar(a==h.position,"pausa")
		p.interactuar()
		comprobar(not h.charlando,"cierre")
		p.interactuar()
		comprobar(h.ficha.al_volver in p.caja.text,"segunda frase")
		p.terminar(false)
	comprobar(eventos==3,"una señal por cierre confirmado")
	j.global_position=pos
	var m=p.get_node("Mensajero")
	var origen=m.position
	m.pausa=0
	for i in 12:await process_frame
	comprobar(m.position.distance_to(origen)>0.05 and m.estado=="caminar","reanuda paseo")
	print("FIN ",errores)
	quit(errores)
