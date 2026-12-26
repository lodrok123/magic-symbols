extends "res://herramientas/escenario_base.gd"
## POSICIÓN con AGUA (8/12/2026, regla de Pablo del 28/11: «todos los hechizos de base nacen de la jugadora; para que nazca en otro lado, posición»). Sobre la escena real del Bosque:
##   · el glifo `posicion` se puede DAR (`Repertoire.unlock_sigil`, también con un kit de demo) y un nivel lo puede poner en su lista de runas (`GestureLibrary.SIGILS` lo reconoce como glifo del libro);
##   · AGUA + posición (sin suelo, sin flecha): el agua NACE en la casilla señalada, a ≤ 3 casillas (`Lanzador3D.ALCANCE_ORIGEN`), aunque haya un MURO BAJO (una casilla bloqueada de grosor 1 a nivel del suelo) entre medias,
##     y llena/moja allí (la simulación de agua ve agua en la casilla);
##   · agua SIN posición (el toque básico) nace delante de la jugadora: la casilla de detrás del muro sigue seca;
##   · los rechazos de siempre siguen: fuera del alcance (> 3 casillas), (la propia casilla vale desde el 24/12: `Lanzador3D.POSICION_BAJO_PIES`), un muro GRUESO o un bloque alto (altura ≥ 1) sí tapan el punto, y el punto en una casilla bloqueada.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_posicion_agua.gd

const T_LLENADO_S: float = 1.5         ## lo que se espera para mirar el agua recién echada (el chorro tarda ~0,8 s en caer; luego la simulación la reparte y la absorbe)
const ESPERA_AGUA_S: float = 5.0      ## lo que se espera tras lanzar para que la simulación asiente el agua echada (hay un retardo de caída del chorro de ~0,8 s)

var _libre: Vector2i = Vector2i.ZERO
var _libro_previo: String = ""


func _suelo_llano(c: Vector2i, n0: int) -> bool:
	return Terreno3D.en_mapa(c) and not Terreno3D.es_agua(c) and not Terreno3D.bloqueada(c) and Terreno3D.altura_en(c) == n0


## Un claro llano y seco de radio `r` (la casilla central), el más cercano a la jugadora. Deja a la jugadora en él.
func _buscar_claro(r: int) -> bool:
	var ancho: int = int(maqueta.get("_ancho"))
	var alto: int = int(maqueta.get("_alto"))
	var desde: Vector2i = celda_jugador()
	var mejor: Vector2i = Vector2i(-1, -1)
	var dmejor: float = INF
	for y in range(r, alto - r):
		for x in range(r, ancho - r):
			var c := Vector2i(x, y)
			var n0: int = Terreno3D.altura_en(c)
			var bien: bool = true
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if not _suelo_llano(c + Vector2i(dx, dy), n0):
						bien = false
						break
				if not bien:
					break
			if bien and Vector2(c - desde).length() < dmejor:
				dmejor = Vector2(c - desde).length()
				mejor = c
	if mejor.x < 0:
		return false
	colocar_jugador(mejor)
	_libre = mejor
	return true


func _mojada(c: Vector2i) -> bool:
	return Terreno3D.agua_sim.casilla_mojada(c) or Terreno3D.agua_sim.profundidad_casilla(c) > 0.0 or Terreno3D.estados.tiene(c, EstadosSuelo3D.MOJADA)


## Prepara la página 0 con `elemento` y los glifos dados, por el libro (como el juego). Devuelve `_preparado` (vacío si se negó).
func _preparar(elemento: String, glifos: Array) -> Dictionary:
	colocar_jugador(_libre)
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	if not lanzador._preparar_pagina(0):
		return {}
	return lanzador._preparado.duplicate()


func _centro(c: Vector2i) -> Vector3:
	return Terreno3D.centro_de(c, Terreno3D.y_pies(c))


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null or lanzador == null:
		_ok("la escena carga", false)
		return
	_libro_previo = Repertoire.libro
	for n in get_nodes_in_group("combate3d"):
		(n as Combate3D).quieto = true
		(n as Combate3D).position = Vector3(-500.0, 0.0, -500.0)
	_darlo()
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 8)
	var hay: bool = _buscar_claro(5)
	if not hay:
		hay = _buscar_claro(4)
	_ok("0 hay un claro llano donde probar", hay)
	if not hay:
		return
	await avanzar(40)
	await _sin_posicion()
	await _con_posicion()
	await _rechazos()
	Repertoire.libro = _libro_previo


