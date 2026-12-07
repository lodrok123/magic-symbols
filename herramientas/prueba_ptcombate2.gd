extends "res://herramientas/escenario_base.gd"
## PtCombate2 (5/12/2026): el nivel de playtest de los siete encuentros nuevos (a → g), con el kit `demo` (fuego, agua y tierra).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_ptcombate2.gd
## A · MAPA (texto): las siete plantillas están estampadas en orden de cercanía ANDANDO al inicio (a → g); cada una con los enemigos de su plantilla (tipo y número) dentro de la zona de su vigía,
##     con su ventaja de escenario (R1) y con camino desde la entrada hasta su sala y hasta su cofre; el kit del nivel es `demo` y resuelve lo que pide cada plantilla.
## B · ESCENA: el nivel carga sin errores de script y cada pieza se monta (el vigía de cada sala ve a sus enemigos con el número de la plantilla; los de «otra página» llevan su coraza y su escudo).
## C · EL KIT DEMO VENCE a los enemigos de otra página, con hechizos reales (como `prueba_coraza_elemento.gd` y `escenario_verraco.gd`): la coraza de barro con tierra (el fuego no la rompe),
##     la costra de brasa con agua, la barda de piedra con tierra, el escudo con fuego; la debilidad del vigía (tierra más daño que fuego); el barril explota con fuego.
## Cada ventaja de escenario se comprueba como ELEMENTO USABLE solo donde hay una API clara (barril); las demás (setos, hierba alta, cajas, jarrones, columnas) se comprueban como presentes.

const RUTA_ESCENA: String = "res://escenas/PruebaPtCombate2.tscn"
const RUTA_MAPA: String = "res://mundo/datos_nivel/mapas/PtCombate2.txt"
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const ORDEN: Array[String] = ["carga_y_tirador", "escudos_en_la_hierba", "coraza_en_el_charco", "brasa_y_agua", "verraco_entre_columnas", "mojados_y_debiles", "manada_al_salto"]
## Enemigos que cuenta el vigía (Combate3D). El jabalí (`verraco`) no lo es.
const ENEMIGOS_VIGIA: Array[String] = ["limo", "golem", "chaman", "mouro", "gatopedro", "asesino", "goblin_escudo", "goblin_coraza", "loberno"]
## Cuántos Combate3D ve el vigía de cada plantilla al empezar (letras W y A incluidas).
const VISTOS: Dictionary = {"carga_y_tirador": 3, "escudos_en_la_hierba": 3, "coraza_en_el_charco": 2, "brasa_y_agua": 3, "verraco_entre_columnas": 1, "mojados_y_debiles": 3, "manada_al_salto": 3}
const VENTAJA_PIEZA: Array[String] = ["barril", "brasero", "jarron", "caja"]

## A cuántas casillas del blanco se dispara (como las pruebas de coraza y de escudo del juego: pegado; desde lejos la flecha sin gravedad no daba en los blancos quietos).
const DIST_TIRO: int = 1

var _filas: Array = []
var _piezas: Array = []                 ## [{id, tipo, x, y, texto}]
var _inicio: Vector2i = Vector2i.ZERO
var _paso: Dictionary = {}              ## casilla → pasos andando desde la entrada
var _inst: Dictionary = {}              ## id de plantilla → {prefijo, de: Rect2i, piezas: [..]}
var _z: Puzle3D = null


func _ids_de_plantilla(texto: String) -> Array:
	var ids: Array = []
	for l in texto.split("\n"):
		var t: PackedStringArray = String(l).strip_edges().split(" ", false)
		if t.size() >= 3 and t[0] == ";" and t[1] == "pieza":
			ids.append(t[2])
	return ids


# ---------------------------------------------------------------------------------------------------------------------
#  A · el mapa
# ---------------------------------------------------------------------------------------------------------------------

