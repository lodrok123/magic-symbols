extends SceneTree
## 12/12/2026 · PRUEBA: LUGARES ÚNICOS EN EL CLARO DE ENTRADA Y EN EL DE SALIDA (Pablo: «adaptar el generador para admitir entradas y salidas únicas»).
##   godot --headless --path . --script res://herramientas/prueba_lugar_entrada_salida.gd
## Sobre el plano de BosqueProto02 (dos salidas: la de vuelta en el claro 0 y la segunda en el claro 1):
##  A · La boca de los túneles en el claro de inicio: se estampa, la S queda en su `; llegada` (dos casillas al sur del arco) y la salida de vuelta bajo el arco.
##  B · El portón de leño en el claro de la segunda salida: se estampa, la salida queda una casilla detrás de la puerta y la llegada dos casillas delante.
##  C · Desde la S se llega andando a la casilla de delante del portón, y de ahí a la salida solo cruzando la puerta.
##  D · Sin huérfanos ni avisos de sitio, y las dos salas conservan su papel (sin enemigos ni jarrones dentro del lugar).
##  E · Un puzle que NO es un lugar sigue sin poder ir en la sala de inicio (aviso de siempre).
##  F · Sin lugares en esos claros, el mapa sale igual que antes (mismo texto que el BosqueProto02 guardado: lo cubre prueba_generador_regresion).
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")

var _fallos: int = 0


func _ok(bien: bool, que: String) -> void:
	print("%s %s" % ["OK   " if bien else "FALLO", que])
	if not bien:
		_fallos += 1


func _generar(puzles: String) -> Dictionary:
	var p: Dictionary = Exportador.parametros_de(FileAccess.get_file_as_string(Exportador.ruta_mapa("BosqueProto02")))
	p["nombre"] = "PruebaLugarPapel"
	p["sala_jefe"] = ""
	p["campamentos"] = 0
	return Exportador.generar_desde_texto("; generador %s\n; puzles %s\n" % [JSON.stringify(p), puzles])


## La casilla de la primera línea `; pieza <id que acaba en sufijo> <tipo> x y`.
func _casilla(m: Dictionary, sufijo: String, tipo: String) -> Vector2i:
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[1].ends_with(sufijo) and t[2] == tipo:
			return Vector2i(t[3].to_int(), t[4].to_int())
	return Vector2i(-1, -1)


## Las casillas a las que se llega andando desde `desde` sin pisar pared, agua ni las casillas de `cerradas`.
func _alcanza(m: Dictionary, desde: Vector2i, cerradas: Array) -> Dictionary:
	var filas: Array = m["filas"]
	var visto: Dictionary = {desde: true}
	var cola: Array = [desde]
	while not cola.is_empty():
		var c: Vector2i = cola.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var v: Vector2i = c + d
			if visto.has(v) or v.y < 0 or v.y >= filas.size() or v.x < 0 or v.x >= String(filas[v.y]).length():
				continue
			if "#~".contains(String(filas[v.y])[v.x]) or cerradas.has(v):
				continue
			visto[v] = true
			cola.append(v)
	return visto


func _initialize() -> void:
	var m: Dictionary = _generar("0>lugar_boca_tuneles 1>lugar_porton_leno 9>lugar_apostadero_biosbardo")
	var puestos: Dictionary = m.get("puzles", {})
	# A
	_ok(String(puestos.get(0, "")) == "lugar_boca_tuneles", "A: la boca de los túneles está en el claro de inicio (sala 0)")
	var arco: Vector2i = _casilla(m, "_arco", "decorado")
	var ini: Vector2i = m["inicio"]
	_ok(arco.x >= 0 and ini == arco + Vector2i(0, 2), "A: la S %s está dos casillas al sur del arco %s" % [str(ini), str(arco)])
	_ok(_casilla(m, "inicio", "entrada") == ini, "A: la pieza `inicio` está en la S")
	_ok(_casilla(m, "a_salida_1", "salida") == arco, "A: la salida de vuelta está bajo el arco")
	# B
	_ok(String(puestos.get(1, "")) == "lugar_porton_leno", "B: el portón de leño está en el claro de la segunda salida (sala 1)")
	var porton: Vector2i = _casilla(m, "_porton", "puerta")
	var sal2: Vector2i = _casilla(m, "a_salida_2", "salida")
	_ok(porton.x >= 0 and sal2 == porton + Vector2i(0, -1), "B: la salida %s está una casilla detrás del portón %s" % [str(sal2), str(porton)])
	var llegadas: int = 0
	var llegada_ok: bool = false
	for l in m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() >= 5 and t[0] == "pieza" and t[2] == "entrada" and Vector2i(t[3].to_int(), t[4].to_int()) == porton + Vector2i(0, 2):
			llegadas += 1
			llegada_ok = true
	_ok(llegada_ok and llegadas == 1, "B: la llegada desde el otro nivel está dos casillas delante del portón")
	# C
	var sin_puerta: Dictionary = _alcanza(m, ini, [porton])
	_ok(sin_puerta.has(porton + Vector2i(0, 1)), "C: desde la S se llega andando hasta delante del portón")
	_ok(not sin_puerta.has(sal2), "C: con el portón cerrado no se llega a la salida")
	_ok(_alcanza(m, ini, []).has(sal2), "C: con el portón abierto se llega a la salida")
	# D
	_ok((m.get("huerfanos", []) as Array).is_empty(), "D: sin huérfanos %s" % str(m.get("huerfanos", [])).left(300))
	var roles: Dictionary = {}
	for s in m["salas"]:
		roles[int(s["id"])] = String(s["rol"])
	_ok(String(roles.get(0, "")) == "inicio" and String(roles.get(1, "")) == "salida", "D: las salas conservan su papel (0: %s, 1: %s)" % [String(roles.get(0, "")), String(roles.get(1, ""))])
	var dentro: int = 0
	for lp in m.get("lugares", []):
		if int(lp["sala"]) > 1:
			continue
		for o in m["objetos"]:
			if ["guerrero", "arquero", "jarron"].has(String(o["tipo"])) and (lp["rect"] as Rect2i).has_point(o["c"]):
				dentro += 1
	_ok(dentro == 0, "D: ni enemigos ni jarrones dentro de los dos lugares (%d)" % dentro)
	# E
	var m2: Dictionary = _generar("0>braseros_premio")
	var avisado: bool = false
	for a in m2.get("avisos", []):
		avisado = avisado or String(a).contains("es la sala de inicio")
	_ok(avisado and not (m2.get("puzles", {}) as Dictionary).has(0), "E: un puzle corriente sigue sin ir en la sala de inicio")
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
