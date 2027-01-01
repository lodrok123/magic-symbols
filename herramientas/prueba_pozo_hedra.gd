extends "res://herramientas/escenario_base.gd"
## 31/12/2026 · MS-1133 · EL POZO DE LA TORRE DE HEDRA AL CONTINUAR. La marca `gondtorre.gs_pozo.lleno` se ponía al llenar el pozo y nada la leía:
## al «Continuar», el pozo volvía con su poca agua y las tablas en el fondo. Carga GondTorre de verdad en una carpeta de ranuras de prueba
## (`user://partidas_prueba_pozo/`: NUNCA toca las partidas de Pablo): sin la marca, con solo la marca y guardando y continuando.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pozo_hedra.gd

const CARPETA: String = "user://partidas_prueba_pozo/"
const TORRE: String = "res://escenas/PruebaGondTorre.tscn"
const LLENO: String = "gondtorre.gs_pozo.lleno"
const REJA: String = "gondtorre.gs_pozo.puerta"
const CELDAS_TABLAS: Array = [Vector2i(7, 25), Vector2i(7, 24), Vector2i(7, 23)]

var _puzle: Puzle3D = null


func _escenario() -> void:
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	for n in range(Partida.RANURAS_MAX + 2):
		Partida.borrar(n)

	# 1 · sin la marca, como siempre.
	_nueva()
	if not await _montar():
		return
	await avanzar_s(3.0)
	_ok("1 sin la marca el pozo está a 0,35", absf(_hondo() - 0.35) < 0.03, "%.3f u" % _hondo())
	_ok("1 …las tablas colgando y la reja cerrada", not _tablas().a_ras and not _abierta())

	# Se llena jugando (el embudo abre el caño) para saber cuál es el nivel de lleno.
	_puzle.nodo("cat1_embudo").call("pulsar")
	var t0: float = reloj.t
	while reloj.t - t0 < 60.0 and not (_tablas().a_ras and _abierta()):
		await process_frame
	_ok("2 con el caño abierto las tablas quedan a ras y se abre la reja", _tablas().a_ras and _abierta(), "%.3f u" % _hondo())
	await avanzar_s(20.0)
	var lleno: float = _hondo()
	_ok("2 la marca queda puesta", Flags.i().tiene(LLENO) and Flags.i().tiene(REJA))
	print("    (medida: nivel de lleno %.3f u)" % lleno)
	_ok("3 (preparación) se guarda en la carpeta de prueba", Partida.guardar(3, {"mapa_actual": "GondTorre", "punto": "x"}))
	await _desmontar()

	# 3 · «Continuar».
	_nueva()
	_ok("3 (preparación) se carga la partida", not Partida.cargar(3).is_empty() and Flags.i().tiene(LLENO))
	if not await _montar():
		return
	_comprobar_lleno("3 al continuar", lleno)
	await _desmontar()

	# 4 · guardado justo al llenar, antes de que la reja se abriera: la reja se abre sola con las tablas a ras.
	_nueva()
	Flags.i().poner(LLENO)
	if not await _montar():
		return
	_comprobar_lleno("4 solo con la marca de lleno", lleno)
	await _desmontar()

	for n in range(Partida.RANURAS_MAX + 2):
		Partida.borrar(n)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA))
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.ruta_flags_v1 = Partida.RUTA_FLAGS_V1
	Partida.ruta_misiones_v1 = Partida.RUTA_MISIONES_V1


func _nueva() -> void:
	Estado.nuevo()
	Flags.nuevo()
	Misiones.nuevo()
	Partida.nueva()
	Partida.carpeta = CARPETA


func _montar() -> bool:
	await cargar(TORRE, false)
	_puzle = null
	for n in maqueta.find_children("*", "Node", true, false):
		if n is Puzle3D:
			_puzle = n as Puzle3D
	_ok("0 GondTorre monta su puzle", _puzle != null and _puzle.nodo("cat1_tablas") != null and _puzle.nodo("cat1_rj") != null)
	return _puzle != null


func _desmontar() -> void:
	maqueta.queue_free()
	maqueta = null
	await avanzar(3)


func _tablas() -> PuenteTablas3D:
	return _puzle.nodo("cat1_tablas") as PuenteTablas3D


func _abierta() -> bool:
	return bool(_puzle.nodo("cat1_rj").get("abierta"))


func _hondo() -> float:
	var d: float = INF
	for c in CELDAS_TABLAS:
		d = minf(d, Terreno3D.agua_sim.profundidad_casilla(c))
	return d


## `cargar` ya ha avanzado 1 s: el agua y las tablas tienen que estar puestas sin esperar más.
func _comprobar_lleno(caso: String, lleno: float) -> void:
	_ok(caso + " el agua está al nivel de lleno", absf(_hondo() - lleno) < 0.08, "%.3f u (lleno jugando %.3f)" % [_hondo(), lleno])
	_ok(caso + " las tablas a ras y se pisan", _tablas().a_ras and Terreno3D.letra_de(CELDAS_TABLAS[1]) == "b")
	_ok(caso + " la reja abierta", _abierta())
