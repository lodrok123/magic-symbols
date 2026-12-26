extends "res://herramientas/prueba_laxe_rebote.gd"
## 12/12/2026 · LOS DESVÍOS DE LOS LUGARES ÚNICOS, JUGADOS (paso 4 de la integración de salas únicas). Cada uno sobre su lugar suelto (escenas/PruebaLugar*.tscn),
## uno por proceso (tras cargar un nivel queda viva la escena anterior):
##   -- raiz     La raíz que sangra: sin quemar el zarzal no se llega al cofre; el fuego lo consume y se llega.
##   -- foxo     El foxo del lobo: el cofre no se abre con los lobernos vivos; al vencerlos se pone la flag y se abre; se llega a él andando.
##   -- cortin   El cortín: el cofre no está hasta vencer al jabalí; se llega a él andando (la portilla).
##   -- muino    El muíño: sin abrir la compuerta no se cruza el río; una flecha de AGUA la abre (el fuego se apaga al cruzar el río), la rueda gira, el puente se tiende y se llega al cofre.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_desvios_lugares.gd -- raiz
## Acaba con «FALLOS: n».

var pz: Puzle3D = null
var inicio: Vector2i = Vector2i.ZERO
var pref: String = ""            ## prefijo de las piezas del lugar (en el bosque el generador les pone `catN_`)
var base_flag: String = ""       ## p. ej. `lugarfoxolobo.lugar` o `bosqueproto02.cat4.lugar`


func _escenario() -> void:
	Partida.carpeta = CARPETA
	Flags.nuevo()
	Estado.nuevo()
	var a: PackedStringArray = OS.get_cmdline_user_args()
	suelto = not a.has("bosque")           # `-- foxo bosque`: el desvío dentro del bosque que lo lleva (13/12)
	var cual: String = a[0] if a.size() > 0 else "raiz"
	var mapas: Dictionary = {"raiz": "LugarRaizSangra", "foxo": "LugarFoxoLobo", "cortin": "LugarCortin", "muino": "LugarMuinoRibera"}
	if not suelto:
		mapas = {"raiz": "BosqueProto01", "foxo": "BosqueProto02", "cortin": "BosqueProto01", "muino": "BosqueProto02"}
	if not mapas.has(cual):
		_ok("desvío conocido (raiz, foxo, cortin, muino)", false, cual)
		return
	await _cargar_nivel(String(mapas[cual]))
	if maqueta == null or jugador == null:
		return
	pz = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("%s: la escena está montada" % cual, pz != null)
	if pz == null:
		return
	await avanzar_s(1.0)
	inicio = celda_jugador()
	# La pieza que solo tiene ese lugar da el prefijo de las suyas.
	var unica: Dictionary = {"raiz": ["zarza", "seto"], "foxo": ["vg", "vigia"], "cortin": ["jabali", "verraco"], "muino": ["compuerta", "compuerta"]}
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == String(unica[cual][1]) and (t[1] == String(unica[cual][0]) or t[1].ends_with("_" + String(unica[cual][0]))) and (cual != "foxo" or String(l).contains("sale=no")):
			pref = t[1].substr(0, t[1].length() - String(unica[cual][0]).length())
	if not suelto and cual == "muino":
		pref = "cat2_"                       # 20/12: en el Bosque 02 el muíño ya no tiene compuerta (ver `_muino_seco`): el prefijo no se puede sacar de ella
	base_flag = (String(mapas[cual]).to_lower() + ".lugar") if suelto else ("%s.%s.lugar" % [String(mapas[cual]).to_lower(), pref.trim_suffix("_")])
	print("      piezas con prefijo «%s», flags en «%s», entrada %s" % [pref, base_flag, str(inicio)])
	jugador.set("vida", 9999.0)
	match cual:
		"raiz": await _raiz()
		"foxo": await _foxo()
		"cortin": await _cortin()
		"muino":
			if suelto:
				await _muino()
			else:
				await _muino_seco()
	_borrar_carpeta()


## ¿Se llega andando a alguna casilla pegada a `c`?
func _se_llega_junto_a(c: Vector2i) -> bool:
	var b: Dictionary = _bfs(inicio)
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if b.has(c + d):
			return true
	return false


