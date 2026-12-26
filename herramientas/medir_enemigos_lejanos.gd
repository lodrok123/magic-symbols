extends "res://herramientas/escenario_base.gd"
## 20/12/2026 · ENEMIGOS LEJANOS DORMIDOS (punto 4 de la optimización: `Combate3D.DORMIR_LEJANOS`). Sin ventana vale (es CPU):
##   godot --headless --path . -s res://herramientas/medir_enemigos_lejanos.gd -- [escena=res://escenas/Bosque01C.tscn]
## 1) Mide 3 s de tiempo de física y de proceso sin dormir y con los lejanos dormidos.
## 2) Comprueba que despiertan: con un ruido, con un golpe, y al llevar a la jugadora a su lado (y que entonces la ven).

func _escenario() -> void:
	kit_de_pruebas = false
	var escena: String = "res://escenas/Bosque01C.tscn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("escena="):
			escena = a.substr(7)
	Combate3D.DORMIR_LEJANOS = false
	await cargar(escena, false, 4800)
	if maqueta == null:
		return
	var enemigos: Array = []
	for n in root.find_children("*", "Area3D", true, false):
		if n is Combate3D and not (n as Combate3D).muerto:
			enemigos.append(n)
	await avanzar_s(2.0)
	var base: Array = await _medir(3.0)
	Combate3D.DORMIR_LEJANOS = true
	await avanzar_s(1.0)
	var dormidos: Array = enemigos.filter(func(e): return (e as Combate3D).dormido)
	var con: Array = await _medir(3.0)
	print("@@ENE %s: %d enemigos, %d dormidos · física %.2f → %.2f ms · proceso %.2f → %.2f ms (medias por fotograma)" % [escena.get_file(), enemigos.size(),
		dormidos.size(), base[0], con[0], base[1], con[1]])
	_ok("hay enemigos lejanos dormidos", enemigos.is_empty() or not dormidos.is_empty(), "%d de %d" % [dormidos.size(), enemigos.size()])
	if dormidos.size() < 3:
		print("FALLOS: %d" % _fallos)
		return
	# Un ruido lo despierta.
	var a: Combate3D = dormidos[0]
	a.oir(a.global_position + Vector3(1, 0, 0), 30.0)
	await avanzar_s(0.2)
	_ok("un ruido lo despierta", not a.dormido, "estado %s" % a.estado)
	# Un golpe lo despierta.
	var b: Combate3D = dormidos[1]
	b.recibir_golpe_cuerpo(Vector3.RIGHT, 1.0, 4.0)
	await avanzar_s(0.2)
	_ok("un golpe lo despierta", not b.dormido)
	# La jugadora a su lado: despierta y la ve.
	var c: Combate3D = dormidos[2]
	var jug: Node3D = maqueta.get("_jugador") as Node3D
	jug.global_position = c.global_position + Vector3(2.5, 0, 0)
	await avanzar_s(1.0)
	_ok("despierta al acercarse ella", not c.dormido)
	_ok("y la ve", c.objetivo != null or c.estado != "patrulla", "estado %s" % c.estado)
	print("FALLOS: %d" % _fallos)


func _medir(s: float) -> Array:
	var fis: float = 0.0
	var pro: float = 0.0
	var n: int = 0
	var fin: int = Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < fin:
		await process_frame
		fis += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		pro += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		n += 1
	return [fis / maxf(1.0, n), pro / maxf(1.0, n)]
