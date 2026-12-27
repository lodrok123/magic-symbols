class_name BolsaUI
extends CanvasLayer

## LA MOCHILA: una cuadrícula de 4 columnas. Empieza con 8 huecos (2 filas) y el
## alquimista la amplía hasta 20 (5 filas); los huecos que aún no tienes salen como bloqueados.
## Se abre con I (o la X, o Esc), y al abrirla suena el ruido de la bolsa. Clic en una poción la bebe.
## El oro va DENTRO de la mochila, abajo a la derecha: la moneda y la cifra (sin la palabra «oro»). Ya no hay correa fija
## con los 8 huecos: Pablo (10/10) la quitó porque no servía para nada (los huecos 1–8 eran solo un reflejo de la cuadrícula).
##
## ASPECTO (9/10, encargo del Pipeline): cuero marrón con costura, interior de pergamino como el grimorio.
## Todo se dibuja en código con la paleta de abajo; si existe el arte de `res://presentacion/ui/laminas/` (mochila_panel,
## mochila_solapa, mochila_hueco, mochila_hueco_vacio, mochila_hueco_encima, mochila_hueco_bloqueado, mochila_cerrar,
## mochila_moneda) se usa en su lugar, pieza a pieza: esperar el arte no bloquea nada.
## La lógica (Estado, Objetos, huecos, beber) no cambia.
##
## APERTURA como el grimorio: tween de 0,35 s que ignora el time_scale, sube desde abajo y escala de 0,9 a 1
## con TRANS_BACK, con un velo negro al 35 % detrás; al cerrar, lo inverso en 0,25 s. El mundo se sigue pausando
## mientras está abierta (como antes) y se reanuda al cerrar y en _exit_tree.

const ArteMorral = preload("res://presentacion/ui/morral_arte.gd")
const COLUMNAS: int = 4
const TAM: float = 66.0
const SEP: float = 6.0

const RUTA_ARTE: String = "res://presentacion/ui/laminas/"
const CUERO: Color = Color("7a4f2e")
const CUERO_SOMBRA: Color = Color("5a3820")
const COSTURA: Color = Color("d2b07a")
const PERGAMINO: Color = Color("efe7d3")
const PERGAMINO_SOMBRA: Color = Color("e3dcc9")
const PERGAMINO_CLARO: Color = Color("f3ebd7")
const LINEA: Color = Color("8b8273")
const TINTA: Color = Color("4e3a26")
## La solapa lleva la tinta oscura del encargo (#4e3a26), pero sobre el cuero #7a4f2e eso da un contraste de 1,5 (no se
## lee); se hace la solapa de un cuero más claro (contraste 5,6) para que el título se vea.
const SOLAPA: Color = Color("d6b883")
const HEBILLA: Color = Color("e0c26a")
const VELO_ALFA: float = 0.35
const T_ABRIR: float = 0.35
const T_CERRAR: float = 0.25
const SUBIDA: float = 90.0

## --- La bolsa por dentro (Fase 14.3, 16/10): en vez de una rejilla fría, los huecos se reparten por ANCLAS dentro de la silueta de una
## bolsa que se estrecha hacia el cuello: 2, 3, 4, 5 y 6 huecos por fila (20 en total = Estado.CAPACIDAD_MAX), de arriba abajo.
## Los objetos se colocan en orden de categoría (componentes, pociones, clave) rellenando anclas de arriba abajo y de izquierda a derecha.
## Las medidas son de DISEÑO (px); `silueta()` y `anclas()` son estáticas para que la prueba compruebe que cada hueco cabe dentro.
const FILAS_BOLSA: Array = [2, 3, 4, 5, 6]
const BOLSA_ANCHO: float = 410.0
const BOLSA_ALTO: float = 410.0
const SEP_X: float = 66.0                ## entre centros de huecos de la misma fila
const SEP_Y: float = 68.0                ## entre filas
const Y_PRIMERA_FILA: float = 62.0
const TAM_BOLSA: float = 58.0            ## lado de cada hueco en la bolsa (algo menor que TAM: se necesita aire entre ellos)
const COLOR_CORAZON: Color = Color("a3242e")      ## rojo savia (24/11): el mismo que el fragmento de savia
const COLOR_SILUETA: Color = Color("c9c2b0")            ## placeholder gris cálido hasta que llegue el PNG `mochila_silueta`
const COLOR_SILUETA_BORDE: Color = Color("8b8273")
const COLOR_ELEGIDO: Color = Color("e0a526")
const COLOR_NUEVO: Color = Color("c0492f")              ## 2/12: el punto de «nuevo» en huecos y pestañas


## EL DIBUJO DE UN OBJETO, igual en todas partes (2/12, revisión de interfaz A: antes el hueco ponía el arte de la lámina y el detalle el dibujo en código,
## y las bayas salían como racimo en un sitio y como tres círculos en el otro). `centro` es el centro del dibujo y `lado` el lado del hueco que lo contiene:
## el dibujo ocupa ~62 % de ese lado. Orden: icono de `arte/iconos/<id>.png` → arte `laminas/objeto_<id>.png` → dibujo en código de `Objetos`.
static func dibujar_objeto(c: CanvasItem, id: String, centro: Vector2, lado: float, artesanal := false) -> void:
	if id == "":
		return
	if artesanal and ArteMorral.dibujar(c,id,centro,lado * (0.95 if lado > 55 or lado <= 32 else 0.84)):
		return
	var arte: Texture2D = null if Objetos.tiene_icono(id) else tex("objeto_" + id)
	if arte != null:
		var l: float = lado * 0.62
		c.draw_texture_rect(arte, Rect2(centro - Vector2(l, l) * 0.5, Vector2(l, l)), false)
	else:
		Objetos.dibujar(c, id, centro, lado * 0.26)