func _pinta(titulo: String) -> void:
	# El plano con lo que se pisa desde la entrada (o) y lo que no (x), para leer un fallo sin abrir el juego.
	var b: Dictionary = _bfs(inicio)
	print("      ", titulo)
	for y in range(int(_m["alto"])):
		var s: String = ""
		for x in range(int(_m["ancho"])):
			var l: String = String(_m["filas"][y])[x]
			s += "o" if b.has(Vector2i(x, y)) else ("#" if l == "#" else ("x" if l != " " else " "))
		print("      ", s)


func _casilla(id: String, tipo: String) -> Vector2i:
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1] == pref + id and t[2] == tipo:
			return Vector2i(t[3].to_int(), t[4].to_int())
	return Vector2i(-1, -1)


func _id_de(fin: String) -> String:
	return pref + fin


## Como `_se_llega_junto_a`, pero sin pisar las casillas `vetadas`.
func _se_llega_sin(c: Vector2i, vetadas: Dictionary) -> bool:
	var visto: Dictionary = {inicio: true}
	var cola: Array = [inicio]
	var k: int = 0
	while k < cola.size():
		var q: Vector2i = cola[k]
		k += 1
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = q + d
			if v == c:
				return true
			if visto.has(v) or vetadas.has(v) or v.x < 1 or v.y < 1 or v.x >= int(_m["ancho"]) - 1 or v.y >= int(_m["alto"]) - 1 or not _pisable(v):
				continue
			visto[v] = true
			cola.append(v)
	return false


func _raiz() -> void:
	var zarza: Vector2i = _casilla("zarza", "seto")
	var cofre: Vector2i = _casilla("cofre", "cofre")
	_ok("raiz: están el zarzal y el cofre", zarza.x >= 0 and cofre.x >= 0, "%s %s" % [str(zarza), str(cofre)])
	var antes: bool = _se_llega_junto_a(cofre)
	_ok("raiz: sin quemar el zarzal no se llega al cofre", not antes)
	if antes:
		_pinta("se pisa desde la entrada:")
	var n_z: Node = pz.nodo(_id_de("zarza"))
	colocar_jugador(zarza + Vector2i(0, 2))
	jugador.tinta.actual = jugador.tinta.maxima
	Repertoire.unlock_sigil("flecha")
	_ok("raiz: sale el fuego", lanzar_a_celda("fuego", ["flecha"], zarza, zarza + Vector2i(0, 2)))
	await avanzar_s(12.0)
	_ok("raiz: el fuego consume el zarzal", not is_instance_valid(n_z) or bool(n_z.get("consumido")) or _pisable(zarza), "sigue ahí")
	var luego: bool = _se_llega_junto_a(cofre)
	_ok("raiz: quemado, se llega al cofre", luego)
	if not luego:
		_pinta("se pisa tras quemarlo:")
	var n_c: Node = pz.nodo(_id_de("cofre"))
	_ok("raiz: el cofre se abre", n_c != null and bool(n_c.call("abrir")))


func _enemigos(n: Node) -> Array:
	var r: Array = []
	if n is Combate3D and n != jugador:
		r.append(n)
	for h in n.get_children():
		r.append_array(_enemigos(h))
	return r


func _foxo() -> void:
	var cofre: Vector2i = _casilla("cofre", "cofre")
	var n_c: Node = pz.nodo(_id_de("cofre"))
	_ok("foxo: está el cofre", cofre.x >= 0 and n_c != null, str(cofre))
	if n_c == null:
		return
	var vivos: Array = []
	for g in _enemigos(root):
		var cg: Vector2i = Terreno3D.celda_de((g as Node3D).global_position)
		if absi(cg.x - cofre.x) <= 6 and cg.y - cofre.y >= 0 and cg.y - cofre.y <= 8:
			vivos.append(g)           # en el bosque hay más enemigos: solo los del embudo
	_ok("foxo: hay tres lobernos", vivos.size() == 3, "hay %d" % vivos.size())
	_ok("foxo: con los lobernos vivos el cofre está cerrado", bool(n_c.get("es_cerrado")) and not bool(n_c.call("abrir")), "cerrado %s" % str(n_c.get("es_cerrado")))
	var llega: bool = _se_llega_junto_a(cofre)
	_ok("foxo: se llega andando hasta el cofre", llega)
	if not llega and suelto:
		_pinta("se pisa desde la entrada:")
	# ¿Bordeando el foso o cruzándolo? El foso son las 3 x 2 casillas de delante del cofre.
	var foso: Dictionary = {}
	var pisa_foso: int = 0
	for dx in [-1, 0, 1]:
		for dy in [1, 2]:
			foso[cofre + Vector2i(dx, dy)] = true
			if _pisable(cofre + Vector2i(dx, dy)):
				pisa_foso += 1
	_ok("foxo: al cofre se llega BORDEANDO el foso (sin pisarlo)", _se_llega_sin(cofre, foso), "casillas del foso que se pisan: %d de 6" % pisa_foso)
	# No salen al encuentro: tras unos segundos siguen en su sitio (lejos de la entrada).
	await avanzar_s(3.0)
	for g in vivos:
		if is_instance_valid(g):
			(g as Combate3D).receive_damage((g as Combate3D).health + 100.0)
	await avanzar_s(4.0)
	_ok("foxo: al vencerlos se pone la flag", Flags.i().tiene(base_flag + ".limpio"))
	_ok("foxo: y el cofre se abre", bool(n_c.call("abrir")) or bool(n_c.get("es_abierto")))


