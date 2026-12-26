extends SceneTree
# Prueba de escena. Perfilar una visita con el uniforme para las puertas familiares y el comercio.
var fallos:=0
func comprobar(cond:bool,detalle:String):
	print("OK " if cond else "FALLO ",detalle)
	if not cond:
		fallos+=1

func _initialize():
	Engine.set_meta("lab_sin_raton",true)
	await process_frame
	Flags.nuevo()
	Misiones.nuevo()
	var m=load("res://escenas/PruebaMonteSumicio.tscn").instantiate()
	root.add_child(m)
	current_scene=m
	for i in 70:
		await process_frame
	var v=m.get_node("Visita")
	Flags.i().poner(v.ADMISION)
	Flags.i().poner(v.COFRE_UNIFORME)
	v._fase=v.Fase.LIBRE
	var original=root.get_camera_3d()
	var puertas=m.get_node("Maqueta").casas().duplicate()
	puertas.append(m.get_node("Maqueta").torre)
	for puerta in puertas:
		v._colocar_mid(puerta.to_global(v._hueco_puerta(puerta)+Vector3.BACK*.36),Vector3.FORWARD)
		for j in 160:
			await process_frame
			if v._interior!=null and not v._en_transicion:
				break
		var s=v._interior
		comprobar(s!=null and s==v._casas[puerta],"Umbral "+puerta.name)
		if s==null or s!=v._casas[puerta]:
			break
		comprobar(root.get_camera_3d()==s.camara and not m.get_node("AspectoSumicio").visible,"Vista interior "+puerta.name)
		if not s.torre:
			comprobar(not s.get_node("Rotulos").is_visible_in_tree() and s.has_node("Ambientacion"),"Presentación "+puerta.name)
			var pos=s.get_node("Iria").global_position if s.has_node("Iria") else Terreno3D.centro_de(s.centro+s.VECINO,1.355)
			v._colocar_mid(pos+Vector3.RIGHT*.64,Vector3.FORWARD)
			var txt="[E] Trueque" if s.gremio else ("[E] Ver mercancía" if s.tienda else "[E] Hablar")
			comprobar(v._pista_interior()==txt,puerta.name+" "+txt)
			if not s.gremio:
				if s.tienda:
					v._colocar_mid(Terreno3D.centro_de(s.centro+s.MESA,1.355)+Vector3.BACK*.86,Vector3.FORWARD)
					comprobar(v._pista_interior().contains("síntesis"),"Mesa de síntesis")
				else:
					v._colocar_mid(s.get_node("Cofre").global_position+Vector3.LEFT*1.1,Vector3.RIGHT)
					comprobar(v._pista_interior()=="[E] Abrir cofre","Cofre "+puerta.name)
		else:
			for n in [1,2,3,4,3,2,1,0]:
				await v._cambiar_planta(signi(n-s.planta))
				var planta=s.get_node("Plantas").get_child(n)
				comprobar(s.planta==n and planta.is_visible_in_tree() and planta.has_node("Ambientacion"),"Planta "+str(n))
		v._colocar_mid(Terreno3D.centro_de(s.centro+s.salida,Terreno3D.alto_suelo),Vector3.BACK)
		await process_frame
		var e:=InputEventKey.new()
		e.keycode=KEY_E
		e.physical_keycode=KEY_E
		e.pressed=true
		Input.parse_input_event(e)
		await process_frame
		var soltar=e.duplicate()
		soltar.pressed=false
		Input.parse_input_event(soltar)
		for j in 100:
			await process_frame
			if v._interior==null and not v._en_transicion:
				break
		comprobar(v._interior==null and root.get_camera_3d()==original and m.get_node("AspectoSumicio").visible,"Regreso "+puerta.name)
	print("FALLOS: ",fallos)
	quit(1 if fallos else 0)