func _leer_mapa() -> bool:
	var txt: String = FileAccess.get_file_as_string(RUTA_MAPA)
	if txt == "":
		return false
	for l0 in txt.split("\n"):
		var l: String = String(l0).replace("\r", "")
		if l == "":
			continue
		if not l.begins_with(";"):
			_filas.append(l)
			continue
		var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza":
			_piezas.append({"id": t[1], "tipo": t[2], "x": int(t[3]), "y": int(t[4]), "texto": l})
			if t[2] == "entrada" and t[1] == "inicio":
				_inicio = Vector2i(int(t[3]), int(t[4]))
	# la anchura sobre el plano (como el buscador de crear_ptcombate2.gd)
	var h: int = _filas.size()
	var w: int = String(_filas[0]).length()
	_paso = {_inicio: 0}
	var cola: Array = [_inicio]
	var i0: int = 0
	while i0 < cola.size():
		var c: Vector2i = cola[i0]
		i0 += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or _paso.has(n):
				continue
			var ch: String = String(_filas[n.y])[n.x]
			if ch == "#" or ch == " " or ch == "~":
				continue
			_paso[n] = int(_paso[c]) + 1
			cola.append(n)
	return true


func _ch(c: Vector2i) -> String:
	if c.y < 0 or c.y >= _filas.size() or c.x < 0 or c.x >= String(_filas[c.y]).length():
		return "#"
	return String(_filas[c.y])[c.x]


func _de_rect(texto: String) -> Rect2i:
	var re: RegEx = RegEx.new()
	re.compile("de=(\\d+),(\\d+)\\.\\.(\\d+),(\\d+)")
	var m: RegExMatch = re.search(texto)
	if m == null:
		return Rect2i()
	return Rect2i(int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3)) - int(m.get_string(1)) + 1, int(m.get_string(4)) - int(m.get_string(2)) + 1)