var abierta: bool = false
var _velo: ColorRect
var _marco: Control
var _panel: PanelContainer
var _solapa: Control
var _cerrar: Control
var _rejilla: Control                   ## la bolsa por dentro (clase Bolsa): los huecos cuelgan de aquí, colocados por anclas
var _huecos: Array = []                 ## Hueco, uno por ancla (20), en el orden de `anclas()`
var _sel: int = -1                      ## índice del hueco elegido (teclado o ratón); -1 = ninguno
var _info: Label
var _oro: Label
var _tween: Tween = null

static var _cache_tex: Dictionary = {}
## Solo para pruebas y capturas: id -> calidad que se usa en vez de la de `Objetos` (no hay legendarios en DATOS todavía).
static var calidad_prueba: Dictionary = {}


## Calidad con la que se enmarca el objeto `id` en la mochila.
static func calidad_de(id: String) -> String:
	return String(calidad_prueba[id]) if calidad_prueba.has(id) else Objetos.calidad(id)


## El arte de `poc_25d/ui/<nombre>.png` si existe, o null (entonces se dibuja en código).
static func tex(nombre: String) -> Texture2D:
	if _cache_tex.has(nombre):
		return _cache_tex[nombre]
	var ruta: String = RUTA_ARTE + nombre + ".png"
	var t: Texture2D = null
	if ResourceLoader.exists(ruta):
		t = load(ruta) as Texture2D
	_cache_tex[nombre] = t
	return t


