extends SceneTree
## PRUEBA de la CAPA DEL VESTIDO en la herramienta (11/12/2026; Pablo: «Sí, sigue», tarjeta «Generador: ver y retocar el vestido (atrezo y antorchas) desde la
## herramienta»). Sin ventana: instancia la herramienta como la abre GENERADOR_MAPAS.cmd, abre CuevaTerrafinaGen01 y la maneja llamando a sus funciones y
## controles (los que toca una persona). NO escribe nada en el proyecto (no exporta).
##   godot --headless --path . --script res://herramientas/prueba_generador_vestido_ui.gd
## 1 · «Ver ▸ Vestido» sale con un mapa vestido y no con uno sin vestido (Cueva_Terrafina); sin la capa, un clic elige la sala como siempre;
## 2 · encendida, un clic en una casilla con vestido elige su vestido: inspector con sus piezas, acciones (las mismas en el menú), ficha con «vestido:»;
## 3 · quitar una pieza, deshacer y rehacer; «Quitar el vestido de esta casilla»; «Volver a poner»;
## 4 · mover (arrastre): sus piezas van a otra casilla, la selección las sigue; mover a una pared se rechaza con motivo y no deja nada pedido;
## 5 · «No vestir esta casilla» y vuelta; «Volver a automático»; la lista de lo puesto a mano del nivel; «Borrar retoques» limpia el vestido;
## 6 · el .txt que saldría lleva los retoques, y releído da el mismo vestido.
## Sin ventana no se ve el dibujo de la capa (puntos, cruces, rayas): ver herramientas/captura_generador_vestido.gd.

const ESCENA: String = "res://herramientas/generador_mapas/GeneradorMapas.tscn"
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")

var _fallos: int = 0
var _hechas: int = 0
var _ui: Control = null


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	var t0: int = Time.get_ticks_msec()
	_ui = (load(ESCENA) as PackedScene).instantiate()
	root.add_child(_ui)
	await _frames(5)
	await _todo()
	print("%d comprobaciones en %d ms" % [_hechas, Time.get_ticks_msec() - t0])
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _ok(bien: bool, texto: String, info: String = "") -> void:
	_hechas += 1
	if bien:
		print("OK    " + texto)
	else:
		_fallos += 1
		print("FALLO " + texto + ("  " + info if info != "" else ""))


func _mapa() -> Dictionary:
	return _ui.get("_mapa")


func _par() -> Dictionary:
	return _ui.get("_par")


func _sel() -> Dictionary:
	return _ui.get("_sel")


func _asentar() -> void:
	await _frames(2)
	if bool(_ui.get("_sucio")):
		_ui.call("_regenerar")
	await _frames(1)


func _lineas_vestido() -> PackedStringArray:
	var r: PackedStringArray = PackedStringArray()
	for l in _mapa()["lineas"]:
		if String(l).begins_with("; atrezo ") or String(l).begins_with("; antorcha "):
			r.append(String(l))
	return r


func _ids_acciones() -> Array:
	return (_ui.call("acciones_de", _sel()) as Array).map(func(a: Dictionary) -> String: return String(a["id"]))


func _accion(id: String) -> Dictionary:
	for a in _ui.call("acciones_de", _sel()):
		if String(a["id"]) == id:
			return a
	return {}


## Una casilla con al menos `n` piezas de atrezo puestas (sin antorcha de pared) y sin objeto encima.
func _casilla_con_vestido(n: int, lejos_de: Vector2i = Vector2i(-99, -99)) -> Vector2i:
	var cuenta: Dictionary = {}
	for v in _mapa()["vestido"]:
		if not bool(v["quitado"]) and String(v["antorcha"]) == "":
			cuenta[v["c"]] = int(cuenta.get(v["c"], 0)) + 1
	var objs: Dictionary = {}
	for o in _mapa()["objetos"]:
		objs[o["c"]] = true
	for c in cuenta:
		if int(cuenta[c]) >= n and not objs.has(c) and (c as Vector2i).distance_to(lejos_de) > 6.0:
			return c
	return Vector2i(-1, -1)


