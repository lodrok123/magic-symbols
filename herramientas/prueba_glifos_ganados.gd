extends "res://herramientas/escenario_base.gd"
## 30/12/2026 · LO QUE SE GANA EN LA RUTA NO SE PIERDE: los nueve (haz, muro, pulso = `raido`, rebote, buscar, suelo, carga = `retardo`, sello de agua, sello de tierra), cada uno en su nivel de verdad.
## Por cada uno: (1) antes de cogerlo no está en el libro de su nivel de origen; (2) se coge como se coge jugando (tintero con E, cofre con su ceremonia; el agua por Monte Sumicio:
## audiencia de Marimanta, uniforme y cofre legendario, con la E; el uniforme hay que recogerlo antes porque hasta entonces el cofre del agua no existe), se escribe en la página y se lanza;
## (3) guardar, `Partida.nueva()` y «Continuar»; (4) `Niveles.ir_a` al nivel siguiente y vuelta; (5) lo que persiste es LA FLAG ganada (no el regalo de `Niveles.HECHIZOS_RUTA`), y con la
## flag quitada a propósito la comprobación falla; (6) los huecos de glifo no bajan al cargar ni al viajar (volviendo, se compara con los del nivel de origen).
## «acumulado»: partida nueva, los nueve ganados uno tras otro viajando por la ruta (más un engarce), comprobando en cada llegada que sigue todo lo ganado; guardar en GondTorre y cargar.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_glifos_ganados.gd
## Carga muchos niveles y entera NO cabe en 900 s: se lanza por partes (nombres tras `--`, separados por comas: haz muro pulso rebote buscar suelo carga agua tierra acumulado):
##   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_glifos_ganados -ALaVez 1 -Segundos 900 -Extra "haz,muro"
##   … -Extra "pulso"
##   … -Extra "rebote,buscar"    … -Extra "suelo,carga"    … -Extra "agua,tierra"    … -Extra "acumulado"
## Acaba con «FALLOS: n». Las partidas van a una carpeta de prueba (no toca las ranuras de Pablo).

const CARPETA: String = "user://prueba_glifos_ganados/"
const RANURA: int = 1
const PARED_VIAJE_MS: int = 180000
const FOTOGRAMAS_CEREMONIA: int = 3000

## `ida`: los tramos hacia delante desde su nivel (cada uno «Nivel:entrada»); `vuelta`: adónde se regresa.
const CASOS: Array = [
	{"nombre": "haz", "id": "haz", "sello": false, "nivel": "Cueva_Terrafina", "pieza": "haz_tintero", "glifos": ["haz"],
		"ida": ["Bosque01Prototipo01:inicio"], "vuelta": "Cueva_Terrafina:llegada_m1"},
	{"nombre": "muro", "id": "muro", "sello": false, "nivel": "Cueva_Terrafina", "pieza": "cofre_m1", "glifos": ["muro", "muro"],
		"ida": ["Bosque01Prototipo01:inicio"], "vuelta": "Cueva_Terrafina:llegada_m1"},
	{"nombre": "pulso", "id": "raido", "sello": false, "nivel": "Bosque01Prototipo01", "pieza": "fr_pulso", "glifos": ["flecha", "raido"],
		"ida": ["BosqueProto02:desde_proto01"], "vuelta": "Bosque01Prototipo01:llegada_b2"},
	{"nombre": "rebote", "id": "rebote", "sello": false, "nivel": "Bosque01Prototipo01", "pieza": "cats10_cofre", "glifos": ["flecha", "rebote"],
		"ida": ["BosqueProto02:desde_proto01"], "vuelta": "Bosque01Prototipo01:llegada_b2"},
	{"nombre": "buscar", "id": "buscar", "sello": false, "nivel": "BosqueProto02", "pieza": "b2_cofre_buscar", "glifos": ["flecha", "buscar"],
		"ida": ["PuestoLeonardo:desde_fraga"], "vuelta": "BosqueProto02:desde_puesto"},
	{"nombre": "suelo", "id": "suelo", "sello": false, "nivel": "PuestoLeonardo", "pieza": "b3_cofre_suelo", "glifos": ["suelo"],
		"ida": ["CuevaCanouro:inicio"], "vuelta": "PuestoLeonardo:desde_cueva"},
	{"nombre": "carga", "id": "retardo", "sello": false, "nivel": "PuestoLeonardo", "pieza": "b3_cofre_carga", "glifos": ["flecha", "retardo"],
		"ida": ["CuevaCanouro:inicio"], "vuelta": "PuestoLeonardo:desde_cueva"},
	{"nombre": "agua", "id": "agua", "sello": true, "nivel": "MonteSumicio", "pieza": "", "glifos": ["flecha"],
		"ida": ["Ruinas_01:desde_sumicio"], "vuelta": "MonteSumicio:desde_gondemunde"},
	{"nombre": "tierra", "id": "tierra", "sello": true, "nivel": "GondTorre", "pieza": "cat5_cofre_tierra", "glifos": ["flecha"],
		"ida": ["Ruinas_01:desde_torre", "TransitoPantano:desde_ruinas01"], "vuelta": "GondTorre:inicio"},
]


