extends "res://herramientas/escenario_base.gd"
## 27/12/2026 · NIVEL PtHechizos (escenas/revision_hechizos.gd): la revisión jugable de las siete novedades de hechizos. No toca docs/conceptos: usa su propio archivo de veredictos.
##   tools\Godot_v4.7.2-stable_win64.exe --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_hechizos.gd

const ESCENA: String = "res://escenas/PruebaPtHechizos.tscn"
const RUTA: String = "user://prueba_pt_hechizos.json"
const NORTE := Vector3(0, 0, -1)
const ESTE := Vector3(1, 0, 0)

var rev: Node = null
var _antes: Dictionary = {}          ## interruptor -> valor antes de entrar en el nivel
var originales_filtro: Dictionary = {}


func _pulsar(tecla: Key) -> void:
	for pulsada in [true, false]:
		_tecla(tecla, pulsada)
		await process_frame
		await process_frame
	await process_frame


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	Engine.set_meta("lab_sin_raton", true)
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	var guion: GDScript = load("res://escenas/revision_hechizos.gd")
	guion.set("ruta_de_prueba", RUTA)
	# Se apagan todos antes de entrar, para ver que el nivel los enciende y que al salir los deja como estaban.
	var lista: Array = [["res://magia/glifo_suelo.gd", "ESCALERA"], ["res://magia/lanzador_3d.gd", "POSICION_SOBRE_CORNISA"], ["res://presentacion/ui/casillas_hechizo.gd", "VERAZ"],
		["res://presentacion/ui/casillas_hechizo.gd", "TIEMPOS"], ["res://nucleo/hechizo.gd", "TOQUE_CON_APOYO"], ["res://magia/glifo_suelo.gd", "FILA_CON_RAYA"],
		["res://magia/glifo_suelo.gd", "PULSO_AL_SALTAR"], ["res://magia/geometria_hechizo.gd", "MURO_EN_PUNTO_A_REJILLA"], ["res://nucleo/hechizo.gd", "HAZ_GIRA"],
		["res://magia/glifo_suelo.gd", "SUELO_AVANZA"]]
	var originales: Dictionary = {}
	for it in lista:
		var g: GDScript = load(it[0])
		if g.get(it[1]) != null:
			originales[it] = g.get(it[1])
			g.set(it[1], false)
			_antes[it] = false
	await cargar(ESCENA)
	if lanzador == null:
		return
	rev = maqueta.get_node_or_null("RevisionHechizos")
	_ok("1 la escena lleva la revisión de hechizos", rev != null)
	if rev == null:
		return
	var n: int = 0
	while not rev._listo and n < 3000:
		await process_frame
		n += 1
	await avanzar_s(1.0)
	_ok("1b quince pruebas, usa su archivo de prueba y la demostración llega apagada", rev.piezas.size() == 15 and String(rev.ruta_revision) == RUTA and not bool(rev.demo_activa), "%d %s" % [rev.piezas.size(), rev.ruta_revision])
	# 31/12: `SUELO_AVANZA` solo se enciende en sus cuatro salas (se comprueba en `_suelo_que_avanza`).
	_ok("1c al entrar se encienden los interruptores que existen", _antes.keys().all(func(it: Array) -> bool: return it[1] == "SUELO_AVANZA" or bool((load(it[0]) as GDScript).get(it[1]))), "%d de %d existen" % [_antes.size(), lista.size()])
	for i in rev.piezas.size():
		if not rev.faltan(i).is_empty():
			_aviso("interruptor que todavía no existe", "%s: %s" % [rev.piezas[i]["id"], ", ".join(rev.faltan(i))])
	await _colocaciones()
	await _teclas_y_veredicto()
	await _escalera()
	await _cornisa()
	await _libro()
	await _toque()
	await _buscar()
	await _rebote()
	await _fila()
	await _pulso()
	await _muro()
	await _haz_barre()
	await _haz_sigue()
	await _suelo_que_avanza()
	# --- al salir, como estaban
	maqueta.queue_free()
	await avanzar(10)
	_ok("Z al salir del nivel cada interruptor queda como estaba al entrar", _antes.keys().all(func(it: Array) -> bool: return (load(it[0]) as GDScript).get(it[1]) == false))
	originales_filtro = originales
	await _filtro()