func _prueba_mapa() -> void:
	print("--- A · el mapa")
	_ok("A0 existe el mapa y se lee", _leer_mapa())
	if _filas.is_empty():
		return
	Catalogo.recargar()
	var cat: Dictionary = Catalogo.todos()
	# Cada plantilla: su instancia = el prefijo catN_ cuyas piezas coinciden con las ids de la plantilla.
	var por_prefijo: Dictionary = {}
	for p in _piezas:
		var id: String = String(p["id"])
		if id.begins_with("cat") and id.contains("_"):
			var pre: String = id.substr(0, id.find("_"))
			if not por_prefijo.has(pre):
				por_prefijo[pre] = []
			(por_prefijo[pre] as Array).append(p)
	for cid in ORDEN:
		var texto: String = Catalogo.texto_de(cid)
		var esperadas: Array = _ids_de_plantilla(texto)
		esperadas.sort()
		var hallado: String = ""
		for pre in por_prefijo:
			var ids: Array = (por_prefijo[pre] as Array).map(func(p: Dictionary) -> String: return String(p["id"]).substr(String(pre).length() + 1))
			ids.sort()
			if ids == esperadas:
				hallado = pre
		_ok("A1 «%s» está estampada (piezas %s)" % [cid, str(esperadas)], hallado != "")
		if hallado == "":
			continue
		var piezas: Array = por_prefijo[hallado]
		var de: Rect2i = Rect2i()
		for p in piezas:
			if p["tipo"] == "vigia":
				de = _de_rect(String(p["texto"]))
		_inst[cid] = {"prefijo": hallado, "de": de, "piezas": piezas}
		# Enemigos: letras W/A dentro de la zona del vigía + piezas enemigas con su prefijo.
		var letras: int = 0
		for y in range(de.position.y, de.end.y):
			for x in range(de.position.x, de.end.x):
				if _ch(Vector2i(x, y)) in ["W", "A"]:
					letras += 1
		var piezas_enem: int = piezas.filter(func(p: Dictionary) -> bool: return ENEMIGOS_VIGIA.has(String(p["tipo"]))).size()
		var vistos_esp: int = int(VISTOS[cid])
		_ok("A2 «%s»: %d enemigos que cuenta su vigía (%d de letra + %d de pieza)" % [cid, vistos_esp, letras, piezas_enem], letras + piezas_enem == vistos_esp, "salen %d + %d" % [letras, piezas_enem])
		# Los de la plantilla (texto) y los del mapa coinciden en tipo: las piezas enemigas estampadas = las del texto.
		var en_texto: Array = []
		for l in texto.split("\n"):
			var t: PackedStringArray = String(l).strip_edges().split(" ", false)
			if t.size() >= 4 and t[0] == ";" and t[1] == "pieza" and (ENEMIGOS_VIGIA.has(t[3]) or t[3] == "verraco"):
				en_texto.append(t[3])
		var en_mapa: Array = piezas.filter(func(p: Dictionary) -> bool: return ENEMIGOS_VIGIA.has(String(p["tipo"])) or p["tipo"] == "verraco").map(func(p: Dictionary) -> String: return String(p["tipo"]))
		en_texto.sort()
		en_mapa.sort()
		_ok("A3 «%s»: los tipos de pieza enemiga del mapa son los de la plantilla %s" % [cid, str(en_texto)], en_texto == en_mapa, str(en_mapa))
		# R1: ventaja en la plantilla y estampada.
		var ventajas: Array = Catalogo.ventajas_de_plantilla(texto)
		_ok("A4 «%s» lleva ventaja de escenario (R1): %s" % [cid, ", ".join(PackedStringArray(ventajas))], not ventajas.is_empty())
		var hay: bool = piezas.any(func(p: Dictionary) -> bool: return VENTAJA_PIEZA.has(String(p["tipo"])))
		for y in range(de.position.y, de.end.y):
			for x in range(de.position.x, de.end.x):
				if _ch(Vector2i(x, y)) in ["z", "v", "~", "T"]:
					hay = true
		_ok("A5 «%s»: la ventaja está en el mapa estampado (pieza o letra dentro de su sala)" % cid, hay)
		# Camino: hasta la sala y hasta el cofre.
		var mejor: int = 99999
		for y in range(de.position.y, de.end.y):
			for x in range(de.position.x, de.end.x):
				mejor = mini(mejor, int(_paso.get(Vector2i(x, y), 99999)))
		_inst[cid]["paso"] = mejor
		_ok("A6 «%s»: hay camino andando desde la entrada hasta su sala (%d pasos)" % [cid, mejor], mejor < 99999)
		var cofre_ok: bool = false
		for p in piezas:
			if p["tipo"] == "cofre":
				cofre_ok = _paso.has(Vector2i(int(p["x"]), int(p["y"]))) or [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(d: Vector2i) -> bool: return _paso.has(Vector2i(int(p["x"]), int(p["y"])) + d))
		_ok("A7 «%s»: el cofre se alcanza andando" % cid, cofre_ok)
		# El kit demo resuelve lo que pide.
		var demo: Dictionary = Lanzador3D.PROGRESIONES.get("demo", {})
		var runas: Array = (demo.get("sellos", []) as Array) + (demo.get("glifos", []) as Array)
		_ok("A8 «%s»: el kit demo la resuelve (%s)" % [cid, Catalogo.necesita_dicho(cat[cid])], Catalogo.se_puede(cat[cid], runas))
	# Orden a → f por distancia andando.
	var orden_ok: bool = true
	var previo: int = -1
	for cid in ORDEN:
		if not _inst.has(cid):
			orden_ok = false
			continue
		var p: int = int(_inst[cid].get("paso", 99999))
		orden_ok = orden_ok and p > previo
		previo = p
	_ok("A9 las siete plantillas quedan en orden a → g por distancia andando al inicio", orden_ok, str(ORDEN.map(func(c: String) -> int: return int(_inst.get(c, {}).get("paso", -1)))))
	var sellos: Array = (Lanzador3D.PROGRESIONES["demo"]["sellos"] as Array)
	_ok("A10 el kit `demo` son solo fuego, agua y tierra", sellos.size() == 3 and sellos.has("fuego") and sellos.has("agua") and sellos.has("tierra"), str(sellos))
	var escena: String = FileAccess.get_file_as_string(RUTA_ESCENA)
	_ok("A11 la escena pide el kit demo y el nivel PtCombate2", escena.contains("kit = \"demo\"") and escena.contains("nivel = \"PtCombate2\""))
	# R2: cada plantilla (salvo la primera) lleva un enemigo de otra página.
	var otra: Dictionary = {"escudos_en_la_hierba": "goblin_escudo", "coraza_en_el_charco": "goblin_coraza", "brasa_y_agua": "limo", "verraco_entre_columnas": "verraco", "mojados_y_debiles": "limo", "manada_al_salto": "loberno"}
	for cid in otra:
		var tiene: bool = _inst.has(cid) and (_inst[cid]["piezas"] as Array).any(func(p: Dictionary) -> bool: return p["tipo"] == otra[cid])
		_ok("A12 R2 «%s» lleva su enemigo de otra página (%s)" % [cid, otra[cid]], tiene)


