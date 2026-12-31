extends Button
## Un botón que se pinta con `iconos_tarjetas.gd`: `que` = icono; `tipo`: "plano" (icono suelto), "medallon" o "cofre" (`que` = la rareza). Con `rotulo`, el nombre debajo.

const Iconos = preload("res://herramientas/generador_mapas/tarjetas/iconos_tarjetas.gd")

var que: String = ""
var tipo: String = "plano"
var rotulo: String = ""
var elegido: bool = false
var enemigo: String = ""              ## clave de ENEMIGOS: se pinta su icono y se puede arrastrar a una casilla o a una tarjeta
var cuenta: int = 0                   ## numerito en la esquina (0 = sin él)
var textura: Texture2D = null
var color: Color = Iconos.TEXTO
var giro: float = 0.0
var lineas: int = 1                  ## líneas del rótulo


static func crear(p_que: String, p_tipo: String, ayuda: String, al_pulsar: Callable, lado: float = 40.0, p_rotulo: String = "") -> Button:
	var b: Button = (load("res://herramientas/generador_mapas/tarjetas/boton_icono.gd") as GDScript).new()
	b.que = p_que
	b.tipo = p_tipo
	b.rotulo = p_rotulo
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = ayuda
	b.custom_minimum_size = Vector2(maxf(lado, 78.0) if p_rotulo != "" else lado, lado + (18.0 if p_rotulo != "" else 0.0))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(al_pulsar)
	return b


func _draw() -> void:
	var alto: float = size.y - (3.0 + 15.0 * lineas if rotulo != "" else 0.0)
	var c: Vector2 = Vector2(size.x * 0.5, alto * 0.5)
	var r: float = minf(size.x, alto) * 0.5 - 3.0
	var alfa: float = 0.35 if disabled else 1.0
	if is_hovered() and not disabled:
		draw_circle(c, r + 3.0, Color(1, 1, 1, 0.1))
	if elegido:
		draw_arc(c, r + 2.0, 0.0, TAU, 40, Iconos.ELEGIDO, 3.0, true)
	if enemigo != "":
		Iconos.enemigo(self, enemigo, c, r)
	elif textura != null:
		var l: float = r * 1.45
		draw_circle(c, r, Color(Iconos.TARJETA, alfa))
		draw_set_transform(c, giro)
		draw_texture_rect(textura, Rect2(-Vector2(l, l) * 0.5, Vector2(l, l)), false, Color(color, alfa * color.a))
		draw_set_transform(Vector2.ZERO)
	elif tipo == "medallon":
		Iconos.medallon(self, que, c, r)
	elif tipo == "cofre":
		Iconos.cofre(self, que, c, r * 0.88)
	else:
		Iconos.icono(self, que, c, r * 0.72, Color(color, alfa))
	if cuenta > 0:
		var cc: Vector2 = c + Vector2(r, -r) * 0.75
		draw_circle(cc, 9.0, Iconos.COLOR["combate"], true, -1.0, true)
		draw_string(get_theme_default_font(), cc + Vector2(-9, 4.5), str(cuenta), HORIZONTAL_ALIGNMENT_CENTER, 18, 12, Color.WHITE)
	if rotulo != "":
		draw_multiline_string(get_theme_default_font(), Vector2(0, alto + 14.0), rotulo, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, lineas, Iconos.TEXTO if elegido else Iconos.TENUE)


func _get_drag_data(_at: Vector2) -> Variant:
	if enemigo == "":
		return null
	set_drag_preview(vista_enemigo(enemigo))
	return {"enemigo": enemigo}


## Lo que se ve bajo el ratón al arrastrar un enemigo.
static func vista_enemigo(clave: String) -> Control:
	var v: Control = Control.new()
	v.draw.connect(func() -> void: Iconos.enemigo(v, clave, Vector2.ZERO, 20.0))
	return v