func _cortin() -> void:
	var cofre: Vector2i = _casilla("cofre", "cofre")
	var n_c: Node = pz.nodo(_id_de("cofre"))
	var n_j: Node = pz.nodo(_id_de("jabali"))
	_ok("cortin: están el cofre y el jabalí", n_c != null and n_j != null and cofre.x >= 0, str(cofre))
	if n_c == null or n_j == null:
		return
	_ok("cortin: el cofre no está hasta vencer al jabalí", bool(n_c.get("es_oculto")))
	var llega: bool = _se_llega_junto_a(cofre)
	_ok("cortin: se entra andando al cerco, hasta el cofre", llega)
	if not llega:
		_pinta("se pisa desde la entrada:")
	var jab: Vector2i = _casilla("jabali", "verraco")
	_ok("cortin: se llega andando hasta el jabalí", _bfs(inicio).has(jab) or _se_llega_junto_a(jab), str(jab))
	if n_j.has_method("recibir"):
		n_j.call("recibir", float(n_j.get("vida")) + 1000.0)
	else:
		for g in _enemigos(root):
			(g as Combate3D).receive_damage((g as Combate3D).health + 1000.0)
	await avanzar_s(5.0)
	_ok("cortin: al vencerlo se pone la flag", Flags.i().tiene(base_flag + ".limpio"), "clase del jabalí: %s" % str(n_j.get_class()))
	_ok("cortin: y aparece el cofre", not bool(n_c.get("es_oculto")))
	_ok("cortin: el cofre se abre", bool(n_c.call("abrir")))


## 20/12/2026 (DECISIONES_VIGENTES §1: hasta el Canouro solo se juega con fuego): el muíño del Bosque 02 de la ruta ya no lleva compuerta, rueda ni puente (sin agua no había forma de
## pasar el río): el cofre queda detrás de un vado de piedras. El muíño CON agua sigue en su lugar suelto (`-- muino`, sin `bosque`) para cuando haya agua.
func _muino_seco() -> void:
	var cofre: Vector2i = _casilla("cofre", "cofre")
	_ok("muino (Bosque 02): ya no hay compuerta, rueda ni puente de agua", pz.nodo(_id_de("compuerta")) == null and pz.nodo(_id_de("molino")) == null and pz.nodo(_id_de("puente")) == null)
	_ok("muino (Bosque 02): el cofre está y se llega a él andando por el vado", cofre.x >= 0 and _se_llega_junto_a(cofre), str(cofre))
	var n_c: Node = pz.nodo(_id_de("cofre"))
	_ok("muino (Bosque 02): el cofre se abre", n_c != null and bool(n_c.call("abrir")))