func _idx(id: String) -> int:
	for i in rev.piezas.size():
		if String(rev.piezas[i]["id"]) == id:
			return i
	return -1


func _ir(i: int) -> void:
	await _limpiar()
	rev.ir_a(i)
	await avanzar_s(0.6)


func _limpiar() -> void:
	await avanzar_s(0.5)
	lanzador.retirar_avances()
	for e in lanzador._plataformas_tierra:
		(e as Dictionary)["resta"] = 0.0
	lanzador._avanzar_caducidades(0.1)
	for b in lanzador._bloques.duplicate():
		lanzador._deshacer_bloque(b)
	for s in lanzador._solideces_v2.duplicate():
		if is_instance_valid(s):
			(s as Node).queue_free()
	for z in lanzador._zonas_v2.duplicate():
		if is_instance_valid(z):
			(z as Node).queue_free()          # la llama de un toque no pasa a la prueba siguiente
	for s in lanzador.suelos_vivos():
		(s as GlifoSuelo).retirar("prueba")
	await avanzar_s(0.8)


## Lanza el hechizo `k` (0-2) de la prueba actual hacia `dir` (o apuntando a `punto`), desde `desde` si se da.
func _receta(k: int, dir: Vector3, desde: Variant = null, punto: Variant = null) -> bool:
	if desde != null:
		colocar_jugador(desde)
		await avanzar(3)
	rev.piezas[rev.actual]["demo_sitio"] = [punto, dir]
	var bien: bool = rev.demostrar("receta:%d" % k)
	await avanzar_s(1.0)
	return bien


func _colocaciones() -> void:
	for i in rev.piezas.size():
		await _ir(i)
		var c: Vector2i = celda_jugador()
		_ok("2 prueba %d (%s): la jugadora queda en una casilla pisable" % [i + 1, rev.piezas[i]["id"]], c == rev.piezas[i]["desde"] and not Terreno3D.bloqueada(c) and not Terreno3D.es_vacio(c) and Terreno3D.pisable(c, 0, true, 1, false), str(c))
		var f: Array = lanzador.fichas_combate
		var lleva: Array = f.map(func(d: Dictionary) -> Array: return d["components"][0]["sigils"])
		_ok("2b prueba %d: las teclas 1-3 llevan sus recetas" % [i + 1], lleva == (rev.piezas[i]["recetas"] as Array).map(func(r: Array) -> Array: return r[1]), str(lleva))
	for id in ["cornisa_goblin", "toque_goblin", "buscar_goblin", "rebote_goblin_a", "rebote_goblin_b", "fila_goblin", "pulso_goblin", "muro_goblin",
			"haz_barre_a", "haz_barre_b", "haz_barre_c",
			"avanza_goblin", "ola_goblin_a", "ola_goblin_b", "ola_goblin_c", "gira_goblin"]:
		var g: Combate3D = rev._nodo_pieza(id)
		_ok("2c %s está y espera quieto" % id, g != null and g.quieto, "")


