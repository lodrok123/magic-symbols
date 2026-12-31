extends "res://herramientas/escenario_base.gd"
## 31/12/2026 (MS-824 y MS-823). Dónde nacen los sonidos de sellos y libro con la jugadora lejos del origen del mundo, y a qué suena el ambiente de la Cueva de
## Terra Fina. Sin ventana:
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_sonido_libro.gd
## Se mide la posición del AudioStreamPlayer3D que de verdad se crea, llamando al grimorio y al libro del juego (no a `Sfx.play` a mano).

const CARPETA_PARTIDA: String = "user://prueba_sonido_libro/"
const PECHO: Vector3 = Vector3(0.0, 1.1, 0.0)


func _voces() -> Array:
	return root.find_children("*", "AudioStreamPlayer3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == Sfx.Voz3D)


## Hace `accion` y devuelve los reproductores de `Sfx` que han nacido con ella.
func _nuevas(accion: Callable) -> Array:
	Sfx._ultima.clear()
	var antes: Array = _voces()
	accion.call()
	return _voces().filter(func(n: Node) -> bool: return not antes.has(n))


## `nombre` suena una vez y nace en `sitio` (a menos de `tol` u).
func _mide(que: String, nombre: String, accion: Callable, sitio: Vector3, tol: float = 0.05) -> void:
	Sfx.vaciar_registro()
	var vs: Array = _nuevas(accion)
	var p: AudioStreamPlayer3D = vs.back() as AudioStreamPlayer3D if not vs.is_empty() else null
	if p == null or Sfx.veces(nombre) < 1:
		_ok(que + ": suena «%s»" % nombre, false, "no ha nacido ningún reproductor (%s)" % str(Sfx.CONTEO))
		return
	var cam: Camera3D = root.get_camera_3d()
	var d: float = p.global_position.distance_to(sitio)
	_ok(que + ": «%s» nace en su sitio" % nombre, d <= tol,
		"nace en %s, a %.2f u del sitio, a %.1f u de (0,0,0), a %.1f u de la cámara (alcance %.0f), bus %s" % [str(p.global_position.snappedf(0.01)), d,
			p.global_position.length(), p.global_position.distance_to(cam.global_position) if cam != null else -1.0, p.max_distance, String(p.bus)])


func _ambiente() -> AmbienteZona:
	return maqueta.get_node_or_null("AmbienteZona") as AmbienteZona


func _escenario() -> void:
	Partida.carpeta = CARPETA_PARTIDA
	Flags.nuevo()
	Estado.nuevo()
	Sfx.REGISTRAR = true
	await cargar("res://escenas/TerrafinaC.tscn", true)
	if maqueta == null or jugador == null:
		_ok("0 la Cueva de Terra Fina carga", false)
		return

	# --- MS-823: ambiente de la cueva.
	var amb: AmbienteZona = _ambiente()
	var zonas: Node = maqueta.get_node_or_null("Zonas3D")
	_ok("1 la cueva tiene ambiente y zonas", amb != null and zonas != null)
	if amb != null and zonas != null:
		amb.paso(0.1)
		_ok("1 en la Cueva de Terra Fina el ambiente es «cueva»", amb.tipo_actual == "cueva", amb.tipo_actual)
		var luces: Array = (zonas.get("zonas") as Array).map(func(z: Dictionary) -> String: return String(z.get("luz", "")))
		_ok("1 y la luz de las zonas sigue vacía", String(zonas.call("luz_actual")) == "" and String(zonas.get("_defecto")) == "" and luces.all(func(l: String) -> bool: return l == ""),
			"actual «%s», defecto «%s», zonas %s" % [zonas.call("luz_actual"), zonas.get("_defecto"), str(luces)])

	# --- MS-824: grimorio y libro, con la jugadora lejos del origen.
	var libro: Node = null
	for n in root.find_children("*", "", true, false):
		var s: Script = n.get_script() as Script
		if s != null and s.resource_path.ends_with("/spellbook.gd"):
			libro = n
			break
	_ok("2 la escena tiene libro", libro != null)
	_ok("2 la jugadora está a más del alcance de (0,0,0) y el lanzador en el origen", jugador.global_position.length() > Sfx.ALCANCE_3D and lanzador.global_position.length() < 0.01,
		"jugadora %s (%.1f u), lanzador %s" % [str(jugador.global_position.snappedf(0.01)), jugador.global_position.length(), str(lanzador.global_position)])
	var pecho: Vector3 = jugador.global_position + PECHO
	_mide("3 trazo demasiado corto (grimorio)", "sello_no", func() -> void: lanzador.add_gesture([PackedVector2Array([Vector2.ZERO, Vector2(1, 0)])], Vector2.ZERO), pecho)
	_mide("3 sello aceptado", "sello_ok", func() -> void: Sfx.play(lanzador, "sello_ok"), pecho)
	if libro != null:
		_mide("4 abrir el libro", "libro_abre", func() -> void: libro.call("_toggle"), pecho)
		_mide("4 pasar de página", "pagina", func() -> void: libro.call("_cambiar_pagina_ya", 1), pecho)
		_mide("4 soltar un trazo", "trazo", func() -> void:
			libro.set("is_drawing", true)
			libro.set("stroke", PackedVector2Array([Vector2(100, 100), Vector2(160, 160)]))
			libro.call("_end_stroke"), pecho)
		_mide("4 cerrar el libro", "libro_cierra", func() -> void: libro.call("cerrar_sin_lanzar"), pecho)
	paused = false

	# --- MS-824: reacciones del mundo. Sin cuerpo, el sonido sale del punto de la reacción y no del padre (en 0,0,0).
	var punto: Vector3 = jugador.global_position + Vector3(3.0, 0.0, 0.0)
	for r in ["prendido", "hundido"]:
		var nombre: String = String((ReaccionesVfx3D.TABLA[r] as Dictionary)["sfx"])
		_mide("5 reacción «%s» sin cuerpo" % r, nombre, func() -> void: ReaccionesVfx3D.reproducir(r, punto, null, maqueta), punto, 0.5)

	# --- MS-823: un bosque sigue sonando a bosque.
	maqueta.queue_free()
	await avanzar(3)
	await cargar("res://escenas/Bosque01C.tscn", true)
	var bosque: AmbienteZona = _ambiente()
	_ok("6 el bosque tiene ambiente", bosque != null)
	if bosque != null:
		bosque.paso(0.1)
		_ok("6 y sigue siendo «bosque»", bosque.tipo_actual == "bosque", bosque.tipo_actual)
