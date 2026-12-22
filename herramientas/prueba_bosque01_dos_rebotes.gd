extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · LA ANTORCHA DE LOS DOS REBOTES en el Bosque 01 de la ruta (Bosque01C, con su decorado): es el sitio que pide un cuarto hechizo (docs/PROPUESTA_RUTA_REESCRIBIR_2026-12-22.md).
##   1 · fuego + flecha + rebote + rebote la enciende desde donde se tira en la plantilla (b1_doble_rebote);
##   2 · con lo que se trae de la antorcha escondida (flecha + rebote) casi nunca, en 16 direcciones desde las tres casillas de delante de las ventanas. Medido el 22/12 cada 3° desde seis casillas:
##       un rebote enciende 3 de 354 tiros (201-204° desde (8,6) y (9,6)); dos rebotes, 18 de 354. Pasa, pero apuntando muy fino: lo que se lleva no bloquea.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosque01_dos_rebotes.gd        Acaba con «FALLOS: n».

const BRASERO: String = "cats12_br"
const CASILLAS: Array = [Vector2i(7, 6), Vector2i(8, 6), Vector2i(9, 6)]
const SOLUCIONES: Array = [[Vector2i(8, 6), Vector2i(1, 2)], [Vector2i(9, 6), Vector2i(0, 2)], [Vector2i(9, 7), Vector2i(1, 2)], [Vector2i(7, 6), Vector2i(12, 0)]]


func _escenario() -> void:
	await cargar("res://escenas/Bosque01C.tscn")
	if maqueta == null or jugador == null:
		return
	for e in get_nodes_in_group("combate3d"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var br: Node = null
	for pz in maqueta.find_children("*", "Puzle3D", true, false):
		if pz.call("nodo", BRASERO) != null:
			br = pz.call("nodo", BRASERO)
	_ok("0 está la antorcha y empieza apagada", br != null and not bool(br.get("is_lit")))
	if br == null:
		return
	Repertoire.max_glifos = 0
	for g in ["flecha", "rebote"]:
		Repertoire.unlock_sigil(g)
	Repertoire.max_sigils_per_page = 3
	for receta in [["flecha", "rebote"]]:
		var salen: int = 0
		var prende: Array = []
		for c: Vector2i in CASILLAS:
			for k in range(16):
				var d: Vector2 = Vector2.RIGHT.rotated(TAU * k / 16.0)
				colocar_jugador(c)
				lanzador.tinta.actual = lanzador.tinta.maxima
				if lanzar("fuego", receta, Vector3(d.x, 0.0, d.y) * 12.0):
					salen += 1
				var t1: float = reloj.t                 # el tiro que acierta tarda hasta 4,6 s: con menos espera se le apunta al siguiente
				while reloj.t - t1 < 5.0 and not bool(br.get("is_lit")):
					await process_frame
				if bool(br.get("is_lit")):
					prende.append("%s a %d°" % [str(c), int(360.0 * k / 16.0)])
					br.call("apagar_llama")
					await avanzar_s(0.5)
		_ok("2 %s: salen los 48 tiros" % "+".join(receta), salen == 48, str(salen))
		_ok("2 %s: como mucho 3 la encienden" % "+".join(receta), prende.size() <= 3, str(prende))
	for s in SOLUCIONES:
		lanzador.tinta.actual = lanzador.tinta.maxima
		var salio: bool = lanzar_a_celda("fuego", ["flecha", "rebote", "rebote"], s[1], s[0])
		var t0: float = reloj.t
		while reloj.t - t0 < 6.0 and not bool(br.get("is_lit")):
			await process_frame
		_ok("1 flecha+rebote+rebote desde %s hacia %s la enciende" % [str(s[0]), str(s[1])], salio and bool(br.get("is_lit")), "%.1f s" % (reloj.t - t0))
		if bool(br.get("is_lit")):
			br.call("apagar_llama")
			await avanzar_s(0.5)