func _teclas_y_veredicto() -> void:
	await _ir(0)
	await _pulsar(KEY_PAGEDOWN)
	_ok("3 AvPág pasa a la segunda", rev.actual == 1 and celda_jugador() == rev.piezas[1]["desde"])
	await _pulsar(KEY_PAGEUP)
	_ok("3b RePág vuelve a la primera", rev.actual == 0)
	await _pulsar(KEY_INSERT)
	_ok("3c Insertar: ANTES, interruptor apagado y el panel lo dice", not rev.ahora and GlifoSuelo.ESCALERA == false and String(rev._hud.text).contains("ANTES"))
	await _pulsar(KEY_INSERT)
	_ok("3d otra vez: AHORA", rev.ahora and GlifoSuelo.ESCALERA and String(rev._hud.text).contains("AHORA"))
	await _pulsar(KEY_INSERT)
	await _pulsar(KEY_PAGEDOWN)
	_ok("3e al cambiar de prueba vuelve a AHORA, también la que se dejó", rev.ahora and GlifoSuelo.ESCALERA)
	await _pulsar(KEY_PAGEUP)
	jugador.set("vida", 10.0)
	lanzador.cooldown_left[0] = 5.0
	lanzador.tinta.actual = 0.0
	await avanzar(3)
	_ok("3f vida, tinta y recargas se reponen", float(jugador.get("vida")) >= 100.0 and lanzador.cooldown_left[0] == 0.0 and lanzador.tinta.actual > 0.0)
	await _pulsar(KEY_ENTER)
	await _pulsar(KEY_1)
	await _pulsar(KEY_ENTER)
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUTA)) if FileAccess.file_exists(RUTA) else null
	_ok("4 Intro, 1, Intro: queda Aceptado en el archivo", j is Dictionary and String(((j as Dictionary).get("puzles_juego", {}) as Dictionary).get("escalera", {}).get("decision", "")) == "aceptado")
	_ok("4b la aceptada no sale de la lista y lleva ✔", rev.piezas.size() == 15 and rev.actual == 0 and String(rev._hud.text).contains("✔"))
	rev.revision = {}
	rev._leer_revision()
	_ok("4c el veredicto se vuelve a leer", rev.decision_de("escalera") == "aceptado")
	await _pulsar(KEY_HOME)
	_ok("4d Inicio va a la siguiente sin veredicto", rev.actual == 1, str(rev.actual))
	_ok("4e quedan en el registro el cambio de prueba, el AHORA/ANTES y el veredicto", not eventos("revision_hechizos_prueba").is_empty() and not eventos("revision_hechizos_modo").is_empty()
		and not eventos("revision_hechizos_veredicto").is_empty())
	await _ir(0)
	rev.piezas[0].erase("demo_sitio")
	await _pulsar(KEY_END)
	await avanzar_s(1.5)
	_ok("4f Fin lanza solo el hechizo 1", String(rev.demo_ultima) == "receta:0" and not Terreno3D.plataformas_tierra.is_empty(), "%s %s" % [rev.demo_ultima, Terreno3D.plataformas_tierra])


func _escalera() -> void:
	for caso in [[0, Vector2i(9, 79)], [1, Vector2i(9, 80)], [2, Vector2i(9, 81)]]:
		await _ir(0)
		var k: int = caso[0]
		var salio: bool = await _receta(k, NORTE, caso[1])
		var llego: bool = await mover_hacia(Vector2i(9, 76), 12.0, 0.35)
		_ok("E%d escalera %d desde %s: se sube andando a la cornisa de +1" % [k + 1, k + 1, caso[1]], salio and llego and Terreno3D.altura_en(celda_jugador()) == 1,
			"salió %s, llegó %s a %s (altura %d), peldaños %s" % [salio, llego, celda_jugador(), Terreno3D.altura_en(celda_jugador()), Terreno3D.plataformas_tierra])
		if k == 0:
			salio = await _receta(0, NORTE, Vector2i(9, 76))
			llego = await mover_hacia(Vector2i(9, 74), 12.0, 0.35)
			_ok("E4 desde arriba, la 1 otra vez sube a la de +2 con el cofre", salio and llego and Terreno3D.altura_en(celda_jugador()) == 2,
				"llegó a %s (altura %d), peldaños %s" % [celda_jugador(), Terreno3D.altura_en(celda_jugador()), Terreno3D.plataformas_tierra])
	await _ir(0)
	_ok("E5 la de +2 tiene un cofre", rev._pieza_nodo("escalera_cofre") != null)
	await _receta(0, NORTE, Vector2i(9, 79))
	await avanzar_s(14.0)
	_ok("E6 al rato la escalera desaparece entera", Terreno3D.plataformas_tierra.is_empty(), str(Terreno3D.plataformas_tierra))


