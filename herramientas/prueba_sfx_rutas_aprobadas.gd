extends "res://herramientas/escenario_base.gd"
const ELEMENTOS: Dictionary = {"fuego": "fire", "agua": "water", "hielo": "ice", "rayo": "lightning", "viento": "wind", "tierra": "earth"}

func vuelo(el: String, retorna: bool = false) -> HechizoVivo:
	var r: RuneData = load("res://nucleo/%s_rune.tres" % ELEMENTOS[el])
	var h: Hechizo = Hechizo.construir(r, {"flecha": 1}, 1.0)
	h.velocidad = 1.0
	h.gravedad = 0.0
	h.distancia_max = 20.0
	h.permanencia = 0.2
	h.retorna = retorna
	return HechizoVivo.crear(h, jugador.global_position, Vector3.RIGHT, lanzador, null, {}, true)

func limpiar() -> void:
	Sfx.vaciar_registro()
	Sfx._ultima.clear()

func _escenario() -> void:
	await cargar("res://escenas/PruebaSalaGolem.tscn")
	Sfx.REGISTRAR = true
	Sensacion3D.ACTIVA = false
	limpiar()
	Sensacion3D.dano_recibido(jugador, 1.0)
	Sensacion3D.voltereta(jugador)
	Sensacion3D.recarga_lista(jugador, 0)
	for nombre in ["dano_jugadora", "voltereta", "recarga_lista"]:
		_ok(nombre + " independiente del interruptor visual", Sfx.veces(nombre) == 1)
	limpiar()
	Sensacion3D.AVISAR_RECARGAS = false
	Sensacion3D.recarga_lista(jugador, 0)
	_ok("se respeta el silencio explícito de recargas", Sfx.veces("recarga_lista") == 0)
	Sensacion3D.AVISAR_RECARGAS = true
	for el in ELEMENTOS:
		limpiar()
		var vivo: HechizoVivo = vuelo(el)
		_ok(el + ": no adelanta el impacto al nacimiento", Sfx.veces(el + "_impacto") == 0)
		vivo._sitio_golpe = vivo.p + Vector3(0.1, 0.0, 0.0)
		vivo._terminar("golpe")
		vivo._terminar("golpe")
		_ok(el + ": impacto aprobado una vez al contactar", Sfx.veces(el + "_impacto") == 1)
		var espacial: bool = false
		for nodo in root.get_children():
			if nodo is AudioStreamPlayer3D and nodo.global_position.is_equal_approx(vivo._sitio_golpe):
				if nodo.stream.resource_path.get_file() in Sfx.archivos_de(Sfx.CATALOGO[el + "_impacto"]):
					espacial = nodo.bus == Sfx3D.bus_para(nodo)
		_ok(el + ": recurso aprobado en la posición del contacto y bus del mundo", espacial)
		await process_frame
	limpiar()
	var vuelve: HechizoVivo = vuelo("agua", true)
	vuelve._fin_de_ida("golpe")
	_ok("retorno: sonido al contactar antes de regresar", Sfx.veces("agua_impacto") == 1 and vuelve.volviendo)
	limpiar()
	vuelve._terminar("retorno")
	_ok("recoger un retorno no inventa otro impacto", Sfx.veces("agua_impacto") == 0)
	var cruza: HechizoVivo = vuelo("agua")
	limpiar()
	cruza._terminar("cruce")
	_ok("cruce elemental sin falso impacto", Sfx.veces("agua_impacto") == 0)
	var c := Consumibles.new()
	c.escudo_t = 1.0
	limpiar()
	_ok("bálsamo absorbe", c.absorber(1.0))
	_ok("bálsamo usa burbuja, no madera", Sfx.veces("burbuja_rota") == 1 and Sfx.veces("escudo_golpe") == 0)
	for calidad in Objetos.CALIDADES:
		var encontrado: bool = false
		for id in Objetos.DATOS:
			if Objetos.calidad(id) == calidad:
				limpiar()
				AvisoObjeto.mostrar(lanzador, id)
				_ok("recogida " + calidad + " usa el clic elegido", Sfx.veces("recoger") == 1)
				encontrado = true
				break
		if not encontrado and calidad == Objetos.CALIDAD_RARO:      # 27/12: a propósito, ningún objeto es raro (la calidad solo la lleva un cofre)
			_ok("calidad raro sin objetos: está en AvisoObjeto.SONIDO_CALIDAD con el clic elegido", String(AvisoObjeto.SONIDO_CALIDAD.get(calidad, "")) == "recoger")
		else:
			_ok("hay objeto de calidad " + calidad, encontrado)
	limpiar()
	Sensacion3D.carga(lanzador, "agua")
	var aro: Sensacion3D.AroCarga = lanzador.get_node_or_null("AroCarga")
	_ok("carga invisible conserva el audio de agua", aro != null and not aro.visible and Sfx.veces("agua_carga_bucle") == 1)
	Sensacion3D.carga_fin(lanzador)
	limpiar()
	Sensacion3D.carga(lanzador, "fuego")
	_ok("fuego sin antiguo zumbido genérico", Sfx.veces("carga_bucle") == 0)
	Sensacion3D.carga_fin(lanzador)
	var fuego: Node = FasesFuego3D.sonido_carga(lanzador)
	_ok("crepitar de fuego conserva tono y máximo aprobados", fuego != null and is_equal_approx(float(fuego.get("pitch_scale")), 1.0) and float(fuego.get("volume_db")) <= Sfx.db_de("fuego_carga_bucle"))
	Sfx.parar(fuego)
	var golem: Golem3D = null
	for enemigo in get_nodes_in_group("combate3d"):
		if enemigo is Golem3D:
			golem = enemigo
			break
	_ok("gólem presente para comprobar coraza", golem != null)
	if golem != null:
		limpiar()
		Sfx3D._ultima.clear()
		golem._t_texto = 0.0
		golem._piedra()
		_ok("coraza del gólem usa las variantes de piedra aprobadas", Sfx.veces("golpe_piedra") == 1 and Sfx.veces("escudo_golpe") == 0)
		Sfx3D._ultima.clear()
		golem._piedra()
		_ok("el intervalo entre rótulos no silencia el siguiente golpe", Sfx.veces("golpe_piedra") == 2)
	Sensacion3D.ACTIVA = true
	# Dejar que la escena y los fundidos liberen recursos antes de cerrar.
	maqueta.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
