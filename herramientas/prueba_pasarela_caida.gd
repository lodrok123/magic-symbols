extends "res://herramientas/escenario_base.gd"
## 29/12/2026 · Caer de la pasarela de raíces (gt_vigas, GondTorre): UNA caída, un daño, y de vuelta a la orilla sur aunque las demás tablas sigan ardiendo.
## Pablo encadenó tres caídas en 2,4 s: volvía a la tabla de al lado, que también se caía.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pasarela_caida.gd
##   … -- antes      quita la orilla fija a cada caída: tiene que FALLAR (enseña lo que pasaba)

const CARPETA: String = "user://prueba_pasarela_caida/"
const ORILLA := Vector2i(40, 9)
const TABLAS: Array = [Vector2i(40, 6), Vector2i(40, 7), Vector2i(40, 8)]


func _escenario() -> void:
	var antes: bool = OS.get_cmdline_user_args().has("antes")
	Partida.carpeta = CARPETA
	Partida.ruta_flags_v1 = CARPETA + "flags.json"
	Partida.ruta_misiones_v1 = CARPETA + "misiones.json"
	Flags.nuevo()
	Estado.nuevo()
	await cargar("res://escenas/PruebaGondTorre.tscn", true)
	await avanzar(20)
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var pas: Node3D = z.pieza("cat7_pas").nodo as Node3D if z != null and z.pieza("cat7_pas") != null else null
	_ok("1 la pasarela está en la torre", pas != null)
	if pas == null:
		return
	for tabla in TABLAS:
		var caidas0: int = int(pas.get("caidas_totales"))
		colocar_jugador(tabla)
		await avanzar(3)
		jugador.set("vida", 100.0)
		pas.call("prender", TABLAS[0])          # la del norte, como al quemar las raíces: el fuego viene hacia ella
		var n: int = 0
		while int(pas.get("caidas_totales")) < caidas0 + 3 and n < 400:
			n += 1
			await process_frame
			var caida: Dictionary = jugador.get("_caida_plataforma")
			if antes and not caida.is_empty():
				caida["fijo"] = false
		await avanzar_s(1.5)
		var perdida: float = 100.0 - float(jugador.get("vida"))
		_ok("2 desde %s cae una vez y vuelve a la orilla" % str(tabla), celda_jugador() == ORILLA and perdida > 0.0 and perdida <= Jugador3D.DANO_SIMA + 0.01, "en %s, pierde %.1f" % [str(celda_jugador()), perdida])
		_ok("3 desde %s se han caído las tres tablas" % str(tabla), int(pas.get("caidas_totales")) == caidas0 + 3)
		n = 0
		while not bool(pas.get("entera")) and n < 400:
			n += 1
			await process_frame
		_ok("4 desde %s la pasarela vuelve entera" % str(tabla), bool(pas.get("entera")))