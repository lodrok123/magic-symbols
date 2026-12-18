extends SceneTree
## 15/12/2026: las seis ideas de la tanda `reactivos_totk` que Pablo aceptó en el chat («implementa las 5 primeras, también puedes implementar resina,
## que sería combustible»): campana señuelo, caldera de niebla, tocón que rebrota, tinaja que vuelca, nido con fuego y resina combustible. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ideas_totk.gd

const TIERRA := preload("res://nucleo/earth_rune.tres")
const FUEGO := preload("res://nucleo/fire_rune.tres")
const AGUA := preload("res://nucleo/water_rune.tres")
const CALDERA := preload("res://objetos/interaccion_blender_3d.gd")

var _fallos: int = 0
var _fx: Vfx3D = null
var _mundo: Node3D = null
var _x: int = 2


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _celda() -> Vector2i:
	_x += 5
	return Vector2i(_x, 10)


func _s(seg: float) -> void:
	for i in range(int(seg * 30.0)):
		await process_frame


func _reactivo(tipo: String, c: Vector2i, visual: Node3D = null) -> Reactivo3D:
	var r := Reactivo3D.new()
	var vis: Node3D = visual if visual != null else Node3D.new()
	r.add_child(vis)
	r.preparar(tipo, c, "", _fx, vis)
	r.position = Terreno3D.centro_de(c, 0.0)
	_mundo.add_child(r)
	return r


func _botin(objeto: String) -> int:
	var n := 0
	for b in _mundo.find_children("*", "BotinObjeto3D", true, false):
		if not b.is_queued_for_deletion() and String(b.get("objeto")) == objeto:
			n += int(b.get("cantidad")) if b.get("cantidad") != null else 1
	return n