func _escenario() -> void:
	kit_de_pruebas = false
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	var pedidos: Array = []
	for a in OS.get_cmdline_user_args():
		for t in String(a).split(",", false):
			pedidos.append(t.strip_edges())
	var validos: Array = CASOS.map(func(c: Dictionary) -> String: return String(c["nombre"]))
	validos.append("acumulado")
	for p in pedidos:
		_ok("0 «%s» es una parte de la prueba" % p, validos.has(p), str(validos))
	for c in CASOS:
		if pedidos.is_empty() or pedidos.has(c["nombre"]):
			var t0: int = Time.get_ticks_msec()
			print("=== %s" % c["nombre"])
			await _caso(c)
			print("    (%s: %d s)" % [c["nombre"], (Time.get_ticks_msec() - t0) / 1000])
	if pedidos.is_empty() or pedidos.has("acumulado"):
		var t1: int = Time.get_ticks_msec()
		print("=== acumulado")
		await _acumulado()
		print("    (acumulado: %d s)" % ((Time.get_ticks_msec() - t1) / 1000))
	_limpiar()


func _limpiar() -> void:
	for n in range(Partida.RANURAS_MAX + 2):
		Partida.borrar(n)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CARPETA))
	Partida.carpeta = Partida.CARPETA_DEFECTO
	Partida.ruta_flags_v1 = Partida.RUTA_FLAGS_V1
	Partida.ruta_misiones_v1 = Partida.RUTA_MISIONES_V1
	Partida.continuar = false
	Partida.ranura_a_cargar = -1


# ---------------------------------------------------------------------------------------------------------------------
#  Preguntas
# ---------------------------------------------------------------------------------------------------------------------

func _flag(c: Dictionary) -> String:
	return (EncargoMarimanta.SELLO_GANADO if bool(c["sello"]) else Puzle3D.FLAG_GLIFO_GANADO) + String(c["id"])


func _en_libro(c: Dictionary) -> bool:
	return Repertoire.element_active(String(c["id"])) if bool(c["sello"]) else Repertoire.sigil_active(String(c["id"]))


## Lo GANADO: la flag puesta y en el libro. El regalo de la ruta (libro sin flag) no vale.
func _ganado(c: Dictionary) -> bool:
	return Flags.i().tiene(_flag(c)) and _en_libro(c)


func _detalle(c: Dictionary) -> String:
	return "%s en %s: flag %s · en el libro %s · %s %s · huecos %d" % [c["id"], _nivel(), str(Flags.i().tiene(_flag(c))), str(_en_libro(c)),
		str(Repertoire.active_elements()), str(Repertoire.active_sigils()), Repertoire.max_sigils_per_page]


func _regalado(c: Dictionary, nivel: String) -> bool:
	return (Niveles.hechizos_ruta(nivel).get("sellos" if bool(c["sello"]) else "glifos", []) as Array).has(c["id"])