## El glifo se puede DAR: por `unlock_sigil` (lo que hace un nivel con su lista de runas o un cofre), también con un kit de demo (no está en `GLIFOS_FUERA_DE_DEMO`).
func _darlo() -> void:
	_ok("G1 `posicion` es un glifo del libro (GestureLibrary.SIGILS) y de la tabla de glifos", GestureLibrary.SIGILS.has("posicion") and Sigils.GLIFOS.has("posicion"))
	var kit_antes: bool = Repertoire.kit_de_demo
	Repertoire.set_active(PackedStringArray(["agua"]), PackedStringArray(["flecha"]))
	_ok("G2 con un repertorio sin él, `posicion` no está activo", not Repertoire.sigil_active("posicion"))
	Repertoire.kit_de_demo = true       # como en la demo: sin barrera ni altura, pero la posición sí se entrega
	var nuevo: bool = Repertoire.unlock_sigil("posicion")
	_ok("G3 un nivel de la demo puede darlo (`unlock_sigil` → true la primera vez) y queda activo", nuevo and Repertoire.sigil_active("posicion"))
	_ok("G4 no se entrega dos veces", not Repertoire.unlock_sigil("posicion"))
	_ok("G5 la barrera sigue fuera de la demo (no se ha tocado)", not Repertoire.unlock_sigil("barrera"))
	Repertoire.kit_de_demo = kit_antes


func _sin_posicion() -> void:
	# Un muro bajo entre medias: la casilla +2 (1 casilla de grosor, a nivel del suelo).
	var delante: Vector2i = _libre + Vector2i(1, 0)
	var muro: Vector2i = _libre + Vector2i(2, 0)
	var destino: Vector2i = _libre + Vector2i(3, 0)
	Lanzador3D.bloquear_celda(muro)
	_ok("S0 antes de lanzar, ni delante %s ni el destino %s están mojados" % [str(delante), str(destino)], not _mojada(delante) and not _mojada(destino))
	var datos: Dictionary = _preparar("agua", [])
	_ok("S1 agua sola (toque básico) se prepara", not datos.is_empty())
	var previos: Dictionary = lanzador.cambios_hechizo.duplicate()
	lanzador.cambios_hechizo = previos.duplicate()
	lanzador.cambios_hechizo["gravedad"] = 0.0
	var salio: bool = lanzador.lanzar_pagina_ya(0, jugador.position, Vector3(1, 0, 0))
	lanzador.cambios_hechizo = previos
	_ok("S2 el toque de agua sale", salio)
	await avanzar_s(ESPERA_AGUA_S)
	_ok("S3 sin posición el agua nace DELANTE de la jugadora (casilla %s mojada)" % str(delante), _mojada(delante))
	_ok("S4 y la casilla de detrás del muro %s sigue SECA" % str(destino), not _mojada(destino))


