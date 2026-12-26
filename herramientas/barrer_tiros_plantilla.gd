extends "res://herramientas/catalogo_jugar.gd"
## 18/12/2026 · BARRIDO DE TIROS de una plantilla del catálogo (Bosque 02, puzle de rebote + flecha + buscar).
## Monta la plantilla en un mapa generado (como el comprobador) y, para cada RECETA, lanza el hechizo de verdad (Lanzador3D, el mismo que el juego)
## desde CADA casilla pisable de la plantilla (y unas filas por debajo de su borde abierto) en CADA ángulo (paso en grados), y apunta los tiros que
## encienden el brasero `br`. Sirve para demostrar que una receta NO resuelve (ningún tiro enciende) y que otra sí (y desde dónde).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/barrer_tiros_plantilla.gd -- <plantilla> <receta>[;<receta>…] [paso_grados] [margen_filas]
##   p. ej.  -- b2_buscar_ruina "flecha+rebote+buscar;flecha+flecha+rebote;flecha+rebote+rebote" 5 2
## Imprime, por receta, cuántos tiros encienden y cuáles (casilla local @ ángulo; 0° = este, 90° = sur), y un mapa de la plantilla con los aciertos por casilla.

const ESPERA_S: float = 2.2          ## lo que se deja volar cada tiro antes de mirar el brasero


func _escenario() -> void:
	prefijo = "Barrido%d_" % (OS.get_process_id() % 100000)
	var a: PackedStringArray = OS.get_cmdline_user_args()
	if a.size() < 2:
		_ok("uso: -- <plantilla> <receta>[;<receta>…] [paso] [margen]", false)
		return
	var cid: String = a[0]
	var recetas: PackedStringArray = a[1].split(";", false)
	var paso: float = a[2].to_float() if a.size() > 2 else 5.0
	var margen: int = a[3].to_int() if a.size() > 3 else 2
	var cat: Dictionary = Catalogo.todos()
	if not cat.has(cid):
		_ok("la plantilla «%s» existe" % cid, false)
		return
	var e: Dictionary = cat[cid]
	var t0: float = Time.get_ticks_msec() * 0.001
	if not await _caso(cid, "B", "", 0, 0, 0, e["mapa"]):
		_ok("se monta «%s»: %s" % [cid, _error_caso], false)
		_limpiar()
		return
	await avanzar_s(2.0)
	var br: Node = _z.nodo(_id_pieza("br"))
	if br == null:
		_ok("la plantilla tiene un brasero `br`", false)
		_limpiar()
		return
	var celdas: Array = []
	for y in range(0, _th + margen):
		for x in range(0, _tw):
			var c: Vector2i = _c(x, y)
			if _pisa(c):
				celdas.append(Vector2i(x, y))
	print("INFO  %s: origen %s, %dx%d, %d casillas de tiro, paso %.1f°" % [cid, str(_o), _tw, _th, celdas.size(), paso])
	for receta in recetas:
		var glifos: Array = Array(receta.split("+", false))
		for gl in glifos:
			Repertoire.unlock_sigil(String(gl))
		var aciertos: Array = []
		var por_casilla: Dictionary = {}
		for cl in celdas:
			var ang: float = 0.0
			while ang < 360.0 - 0.001:
				(br as Reactivo3D).apagar_llama()
				colocar_jugador(_c(cl.x, cl.y))
				await avanzar(2)
				var d: Vector3 = Vector3(cos(deg_to_rad(ang)), 0.0, sin(deg_to_rad(ang)))
				lanzar("fuego", glifos, d)
				var t: float = 0.0
				var encendio: bool = false
				while t < ESPERA_S:
					t += await avanzar_s(0.1)
					if bool(br.get("is_lit")):
						encendio = true
						break
					if t >= 0.3 and not _vuela_algo():
						await avanzar(3)                       # el último golpe puede encender un fotograma después
						encendio = bool(br.get("is_lit"))
						break
				if encendio:
					aciertos.append("%d:%d@%d" % [cl.x, cl.y, int(round(ang))])
					por_casilla[cl] = int(por_casilla.get(cl, 0)) + 1
				ang += paso
		print("RECETA %s: %d tiros encienden%s" % [receta, aciertos.size(), (" → " + ", ".join(aciertos)) if not aciertos.is_empty() else ""])
		_mapa(celdas, por_casilla)
	print("TIEMPO DE PARED: %.0f s" % (Time.get_ticks_msec() * 0.001 - t0))
	_limpiar()


## ¿Queda algún proyectil de hechizo volando? (para no esperar el tiempo entero a un tiro que ya se apagó)
func _vuela_algo() -> bool:
	for n in lanzador.get_children():                      # HechizoVivo.crear los cuelga del lanzador
		if n is HechizoVivo and bool((n as HechizoVivo).proyectil) and not n.is_queued_for_deletion():
			return true
	return false


## El id completo de una pieza de la plantilla en el mapa ("" si no existe).
func _id_pieza(local: String) -> String:
	var t: PackedStringArray = _linea_local(local)
	return t[1] if t.size() >= 5 else ""


## La plantilla con letras: número = tiros que encienden desde esa casilla (9 = 9 o más), «·» = casilla de tiro sin aciertos, «T» el brasero.
func _mapa(celdas: Array, por_casilla: Dictionary) -> void:
	var cbr: Vector2i = Terreno3D.celda_de((_z.nodo(_id_pieza("br")) as Node3D).global_position) - _o
	for y in range(-1, _th + 2):
		var fila: String = "   "
		for x in range(-1, _tw + 1):
			var c := Vector2i(x, y)
			if c == cbr:
				fila += "T"
			elif por_casilla.has(c):
				fila += str(mini(int(por_casilla[c]), 9))
			elif celdas.has(c):
				fila += "·"
			else:
				fila += "#" if Terreno3D.celda_solida(_c(x, y), 0) else " "
		print(fila)