static func _caja(fondo: Color, borde: Color, ancho: int, radio: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(ancho)
	s.set_corner_radius_all(radio)
	s.anti_aliasing = true
	return s


## Contorno de un rectángulo redondeado como lista de puntos (para trazarlo discontinuo: costura, hueco vacío).
static func camino(r: Rect2, radio: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rad: float = maxf(minf(radio, minf(r.size.x, r.size.y) * 0.5), 0.5)
	var centros: Array = [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
		Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	var arranque: Array = [-PI * 0.5, 0.0, PI * 0.5, PI]
	for k in range(4):
		for s in range(7):
			var a: float = float(arranque[k]) + (PI * 0.5) * float(s) / 6.0
			pts.append((centros[k] as Vector2) + Vector2(cos(a), sin(a)) * rad)
	pts.append(pts[0])
	return pts


## Traza `pts` a trozos: `on` px de línea y `off` de hueco.
static func discontinuo(c: CanvasItem, pts: PackedVector2Array, col: Color, ancho: float, on: float, off: float) -> void:
	var resto: float = on
	var dibuja: bool = true
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var largo: float = a.distance_to(b)
		var pos: float = 0.0
		while pos < largo:
			var paso: float = minf(resto, largo - pos)
			if dibuja:
				c.draw_line(a.lerp(b, pos / largo), a.lerp(b, (pos + paso) / largo), col, ancho, true)
			pos += paso
			resto -= paso
			if resto <= 0.001:
				dibuja = not dibuja
				resto = on if dibuja else off


static func _nueve(t: Texture2D, margen_x: float, margen_y: float) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = t
	s.texture_margin_left = margen_x
	s.texture_margin_right = margen_x
	s.texture_margin_top = margen_y
	s.texture_margin_bottom = margen_y
	return s


## Los centros de los 20 huecos, de arriba abajo y de izquierda a derecha, en coordenadas de la bolsa (0..BOLSA_ANCHO, 0..BOLSA_ALTO).
static func anclas() -> PackedVector2Array:
	var r := PackedVector2Array()
	for f in range(FILAS_BOLSA.size()):
		var n: int = int(FILAS_BOLSA[f])
		for i in range(n):
			r.append(Vector2(BOLSA_ANCHO * 0.5 + (float(i) - float(n - 1) * 0.5) * SEP_X, Y_PRIMERA_FILA + float(f) * SEP_Y))
	return r


## El contorno de la bolsa: cuello estrecho arriba que se ensancha hacia una panza redondeada. Medio ancho por altura (puntos de control,
## interpolados y suavizados). Tiene que contener TODAS las anclas con su hueco: lo comprueba la prueba.
static func silueta() -> PackedVector2Array:
	var control: Array = [Vector2(0.0, 46.0), Vector2(30.0, 56.0), Vector2(62.0, 76.0), Vector2(130.0, 114.0), Vector2(200.0, 148.0),
		Vector2(270.0, 178.0), Vector2(334.0, 206.0), Vector2(384.0, 204.0), Vector2(406.0, 160.0)]
	var cx: float = BOLSA_ANCHO * 0.5
	var pts := PackedVector2Array()
	for k in range(control.size()):
		pts.append(Vector2(cx + (control[k] as Vector2).y, (control[k] as Vector2).x))
	for k in range(control.size() - 1, -1, -1):
		pts.append(Vector2(cx - (control[k] as Vector2).y, (control[k] as Vector2).x))
	# Una pasada de Chaikin redondea las esquinas sin comerse los costados (las anclas siguen dentro: prueba).
	var suave := PackedVector2Array()
	for i in range(pts.size()):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		suave.append(a.lerp(b, 0.2))
		suave.append(a.lerp(b, 0.8))
	return suave


## Las pilas de la mochila en el orden de la bolsa: por categoría (componentes, pociones, clave) y dentro de cada una por nombre.
## Una pila nunca pasa de PILA_MAX: 12 pociones son [9, 3]. Devuelve [[id, cantidad], ...].
static func ordenar(items: Dictionary, por_objeto := false) -> Array:
	var ids: Array = items.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ca: int = Objetos.CATEGORIAS.find(Objetos.categoria(String(a)))
		var cb: int = Objetos.CATEGORIAS.find(Objetos.categoria(String(b)))
		if ca != cb:
			return ca < cb
		var na: String = Objetos.nombre(String(a))
		var nb: String = Objetos.nombre(String(b))
		return na < nb if na != nb else String(a) < String(b))
	var pilas: Array = []
	for id in ids:
		var n: int = int(items[id])
		var limite := Objetos.pila(id) if por_objeto else Estado.PILA_MAX
		while n > 0:
			pilas.append([String(id), mini(n, limite)])
			n -= limite
	return pilas


## Navegación con el teclado: de entre los huecos `validos` (bool por ancla), el más cercano a `desde` en la dirección `dir`
## (un cono de ±60°; la distancia cuenta más que el desvío). -1 si no hay ninguno en esa dirección.
static func vecino(desde: int, dir: Vector2, validos: Array) -> int:
	var a: PackedVector2Array = anclas()
	if desde < 0 or desde >= a.size() or dir == Vector2.ZERO:
		return -1
	var d: Vector2 = dir.normalized()
	var mejor: int = -1
	var mejor_coste: float = INF
	for j in range(a.size()):
		if j == desde or j >= validos.size() or not bool(validos[j]):
			continue
		var v: Vector2 = a[j] - a[desde]
		var largo: float = v.length()
		if largo < 0.001 or v.normalized().dot(d) < 0.5:
			continue
		var perpendicular: float = absf(v.cross(d))
		var coste: float = largo + 1.5 * perpendicular
		if coste < mejor_coste:
			mejor_coste = coste
			mejor = j
	return mejor


class Hueco extends Control:
	var morral := false
	var id: String = ""
	var cantidad: int = 0
	var bloqueado: bool = false
	var cura: bool = false
	var elegido: bool = false
	var indice: int = -1
	var destino := false
	var agotado := false
	var en_vuelo := ""
	var favorito := false
	var pulsado: Callable
	var al_pasar: Callable
	var _encima: bool = false
	var tam: float = BolsaUI.TAM
	var calidad: String = Objetos.CALIDAD_COMUN       ## la del objeto del hueco: decide el marco (MarcoCalidad)
	## Gamefeel M (31/10). `sin_aro`: el aro dorado del elegido no lo pinta el hueco sino un control aparte que se desliza (MenuPestanas.Anillo). Los demás son efectos
	## de un solo hueco (`pop`, `brillar`, `temblar`); cada uno guarda su Tween para que las pruebas vean que está vivo. Si `Sensacion3D.ACTIVA` es false no hacen nada.
	var sin_aro: bool = false
	var brillo: float = 0.0:                           ## 0..1, aureola dorada que se apaga sola (objeto nuevo)
		set(v):
			brillo = v
			queue_redraw()
	var tembl_x: float = 0.0:                          ## desplazamiento horizontal del dibujo mientras tiembla (rechazo)
		set(v):
			tembl_x = v
			queue_redraw()
	var tween_pop: Tween = null
	var tween_brillo: Tween = null
	var tween_tembl: Tween = null
	var nuevo: bool = false                            ## 2/12: el objeto llegó y aún no lo has mirado (punto rojo)
	var marca: String = ""                             ## 2/12: tecla del equipado («Q») en una plaquita; "" = sin plaquita
	var silueta: bool = false                          ## 2/12 (tanda 2, el cordel): aún no lo tienes: hueco vacío (discontinuo) y el dibujo en sombra, sin marco ni cifra

	func _ready() -> void:
		custom_minimum_size = Vector2(tam, tam)
		pivot_offset = size * 0.5
		refrescar_datos()
		mouse_entered.connect(func():
			_encima = true
			queue_redraw()
			if al_pasar.is_valid() and id != "":
				al_pasar.call(indice))
		mouse_exited.connect(func(): _encima = false; queue_redraw())

	## Recalcula lo que depende de `id` (marco de calidad, si se anima). Lo llama `_ready` y quien reutilice el hueco cambiándole el objeto (MenuPestanas._refrescar).
	func refrescar_datos() -> void:
		calidad = BolsaUI.calidad_de(id) if id != "" else Objetos.CALIDAD_COMUN
		set_process(id != "" and not bloqueado and MarcoCalidad.anima(calidad))       # el brillo de épico y legendario se anima; el común no gasta redibujados
		queue_redraw()

	func _matar(tw: Tween) -> void:
		if tw != null and tw.is_valid():
			tw.kill()

	## Escala 1,15 → 1 en 0,12 s con TRANS_BACK (abrir, equipar, objeto nuevo).
	func pop() -> void:
		if not Sensacion3D.ACTIVA:
			return
		_matar(tween_pop)
		pivot_offset = size * 0.5
		scale = Vector2.ONE * 1.15
		tween_pop = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween_pop.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	## Aureola dorada que se apaga en `dur` s.
	func brillar(dur: float = 0.4) -> void:
		if not Sensacion3D.ACTIVA:
			return
		_matar(tween_brillo)
		brillo = 1.0
		tween_brillo = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween_brillo.tween_property(self, "brillo", 0.0, dur)

	## Tiembla de lado a lado 0,15 s (mismo patrón que PageHud.temblar): «no se puede».
	func temblar(dur: float = 0.15) -> void:
		if not Sensacion3D.ACTIVA:
			return
		_matar(tween_tembl)
		tween_tembl = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween_tembl.tween_method(func(t: float) -> void: tembl_x = sin(t * TAU * 3.0) * 5.0 * (1.0 - t), 0.0, 1.0, dur)
		tween_tembl.tween_callback(func() -> void: tembl_x = 0.0)

	func _draw() -> void:
		if tembl_x != 0.0:
			draw_set_transform(Vector2(tembl_x, 0.0), 0.0, Vector2.ONE)
		var r := Rect2(Vector2.ZERO, size)
		var estado: String = "bloqueado" if bloqueado else ("vacio" if silueta else ("encima" if _encima else ("lleno" if id != "" else "vacio")))
		var arte: Texture2D = BolsaUI.tex("mochila_hueco" if estado == "lleno" else "mochila_hueco_" + estado)
		if morral:
			var borde := Color("efd4a0") if _encima or elegido else Color("74836d")
			if calidad == Objetos.CALIDAD_RARO:
				borde = Color("8fb0c9")
			elif calidad == Objetos.CALIDAD_EPICO:
				borde = Color("a69abb")
			elif calidad == Objetos.CALIDAD_LEGENDARIO:
				borde = Color("d3a366")
			BolsaUI._caja(Color("506454") if elegido else Color("162d28cc"),borde if id!="" else Color.TRANSPARENT,1,7).draw(get_canvas_item(),r)
			if id == "" and not bloqueado:
				BolsaUI.discontinuo(self,BolsaUI.camino(r.grow(-1),5),borde,1,4,3)
		elif arte != null:
			draw_texture_rect(arte, r, false)
		else:
			var rad: float = clampf(size.x * 0.14, 5.0, 10.0)
			match estado:
				"bloqueado":
					# Borde al 25 % y sin relleno.
					draw_polyline(BolsaUI.camino(r.grow(-1.5), rad), Color(BolsaUI.LINEA, 0.25), 2.0, true)
				"lleno":
					BolsaUI._caja(BolsaUI.PERGAMINO_SOMBRA, BolsaUI.LINEA, 2, int(rad)).draw(get_canvas_item(), r)
				"encima":
					BolsaUI._caja(BolsaUI.PERGAMINO_CLARO, BolsaUI.LINEA, 3, int(rad)).draw(get_canvas_item(), r)
				_:
					BolsaUI.discontinuo(self, BolsaUI.camino(r.grow(-1.5), rad), BolsaUI.LINEA, 2.0, 6.0, 4.0)
		if destino:
			draw_polyline(BolsaUI.camino(r.grow(2),7),Color("ffdb88"),3,true)
		if bloqueado or id == "" or en_vuelo == id:
			return
		if silueta:
			# Solo el dibujo, sin marco ni cifra: el `self_modulate` oscuro que le pone el menú lo vuelve sombra.
			BolsaUI.dibujar_objeto(self, id, size * 0.5 + Vector2(0, -1), size.x * 0.9, morral)
			return
		# El marco de la calidad del objeto, encima del hueco (común sobrio, épico morado, legendario dorado con destello).
		if not morral:
			MarcoCalidad.dibujar(self,r,calidad)
		elif calidad != Objetos.CALIDAD_COMUN:
			var p := Vector2(7,7)
			var col := Color("9fd0f2") if calidad == Objetos.CALIDAD_RARO else (Color("c9b5db") if calidad == Objetos.CALIDAD_EPICO else Color("eab864"))
			draw_colored_polygon(PackedVector2Array([p+Vector2.UP*6,p+Vector2.RIGHT*6,p+Vector2.DOWN*6,p+Vector2.LEFT*6]),col)
		BolsaUI.dibujar_objeto(self, id, size * 0.5 + Vector2(0, -2), size.x, morral)
		if cura and not agotado and not (morral and calidad != Objetos.CALIDAD_COMUN):
			BolsaUI.corazon(self, Vector2(size.x * 0.2, size.y * 0.2), size.x * 0.11)
		if brillo > 0.0:
			var aureola: StyleBoxFlat = BolsaUI._caja(Color(1.0, 0.85, 0.35, 0.35 * brillo), Color(1.0, 0.85, 0.35, brillo), 3, int(clampf(size.x * 0.14, 5.0, 10.0)))
			aureola.shadow_color = Color(1.0, 0.8, 0.25, 0.6 * brillo)
			aureola.shadow_size = 8
			aureola.draw(get_canvas_item(), r)
		if elegido and not sin_aro:
			draw_polyline(BolsaUI.camino(r.grow(-0.5), clampf(size.x * 0.14, 5.0, 10.0)), BolsaUI.COLOR_ELEGIDO, 3.0, true)
		if morral and favorito:
			var a := Vector2(7,size.y-8)
			draw_colored_polygon(PackedVector2Array([a+Vector2(-6,6),a+Vector2(-6,-2),a+Vector2(-2,-6),a+Vector2(8,-8),a+Vector2(6,1),a+Vector2(2,5)]),Color("f2ce83"))
			draw_line(a+Vector2(-8,8),a+Vector2(5,-5),Color("956531"),1.5,true)
		if morral and MarcoCalidad.anima(calidad):
			var t := fmod(Time.get_ticks_msec()*0.001 + indice*0.9,5.0)
			if t < 0.65:
				_chispa(size*0.38,7*sin(t*PI/0.65),Color("efe2ff"))
		if morral and (cantidad>1 or agotado):
			var txt := str(cantidad)
			var ancho := 12+txt.length()*8
			BolsaUI._caja(Color("142924"),Color("899982"),1,9).draw(get_canvas_item(),Rect2(size.x-ancho+2,size.y-17,ancho,19))
			draw_string(TemaInterfaz.fuente(),Vector2(size.x-ancho+2,size.y-3),txt,1,ancho,13,Color("f5ebd6"))
		elif not morral and cantidad>=1:
			var f: Font = TemaInterfaz.fuente()
			var cuerpo: int = maxi(13, int(size.x * 0.3))
			var pos := Vector2(0.0, size.y - 6.0)
			# Tinta oscura con halo de pergamino: se lee sobre el icono sea del color que sea.
			draw_string_outline(f, pos, str(cantidad), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6.0, cuerpo, 5, BolsaUI.PERGAMINO)
			draw_string(f, pos, str(cantidad), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6.0, cuerpo, BolsaUI.TINTA)
		# 2/12 (revisión de interfaz A): punto rojo de «nuevo» arriba a la izquierda y plaquita con la tecla de lo equipado («Q») arriba a la derecha.
		if nuevo and morral:
			_chispa(Vector2(size.x-8,8) if marca=="" else Vector2(9,8),9,Color("ffe698"))
		elif nuevo:                                      # abajo a la izquierda: arriba a la izquierda va la gota de los que curan
			var pn := Vector2(size.x * 0.18, size.y * 0.8)
			draw_circle(pn, maxf(4.0, size.x * 0.08), BolsaUI.COLOR_NUEVO)
			draw_arc(pn, maxf(4.0, size.x * 0.08), 0.0, TAU, 16, BolsaUI.PERGAMINO, 1.5, true)
		if morral and marca!="":
			var p := Vector2(size.x-4,4)
			draw_circle(p,10,Color("506454"))
			draw_circle(p,10,BolsaUI.PERGAMINO,false,1,true)
			draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(-1,4),p+Vector2(6,-4)]),BolsaUI.PERGAMINO,2,true)
		elif marca != "":
			var fm: Font = TemaInterfaz.fuente()
			var rm := Rect2(Vector2(size.x - 19.0, -5.0), Vector2(20.0, 16.0))
			BolsaUI._caja(BolsaUI.CUERO, BolsaUI.CUERO_SOMBRA, 1, 5).draw(get_canvas_item(), rm)
			draw_string(fm, Vector2(rm.position.x, rm.position.y + 12.5), marca, HORIZONTAL_ALIGNMENT_CENTER, rm.size.x, 11, BolsaUI.PERGAMINO)

	func _chispa(p: Vector2, d: float, color: Color) -> void:
		if d < 0.5:
			return
		var puntos := PackedVector2Array()
		for j in 8:
			puntos.append(p+Vector2.RIGHT.rotated(j*PI/4)*d*(0.26 if j%2 else 1.0))
		draw_colored_polygon(puntos,color)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var m := event as InputEventMouseButton
		if m != null and m.pressed and m.button_index == MOUSE_BUTTON_LEFT and id != "" and pulsado.is_valid():
			pulsado.call(id)


