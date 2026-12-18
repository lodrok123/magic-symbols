extends "res://herramientas/escenario_base.gd"
## MAQUETA DEL HUD (12/12/2026; revisión del HUD, tarjeta «Revisión del HUD: 8 mejoras propuestas»). NO es el HUD del juego: tapa el de verdad y pinta
## encima una propuesta, para que Pablo la juzgue en fotos antes de tocar `hud_eow.gd`, `page_hud.gd`, `mision_hud.gd` y el texto de `bosque_3d.gd`. NECESITA VENTANA:
##   godot --path . --resolution 1920x1080 --script res://herramientas/maqueta_hud.gd -- [carpeta]
## Fotos: maqueta_reposo · maqueta_combate · maqueta_apuro (pantalla entera) y recortes ampliados de arriba y de abajo.
## Lo que NO es real aquí: la insignia de forma de cada hueco (esfera, flecha, línea) y los pictogramas de voltereta y guardia van dibujados a mano.

var _dir: String = "E:/magic-symbols/output/revision_hud_2026-12-12"


func _foto(nombre: String, recorte: Rect2i = Rect2i(), zoom: int = 2) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	if recorte.size != Vector2i.ZERO:
		img = img.get_region(recorte)
		img.resize(img.get_width() * zoom, img.get_height() * zoom, Image.INTERPOLATE_LANCZOS)
	img.save_png(_dir.path_join("%s.png" % nombre))
	print("foto " + nombre, " ", img.get_size())


func _fotos(base: String) -> void:
	var v: Vector2i = root.get_viewport().get_texture().get_image().get_size()
	_foto(base)
	_foto(base + "_arriba", Rect2i(0, 0, 820, 430), 2)
	_foto(base + "_abajo", Rect2i(v.x / 2 - 330, v.y - 220, 660, 220), 2)


## Esconde el HUD de verdad sin desmontarlo (alfa 0: los nodos siguen vivos y con su lógica).
func _tapar_hud_real(hud: HudEoW) -> void:
	for nombre in ["_vida", "_tinta", "_frascos", "_aguante_guardia", "_punto_infusion"]:
		var n: CanvasItem = hud.get(nombre) as CanvasItem
		if n != null:
			n.modulate.a = 0.0
	var circulo: Control = hud.get("_circulo") as Control
	if circulo != null:                           # mejora 7: el nombre del consumible fuera (se recorta por abajo)
		circulo.clip_contents = true
		circulo.custom_minimum_size.y = 92.0
		circulo.offset_top += 20.0
		circulo.offset_bottom = circulo.offset_top + 92.0
	if lanzador._page_hud != null:
		(lanzador._page_hud as Control).visible = false
	for n in lanzador.capa_ui.get_children():
		if n is MisionHud:
			(n as CanvasItem).modulate.a = 0.0
	_tapar_texto_nivel(root)


func _tapar_texto_nivel(n: Node) -> void:
	if n is Label and (n as Label).text.begins_with("BOSQUE 1"):
		(n as Label).modulate.a = 0.0
	for h in n.get_children():
		_tapar_texto_nivel(h)


