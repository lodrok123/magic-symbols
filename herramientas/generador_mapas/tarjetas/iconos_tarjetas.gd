extends RefCounted
## Los iconos de la pantalla de tarjetas (pantalla_tarjetas.gd), dibujados con polígonos: no dependen de ningún PNG.
## `ci` es el CanvasItem que está dibujando; `c` el centro y `r` el radio.

const Objetos_ = preload("res://nucleo/objetos.gd")
const Generador_ = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const UI = preload("res://herramientas/generador_mapas/generador_mapas_ui.gd")

const FONDO: Color = Color("26221e")
const PANEL: Color = Color("1b1815")
const TARJETA: Color = Color("38322b")
const TEXTO: Color = Color("efe8da")
const TENUE: Color = Color("a99f90")
const LINEA: Color = Color("c9bfae")
const ELEGIDO: Color = Color("5fd0f0")
const BIEN: Color = Color("58b368")
const AVISO: Color = Color("e6a42e")
const MAL: Color = Color("e2574c")
const COLOR: Dictionary = {
	"inicio": Color("3f9b52"), "salida": Color("3b74c9"), "puzle": Color("2f9c90"), "combate": Color("cf4040"), "tesoro": Color("d9a520"), "jefe": Color("a03fb0"),
	"lugar": Color("d06a9a"), "campamento": Color("c07428"), "libre": Color("8b8276"),
	"barrera": Color("e6a42e"), "llave": Color("b58ae0"), "cerrojo": Color("cf4040"), "precipicio": Color("6d8fb5"),
}
const CORTO: Dictionary = {"puzle": "Puzle", "combate": "Combate", "tesoro": "Tesoro", "lugar": "Lugar", "jefe": "Jefe", "libre": "Vacía"}
const NOMBRE: Dictionary = {
	"inicio": "Entrada", "salida": "Salida", "puzle": "Puzle", "combate": "Combate", "tesoro": "Tesoro", "jefe": "Jefe", "lugar": "Lugar único", "campamento": "Campamento",
	"libre": "Sala vacía", "": "Paso libre", "barrera": "Puerta que abre un puzle", "llave": "Puerta con llave", "cerrojo": "Se abre al vencer", "precipicio": "Precipicio",
}


static func color_calidad(cal: String) -> Color:
	if cal == "raro" and not Objetos_.CALIDADES.has("raro"):
		return Color(0.30, 0.68, 1.0)
	return Objetos_.CALIDADES.get(cal, Objetos_.CALIDADES["comun"])["color"]


static func _pol(ci: CanvasItem, c: Vector2, r: float, puntos: Array, col: Color) -> void:
	var p: PackedVector2Array = PackedVector2Array()
	for v in puntos:
		p.append(c + Vector2(v[0], v[1]) * r)
	ci.draw_colored_polygon(p, col)


static func _rect(ci: CanvasItem, c: Vector2, r: float, x: float, y: float, w: float, h: float, col: Color) -> void:
	ci.draw_rect(Rect2(c + Vector2(x, y) * r, Vector2(w, h) * r), col)


