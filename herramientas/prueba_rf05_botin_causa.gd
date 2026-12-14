extends SceneTree
## RF05 del plan de reactividad (docs/PLAN_REACTIVIDAD_2026-12-14.md): un solo resultado por pieza y causa.
## Controles del plan: fuego y hielo en la telaraña dan resultados excluyentes; viento y fuego en la colmena no dan dos premios; se repite con el orden
## invertido. Y el riesgo que señala el informe del RomFS (§6): un botín de dos productos con sitio para uno no puede dejar el primero duplicable.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_rf05_botin_causa.gd

const FUEGO := preload("res://nucleo/fire_rune.tres")
const HIELO := preload("res://nucleo/ice_rune.tres")
const VIENTO := preload("res://nucleo/wind_rune.tres")

var _fallos: int = 0
var _fx: Vfx3D = null
var _mundo: Node3D = null
var _fila: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _tela(retoques: Array = []) -> Reactivo3D:
	_fila += 1
	var r := Reactivo3D.new()
	var p := PackedStringArray()
	for t in retoques:
		p.append(String(t))
	r.papeles = p
	var c := Vector2i(0, _fila * 12)
	r.preparar("telarana", c, "", _fx, null)
	r.position = Vector3(0.0, 0.0, c.y * Terreno3D.casilla)
	_mundo.add_child(r)
	return r


func _colmena() -> Colmena3D:
	_fila += 1
	var col := Colmena3D.new()
	col.con_arbol = false                 # suelta: no necesita terreno para plantar su árbol
	col.celda = Vector2i(0, _fila * 12)   # sin `preparar`: pide la altura del terreno y aquí no hay mapa
	col.nivel = "rf05"
	col.position = Vector3(0.0, 0.0, _fila * 12 * Terreno3D.casilla)
	_mundo.add_child(col)
	return col


func _vivo(r: Variant) -> bool:
	return is_instance_valid(r) and not (r as Node).is_queued_for_deletion()


func _segundos(s: float) -> void:
	for i in range(int(s * 30.0)):
		await process_frame


func _hasta(fin: Callable, tope: float = 15.0) -> void:
	var n := 0
	while n < int(tope * 30.0) and not fin.call():
		await process_frame
		n += 1


## Vacía la bolsa y la deja con `libres` huecos (rellena con objetos de relleno distintos).
func _bolsa(libres: int) -> void:
	var e: Estado = Estado.i()
	for id in e.items.keys().duplicate():
		e.quitar(String(id), e.cuenta(String(id)))
	var relleno := ["carbon", "panal", "corteza", "resina", "baya", "seta", "helecho", "flor_luna", "huevo", "colmillo_goblin", "pocion", "frasco_vacio", "alga", "raiz", "piedra", "hierba"]
	var i := 0
	while e.huecos_usados() < e.capacidad - libres and i < relleno.size():
		e.agregar(relleno[i], 1)
		i += 1