func _escenario() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0] != "":
		_dir = a[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	Flags.nuevo()
	Estado.nuevo()
	Estado.i().agregar("pocion", 3)
	Estado.i().oro = 137
	var M: Misiones = Misiones.nuevo()
	M.definir({"id": "a", "titulo": "Las cuatro tareas", "tipo": "principal", "texto": "x", "origen": "Guardabosques", "objetivos": ["Pisar la baldosa", "Vencer a los goblins"]})
	M.activar("a")
	await cargar(RUTA_BOSQUE, false)
	if maqueta == null or jugador == null:
		return
	await avanzar_s(1.5)
	var hud: HudEoW = jugador.get("hud_eow") as HudEoW
	var tinta: Tinta = jugador.get("tinta") as Tinta
	var puestos: int = 0
	for quiero in ["fuego", "agua", "tierra"]:
		for tipo in lanzador.rune_database.keys():
			var r: RuneData = lanzador.rune_database[tipo]
			if r != null and Objetos.elemento_de(r) == quiero and puestos < 3:
				lanzador.pages[puestos]["element"] = tipo
				puestos += 1
				break
	hud.consumibles.equipar("pocion")
	_tapar_hud_real(hud)

	var capa := CanvasLayer.new()
	capa.layer = 11
	root.add_child(capa)
	var m := Maqueta.new()
	m.lanzador = lanzador
	m.jugador = jugador
	m.color_tinta = tinta.color()
	m.mision = Misiones.i().linea_hud()
	m.oro = Estado.i().oro
	capa.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 1. Reposo: todo lleno, fuera de combate: las barras y la misión se atenúan.
	jugador.set("vida", 100.0)
	tinta.actual = tinta.maxima
	m.reposo = true
	m.vida = 1.0
	m.tinta = 1.0
	m.frascos = 3
	await avanzar_s(1.0)
	_fotos("maqueta_reposo")
	# 2. Combate: se acaba de lanzar (la tinta enseña su número un momento).
	jugador.set("vida", 72.0)
	tinta.actual = 64.0
	m.reposo = false
	m.vida = 0.72
	m.tinta = 0.64
	m.numero_tinta = "64"
	await avanzar_s(1.0)
	_fotos("maqueta_combate")
	# 3. Apuro: vida 18, tinta 12, un frasco, guardia gastada y un aviso.
	jugador.set("vida", 18.0)
	tinta.actual = 12.0
	tinta.frascos = 1
	m.vida = 0.18
	m.vida_fantasma = 0.46
	m.numero_vida = "18"
	m.tinta = 0.12
	m.numero_tinta = ""
	m.tinta_baja = true
	m.frascos = 1
	m.guardia = 0.3
	m.aviso = "Frasco de tinta gastado (queda 1)"
	m.activa = 1
	await avanzar_s(0.35)
	_fotos("maqueta_apuro")
	_ok("capturas hechas", true)


## ---------------------------------------------------------------------------------------------------------------------------------------------------
## LA MAQUETA: un Control que pinta la propuesta entera con valores puestos a mano.
class Maqueta extends Control:
	const PISTA: Color = Color(0.09, 0.06, 0.05, 0.82)          ## mejora 4: el hueco vacío de la barra es OSCURO (antes beige: parecía lleno)
	const ALTO_VIDA: float = 20.0
	const ALTO_TINTA: float = 16.0
	const X_BARRA: float = 62.0
	const ANCHO_VIDA: float = 300.0
	const LADO_HUECO: Vector2 = Vector2(76.0, 88.0)             ## mejora 3: 76 px (antes 46), como el círculo del consumible
	const PASO_HUECO: float = 94.0
	const FORMAS: Array = ["esfera", "flecha", "linea"]
	const ORO: Color = Color(1.0, 0.82, 0.3)

	var lanzador: Lanzador3D = null
	var jugador: Node3D = null
	var color_tinta: Color = Color(0.3, 0.55, 1.0)
	var mision: String = ""
	var oro: int = 0
	var reposo: bool = false
	var vida: float = 1.0
	var vida_fantasma: float = 0.0
	var numero_vida: String = ""
	var tinta: float = 1.0
	var tinta_baja: bool = false
	var numero_tinta: String = ""
	var frascos: int = 3
	var guardia: float = -1.0                                   ## < 0 = no se ve
	var aviso: String = ""
	var activa: int = 0
	var _frascos: HudEoW.Frascos = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_frascos = HudEoW.Frascos.new()                          # los frascos de verdad: ya están bien
		_frascos.position = Vector2(18.0, 56.0)
		add_child(_frascos)

	func _process(_d: float) -> void:
		_frascos.poner(frascos, 3, color_tinta)
		_frascos.modulate.a = 0.55 if reposo else 1.0
		queue_redraw()

	func _draw() -> void:
		_arriba_izquierda()
		_arriba_derecha()
		_huecos()
		_guardia_en_el_mundo()
		_aviso()

	# --- piezas comunes: UN estilo de texto (mejora 5) ---
	func _txt(p: Vector2, texto: String, tam: int, col: Color = TemaInterfaz.TEXTO, alin: int = HORIZONTAL_ALIGNMENT_LEFT, ancho: float = -1.0) -> void:
		var f: Font = TemaInterfaz.fuente()
		draw_string_outline(f, p, texto, alin, ancho, tam, TemaInterfaz.CONTORNO_PX, Color(TemaInterfaz.CONTORNO, col.a))
		draw_string(f, p, texto, alin, ancho, tam, col)

	func _tecla(p: Vector2, letra: String, alto: float = 22.0) -> void:
		var f: Font = TemaInterfaz.fuente()
		var cuerpo: int = int(alto * 0.62)
		var ancho: float = maxf(alto, f.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, cuerpo).x + 10.0)
		var caja := StyleBoxFlat.new()
		caja.bg_color = TemaInterfaz.PERGAMINO_DIALOGO
		caja.border_color = TemaInterfaz.BORDE_CALIDO
		caja.set_border_width_all(2)
		caja.set_corner_radius_all(int(alto * 0.28))
		caja.anti_aliasing = true
		var r := Rect2(p - Vector2(ancho, alto) * 0.5, Vector2(ancho, alto))
		caja.draw(get_canvas_item(), r)
		draw_string(f, Vector2(r.position.x, r.position.y + alto * 0.5 + cuerpo * 0.36), letra, HORIZONTAL_ALIGNMENT_CENTER, ancho, cuerpo, TemaInterfaz.TINTA_PERGAMINO)

	func _medallon(c: Vector2, r: float, alfa: float = 1.0) -> void:
		draw_circle(c + Vector2(0, 2), r + 2.0, Color(0, 0, 0, 0.45 * alfa))
		draw_circle(c, r + 1.5, Color(TemaInterfaz.BORDE_CALIDO_OSCURO, alfa))
		draw_circle(c, r, Color(TemaInterfaz.PERGAMINO_HUD, alfa))
		draw_arc(c, r - 1.0, 0.0, TAU, 32, Color(TemaInterfaz.BORDE_CALIDO, alfa), 2.0, true)

	func _barra(r: Rect2, fr: float, col: Color, alfa: float, fantasma: float = 0.0, borde: Color = TemaInterfaz.BORDE_CALIDO) -> void:
		var caja := StyleBoxFlat.new()
		caja.bg_color = Color(PISTA, PISTA.a * alfa)
		caja.border_color = Color(borde, alfa)
		caja.set_border_width_all(2)
		caja.set_corner_radius_all(int(r.size.y * 0.5))
		caja.anti_aliasing = true
		caja.shadow_color = Color(0, 0, 0, 0.4 * alfa)
		caja.shadow_size = 3
		caja.shadow_offset = Vector2(0, 2)
		caja.draw(get_canvas_item(), r)
		var d: Rect2 = r.grow(-3.0)
		var radio: int = int(d.size.y * 0.5)
		if fantasma > fr:
			var fan := StyleBoxFlat.new()
			fan.bg_color = Color(1.0, 0.78, 0.7, 0.55 * alfa)     # lo que se acaba de perder: rosado, no blanco (antes se confundía con «lleno»)
			fan.set_corner_radius_all(radio)
			fan.draw(get_canvas_item(), Rect2(d.position, Vector2(d.size.x * fantasma, d.size.y)))
		if fr > 0.01:
			var rel := StyleBoxFlat.new()
			rel.bg_color = Color(col, alfa)
			rel.set_corner_radius_all(radio)
			rel.anti_aliasing = true
			var rr := Rect2(d.position, Vector2(maxf(d.size.x * fr, d.size.y), d.size.y))
			rel.draw(get_canvas_item(), rr)
			var brillo := StyleBoxFlat.new()
			brillo.bg_color = Color(1, 1, 1, 0.3 * alfa)
			brillo.set_corner_radius_all(3)
			brillo.draw(get_canvas_item(), Rect2(rr.position + Vector2(4.0, 2.0), Vector2(maxf(rr.size.x - 8.0, 0.0), rr.size.y * 0.32)))

	# --- arriba a la izquierda: vida y tinta, con icono y sin la palabra (mejora 4); atenuadas en reposo (mejora 8) ---
	func _arriba_izquierda() -> void:
		var alfa: float = 0.55 if reposo else 1.0
		var col_vida: Color = HudEoW.COLOR_VIDA_ALTA.lightened(0.12) if vida > 0.5 else (HudEoW.COLOR_VIDA_MEDIA if vida > 0.25 else Color(0.86, 0.16, 0.2))
		var c := Vector2(38.0, 32.0)
		_medallon(c, 17.0, alfa)
		_gota(c + Vector2(0, 1), 9.0, Color(col_vida, alfa))
		_barra(Rect2(X_BARRA, 22.0, ANCHO_VIDA, ALTO_VIDA), vida, col_vida, alfa, vida_fantasma)
		if numero_vida != "":
			_txt(Vector2(X_BARRA + ANCHO_VIDA + 10.0, 39.0), numero_vida, 18, Color(1.0, 0.8, 0.76))
		var x_t: float = 18.0 + HudEoW.ANCHO_FRASCOS_PX + 6.0
		# Tinta baja: sigue del color de la tinta (en rojo se confundía con la vida); lo que avisa es el borde.
		_barra(Rect2(x_t, 68.0, X_BARRA + ANCHO_VIDA - x_t, ALTO_TINTA), tinta, color_tinta, alfa, 0.0, HudEoW.COLOR_TINTA_BAJA if tinta_baja else TemaInterfaz.BORDE_CALIDO)
		if numero_tinta != "":
			_txt(Vector2(X_BARRA + ANCHO_VIDA + 10.0, 82.0), numero_tinta, 16, color_tinta.lightened(0.55))

	## Una gota (la savia): círculo y pico.
	func _gota(c: Vector2, r: float, col: Color) -> void:
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 1.55), c + Vector2(r * 0.86, -r * 0.1), c + Vector2(-r * 0.86, -r * 0.1)]), col)
		draw_circle(c + Vector2(0, r * 0.25), r * 0.92, col)
		draw_circle(c + Vector2(-r * 0.3, r * 0.05), r * 0.22, Color(1, 1, 1, 0.6 * col.a))

	# --- arriba a la derecha: el oro y la misión (mejora 2: fuera el texto de depuración; mejora 1: la misión ya no comparte sitio con la guardia) ---
	func _arriba_derecha() -> void:
		var alfa: float = 0.7 if reposo else 1.0
		var x: float = size.x - 24.0
		var cm := Vector2(x - 12.0, 32.0)
		draw_circle(cm + Vector2(0, 2), 13.0, Color(0, 0, 0, 0.45))
		draw_circle(cm, 12.5, Color("8a5a1c"))
		draw_circle(cm, 11.0, ORO)
		draw_arc(cm, 7.0, 0.0, TAU, 20, Color("c98a22"), 1.6, true)
		_txt(Vector2(x - 34.0 - 120.0, 39.0), str(oro), 18, TemaInterfaz.TEXTO, HORIZONTAL_ALIGNMENT_RIGHT, 120.0)
		if mision != "":
			var partes: PackedStringArray = mision.split(" · ")
			_txt(Vector2(x - 520.0, 76.0), "◆ " + partes[0], 15, Color(ORO.lightened(0.35), alfa), HORIZONTAL_ALIGNMENT_RIGHT, 520.0)
			if partes.size() > 1:
				_txt(Vector2(x - 520.0, 98.0), partes[1], 17, Color(TemaInterfaz.TEXTO, alfa), HORIZONTAL_ALIGNMENT_RIGHT, 520.0)

	# --- abajo en el centro: los tres hechizos, grandes, con el activo marcado (mejora 3) y voltereta + guardia al lado (mejora 6) ---
	func _huecos() -> void:
		var y: float = size.y - 68.0
		var x0: float = size.x * 0.5 - PASO_HUECO
		for i in range(3):
			var es_activa: bool = i == activa
			var centro := Vector2(x0 + float(i) * PASO_HUECO, y - (10.0 if es_activa else 0.0))
			var k: float = 1.12 if es_activa else 1.0
			var lado: Vector2 = LADO_HUECO * k
			var rect := Rect2(centro - lado * 0.5, lado)
			var datos: RuneData = lanzador.page_element_data(i)
			var caja := StyleBoxFlat.new()
			caja.bg_color = TemaInterfaz.PERGAMINO_HUD if datos != null else Color(TemaInterfaz.PERGAMINO_HUD, 0.28)
			caja.border_color = ORO if es_activa else TemaInterfaz.BORDE_CALIDO_OSCURO
			caja.set_border_width_all(4 if es_activa else 2)
			caja.set_corner_radius_all(14)
			caja.anti_aliasing = true
			caja.shadow_color = Color(1.0, 0.85, 0.4, 0.55) if es_activa else Color(0, 0, 0, 0.45)
			caja.shadow_size = 10 if es_activa else 4
			caja.shadow_offset = Vector2(0, 0) if es_activa else Vector2(0, 3)
			caja.draw(get_canvas_item(), rect)
			if datos != null:
				var radio: float = 27.0 * k
				var cc: Vector2 = centro + Vector2(0, -4.0 * k)
				var tinte: Color = datos.color if es_activa else datos.color.lerp(TemaInterfaz.PERGAMINO_HUD, 0.25)
				draw_circle(cc, radio + 2.0, Color(TemaInterfaz.BORDE_CALIDO_OSCURO, 0.9))
				draw_circle(cc, radio, tinte)
				draw_circle(cc + Vector2(0, -radio * 0.35), radio * 0.55, Color(1, 1, 1, 0.12))
				if datos.glyph != null:
					var l := Vector2.ONE * radio * 1.4
					draw_texture_rect(datos.glyph, Rect2(cc - l * 0.5, l), false, Color("2b1e14"))
				_insignia_forma(rect.end - Vector2(12.0, 14.0), String(FORMAS[i]), datos.color)
			_tecla(rect.position + Vector2(8.0, 6.0), str(i + 1), 22.0)
		var nombre: String = lanzador.nombre_pagina(activa) if lanzador.has_method("nombre_pagina") else ""
		if nombre != "":
			_txt(Vector2(size.x * 0.5 - 300.0, y - 78.0), nombre, 18, TemaInterfaz.TEXTO, HORIZONTAL_ALIGNMENT_CENTER, 600.0)
		# Voltereta y guardia: mismos medallones que el consumible, con su tecla.
		var xb: float = x0 + 2.0 * PASO_HUECO + LADO_HUECO.x * 0.5 + 44.0
		_medallon(Vector2(xb, y + 4.0), 24.0)
		_icono_voltereta(Vector2(xb, y + 4.0), 11.0)
		_tecla(Vector2(xb, y + 34.0), Controles.texto_teclas("voltereta"), 20.0)
		_medallon(Vector2(xb + 62.0, y + 4.0), 24.0)
		_icono_escudo(Vector2(xb + 62.0, y + 4.0), 12.0, Color("4e7fb0"))
		_tecla(Vector2(xb + 62.0, y + 34.0), "C", 20.0)

	## La forma del hechizo en una chapa pequeña en la esquina del hueco (MAQUETA: pictograma a mano; en el juego saldría del glifo de forma de la receta).
	func _insignia_forma(p: Vector2, forma: String, col: Color) -> void:
		draw_circle(p, 13.0, TemaInterfaz.BORDE_CALIDO_OSCURO)
		draw_circle(p, 11.5, TemaInterfaz.PERGAMINO_DIALOGO)
		var t: Color = Color("3a2a1c")
		match forma:
			"esfera":
				draw_circle(p, 5.5, col.darkened(0.15))
				draw_arc(p, 5.5, 0.0, TAU, 16, t, 1.4, true)
			"flecha":
				draw_line(p + Vector2(-6, 5), p + Vector2(5, -5), t, 2.2, true)
				draw_colored_polygon(PackedVector2Array([p + Vector2(7.5, -7.5), p + Vector2(0.5, -5.5), p + Vector2(5.5, -0.5)]), t)
			_:
				draw_line(p + Vector2(-7, 0), p + Vector2(7, 0), t, 3.0, true)
				draw_line(p + Vector2(-7, -4), p + Vector2(-7, 4), t, 1.6, true)
				draw_line(p + Vector2(7, -4), p + Vector2(7, 4), t, 1.6, true)

	func _icono_voltereta(c: Vector2, r: float) -> void:
		var t: Color = Color("4e3a26")
		draw_arc(c, r, -PI * 0.15, PI * 1.25, 20, t, 3.0, true)
		var punta: Vector2 = c + Vector2(cos(-PI * 0.15), sin(-PI * 0.15)) * r
		draw_colored_polygon(PackedVector2Array([punta + Vector2(-7, -3), punta + Vector2(4, -6), punta + Vector2(1, 5)]), t)

	func _icono_escudo(c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array([c + Vector2(-r, -r * 0.9), c + Vector2(r, -r * 0.9), c + Vector2(r, r * 0.1), c + Vector2(0, r * 1.15), c + Vector2(-r, r * 0.1)])
		draw_colored_polygon(pts, col)
		pts.append(pts[0])
		draw_polyline(pts, Color("2b1e14"), 2.0, true)
		draw_line(c + Vector2(0, -r * 0.9), c + Vector2(0, r * 1.1), Color(1, 1, 1, 0.35), 1.6, true)

	# --- la guardia, junto a la jugadora (mejora 1): un arco bajo sus pies, donde ya se está mirando ---
	func _guardia_en_el_mundo() -> void:
		if guardia < 0.0 or jugador == null:
			return
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam == null:
			return
		var p: Vector2 = cam.unproject_position(jugador.global_position) + Vector2(0.0, 30.0)
		var ancho: float = 92.0
		var r := Rect2(p - Vector2(ancho * 0.5 - 10.0, 6.0), Vector2(ancho, 12.0))
		_barra(r, guardia, HudEoW.COLOR_GUARDIA if guardia > 0.35 else HudEoW.COLOR_GUARDIA_BAJA, 1.0)
		_icono_escudo(Vector2(r.position.x - 12.0, p.y - 1.0), 8.0, Color("4e7fb0"))

	# --- el aviso, en pergamino como todo lo demás (mejora 5) ---
	func _aviso() -> void:
		if aviso == "":
			return
		var f: Font = TemaInterfaz.fuente()
		var tam: int = 20
		var ancho: float = f.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var caja: StyleBoxFlat = TemaInterfaz.caja_panel(TemaInterfaz.PERGAMINO_HUD, TemaInterfaz.BORDE_CALIDO_OSCURO, 2)
		caja.set_corner_radius_all(20)
		var r := Rect2(Vector2(size.x * 0.5 - ancho * 0.5 - 46.0, 92.0), Vector2(ancho + 72.0, 42.0))
		caja.draw(get_canvas_item(), r)
		var ci := Vector2(r.position.x + 24.0, r.position.y + 21.0)
		draw_circle(ci, 9.0, TemaInterfaz.BORDE_CALIDO_OSCURO)
		draw_circle(ci, 7.5, color_tinta)
		draw_string(f, Vector2(r.position.x + 44.0, r.position.y + 28.0), aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, TemaInterfaz.TINTA_PERGAMINO)
