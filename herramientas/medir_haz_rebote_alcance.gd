extends "res://herramientas/prueba_haz_rebote.gd"
## 29/12/2026 (Pablo: «que el haz tenga menos alcance. Para que no sea una flecha mejorada»): desde cuántas casillas llega cada tiro en la sala PtHazRebote con el haz de 4, 3 y 2 casillas,
## con la flecha al lado para comparar. No juzga nada: imprime una tabla. Los goblins se miden quietos, en su sitio de salida.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/medir_haz_rebote_alcance.gd -- zona=4
## Con `zona=1` a `zona=4` mide solo esa (las cuatro seguidas pasan de cuatro minutos).

const LARGOS: Array = [[4, false, 0.5], [3, true, 0.75], [2, true, 0.5]]      ## casillas, `HAZ_CORTO`, `HAZ_CORTO_FACTOR`
const Z4_FILAS: Vector2i = Vector2i(1, 8)


func _escenario() -> void:
	var antes: Array = [Hechizo.HAZ_CORTO, Hechizo.HAZ_CORTO_FACTOR]
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	Flags.nuevo()
	Estado.nuevo()
	await cargar(RUTA, true)
	lanzador.tinta = null
	await physics_frame
	var goblins: Array = get_nodes_in_group("goblins").filter(func(n: Node) -> bool: return n is Combate3D)
	for g in goblins:
		(g as Node).set_physics_process(false)
	var cubo: Node3D = null
	for n in get_nodes_in_group("plato_peso"):
		if String(n.get("tipo")) == "cubo":
			cubo = n
	var zonas: Array = [["zona 1, brasero", [_pieza(Z1_BRASERO)], "fire", 1, Z1_FILAS], ["zona 2, cubo", [cubo], "water", 1, Z2_FILAS],
		["zona 3, brasero", [_pieza(Z3_BRASERO)], "fire", 2, Z3_FILAS], ["zona 4, goblins", goblins, "fire", 1, Z4_FILAS]]
	_ok("están las piezas y los goblins", goblins.size() == 2 and zonas.all(func(z: Array) -> bool: return not (z[1] as Array).has(null)), "goblins %d" % goblins.size())
	var solo: int = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("zona="):
			solo = int(a.trim_prefix("zona="))
	for i in zonas.size():
		if solo > 0 and i != solo - 1:
			continue
		var z: Array = zonas[i]
		for l in LARGOS:
			Hechizo.HAZ_CORTO = l[1]
			Hechizo.HAZ_CORTO_FACTOR = l[2]
			var recto: Array = _cuenta(z[1], z[2], "linea_x", 0, z[4])
			var doblado: Array = _cuenta(z[1], z[2], "linea_x", z[3], z[4])
			print("MEDIDA %s · haz de %d: recto %d casillas · con %d Rebote %d casillas %s" % [z[0], l[0], recto.size(), z[3], doblado.size(), str(doblado.slice(0, 8))])
		print("MEDIDA %s · flecha: recta %d casillas · con %d Rebote %d casillas" % [z[0], _cuenta(z[1], z[2], "flecha", 0, z[4]).size(), z[3], _cuenta(z[1], z[2], "flecha", z[3], z[4]).size()])
	Hechizo.HAZ_CORTO = antes[0]
	Hechizo.HAZ_CORTO_FACTOR = antes[1]


## Las casillas de suelo de esas filas desde cuyo centro algún ángulo (de 3 en 3 grados) toca a uno de `objs`.
func _cuenta(objs: Array, elemento: String, forma: String, rebotes: int, filas: Vector2i) -> Array:
	var sellos: Array = [forma]
	for i in range(rebotes):
		sellos.append("rebote")
	var h: Hechizo = lanzador.hechizo_de(_datos(elemento, sellos))
	var salen: Array = []
	for y in range(filas.x, filas.y + 1):
		for x in range(4, 18):              # sin el pasillo de la izquierda
			var c := Vector2i(x, y)
			if not _suelo(c) or (h.haz and not objs.any(func(o: Node3D) -> bool: return Vector2(c - Terreno3D.celda_de(o.global_position)).length() <= float(rebotes + 1) * h.alcance_haz + 1.5)):
				continue            # más lejos que todos los tramos juntos: no puede llegar
			for g in range(0, 360, 3):
				var d := Vector3(cos(deg_to_rad(g)), 0.0, sin(deg_to_rad(g)))
				if (HechizoVivo.prever(h, lanzador, _origen(c), d)["golpes"] as Array).any(func(t: Dictionary) -> bool: return objs.has(t["obj"]) or objs.any(func(o: Node) -> bool: return t["obj"] is Node and o.is_ancestor_of(t["obj"]))):
					salen.append(c)
					break
	return salen
