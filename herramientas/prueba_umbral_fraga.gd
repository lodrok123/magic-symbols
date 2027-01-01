extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	Partida.carpeta = "user://umbral_fraga_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Partida.nueva()
	Partida.AUTOGUARDADO_EN_HEADLESS = true
	kit_de_pruebas = false
	Flags.i().poner("fraga.muralla.permiso")
	await cargar("res://escenas/PruebaBosqueProto02.tscn",false)
	current_scene = maqueta
	await avanzar_s(1.0)
	var pz := maqueta.get_node("Puzles") as Puzle3D
	var salida := pz.nodo("a_salida_2") as SalidaNivel3D
	_ok("permiso abre",pz.nodo("cat1_porton").abierta)
	_ok("perfil de salida",(salida.get_script()==preload("res://objetos/fin_salida_demo.gd")) == HiloDemo.acaba_en(HiloDemo.FIN_FRAGA))
	if not HiloDemo.acaba_en(HiloDemo.FIN_FRAGA):
		return
	colocar_jugador(Vector2i(82,5))
	await avanzar_s(.5)
	await mover_hacia(Vector2i(82,2),8.0,.25)
	await avanzar(5)
	_ok("final sin viaje", FinDemo.terminada(HiloDemo.FIN_FRAGA) and not Niveles.en_curso and not Flags.i().tiene("global.sello.agua"))
	_ok("retorno seguro",Terreno3D.celda_de(FinDemo._guardar.get("posicion",Vector3.ZERO))==Vector2i(82,5))
	var datos := Partida.leer(Partida.RANURA_AUTO)
	var j: Dictionary = datos.get("jugadora",{})
	var pos: Array = j.get("posicion",[])
	_ok("archivo auto",j.get("mapa_actual")=="BosqueProto02" and j.get("entrada")=="desde_proto02" and datos.get("flags",{}).has("demo.fraga.fin") and pos.size()==3 and Terreno3D.celda_de(Vector3(pos[0],pos[1],pos[2]))==Vector2i(82,5))
	FinDemo._quitar_rotulo(self)
	_ok("sin repetición",not salida.usar())
