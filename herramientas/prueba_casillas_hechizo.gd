extends "res://herramientas/prueba_prevision_reaccion.gd"
## EL ESQUEMA DE CASILLAS DEL LIBRO FRENTE AL JUEGO (21/12/2026; presentacion/ui/casillas_hechizo.gd). El libro pinta un esquema en suelo llano; aquí se compara, casilla a casilla, con lo que
## dice la previsión en seco del propio vuelo (`HechizoVivo.prever`) en un sitio abierto de PruebaBosque, mirando al oeste:
##   godot --headless --fixed-fps 30 --path E:\magic-symbols --script res://herramientas/prueba_casillas_hechizo.gd
## Una receta cuyo vuelo se corta por un obstáculo del mapa no se compara (se dice), ni el haz ni el muro que viaja: la previsión en seco no devuelve sus casillas. El lado no distingue izquierda de derecha: el esquema tampoco lo promete.

const Casillas = preload("res://presentacion/ui/casillas_hechizo.gd")
const RECETAS: Array = [["flecha"], ["flecha", "flecha"], ["flecha", "repeticion"], ["flecha", "repeticion", "repeticion"], ["linea_z"], ["linea_z", "linea_z"], ["linea_z", "linea_z", "linea_z"],
	["linea_z", "flecha"], ["linea_z", "repeticion"], ["flecha", "rebote"], ["linea_x"], ["linea_x", "linea_x"], ["buscar", "flecha"],
	["flecha", "posicion"], ["flecha", "flecha", "posicion"], ["linea_z", "posicion"]]


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null or lanzador == null:
		return
	await avanzar(30)
	var c0 := Vector2i(12, 31)
	colocar_jugador(c0)
	await avanzar(5)
	var comparadas: int = 0
	for e in ["fire", "water", "earth"]:
		var runa: RuneData = load("res://nucleo/%s_rune.tres" % e) as RuneData
		for r in RECETAS:
			var cuenta: Dictionary = {}
			for g in r:
				cuenta[g] = int(cuenta.get(g, 0)) + 1
			var h: Hechizo = Hechizo.construir(runa, cuenta, 1.0, false, r)
			var nombre: String = "%s + %s" % [e, " ".join(r)]
			# Lo que nace donde apuntas (tierra + muro) recibe de origen ese punto: el esquema lo dibuja a DONDE_APUNTAS casillas.
			var origen: Vector3 = jugador.position + Vector3(-1, 0, 0) * (float(Casillas.DONDE_APUNTAS) * Terreno3D.casilla if h.en_punto else 0.0)
			var vivo: Dictionary = HechizoVivo.prever(h, lanzador, origen, Vector3(-1, 0, 0), 0.0)
			var causas: Array = vivo.get("causas", [])
			var real: Dictionary = {}
			for f in vivo.get("fines", []):
				if h.proyectil:
					real[_relativa(Terreno3D.celda_de(f), c0)] = true
			for v in vivo.get("volumenes", []):
				if not h.proyectil and not h.volumen_viaja:
					for c in (v["volumen"] as Dictionary).get("celdas", []):
						real[_relativa(c, c0)] = true
			if real.is_empty():
				print("SIN COMPARAR %s: la previsión no da casillas (causas %s)" % [nombre, str(causas)])
				continue
			if causas.any(func(x: Variant) -> bool: return not ["", "alcance", "quieto", "fin"].has(String(x))):
				print("SIN COMPARAR %s: se corta antes (%s) %s" % [nombre, str(causas), str(real.keys())])
				continue
			var esquema: Dictionary = Casillas.calcular(h)["golpe"]
			comparadas += 1
			_ok("%s: las mismas casillas que el juego" % nombre, _igual(esquema, real), "libro %s · juego %s · %s" % [str(esquema.keys()), str(real.keys()), str(causas)])
	_ok("se han podido comparar recetas", comparadas >= 10, str(comparadas))


## Una casilla del mapa → (por delante, de lado) mirando al oeste.
func _relativa(c: Vector2i, c0: Vector2i) -> Vector2i:
	return Vector2i(c0.x - c.x, c.y - c0.y)


func _igual(a: Dictionary, b: Dictionary) -> bool:
	var espejo: Dictionary = {}
	for c in a:
		espejo[Vector2i((c as Vector2i).x, -(c as Vector2i).y)] = true
	return _mismo(a, b) or _mismo(espejo, b)


func _mismo(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and a.keys().all(func(c: Variant) -> bool: return b.has(c))