static func icono(ci: CanvasItem, que: String, c: Vector2, r: float, col: Color = Color.WHITE, hueco: Color = FONDO) -> void:
	var g: float = maxf(1.5, r * 0.26)
	match que:
		"inicio", "probar":
			_pol(ci, c, r, [[-0.5, -0.75], [0.8, 0.0], [-0.5, 0.75]], col)
		"salida":
			for t in [[-0.8, -0.8, 0.3, 1.6], [-0.8, -0.8, 0.8, 0.3], [-0.8, 0.5, 0.8, 0.3]]:
				_rect(ci, c, r, t[0], t[1], t[2], t[3], col)
			_pol(ci, c, r, [[0.2, -0.55], [0.9, 0.0], [0.2, 0.55]], col)
			_rect(ci, c, r, -0.25, -0.16, 0.5, 0.32, col)
		"puzle":
			_rect(ci, c, r, -0.7, -0.45, 1.2, 1.2, col)
			ci.draw_circle(c + Vector2(-0.1, -0.52) * r, r * 0.27, col)
			ci.draw_circle(c + Vector2(0.58, 0.15) * r, r * 0.27, col)
		"combate", "cerrojo":
			for s in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(-0.72 * s, -0.72) * r, c + Vector2(0.62 * s, 0.62) * r, col, g, true)
				ci.draw_line(c + Vector2(0.2 * s, 0.72) * r, c + Vector2(0.72 * s, 0.2) * r, col, g, true)
		"tesoro":
			_rect(ci, c, r, -0.8, -0.6, 1.6, 0.5, col)
			_rect(ci, c, r, -0.8, 0.02, 1.6, 0.66, col)
			_rect(ci, c, r, -0.17, -0.2, 0.34, 0.45, hueco)
			_rect(ci, c, r, -0.09, -0.12, 0.18, 0.28, col)
		"oro":
			ci.draw_circle(c, r * 0.8, Color("d9a520"), true, -1.0, true)
			ci.draw_arc(c, r * 0.55, 0.0, TAU, 28, Color("8a6410"), g * 0.6, true)
		"jefe":
			_pol(ci, c, r, [[-0.75, 0.6], [-0.85, -0.5], [-0.38, -0.05], [0.0, -0.75], [0.38, -0.05], [0.85, -0.5], [0.75, 0.6]], col)
		"lugar":
			var est: Array = []
			for k in range(10):
				var a: float = -PI / 2.0 + TAU * k / 10.0
				var q: float = 0.9 if k % 2 == 0 else 0.4
				est.append([cos(a) * q, sin(a) * q])
			_pol(ci, c, r, est, col)
		"campamento":
			_pol(ci, c, r, [[0.0, -0.75], [0.85, 0.65], [0.25, 0.65], [0.0, 0.05], [-0.25, 0.65], [-0.85, 0.65]], col)
		"libre":
			ci.draw_rect(Rect2(c - Vector2(0.6, 0.6) * r, Vector2(1.2, 1.2) * r), col, false, g)
		"barrera":
			ci.draw_arc(c + Vector2(0, -0.2) * r, r * 0.38, PI, TAU, 16, col, g, true)
			_rect(ci, c, r, -0.6, -0.15, 1.2, 0.85, col)
		"llave":
			ci.draw_arc(c + Vector2(-0.4, 0) * r, r * 0.33, 0.0, TAU, 20, col, g, true)
			ci.draw_line(c + Vector2(-0.1, 0) * r, c + Vector2(0.85, 0) * r, col, g)
			ci.draw_line(c + Vector2(0.6, 0) * r, c + Vector2(0.6, 0.45) * r, col, g)
		"precipicio":
			_pol(ci, c, r, [[-0.85, -0.4], [-0.25, -0.4], [-0.4, 0.7], [-0.85, 0.7]], col)
			_pol(ci, c, r, [[0.85, -0.4], [0.25, -0.4], [0.4, 0.7], [0.85, 0.7]], col)
		"", "libre_paso":
			ci.draw_line(c + Vector2(-0.8, 0) * r, c + Vector2(0.5, 0) * r, col, g)
			_pol(ci, c, r, [[0.3, -0.45], [0.9, 0.0], [0.3, 0.45]], col)
		"mas":
			_rect(ci, c, r, -0.6, -0.14, 1.2, 0.28, col)
			_rect(ci, c, r, -0.14, -0.6, 0.28, 1.2, col)
		"menos":
			_rect(ci, c, r, -0.6, -0.14, 1.2, 0.28, col)
		"borrar":
			_pol(ci, c, r, [[-0.6, -0.3], [0.6, -0.3], [0.45, 0.85], [-0.45, 0.85]], col)
			_rect(ci, c, r, -0.75, -0.6, 1.5, 0.2, col)
			_rect(ci, c, r, -0.25, -0.8, 0.5, 0.2, col)
		"deshacer", "rehacer":
			var s2: float = 1.0 if que == "deshacer" else -1.0
			ci.draw_arc(c + Vector2(0.05 * s2, 0.15) * r, r * 0.55, PI if s2 > 0 else 0.65 * PI, 2.35 * PI if s2 > 0 else TAU, 20, col, g, true)
			_pol(ci, c, r, [[-0.95 * s2, 0.05], [-0.1 * s2, 0.05], [-0.52 * s2, 0.6]], col)
		"ajustes":
			for y in [-0.4, 0.4]:
				ci.draw_line(c + Vector2(-0.8, y) * r, c + Vector2(0.8, y) * r, col, g * 0.7)
				ci.draw_circle(c + Vector2(y * 0.7, y) * r, r * 0.26, col)
		"guardar":
			_rect(ci, c, r, -0.75, -0.75, 1.5, 1.5, col)
			_rect(ci, c, r, -0.4, -0.75, 0.8, 0.5, hueco)
			_rect(ci, c, r, -0.45, 0.05, 0.9, 0.7, hueco)
		"compartir":
			_rect(ci, c, r, -0.75, 0.1, 1.5, 0.65, col)
			_rect(ci, c, r, -0.5, 0.1, 1.0, 0.4, hueco)
			ci.draw_line(c + Vector2(0, 0.3) * r, c + Vector2(0, -0.6) * r, col, g)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.45, -0.35) * r, c + Vector2(0, -0.85) * r, c + Vector2(0.45, -0.35) * r]), col)
		"encajar":
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					ci.draw_line(c + Vector2(0.75 * sx, 0.75 * sy) * r, c + Vector2(0.25 * sx, 0.75 * sy) * r, col, g * 0.8)
					ci.draw_line(c + Vector2(0.75 * sx, 0.75 * sy) * r, c + Vector2(0.75 * sx, 0.25 * sy) * r, col, g * 0.8)