func _suelo_libre(lejos_de: Vector2i) -> Vector2i:
	var filas: PackedStringArray = _mapa()["filas"]
	var ocup: Dictionary = {}
	for v in _mapa()["vestido"]:
		ocup[v["c"]] = true
	for o in _mapa()["objetos"]:
		ocup[o["c"]] = true
	for y in range(2, filas.size() - 2):
		for x in range(2, filas[y].length() - 2):
			var c := Vector2i(x, y)
			if filas[y][x] == "." and not ocup.has(c) and c.distance_to(lejos_de) > 4.0:
				return c
	return Vector2i(-1, -1)


func _todo() -> void:
	# 11/12: la capa se pone desde «Ver ▾» (menú de la barra de abajo), que solo ofrece «Vestido» con un mapa que lo lleva.
	var ver: MenuButton = _ui.get("_menu_ver")
	_ok(ver != null, "existe el menú «Ver» en la barra de abajo")
	# --- 1 ---
	_ok(bool(_ui.call("_abrir_mapa", "Cueva_Terrafina")), "abre Cueva_Terrafina (sin aspecto piloto)")
	await _asentar()
	_ok(not _menu_tiene(ver, "Vestido"), "1 · con un mapa sin vestido de cueva, «Ver» no ofrece «Vestido»")
	_ok(bool(_ui.call("_abrir_mapa", "CuevaTerrafinaGen01")), "abre CuevaTerrafinaGen01")
	await _asentar()
	_ok(_menu_tiene(ver, "Vestido") and not bool((_ui.get("_vista") as Control).get("ver_vestido")), "1 · con un mapa vestido, «Ver» ofrece «Vestido», sin marcar")
	var vest: Array = _mapa().get("vestido", [])
	_ok(vest.size() == _lineas_vestido().size() and vest.size() > 50, "1 · la herramienta tiene las %d piezas del vestido" % vest.size())
	var c: Vector2i = _casilla_con_vestido(2)
	_ok(c.x >= 0, "hay una casilla con dos o más piezas de atrezo: %s" % str(c))
	_ui.call("_al_clicar_sala", c)
	_ok(String(_sel().get("clase", "")) != "vestido", "1 · con la capa apagada, el clic en esa casilla NO elige el vestido (elige: %s)" % String(_sel().get("clase", "")))
	# --- 2 ---
	_marcar(ver, "Vestido")
	await _frames(1)
	_ok(bool((_ui.get("_vista") as Control).get("ver_vestido")), "2 · marcar «Ver ▸ Vestido» enciende la capa de la vista")
	_ui.call("_al_clicar_sala", c)
	_ok(String(_sel().get("clase", "")) == "vestido" and _sel()["c"] == c, "2 · con la capa encendida, el clic elige el vestido de la casilla")
	var ids: Array = _ids_acciones()
	_ok(ids.has("mover") and ids.has("quitar_vestido") and ids.has("sin_vestir"), "2 · acciones: mover, quitar el vestido, no vestir", str(ids))
	_ui.call("_llenar_menu_sala", -1)
	var menu: Array = (_ui.get("_acciones_menu") as Array).map(func(a: Dictionary) -> String: return String(a["id"]))
	_ok(menu == ids, "2 · el menú de clic derecho ofrece las mismas acciones", str(menu))
	var insp: Node = _ui.get("_insp")
	var textos: String = _textos(insp)
	_ok(textos.contains("PIEZAS DEL VESTIDO") and textos.contains("Quitar"), "2 · el inspector lista sus piezas con «Quitar»")
	var ficha: String = String(_ui.call("texto_ficha", _ui.call("describir_en", c)))
	_ok(ficha.contains("vestido: "), "2 · la ficha de la casilla dice su vestido", ficha.replace("\n", " | "))
	# --- 3 ---
	var en_c: Array = (_ui.call("_vestido_en", c) as Array)
	var id1: String = String(en_c[0]["id"])
	var antes: PackedStringArray = _lineas_vestido()
	_ui.call("_quitar_vestido", [id1])
	await _asentar()
	var tras: PackedStringArray = _lineas_vestido()
	_ok((_par().get("vestido_quitado", []) as Array).has(id1) and tras.size() == antes.size() - 1, "3 · quitar una pieza: va a `vestido_quitado` y su línea sale del mapa")
	_ok(String(_ui.call("_origen_sel", _sel())).begins_with("a mano"), "3 · el origen del vestido de la casilla pasa a «a mano»", String(_ui.call("_origen_sel", _sel())))
	_ui.call("_deshacer_paso")
	await _asentar()
	_ok(not _par().has("vestido_quitado") and _lineas_vestido() == antes, "3 · Deshacer lo devuelve")
	_ui.call("_rehacer_paso")
	await _asentar()
	_ok((_par().get("vestido_quitado", []) as Array).has(id1), "3 · Rehacer lo vuelve a quitar")
	_ui.call("_volver_a_poner_vestido", id1)
	await _asentar()
	_ok(not _par().has("vestido_quitado") and _lineas_vestido() == antes, "3 · «Volver a poner» la devuelve")
	(_accion("quitar_vestido")["hacer"] as Callable).call()
	await _asentar()
	var quitadas: int = (_ui.call("_vestido_en", c) as Array).filter(func(v: Dictionary) -> bool: return bool(v["quitado"])).size()
	_ok(quitadas == en_c.size() and _lineas_vestido().size() == antes.size() - en_c.size(), "3 · «Quitar el vestido de esta casilla» quita sus %d piezas" % en_c.size())
	_ok(bool(_accion("quitar_vestido").get("apagado", false)) and bool(_accion("mover").get("apagado", false)), "3 · sin nada puesto, «Quitar» y «Mover» salen apagados")
	_ui.call("_volver_vestido", c)
	await _asentar()
	_ok(_lineas_vestido() == antes and not _par().has("vestido_quitado"), "3 · «Volver a automático» de la casilla lo devuelve todo")
	# --- 4 ---
	var c2: Vector2i = _casilla_con_vestido(1, c)
	_ui.call("_al_clicar_sala", c2)
	var a_mover: int = (_ui.call("_vestido_movible", c2) as Array).size()
	var destino: Vector2i = _suelo_libre(c2)
	_ok(bool(_ui.call("_se_mueve", _sel())) and destino.x >= 0, "4 · el vestido elegido se puede arrastrar; destino libre %s" % str(destino))
	_ui.call("_al_soltar", destino)                       # (al clicar ya quedó agarrado: `_al_clicar_sala` lo agarra si se mueve)
	await _asentar()
	var ahora: Array = _ui.call("_vestido_en", destino)
	_ok(ahora.size() == a_mover and (_par().get("vestido_movido", {}) as Dictionary).size() == a_mover, "4 · arrastrar lleva sus %d piezas a %s (`vestido_movido`)" % [a_mover, str(destino)], "%d en destino" % ahora.size())
	_ok(String(_sel().get("clase", "")) == "vestido" and _sel()["c"] == destino, "4 · la selección sigue al vestido movido")
	var dist: int = 0
	for l in _lineas_vestido():
		dist += 0 if antes.has(l) else 1
	_ok(dist == a_mover and _lineas_vestido().size() == antes.size(), "4 · solo cambian las líneas de lo movido (%d)" % dist)
	# a una pared
	var filas: PackedStringArray = _mapa()["filas"]
	var pared := Vector2i(-1, -1)
	for y in range(filas.size()):
		if filas[y].find("#") >= 0:
			pared = Vector2i(filas[y].find("#"), y)
			break
	var pedido_antes: Dictionary = (_par().get("vestido_movido", {}) as Dictionary).duplicate()
	_ui.call("_mover_vestido", destino, pared)
	await _asentar()
	_ok(_par().get("vestido_movido", {}) == pedido_antes and (_ui.call("_vestido_en", destino) as Array).size() == a_mover, "4 · mover a una pared se rechaza y no cambia lo pedido")
	_ok((_ui.call("_sin_sitio") as Array).is_empty(), "4 · el rechazo no deja nada en «Retoques sin sitio»", str(_ui.call("_sin_sitio")))
	# devolver
	_ui.call("_mover_vestido", destino, c2)
	await _asentar()
	_ok(not _par().has("vestido_movido") and _lineas_vestido() == antes, "4 · llevarlo de vuelta a su casilla quita el retoque")
	# --- 5 ---
	_ui.call("_seleccionar", _ui.call("_sel_vestido", c))
	(_accion("sin_vestir")["hacer"] as Callable).call()
	await _asentar()
	_ok((_par().get("sin_vestir", []) as Array).has("%d,%d" % [c.x, c.y]) and _lineas_vestido().size() == antes.size() - en_c.size(), "5 · «No vestir esta casilla» la deja sin sus piezas")
	_ui.call("_seleccionar", _ui.call("_sel_vestido", c))
	_ok(String(_sel().get("clase", "")) == "vestido" and String(_accion("sin_vestir").get("texto", "")).begins_with("Volver a vestir"), "5 · la casilla sin vestir se sigue eligiendo y ofrece «Volver a vestir»")
	var a_mano: Array = (_ui.call("_filas_a_mano") as Array).filter(func(f: Dictionary) -> bool: return String(f["grupo"]) == "Vestido")
	_ok(a_mano.size() == 1 and String(a_mano[0]["texto"]).contains("sin vestir"), "5 · la lista de lo puesto a mano del nivel lo enseña", str(a_mano.map(func(f: Dictionary) -> String: return String(f["texto"]))))
	_ok(String(_ui.call("_texto_recuento")).contains("retoque del vestido"), "5 · el recuento de retoques lo cuenta", String(_ui.call("_texto_recuento")))
	# 6 · el texto
	var texto: String = Exportador.texto_mapa(_mapa())
	_ok(Exportador.parametros_de(texto).has("sin_vestir"), "6 · el .txt que saldría guarda `sin_vestir`")
	var m2: Dictionary = Exportador.generar_desde_texto(texto)
	var l2: PackedStringArray = PackedStringArray()
	for l in m2["lineas"]:
		if String(l).begins_with("; atrezo ") or String(l).begins_with("; antorcha "):
			l2.append(String(l))
	_ok(l2 == _lineas_vestido(), "6 · releído, sale el mismo vestido")
	(_accion("sin_vestir")["hacer"] as Callable).call()
	await _asentar()
	_ok(not _par().has("sin_vestir") and _lineas_vestido() == antes, "5 · «Volver a vestir» la devuelve")
	# Borrar retoques
	_ui.call("_quitar_vestido", [id1])
	await _asentar()
	_ui.call("_borrar_retoques")
	await _asentar()
	# (Borrar retoques quita también los retoques propios del mapa, los de su lote: el vestido de alrededor puede cambiar. Lo que se mira: no queda ninguno del vestido.)
	var quedan: int = (_mapa()["vestido"] as Array).filter(func(v: Dictionary) -> bool: return bool(v["quitado"]) or (v["de"] as Vector2i) != (v["c"] as Vector2i)).size()
	_ok(not _par().has("vestido_quitado") and not _par().has("vestido_movido") and not _par().has("sin_vestir") and quedan == 0, "5 · «Borrar retoques» limpia también el vestido")
	# Apagar la capa
	_ui.call("_seleccionar", _ui.call("_sel_vestido", c))
	_marcar(ver, "Vestido")
	await _frames(1)
	_ok(String(_sel().get("clase", "")) != "vestido", "1 · apagar la capa deja de tener elegido el vestido")


## ¿El menú (desplegado como lo haría una persona) tiene una entrada que empieza por `texto`?
func _menu_tiene(m: MenuButton, texto: String) -> bool:
	m.about_to_popup.emit()
	var pm: PopupMenu = m.get_popup()
	for i in pm.item_count:
		if pm.get_item_text(i).begins_with(texto):
			return true
	return false


## Pulsa la entrada del menú que empieza por `texto`.
func _marcar(m: MenuButton, texto: String) -> void:
	m.about_to_popup.emit()
	var pm: PopupMenu = m.get_popup()
	for i in pm.item_count:
		if pm.get_item_text(i).begins_with(texto):
			pm.id_pressed.emit(pm.get_item_id(i))
			return


func _textos(n: Node) -> String:
	var acc: PackedStringArray = PackedStringArray()
	_juntar(n, acc)
	return "\n".join(acc)


func _juntar(n: Node, acc: PackedStringArray) -> void:
	if n is Label:
		acc.append((n as Label).text)
	elif n is Button:
		acc.append((n as Button).text)
	for h in n.get_children():
		_juntar(h, acc)
