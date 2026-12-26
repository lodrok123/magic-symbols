extends "res://herramientas/prueba_cuestas.gd"
## 25/12/2026 · PtAserradero: la sala «Lo que pesa no sube» con carros y balanza. Mismas reglas que en el puesto, más lo que hacen el atascado y la balanza.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_aserradero.gd

const ESCENA: String = "res://escenas/PruebaPtAserradero.tscn"
const VACIA := Vector2i(10, 3)          ## el plato libre, en casillas de la sala


func _escenario() -> void:
	o = Vector2i(4, 4)
	id = "as_"
	await _sala_as()
	var malos: Array = z.avisos.filter(func(a: String) -> bool: return a.contains("as_"))
	_ok("1 monta sin avisos", z.avisos.is_empty() and malos.is_empty(), str(z.avisos))
	var pl: Pulsador3D = z.nodo(id + "pl")
	var rj: Node = z.nodo(id + "rj")
	var bz: Node3D = pl.get("_bandeja")
	_ok("2 al llegar hay un peso de dos y la reja está cerrada", pl.peso_en_casilla() == 1 and pl.peso_min == 2 and not bool(rj.get("abierta")), "peso %d" % pl.peso_en_casilla())
	_ok("2b la balanza está inclinada hacia el carro, sin sonar", bz != null and float(bz.get("inclinacion")) < -0.9 and not bool(bz.get("encendida")) and int(bz.get("sonidos")) == 0, "inclinación %s" % str(bz.get("inclinacion") if bz != null else null))
	var platos: Array = bz.get("_platos")
	_ok("2c el plato cargado está abajo y el vacío arriba", (platos[1] as Node3D).position.y < 0.1 and (platos[0] as Node3D).position.y > 0.5, "%.2f %.2f" % [(platos[0] as Node3D).position.y, (platos[1] as Node3D).position.y])

	# el atascado
	var rg: BloqueEmpujable3D = _roca("rg")
	var donde: Vector2i = rg.celda
	var movido: bool = false
	for d in [N, S, E, O]:
		movido = movido or rg.empujar(d, true) or rg.golpear(d) or rg.puede_moverse(d)
		await avanzar_s(0.8)
	_ok("3 el atascado no se mueve en las cuatro direcciones", not movido and rg.celda == donde and not rg.moviendo, str(_l(rg.celda)))
	var viento := RuneData.new()
	viento.estado = "gas"
	viento.empuje = 1.0
	rg.on_spell_hit(viento, Vector3(1, 0, 0), Hechizo.construir(viento, {}))
	BloqueEmpujable3D.empujar_fila([rg], E, lanzador)
	await avanzar_s(1.0)
	_ok("3b ni con viento ni con las púas", rg.celda == donde and not rg.moviendo and Terreno3D.bloqueada(donde), str(_l(rg.celda)))
	var antes: int = int(rg.carro.get("intentos"))
	colocar_jugador(rg.celda + Vector2i(0, 1))
	await avanzar(5)
	_tecla(KEY_W, true)
	for i in 60:                                  # primero llega andando (por el barro va despacio); los 3 s se cuentan desde que empuja
		if bool(jugador.get("empujando")):
			break
		await avanzar_s(0.05)
	antes = int(rg.carro.get("intentos"))
	await avanzar_s(3.0)
	var empujando: bool = bool(jugador.get("empujando"))
	_tecla(KEY_W, false)
	var veces: int = int(rg.carro.get("intentos")) - antes
	_ok("3c al empujarlo con las teclas responde (y ella hace el gesto)", empujando and veces >= 3 and veces <= 6 and rg.celda == donde, "%d sacudidas en 3 s, gesto %s" % [veces, empujando])
	_ok("3d no vuelve a formarse ni se pierde", rg.celda == rg.origen and rg.visible)

	# el de la balanza
	var rb: BloqueEmpujable3D = _roca("rb")
	var sale: bool = false
	for d in [N, S, E, O]:
		sale = sale or (rb.puede_moverse(d) and not Terreno3D.bloqueada(rb.celda - d))       # hay sitio delante y donde ponerse detrás
	_ok("4 el carro de la balanza no se puede sacar", not sale and _l(rb.celda) == Vector2i(11, 3), str(_l(rb.celda)))

	# el ligero
	var rp: BloqueEmpujable3D = _roca("rp")
	var s1: bool = await _empuja_con_teclas(rp, N, _p(6, 3))
	_ok("5 el ligero sube la rampa empujado con las teclas", s1, str(_l(rp.celda)))
	var s2: bool = await _empuja_con_teclas(rp, E, _p(VACIA.x, VACIA.y))
	await avanzar_s(1.5)
	_ok("6 en el plato libre la reja abre", s2 and pl.peso_en_casilla() == 2 and bool(rj.get("abierta")), "peso %d, carro %s" % [pl.peso_en_casilla(), str(_l(rp.celda))])
	_ok("7 el fiel queda recto, encendido y ha sonado una vez", absf(float(bz.get("inclinacion"))) < 0.01 and absf((bz.get("_fiel") as Node3D).rotation.z) < 0.01 and bool(bz.get("encendida")) and int(bz.get("sonidos")) == 1,
		"inclinación %.2f, sonidos %d" % [float(bz.get("inclinacion")), int(bz.get("sonidos"))])
	_ok("8 se llega andando al cofre y se abre", await _llega(_p(4, 4), _p(2, 2)) and await _abre(id + "cofre", 6.0), str(_l(celda_jugador())))

	# al volver
	await _sala_as(true)
	pl = z.nodo(id + "pl")
	bz = pl.get("_bandeja")
	_ok("9 al volver la reja sigue abierta", bool(z.nodo(id + "rj").get("abierta")))
	_ok("9b y la balanza aparece en su estado, sin sonar", float(bz.get("inclinacion")) < -0.9 and int(bz.get("sonidos")) == 0, "inclinación %.2f" % float(bz.get("inclinacion")))


func _sala_as(guardar: bool = false) -> void:
	if not guardar:
		await _nivel(ESCENA)
		return
	var vieja: Node = maqueta
	while vieja.get_parent() != null and vieja.get_parent() != root:
		vieja = vieja.get_parent()
	vieja.free()
	maqueta = null
	await avanzar(5)
	await cargar(ESCENA, true)
	z = maqueta.get_node("Puzles") as Puzle3D
	await avanzar_s(1.0)
