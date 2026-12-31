extends "res://herramientas/escenario_base.gd"

func _escenario() -> void:
	await cargar("res://escenas/PuestoLeonardo.tscn",true)
	await avanzar_s(1.0)
	var pz := maqueta.get_node("Puzles") as Puzle3D
	var carro := pz.nodo("tah_carro") as Vagoneta3D
	var lino := pz.nodo("sec_lino") as Reactivo3D
	_ok("están los dos talleres", carro != null and lino != null and maqueta.has_node("Fraga/Talleres"))
	Repertoire.max_glifos = 0
	Repertoire.max_sigils_per_page = 3
	for signo in ["suelo","haz","retardo"]:
		Repertoire.unlock_sigil(signo)
	if lino == null or carro == null:
		return
	print("INICIO ",carro.celda," VIA ",carro.rieles)
	var libre := Vector2i(74,35) if carro.celda.x == 73 else Vector2i(73,35)
	colocar_jugador(libre)
	await avanzar_s(.3)
	_ok("preparar trampa",lanzar("fuego",["suelo"],Vector3.FORWARD))
	await avanzar_s(.5)
	_ok("no disparar al plantar", not Flags.i().tiene("fraga.tahona.harina"))
	for trampa in lanzador.suelos_vivos():
		print("TRAMPA ",trampa.celda, " ",trampa.elemento, " ",trampa.caso)
	colocar_jugador(Vector2i(73,37))
	for i in 12:
		if Flags.i().tiene("fraga.tahona.harina"):
			break
		await avanzar_s(.5)
	print("PEDAL ",pz.nodo("tah_pedal").activo," posición ",celda_jugador()," libre ",libre," carro ",carro.celda," choques ",carro.choques)
	_ok("la rueda consume la trampa",Flags.i().tiene("fraga.tahona.harina") and lanzador.suelos_vivos().is_empty(),str(carro.celda))
	colocar_jugador(Vector2i(21,16))
	_ok("riego",lino.esta_mojado())
	_ok("haz simple",lanzar("fuego",["linea_x"],Vector3.RIGHT))
	await avanzar_s(1.2)
	_ok("la canaleta vuelve a mojar",lino.esta_mojado() and not lino.is_lit)
	lanzador.tinta.actual = lanzador.tinta.maxima
	_ok("haz doble carga",lanzar("fuego",["linea_x","retardo","retardo"],Vector3.RIGHT))
	await avanzar_s(7.0)
	_ok("prensa",Flags.i().tiene("fraga.secadero.lino"))
