extends SceneTree
## 19/12/2026 · EL BOSQUE 02 Y MONTE SUMICIO, ENLAZADOS POR UN CAMINO (Pablo: «enlaza el bosque 02 de forma natural con monte sumicio. Crea un camino hacia monte sumicio
## que enlace naturalmente con el otro nivel»). En el prototipo del Bosque 02 la salida está al final de la subida que hay tras el portón de leño (no pegada a él);
## se usa andando, se llega a Monte Sumicio al pie de su camino mirando al norte, y bajando ese camino (la salida `a_fraga`, que se pisa) se vuelve al prototipo,
## a la llegada de arriba de la subida.
##   godot --headless --path . --script res://herramientas/prueba_subida_sumicio.gd

const ESPERA_MS: int = 120000
const NIVEL := "Bosque02Prototipo01"

var _fallos: int = 0


func _ok(nombre: String, bien: bool, info: String = "") -> void:
	print(("OK    " if bien else "FALLO ") + nombre + "  " + info)
	if not bien:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var escena: Node = (load(Niveles.escena_de(NIVEL)) as PackedScene).instantiate()
	root.add_child(escena)
	current_scene = escena
	await _esperar_lista(escena)
	# 1 · la subida del Bosque 02
	var sa: SalidaNivel3D = _salida("a_salida_2")
	_ok("1 el prototipo tiene la salida a Monte Sumicio", sa != null and sa.destino == "MonteSumicio:desde_fraga", sa.destino if sa != null else "")
	if sa == null:
		return _fin()
	var c_sal: Vector2i = sa.celdas[0]
	var porton: Node3D = null
	for n in get_nodes_in_group("puzle_pieza") + _todos(current_scene):
		if n is Node3D and String(n.name).ends_with("_porton"):
			porton = n
	var c_por: Vector2i = Terreno3D.celda_de(porton.global_position) if porton != null else Vector2i(-99, -99)
	_ok("1 la salida está al final de un camino al norte del portón (no pegada a él)", porton != null and c_sal.y < c_por.y - 10, "salida %s · portón %s" % [str(c_sal), str(c_por)])
	_ok("1 la salida se pisa y lleva el rótulo «Monte Sumicio»", sa.modo == SalidaNivel3D.MODO_PISAR and sa.rotulo == "Monte_Sumicio", "%s · %s" % [sa.modo, sa.rotulo])
	var lleg: Node = Niveles._entrada(self, "llegada_sumicio")
	_ok("1 la llegada de vuelta está justo debajo de la salida, mirando camino abajo", lleg != null and (lleg.get("celda") as Vector2i).y > c_sal.y \
		and (lleg.get("celda") as Vector2i).distance_to(c_sal) <= 3.0 and lleg.call("dir_celda") == Vector2i(0, 1),
		"%s · mira %s" % [str(lleg.get("celda")), str(lleg.call("dir_celda"))] if lleg != null else "")
	# 2 · subir andando: pisar la salida
	if not await _pisar(c_sal, "MonteSumicio", "2 al pisar la salida de arriba se llega a Monte Sumicio"):
		return _fin()
	var e: Node = Niveles._entrada(self, "desde_fraga")
	var j: Node3D = Niveles._jugador(self) as Node3D
	_ok("2 aparece al pie del camino de tierra (desde_fraga), mirando al norte", e != null and j != null and Terreno3D.celda_de(j.global_position).distance_to(e.get("celda")) <= 1.5 \
		and e.call("dir_celda") == Vector2i(0, -1), str(Terreno3D.celda_de(j.global_position)) if j != null else "")
	for _k in range(40):
		await process_frame
	_ok("2 no se vuelve sola al llegar", not Niveles.en_curso and String(current_scene.get("nivel")) == "MonteSumicio")
	var bajada: SalidaNivel3D = _salida("a_fraga")
	_ok("2 la bajada del camino vuelve al prototipo del Bosque 02, a la llegada de la subida", bajada != null and bajada.destino == NIVEL + ":llegada_sumicio" \
		and bajada.modo == SalidaNivel3D.MODO_PISAR, bajada.destino if bajada != null else "sin salida a_fraga")
	if bajada == null:
		return _fin()
	var c_baj: Vector2i = bajada.celdas[0]
	_ok("2 la bajada está al sur de la llegada (camino abajo)", c_baj.y > (e.get("celda") as Vector2i).y, "%s / %s" % [str(c_baj), str(e.get("celda"))])
	# 3 · bajar andando: de vuelta al Bosque 02
	if not await _pisar(c_baj, NIVEL, "3 al bajar el camino se vuelve al Bosque 02"):
		return _fin()
	var l2: Node = Niveles._entrada(self, "llegada_sumicio")
	var j2: Node3D = Niveles._jugador(self) as Node3D
	_ok("3 aparece arriba de la subida (llegada_sumicio)", l2 != null and j2 != null and Terreno3D.celda_de(j2.global_position).distance_to(l2.get("celda")) <= 1.5,
		str(Terreno3D.celda_de(j2.global_position)) if j2 != null else "")
	_fin()


## Pone a la jugadora en `c` (una casilla de salida) y espera al viaje hasta `nivel`.
func _pisar(c: Vector2i, nivel: String, nombre: String) -> bool:
	var j: Jugador3D = Niveles._jugador(self) as Jugador3D
	for _k in range(10):
		await process_frame
	var p: Vector3 = Terreno3D.centro_de(c, Terreno3D.y_pies(c))
	j.position = p
	j.pj.position = p
	j.vy = 0.0
	var t0: int = Time.get_ticks_msec()
	while not Niveles.en_curso and Time.get_ticks_msec() - t0 < 5000:
		await process_frame
	while Niveles.en_curso and Time.get_ticks_msec() - t0 < ESPERA_MS:
		await process_frame
	for _k in range(30):
		await process_frame
	var llego: bool = current_scene != null and String(current_scene.get("nivel")) == nivel
	_ok(nombre, llego, "%s en %.1f s" % [current_scene.scene_file_path.get_file() if current_scene != null else "nada", (Time.get_ticks_msec() - t0) / 1000.0])
	return llego


func _salida(id: String) -> SalidaNivel3D:
	for s in get_nodes_in_group("salida_nivel"):
		if is_instance_valid(s) and String(s.name) == id and (s as Node).is_inside_tree():
			return s as SalidaNivel3D
	return null


func _todos(n: Node) -> Array:
	var r: Array = []
	for h in n.get_children():
		r.append(h)
		r.append_array(_todos(h))
	return r


func _fin() -> void:
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _esperar_lista(escena: Node) -> void:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ESPERA_MS and not Niveles._lista(self, escena):
		await process_frame
	for _k in range(30):
		await process_frame
