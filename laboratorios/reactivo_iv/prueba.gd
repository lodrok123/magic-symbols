extends "res://herramientas/escenario_base.gd"
var s
func tiro(c:Vector2i,el:String,gs:Array=["flecha"],dir:=Vector3.FORWARD,t:=1.75):
	colocar_jugador(c)
	await avanzar(5)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(el)
	for g in gs:lanzador.place_sigil(g)
	lanzador.cooldown_left[0]=0
	if lanzador.tinta!=null:lanzador.tinta.actual=lanzador.tinta.maxima
	var ok=lanzador.lanzar_pagina_ya(0,jugador.position,dir)
	_ok(el+" "+str(gs),ok)
	await avanzar_s(t)
	print("TIRO ",s.numero," ",el," ",s.ultimo," ",s.maquina.datos())
func _escenario():
	kit_de_pruebas=false
	var casos="1,2,3,4,5,11,12,13,14,15,22,25"
	if OS.get_cmdline_user_args().size():casos=OS.get_cmdline_user_args()[0]
	for k in casos.split(","):
		var caso:=int(k)
		var i:=caso%10
		await cargar("res://laboratorios/reactivo_iv/Sala%d.tscn"%i)
		await avanzar(8)
		s=maqueta.get_node("Reactivo")
		_ok("Inicial %d"%caso,s.lista and not s.resuelta and Repertoire.active_elements().size()==2)
		var tiros:Array={
			1:["6e"],11:["4f","8a"],
			2:["4a","8a","6f"],12:["4f","8a","4a"],22:["4a","6f"],
			3:["4a","6f"],13:["6f","4a"],
			4:["9a","3a","5f"],14:["7e","5f","3a","9a","7e"],
			5:["9a","3a","5f","7a","6e"],15:["7a","9a","5f","3a","6a"],25:["3a","5f","7a","6e"]}[caso]
		for a in tiros:
			var x:=int(a[0])
			if a[1]=="e":
				colocar_jugador(Vector2i(x,6))
				await avanzar(6)
				s.usar()
				await avanzar_s(.5)
			else:await tiro(Vector2i(x,7),"agua" if a[1]=="a" else "fuego")
		await avanzar_s(9.)
		print("CASO ",caso," ",s.maquina.ruta," salud ",s.salud()," ",s.maquina.datos())
		_ok("Resultado %d"%caso,not s.resuelta and s.salud()==0 if caso>=20 else s.resuelta)
		if caso==12:_ok("Flota ardiendo",s.maquina.origen_fuego)
		if i in [2,5] and caso<20:_ok("Perfecta %d"%caso,s.logro==100)
		_ok("Balance %d"%caso,absf(s.maquina.balance())<.001)
		s.salir("prueba")
		maqueta.queue_free()
		await avanzar(6)