func _initialize() -> void:
	await process_frame
	_fx = Vfx3D.new()
	root.add_child(_fx)
	_mundo = Node3D.new()
	root.add_child(_mundo)
	# Terreno mínimo (hierba lisa) para que la colmena sepa dónde cae el panal.
	var filas: Array[String] = []
	for y in range(140):
		filas.append("......")
	Terreno3D.mapa = filas
	Terreno3D.datos_propios = true

	# 1 · telaraña: el fuego la consume y no da nada.
	_bolsa(4)
	var a := _tela()
	a.on_spell_hit(FUEGO)
	await _hasta(func(): return not _vivo(a) or a.estado == Reactivo3D.EstadoObj.CONSUMIDO)
	var cogio_a: bool = _vivo(a) and a.recoger_helado()
	_ok("1 telaraña + fuego: se consume, no da seda y no se puede recoger", not cogio_a and Estado.i().cuenta("seda") == 0, "seda %d" % Estado.i().cuenta("seda"))

	# 2 · telaraña: el hielo la hiela; el fuego ya no la quema; se recoge una vez.
	var b := _tela()
	b.on_spell_hit(HIELO)
	_ok("2 telaraña + hielo: queda helada", b.helada)
	_ok("2 helada, el fuego ya no la prende", not b.can_burn())
	b.on_spell_hit(FUEGO)
	await _segundos(1.0)
	_ok("2 y un impacto de fuego no la consume", _vivo(b) and b.estado != Reactivo3D.EstadoObj.CONSUMIDO)
	var r1: bool = _vivo(b) and b.recoger_helado()
	var r2: bool = _vivo(b) and b.recoger_helado()
	_ok("2 recogerla da UNA seda, y la segunda recogida no da nada", r1 and not r2 and Estado.i().cuenta("seda") == 1, "seda %d" % Estado.i().cuenta("seda"))

	# 3 · orden invertido: primero fuego y luego hielo. Lo que salga, un solo resultado.
	_bolsa(4)
	var c3 := _tela()
	c3.on_spell_hit(FUEGO)
	await _segundos(0.5)
	c3.on_spell_hit(HIELO)
	await _segundos(6.0)
	var consumida: bool = not _vivo(c3) or c3.estado == Reactivo3D.EstadoObj.CONSUMIDO
	var cogida3: bool = _vivo(c3) and c3.recoger_helado()
	_ok("3 fuego y luego hielo: o se consume o se recoge, nunca las dos", not (consumida and cogida3) and Estado.i().cuenta("seda") <= 1,
		"consumida %s · recogida %s · seda %d" % [consumida, cogida3, Estado.i().cuenta("seda")])

	# 4 · lote de dos productos con sitio para uno: no entra nada y no se duplica al reintentar.
	_bolsa(1)
	var d := _tela()
	d.botin_helado = "seda:1,pluma:1"
	d.on_spell_hit(HIELO)
	var usados := Estado.i().huecos_usados()
	var i1: bool = d.recoger_helado()
	var i2: bool = d.recoger_helado()
	_ok("4 con un hueco libre el lote de dos NO entra y la bolsa queda como estaba", not i1 and not i2 and Estado.i().cuenta("seda") == 0 and Estado.i().cuenta("pluma") == 0 and Estado.i().huecos_usados() == usados,
		"seda %d · pluma %d · huecos %d→%d" % [Estado.i().cuenta("seda"), Estado.i().cuenta("pluma"), usados, Estado.i().huecos_usados()])
	_ok("4 la pieza sigue esperando entera", _vivo(d) and d.helada and not d.cogida)
	_bolsa(3)
	var i3: bool = d.recoger_helado()
	_ok("4 con sitio entra el lote completo, una vez", i3 and Estado.i().cuenta("seda") == 1 and Estado.i().cuenta("pluma") == 1, "seda %d · pluma %d" % [Estado.i().cuenta("seda"), Estado.i().cuenta("pluma")])

	# 5 · colmena: el viento da panal; el fuego después no da nada más.
	var e := _colmena()
	await process_frame
	e.on_spell_hit(VIENTO, Vector3.RIGHT)
	await _segundos(2.0)
	var panal_e: Array = e.soltado.duplicate()
	e.on_spell_hit(FUEGO)
	await _segundos(4.0)
	_ok("5 colmena + viento: cae el panal", e.estado == "vacia" and not panal_e.is_empty(), "%s %s" % [e.estado, str(panal_e)])
	_ok("5 y el fuego después no cambia lo soltado ni la hace arder", e.soltado == panal_e and e.estado == "vacia", e.estado)
	_ok("5 vacía, ya no reacciona a nada", not e.spell_reacts(FUEGO) and not e.spell_reacts(VIENTO))

	# 6 · orden invertido: el fuego la quema; el viento después no da panal.
	var f := _colmena()
	await process_frame
	f.on_spell_hit(FUEGO)
	await _segundos(1.0)
	f.on_spell_hit(VIENTO, Vector3.RIGHT)
	await _segundos(5.0)
	_ok("6 colmena + fuego: arde y no suelta panal, tampoco con viento después", f.soltado.is_empty() and f.estado in ["ardiendo", "quemada"], "%s %s" % [f.estado, str(f.soltado)])

	# 7 · recarga: las banderas se guardan, se cargan en una partida nueva y la colmena se vuelve a montar. No da un segundo premio por ninguna vía.
	var g := _colmena()
	g.name = "recarga_viento"
	await process_frame
	g.on_spell_hit(VIENTO, Vector3.RIGHT)
	await _segundos(1.0)
	var h := _colmena()
	h.name = "recarga_fuego"
	await process_frame
	h.on_spell_hit(FUEGO)
	await _segundos(1.0)
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(Flags.i().a_dic()))
	var celdas: Array = [g.celda, h.celda]
	g.queue_free()
	h.queue_free()
	await process_frame
	Flags.nuevo()
	Flags.i().desde_dic(guardado)
	var n := 0
	for nombre in ["recarga_viento", "recarga_fuego"]:
		var col := Colmena3D.new()
		col.con_arbol = false
		col.celda = celdas[n]
		col.nivel = "rf05"
		col.name = nombre
		col.position = Vector3(0.0, 0.0, celdas[n].y * Terreno3D.casilla)
		_mundo.add_child(col)
		await process_frame
		var antes_botin: int = _mundo.find_children("*", "BotinObjeto3D", true, false).size()
		col.on_spell_hit(VIENTO, Vector3.RIGHT)
		col.on_spell_hit(FUEGO)
		await _segundos(1.0)
		_ok("7 tras recargar, «%s» sigue vacía y no da nada con viento ni con fuego" % nombre,
			col.estado == "vacia" and col.soltado.is_empty() and _mundo.find_children("*", "BotinObjeto3D", true, false).size() == antes_botin, col.estado)
		n += 1

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
