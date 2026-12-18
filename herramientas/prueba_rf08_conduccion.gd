extends SceneTree
## RF08 (15/12/2026, docs/PLAN_REACTIVIDAD_2026-12-14.md): bloque conductor, cable de dos contactos y receptor. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_rf08_conduccion.gd
## Controles de aceptación del plan: dos contactos de un mismo pulso no duplican la activación; dos fuentes independientes conservan su duración;
## el resultado no se extiende a la superficie helada. Más los controles negativos del cable (cortado, sin contacto) y del bloque (en marcha).

var _fallos: int = 0
var _mundo: Node3D = null
var _fx: Vfx3D = null


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _terreno() -> void:
	# y=2:  . E ~ ~ . . . . ~ ~ . .      (E = la fuente en tierra, x=1; agua 2-3 y 8-9)
	# y=5:  . . ~ ~ . ~ ~ . . . . .      (para el bloque conductor: hueco seco en x=4)
	var filas: PackedStringArray = []
	for y in range(12):                      # cuadrado: en_mapa mide el lado por las filas
		var f: String = "............"
		if y == 2:
			f = "..~~....~~.."
		elif y == 5:
			f = "..~~.~~....."
		filas.append(f)
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	Terreno3D.conductores.clear()
	Terreno3D.saltos_conduccion.clear()
	Terreno3D.estados.limpiar()


func _corriente(origen: Vector2i) -> Array:
	var f := func(c: Vector2i) -> bool: return Terreno3D.en_mapa(c) and Terreno3D.conduce(c)
	return EmisorRayo3D.agua_conectada(origen, f)


func _emisor(c: Vector2i) -> EmisorRayo3D:
	var em := EmisorRayo3D.new()
	em.preparar(_mundo, c)
	_mundo.add_child(em)
	em.set_process(false)                       # la prueba suelta y apaga a mano
	return em


