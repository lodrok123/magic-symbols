extends Control

## LA RUNA SALE DEL LIBRO Y VA A LA MANO (21/12/2026, tanda 3 de docs/PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md). Al cerrar el libro en un nivel, el hechizo de la página (el sello y sus
## glifos, con la letra de la jugadora) se enciende, se encoge y vuela a la mano que lanza. Es solo un dibujo: no pausa, no espera a nadie y no recoge el ratón; el hechizo ya se puede lanzar.
## Lo crea `LibroRojo.cerrar` en la misma capa que el libro y se borra solo. Sin `class_name`: se usa por `preload`.

const T_ENCIENDE: float = 0.07
const T_VUELO: float = 0.26
const T_LLEGA: float = 0.14                    ## el destello en la mano

var lanzador: Node = null                      ## Lanzador3D (de ahí sale `pos_mano`)
var piezas: Array = []                         ## [{pos: Vector2 (respecto al centro), radio: float, trazos: [PackedVector2Array normalizados], tex: Texture2D}]
var desde: Vector2 = Vector2.ZERO
var color: Color = Color(1.0, 0.5, 0.18)
var _t: float = 0.0
var _hasta: Vector2 = Vector2.INF


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


## La mano en la pantalla (INF si no hay cámara o queda detrás).
func mano_en_pantalla() -> Vector2:
	if lanzador == null or not is_instance_valid(lanzador) or not lanzador.has_method("pos_mano"):
		return Vector2.INF
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return Vector2.INF
	var p: Vector3 = lanzador.call("pos_mano")
	return Vector2.INF if cam.is_position_behind(p) else cam.unproject_position(p)


func _process(delta: float) -> void:
	_t += delta
	if get_tree().paused:
		queue_free()                         # se cerró el libro para abrir otra pantalla (bolsa, mapa…): ahí no pinta nada
		return
	var m: Vector2 = mano_en_pantalla()
	if m != Vector2.INF:
		_hasta = m
	if _hasta == Vector2.INF or _t >= T_ENCIENDE + T_VUELO + T_LLEGA:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _hasta == Vector2.INF:
		return
	var k: float = clampf((_t - T_ENCIENDE) / T_VUELO, 0.0, 1.0)
	var s: float = k * k * (3.0 - 2.0 * k)
	if k < 1.0:
		# Un arco suave hacia arriba, no una recta.
		var medio: Vector2 = desde.lerp(_hasta, 0.5) + Vector2(0.0, -size.y * 0.10)
		var c: Vector2 = desde.lerp(medio, s).lerp(medio.lerp(_hasta, s), s)
		var esc: float = lerpf(1.0, 0.10, s)
		var alfa: float = clampf(_t / T_ENCIENDE, 0.0, 1.0)
		for p in piezas:
			var q: Vector2 = c + (p["pos"] as Vector2) * esc
			var radio: float = float(p["radio"]) * esc
			draw_circle(q, radio * 1.5, Color(color, 0.16 * alfa))
			if not (p["trazos"] as Array).is_empty():
				for t in (p["trazos"] as Array):
					var pts := PackedVector2Array()
					for v in (t as PackedVector2Array):
						pts.append(q + v * radio * 2.0)
					draw_polyline(pts, Color(color, alfa), maxf(7.0 * esc, 2.0), true)
					draw_polyline(pts, Color(color.lightened(0.65), alfa), maxf(3.0 * esc, 1.0), true)
			elif p["tex"] is Texture2D:
				draw_texture_rect(p["tex"] as Texture2D, Rect2(q - Vector2.ONE * radio, Vector2.ONE * radio * 2.0), false, Color(color.lightened(0.35), alfa))
	else:
		var f: float = clampf((_t - T_ENCIENDE - T_VUELO) / T_LLEGA, 0.0, 1.0)
		draw_circle(_hasta, lerpf(6.0, 13.0, f), Color(color, 0.40 * (1.0 - f)))
		draw_arc(_hasta, lerpf(6.0, 26.0, f), 0.0, TAU, 32, Color(color.lightened(0.4), 0.9 * (1.0 - f)), 2.0, true)
