extends "res://herramientas/escenario_base.gd"
## 26/12/2026 · CASILLAS AL ALCANCE (presentacion/casillas_posicion_3d.gd) en el nivel PtPosicion: lo marcado es casilla a casilla lo que dice `rechazo_de_construccion`.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_casillas_posicion.gd

const ESCENA: String = "res://escenas/PruebaPtPosicion.tscn"
const GeometriaV2 = preload("res://magia/geometria_hechizo.gd")
const LLANO := Vector2i(8, 24)          ## en medio del claro
const PASILLO := Vector2i(8, 14)        ## pegada a la cornisa


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	await cargar(ESCENA)
	if lanzador == null:
		return
	await avanzar(5)
	_ok("0 las tres páginas están puestas", lanzador.fichas_combate.size() == 3)
	if lanzador.fichas_combate.size() != 3:
		return
	_ok("0 el interruptor viene encendido", Lanzador3D.CASILLAS_POSICION)

	# Agua + Posición: claro, andar y cornisa. Referencia medida: 28/1 en el claro, 9/20 ante la cornisa.
	await _apuntar(2, LLANO)
	_comparar("1 en el claro", 28, 1)
	_ok("1c ningún fotograma comprueba más de 5", _nodo() != null and int(_nodo().get("max_comprobadas")) <= 5, str(_nodo().get("max_comprobadas")))
	_ok("1d en reposo comprueba 1 por fotograma", int(_nodo().get("comprobadas_fotograma")) == 1, str(_nodo().get("comprobadas_fotograma")))
	print("  COSTE agua + Posición: %.2f ms el peor fotograma" % float(_nodo().get("max_ms")))
	var yo: Vector3 = jugador.position
	jugador.position = yo + Vector3(0.9, 0, 0.6)
	await avanzar(45)
	_comparar("2 andando dentro de la casilla")
	colocar_jugador(LLANO + Vector2i(1, -2))
	await avanzar(45)
	_comparar("3 al cambiar de casilla")
	colocar_jugador(PASILLO)
	await avanzar(45)
	_comparar("4 ante la cornisa", 9, 20)

	# Interruptor, con la misma tecla que la escena de prueba (U).
	_tecla(KEY_U, true)
	await avanzar(3)
	_tecla(KEY_U, false)
	_ok("5a la U apaga el interruptor", not Lanzador3D.CASILLAS_POSICION)
	_ok("5b apagado no queda nada, apuntando", lanzador.modo_lanzar and _nodos() == 0, str(_nodos()))
	_tecla(KEY_U, true)
	await avanzar(3)
	_tecla(KEY_U, false)
	await avanzar(10)
	_ok("5c y al encenderlo vuelven", Lanzador3D.CASILLAS_POSICION and _nodos() == 1, str(_nodos()))
	lanzador._cancelar_modo()
	await avanzar(3)
	_ok("6 al cancelar no quedan nodos", _nodos() == 0, str(_nodos()))

	# Tierra + Suelo + Posición (el rechazo más caro) y lanzar.
	await _apuntar(1, LLANO)
	_comparar("7 tierra + suelo + posición")
	print("  COSTE tierra + suelo + Posición: %.2f ms el peor fotograma" % float(_nodo().get("max_ms")))
	lanzador.soltar_pagina(1)
	await avanzar_s(1.2)
	_ok("8 al lanzar no quedan nodos", not lanzador.modo_lanzar and _nodos() == 0, str(_nodos()))

	# Un muro de tierra con Posición: ocupa varias casillas y sale girado según adónde apuntes. Es el caso en el que la dirección importa.
	var fichas: Array[Dictionary] = lanzador.fichas_combate.duplicate()
	for k in lanzador.rune_database:
		if Objetos.elemento_de(lanzador.rune_database[k] as RuneData) == "tierra":
			fichas[2] = {"element": k, "components": [{"sigils": ["linea_z", "linea_z", "linea_z", "posicion"]}], "origen_explicito": true}
			break
	lanzador.fichas_combate = fichas
	await _apuntar(2, PASILLO)
	var ocupa: Array = GeometriaV2.celdas((lanzador._preparado["hechizo"] as Hechizo).geo(), Vector2(lanzador._origen_vivo.x, lanzador._origen_vivo.z), Vector2(0, -1), Terreno3D.casilla)
	_ok("10a se apunta un muro de tierra con Posición, de varias casillas", (lanzador._preparado["hechizo"] as Hechizo).elemento == "tierra" and ocupa.size() > 1, str(ocupa))
	_comparar("10 muro de tierra ante la cornisa")
	var m: Dictionary = _nodo().call("marcadas")
	_ok("10b hay de las dos clases", m.values().has(true) and m.values().has(false), str(m.size()))
	lanzador._fijado = true
	lanzador._origen_fijo = lanzador._origen_vivo
	await avanzar(2)
	_ok("11 con el origen fijado no se pintan", not (_nodo() as Node3D).visible)
	lanzador._fijado = false
	await avanzar(2)
	_ok("11b y al soltarlo vuelven", (_nodo() as Node3D).visible)
	lanzador._cancelar_modo()
	await avanzar(3)

	# Sin `en_punto` no sale.
	await _apuntar(0, LLANO)
	_ok("9 un hechizo sin en_punto no lo muestra", lanzador.modo_lanzar and not bool(lanzador._preparado.get("en_punto", false)) and _nodos() == 0, str(_nodos()))
	lanzador._cancelar_modo()
	Lanzador3D.CASILLAS_POSICION = true


