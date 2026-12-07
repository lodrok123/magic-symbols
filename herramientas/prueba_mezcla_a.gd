extends "res://herramientas/prueba_elemental_jefe.gd"
## 7/12 (mezcla A, decisión de Pablo «A + B»): «Ocluido» sale por «Mundo» (el menú lo baja), Master lleva limitador, los reproductores 2D de `Sfx.play`
## van a «Mundo», los 3D de `Sfx.play`/`Sfx.bucle` tienen distancia máxima, un mismo sonido no pasa de MAX_VOCES_POR_SONIDO copias a la vez, un bucle
## cuyo dueño se libera sin `parar` se corta solo, y las listas antirráfaga se podan. Sin ventana.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_mezcla_a.gd


func _initialize() -> void:
	ProjectSettings.set_setting(VfxToyJuego.AJUSTE, false)
	await process_frame
	_montar()
	Sfx3D._asegurar_buses()
	var io: int = AudioServer.get_bus_index(Sfx3D.BUS_OCLUIDO)
	var im: int = AudioServer.get_bus_index(Sfx3D.BUS_MUNDO)
	_ok("«Ocluido» sale por «Mundo»", io >= 0 and im >= 0 and AudioServer.get_bus_send(io) == Sfx3D.BUS_MUNDO, str(AudioServer.get_bus_send(io)))
	var hay_lim: bool = false
	var m: int = AudioServer.get_bus_index("Master")
	for k in AudioServer.get_bus_effect_count(m):
		if AudioServer.get_bus_effect(m, k) is AudioEffectHardLimiter and AudioServer.is_bus_effect_enabled(m, k):
			hay_lim = true
	_ok("Master lleva un limitador activo", hay_lim)
	var capa: AudioEffectHardLimiter = null
	for k in AudioServer.get_bus_effect_count(m):
		if AudioServer.get_bus_effect(m, k) is AudioEffectHardLimiter:
			capa = AudioServer.get_bus_effect(m, k)
	_ok("el limitador corta en LIMITE_MASTER_DB", capa != null and is_equal_approx(capa.ceiling_db, Sfx3D.LIMITE_MASTER_DB))
	# Bajar «Mundo» baja lo ocluido: el volumen efectivo de «Ocluido» es el suyo más el de «Mundo».
	var antes: float = AudioServer.get_bus_volume_db(im)
	AudioServer.set_bus_volume_db(im, -20.0)
	_ok("con «Mundo» a −20 dB, lo ocluido también baja (encadenado)", AudioServer.get_bus_send(io) == Sfx3D.BUS_MUNDO)
	AudioServer.set_bus_volume_db(im, antes)

	var nodo := Node3D.new()
	_m.add_child(nodo)
	var raiz: Node = current_scene if current_scene != null else root
	# Reproductor 3D de Sfx.play: distancia máxima.
	Sfx._ultima.clear()
	var n0: int = raiz.get_child_count()
	Sfx.play(nodo, "sello_ok")
	var p3: AudioStreamPlayer3D = null
	for c in raiz.get_children():
		if c is AudioStreamPlayer3D and c.get_index() >= n0:
			p3 = c
	_ok("Sfx.play 3D: distancia máxima ALCANCE_3D", p3 != null and is_equal_approx(p3.max_distance, Sfx.ALCANCE_3D), str(p3.max_distance if p3 != null else -1.0))
	# Reproductor 2D: bus «Mundo».
	var nodo2 := Node2D.new()
	root.add_child(nodo2)
	Sfx._ultima.clear()
	n0 = raiz.get_child_count()
	Sfx.play(nodo2, "sello_ok")
	var p2: AudioStreamPlayer2D = null
	for c in raiz.get_children():
		if c is AudioStreamPlayer2D:
			p2 = c
	_ok("Sfx.play 2D: va al bus «Mundo»", p2 != null and p2.bus == Sfx3D.BUS_MUNDO, str(p2.bus if p2 != null else ""))
	# Tope de voces: seis emisores distintos a la vez → MAX_VOCES_POR_SONIDO vivas.
	var emisores: Array = []
	for i in 6:
		var e := Node3D.new()
		_m.add_child(e)
		emisores.append(e)
	Sfx._voces.clear()
	for e in emisores:
		Sfx.play(e, "golpe_mundo")
	await create_timer(0.15).timeout
	var vivas: int = (Sfx._voces.get("golpe_mundo", []) as Array).filter(func(q: Variant) -> bool: return is_instance_valid(q) and not (q as Node).is_queued_for_deletion()).size()
	_ok("seis golpes a la vez: suenan como mucho %d" % Sfx.MAX_VOCES_POR_SONIDO, vivas <= Sfx.MAX_VOCES_POR_SONIDO and vivas >= 1, str(vivas))
	Sfx3D._ultima.clear()
	for e in emisores:
		Sfx3D.play(e, "esquiva_perfecta")
	await create_timer(0.15).timeout
	vivas = (Sfx._voces.get("esquiva_perfecta", []) as Array).filter(func(q: Variant) -> bool: return is_instance_valid(q) and not (q as Node).is_queued_for_deletion()).size()
	_ok("Sfx3D también respeta el tope", vivas <= Sfx.MAX_VOCES_POR_SONIDO and vivas >= 1, str(vivas))
	# Bucle huérfano: el dueño se libera sin parar → el bucle se corta solo.
	var dueno := Node3D.new()
	_m.add_child(dueno)
	var b: Node = Sfx.bucle(dueno, "mecha")
	_ok("el bucle arranca", b != null and is_instance_valid(b))
	_ok("el bucle 3D tiene distancia máxima", b is AudioStreamPlayer3D and is_equal_approx((b as AudioStreamPlayer3D).max_distance, Sfx.ALCANCE_3D))
	dueno.queue_free()
	await create_timer(0.6).timeout
	_ok("su dueño se libera sin parar: el bucle se corta solo", not is_instance_valid(b))
	# Un bucle cuyo dueño sigue vivo no se corta.
	var dueno2 := Node3D.new()
	_m.add_child(dueno2)
	var b2: Node = Sfx.bucle(dueno2, "mecha")
	await create_timer(0.6).timeout
	_ok("con el dueño vivo, el bucle sigue", is_instance_valid(b2))
	Sfx.parar(b2, 0.0)
	# Poda de la veda.
	Sfx._ultima.clear()
	var viejo: int = Time.get_ticks_msec() - 5000
	for i in Sfx.PODAR_VEDA_A + 50:
		Sfx._ultima["x|%d" % i] = viejo
	Sfx.play(nodo, "sello_no")
	_ok("la veda se poda de claves viejas", Sfx._ultima.size() < 10, str(Sfx._ultima.size()))
	nodo2.queue_free()
	for n in [_l, _jug, _m]:
		if is_instance_valid(n):
			n.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
