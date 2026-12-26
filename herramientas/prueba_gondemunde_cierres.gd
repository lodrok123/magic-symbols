extends "res://herramientas/escenario_base.gd"
## 22/12/2026 · ¿SE PUEDE LLEGAR AL PREMIO SIN RESOLVER LA SALA? (Pablo, el lagar: «no hay un bloqueo físico, el puzle es ignorable»; la prueba por casillas no lo veía.)
## Inunda cada sala de Gondemunde a PASO x PASO u con el choque de verdad de la jugadora (`_puede_estar`), desde su entrada y sin tocar nada, y mira a cuánto se queda del cofre
## y si pasa al otro lado de cada reja. No nada (las casillas de agua honda solo cuentan si `Terreno3D.pisable`).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gondemunde_cierres.gd [-- gs_lagar …]
const SALAS_JSON: String = "res://docs/conceptos/gondemunde_subniveles/salas.json"
const PASO: float = 0.2
var _plano: bool = false                   ## `plano` en los argumentos: dibuja el hueco por el que se cuela


func _escenario() -> void:
	var solo: PackedStringArray = OS.get_cmdline_user_args()
	if solo.has("plano"):
		_plano = true
		solo.remove_at(solo.find("plano"))
	var ruta: String = SALAS_JSON
	for i in range(solo.size() - 1, -1, -1):
		if solo[i].begins_with("json="):                 # 25/12: otra lista de salas (GondCerrojos)
			ruta = solo[i].trim_prefix("json=")
			solo.remove_at(i)
	var salas: Array = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	var puesto: String = ""
	var medidas: int = 0
	for s in salas:
		if not solo.is_empty() and not solo.has(String(s["cid"])):
			continue
		if String(s["nivel"]) != puesto:
			Flags.nuevo()
			Estado.nuevo()
			if maqueta != null:
				maqueta.queue_free()
				maqueta = null
				await avanzar(8)
			await cargar("res://escenas/Prueba%s.tscn" % String(s["nivel"]), false)
			puesto = String(s["nivel"])
			await avanzar(40)
		await _sala(s)
		medidas += 1
	_ok("se ha medido alguna sala", medidas > 0, "%d" % medidas)