func _initialize() -> void:
	await process_frame
	_fx = Vfx3D.new()
	root.add_child(_fx)
	_mundo = Node3D.new()
	root.add_child(_mundo)
	var filas: PackedStringArray = []
	for y in range(80):
		filas.append("................................................................................")
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true
	Terreno3D.fuente = Terreno3D.FuenteCasillas.new()
	Terreno3D.estados.limpiar()
	Flags.nuevo()
	Estado.nuevo()

	# ------------------------------------------------------------ 1 · campana señuelo
	var camp := Pulsador3D.new()
	camp.preparar(_celda(), "magia", 1.0)
	_mundo.add_child(camp)
	await process_frame
	camp.pulsar()
	_ok("1 campana: al sonar da UN ruido del mundo", camp.ruidos == 1 and camp.oyeron == 0, "ruidos %d" % camp.ruidos)
	var muda := Pulsador3D.new()
	muda.ruido_casillas = 0.0
	muda.preparar(_celda(), "magia")
	_mundo.add_child(muda)
	var placa := Pulsador3D.new()
	placa.preparar(_celda(), "presencia")
	_mundo.add_child(placa)
	await process_frame
	muda.pulsar()
	placa.pulsar()
	_ok("1 campana con ruido=0 y placa de pisar: ningún ruido", muda.ruidos == 0 and placa.ruidos == 0)

	# ------------------------------------------------------------ 2 · caldera de niebla
	CoberturaVapor.activa = false
	CoberturaVapor.olvidar_pantallas()
	var cc: Vector2i = _celda()
	var cal: Node = CALDERA.new()
	cal.call("preparar", cc, "caldera", "")
	cal.set("niebla", true)
	_mundo.add_child(cal)
	await process_frame
	var a: Vector3 = Terreno3D.centro_de(cc + Vector2i(-3, 0), 0.5)
	var b: Vector3 = Terreno3D.centro_de(cc + Vector2i(3, 0), 0.5)
	_ok("2 caldera fría: el agua no hace nada", not bool(cal.call("spell_reacts", AGUA)) and not CoberturaVapor.oculta(a, b))
	cal.call("poner_calor", 1.0)
	cal.call("on_spell_hit", AGUA)
	_ok("2 caldera al rojo + agua: vapor de suelo en su casilla y alrededor", int(cal.get("nieblas")) == 1 and Terreno3D.estados.tiene(cc + Vector2i(1, 0), EstadosSuelo3D.VAPOR)
		and Terreno3D.estados.tiene(cc + Vector2i(-1, 1), EstadosSuelo3D.VAPOR), "celdas con vapor %d" % Terreno3D.estados.cuantas(EstadosSuelo3D.VAPOR))
	_ok("2 esa nube corta la vista aunque la opción general esté apagada", not CoberturaVapor.activa and CoberturaVapor.oculta(a, b))
	_ok("2 y no corta una línea que no la cruza", not CoberturaVapor.oculta(a + Vector3(0, 0, Terreno3D.casilla * 4.0), b + Vector3(0, 0, Terreno3D.casilla * 4.0)))
	for i in range(int((CALDERA.NIEBLA_S + 1.0) * 30.0)):
		Terreno3D.estados.avanzar(1.0 / 30.0)
	_ok("2 pasados %d s la pantalla se ha ido" % int(CALDERA.NIEBLA_S), not CoberturaVapor.oculta(a, b) and CoberturaVapor.pantallas.is_empty(), "pantallas %d" % CoberturaVapor.pantallas.size())
	var c2: Vector2i = _celda()
	var cal2: Node = CALDERA.new()
	cal2.call("preparar", c2, "caldera", "")
	_mundo.add_child(cal2)
	await process_frame
	cal2.call("poner_calor", 1.0)
	cal2.call("on_spell_hit", AGUA)
	_ok("2 caldera sin niebla=si: vapor de siempre, sin pantalla (contrato anterior)", int(cal2.get("vapores")) == 1 and int(cal2.get("nieblas")) == 0
		and not CoberturaVapor.oculta(Terreno3D.centro_de(c2 + Vector2i(-3, 0), 0.5), Terreno3D.centro_de(c2 + Vector2i(3, 0), 0.5)))

	# ------------------------------------------------------------ 3 · tocón que rebrota
	var ca: Vector2i = _celda()
	var ar := ArbolTalable3D.new()
	ar.name = "a"
	ar.nivel = "ideas"
	ar.rebrota_s = 2.0
	var vis := Node3D.new()
	ar.add_child(vis)
	ar.preparar("arbol", ca, "", _fx, vis)
	ar.position = Terreno3D.centro_de(ca, 0.0)
	_mundo.add_child(ar)
	Terreno3D.bloquear_celda(ca)
	await process_frame
	_ok("3 árbol en pie: el agua no le hace nada", not ar.spell_reacts(AGUA))
	for i in range(3):
		ar.on_spell_hit(TIERRA, Vector3.RIGHT)
	await _s(1.0)
	_ok("3 talado con el tronco aún en el suelo: el tocón no se puede regar", ar.esta_talado and ar.tronco != null and not ar.spell_reacts(AGUA))
	ar.tronco.on_spell_hit(FUEGO)
	var n: int = 0
	while ar.tronco != null and n < 900:
		await process_frame
		n += 1
	_ok("3 quemado el tronco, el tocón acepta agua", ar.tronco == null and ar.spell_reacts(AGUA), "tras %d fotogramas" % n)
	ar.on_spell_hit(AGUA)
	_ok("3 regado: queda anotado y un segundo riego no hace nada", ar.regado and not ar.spell_reacts(AGUA) and String(Flags.i().valor(ar.flag(), "")).ends_with(",regado"), str(Flags.i().valor(ar.flag(), "")))
	await _s(2.5)
	_ok("3 a los 2 s vuelve el árbol: en pie, sin golpes y sin banderas de la tala", not ar.esta_talado and ar.rebrotes == 1 and ar.golpes == 0 and vis.visible
		and not Flags.i().tiene(ar.flag()) and not Flags.i().tiene(ar.flag() + ".tronco"))
	for i in range(3):
		ar.on_spell_hit(TIERRA, Vector3.RIGHT)
	await _s(1.0)
	_ok("3 se puede talar otra vez y da un tronco nuevo", ar.esta_talado and ar.tronco != null and ar.talas == 2)
	# regado y recargado: ya es árbol
	var cb: Vector2i = _celda()
	Flags.i().poner("ideas.arbol.b", "%d,%d,regado" % [cb.x + 1, cb.y])
	var ar2 := ArbolTalable3D.new()
	ar2.name = "b"
	ar2.nivel = "ideas"
	var vis2 := Node3D.new()
	ar2.add_child(vis2)
	ar2.preparar("arbol", cb, "", _fx, vis2)
	_mundo.add_child(ar2)
	await process_frame
	_ok("3 regado y recargado: al volver ya es un árbol y la bandera se ha borrado", not ar2.esta_talado and not Flags.i().tiene("ideas.arbol.b") and ar2.rebrotes == 0)
	var ar3 := ArbolTalable3D.new()
	ar3.name = "c"
	ar3.rebrota_s = 0.0
	var vis3 := Node3D.new()
	ar3.add_child(vis3)
	ar3.preparar("arbol", _celda(), "", _fx, vis3)
	_mundo.add_child(ar3)
	await process_frame
	ar3._dejar_talado(Vector2i(-1, -1), Vector3.ZERO, false)
	_ok("3 con rebrota=0 el tocón no acepta agua", ar3.esta_talado and not ar3.spell_reacts(AGUA))

	# ------------------------------------------------------------ 4 · tinaja que vuelca
	var vt := Node3D.new()
	vt.name = "tinaja_ruina"
	var ti: Reactivo3D = _reactivo("surtidor", _celda(), vt)
	await process_frame
	ti.fijar_lado()
	_ok("4 es una tinaja y mira al este (giro 0)", ti._es_tinaja and ti.lado == "e", ti.lado)
	_ok("4 sin vuelca=si la tierra no la gira (contrato anterior)", not ti.spell_reacts(TIERRA))
	ti.vuelca = true
	ti.lados_vertido = [Vector2i(1, 0), Vector2i(0, 1)]
	var avisos: Array = []
	ti.volcada.connect(func(l: String) -> void: avisos.append(l))
	_ok("4 con vuelca=si la tierra sí le hace algo", ti.spell_reacts(TIERRA))
	ti.on_spell_hit(TIERRA, Vector3(0, 0, 1))
	await _s(0.5)
	_ok("4 golpe hacia el sur: gira y vierte al sur", ti.lado == "s" and ti.lado_de_vertido() == Vector2i(0, 1) and avisos == ["s"], "%s %s" % [ti.lado, ti.lado_de_vertido()])
	ti.on_spell_hit(TIERRA, Vector3(0, 0, -1))
	await _s(0.5)
	_ok("4 golpe hacia el norte, donde no hay cauce: no gira y lo cuenta", ti.lado == "s" and ti.vuelcos == 1 and ti.vuelcos_rechazados == 1)
	ti.on_spell_hit(TIERRA, Vector3(1, 0, 0))
	await _s(0.5)
	_ok("4 golpe hacia el este: vuelve a girar", ti.lado == "e" and ti.lado_de_vertido() == Vector2i(1, 0) and ti.vuelcos == 2)
	ti.brotar(true)
	_ok("4 una vez vertiendo ya no se deja girar", ti.usado and not ti.spell_reacts(TIERRA) and not ti.volcar_hacia(Vector3(0, 0, 1)) and ti.lado == "e")
	_ok("4 el lector elige el lado de una casilla", Puzle3D._lado_hacia(Vector2i(5, 5), Vector2i(5, 7)) == Vector2i(0, 1) and Puzle3D._lado_hacia(Vector2i(5, 5), Vector2i(3, 5)) == Vector2i(-1, 0))

	# ------------------------------------------------------------ 5 · nido: el fuego asa los huevos
	var ni := Nido3D.new()
	ni.preparar(_celda())
	_mundo.add_child(ni)
	await process_frame
	_ok("5 nido: el fuego le hace algo", ni.spell_reacts(FUEGO))
	var cayo: Array = ni.sacudir(1000.0, "fuego", Vector3.RIGHT)
	_ok("5 fuego con huevos: caen huevos asados", cayo.size() == 1 and String(cayo[0]["que"]) == "huevo_asado" and ni.quemas == 1 and _botin("huevo_asado") >= 1, str(cayo))
	_ok("5 quemado: ni tierra ni viento ni fuego le sacan nada", ni.sacudir(1010.0, "tierra").is_empty() and ni.sacudir(1010.0, "viento").is_empty() and ni.sacudir(1010.0, "fuego").is_empty()
		and ni.esta_quemado(1010.0) and ni.quemas == 1)
	_ok("5 tarda el triple en rehacerse (45 s × 3)", ni.esta_quemado(1000.0 + 134.0) and not ni.esta_quemado(1000.0 + 136.0))
	_ok("5 rehecho: la tierra vuelve a dar huevos crudos", String((ni.sacudir(1200.0, "tierra") as Array)[0]["que"]) == "huevo")
	var cayo2: Array = ni.sacudir(1210.0, "fuego")
	_ok("5 fuego justo después de llevarse los huevos: arde vacío", cayo2.is_empty() and ni.quemas == 2 and ni.esta_quemado(1211.0))
	_ok("5 el huevo asado existe como objeto", Objetos.DATOS.has("huevo_asado") and Objetos.DATOS.has("ambar"))

	# ------------------------------------------------------------ 6 · resina combustible
	var cr: Vector2i = _celda()
	var tr := Recolectable3D.new()
	tr.preparar(cr, "", 0.0, null, "tronco_resina")
	_mundo.add_child(tr)
	var seto: Reactivo3D = _reactivo("seto", cr + Vector2i(1, 0))
	var lejos: Reactivo3D = _reactivo("seto", cr + Vector2i(3, 0))
	await process_frame
	_ok("6 tronco con resina: el fuego le hace algo, el agua no", tr.spell_reacts(FUEGO) and not tr.spell_reacts(AGUA), "objeto %s" % tr.objeto)
	tr.on_spell_hit(FUEGO)
	_ok("6 prende y arde 12 s (las ramas, 3)", is_equal_approx(tr.arde_t, Recolectable3D.T_ARDE_RESINA) and tr.objeto == "ambar", "%.1f %s" % [tr.arde_t, tr.objeto])
	await _s(2.5)
	_ok("6 mientras arde prende el seto de al lado y no el que está a tres casillas", seto.is_lit and not lejos.is_lit and tr.prendidos >= 1, "prendidos %d" % tr.prendidos)
	await _s(10.5)
	_ok("6 a los 12 s se apaga y ya no reacciona al fuego", tr.arde_t <= 0.0 and not tr.spell_reacts(FUEGO))
	var antes: int = Estado.i().cuenta("ambar")
	tr.recoger()
	_ok("6 lo que se recoge es ámbar", Estado.i().cuenta("ambar") == antes + 1, "ámbar %d" % Estado.i().cuenta("ambar"))
	var tr2 := Recolectable3D.new()
	tr2.preparar(_celda(), "", 0.0, null, "tronco_resina")
	_mundo.add_child(tr2)
	await process_frame
	tr2.recoger()
	_ok("6 sin resina (ya recogida) el fuego no lo prende", not tr2.spell_reacts(FUEGO) and Estado.i().cuenta("resina") >= 1)

	CoberturaVapor.olvidar_pantallas()
	Flags.nuevo()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
