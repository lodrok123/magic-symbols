extends "res://herramientas/base_prueba.gd"

func _initialize() -> void:
	await process_frame
	Partida.carpeta = "user://fraga_reservas_%d/" % Time.get_ticks_usec()
	Partida.ruta_flags_v1 = Partida.carpeta + "flags.json"
	Partida.ruta_misiones_v1 = Partida.carpeta + "misiones.json"
	Partida.nueva()
	var taller := preload("res://escenas/talleres_leonardo.gd").new()
	var bolsa := Estado.i()
	bolsa.items.clear()
	bolsa.capacidad = 1
	bolsa.agregar("resina",19)
	taller._premiar(taller.PRENSA,"resina","Resina ×2")
	taller._premiar(taller.HORNO,"seta_asada","Setas ×2")
	_ok("reserva parcial y total",bolsa.cuenta("resina")==20 and bolsa.cuenta("seta_asada")==0 and Flags.i().valor("fraga.secadero.lino_pendiente")==1 and Flags.i().valor("fraga.tahona.harina_pendiente")==2)
	_ok("guardar",Partida.guardar(1,{"mapa_actual":"BosqueProto02"}))
	var datos := Partida.leer(1)
	datos.meta.erase("pulso_adquirible")
	datos.grimorio.glifos=["flecha","raido"]
	var archivo := FileAccess.open(Partida.ruta(1),FileAccess.WRITE)
	archivo.store_string(JSON.stringify(datos))
	archivo.close()
	Partida.nueva()
	_ok("cargar",not Partida.cargar(1).is_empty())
	_ok("migración Pulso antiguo",Flags.i().tiene("global.glifo.raido") and Flags.i().tiene("bosque01prototipo01.campana.cofre"))
	bolsa = Estado.i()
	bolsa.capacidad = 4
	taller._actualizar()
	taller._actualizar()
	taller._premiar(taller.HORNO,"seta_asada","Setas ×2")
	_ok("se recupera una sola vez",bolsa.cuenta("resina")==21 and bolsa.cuenta("seta_asada")==2,str(bolsa.items))
	taller.free()
	_cerrar_prueba()
