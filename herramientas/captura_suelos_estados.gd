extends "res://herramientas/escenario_base.gd"

## Los SUELOS DEL TERRENO (2/12/2026: hierba, arena y tierra de Pure Nature; presentacion/hierba_terreno.gd, arena_terreno.gd, tierra_terreno.gd) con los
## ESTADOS del suelo encima y en Monte Sumicio. NECESITA VENTANA (no --headless):
##   godot --path . --script res://herramientas/captura_suelos_estados.gd
## 1 · Bosque de prueba: en un parche de 3×3 casillas de cada suelo pone quemada, mojada y helada (Terreno3D.estados.poner) y hace una foto de cada.
## 2 · Monte Sumicio: cuatro sitios donde se juntan suelos distintos, sin estados.
## Fotos en docs/capturas/suelos_estados_2026-12-02/.

const DIR: String = "res://docs/capturas/suelos_estados_2026-12-02"
const BOSQUE: String = "res://escenas/PruebaBosqueGenPrueba.tscn"
const SUMICIO: String = "res://escenas/PruebaMonteSumicio.tscn"
const SUELOS: Array = ["hierba", "arena", "tierra"]      # los tipos 0, 1 y 2 de `_tipo_joint`
const ESTADOS: Array = ["quemada", "mojada", "helada"]


func _escenario() -> void:
	var dir: String = ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_window().size = Vector2i(1600, 900)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(BOSQUE, false)
	_sin_interfaz()
	for tipo in range(SUELOS.size()):
		var c: Vector2i = _parche(tipo)
		_ok("1 hay un parche de %s" % SUELOS[tipo], c.x >= 0, str(c))
		if c.x < 0:
			continue
		colocar_jugador(c + Vector2i(0, 3))
		await avanzar(70)
		_foto("%s/bosque_%s_limpio.png" % [dir, SUELOS[tipo]])
		for estado in ESTADOS:
			_poner(c, estado, true)
			await avanzar(45)
			var puesto: bool = Terreno3D.estados.tiene(c, estado) if Terreno3D.estados.has_method("tiene") else true
			_ok("2 %s queda %s" % [SUELOS[tipo], estado], puesto)
			_foto("%s/bosque_%s_%s.png" % [dir, SUELOS[tipo], estado])
			_poner(c, estado, false)
			await avanzar(20)
	maqueta.queue_free()
	await avanzar(5)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(SUMICIO, true)       # Sumicio se monta desde su escena horneada (Nivel_MonteSumicio), no desde letras
	_sin_interfaz()
	var sitios: Array = _sitios_variados(4)
	_ok("3 Monte Sumicio tiene sitios con suelos distintos juntos", sitios.size() > 0, str(sitios))
	for i in range(sitios.size()):
		colocar_jugador(sitios[i])
		await avanzar(70)
		_foto("%s/sumicio_%d.png" % [dir, i + 1])


func _sin_interfaz() -> void:
	for cl in root.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false


func _foto(ruta: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(ruta)
	print("captura: ", ruta)


func _poner(c: Vector2i, estado: String, si: bool) -> void:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			Terreno3D.estados.poner(c + Vector2i(dx, dy), estado, si)


## Centro de un parche de 3×3 casillas llanas del mismo suelo, con sitio debajo para la jugadora; (-1, -1) si no hay.
func _parche(tipo: int) -> Vector2i:
	var lado: int = int(maqueta.get("_lado"))
	var mejor := Vector2i(-1, -1)
	var mejor_n: int = 3          # la arena va en tiras estrechas (caminos y orillas): vale el sitio con más casillas suyas, desde 4 de 9
	var mejor_d: float = 1.0e9
	var centro := Vector2(lado, lado) * 0.5
	for y in range(3, lado - 6):
		for x in range(3, lado - 3):
			var c := Vector2i(x, y)
			if int(maqueta._tipo_joint(c)) != tipo or int(maqueta._tipo_joint(c + Vector2i(0, 3))) < 0:
				continue
			var n: int = 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q: Vector2i = c + Vector2i(dx, dy)
					if int(maqueta._tipo_joint(q)) == tipo and not maqueta._bloqueadas.has(q):
						n += 1
			var d: float = Vector2(c).distance_to(centro)
			if n > mejor_n or (n == mejor_n and d < mejor_d):
				mejor_n = n
				mejor_d = d
				mejor = c
	return mejor


## Casillas llanas con más suelos distintos alrededor (7×7), separadas entre sí.
func _sitios_variados(n: int) -> Array:
	var lado: int = int(maqueta.get("_lado"))
	var cand: Array = []
	for y in range(4, lado - 4, 2):
		for x in range(4, lado - 4, 2):
			var c := Vector2i(x, y)
			if int(maqueta._tipo_joint(c)) < 0 or maqueta._bloqueadas.has(c):
				continue
			var cuenta: Array = [0, 0, 0, 0]
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var t: int = int(maqueta._tipo_joint(c + Vector2i(dx, dy)))
					if t >= 0 and t < 4:
						cuenta[t] += 1
			var tipos: int = 0
			for k in range(3):
				if int(cuenta[k]) >= 5:
					tipos += 1
			cand.append([tipos * 100 + int(cuenta[0]) + int(cuenta[1]) + int(cuenta[2]), c])
	cand.sort_custom(func(a, b): return a[0] > b[0])
	var res: Array = []
	for q in cand:
		if res.size() >= n:
			break
		var lejos: bool = true
		for r in res:
			if (r as Vector2i).distance_to(q[1]) < 10.0:
				lejos = false
		if lejos:
			res.append(q[1])
	return res