func _apuntar(pagina: int, c: Vector2i) -> void:
	for e in lanzador._plataformas_tierra:
		(e as Dictionary)["resta"] = 0.0
	colocar_jugador(c)
	await avanzar(10)
	lanzador.cooldown_left[pagina] = 0.0
	lanzador.tinta.rellenar_barra()
	lanzador.pulsar_pagina(pagina)
	maqueta.set("cp_apunte", 2.0 * Terreno3D.casilla)
	await avanzar(45)


func _nodos() -> int:
	return maqueta.find_children("*CasillasPosicion*", "", true, false).size()


func _nodo() -> Node:
	var l: Array[Node] = maqueta.find_children("*CasillasPosicion*", "", true, false)
	return l[0] if l.size() > 0 else null


## Lo marcado contra la regla, casilla a casilla, en un cuadrado mayor que el alcance.
func _comparar(nombre: String, valen: int = -1, no_valen: int = -1) -> void:
	if _nodo() == null:
		_ok(nombre + ": hay casillas marcadas", false, "sin nodo (modo %s)" % lanzador.modo_lanzar)
		return
	var marcadas: Dictionary = _nodo().call("marcadas")
	var yo: Vector3 = jugador.position
	var tope: float = Lanzador3D.ALCANCE_ORIGEN * Terreno3D.casilla + Lanzador3D.TOLERANCIA_ALCANCE_U
	var mal: Array = []
	var fuera: Array = []
	var si: int = 0
	var no: int = 0
	var centro: Vector2i = celda_jugador()
	for x in range(-6, 7):
		for z in range(-6, 7):
			var c: Vector2i = centro + Vector2i(x, z)
			var p: Vector3 = Terreno3D.centro_de(c, yo.y)
			if Vector2(p.x - yo.x, p.z - yo.z).length() > tope:
				if marcadas.has(c):
					fuera.append(c)
				continue
			# el origen y la dirección los pone el juego, como si se apuntara a esa casilla
			var antes: Vector3 = lanzador._origen_vivo
			lanzador._origen_vivo = yo if lanzador.en_su_casilla(p) else p
			var vale: bool = lanzador.rechazo_de_construccion(lanzador._preparado, lanzador._origen_vivo, lanzador._direccion_actual()) == ""
			lanzador._origen_vivo = antes
			if vale:
				si += 1
			else:
				no += 1
			if not marcadas.has(c) or bool(marcadas[c]) != vale:
				mal.append(c)
	_ok(nombre + ": lo marcado es lo que dice la regla", mal.is_empty() and marcadas.size() == si + no, "valen %d, no %d, marcadas %d, mal %s" % [si, no, marcadas.size(), mal])
	_ok(nombre + ": nada fuera del alcance", fuera.is_empty(), str(fuera))
	if valen >= 0:
		_ok(nombre + ": la referencia medida (%d y %d)" % [valen, no_valen], si == valen and no == no_valen, "%d y %d" % [si, no])
