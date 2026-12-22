extends SceneTree
## 22/12/2026 (revisión de SFX en partida): de cerca, un sonido 3D suena al dB del catálogo + Voz3D.REFUERZO y nunca más, y entre dos sonidos se mantiene la
## diferencia del catálogo. Mide el nivel que sale de verdad del motor (captura en un bus propio) y mira que Sfx, Sfx3D y los bucles usan ese reproductor.
##   godot --headless --path . --script res://herramientas/prueba_sfx_volumen_cerca.gd

var _fallos: int = 0
var _cap := AudioEffectCapture.new()
var _mundo := Node3D.new()


func _ok(que: String, bien: bool, detalle: String = "") -> void:
	print(("ok     " if bien else "FALLO  ") + que + ("  [" + detalle + "]" if detalle != "" else ""))
	if not bien:
		_fallos += 1


func _initialize() -> void:
	await process_frame
	root.add_child(_mundo)
	var cam := Camera3D.new()
	_mundo.add_child(cam)
	cam.current = true
	var oido := AudioListener3D.new()
	_mundo.add_child(oido)
	oido.make_current()
	_cap.buffer_length = 2.0
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, "Medida")
	AudioServer.add_bus_effect(AudioServer.bus_count - 1, _cap)

	# 1. Lo que sale del motor.
	var a24: float = await _nivel(-24.0, 0.05)
	var a8: float = await _nivel(-8.0, 0.05)
	var a19: float = await _nivel(19.0, 0.05)
	_ok("1 en la jugadora, −24 y −8 dB del catálogo se llevan 16", absf((a8 - a24) - 16.0) < 0.7, "%.1f" % (a8 - a24))
	_ok("1 y +19 suena 27 dB por encima de −8 (el motor ya no corta en +3)", absf((a19 - a8) - 27.0) < 0.7, "%.1f" % (a19 - a8))
	var lejos: float = await _nivel(-8.0, 20.0)
	_ok("1 a 20 u suena bastante más bajo que al lado", a8 - lejos > 8.0, "%.1f" % (a8 - lejos))

	# 2. Los tres caminos usan el reproductor, y el techo sigue al volumen mientras suena.
	var nodo := Node3D.new()
	_mundo.add_child(nodo)
	var Voz: Script = Sfx.Voz3D
	Sfx.play(nodo, "recarga_lista")
	var p: AudioStreamPlayer3D = _ultimo(Voz)
	_ok("2 Sfx.play: techo = catálogo + refuerzo", p != null and is_equal_approx(p.max_db, p.volume_db + float(Voz.get("REFUERZO"))), str(p.max_db if p != null else INF))
	Sfx3D.play(nodo, "paso_hierba")
	p = _ultimo(Voz)
	_ok("2 Sfx3D.play: lo mismo", p != null and is_equal_approx(p.max_db, p.volume_db + float(Voz.get("REFUERZO"))), str(p.max_db if p != null else INF))
	var b := Sfx.bucle(nodo, "latido") as AudioStreamPlayer3D
	b.volume_db = -30.0
	await process_frame
	await process_frame
	_ok("2 Sfx.bucle: si le bajan el volumen, el techo baja con él", is_equal_approx(b.max_db, -30.0 + float(Voz.get("REFUERZO"))), str(b.max_db))
	Sfx.parar(b)

	# 3. La sala despejada suena una vez aunque la pidan el vigía y el fin del combate.
	Sfx.REGISTRAR = true
	Sfx.vaciar_registro()
	Sfx._ultima.clear()
	Logros3D._ms_sala = -99999
	Logros3D.reproducir("sala_limpia", Vector3(60, 0, 60), null, _mundo)
	Logros3D.sonar_sala(nodo)
	await create_timer(Logros3D.RESPIRO_SALA + 0.15, true, false, true).timeout
	_ok("3 «sala_limpia» suena una sola vez", Sfx.veces("resolucion_sala") == 1 and Sfx.veces("sala_limpia") == 0, str(Sfx.CONTEO))
	p = _ultimo(Voz)
	_ok("3 y en el oído, no a 85 u", p != null and p.global_position.length() < 2.0, str(p.global_position if p != null else Vector3.INF))
	Logros3D.reproducir("paso_puzle", Vector3(4, 0, 0), null, _mundo)
	p = _ultimo(Voz)
	_ok("3 un logro sin pieza suena en su punto", p != null and p.global_position.distance_to(Vector3(4, 0, 0)) < 0.1, str(p.global_position if p != null else Vector3.INF))
	Logros3D.restaurar_tiempo()
	print("FALLOS: ", _fallos)
	quit(1 if _fallos > 0 else 0)


func _ultimo(voz: Script) -> AudioStreamPlayer3D:
	var u: AudioStreamPlayer3D = null
	for n in root.get_children():
		if n is AudioStreamPlayer3D and (n as Node).get_script() == voz:
			u = n
	return u


## dB de un tono de 1 kHz pedido a `db` y a `d` u, medido a la salida.
func _nivel(db: float, d: float) -> float:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 48000
	var datos := PackedByteArray()
	datos.resize(48000 * 4)
	for i in 48000 * 2:
		datos.encode_s16(i * 2, int(sin(TAU * 1000.0 * i / 48000.0) * 1000.0))
	w.data = datos
	var p: AudioStreamPlayer3D = Sfx.Voz3D.new()
	p.stream = w
	p.volume_db = db
	p.unit_size = 10.0
	p.max_distance = Sfx.ALCANCE_3D
	p.bus = "Medida"
	_mundo.add_child(p)
	p.global_position = Vector3(0, 0, -d)
	p.play()
	await create_timer(0.35).timeout
	_cap.clear_buffer()
	await create_timer(0.35).timeout
	var f: PackedVector2Array = _cap.get_buffer(_cap.get_frames_available())
	var s: float = 0.0
	for v in f:
		s += v.length_squared()
	p.queue_free()
	await process_frame
	return 10.0 * log(s / maxf(f.size(), 1.0) + 1e-14) / log(10.0)