func _cornisa() -> void:
	var libre := Vector2i(8, 64)
	var con_goblin := Vector2i(11, 64)
	await _ir(1)
	_ok("C0 la cornisa está a +1 a dos casillas, con el goblin arriba", Terreno3D.altura_en(libre) == 1 and Terreno3D.altura_en(celda_jugador()) == 0 and celda_jugador().y - libre.y == 2
		and Terreno3D.celda_de(rev._nodo_pieza("cornisa_goblin").position) == con_goblin)
	for k in 3:
		await _ir(1)
		var bloques: int = lanzador._bloques.size()
		var salio: bool = await _receta(k, NORTE, null, libre)
		var algo: bool = lanzador._bloques.size() > bloques or not lanzador._solideces_v2.is_empty()
		_ok("C%d la %d sale encima de la cornisa" % [k + 1, k + 1], salio and algo, "bloques %d, solideces %d, altura %d" % [lanzador._bloques.size(), lanzador._solideces_v2.size(), Terreno3D.altura_en(libre)])
	for k in 3:
		await _ir(1)
		var salio: bool = await _receta(k, NORTE, null, con_goblin)
		_ok("C%d sobre el goblin: la %d %s" % [k + 4, k + 1, "sí cabe" if k == 1 else "no cabe"], salio == (k == 1), str(salio))
	await _ir(1)
	await _pulsar(KEY_INSERT)
	var antes: bool = await _receta(0, NORTE, null, libre)
	_ok("C7 en ANTES la cornisa rechaza el bloque", not antes, str(antes))


func _libro() -> void:
	await _ir(2)
	var casillas: GDScript = load("res://presentacion/ui/casillas_hechizo.gd")
	var notas: Array = []
	var hay: bool = true
	for i in 3:
		var montada: Dictionary = lanzador.receta_de_ficha(lanzador.pages[i], lanzador.rune_database.get(lanzador.pages[i]["element"]), lanzador.tinta)
		var h: Hechizo = montada["hechizo"]
		hay = hay and h != null
		notas.append(String(casillas.calcular(h)["nota"]) if h != null else "")
	_ok("L1 las tres páginas del libro vienen escritas", hay, str(notas))
	_ok("L2 la página 1 dice «Rebote: sin efecto»", String(notas[0]).contains("Rebote: sin efecto"), notas[0])
	if rev.faltan(2).has("TIEMPOS"):
		_aviso("L3 lo que tarda la Carga y dura la Permanencia", "el interruptor TIEMPOS aún no existe: no comprobado")
	else:
		var con2: String = notas[1]
		var con3: String = notas[2]
		(casillas as GDScript).set("TIEMPOS", false)
		var sin: Array = []
		for i in [1, 2]:
			sin.append(String(casillas.calcular(lanzador.receta_de_ficha(lanzador.pages[i], lanzador.rune_database.get(lanzador.pages[i]["element"]), lanzador.tinta)["hechizo"])["nota"]))
		(casillas as GDScript).set("TIEMPOS", true)
		_ok("L3 la página 2 dice lo que tarda y pega la Carga", con2 != sin[0], "«%s» (antes «%s»)" % [con2, sin[0]])
		_ok("L4 la página 3 dice lo que dura la Permanencia", con3 != sin[1], "«%s» (antes «%s»)" % [con3, sin[1]])
	for tecla in [KEY_H, KEY_T]:
		await _pulsar(tecla)
		await avanzar(5)
		var abierto: bool = lanzador.libro_nuevo_abierto() or lanzador.libro_abierto()
		_ok("L5 la tecla %s abre el libro" % OS.get_keycode_string(tecla), abierto)
		await _pulsar(tecla)
		await avanzar(5)
		_ok("L6 y la misma lo cierra", not (lanzador.libro_nuevo_abierto() or lanzador.libro_abierto()) and not paused)


func _celdas_suelo() -> Array:
	var r: Array = []
	for s in lanzador.suelos_vivos():
		r.append((s as GlifoSuelo).celda)
	r.sort()
	return r


func _celdas_bloque() -> Array:
	var r: Array = []
	for b in lanzador._bloques:
		r.append(b["celda"])
	r.sort()
	return r