## Un medallón: círculo del color del tipo con su icono.
static func medallon(ci: CanvasItem, que: String, c: Vector2, r: float) -> void:
	var col: Color = COLOR.get(que, COLOR["libre"])
	ci.draw_circle(c, r, col, true, -1.0, true)
	icono(ci, que, c, r * 0.6, Color.WHITE, col)


## El tesoro, con un CONTORNO distinto por rareza: común, aro sencillo · raro, rombo · épico, hexágono doble · legendario, estrella de ocho puntas. "" = sin cofre.
static func cofre(ci: CanvasItem, cal: String, c: Vector2, r: float) -> void:
	if cal == "":
		ci.draw_arc(c, r * 0.9, 0.0, TAU, 32, Color(TENUE, 0.6), 2.0, true)
		icono(ci, "tesoro", c, r * 0.5, Color(TENUE, 0.6), FONDO)
		return
	var col: Color = color_calidad(cal)
	var oscuro: Color = Color("2a231b")
	match cal:
		"legendario":
			var p: PackedVector2Array = PackedVector2Array()
			for k in range(16):
				var a: float = TAU * k / 16.0 - PI / 2.0
				p.append(c + Vector2(cos(a), sin(a)) * r * (1.12 if k % 2 == 0 else 0.84))
			ci.draw_colored_polygon(p, col)
			ci.draw_circle(c, r * 0.72, oscuro, true, -1.0, true)
		"raro":
			for f2 in [[1.18, col], [0.98, oscuro]]:
				var d: float = r * float(f2[0])
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), f2[1])
		"epico":
			for f in [[1.05, col], [0.9, oscuro], [0.8, col], [0.68, oscuro]]:
				var h: PackedVector2Array = PackedVector2Array()
				for k in range(6):
					var a2: float = TAU * k / 6.0 - PI / 2.0
					h.append(c + Vector2(cos(a2), sin(a2)) * r * float(f[0]))
				ci.draw_colored_polygon(h, f[1])
		_:
			ci.draw_circle(c, r * 0.95, col, true, -1.0, true)
			ci.draw_circle(c, r * 0.8, oscuro, true, -1.0, true)
	icono(ci, "tesoro", c, r * 0.46, col, oscuro)


## Un enemigo: el símbolo que ya usa la herramienta completa (forma = familia, color = elemento), con un aro rojo. `clave` = la de ENEMIGOS o la de su icono.
static func enemigo(ci: CanvasItem, clave: String, c: Vector2, r: float) -> void:
	if not UI.ICONOS_VARIANTES.has(clave) and Generador_.ENEMIGOS.has(clave):
		clave = String(Generador_.ENEMIGOS[clave]["icono"])
	var ic: Array = UI.Vista.icono_de(clave)
	ci.draw_circle(c, r, Color("2a1f1c"), true, -1.0, true)
	ci.draw_arc(c, r * 0.94, 0.0, TAU, 36, COLOR["combate"], maxf(2.0, r * 0.12), true)
	UI.Vista.dibujar_icono(ci, c, r * 1.55, ic, String(ic[0]), ThemeDB.fallback_font, maxi(8, int(r * 0.8)))


## El nombre corto de un enemigo (sin el paréntesis).
static func nombre_enemigo(clave: String) -> String:
	return String(Generador_.ENEMIGOS[clave]["titulo"]).get_slice(" (", 0)