func _nivel() -> String:
	return String(maqueta.get("nivel")) if maqueta != null and is_instance_valid(maqueta) else "?"


# ---------------------------------------------------------------------------------------------------------------------
#  Cargar, viajar, soltar
# ---------------------------------------------------------------------------------------------------------------------

func _entrar_en(nivel: String) -> bool:
	await cargar(Niveles.escena_de(nivel), true)
	if maqueta == null or jugador == null:
		return false
	await _asentar()
	return true


## Monte Sumicio monta la visita en diferido: se espera a que responda.
func _asentar() -> void:
	var visita: Node = maqueta.get_node_or_null("Visita")
	if visita == null:
		return
	for _i in range(900):
		if visita.get("_mid") != null and visita.is_physics_processing():
			break
		await process_frame
	await avanzar(40)


func _sin_enemigos() -> void:
	for e in get_nodes_in_group("combate3d"):
		e.queue_free()


func _soltar() -> void:
	paused = false
	if maqueta != null and is_instance_valid(maqueta):
		maqueta.queue_free()
	maqueta = null
	jugador = null
	lanzador = null
	await avanzar(8)


func _viajar(destino: String) -> bool:
	var nivel: String = destino.get_slice(":", 0)
	var vieja: Node = maqueta
	var salio: bool = Niveles.ir_a(maqueta, destino)
	_ok("4 se viaja de %s a %s" % [_nivel(), destino], salio, Niveles.ultimo_aviso if not salio else "")
	if not salio:
		return false
	maqueta = null
	jugador = null
	lanzador = null
	var t0: int = Time.get_ticks_msec()
	while Niveles.en_curso and Time.get_ticks_msec() - t0 < PARED_VIAJE_MS:
		if paused:
			await _pulsar_e()
		await process_frame
	for n in root.get_children():
		if n != vieja and n.get("nivel") != null and String(n.get("nivel")) == nivel and not n.is_queued_for_deletion():
			maqueta = n
	lanzador = get_first_node_in_group("spellcaster") as Lanzador3D
	jugador = lanzador.jugador if lanzador != null else null
	var bien: bool = maqueta != null and jugador != null and not Niveles.en_curso
	_ok("4 llega a %s" % nivel, bien)
	if not bien:
		return false
	await _asentar()
	await avanzar(30)
	return true


## Guardar donde está, tirarlo todo y «Continuar» en el mismo nivel.
func _guardar_y_continuar() -> bool:
	var nivel: String = _nivel()
	_ok("3 se guarda en %s" % nivel, Partida.guardar(RANURA, Partida.extra_de(maqueta, jugador, celda_jugador())))
	await _soltar()
	Partida.nueva()
	Partida.preparar_carga(RANURA)
	if not await _entrar_en(nivel):
		return false
	await avanzar(30)
	_ok("3 «Continuar» en %s consume la carga" % nivel, not Partida.continuar)
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  Coger cada premio como se coge jugando
# ---------------------------------------------------------------------------------------------------------------------

func _pulsar_e() -> void:
	for pulsada in [true, false]:
		_tecla(KEY_E, pulsada)
		await process_frame


## Pasa la ceremonia (y la ficha que pausa el juego), pulsando E cuando lo pide. Cuenta fotogramas: en pausa el reloj no anda.
func _pasar_ceremonia(obj: Node, hecho: Callable) -> bool:
	for i in range(FOTOGRAMAS_CEREMONIA):
		var seq: Variant = obj.get("secuencia")
		var viva: bool = seq != null and is_instance_valid(seq)
		if paused or (viva and bool(seq.get("esperando_input"))):
			if i % 10 == 0:
				await _pulsar_e()
		if bool(hecho.call()) and not paused and (not viva or bool(seq.get("hecha"))):
			await avanzar_s(2.0)
			return true
		await process_frame
	return false