func _toque() -> void:
	await _ir(_idx("toque"))
	var g: Combate3D = rev._nodo_pieza("toque_goblin")
	var rc: ReceptorPulso3D = rev._pieza_nodo("toque_receptor") as ReceptorPulso3D
	var vida: float = g.health
	var salio: bool = await _receta(0, NORTE)
	await avanzar_s(4.0)
	_ok("T1 fuego + Carga: toque que daña al goblin de delante", salio and g.health < vida, "%.1f → %.1f" % [vida, g.health])
	await _ir(_idx("toque"))
	vida = g.health
	salio = await _receta(1, NORTE)
	await avanzar_s(4.0)
	_ok("T2 fuego + Permanencia: toque que daña al goblin de delante", salio and g.health < vida, "%.1f → %.1f" % [vida, g.health])
	await _ir(_idx("toque"))
	rc.apagar()
	var antes: int = rc.activaciones
	salio = await _receta(2, ESTE)
	await avanzar_s(2.0)
	_ok("T3 agua + Pulso hacia la veta: se enciende el receptor", salio and rc.activaciones > antes, "activaciones %d → %d" % [antes, rc.activaciones])
	await _ir(_idx("toque"))
	await _pulsar(KEY_INSERT)
	vida = g.health
	await _receta(1, NORTE)
	await avanzar_s(4.0)
	_aviso("T4 en ANTES, fuego + Permanencia contra el goblin", "vida %.1f → %.1f" % [vida, g.health])


func _buscar() -> void:
	await _ir(_idx("toque_buscar"))
	var g: Combate3D = rev._nodo_pieza("buscar_goblin")
	var b: Reactivo3D = rev._pieza_nodo("buscar_brasero") as Reactivo3D
	var al_goblin := NORTE
	_ok("S0 goblin a dos casillas de frente y brasero apagado a dos casillas", g != null and b != null and not b.is_lit
		and Terreno3D.celda_de(g.position) - celda_jugador() == Vector2i(0, -2) and Terreno3D.celda_de(b.position) - celda_jugador() == Vector2i(2, 0))
	var vida: float = g.health
	var salio: bool = await _receta(0, al_goblin)
	_ok("S1 la 1 apuntando al goblin: le da y el brasero sigue apagado", salio and g.health < vida and not b.is_lit, "%.1f → %.1f, brasero %s" % [vida, g.health, b.is_lit])
	await _ir(_idx("toque_buscar"))
	vida = g.health
	salio = await _receta(0, ESTE)
	_ok("S2 la 1 apuntando al brasero: lo enciende y el goblin queda igual", salio and b.is_lit and g.health >= vida, "%.1f → %.1f, brasero %s" % [vida, g.health, b.is_lit])
	await _ir(_idx("toque_buscar"))
	_ok("S3 al volver a la prueba el brasero está apagado", not b.is_lit)
	salio = await _receta(2, ESTE)
	_ok("S4 la 3 (agua) hacia el brasero no lo enciende", salio and not b.is_lit)
	await _ir(_idx("toque_buscar"))
	vida = g.health
	salio = await _receta(1, al_goblin)
	await avanzar_s(4.0)
	_ok("S5 la 2 (Buscar + Carga) da al goblin", salio and g.health < vida, "%.1f → %.1f" % [vida, g.health])


func _rebote() -> void:
	for k in 3:
		await _ir(_idx("toque_rebote"))
		var a: Combate3D = rev._nodo_pieza("rebote_goblin_a")
		var c: Combate3D = rev._nodo_pieza("rebote_goblin_b")
		var b: Reactivo3D = rev._pieza_nodo("rebote_brasero") as Reactivo3D
		var va: float = a.health
		var vc: float = c.health
		var salio: bool = await _receta(k, NORTE)
		await avanzar_s(0.5)
		_ok("R%d la %d salta del primer goblin al segundo%s" % [k + 1, k + 1, " y enciende el brasero" if k == 1 else " y ahí para"], salio and a.health < va and c.health < vc and b.is_lit == (k == 1),
			"A %.1f → %.1f, B %.1f → %.1f, brasero %s" % [va, a.health, vc, c.health, b.is_lit])


# --- 30/12: el chorro que gira, con la tecla mantenida y el ratón de verdad ---

## PtHechizos se juega con la cámara A: ahí el ratón gira la cámara y se apunta a su retícula. Con las pruebas no se captura el ratón (`lab_sin_raton`), así que
## se hace lo que haría el ratón: poner el giro de la cámara (`_giro_cam`, 0 = norte, ratón a la derecha lo baja) mirando a `meta`. La cámara llega suavizada.
func _mirar_a(meta: Vector3) -> void:
	var d: Vector3 = meta - jugador.position
	maqueta.set("_giro_cam", fposmod(-rad_to_deg(atan2(d.x, -d.z)), 360.0))


