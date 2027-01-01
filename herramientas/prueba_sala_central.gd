extends "res://herramientas/escenario_base.gd"
## LA SALA CENTRAL DE TERRA FINA (16/12/2026): tercer lugar único (mundo/datos_nivel/mapas/SalaCentralTerraFina.txt). Headless:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_sala_central.gd
## 1 · La escena monta sin avisos de Puzle3D.
## 2 · Primera visita: fuego + flecha a la mecha central de abajo; arde y se para en el hueco: ni la mecha de arriba ni el brasero de la puerta prenden.
## 3 · Fuego + flecha a las mechas de los lados: encienden sus braseros; la reja sigue cerrada.
## 4 · Una flecha a la mecha de arriba: la raíz rebrota y no se consume. (17/12: la de arriba son dos raíces, ma3 y ma4.)
## 5 · El haz rápido no basta; las dos raíces de arriba prendidas seguidas (lo que hace el haz SOSTENIDO desde el hueco): la mecha de arriba cae entera, se enciende el brasero de la puerta y la reja se abre.

const RUTA: String = "res://escenas/PruebaSalaCentralTerraFina.tscn"
const NORTE := Vector3(0, 0, -1)

var _z: Puzle3D = null


func _escenario() -> void:
	Flags.nuevo()
	await cargar(RUTA, false)
	if maqueta == null or jugador == null:
		return
	await avanzar(20)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("1 Puzle3D está y no avisa de nada", _z != null and _z.avisos.is_empty(), str(_z.avisos) if _z != null else "sin Puzle3D")
	if _z == null:
		return
	for g in ["flecha", "haz"]:
		Repertoire.unlock_sigil(g)

	# 27/12/2026: desde el 17/12 (tercer playtest, comentario del mapa) la mecha de arriba son solo ma3 y ma4; con ma1/ma2 las comprobaciones pasaban en vacío.
	var faltan: Array = ["ma3", "ma4"].filter(func(i): return _z.nodo(i) == null)
	_ok("1 existen las mechas de arriba ma3 y ma4", faltan.is_empty(), str(faltan))
	if not faltan.is_empty():
		return

	# 2 · La mecha de abajo se para en el hueco
	_ok("2 sale fuego + flecha hacia la mecha de abajo", lanzar_a_celda("fuego", ["flecha"], Vector2i(7, 10), Vector2i(7, 12)))
	await avanzar_s(12.0)
	_ok("2 la mecha de abajo se consume", _cumple("mb1.consumido") and _cumple("mb3.consumido"))
	_ok("2 la llama se para en el hueco: la de arriba sigue sana y el brasero de la puerta apagado", not _cumple("ma3.consumido") and not _cumple("ma4.consumido") and not _cumple("bf.encendido"))

	# 3 · Los lados
	lanzar_a_celda("fuego", ["flecha"], Vector2i(3, 11), Vector2i(5, 11))
	lanzar_a_celda("fuego", ["flecha"], Vector2i(12, 11), Vector2i(10, 11))
	await avanzar_s(12.0)
	_ok("3 los braseros de los lados se encienden", _cumple("tl.encendido") and _cumple("tr.encendido"))
	_ok("3 la reja sigue cerrada", _cumple("rj.cerrada"))

	# 4 · Una flecha a la mecha de arriba: rebrota
	lanzar_a_celda("fuego", ["flecha"], Vector2i(7, 6), Vector2i(7, 8))
	await avanzar_s(9.0)
	_ok("4 una flecha no consume la mecha de arriba (rebrota)", not _cumple("ma3.consumido") and not _cumple("ma4.consumido") and not _cumple("bf.encendido"))

	# 5 · El haz cruza el hueco. El haz RÁPIDO (1, 2 y 3 rayas) no basta: se comprueba que deja la mecha en pie. El haz SOSTENIDO (4 casillas/s) se imita
	#     prendiendo las dos raíces de abajo arriba cada 0,25 s, como en prueba_vena_recta.gd (lanzarlo aquí con el lanzador no abría la ventana del sostén).
	var rapido_basta: bool = false
	for rayas in [["haz"], ["haz", "haz"], ["haz", "haz", "haz"]]:
		colocar_jugador(Vector2i(7, 8))
		await avanzar(4)
		lanzar("fuego", rayas, NORTE)
		await avanzar_s(9.0)
		rapido_basta = rapido_basta or _cumple("ma4.consumido")
	_ok("5 el haz rápido no cruza el hueco y prende las de arriba", not rapido_basta)
	for id in ["ma3", "ma4"]:
		(_z.nodo(id) as Reactivo3D).ignite()
		await avanzar_s(0.25)
	await avanzar_s(8.0)
	_ok("5 prendidas en 1 s, la mecha de arriba cae entera", _cumple("ma3.consumido") and _cumple("ma4.consumido"))
	await avanzar_s(3.0)
	_ok("5 el brasero de la puerta se enciende y la reja se abre", _cumple("bf.encendido") and _cumple("rj.abierta"))


func _cumple(condicion: String) -> bool:
	var partes: PackedStringArray = condicion.split(".")
	return bool(_z.cumple_expr([[{"neg": false, "tipo": "pieza", "id": partes[0], "cond": partes[1]}]]))