func _sala(s: Dictionary) -> void:
	var z: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	var o := Vector2i(int(s["x"]), int(s["y"]))
	var w: int = int(s["w"])
	var h: int = int(s["h"])
	var ini := Vector2i(-1, -1)
	for y in range(h - 2, 0, -1):                 # la primera casilla libre junto a la entrada (la de la entrada misma es una salida de nivel: pisarla cambia de mapa)
		for x in w:
			var c: Vector2i = o + Vector2i(x, y)
			if ini.x < 0 and Terreno3D.pisable(c, 0, false, 0, false):
				# 25/12: ni encima de una pieza (el embudo): mientras baja de ella (`_caida_plataforma`) `_puede_estar` da siempre sí y la inundación cruzaba los muros
				colocar_jugador(c)
				await avanzar(6)
				if (jugador.get("_caida_plataforma") as Dictionary).is_empty() and not bool(jugador.get("nadando")) and jugador.global_position.y - Terreno3D.y_pies(c) < 0.2:
					ini = c
				else:
					print("  arranque en ", c - o, " descartado: está encima de una pieza o bajando de ella")
		if ini.x >= 0:
			break
	colocar_jugador(ini)
	await avanzar(6)
	jugador.set_physics_process(false)
	jugador.set_process(false)
	var y0: float = jugador.global_position.y
	var origen: Vector3 = jugador.global_position
	var vistos: Dictionary = {Vector2i.ZERO: true}
	var cola: Array = [Vector2i.ZERO]
	var i: int = 0
	while i < cola.size():
		var k: Vector2i = cola[i]
		i += 1
		# el choque de la jugadora depende de dónde está (casilla y altura): se la pone en cada punto antes de mirar los de al lado
		# 25/12: la MISMA cuenta que `p`: con otra, el redondeo dejaba un punto del filo «fuera» al llegar y «dentro» al salir, y se cruzaba la reja
		jugador.position = origen + Vector3(k.x * PASO, 0.0, k.y * PASO)
		jugador.position.y = y0
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = k + d
			if vistos.has(n):
				continue
			var p := origen + Vector3(n.x * PASO, 0.0, n.y * PASO)
			p.y = y0
			var c: Vector2i = Terreno3D.celda_de(p) - o
			if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h - 1:
				continue
			if _quema(Terreno3D.celda_de(p)):
				continue                       # 25/12: las brasas encendidas (cocinas) cierran el paso: quemarse no es llegar
			if not bool(jugador.call("_puede_estar", p)):
				continue
			vistos[n] = true
			cola.append(n)
	jugador.position = origen
	jugador.set_physics_process(true)
	jugador.set_process(true)
	var celdas: Dictionary = {}
	for k in vistos:
		celdas[Terreno3D.celda_de(origen + Vector3(k.x * PASO, 0.0, k.y * PASO)) - o] = true
	var info: Array = []
	for l in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % String(s["nivel"])).split("\n"):
		if not l.begins_with("; pieza " + String(s["pref"])):
			continue
		var t: PackedStringArray = l.split(" ", false)
		if t[3] != "cofre" and t[3] != "puerta":
			continue
		var nodo: Node3D = z.nodo(t[2]) as Node3D
		var c: Vector2i = Vector2i(int(t[4]), int(t[5])) - o
		if t[3] == "puerta":
			# se pasa si hay sitios alcanzados a los DOS lados de la hoja, dentro de su casilla o pegados a ella
			var eje := Vector2(0.0, 1.0) if absf(sin(nodo.rotation.y)) < 0.5 else Vector2(1.0, 0.0)
			var lados: Dictionary = {}
			for k in vistos:
				var q := Vector2(origen.x + k.x * PASO - nodo.global_position.x, origen.z + k.y * PASO - nodo.global_position.z)
				var fondo: float = q.dot(eje)
				if absf(q.dot(Vector2(eje.y, eje.x))) < 1.3 and absf(fondo) > 0.5 and absf(fondo) < 2.0:
					lados[signf(fondo)] = true
			var pasa: bool = lados.size() == 2
			info.append("%s %s %s" % [t[2], c, "SE PASA AL OTRO LADO" if pasa else "cerrada"])
			if pasa and _plano:
				_plano_fino(vistos, origen, nodo.global_position)
			_ok("%s: la reja %s cierra" % [s["cid"], t[2]], not pasa)
			continue
		var mejor: float = INF
		if nodo != null and nodo.is_inside_tree():
			for k in vistos:
				var p: Vector3 = origen + Vector3(k.x * PASO, 0.0, k.y * PASO)
				mejor = minf(mejor, Vector2(p.x - nodo.global_position.x, p.z - nodo.global_position.z).length())
		var usa: bool = nodo != null and not l.contains("aparece_si=") and not l.contains("abre_si=") and not l.contains(" sello=")
		info.append("%s a %.2f u (E llega a %.2f)%s" % [t[2], mejor, Puzle3D.ALCANCE_COFRE, "" if usa else " · aparece, se abre al resolver o es la llegada"])
		_ok("%s: al cofre no se llega sin resolver" % s["cid"], not usa or mejor > Puzle3D.ALCANCE_COFRE, "a %.2f u" % mejor)
	if String(s.get("tipo", "")) == "paso":
		# una sala de paso: a su salida de arriba (la casilla abierta de la primera fila) no se llega sin resolverla
		for x in w:
			if "#" != String((s["plano"] as Array)[0])[x]:
				var arriba: bool = false
				for k in vistos:
					var ce: Vector2i = Terreno3D.celda_de(origen + Vector3(k.x * PASO, 0.0, k.y * PASO)) - o
					if ce == Vector2i(x, 0) and origen.z + k.y * PASO < Terreno3D.centro_de(o + Vector2i(x, 0)).z - 0.5:
						arriba = true
				_ok("%s: a la salida de arriba no se llega sin resolver" % s["cid"], not arriba)
	var dib: Array = []
	for y in h:
		var f: String = ""
		for x in w:
			f += "o" if celdas.has(Vector2i(x, y)) else "·"
		dib.append(f)
	print("  [%s] desde %s · %s\n     %s" % [s["cid"], ini - o, " | ".join(info), "\n     ".join(dib)])


func _quema(c: Vector2i) -> bool:
	for br in get_nodes_in_group("brasas_suelo"):
		if bool(br.call("encendida", c)):
			return true
	return false


## El hueco por el que se cuela, a la escala de PASO: `o` = la jugadora cabe, `X` = el centro de la reja.
func _plano_fino(vistos: Dictionary, origen: Vector3, p: Vector3) -> void:
	var r: int = int(3.6 / PASO)
	var k0 := Vector2i(roundi((p.x - origen.x) / PASO), roundi((p.z - origen.z) / PASO))
	for y in range(-r, r + 1):
		var f: String = ""
		for x in range(-r, r + 1):
			f += "X" if x == 0 and y == 0 else ("o" if vistos.has(k0 + Vector2i(x, y)) else "·")
		print("     %s" % f)