## Apunta a `meta`, mantiene la 1 y espera a que el chorro esté sostenido.
func _mantener(meta: Vector3) -> bool:
	_mirar_a(meta)
	await avanzar_s(0.8)          # la cámara llega suavizada
	_tecla(KEY_1, true)
	var n: int = 0
	while not (not lanzador._haz_sost.is_empty() and bool(lanzador._haz_sost["activo"])) and n < 120:
		await process_frame
		n += 1
	return n < 120


func _haz_barre() -> void:
	for si in [true, false]:
		await _ir(_idx("haz_barre"))
		if not si:
			await _pulsar(KEY_INSERT)
		var tres: Array = ["haz_barre_a", "haz_barre_b", "haz_barre_c"].map(func(id: String) -> Combate3D: return rev._nodo_pieza(id))
		var sitios: Array = tres.map(func(g: Combate3D) -> Vector2i: return Terreno3D.celda_de(g.position) - celda_jugador())
		var vidas: Array = tres.map(func(g: Combate3D) -> float: return g.health)
		var bien: bool = await _mantener((tres[0] as Combate3D).position)
		var yo: Vector3 = jugador.position
		for i in 45:          # el ratón va de delante a la derecha en 1,5 s
			_mirar_a(yo + Vector3(0.0, 0.0, -2.0 * Terreno3D.casilla).rotated(Vector3.UP, -deg_to_rad(minf(2.5 * i, 90.0))))
			await process_frame
		await avanzar(30)          # la cámara llega suavizada y el chorro gira detrás
		var tocados: Array = range(3).map(func(k: int) -> bool: return (tres[k] as Combate3D).health < float(vidas[k]))
		_tecla(KEY_1, false)
		await avanzar(3)
		if si:
			_ok("H1 el haz barre: goblins delante, en diagonal y a la derecha", sitios == [Vector2i(0, -2), Vector2i(1, -1), Vector2i(2, 0)], str(sitios))
			_ok("H2 manteniendo la 1 y llevando el ratón alcanza a los tres", bien and tocados == [true, true, true], str(tocados))
			_ok("H3 el panel pide mantener y no ofrece Fin", String(rev._hud.text).contains("mantén y mueve el ratón") and not String(rev._hud.text).contains("Fin lo hace solo"))
		else:
			_ok("H4 en ANTES se queda en el primero", bien and tocados == [true, false, false] and not Hechizo.HAZ_GIRA, str(tocados))


## Cuánto del tiempo tiene el chorro al goblin dentro siguiéndolo con el ratón.
func _haz_sigue() -> void:
	var partes: Array = []
	for si in [true, false]:
		await _ir(_idx("haz_sigue"))
		if not si:
			await _pulsar(KEY_INSERT)
		var g: Combate3D = rev._nodo_pieza("haz_sigue_goblin")
		var x0: float = g.position.x          # desde antes de pulsar: con la cámara llegando, ya anda
		var x1: float = g.position.x
		var vuelve: bool = false
		var bien: bool = await _mantener(g.position)
		var dentro: int = 0
		for i in 80:
			_mirar_a(g.position)
			await process_frame
			x0 = minf(x0, g.position.x)
			x1 = maxf(x1, g.position.x)
			vuelve = vuelve or g.mirada.x < -0.5
			if not lanzador._haz_sost.is_empty():
				var d: Vector3 = lanzador._haz_sost["dir"]
				var a: Vector3 = g.position - jugador.position
				# dentro: la recta del chorro pasa a menos de media casilla de él y a su alcance
				var largo: float = a.dot(d)
				if largo > 0.0 and largo <= 2.5 * Terreno3D.casilla and Vector3(a.x - d.x * largo, 0.0, a.z - d.z * largo).length() < 0.5 * Terreno3D.casilla:
					dentro += 1
		_tecla(KEY_1, false)
		await avanzar(3)
		partes.append(float(dentro) / 80.0)
		if si:
			_ok("H5 el goblin va y viene andando", bien and vuelve and x1 - x0 > Terreno3D.casilla, "recorre %.2f casillas y vuelve: %s" % [(x1 - x0) / Terreno3D.casilla, vuelve])
	_ok("H6 con el giro se le tiene dentro casi todo el rato; en ANTES se sale", float(partes[0]) > 0.9 and float(partes[1]) < 0.7, "AHORA %.0f %%, ANTES %.0f %%" % [100.0 * float(partes[0]), 100.0 * float(partes[1])])
	await _ir(_idx("haz_sigue"))
	var gq: Combate3D = rev._nodo_pieza("haz_sigue_goblin")
	_ok("H7 al volver a la prueba está en su sitio y vuelve a andar", Terreno3D.celda_de(gq.position) == Vector2i(9, 125) and not gq.quieto and gq.health >= gq.vida_max, str(Terreno3D.celda_de(gq.position)))
	await _ir(0)
	_ok("H8 al salir de la prueba se queda quieto", gq.quieto and Terreno3D.celda_de(gq.position) == Vector2i(9, 125))


