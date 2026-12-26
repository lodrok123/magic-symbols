extends SceneTree
## REVISIÓN DE INTERFAZ, TANDA 2 «LA BOLSA» (2/12/2026; plan en docs/propuesta_interfaz_2026-12-02/). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_interfaz_bolsa.gd
## 1 el bolsillo se llena solo con el primero de cada consumible (y no pasa de 4 hebillas);  2 R recorre solo el bolsillo;
## 3 el menú: hebillas, zurrón y cordel, en ese orden;  4 Enter sobre un frasco del zurrón lo cuelga y equipa (y «no puedes» con el bolsillo lleno); X lo saca;
## 5 la hebilla recuerda su consumible al acabarse;  6 el cordel: silueta, no ocupa hueco, «ya la usaste»;  7 guardar y cargar (y una partida de antes);
## 8 las flechas pasan del bolsillo al zurrón y al cordel.

var _fallos: int = 0


func _initialize() -> void:
	call_deferred("_probar")


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	if not bien:
		_fallos += 1
	print(("OK    " if bien else "FALLO ") + nombre + ("  " + info if info != "" else ""))


func _tecla(m: MenuPestanas, k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	m._input(ev)


## Sfx no repite el mismo sonido antes de `VEDA_MS`: se espera un poco antes de contar otro.
func _veda() -> void:
	await create_timer(maxf(0.25, float(Sfx.VEDA_MS + 40) / 1000.0), true, false, true).timeout


func _indice(m: MenuPestanas, id: String, zona: String) -> int:
	for i in range(m.pilas().size()):
		if String(m.pilas()[i][0]) == id and m.zona(i) == zona:
			return i
	return -1


func _probar() -> void:
	Estado.nuevo()
	Flags.nuevo()
	Sfx.REGISTRAR = true
	var e: Estado = Estado.i()

	# 1 · el bolsillo se llena solo
	for id in ["pocion", "tonico_tinta", "balsamo_protector", "infusion_brezo", "antidoto"]:
		e.agregar(id, 2)
	_ok("1 los cuatro primeros consumibles entran solos en las hebillas, en el orden en que llegan", e.bolsillo == ["pocion", "tonico_tinta", "balsamo_protector", "infusion_brezo"], str(e.bolsillo))
	_ok("1 el quinto no cabe y se queda en el zurrón", not e.en_bolsillo("antidoto"))
	e.quitar_de_bolsillo("tonico_tinta")
	e.agregar("tonico_tinta", 1)
	_ok("1 sacar uno del bolsillo y coger más NO lo vuelve a meter (ya lo habías visto: manda la jugadora)", not e.en_bolsillo("tonico_tinta"), str(e.bolsillo))
	_ok("1 poner_en_bolsillo lo cuelga en la hebilla libre", e.poner_en_bolsillo("tonico_tinta") and e.bolsillo[1] == "tonico_tinta", str(e.bolsillo))
	_ok("1 una seta no va al bolsillo", not e.poner_en_bolsillo("seta"))

	# 2 · R recorre solo el bolsillo
	var c := Consumibles.new()
	_ok("2 R recorre las hebillas en su orden, sin el antídoto del zurrón", c.disponibles() == ["pocion", "tonico_tinta", "balsamo_protector", "infusion_brezo"], str(c.disponibles()))
	var orden: Array = []
	c.equipar("pocion")
	for _i in range(4):
		orden.append(c.siguiente())
	_ok("2 y da la vuelta", orden == ["tonico_tinta", "balsamo_protector", "infusion_brezo", "pocion"], str(orden))

	# 3 · el menú
	e.agregar("baya", 3)
	e.agregar("seta", 1)
	var m := MenuPestanas.new()
	root.add_child(m)
	await process_frame
	m.abrir()
	await process_frame
	var zonas: Array = []
	for i in range(m.pilas().size()):
		if zonas.is_empty() or zonas.back() != m.zona(i):
			zonas.append(m.zona(i))
	_ok("3 las pilas van por zonas: bolsillo, luego zurrón (sin cordel: no hay objetos clave)", zonas == ["bolsillo", "zurron"], str(zonas))
	_ok("3 las cuatro hebillas, cada una con su consumible y su cifra", m._hebillas.size() == Estado.HEBILLAS and (m._hebillas[0] as BolsaUI.Hueco).id == "pocion" and (m._hebillas[0] as BolsaUI.Hueco).cantidad == 2)
	_ok("3 el equipado lleva «Q» en su hebilla", (m._hebillas[0] as BolsaUI.Hueco).marca == "Q")
	_ok("3 el antídoto está en el zurrón", _indice(m, "antidoto", "zurron") >= 0)
	var vis: int = 0
	for h in m._huecos:
		if (h as Control).visible:
			vis += 1
	_ok("3 el zurrón enseña la capacidad menos lo que ocupa el bolsillo", vis == e.capacidad - MenuPestanas.huecos_bolsillo(e), "%d = %d - %d" % [vis, e.capacidad, MenuPestanas.huecos_bolsillo(e)])

	# 4 · Enter y X
	Sfx.vaciar_registro()
	m._elegir(_indice(m, "antidoto", "zurron"))
	m.accion()
	_ok("4 Enter sobre el antídoto con el bolsillo lleno: «no puedes» y no entra", Sfx.veces("no_puedes_ui") == 1 and not e.en_bolsillo("antidoto"), str(Sfx.CONTEO))
	_ok("4 y el detalle dice por qué", String(m.detalle()["aviso"]).contains("lleno"), String(m.detalle()["aviso"]))
	_tecla(m,KEY_ESCAPE)
	_ok("4 cancelar conserva el bolsillo y la selección",m.abierta and not e.en_bolsillo("antidoto") and m.detalle().id=="antidoto")
	m.accion()
	m._elegir(_indice(m,"balsamo_protector","bolsillo"))
	m.accion()
	_ok("4 sustituir respeta la hebilla y devuelve el bálsamo al zurrón",e.bolsillo[2]=="antidoto" and _indice(m,"balsamo_protector","zurron")>=0)
	m._elegir(_indice(m,"balsamo_protector","zurron"))
	m.accion()
	m._elegir(_indice(m,"antidoto","bolsillo"))
	m.accion()
	m._elegir(_indice(m, "balsamo_protector", "bolsillo"))
	_ok("4 elegir otro borra el aviso", String(m.detalle()["aviso"]) == "")
	await _veda()
	Sfx.vaciar_registro()
	_tecla(m, KEY_X)
	await process_frame
	_ok("4 X saca el bálsamo del bolsillo (suena la tela) y vuelve al zurrón", not e.en_bolsillo("balsamo_protector") and Sfx.veces("bolsa") == 1 and _indice(m, "balsamo_protector", "zurron") >= 0, str(e.bolsillo))
	_ok("4 las unidades siguen en la mochila", e.cuenta("balsamo_protector") == 2)
	m._elegir(_indice(m, "antidoto", "zurron"))
	Sfx.vaciar_registro()
	m.accion()
	await process_frame
	_ok("4 ahora Enter sobre el antídoto lo cuelga en la hebilla libre…", e.bolsillo[2] == "antidoto", str(e.bolsillo))
	_ok("4 …lo equipa (suena «ui_equipar»)…", e.consumible_equipado == "antidoto" and Sfx.veces("ui_equipar") == 1, e.consumible_equipado)
	_ok("4 …y la elección lo sigue a su hebilla", m.zona(m.elegido()) == "bolsillo" and String(m.pilas()[m.elegido()][0]) == "antidoto", "%s %s" % [m.zona(m.elegido()), str(m.pilas()[m.elegido()])])
	m._elegir(_indice(m, "seta", "zurron"))
	await _veda()
	Sfx.vaciar_registro()
	_tecla(m, KEY_X)
	_ok("4 X fuera del bolsillo: «no puedes»", Sfx.veces("no_puedes_ui") == 1)

	# 5 · la hebilla recuerda
	e.quitar("tonico_tinta", e.cuenta("tonico_tinta"))
	await process_frame
	_ok("5 al acabarse el tónico, su hebilla lo recuerda, velada y sin cifra", (m._hebillas[1] as BolsaUI.Hueco).id == "tonico_tinta" and (m._hebillas[1] as BolsaUI.Hueco).cantidad == 0 \
		and (m._hebillas[1] as BolsaUI.Hueco).self_modulate.a < 1.0)
	_ok("5 y R ya no pasa por él", not c.disponibles().has("tonico_tinta"), str(c.disponibles()))
	e.agregar("tonico_tinta", 1)
	_ok("5 al conseguir más vuelve a su misma hebilla", e.bolsillo[1] == "tonico_tinta" and c.disponibles().has("tonico_tinta"))

	# 6 · el cordel
	_ok("6 la llave aún no está: su nudo existe pero en silueta, sin elegirse", (m._nudos[0] as Control).visible and (m._nudos[0] as BolsaUI.Hueco).indice == -1 \
		and (m._nudos[0] as BolsaUI.Hueco).tooltip_text == "Aún no lo tienes" and _indice(m, Objetos.cordel()[0], "cordel") == -1, (m._nudos[0] as BolsaUI.Hueco).id)
	var usados: int = e.huecos_usados()
	e.capacidad = usados                              # la mochila llena
	var llave: String = String(Objetos.cordel()[0])
	_ok("6 con la mochila llena una llave cabe igual", e.agregar(llave, 1) == 1)
	await process_frame
	_ok("6 y no ocupa hueco", e.huecos_usados() == usados, "%d → %d" % [usados, e.huecos_usados()])
	var i_ll: int = _indice(m, llave, "cordel")
	_ok("6 cuelga del cordel en color y se puede elegir", i_ll >= 0 and m.hueco(i_ll).self_modulate == Color.WHITE)
	m._elegir(i_ll)
	await _veda()
	Sfx.vaciar_registro()
	m.accion()
	_ok("6 Enter sobre la llave: «no puedes»", Sfx.veces("no_puedes_ui") == 1)
	_ok("6 el detalle dice que no ocupa hueco", m._detalle._pista.text.contains("no ocupa hueco"), m._detalle._pista.text)
	e.quitar(llave, 1)
	await process_frame
	_ok("6 gastada, sale velada como «ya la usaste», no como silueta", (m._nudos[0] as BolsaUI.Hueco).tooltip_text.contains("ya la usaste"), (m._nudos[0] as BolsaUI.Hueco).tooltip_text)

	# 8 · flechas entre zonas
	e.capacidad = Estado.CAPACIDAD_INICIAL
	e.agregar(llave, 1)
	await process_frame
	m.cambiar_filtro(0)
	m._elegir(0)
	m.mover(Vector2.DOWN)
	_ok("8 ↓ desde una hebilla baja al zurrón", m.zona(m.elegido()) == "zurron", m.zona(m.elegido()))
	for _k in range(4):
		m.mover(Vector2.DOWN)
	_ok("8 ↓ desde el zurrón baja al cordel", m.zona(m.elegido()) == "cordel", m.zona(m.elegido()))
	m.mover(Vector2.UP)
	_ok("8 ↑ vuelve al zurrón", m.zona(m.elegido()) == "zurron", m.zona(m.elegido()))
	for _k in range(4):
		m.mover(Vector2.UP)
	_ok("8 ↑ sube hasta el bolsillo", m.zona(m.elegido()) == "bolsillo", m.zona(m.elegido()))
	_ok("8 el aro va al hueco elegido, con su tamaño", m._anillo.size.is_equal_approx(m.hueco(m.elegido()).size) or m._tw_anillo != null)
	m.cerrar()

	# 7 · guardar y cargar
	var d: Dictionary = e.a_dic()
	var bolsillo: Array = e.bolsillo.duplicate()
	var e2 := Estado.new()
	e2.desde_dic(d)
	_ok("7 el bolsillo viaja con la partida (dentro de «bolsa»)", e2.bolsillo == bolsillo and (d["bolsa"] as Dictionary).has("bolsillo"), str(e2.bolsillo))
	_ok("7 y las llaves vistas", e2.claves_vistas.has(llave))
	var viejo: Dictionary = {"bolsa": {"oro": 3, "capacidad": 12, "items": {"pocion": 2, "infusion_brezo": 1, "seta": 4, "llave_goblin": 1}}, "consumible_equipado": "infusion_brezo"}
	var e3 := Estado.new()
	e3.desde_dic(viejo)
	_ok("7 una partida de antes llena el bolsillo con lo que llevaba (el equipado primero)", e3.bolsillo == ["infusion_brezo", "pocion", "", ""], str(e3.bolsillo))
	_ok("7 y apunta su llave en el cordel", e3.claves_vistas.has("llave_goblin"))

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