## La marca de los objetos que curan (24/11): una gota de savia de Giamonios, no un corazón (identidad propia, Pablo). La dibuja `Objetos.gota`.
static func corazon(c: CanvasItem, p: Vector2, r: float) -> void:
	Objetos.gota(c, p + Vector2(0.0, r * 0.1), r * 1.05, COLOR_CORAZON)


## La bolsa de fondo: su silueta (el PNG `mochila_silueta` del Pipeline si existe; si no, un gris cálido con borde y la cuerda del cuello).
class Bolsa extends Control:
	func _draw() -> void:
		var arte: Texture2D = BolsaUI.tex("mochila_silueta")
		if arte != null:
			draw_texture_rect(arte, Rect2(Vector2.ZERO, size), false)
			return
		var s: PackedVector2Array = BolsaUI.silueta()
		draw_colored_polygon(s, BolsaUI.COLOR_SILUETA)
		var borde := PackedVector2Array(s)
		borde.append(s[0])
		draw_polyline(borde, BolsaUI.COLOR_SILUETA_BORDE, 3.0, true)
		# La cuerda del cuello.
		var cx: float = BolsaUI.BOLSA_ANCHO * 0.5
		draw_line(Vector2(cx - 58.0, 34.0), Vector2(cx + 58.0, 34.0), BolsaUI.COLOR_SILUETA_BORDE, 4.0, true)
		draw_circle(Vector2(cx, 38.0), 5.0, BolsaUI.COLOR_SILUETA_BORDE)