# ---------------------------------------------------------------------------------------------------------------------
#  B y C · la escena y el kit
# ---------------------------------------------------------------------------------------------------------------------

func _nodo(cid: String, id: String) -> Node:
	return _z.nodo("%s_%s" % [_inst[cid]["prefijo"], id]) if _z != null and _inst.has(cid) else null


## Una casilla de suelo a `dist` casillas del objetivo, en línea recta y sin nada en medio.
func _desde(objetivo: Vector2i, de: Rect2i) -> Vector2i:
	for dist in [DIST_TIRO, 2, 3]:
		for d in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
			var libre: bool = true
			for k in range(1, int(dist) + 1):
				var c: Vector2i = objetivo + d * k
				if not de.has_point(c) or _ch(c) in ["#", "~", " "] or _piezas.any(func(p: Dictionary) -> bool: return Vector2i(int(p["x"]), int(p["y"])) == c and p["tipo"] != "vigia"):
					libre = false
					break
			if libre:
				return objetivo + d * int(dist)
	return Vector2i(-1, -1)


func _disparar(desde: Vector2i, elemento: String, objetivo: Node3D, espera: float = 1.4) -> bool:
	colocar_jugador(desde)
	(jugador as Jugador3D).vida = 100000.0
	lanzador.select_page(0)
	lanzador.clear_sequence()
	lanzador.place_element(elemento)
	lanzador.place_sigil("flecha")
	lanzador.cooldown_left[0] = 0.0
	if lanzador.tinta != null:
		lanzador.tinta.rellenar_barra()
	lanzador.cast_page(0)
	var d: Dictionary = lanzador._preparado
	lanzador._salir_modo(true)
	lanzador._preparado = {}
	var dir: Vector3 = objetivo.global_position - jugador.position
	dir.y = 0.0
	var previos: Dictionary = lanzador.cambios_hechizo.duplicate()
	lanzador.cambios_hechizo["gravedad"] = 0.0       # se prueba el kit, no la balística (como `prueba_coraza_elemento.gd`)
	var ok: bool = not d.is_empty() and lanzador.lanzar_ahora(d, jugador.position, dir.normalized())
	lanzador.cambios_hechizo = previos
	if not ok:
		print("  NO SE LANZÓ ", elemento)
	await avanzar_s(espera)
	print("  · disparo de %s desde %s (jugadora en %s) a %s en %s" % [elemento, str(desde), str(celda_jugador()), objetivo.name, str(Terreno3D.celda_de(objetivo.global_position))])
	return ok


func _congelar(c: Combate3D, vida: float = 1000.0) -> void:
	c.quieto = true
	c.health = vida
	c.vida_max = vida


