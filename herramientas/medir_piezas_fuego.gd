extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · QUÉ CUESTA CADA PIEZA DEL HECHIZO DE FUEGO (punto 2 de la propuesta de optimización: reutilizar nodos). CON VENTANA:
##   godot --path . --resolution 1600x900 -s res://herramientas/medir_piezas_fuego.gd -- [escena=res://escenas/Bosque01C.tscn] [n=8]
## Repite, como VfxToyJuego, el camino del toy de fuego de una flecha, sin lógica de hechizo: nace en la mano (new + add_child + empezar_carga),
## se suelta (soltar), vuela 0,4 s y choca (finalizar «muro»). Cronometra cada llamada (ms de CPU), los nodos que crea y el fotograma que sigue.
## «@@PIEZAS vez k …» y la media de la 2.ª en adelante.

var _nodos: int = 0


func _al_nodo(_n: Node) -> void:
	_nodos += 1


func _ms(u0: int) -> float:
	return float(Time.get_ticks_usec() - u0) / 1000.0


func _fotograma() -> float:
	var u0: int = Time.get_ticks_usec()
	await process_frame
	return _ms(u0)


func _escenario() -> void:
	Engine.set_meta("lab_sin_raton", true)
	kit_de_pruebas = false
	var escena: String = "res://escenas/Bosque01C.tscn"
	var n: int = 8
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
		elif a.begins_with("n="):
			n = int(a.substr(2))
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	await avanzar_s(1.5)
	root.get_tree().node_added.connect(_al_nodo)
	var base: Array = []
	for i in 30:
		base.append(await _fotograma())
	base.sort()
	print("@@PIEZAS fotograma normal (mediana de 30): %.1f ms" % base[15])
	var filas: Array = []
	for k in n:
		var f: Dictionary = {}
		var mano: Vector3 = jugador.global_position + Vector3(0, 1.2, 0)
		var d := Vector3(0, 0, -1).rotated(Vector3.UP, 0.7 * k)
		_nodos = 0
		var u0: int = Time.get_ticks_usec()
		var t: FuegoToy = FuegoToy.new()
		t.set("casilla", Terreno3D.casilla)
		maqueta.add_child(t)
		t.global_position = mano
		f["nacer"] = _ms(u0)
		u0 = Time.get_ticks_usec()
		t.empezar_carga(0.5, 0.14, true)
		f["carga"] = _ms(u0)
		f["nodos_carga"] = _nodos
		f["fot_carga"] = await _fotograma()
		for i in 15:
			await process_frame
		_nodos = 0
		u0 = Time.get_ticks_usec()
		t.soltar(d)
		f["soltar"] = _ms(u0)
		f["fot_soltar"] = await _fotograma()
		var fot_vuelo: float = 0.0
		var fin_v: int = Time.get_ticks_msec() + 400
		while Time.get_ticks_msec() < fin_v:
			t.global_position += d * 0.25
			fot_vuelo = maxf(fot_vuelo, await _fotograma())
		f["nodos_vuelo"] = _nodos
		f["peor_vuelo"] = fot_vuelo
		_nodos = 0
		u0 = Time.get_ticks_usec()
		t.finalizar("muro", t.global_position, -d)
		f["impacto"] = _ms(u0)
		f["fot_impacto"] = await _fotograma()
		f["fot_impacto2"] = await _fotograma()
		f["nodos_impacto"] = _nodos
		await avanzar_s(1.2)
		filas.append(f)
		print("@@PIEZAS vez %d: %s" % [k + 1, " · ".join(f.keys().map(func(c: String) -> String: return "%s %s" % [c, str(snappedf(float(f[c]), 0.1)) if not c.begins_with("nodos") else str(f[c])]))])
	var media: Dictionary = {}
	for c in filas[0].keys():
		var s: float = 0.0
		for i in range(1, filas.size()):
			s += float(filas[i][c])
		media[c] = s / maxf(filas.size() - 1, 1)
	print("@@PIEZAS media de la 2.ª en adelante: %s" % " · ".join(media.keys().map(func(c: String) -> String: return "%s %.1f" % [c, float(media[c])])))
	print("FALLOS: %d" % _fallos)