func _coger_tintero(c: Dictionary) -> bool:
	var t: Node = (maqueta.get_node("Puzles") as Puzle3D).nodo(String(c["pieza"]))
	_ok("2 el tintero «%s» está en %s y da %s" % [c["pieza"], c["nivel"], c["id"]], t is TinteroSavia3D and String(t.get("glifo")) == String(c["id"]))
	if t == null:
		return false
	colocar_jugador((t.get("celda") as Vector2i) + Vector2i.DOWN)
	await avanzar(10)
	await _pulsar_e()
	await avanzar(5)
	_ok("2 con la E el tintero responde", bool(t.get("pidiendo")) or bool(t.get("escrito_ya")))
	return await _pasar_ceremonia(t, func() -> bool: return bool(t.get("escrito_ya")))


func _coger_cofre(c: Dictionary) -> bool:
	var cofre: Node = (maqueta.get_node("Puzles") as Puzle3D).nodo(String(c["pieza"]))
	var da: String = "" if cofre == null else String(cofre.get("sello" if bool(c["sello"]) else "glifo"))
	_ok("2 el cofre «%s» está en %s y da %s" % [c["pieza"], c["nivel"], c["id"]], cofre != null and da == String(c["id"]), da)
	if cofre == null:
		return false
	colocar_jugador((cofre.get("celda") as Vector2i) + Vector2i.DOWN)
	await avanzar(10)
	var abrio: bool = false
	for _i in range(20):
		if bool(cofre.call("abrir")):
			abrio = true
			break
		await avanzar_s(0.5)
	_ok("2 el cofre «%s» empieza a abrirse" % c["pieza"], abrio)
	return abrio and await _pasar_ceremonia(cofre, func() -> bool: return bool(cofre.get("es_abierto")))


## El agua: el camino del juego en Monte Sumicio (audiencia → uniforme → cofre legendario).
func _coger_agua() -> bool:
	var v: Node = maqueta.get_node("Visita")
	var maq: Node = maqueta.get_node("Maqueta")
	v._entrar(maq.torre, true)
	await avanzar(10)
	v._sala_torre.ir_a_planta(4)
	await avanzar(10)
	for i in range(v.AUDIENCIA.size()):
		v._hablar_con_marimanta()
	_ok("2 la audiencia admite a Mid", Flags.i().tiene(v.ADMISION))
	v._mid.position = (maq.cofre as Node3D).global_position + Vector3(0, 0, 1.0)
	await avanzar(3)
	await _pulsar_e()
	await avanzar(5)
	_ok("2 con la E se recoge el uniforme y aparece el cofre del agua", Flags.i().tiene(v.COFRE_UNIFORME) and not v._cofre_agua.esta_oculto())
	for _i in range(600):
		if String(v._cofre_agua.estado_nombre()) != "apareciendo":
			break
		await process_frame
	v._mid.position = (v._nodo_cofre_agua as Node3D).global_position + Vector3(0, 0, 1.0)
	await avanzar(3)
	await _pulsar_e()
	await avanzar_s(3.0)
	for i in 3000:                     # 31/12: el cofre del agua tiene la ceremonia: se deja correr y se pulsa «Continuar»
		var cer: Variant = v._ceremonia
		if cer == null or not is_instance_valid(cer) or not cer.activa:
			break
		if cer.esperando_input:
			cer.continuar()
		await process_frame
	_ok("2 con la E se abre el cofre legendario", Flags.i().tiene(EncargoMarimanta.COFRE_AGUA))
	return Flags.i().tiene(EncargoMarimanta.COFRE_AGUA)