func _escenario() -> void:
	_prueba_mapa()
	print("--- B · la escena")
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_ESCENA, true)
	_ok("B0 la escena carga (maqueta, lanzador y jugadora)", maqueta != null and lanzador != null and jugador != null)
	if maqueta == null or lanzador == null:
		return
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("B1 el nodo Puzles está y no avisa de ninguna pieza mala", _z != null and (_z.avisos as Array).is_empty(), str(_z.avisos) if _z != null else "sin Puzles")
	if _z == null:
		return
	Repertoire.activate_all()
	Repertoire.max_sigils_per_page = maxi(Repertoire.max_sigils_per_page, 8)
	await avanzar(20)
	for cid in ORDEN:
		if not _inst.has(cid):
			continue
		var faltan: Array = []
		for p in _inst[cid]["piezas"]:
			if p["tipo"] in ["vigia", "cofre", "barril", "brasero", "jarron", "caja", "limo", "goblin_escudo", "goblin_coraza", "verraco", "loberno"] and _z.nodo(String(p["id"])) == null:
				faltan.append(p["id"])
		_ok("B2 «%s»: se montan todas sus piezas" % cid, faltan.is_empty(), "faltan %s" % str(faltan))
		var vg: Variant = _nodo(cid, "vg")
		if vg != null:
			_ok("B3 «%s»: su vigía ve %d enemigos" % [cid, int(VISTOS[cid])], (vg.vistos as Array).size() == int(VISTOS[cid]), "ve %d" % (vg.vistos as Array).size())
	# Los de «otra página» llevan lo suyo.
	var c1: Combate3D = _nodo("coraza_en_el_charco", "c1") as Combate3D
	_ok("B4 coraza_en_el_charco: el goblin lleva coraza de barro", c1 != null and c1.coraza != null and c1.coraza.material == "barro")
	var l1: Combate3D = _nodo("brasa_y_agua", "l1") as Combate3D
	_ok("B5 brasa_y_agua: el limo de fuego lleva costra de brasa", l1 != null and l1.coraza != null and l1.coraza.material == "brasa")
	var e1: Combate3D = _nodo("escudos_en_la_hierba", "e1") as Combate3D
	_ok("B6 escudos_en_la_hierba: el goblin lleva escudo", e1 != null and e1.escudo != null)
	var jab: Verraco3D = _nodo("verraco_entre_columnas", "jabali") as Verraco3D
	_ok("B7 verraco_entre_columnas: el jabalí lleva barda de piedra", jab != null and jab.barda == "piedra")
	var vg6: Variant = _nodo("mojados_y_debiles", "vg")
	var todos_debiles: bool = vg6 != null and (vg6.vistos as Array).size() > 0
	if vg6 != null:
		for c in (vg6.vistos as Array):
			todos_debiles = todos_debiles and String(c.debil) == "tierra" and String(c.resiste) == "fuego"
	_ok("B8 mojados_y_debiles: todos los que ve el vigía son débiles a tierra y resisten el fuego", todos_debiles)
	var li6: Combate3D = _nodo("mojados_y_debiles", "l1") as Combate3D
	_ok("B9 mojados_y_debiles: el limo es de agua", li6 != null and String(li6.elemento) == "agua", str(li6.elemento) if li6 != null else "sin limo")
	var lo1: Combate3D = _nodo("manada_al_salto", "lb1") as Combate3D
	var lo2: Combate3D = _nodo("manada_al_salto", "lb2") as Combate3D
	_ok("B10 manada_al_salto: los dos lobernos llevan el componente de salto", lo1 != null and lo2 != null and lo1._salto != null and lo2._salto != null)
	var j: Jugador3D = jugador as Jugador3D
	j.vida = 100000.0
	print("--- C · el kit demo vence a los de otra página")
	await _prueba_coraza(c1)
	await _prueba_brasa(l1)
	await _prueba_escudo(e1)
	await _prueba_verraco(jab)
	await _prueba_debiles()
	await _prueba_barril()


func _prueba_coraza(g: Combate3D) -> void:
	if g == null or g.coraza == null:
		return
	var otro: Combate3D = _nodo("coraza_en_el_charco", "c2") as Combate3D
	if otro != null:
		_congelar(otro)
	_congelar(g)
	var k: CorazaElemento3D = g.coraza
	var cid: String = "coraza_en_el_charco"
	var desde: Vector2i = _desde(Terreno3D.celda_de(g.global_position), _inst[cid]["de"])
	_ok("C0 coraza: hay casilla desde donde disparar", desde.x >= 0)
	if desde.x < 0:
		return
	var v0: float = g.health
	await _disparar(desde, "fuego", g)
	_ok("C1 coraza: el fuego solo la endurece (no se rompe ni le quita vida)", k.estado == "entera" and is_equal_approx(g.health, v0) and k.endurecidas >= 1, "estado %s · golpes %d" % [k.estado, k.golpes])
	var tierra: int = 0
	while k.estado != "rota" and tierra < 6:
		await _disparar(desde, "tierra", g)
		tierra += 1
	_ok("C2 coraza: con tierra sola se rompe (%d golpes)" % tierra, k.estado == "rota", "estado %s · golpes %d" % [k.estado, k.golpes])
	var v1: float = g.health
	await _disparar(desde, "tierra", g)
	_ok("C3 coraza: rota, la tierra ya le quita vida", g.health < v1, "vida %.0f → %.0f" % [v1, g.health])
	# El agua la ablanda (otro goblin de la sala): un golpe de tierra basta.
	if otro != null and otro.coraza != null:
		var d2: Vector2i = _desde(Terreno3D.celda_de(otro.global_position), _inst[cid]["de"])
		if d2.x >= 0:
			await _disparar(d2, "agua", otro)
			_ok("C4 coraza: el agua la ablanda", otro.coraza.ablandada_t > 0.0 and otro.coraza.estado == "entera")
			await _disparar(d2, "tierra", otro)
			_ok("C5 coraza: ablandada, un golpe de tierra la rompe", otro.coraza.estado == "rota", "estado %s" % otro.coraza.estado)