## El marco de cuero con el interior de pergamino y la costura. Se dibuja entero aquí (el estilo del contenedor va vacío:
## el `_draw` de un script se ejecuta ANTES que el estilo del PanelContainer y lo taparía).
class Cuero extends PanelContainer:
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var arte: Texture2D = BolsaUI.tex("mochila_panel")
		if arte != null:
			draw_style_box(BolsaUI._nueve(arte, 48.0, 48.0), r)
			return
		BolsaUI._caja(BolsaUI.CUERO, BolsaUI.CUERO_SOMBRA, 3, 22).draw(get_canvas_item(), r)
		BolsaUI._caja(BolsaUI.PERGAMINO, BolsaUI.LINEA, 2, 12).draw(get_canvas_item(), r.grow(-20.0))
		BolsaUI.discontinuo(self, BolsaUI.camino(r.grow(-8.0), 16.0), BolsaUI.COSTURA, 2.0, 7.0, 5.0)


class Solapa extends Control:
	var texto: String = "Mochila"

	func _init() -> void:
		custom_minimum_size = Vector2(230.0, 48.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var arte: Texture2D = BolsaUI.tex("mochila_solapa")
		if arte != null:
			draw_texture_rect(arte, Rect2(Vector2.ZERO, size), false)
		else:
			var forma := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h - 14.0), Vector2(w * 0.5, h), Vector2(0, h - 14.0)])
			draw_colored_polygon(forma, BolsaUI.SOLAPA)
			var borde := PackedVector2Array(forma)
			borde.append(forma[0])
			draw_polyline(borde, BolsaUI.CUERO_SOMBRA, 3.0, true)
			var costura := PackedVector2Array([Vector2(7, 6), Vector2(w - 7.0, 6), Vector2(w - 7.0, h - 19.0), Vector2(w * 0.5, h - 9.0), Vector2(7, h - 19.0), Vector2(7, 6)])
			BolsaUI.discontinuo(self, costura, BolsaUI.CUERO, 1.5, 5.0, 4.0)
			# Hebilla pequeña en la punta.
			var hb := Rect2(Vector2(w * 0.5 - 7.0, h - 17.0), Vector2(14.0, 12.0))
			draw_rect(hb, BolsaUI.HEBILLA)
			draw_rect(hb, BolsaUI.CUERO_SOMBRA, false, 1.5)
			draw_rect(Rect2(hb.position + Vector2(5.0, 3.0), Vector2(4.0, 6.0)), BolsaUI.CUERO_SOMBRA)
		var f: Font = TemaInterfaz.fuente()
		draw_string(f, Vector2(0.0, h * 0.5 + 6.0), texto, HORIZONTAL_ALIGNMENT_CENTER, w, 22, BolsaUI.TINTA)