## `solo=`: solo esas pruebas, en ese orden, y solo sus interruptores.
func _filtro() -> void:
	for it in _antes:
		(load(it[0]) as GDScript).set(it[1], false)
	Engine.set_meta("revision_solo", "toque,toque_buscar,toque_rebote,fila")
	await cargar(ESCENA)
	rev = maqueta.get_node_or_null("RevisionHechizos")
	var n: int = 0
	while not rev._listo and n < 3000:
		await process_frame
		n += 1
	await avanzar_s(1.0)
	var ids: Array = rev.piezas.map(func(p: Dictionary) -> String: return p["id"])
	_ok("W1 con solo= salen esas cuatro y en ese orden", ids == ["toque", "toque_buscar", "toque_rebote", "fila"], str(ids))
	var encendidos: Array = _antes.keys().filter(func(it: Array) -> bool: return bool((load(it[0]) as GDScript).get(it[1]))).map(func(it: Array) -> String: return it[1])
	_ok("W2 solo se encienden sus interruptores", encendidos.size() == 2 and encendidos.has("TOQUE_CON_APOYO") and encendidos.has("FILA_CON_RAYA"), str(encendidos))
	maqueta.queue_free()
	await avanzar(10)
	_ok("W3 al salir quedan apagados (también el que comparten tres pruebas)", _antes.keys().all(func(it: Array) -> bool: return (load(it[0]) as GDScript).get(it[1]) == false))
	Engine.remove_meta("revision_solo")
	for it in originales_filtro:
		(load(it[0]) as GDScript).set(it[1], originales_filtro[it])


## 31/12: las cuatro salas del suelo que avanza, una comprobación por sala.
func _suelo_que_avanza() -> void:
	var mal: Array = []
	for i in rev.piezas.size():
		rev.ir_a(i)
		if GlifoSuelo.SUELO_AVANZA != (String(rev.piezas[i]["id"]) in ["suelo_avanza", "suelo_ola", "suelo_gira", "losa_avanza"]):
			mal.append(rev.piezas[i]["id"])
	_ok("S el suelo que avanza solo está encendido en sus cuatro salas", mal.is_empty(), str(mal))
	for caso in [["suelo_avanza", 0, ["avanza_goblin"]], ["suelo_ola", 0, ["ola_goblin_a", "ola_goblin_b", "ola_goblin_c"]], ["suelo_gira", 1, ["gira_goblin"]]]:
		await _ir(_idx(caso[0]))
		var goblins: Array = (caso[2] as Array).map(func(id: String) -> Combate3D: return rev._nodo_pieza(id))
		var vidas: Array = goblins.map(func(g: Combate3D) -> float: return g.health)
		var salio: bool = await _receta(caso[1], NORTE)
		await avanzar_s(2.0)
		var heridos: int = 0
		for i in goblins.size():
			heridos += int((goblins[i] as Combate3D).health < float(vidas[i]))
		_ok("S %s: el suelo llega y hiere a %d" % [caso[0], goblins.size()], salio and heridos == goblins.size(), "heridos %d, suelos en %s" % [heridos, _celdas_suelo()])
	await _ir(_idx("losa_avanza"))
	var bien: bool = await _receta(0, NORTE)
	await avanzar_s(2.0)
	_ok("S losa_avanza: la losa la cruza al otro lado de la sima", bien and celda_jugador() == Vector2i(9, 167) and Terreno3D.plataformas_tierra.is_empty(), "%s %s" % [celda_jugador(), Terreno3D.plataformas_tierra])
	_ok("S al otro lado hay un cofre", rev._pieza_nodo("losa_cofre") != null)