func _prueba_brasa(l: Combate3D) -> void:
	if l == null or l.coraza == null:
		return
	_congelar(l)
	var cid: String = "brasa_y_agua"
	var desde: Vector2i = _desde(Terreno3D.celda_de(l.global_position), _inst[cid]["de"])
	_ok("C6 brasa: hay casilla desde donde disparar", desde.x >= 0)
	if desde.x < 0:
		return
	var k: CorazaElemento3D = l.coraza
	var v0: float = l.health
	await _disparar(desde, "tierra", l)
	_ok("C7 brasa: la tierra rebota", k.rebotes >= 1 and k.estado == "entera" and is_equal_approx(l.health, v0), "rebotes %d" % k.rebotes)
	await _disparar(desde, "fuego", l)
	_ok("C8 brasa: el fuego la aviva (contraproducente)", k.endurecidas >= 1 and k.estado == "entera", "golpes %d" % k.golpes)
	var agua: int = 0
	while k.estado != "rota" and agua < 5:
		await _disparar(desde, "agua", l)
		agua += 1
	_ok("C9 brasa: con agua se rompe (%d golpes)" % agua, k.estado == "rota", "estado %s" % k.estado)
	var v1: float = l.health
	await _disparar(desde, "agua", l)
	_ok("C10 brasa: rota, el agua ya le hace daño", l.health < v1, "vida %.0f → %.0f" % [v1, l.health])


func _prueba_escudo(g: Combate3D) -> void:
	if g == null or g.escudo == null:
		return
	_congelar(g)
	var cid: String = "escudos_en_la_hierba"
	var celda: Vector2i = Terreno3D.celda_de(g.global_position)
	# El goblin mira hacia donde se le dispara: se le dispara por delante (la dirección en la que mira).
	var frente: Vector3 = -g.global_transform.basis.z
	frente.y = 0.0
	var dir_celda: Vector2i = Vector2i(int(round(frente.x)), int(round(frente.z)))
	var desde: Vector2i = Vector2i(-1, -1)
	if dir_celda != Vector2i.ZERO:
		for dist in [3, 2]:
			var c: Vector2i = celda + dir_celda * int(dist)
			if (_inst[cid]["de"] as Rect2i).has_point(c) and not (_ch(c) in ["#", "~", " "]):
				desde = c
				break
	if desde.x < 0:
		desde = _desde(celda, _inst[cid]["de"])
	_ok("C11 escudo: hay casilla desde donde disparar", desde.x >= 0)
	if desde.x < 0:
		return
	var v0: float = g.health
	await _disparar(desde, "fuego", g, 1.6)
	_ok("C12 escudo: el fuego lo prende (el escudo arde o se quema)",g.escudo.esta_ardiendo() or g.escudo.estado == "quemado" or g.escudo.estado == "ardiendo", "estado %s · vida %.0f → %.0f" % [g.escudo.estado, v0, g.health])