## Coge el premio del caso en el nivel ya montado y comprueba que se escribe en la página y se lanza.
func _coger_y_lanzar(c: Dictionary) -> bool:
	_ok("1 antes de cogerlo, %s no está en el libro de %s ni tiene flag" % [c["id"], c["nivel"]], not _en_libro(c) and not Flags.i().tiene(_flag(c)), _detalle(c))
	var cogido: bool = false
	if String(c["nombre"]) == "agua":
		cogido = await _coger_agua()
	elif String(c["pieza"]) == "haz_tintero":
		cogido = await _coger_tintero(c)
	else:
		cogido = await _coger_cofre(c)
	_ok("2 %s: cogido de verdad, en el libro y con su flag %s" % [c["nombre"], _flag(c)], cogido and _ganado(c), _detalle(c))
	if not cogido:
		return false
	var pared: int = Time.get_ticks_msec()
	while not jugador.puede_lanzar() and Time.get_ticks_msec() - pared < 30000:
		await process_frame
	var elemento: String = String(c["id"]) if bool(c["sello"]) else "fuego"
	var glifos: Array = c["glifos"]
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	for g in glifos:
		lanzador.place_sigil(String(g))
	var puestos: int = 0
	for comp in lanzador.current_components:
		puestos += (comp["sigils"] as Array).size()
	if lanzador.tinta != null:
		lanzador.tinta.actual = lanzador.tinta.maxima
	var salio: bool = lanzar(elemento, glifos, Vector3.LEFT)
	_ok("2 %s: %s + %s se escribe en la página y se lanza" % [c["nombre"], elemento, str(glifos)], puestos == glifos.size() and salio,
		"glifos puestos %d de %d · salió %s" % [puestos, glifos.size(), str(salio)])
	await avanzar_s(2.0)
	return true


# ---------------------------------------------------------------------------------------------------------------------
#  Un caso
# ---------------------------------------------------------------------------------------------------------------------

## Vuelve a fijar el libro como al montar el nivel (progresión + lo que rearma el nivel), sin recargarlo.
func _remontar_libro() -> void:
	Lanzador3D.aplicar_progresion(Lanzador3D.progresion_de(maqueta))
	Puzle3D.restaurar_glifos()


## 5 · el control negativo: sin la flag, `_ganado` tiene que decir que no (y el libro solo lo conserva si la ruta lo regala aquí).
func _control_sin_flag(c: Dictionary) -> void:
	var nivel: String = _nivel()
	var regalo: bool = _regalado(c, nivel)
	Flags.i().quitar(_flag(c))
	_remontar_libro()
	var fallo_visto: bool = not _ganado(c)
	var sigue: bool = _en_libro(c)
	Flags.i().poner(_flag(c))
	_remontar_libro()
	_ok("5 %s en %s: con la flag quitada la comprobación falla (regalo de la ruta aquí: %s)" % [c["nombre"], nivel, str(regalo)],
		fallo_visto and sigue == regalo and _ganado(c), "falla %s · seguía en el libro %s · con la flag de vuelta %s" % [str(fallo_visto), str(sigue), str(_ganado(c))])


func _caso(c: Dictionary) -> void:
	await _soltar()
	Partida.nueva()
	if not await _entrar_en(String(c["nivel"])):
		return
	_sin_enemigos()
	await avanzar(10)
	if not await _coger_y_lanzar(c):
		await _soltar()
		return
	var huecos: int = Repertoire.max_sigils_per_page
	# 3 · guardar y «Continuar»
	if not await _guardar_y_continuar():
		return
	_ok("3 %s: sigue tras «Continuar»" % c["nombre"], _ganado(c), _detalle(c))
	_ok("6 %s: los huecos no bajan al cargar (%d → %d, mínimo del mapa %d)" % [c["nombre"], huecos, Repertoire.max_sigils_per_page, Mejoras.minimo_huecos_ruta],
		Repertoire.max_sigils_per_page >= maxi(huecos, Mejoras.minimo_huecos_ruta))
	# 4 · al siguiente y vuelta
	var huecos_antes: int = Repertoire.max_sigils_per_page
	for destino in (c["ida"] as Array):
		if not await _viajar(String(destino)):
			return
		_ok("4 %s: sigue al llegar a %s" % [c["nombre"], _nivel()], _ganado(c), _detalle(c))
		_ok("6 %s: los huecos no bajan al viajar a %s (%d → %d, mínimo del mapa %d)" % [c["nombre"], _nivel(), huecos_antes, Repertoire.max_sigils_per_page, Mejoras.minimo_huecos_ruta],
			Repertoire.max_sigils_per_page >= maxi(huecos_antes, Mejoras.minimo_huecos_ruta))
	_control_sin_flag(c)
	if not await _viajar(String(c["vuelta"])):
		return
	_ok("4 %s: sigue de vuelta en %s" % [c["nombre"], _nivel()], _ganado(c), _detalle(c))
	_ok("6 %s: de vuelta en %s hay los huecos de ese nivel (%d → %d)" % [c["nombre"], _nivel(), huecos, Repertoire.max_sigils_per_page], Repertoire.max_sigils_per_page >= huecos)
	await _soltar()


