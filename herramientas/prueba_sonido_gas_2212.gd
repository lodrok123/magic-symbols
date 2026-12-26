extends SceneTree
## 22/12/2026 (bloque «sonido-gas»): los sonidos del Lanzador3D, de las reacciones sin cuerpo y de la gotera, y el ambiente de la cueva.
##   python turno.py sonido_gas 300 -- --fixed-fps 30 --script res://herramientas/prueba_sonido_gas_2212.gd

var _fallos: int = 0


func _ok(que: String, bien: bool, detalle: String = "") -> void:
	print(("ok     " if bien else "FALLO  ") + que + ("  [" + detalle + "]" if detalle != "" else ""))
	if not bien:
		_fallos += 1


func _voces() -> Array:
	var r: Array = []
	for n in root.get_children():
		if n is AudioStreamPlayer3D and (n as Node).get_script() == Sfx.Voz3D:
			r.append(n)
	return r


func _initialize() -> void:
	await process_frame
	var mundo := Node3D.new()
	root.add_child(mundo)
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	Sfx.REGISTRAR = true

	# 1. Sonidos del lanzador (que cuelga del origen): nacen a la altura del pecho de la jugadora.
	var pj := Node3D.new()
	mundo.add_child(pj)
	pj.global_position = Vector3(60, 0, 60)
	var lz := Lanzador3D.new()
	lz.jugador = pj
	mundo.add_child(lz)
	_ok("1 el lanzador está en el origen del mundo", lz.global_position.length() < 0.01)
	var antes: int = _voces().size()
	Sfx.play(lz, "recarga_lista")
	var vs: Array = _voces()
	var p: AudioStreamPlayer3D = vs.back() as AudioStreamPlayer3D if vs.size() > antes else null
	_ok("1 Sfx.play(lanzador) suena en la jugadora, no en (0,0,0)", p != null and p.global_position.distance_to(pj.global_position + Vector3(0, 1.1, 0)) < 0.01, str(p.global_position if p != null else Vector3.INF))
	_ok("1 y su bus no es el Ocluido", p != null and String(p.bus) != "Ocluido", String(p.bus) if p != null else "")
	Sfx._ultima.clear()
	var b: Node = Sfx.bucle(lz, "latido")
	_ok("1 Sfx.bucle(lanzador) también", b is AudioStreamPlayer3D and (b as AudioStreamPlayer3D).global_position.distance_to(pj.global_position) < 2.0, str((b as Node3D).global_position if b != null else Vector3.INF))
	Sfx.parar(b)
	# una posición pasada a mano sigue mandando
	Sfx._ultima.clear()
	Sfx.play_en(lz, "recarga_lista", Vector3(5, 0, 5))
	vs = _voces()
	_ok("1 una posición a mano manda", (vs.back() as Node3D).global_position.distance_to(Vector3(5, 0, 5)) < 0.01)
	# sin jugadora: donde esté el lanzador
	var lz2 := Lanzador3D.new()
	mundo.add_child(lz2)
	_ok("1 sin jugadora, donde esté el lanzador", lz2.donde_suena().distance_to(lz2.global_position) < 0.01)

	# 2. Reacción con cuerpo null: suena en su punto.
	Sfx._ultima.clear()
	var punto: Vector3 = Vector3(60, 0, 63)
	var n0: int = _voces().size()
	var fila: Dictionary = ReaccionesVfx3D.reproducir("prendido", punto, null, mundo)
	vs = _voces()
	_ok("2 reacción sin cuerpo: hay fila con sonido", String(fila.get("sfx", "")) != "", str(fila.get("sfx", "")))
	_ok("2 y nace en su punto (< 0,5 u)", vs.size() > n0 and (vs.back() as Node3D).global_position.distance_to(punto) < 0.5, str((vs.back() as Node3D).global_position if vs.size() > n0 else Vector3.INF))

	# 3. Solo la trampa de fuego avisa con la carga de fuego: ni la gotera de agua ni las demás.
	for elem in ["agua", "hielo", "fuego"]:
		Sfx.vaciar_registro()
		Sfx._ultima.clear()
		var t := TrampaDragon3D.new()
		t.elemento = elem
		mundo.add_child(t)
		t._cambiar_fase(TrampaDragon3D.Fase.AVISO)
		var n: int = Sfx.veces("fuego_carga")
		_ok("3 aviso de la trampa de %s: fuego_carga %s" % [elem, "suena" if elem == "fuego" else "no suena"], (n > 0) == (elem == "fuego"), str(n))
		t.queue_free()

	# 4. Ambiente: luz vacía de Zonas3D → manda la zona_luz del mapa (cueva).
	var gm := GDScript.new()
	gm.source_code = "extends Node\nvar zona_luz: String = 'cueva'\n"
	gm.reload()
	var gz := GDScript.new()
	gz.source_code = "extends Node\nfunc luz_actual() -> String:\n\treturn ''\n"
	gz.reload()
	var mapa := Node.new()
	mapa.set_script(gm)
	var zonas := Node.new()
	zonas.name = "Zonas3D"
	zonas.set_script(gz)
	mapa.add_child(zonas)
	root.add_child(mapa)
	var amb: AmbienteZona = AmbienteZona.montar(mapa)
	amb.paso(0.1)
	_ok("4 luz vacía + zona_luz cueva = ambiente de cueva", amb.tipo_actual == "cueva", amb.tipo_actual)
	mapa.set("zona_luz", "bosque")
	amb.paso(0.1)
	_ok("4 con zona_luz bosque sigue siendo bosque", amb.tipo_actual == "bosque", amb.tipo_actual)

	print("FALLOS: ", _fallos)
	quit(1 if _fallos > 0 else 0)