func _fila() -> void:
	for k in 3:
		await _ir(_idx("fila"))
		var g: Combate3D = rev._nodo_pieza("fila_goblin")
		var vida: float = g.health
		var salio: bool = await _receta(k, NORTE)
		var celdas: Array = _celdas_suelo()
		if k < 2:
			_ok("F%d la %d deja una fila que cruza el paso entero" % [k + 1, k + 1], salio and celdas == [Vector2i(8, 34), Vector2i(9, 34), Vector2i(10, 34)], str(celdas))
		else:
			_ok("F3 la 3 (raya horizontal) deja la fila a lo largo del paso", salio and celdas == [Vector2i(9, 32), Vector2i(9, 33), Vector2i(9, 34)], str(celdas))
		var n: int = celdas.size()
		var t: float = 0.0
		while t < 14.0 and lanzador.suelos_vivos().filter(func(s: GlifoSuelo) -> bool: return not s.disparada).size() >= n:
			await avanzar_s(0.5)
			t += 0.5
		await avanzar_s(1.0)
		_ok("F%d el guerrero echa a andar y pisa la fila" % [k + 4], bool(rev.goblin_suelto) and _celdas_suelo().size() < n and g.health < vida,
			"suelto %s, quedan %d de %d, vida %.1f → %.1f, en %s tras %.1f s" % [rev.goblin_suelto, _celdas_suelo().size(), n, vida, g.health, Terreno3D.celda_de(g.position), t])
	await _ir(_idx("fila"))
	var gq: Combate3D = rev._nodo_pieza("fila_goblin")
	_ok("F7 al volver a la prueba el guerrero está otra vez en su sitio, quieto y entero", gq.quieto and Terreno3D.celda_de(gq.position) == Vector2i(9, 28) and gq.health >= gq.vida_max,
		"quieto %s, en %s, vida %.1f de %.1f, muerto %s" % [gq.quieto, Terreno3D.celda_de(gq.position), gq.health, gq.vida_max, gq.muerto])


func _pulso() -> void:
	for k in 3:
		await _ir(_idx("pulso"))
		var g: Combate3D = rev._nodo_pieza("pulso_goblin")
		var rc: ReceptorPulso3D = rev._pieza_nodo("pulso_receptor") as ReceptorPulso3D
		rc.apagar()
		var antes: int = rc.activaciones
		var salio: bool = await _receta(k, NORTE)
		var celdas: Array = _celdas_suelo()
		await avanzar_s(0.5)
		_ok("P%d la %d moja el suelo y el receptor sigue apagado hasta que se pisa" % [k + 1, k + 1], salio and not celdas.is_empty() and rc.activaciones == antes, "%s, activaciones %d" % [str(celdas), rc.activaciones - antes])
		colocar_jugador(Vector2i(9, 23))
		var t: float = 0.0
		while t < 14.0 and lanzador.suelos_vivos().filter(func(s: GlifoSuelo) -> bool: return not s.disparada).size() >= celdas.size():
			await avanzar_s(0.5)
			t += 0.5
		await avanzar_s(2.0)
		var pisada: bool = _celdas_suelo().size() < celdas.size()
		var encendido: bool = rc.activaciones > antes
		_ok("P%d el guerrero pisa y el receptor %s" % [k + 4, "se enciende" if k < 2 else "NO se enciende"], pisada and encendido == (k < 2),
			"pisada %s, encendido %s, goblin en %s, tras %.1f s" % [pisada, encendido, Terreno3D.celda_de(g.position), t])


func _muro() -> void:
	for k in 3:
		await _ir(_idx("muro"))
		var salio: bool = await _receta(k, NORTE, null, Vector2i(9, 6))
		var celdas: Array = _celdas_bloque()
		var tapa: int = int(celdas.has(Vector2i(9, 6))) + int(celdas.has(Vector2i(10, 6)))
		_ok("M%d la %d apuntando al hueco %s" % [k + 1, k + 1, "lo deja a medias" if k == 0 else "lo cierra"], salio and tapa == (1 if k == 0 else 2), str(celdas))