## El botón redondo de cuero con una X.
class Cerrar extends Control:
	signal pulsado
	var _encima: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(32.0, 32.0)
		size = Vector2(32.0, 32.0)
		tooltip_text = "Cerrar [I / Esc]"
		mouse_entered.connect(func(): _encima = true; queue_redraw())
		mouse_exited.connect(func(): _encima = false; queue_redraw())

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var arte: Texture2D = BolsaUI.tex("mochila_cerrar")
		if arte != null:
			draw_texture_rect(arte, Rect2(Vector2.ZERO, size), false, Color(1.15, 1.15, 1.15) if _encima else Color.WHITE)
			return
		var relleno: Color = BolsaUI.CUERO.lightened(0.18) if _encima else BolsaUI.CUERO
		draw_circle(c, 16.0, BolsaUI.CUERO_SOMBRA)
		draw_circle(c, 14.0, relleno)
		draw_arc(c, 11.0, 0.0, TAU, 24, BolsaUI.COSTURA, 1.2, true)
		draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), BolsaUI.PERGAMINO, 2.5, true)
		draw_line(c + Vector2(-5, 5), c + Vector2(5, -5), BolsaUI.PERGAMINO, 2.5, true)

	func _gui_input(event: InputEvent) -> void:
		var m := event as InputEventMouseButton
		if m != null and m.pressed and m.button_index == MOUSE_BUTTON_LEFT:
			pulsado.emit()