func _con_posicion() -> void:
	var muro: Vector2i = _libre + Vector2i(2, 0)
	var destino: Vector2i = _libre + Vector2i(3, 0)
	var datos: Dictionary = _preparar("agua", ["posicion"])
	_ok("P1 agua + posición se prepara (el libro la acepta)", not datos.is_empty())
	if datos.is_empty():
		return
	var h: Hechizo = datos.get("hechizo") as Hechizo
	_ok("P2 el hechizo es en_punto, sin suelo ni flecha, de agua", h != null and h.en_punto and not h.suelo and h.glifos.has("posicion") and not h.glifos.has("flecha") and h.elemento == "agua")
	var origen: Vector3 = _centro(destino)
	var dir := Vector3(1, 0, 0)
	var motivo: String = lanzador.rechazo_de_construccion(datos, origen, dir)
	_ok("P3 con un muro bajo (grosor 1) entre medias el punto NO queda tapado · motivo «%s»" % motivo, motivo == "")
	_ok("P4 el destino está a %.1f casillas (≤ 3)" % (Vector2(origen.x - jugador.position.x, origen.z - jugador.position.z).length() / Terreno3D.casilla), Vector2(origen.x - jugador.position.x, origen.z - jugador.position.z).length() <= Lanzador3D.ALCANCE_ORIGEN * Terreno3D.casilla + Lanzador3D.TOLERANCIA_ALCANCE_U)
	var previos: Dictionary = lanzador.cambios_hechizo.duplicate()
	lanzador.cambios_hechizo = previos.duplicate()
	lanzador.cambios_hechizo["gravedad"] = 0.0
	var salio: bool = lanzador.lanzar_pagina_ya(0, origen, dir)
	lanzador.cambios_hechizo = previos
	_ok("P5 el hechizo sale", salio)
	await avanzar_s(T_LLENADO_S)
	var prof: float = Terreno3D.agua_sim.profundidad_casilla(destino)
	_ok("P6a el agua NACE en la casilla señalada %s, al otro lado del muro: ya hay agua echada allí (profundidad %.3f u)" % [str(destino), prof], prof > 0.0)
	await avanzar_s(ESPERA_AGUA_S)
	_ok("P6b …y la deja MOJADA (la simulación la ve mojada: %s)" % str(Terreno3D.agua_sim.casilla_mojada(destino)), _mojada(destino))
	var mas_alla: Vector2i = _libre + Vector2i(4, 0)
	_ok("P7 el muro %s sigue bloqueado (el agua no lo atraviesa ni lo borra)" % str(muro), Terreno3D.bloqueada(muro))
	_ok("P8 la casilla del otro lado de la señalada %s no tiene más agua que la señalada (ni más lejos de lo que reparte la simulación)" % str(mas_alla), Terreno3D.agua_sim.profundidad_casilla(mas_alla) <= Terreno3D.agua_sim.profundidad_casilla(destino) + 0.0001)


func _rechazos() -> void:
	var datos: Dictionary = _preparar("agua", ["posicion"])
	if datos.is_empty():
		_ok("R0 agua + posición se prepara", false)
		return
	var dir := Vector3(1, 0, 0)
	var lejos: String = lanzador.rechazo_de_construccion(datos, _centro(_libre + Vector2i(4, 0)), dir)
	_ok("R1 a 4 casillas: «%s»" % lejos, lejos == "queda fuera de tu alcance")
	var pegado: String = lanzador.rechazo_de_construccion(datos, jugador.position + Vector3(0.3, 0, 0), dir)
	_ok("R2 en la propia casilla vale (24/12, bajo los pies): «%s»" % pegado, pegado == "")
	# Un muro GRUESO (2 casillas seguidas) sí tapa el punto.
	Lanzador3D.bloquear_celda(_libre + Vector2i(1, 0))
	var grueso: String = lanzador.rechazo_de_construccion(datos, _centro(_libre + Vector2i(3, 0)), dir)
	_ok("R3 un muro de 2 casillas de grosor tapa el punto: «%s»" % grueso, grueso == "algo tapa el punto")
	Lanzador3D.liberar_celda(_libre + Vector2i(1, 0))
	# El punto en la propia casilla bloqueada.
	var dentro: String = lanzador.rechazo_de_construccion(datos, _centro(_libre + Vector2i(2, 0)), dir)
	_ok("R4 el punto en la casilla bloqueada: «%s»" % dentro, dentro == "el punto necesita suelo libre")
	Lanzador3D.liberar_celda(_libre + Vector2i(2, 0))
	# Un bloque alto (altura >= 1) corta la vista.
	var alto_c: Vector2i = _libre + Vector2i(2, 0)
	Terreno3D.alturas[alto_c] = 1
	var bloque: String = lanzador.rechazo_de_construccion(datos, _centro(_libre + Vector2i(3, 0)), dir)
	_ok("R5 un bloque de altura 1 entre medias tapa el punto: «%s»" % bloque, bloque == "algo tapa el punto")
	Terreno3D.alturas.erase(alto_c)
	var libre: String = lanzador.rechazo_de_construccion(datos, _centro(_libre + Vector2i(3, 0)), dir)
	_ok("R6 sin nada entre medias vale: «%s»" % libre, libre == "")