# ---------------------------------------------------------------------------------------------------------------------
#  Todos juntos
# ---------------------------------------------------------------------------------------------------------------------

func _caso_de(nombre: String) -> Dictionary:
	for c in CASOS:
		if String(c["nombre"]) == nombre:
			return c
	return {}


func _los_que_faltan(ganados: Array) -> Array:
	return ganados.filter(func(c: Dictionary) -> bool: return not _ganado(c)).map(func(c: Dictionary) -> String: return String(c["nombre"]))


func _acumulado() -> void:
	await _soltar()
	Partida.nueva()
	if not await _entrar_en("Cueva_Terrafina"):
		return
	_sin_enemigos()
	await avanzar(10)
	var ganados: Array = []
	# [destino, premios que se cogen allí]; "" = el nivel en el que ya está.
	var camino: Array = [
		["", ["haz", "muro"]],
		["Bosque01Prototipo01:inicio", ["pulso", "rebote"]],
		["BosqueProto02:desde_proto01", ["buscar"]],
		["PuestoLeonardo:desde_fraga", ["suelo", "carga"]],
		["CuevaCanouro:inicio", []],
		["PuestoLeonardo:desde_cueva", []],
		["BosqueProto02:desde_puesto", []],
		["MonteSumicio:desde_fraga", ["agua"]],
		["Ruinas_01:desde_sumicio", []],
		["GondTorre:inicio", ["tierra"]],
	]
	var huecos: int = Repertoire.max_sigils_per_page
	for tramo in camino:
		if String(tramo[0]) != "":
			if not await _viajar(String(tramo[0])):
				return
			if not (tramo[1] as Array).is_empty():
				_sin_enemigos()      # solo donde se coge algo: liberar al Canouro a la fuerza rompe su guion (errores de script que no son del juego)
			await avanzar(10)
			_ok("A en %s siguen los %d ganados" % [_nivel(), ganados.size()], _los_que_faltan(ganados).is_empty(), "faltan %s · libro %s %s" % [
				str(_los_que_faltan(ganados)), str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
		for nombre in (tramo[1] as Array):
			var c: Dictionary = _caso_de(String(nombre))
			if await _coger_y_lanzar(c):
				ganados.append(c)
		if (tramo[1] as Array).has("muro"):
			_ok("A un engarce (el del Xigantón) abre un hueco más", Mejoras.subir("huecos_glifo"))
			huecos = Repertoire.max_sigils_per_page
		_ok("A los huecos no han bajado en %s (%d ≥ %d)" % [_nivel(), Repertoire.max_sigils_per_page, huecos], _nivel() == "Cueva_Terrafina" or Repertoire.max_sigils_per_page >= huecos)
		huecos = maxi(huecos, Repertoire.max_sigils_per_page)
	_ok("A ganados los %d" % CASOS.size(), ganados.size() == CASOS.size() and _los_que_faltan(ganados).is_empty(), str(_los_que_faltan(ganados)))
	if not await _guardar_y_continuar():
		return
	var todos: Array = CASOS.duplicate()
	_ok("A guardar en GondTorre y «Continuar»: están los %d" % todos.size(), _nivel() == "GondTorre" and _los_que_faltan(todos).is_empty(),
		"faltan %s · libro %s %s" % [str(_los_que_faltan(todos)), str(Repertoire.active_elements()), str(Repertoire.active_sigils())])
	_ok("A tras cargar los huecos no han bajado (%d ≥ %d)" % [Repertoire.max_sigils_per_page, huecos], Repertoire.max_sigils_per_page >= huecos)
	await _soltar()