## La moneda del oro, abajo a la derecha del panel. El arte de Pablo (poc_25d/ui/mochila_moneda.png, 68×54) se pinta a la
## mitad de su tamaño para que quede nítido en pantallas de densidad normal; sin el PNG se dibuja la moneda de Objetos.
class Moneda extends Control:
	var morral := false
	const ESCALA: float = 0.5

	func _init() -> void:
		custom_minimum_size = Vector2(34.0, 27.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if morral:
			BolsaUI.ArteMorral.dibujar(self,"oro",size*0.5,32)
			return
		var arte: Texture2D = BolsaUI.tex("mochila_moneda")
		if arte != null:
			draw_texture_rect(arte, Rect2((size - arte.get_size() * ESCALA) * 0.5, arte.get_size() * ESCALA), false)
		else:
			Objetos.dibujar(self, "oro", size * 0.5, size.y * 0.4)


static func _etiqueta(tam_fuente: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam_fuente)
	l.add_theme_color_override("font_color", TINTA)
	l.add_theme_constant_override("outline_size", 0)         # el tema pone contorno oscuro a las etiquetas; sobre pergamino la tinta se lee sola
	return l


static func _margenes(s: StyleBox, izq: float, arr: float, der: float, aba: float) -> void:
	s.content_margin_left = izq
	s.content_margin_top = arr
	s.content_margin_right = der
	s.content_margin_bottom = aba


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Velo negro al 35 % detrás de la mochila (solo mientras está abierta: si no, no estorba al ratón).
	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.visible = false
	add_child(_velo)

	# La mochila abierta: _marco (se anima) -> _panel (cuero) + botón de cerrar.
	_marco = Control.new()
	_marco.theme = TemaInterfaz.tema()        # fuente, tooltips y paneles comunes de la interfaz (tema_interfaz.gd); los colores propios del cuero se quedan
	_marco.visible = false
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marco)

	_panel = Cuero.new()
	var sb_panel := StyleBoxEmpty.new()
	_margenes(sb_panel, 36.0, 22.0, 36.0, 34.0)
	_panel.add_theme_stylebox_override("panel", sb_panel)
	_marco.add_child(_panel)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	_panel.add_child(caja)

	# La solapa cuelga del borde de arriba, centrada, y es el título.
	_solapa = Solapa.new()
	_solapa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	caja.add_child(_solapa)

	# La bolsa: un solo control con la silueta, y los huecos colgando de él en sus anclas. Medida fija: el marco mide lo mismo al abrir.
	_rejilla = Bolsa.new()
	_rejilla.custom_minimum_size = Vector2(BOLSA_ANCHO, BOLSA_ALTO)
	_rejilla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(_rejilla)

	# La banda bajo la bolsa: el nombre del objeto elegido y, debajo, qué hace.
	_info = _etiqueta(15)
	_info.custom_minimum_size = Vector2(BOLSA_ANCHO, 44.0)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(_info)

	# Última fila: la ayuda a la izquierda y, a la derecha, el oro (moneda + cifra).
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(fila)
	var pista := _etiqueta(13)
	pista.add_theme_color_override("font_color", TINTA)         # antes al 80 %: bajaba el contraste sobre el pergamino
	pista.text = "[I / Esc] cerrar   [↑↓←→] elegir   [Enter] beber"
	pista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pista.size_flags_vertical = Control.SIZE_SHRINK_END
	fila.add_child(pista)
	fila.add_child(Moneda.new())
	_oro = _etiqueta(20)
	_oro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_oro.tooltip_text = "Oro"
	_oro.mouse_filter = Control.MOUSE_FILTER_PASS
	fila.add_child(_oro)

	_cerrar = Cerrar.new()
	_cerrar.pulsado.connect(func(): if abierta: alternar())
	_marco.add_child(_cerrar)

	get_viewport().size_changed.connect(_colocar)
	Estado.i().cambiado.connect(_refrescar)
	_refrescar()


func _exit_tree() -> void:
	# Cambiar de escena con la mochila abierta no puede dejar el mundo pausado.
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if abierta and is_inside_tree():
		get_tree().paused = false


## Mide el marco, lo centra y devuelve la posición de reposo.
func _colocar() -> Vector2:
	if _panel == null:
		return Vector2.ZERO
	_panel.size = _panel.get_combined_minimum_size()
	_marco.size = _panel.size
	_marco.pivot_offset = _marco.size * 0.5
	_cerrar.position = Vector2(_marco.size.x - 40.0, 3.0)
	var vista: Vector2 = get_viewport().get_visible_rect().size
	var reposo: Vector2 = ((vista - _marco.size) * 0.5).round()
	reposo.y = maxf(8.0, reposo.y)       # si la ventana es baja, que al menos no se salga por arriba
	if abierta and (_tween == null or not _tween.is_running()):
		_marco.position = reposo
	return reposo


func alternar() -> void:
	abierta = not abierta
	Sonidos.play(self, "bolsa", -4.0, 1.0 if abierta else 0.85)
	get_tree().paused = abierta
	_refrescar()
	_animar(abierta)