func _muino() -> void:
	var cofre: Vector2i = _casilla("cofre", "cofre")
	var comp: Vector2i = _casilla("compuerta", "compuerta")
	var n_comp: Node = pz.nodo(_id_de("compuerta"))
	var n_mol: Node = pz.nodo(_id_de("molino"))
	var n_pte: Node = pz.nodo(_id_de("puente"))
	_ok("muino: están la compuerta, el molino, el puente y el cofre", n_comp != null and n_mol != null and n_pte != null and cofre.x >= 0)
	if n_comp == null or n_mol == null or n_pte == null:
		return
	if OS.get_cmdline_user_args().has("traza"):
		# `-- muino traza`: el canal en reposo, cada 2 s: ¿gira la rueda sola? y la profundidad del agua en la fila del canal y en las dos de al lado.
		for k in range(16):
			var s: String = ""
			for dy in [0, 1, 2, 3]:
				for x in range(comp.x - 4, comp.x + 5):
					s += "%.2f " % Terreno3D.agua_sim.profundidad_casilla(Vector2i(x, comp.y + dy))
				s += "| "
			print("      t=%2d rueda %s puente %s · %s" % [k * 2, str(n_mol.get("activo")), str(n_pte.get("tendido")), s])
			await avanzar_s(2.0)
	await avanzar_s(6.0)
	_ok("muino: de entrada la compuerta está cerrada, la rueda parada y el puente sin tender", not bool(n_comp.get("abierta")) and not bool(n_mol.get("activo")) and not bool(n_pte.get("tendido")),
		"compuerta %s · rueda %s · puente %s" % [str(n_comp.get("abierta")), str(n_mol.get("activo")), str(n_pte.get("tendido"))])
	var antes: bool = _se_llega_junto_a(cofre)
	_ok("muino: sin abrir la compuerta no se cruza el río", not antes)
	if antes:
		_pinta("se pisa desde la entrada:")
	# Desde esta orilla: en la columna de la compuerta, la casilla pisable más al norte.
	var b: Dictionary = _bfs(inicio)
	var desde: Vector2i = Vector2i(-1, -1)
	for y in range(comp.y + 1, int(_m["alto"])):
		if b.has(Vector2i(comp.x, y)):
			desde = Vector2i(comp.x, y)
			break
	_ok("muino: hay desde dónde tirar a la compuerta en esta orilla", desde.x >= 0, str(desde))
	if desde.x < 0:
		return
	colocar_jugador(desde)
	jugador.tinta.actual = jugador.tinta.maxima
	Repertoire.unlock_sigil("flecha")
	_ok("muino: se tira desde el espigón, a tres casillas de la compuerta", desde.y - comp.y == 3, str(desde))
	_ok("muino: sale la flecha de agua", lanzar_a_celda("agua", ["flecha", "flecha"], comp, desde))      # medido 12/12: a 3 casillas una flecha sola no llega; con dos, sí
	await avanzar_s(3.0)
	_ok("muino: agua + dos flechas desde el espigón abre la compuerta (a %d casillas)" % (desde.y - comp.y), bool(n_comp.get("abierta")))
	if not bool(n_comp.get("abierta")):
		for nf in range(2, 6):
			colocar_jugador(desde)
			jugador.tinta.actual = jugador.tinta.maxima
			var gl: Array = []
			for _k in range(nf):
				gl.append("flecha")
			var s2: bool = lanzar_a_celda("agua", gl, comp, desde)
			await avanzar_s(3.0)
			print("      con %d flechas desde %s: salió %s · abierta %s" % [nf, str(desde), str(s2), str(n_comp.get("abierta"))])
			if bool(n_comp.get("abierta")):
				break
	if not bool(n_comp.get("abierta")):
		# Diagnóstico: ¿desde dónde sí? (teletransportada, aunque no se pise)
		for d in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(1, 4), Vector2i(-1, 4), Vector2i(0, 5), Vector2i(1, 0), Vector2i(-1, 0)]:
			colocar_jugador(comp + d)
			jugador.tinta.actual = jugador.tinta.maxima
			var s: bool = lanzar_a_celda("agua", ["flecha"], comp, comp + d)
			await avanzar_s(3.0)
			print("      desde %s (letra «%s»): salió %s · abierta %s" % [str(d), String(_m["filas"][comp.y + d.y])[comp.x + d.x], str(s), str(n_comp.get("abierta"))])
			if bool(n_comp.get("abierta")):
				break
	var t: float = 0.0
	while t < 40.0 and not bool(n_pte.get("tendido")):
		await avanzar_s(1.0)
		t += 1.0
	_ok("muino: la rueda gira", bool(n_mol.get("activo")), "a los %d s" % int(t))
	_ok("muino: el puente se tiende", bool(n_pte.get("tendido")), "a los %d s" % int(t))
	await avanzar_s(1.0)
	var luego: bool = _se_llega_junto_a(cofre)
	_ok("muino: por el puente se llega al cofre", luego)
	if not luego:
		_pinta("se pisa con el puente tendido:")
	var n_c: Node = pz.nodo(_id_de("cofre"))
	_ok("muino: el cofre se abre", n_c != null and bool(n_c.call("abrir")))
	await avanzar_s(20.0)
	_ok("muino: medio minuto después la rueda sigue girando y el puente tendido", bool(n_mol.get("activo")) and bool(n_pte.get("tendido")))