func _prueba_verraco(v: Verraco3D) -> void:
	if v == null:
		return
	v.set_physics_process(false)
	var cid: String = "verraco_entre_columnas"
	var desde: Vector2i = _desde(Terreno3D.celda_de(v.global_position), _inst[cid]["de"])
	_ok("C13 jabalí: hay casilla desde donde disparar", desde.x >= 0)
	if desde.x < 0:
		return
	var v0: float = v.vida
	await _disparar(desde, "agua", v)
	_ok("C14 jabalí: el agua no le hace nada (barda de piedra)", is_equal_approx(v.vida, v0) and not v.sin_armadura)
	var n: int = 0
	while not v.sin_armadura and n < 4:
		await _disparar(desde, "tierra", v)
		n += 1
	_ok("C15 jabalí: la tierra le tira la barda (%d golpes)" % n, v.sin_armadura and is_equal_approx(v.vida, v0), "barda %s · vida %.0f" % [str(not v.sin_armadura), v.vida])
	await _disparar(desde, "tierra", v)
	_ok("C16 jabalí: sin barda, la tierra ya le quita vida", v.vida < v0, "vida %.0f → %.0f" % [v0, v.vida])


func _prueba_debiles() -> void:
	var cid: String = "mojados_y_debiles"
	var vg: Variant = _nodo(cid, "vg")
	if vg == null:
		return
	var gs: Array = (vg.vistos as Array).filter(func(c: Combate3D) -> bool: return not (c is Limo3D))
	_ok("C17 débiles: hay dos goblins para comparar (%d)" % gs.size(), gs.size() >= 2)
	if gs.size() < 2:
		return
	var a: Combate3D = gs[0]
	var b: Combate3D = gs[1]
	_congelar(a)
	_congelar(b)
	var da: Vector2i = _desde(Terreno3D.celda_de(a.global_position), _inst[cid]["de"])
	var db: Vector2i = _desde(Terreno3D.celda_de(b.global_position), _inst[cid]["de"])
	if da.x < 0 or db.x < 0:
		_ok("C18 débiles: hay casilla desde donde disparar", false)
		return
	var va: float = a.health
	var vb: float = b.health
	# El golpe (a los 0,25 s, antes de que la quemadura haga sus tics) y el total (a los 2 s).
	await _disparar(da, "fuego", a, 0.25)
	await _disparar(db, "tierra", b, 0.25)
	var golpe_fuego: float = va - a.health
	var golpe_tierra: float = vb - b.health
	await avanzar_s(1.75)
	var total_fuego: float = va - a.health
	var total_tierra: float = vb - b.health
	_ok("C18 débiles: su multiplicador de daño es mayor con tierra que con fuego (%.2f contra %.2f)" % [a.multiplicador("tierra"), a.multiplicador("fuego")], a.multiplicador("tierra") > 1.0 and a.multiplicador("fuego") < 1.0)
	_aviso("C18b débiles: a los 0,25 s el fuego les quitó %.1f y la tierra %.1f; a los 2 s, %.1f y %.1f (medido el 7/12: lo que pasa de ~17 es el PULSO de la zona de plasma que deja la flecha de fuego (`HechizoVivo.pulso_plasma`: 40/s × 0,25 s × resiste 0,75 = 7,5 cada 0,25 s durante 3 s; ya respeta `resiste`). Solo cobra si el goblin, quieto en la prueba, se queda en la casilla de la zona tras el empujón; en juego huye del fuego (MIEDO_FUEGO). Por eso sale ~17 o ~69 según la casilla)" % [golpe_fuego, golpe_tierra, total_fuego, total_tierra])


func _prueba_barril() -> void:
	var cid: String = "carga_y_tirador"
	var b: Barril3D = _nodo(cid, "b1") as Barril3D
	_ok("C19 barril: la plantilla de la carga lo monta", b != null)
	if b == null:
		return
	var vg: Variant = _nodo(cid, "vg")
	if vg != null:
		for c in (vg.vistos as Array):
			_congelar(c)
	var desde: Vector2i = _desde(b.celda, _inst[cid]["de"])
	if desde.x < 0:
		_ok("C20 barril: hay casilla desde donde disparar", false)
		return
	await _disparar(desde, "fuego", b, 0.5)
	await avanzar_s(2.6)
	_ok("C20 barril: una flecha de fuego lo hace explotar (ventaja usable)", b.explotado or b.encendido, "encendido %s · explotado %s" % [str(b.encendido), str(b.explotado)])