## Abre/cierra como el grimorio: sube desde abajo y escala de 0,9 a 1 con TRANS_BACK, con el velo; al cerrar, lo inverso
## más rápido. El tween ignora el time_scale y corre aunque el árbol esté pausado.
func _animar(abre: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var reposo: Vector2 = _colocar()
	var fuera: Vector2 = reposo + Vector2(0.0, SUBIDA)
	_tween = create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	if abre:
		_marco.visible = true
		_velo.visible = true
		_velo.mouse_filter = Control.MOUSE_FILTER_STOP
		_marco.mouse_filter = Control.MOUSE_FILTER_PASS
		_marco.position = fuera
		_marco.scale = Vector2(0.9, 0.9)
		_marco.modulate.a = 0.0
		_velo.color.a = 0.0
		_tween.tween_property(_marco, "position", reposo, T_ABRIR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_marco, "scale", Vector2.ONE, T_ABRIR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_marco, "modulate:a", 1.0, T_ABRIR * 0.6)
		_tween.tween_property(_velo, "color:a", VELO_ALFA, T_ABRIR)
	else:
		_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tween.tween_property(_marco, "position", fuera, T_CERRAR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_tween.tween_property(_marco, "scale", Vector2(0.9, 0.9), T_CERRAR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_tween.tween_property(_marco, "modulate:a", 0.0, T_CERRAR)
		_tween.tween_property(_velo, "color:a", 0.0, T_CERRAR)
		_tween.chain().tween_callback(_ocultar)


func _ocultar() -> void:
	if abierta:
		return
	_marco.visible = false
	_velo.visible = false


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.is_action("mochila"):
		get_viewport().set_input_as_handled()
		alternar()
	elif k.is_action("pausa") and abierta:
		get_viewport().set_input_as_handled()
		alternar()
	elif abierta:
		match k.keycode:
			KEY_UP:
				get_viewport().set_input_as_handled()
				mover(Vector2.UP)
			KEY_DOWN:
				get_viewport().set_input_as_handled()
				mover(Vector2.DOWN)
			KEY_LEFT:
				get_viewport().set_input_as_handled()
				mover(Vector2.LEFT)
			KEY_RIGHT:
				get_viewport().set_input_as_handled()
				mover(Vector2.RIGHT)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				get_viewport().set_input_as_handled()
				usar_elegido()


func _refrescar() -> void:
	var e: Estado = Estado.i()
	_oro.text = str(e.oro)
	if not abierta:
		return
	for h in _huecos:
		if is_instance_valid(h):
			(h as Node).queue_free()
	_huecos.clear()
	# Una entrada por pila (si hay más de 9, ocupa varios huecos), en orden de categoría; cada una en su ancla.
	var pilas: Array = _pilas(e)
	var anc: PackedVector2Array = anclas()
	for i in range(anc.size()):
		var h := Hueco.new()
		h.tam = TAM_BOLSA
		h.indice = i
		h.bloqueado = i >= e.capacidad
		if i < pilas.size() and not h.bloqueado:
			h.id = String(pilas[i][0])
			h.cantidad = int(pilas[i][1])
			h.cura = Objetos.cura(h.id)
			h.tooltip_text = "%s\n%s" % [Objetos.nombre(h.id), Objetos.descripcion(h.id)]
			h.pulsado = _usar
			h.al_pasar = _elegir
		elif h.bloqueado:
			h.tooltip_text = "Hueco bloqueado: el alquimista puede ampliar la mochila"
		h.size = Vector2(TAM_BOLSA, TAM_BOLSA)
		h.position = anc[i] - Vector2(TAM_BOLSA, TAM_BOLSA) * 0.5
		_rejilla.add_child(h)
		_huecos.append(h)
	# La selección sigue en su hueco si aún tiene objeto; si no, pasa al primero con objeto.
	if _sel < 0 or _sel >= _huecos.size() or (_huecos[_sel] as Hueco).id == "":
		_sel = _primero_ocupado()
	_elegir(_sel)


## ¿Qué hueco está elegido? (-1 = ninguno). Para las pruebas y para quien quiera leerlo.
func elegido() -> int:
	return _sel


func hueco(i: int) -> Hueco:
	return _huecos[i] as Hueco if i >= 0 and i < _huecos.size() else null


func _primero_ocupado() -> int:
	for i in range(_huecos.size()):
		if (_huecos[i] as Hueco).id != "":
			return i
	return -1


## Elige un hueco (ratón o teclado): pinta su aro y pone su nombre en la banda de debajo de la bolsa.
func _elegir(i: int) -> void:
	_sel = i
	for k in range(_huecos.size()):
		var h: Hueco = _huecos[k]
		var ahora: bool = k == _sel and h.id != ""
		if h.elegido != ahora:
			h.elegido = ahora
			h.queue_redraw()
	_pintar_nombre()


## La banda: nombre del objeto elegido y su descripción; sin elegido, cuántos huecos se usan.
func _pintar_nombre() -> void:
	var e: Estado = Estado.i()
	var h: Hueco = hueco(_sel)
	if h != null and h.id != "":
		var cal: String = MarcoCalidad.normalizar(h.calidad)
		var rareza: String = "" if cal == Objetos.CALIDAD_COMUN else "  ·  " + String((Objetos.CALIDADES[cal] as Dictionary)["nombre"])
		_info.text = "%s%s\n%s" % [Objetos.nombre(h.id), rareza, Objetos.descripcion(h.id)]
	else:
		_info.text = "%d/%d huecos" % [e.huecos_usados(), e.capacidad]


## Mueve la elección con las flechas: al hueco con objeto más cercano en esa dirección. Sin elegido, empieza por el primero.
func mover(dir: Vector2) -> void:
	if _huecos.is_empty():
		return
	if _sel < 0 or hueco(_sel).id == "":
		_elegir(_primero_ocupado())
		return
	var validos: Array = []
	for h in _huecos:
		validos.append((h as Hueco).id != "")
	var j: int = vecino(_sel, dir, validos)
	if j >= 0:
		_elegir(j)


## Usa el objeto elegido (Enter / Espacio / E): hoy solo las pociones se usan.
func usar_elegido() -> void:
	var h: Hueco = hueco(_sel)
	if h != null and h.id != "":
		_usar(h.id)


func _usar(id: String) -> void:
	if id == "pocion":
		var j: Node = get_tree().get_first_node_in_group("player")
		if j != null and j.has_method("usar_pocion"):
			# En 3D el jugador solo bebe con el árbol en marcha: se cierra la mochila antes (y se reanuda el mundo).
			if abierta and j.get("jugador") != null:
				alternar()
			j.call("usar_pocion")


func _pilas(e: Estado) -> Array:
	return ordenar(e.items)