func _initialize() -> void:
	await process_frame
	_mundo = Node3D.new()
	root.add_child(_mundo)
	_fx = Vfx3D.new()
	_mundo.add_child(_fx)
	_terreno()
	var fuente := Vector2i(1, 2)

	# 1) Sin cable: la corriente se queda en el agua de la fuente.
	var sin: Array = _corriente(fuente)
	_ok("1 sin cable la corriente no cruza el tramo seco", sin.has(Vector2i(3, 2)) and not sin.has(Vector2i(8, 2)), str(sin))

	# 2) Cable de (4,2) a (7,2): entra por un contacto, sale por el otro y sigue por el agua de allí.
	var cable := CableRayo3D.new()
	cable.preparar(Vector2i(4, 2), Vector2i(7, 2))
	_mundo.add_child(cable)
	var con: Array = _corriente(fuente)
	_ok("2 con cable la corriente llega al agua del otro lado", con.has(Vector2i(4, 2)) and con.has(Vector2i(7, 2)) and con.has(Vector2i(8, 2)) and con.has(Vector2i(9, 2)), str(con))
	var unicas: Dictionary = {}
	for c in con:
		unicas[c] = true
	_ok("2 ninguna casilla entra dos veces", unicas.size() == con.size(), "%d / %d" % [unicas.size(), con.size()])
	_ok("2 el tramo seco entre los contactos NO lleva corriente", not con.has(Vector2i(5, 2)) and not con.has(Vector2i(6, 2)))

	# 3) Cortado: ni salto ni contactos. Unido otra vez: vuelve. Una señal por cambio.
	var cambios: Array = []
	cable.cambio.connect(func(si: bool) -> void: cambios.append(si))
	cable.cortar()
	cable.cortar()
	var cortado: Array = _corriente(fuente)
	_ok("3 cortado no conduce ni deja contactos", not cortado.has(Vector2i(8, 2)) and not cortado.has(Vector2i(4, 2)) and Terreno3D.saltos_conduccion.is_empty(), str(cortado))
	cable.unir()
	_ok("3 unido vuelve a conducir, con una señal por cambio", _corriente(fuente).has(Vector2i(8, 2)) and cambios == [false, true], str(cambios))

	# 4) Un contacto que no toca nada con corriente: el cable no inventa corriente.
	var suelto := CableRayo3D.new()
	suelto.preparar(Vector2i(6, 6), Vector2i(10, 6))
	_mundo.add_child(suelto)
	var c4: Array = _corriente(fuente)
	_ok("4 un cable sin contacto con la corriente no se electrifica", not c4.has(Vector2i(6, 6)) and not c4.has(Vector2i(10, 6)))
	suelto.free()

	# 5) Dos contactos de un mismo pulso no duplican: un tótem de rayo que toca los DOS contactos de un cable corto se activa una vez.
	cable.free()
	var corto := CableRayo3D.new()
	corto.preparar(Vector2i(4, 2), Vector2i(6, 2))
	_mundo.add_child(corto)
	var totem := Reactivo3D.new()
	totem.preparar("totem", Vector2i(5, 3), "rayo", _fx, null)
	totem.position = Terreno3D.centro_de(Vector2i(5, 3), 0.0)
	_mundo.add_child(totem)
	var veces: Array = [0]
	totem.connect("activado", func(_a: Variant = null, _b: Variant = null) -> void: veces[0] += 1)
	var em := _emisor(fuente)
	em._soltar()
	_ok("5 el pulso llega a los dos contactos", em.electrificada.has(Vector2i(4, 2)) and em.electrificada.has(Vector2i(6, 2)), str(em.electrificada))
	_ok("5 el tótem que toca los dos contactos se activa UNA vez", bool(totem.get("activo")) and em.activaciones == 1 and int(veces[0]) == 1, "activaciones %d · señales %d" % [em.activaciones, veces[0]])
	corto._process(0.1)
	corto._process(0.1)
	_ok("5 el cable cuenta UN pulso por descarga", corto.pulsos == 1 and corto.con_corriente, str(corto.pulsos))
	em._apagar()
	corto._process(0.1)
	em._soltar()
	corto._process(0.1)
	_ok("5 la segunda descarga no reactiva el tótem ya activo y es otro pulso", em.activaciones == 1 and em.n_descarga == 2 and corto.pulsos == 2, "act %d · n %d · pulsos %d" % [em.activaciones, em.n_descarga, corto.pulsos])
	em._apagar()

	# 6) Dos fuentes independientes conservan su duración: al apagarse una, lo que la otra sigue electrificando no se apaga.
	var em2 := _emisor(Vector2i(4, 1))            # otra fuente, en tierra, junto al agua (3,2)... y al contacto (4,2)
	em._soltar()
	em2._soltar()
	var e: EstadosSuelo3D = Terreno3D.estados
	var comun := Vector2i(3, 2)
	_ok("6 las dos fuentes electrifican la misma agua", em.electrificada.has(comun) and em2.electrificada.has(comun))
	em._apagar()
	_ok("6 al apagarse la primera, la casilla común sigue electrificada", e.tiene(comun, EstadosSuelo3D.ELECTRIFICADA))
	em2._apagar()
	_ok("6 al apagarse la segunda, se quita", not e.tiene(comun, EstadosSuelo3D.ELECTRIFICADA))
	em2.free()

	# 7) No se extiende al hielo: el agua helada corta, y el cable no la salta.
	Terreno3D.poner_helada(Vector2i(8, 2), true)
	var helada: Array = _corriente(fuente)
	_ok("7 el agua helada del otro lado no conduce", not helada.has(Vector2i(8, 2)) and not helada.has(Vector2i(9, 2)), str(helada))
	Terreno3D.poner_helada(Vector2i(8, 2), false)
	corto.free()
	totem.free()

	# 8) Bloque conductor: parado en el hueco seco une las dos aguas; en marcha, no; y la conducción va con él.
	var f5 := Vector2i(1, 5)
	_ok("8 sin bloque el hueco seco corta", not _corriente(f5).has(Vector2i(5, 5)))
	var piedra := BloqueEmpujable3D.new()
	piedra.preparar(Vector2i(4, 5), "piedra", null)
	_mundo.add_child(piedra)
	piedra._poner_conduccion()
	_ok("8 un bloque normal no conduce", not _corriente(f5).has(Vector2i(5, 5)))
	piedra.conductor = true
	piedra._poner_conduccion()
	_ok("8 el bloque conductor parado une las dos aguas", _corriente(f5).has(Vector2i(4, 5)) and _corriente(f5).has(Vector2i(6, 5)), str(_corriente(f5)))
	piedra.moviendo = true
	piedra._poner_conduccion()
	_ok("8 en marcha no conduce", not _corriente(f5).has(Vector2i(5, 5)))
	piedra.moviendo = false
	piedra.celda = Vector2i(4, 6)
	piedra._poner_conduccion()
	_ok("8 la conducción se va con el bloque (no deja rastro en la casilla anterior)", not Terreno3D.conductores.has(Vector2i(4, 5)) and Terreno3D.conductores.has(Vector2i(4, 6)))
	piedra.free()
	_ok("8 al quitar el bloque no queda conductor", not Terreno3D.conductores.has(Vector2i(4, 6)), str(Terreno3D.conductores))

	Terreno3D.conductores.clear()
	Terreno3D.saltos_conduccion.clear()
	Terreno3D.estados.limpiar()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
