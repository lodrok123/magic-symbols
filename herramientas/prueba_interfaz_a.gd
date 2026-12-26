extends SceneTree
## REVISIÓN DE INTERFAZ, TANDA A (2/12/2026; plan en docs/propuesta_interfaz_2026-12-02/). Sin ventana:
##   godot --headless --path . --script res://herramientas/prueba_interfaz_a.gd
## 1 cinco pestañas, ninguna «Próximamente»;  2 solo se ven los huecos de la capacidad;  3 filtros (F) y orden (R);  4 punto de «nuevo» (hueco y pestaña)
## que se quita al elegir;  5 plaquita «Q» sobre el consumible equipado;  6 «Usos conocidos» sin «próximamente» y con las recetas conocidas;
## 7 la síntesis tira del cofre mágico (y lo gasta) y deshace bien si no cabe;  8 el pie de controles común.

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


## Los ids de las pilas del zurrón, en orden.
func _zurron(m: MenuPestanas) -> Array:
	var r: Array = []
	for i in range(m.pilas().size()):
		if m.zona(i) == "zurron":
			r.append(String(m.pilas()[i][0]))
	return r


func _probar() -> void:
	Estado.nuevo()
	Flags.nuevo()
	var e: Estado = Estado.i()
	e.agregar("pocion", 2)
	e.agregar("baya", 3)
	e.agregar("seta", 1)
	var m := MenuPestanas.new()
	root.add_child(m)
	await process_frame

	# 1 · pestañas
	var ids: PackedStringArray = []
	for p in MenuPestanas.PESTANAS:
		ids.append(String(p["id"]))
	_ok("1 la bolsa y las cinco páginas del libro (2/12, tanda 3), en este orden", ids == PackedStringArray(["inventario", "misiones", "mapa", "bestiario", "vestuario", "estadisticas"]), str(ids))
	_ok("1 la última se llama «Diario»", String(MenuPestanas.PESTANAS[MenuPestanas.INDICE_ESTADISTICAS]["nombre"]) == "Diario")
	var con_prox: bool = false
	for p in MenuPestanas.PESTANAS:
		con_prox = con_prox or (p as Dictionary).has("prox")
	_ok("1 ninguna lleva texto de «Próximamente»", not con_prox)

	# 2 · huecos visibles
	m.abrir()
	await process_frame
	var visibles: int = 0
	for h in m._huecos:
		if (h as Control).visible:
			visibles += 1
	# 2/12 (tanda 2, la bolsa): el zurrón enseña la capacidad menos lo que ocupa el bolsillo (la poción, 1 hueco).
	_ok("2 se ven tantos huecos del zurrón como la capacidad menos el bolsillo", visibles == e.capacidad - MenuPestanas.huecos_bolsillo(e), "%d / %d" % [visibles, e.capacidad])

	# 3 · filtros y orden (2/12, tanda 2: filtran y ordenan el ZURRÓN; la poción está en el bolsillo)
	_ok("3 empieza en «Todo» con las tres pilas (poción en el bolsillo, bayas y seta en el zurrón)", m.filtro_id() == "todo" and m.pilas().size() == 3 and _zurron(m).size() == 2, str(m.pilas()))
	_tecla(m, KEY_F)
	_ok("3 F pasa a «Materiales»: bayas y seta", m.filtro_id() == "componentes" and _zurron(m).size() == 2, str(_zurron(m)))
	_tecla(m, KEY_F)
	_ok("3 F otra vez: «Frascos», vacío (la poción va en el bolsillo, que sigue a la vista)", m.filtro_id() == "pociones" and _zurron(m).is_empty() and m.pilas().size() == 1, str(m.pilas()))
	var c: Dictionary = m.cuentas_filtro()
	_ok("3 las cuentas de cada filtro (solo el zurrón)", int(c["todo"]) == 2 and int(c["pociones"]) == 0 and int(c["componentes"]) == 2, str(c))
	m.cambiar_filtro(0)
	_tecla(m, KEY_R)
	_ok("3 R cambia el orden a «nombre»", m.orden_id() == "nombre")
	var nombres: Array = []
	for id in _zurron(m):
		nombres.append(Objetos.nombre(String(id)))
	var ordenados: Array = nombres.duplicate()
	ordenados.sort()
	_ok("3 y las pilas del zurrón salen por nombre", nombres == ordenados, str(nombres))
	_tecla(m, KEY_R)
	_ok("3 R otra vez: «cantidad», la pila mayor primero", m.orden_id() == "cantidad" and _zurron(m)[0] == "baya", str(_zurron(m)))
	_tecla(m, KEY_R)
	_ok("3 R muestra las adquisiciones recientes",m.orden_id()=="recientes")
	e.agregar("seta",1)
	_ok("3 recoger otra unidad mueve la pila al principio",_zurron(m)[0]=="seta")
	_tecla(m,KEY_R)
	_ok("3 favoritos",m.orden_id()=="favoritos")
	_tecla(m,KEY_R)
	_ok("3 más usados",m.orden_id()=="usados")
	_tecla(m,KEY_R)
	_ok("3 y R vuelve a «tipo»", m.orden_id() == "tipo")
	_ok("3 la capacidad sigue visible",m._pie_huecos.text.contains("3 / 12"),m._pie_huecos.text)

	# 4 · nuevo
	_ok("4 lo que ya llevabas al montar no es nuevo", not m.es_nuevo("baya") and not m.hay_nuevo())
	e.agregar("flor_silvestre" if Objetos.existe("flor_silvestre") else "helecho", 1)
	await process_frame
	var id_nuevo: String = "flor_silvestre" if Objetos.existe("flor_silvestre") else "helecho"
	var i_nuevo: int = -1
	for i in range(m.pilas().size()):
		if String(m.pilas()[i][0]) == id_nuevo:
			i_nuevo = i
	_ok("4 lo que llega es nuevo y su hueco lleva el punto", i_nuevo >= 0 and m.es_nuevo(id_nuevo) and m.hueco(i_nuevo).nuevo and m.hay_nuevo(), id_nuevo)
	m._elegir(i_nuevo)
	_ok("4 elegirlo le quita el punto (y a la pestaña)", not m.es_nuevo(id_nuevo) and not m.hueco(i_nuevo).nuevo and not m.hay_nuevo())

	# 5 · plaquita Q
	var i_poc: int = -1
	for i in range(m.pilas().size()):
		if String(m.pilas()[i][0]) == "pocion":
			i_poc = i
	m._elegir(i_poc)
	m.accion()
	await process_frame
	_ok("5 al equipar la poción su hueco lleva «Q»", i_poc >= 0 and m.hueco(i_poc).marca == "Q", m.hueco(i_poc).marca if i_poc >= 0 else "")
	var otras_con_q: int = 0
	for h in m._todos_huecos():
		if (h as BolsaUI.Hueco).marca != "" and (h as BolsaUI.Hueco).id != "pocion":
			otras_con_q += 1
	_ok("5 ningún otro hueco la lleva", otras_con_q == 0)

	# 6 · usos conocidos
	var usos: Array = MenuPestanas.usos_de("baya")
	var promete: bool = false
	for u in usos:
		promete = promete or String(u).to_lower().contains("próximamente")
	_ok("6 «Usos conocidos» de las bayas ya no promete «próximamente»", not promete, str(usos))
	_ok("6 y dice en qué receta conocida entran (Poción de vida)", str(usos).contains(Sintesis.nombre_receta("pocion")), str(usos))
	_ok("6 una receta sin descubrir no sale (Antídoto, «al tener los ingredientes»)", not Sintesis.recetas_que_usan("baya").has("antidoto") or Partida.recetas_conocidas.has("antidoto"), str(Sintesis.recetas_que_usan("baya")))
	m.cerrar()

	# 7 · síntesis desde el cofre
	Estado.nuevo()
	e = Estado.i()
	e.almacen = {"baya": 9}
	var sug: Dictionary = Sintesis.sugerir("pocion")
	_ok("7 «Rellenar» encuentra las bayas del cofre con la mochila vacía", int(sug.get("baya", 0)) > 0, str(sug))
	var p: Dictionary = Sintesis.puede("pocion", sug, "hoguera")
	_ok("7 y se puede hacer", bool(p["ok"]), str(p))
	var gastadas: int = int(sug.get("baya", 0))
	_ok("7 hacer la poción", Sintesis.hacer("pocion", sug, "hoguera"))
	_ok("7 gasta del cofre y da la poción", e.en_almacen("baya") == 9 - gastadas and e.cuenta("pocion") == 1, "cofre %d · pociones %d" % [e.en_almacen("baya"), e.cuenta("pocion")])
	e.agregar("baya", 1)
	var antes_cofre: int = e.en_almacen("baya")
	var eleccion: Dictionary = {"baya": gastadas}
	Sintesis.hacer("pocion", eleccion, "hoguera")
	_ok("7 gasta primero de la mochila y lo que falta del cofre", e.cuenta("baya") == 0 and e.en_almacen("baya") == antes_cofre - (gastadas - 1), "mochila %d · cofre %d" % [e.cuenta("baya"), e.en_almacen("baya")])
	Sintesis.USA_ALMACEN = false
	_ok("7 con USA_ALMACEN = false el cofre no cuenta", Sintesis.disponible("baya") == e.cuenta("baya"))
	Sintesis.USA_ALMACEN = true
	# Sin sitio en la mochila: no se pierde nada, tampoco del cofre.
	Estado.nuevo()
	e = Estado.i()
	e.almacen = {"baya": 9}
	e.capacidad = 1                                   # una mochila de un hueco, lleno de setas
	e.agregar("seta", Objetos.pila("seta"))
	var lleno: bool = e.sitio_para("pocion") == 0
	if lleno:
		var sug2: Dictionary = Sintesis.sugerir("pocion")
		var cofre0: int = e.en_almacen("baya")
		_ok("7 sin sitio no se hace", not Sintesis.hacer("pocion", sug2, "hoguera"))
		_ok("7 y el cofre queda como estaba", e.en_almacen("baya") == cofre0, "%d → %d" % [cofre0, e.en_almacen("baya")])
	else:
		print("AVISO 7 no se pudo llenar la mochila con la tabla de objetos de ahora: se salta el caso «sin sitio»")

	# 8 · pie común
	_ok("8 el pie común", TemaInterfaz.pie([["Esc", "cerrar"], ["Enter", "usar"]]) == "[Esc] cerrar   [Enter] usar")
	_ok("8 el pie ofrece sacar el consumible del bolsillo",m.pista().contains("[F] Filtrar") and m.pista().contains("[R] Ordenar") and m.pista().contains("[X] Sacar"),m.pista())

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
