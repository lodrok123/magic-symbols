class_name PaginaMapa
extends Control
## La pestaña MAPA del libro (13/11/2026): el mapa de la zona que Mid va cartografiando al andar (Cartografia). Cerrada (con candado) hasta que Marimanta
## le enseña a cartografiar.
## 22/12/2026 (Pablo: «que el mapa sea natural»): ya no son cuadros de colores sino un dibujo de cuaderno de campo sobre la propia página:
##   · `mapa_tinta.gdshader` (un ColorRect por detrás) pinta a la acuarela el suelo, el agua y los caminos, con contornos redondos y bordes deshilachados;
##   · aquí, a pluma: los árboles (o nada, si es cueva o ruinas: allí el shader raya la roca), la hierba alta, las piedras, la ruta de Mid como una senda de
##     trazos, los nombres de los lugares vistos, las salidas y Mid.
## Todo sale de las letras del mapa y es siempre igual para la misma casilla (`_azar`): lo ya dibujado no cambia al descubrir más.

const PIE := 26.0
const TAM_CASILLA := 13.0           ## px por casilla cuando aún hay poco dibujado; al crecer el mapa encoge para que quepa…
const TAM_MINIMO := 7.5             ## …hasta aquí: por debajo no se leería, y se sigue a Mid
const TITULO := Vector2(150.0, 46.0) ## el hueco del título «Mapa», arriba a la izquierda
const HUECO_LOMO := 36.0            ## px que se salta el dibujo en la varilla del libro: el pasillo que llega a ella sigue en la otra hoja
const SHADER_TINTA := preload("res://presentacion/ui/mapa_tinta.gdshader")
const C_COPA := [Color("a9b27a"), Color("9aa86c"), Color("b7b77f"), Color("8f9f66")]
const C_TINTA := Color(0.24, 0.16, 0.10)
const C_HOJA := Color(0.97, 0.89, 0.73)       ## el pergamino de la lámina: halo de los rótulos
const C_RUTA := Color(0.62, 0.16, 0.12)
const C_MID := Color(0.80, 0.12, 0.10)
const CAMINO := "g"
const AGUA := "~"
const PIEDRA := "Rc-L"
const HIERBA_ALTA := "v"
const COPAS_FONDO := 3              ## casillas de bosque que se llenan de árboles desde el borde de lo que se pisa

var menu: Node
var _tinta: ColorRect
var _o := Vector2.ZERO              ## dónde cae la casilla (0,0)
var _s := TAM_CASILLA
var _vista := Vector2.ZERO          ## lo que ocupa el dibujo (la página menos el pie)
var _rotulos: Array = []            ## Rect2 de los nombres ya puestos: el siguiente no se monta encima


func _ready() -> void:
	clip_contents = true
	_tinta = ColorRect.new()
	_tinta.name = "Tinta"
	_tinta.show_behind_parent = true
	_tinta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SHADER_TINTA
	_tinta.material = m
	_tinta.hide()
	add_child(_tinta)
	visibility_changed.connect(_preparar_tinta)


## Coloca el mapa en la página y pasa las casillas vistas al shader. Se hace al abrir la página (con el libro abierto el juego está parado).
func _preparar_tinta() -> void:
	if _tinta == null or not is_visible_in_tree():
		return
	var w := Cartografia.ancho()
	var h := Cartografia.alto()
	_tinta.visible = Cartografia.desbloqueado() and w > 0 and h > 0
	if not _tinta.visible:
		return
	_vista = Vector2(size.x, size.y - PIE)
	_encuadrar()
	_tinta.position = Vector2.ZERO
	_tinta.size = _vista
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var c := Vector2i(x, y)
			var l := Cartografia.letra(c)
			var piedra_en_agua: bool = PIEDRA.contains(l) and _junto_a(c, AGUA)
			img.set_pixel(x, y, Color(1.0 if Cartografia.cuenta(c) else 0.0, 1.0 if l == AGUA else (0.45 if piedra_en_agua else 0.0),
				1.0 if l == CAMINO else 0.0, 1.0 if Cartografia.visto(c) else 0.0))
	var m := _tinta.material as ShaderMaterial
	m.set_shader_parameter("datos", ImageTexture.create_from_image(img))
	m.set_shader_parameter("casillas", Vector2(w, h))
	m.set_shader_parameter("origen", _o)
	m.set_shader_parameter("paso", _s)
	m.set_shader_parameter("pagina", _vista)
	m.set_shader_parameter("lomo", _lomo())
	m.set_shader_parameter("titulo", TITULO)
	m.set_shader_parameter("hueco", HUECO_LOMO)
	m.set_shader_parameter("modo", {"cueva": 1, "ruinas": 2}.get(_bioma(), 0))
	queue_redraw()


## 3/12/2026: en las ruinas de interior (`Cartografia.libre`) la masa es muro, diga lo que diga la zona del mapa.
func _bioma() -> String:
	return "ruinas" if Cartografia.libre else Cartografia.bioma


func _lomo() -> float:
	return (MenuPestanas.LOMO_IZQ + MenuPestanas.LOMO_DER) * 0.5


## Escala y sitio del dibujo: lo descubierto, entero si cabe. Si es poco, en la hoja derecha; si no cabe ni al mínimo, se sigue a Mid sin dejar papel de sobra.
func _encuadrar() -> void:
	var caja: Rect2 = _descubierto()
	var util: Vector2 = _vista - Vector2(24.0 + HUECO_LOMO, 24.0)
	var izq: float = 12.0 + HUECO_LOMO * 0.5         # `_px` separa las dos hojas: aquí se cuenta con el dibujo aún junto
	_s = clampf(minf(util.x / caja.size.x, util.y / caja.size.y), TAM_MINIMO, TAM_CASILLA)
	var foco: Vector2 = Vector2(Cartografia.jugador) + Vector2(0.5, 0.5) if Cartografia.jugador.x >= 0 else caja.get_center()
	var hoja_der := Vector2((_lomo() + size.x) * 0.5, _vista.y * 0.5)
	if caja.size.x * _s <= size.x - MenuPestanas.LOMO_DER:
		_o.x = hoja_der.x - HUECO_LOMO * 0.5 - caja.get_center().x * _s
	elif caja.size.x * _s <= util.x:
		_o.x = _lomo() - caja.get_center().x * _s
	else:
		_o.x = clampf(_lomo() - foco.x * _s, _vista.x - izq - caja.end.x * _s, izq - caja.position.x * _s)
	if caja.size.y * _s <= util.y:
		_o.y = _vista.y * 0.5 - caja.get_center().y * _s
	else:
		_o.y = clampf(_vista.y * 0.5 - foco.y * _s, _vista.y - 12.0 - caja.end.y * _s, 12.0 - caja.position.y * _s)


## Lo cartografiado, en casillas (todo el mapa si aún no hay nada).
func _descubierto() -> Rect2:
	var r := Rect2()
	var hay: bool = false
	for y in range(Cartografia.alto()):
		for x in range(Cartografia.ancho()):
			if Cartografia.visto(Vector2i(x, y)):
				var c := Rect2(x, y, 1, 1)
				r = r.merge(c) if hay else c
				hay = true
	return r if hay else Rect2(0, 0, Cartografia.ancho(), Cartografia.alto())


func _junto_a(c: Vector2i, letra: String) -> bool:
	for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		if Cartografia.letra(c + v) == letra:
			return true
	return false


## Azar fijo de una casilla (0..1): el dibujo no baila de una vez a otra.
static func _azar(c: Vector2i, k: int) -> float:
	return float(absi(hash(Vector3i(c.x, c.y, k))) % 10007) / 10007.0


func _px(c: Vector2) -> Vector2:
	var p: Vector2 = _o + c * _s
	p.x += HUECO_LOMO * (0.5 if p.x > _lomo() else -0.5)
	return p


## Cuánta tinta cabe en un punto: nada en la varilla del lomo ni en el filo de la hoja.
func _aire(p: Vector2, margen: float = 0.0) -> float:
	var filo: float = minf(minf(p.x, _vista.x - p.x), minf(p.y, _vista.y - p.y)) - margen
	var titulo: float = smoothstep(0.0, 14.0, maxf(p.x - TITULO.x, p.y - TITULO.y) - margen)
	return titulo * smoothstep(0.0, 14.0, filo) * smoothstep(HUECO_LOMO * 0.5 - 5.0, HUECO_LOMO * 0.5 + 2.0, absf(p.x - _lomo()) - margen * 0.5)


func _draw() -> void:
	var f: Font = TemaInterfaz.fuente()
	if not Cartografia.desbloqueado():
		_cerrada(f)
		return
	if Cartografia.alto() == 0:
		_en_hoja_derecha(f, "Esta zona aún no tiene mapa.", size.y * 0.45, 18)
		return
	_rotulos.clear()
	var desde := Vector2i((Vector2.ZERO - _o) / _s) - Vector2i.ONE * 3
	var hasta := Vector2i((_vista - _o) / _s) + Vector2i.ONE * 3
	desde = desde.clamp(Vector2i.ZERO, Vector2i(Cartografia.ancho(), Cartografia.alto()))
	hasta = hasta.clamp(Vector2i.ZERO, Vector2i(Cartografia.ancho(), Cartografia.alto()))
	var bosque: bool = _bioma() == "bosque"
	# Por filas, de arriba abajo: el árbol de delante tapa el pie del de detrás.
	for y in range(desde.y, hasta.y):
		for x in range(desde.x, hasta.x):
			var c := Vector2i(x, y)
			if not Cartografia.visto(c):
				continue
			var l := Cartografia.letra(c)
			if l == "#":
				if bosque:
					_arbol(c)
			elif l == HIERBA_ALTA:
				_hierba(c)
			elif PIEDRA.contains(l):
				_piedra(c)
	for tramo in _senda():
		_trazos(tramo)
	for sal in Cartografia.salidas:
		if Cartografia.visto(sal["celda"]):
			_salida(f, sal)
	_dibujar_mid()                    # antes que los nombres: así ninguno se le pone encima
	for l in Cartografia.lugares:
		if Cartografia.lugar_visto(l["zona"]):
			var z: Rect2i = l["zona"]
			_nombre(f, String(l["nombre"]), _px(Vector2(z.position) + Vector2(z.size) * 0.5), 13, true)
	_pie(f)


## Un árbol de cuaderno: copa de tres a cinco lóbulos con su aguada, tronco y dos trazos de sombra. Se siembran junto a lo que se pisa y ralean hacia dentro.
func _arbol(c: Vector2i) -> void:
	var hondo := _fondo(c)
	if hondo > COPAS_FONDO or _azar(c, 1) > [0.0, 0.62, 0.55, 0.38][hondo] * minf(1.0, _s / 10.0):
		return
	var p := _px(Vector2(c) + Vector2(0.5 + (_azar(c, 2) - 0.5) * 0.7, 0.75 + (_azar(c, 3) - 0.5) * 0.6))
	var r: float = maxf(_s, 10.0) * lerpf(0.42, 0.66, _azar(c, 4))      # con el mapa encogido, los árboles no menguan del todo
	var a: float = _aire(p, r * 0.6) * (1.0 if hondo < COPAS_FONDO else 0.7)
	if a < 0.05:
		return
	var tinta := Color(C_TINTA, 0.78 * a)
	draw_line(p, p + Vector2(0.0, -r * 0.7), tinta, 1.6, true)
	draw_line(p + Vector2(-r * 0.45, 0.6), p + Vector2(r * 0.55, 0.6), Color(C_TINTA, 0.35 * a), 1.0, true)
	var centro := p + Vector2(0.0, -r * 1.25)
	var lobulos: int = 4 + int(_azar(c, 5) * 3.0)
	var fase: float = _azar(c, 6) * TAU
	var copa := PackedVector2Array()
	for k in range(24):
		var t: float = TAU * float(k) / 24.0
		var bulto: float = 0.84 + 0.20 * absf(sin(t * float(lobulos) * 0.5 + fase))
		copa.append(centro + Vector2(cos(t) * bulto, sin(t) * bulto * 0.92) * r)
	var verde: Color = C_COPA[int(_azar(c, 7) * 3.99)]
	draw_colored_polygon(copa, Color(verde, 0.94 * a))
	copa.append(copa[0])
	draw_polyline(copa, tinta, 1.1, true)
	draw_arc(centro + Vector2(r * 0.12, r * 0.10), r * 0.52, 0.15, 1.35, 6, Color(C_TINTA, 0.45 * a), 1.0, true)


## A cuántas casillas está lo que se pisa (1 = pegado); COPAS_FONDO + 1 si no lo hay cerca.
func _fondo(c: Vector2i) -> int:
	for n in range(1, COPAS_FONDO + 1):
		for dy in range(-n, n + 1):
			for dx in range(-n, n + 1):
				if maxi(absi(dx), absi(dy)) == n and Cartografia.cuenta(c + Vector2i(dx, dy)):
					return n
	return COPAS_FONDO + 1


func _hierba(c: Vector2i) -> void:
	if _azar(c, 11) > 0.6:
		return
	var p := _px(Vector2(c) + Vector2(0.3 + _azar(c, 12) * 0.4, 0.6 + _azar(c, 13) * 0.3))
	var col := Color(0.30, 0.36, 0.16, 0.75 * _aire(p))
	for k in range(3):
		var dx: float = (float(k) - 1.0) * 2.2
		draw_line(p + Vector2(dx * 0.5, 0.0), p + Vector2(dx, -_s * lerpf(0.28, 0.42, _azar(c, 14 + k))), col, 1.0, true)


func _piedra(c: Vector2i) -> void:
	for k in range(2):
		if _azar(c, 20 + k) > 0.7:
			continue
		var p := _px(Vector2(c) + Vector2(0.25 + 0.5 * float(k) + (_azar(c, 22 + k) - 0.5) * 0.3, 0.25 + _azar(c, 24 + k) * 0.5))
		var r: float = _s * lerpf(0.13, 0.22, _azar(c, 26 + k))
		var canto := PackedVector2Array()
		for i in range(7):
			var t: float = TAU * float(i) / 7.0
			canto.append(p + Vector2(cos(t), sin(t) * 0.75) * r * lerpf(0.8, 1.15, _azar(c, 30 + i + 7 * k)))
		var a := _aire(p)
		draw_colored_polygon(canto, Color(0.80, 0.76, 0.68, 0.9 * a))
		canto.append(canto[0])
		draw_polyline(canto, Color(C_TINTA, 0.6 * a), 1.0, true)


## LA SENDA DE MID. Las casillas pisadas son una mancha (donde se anda en círculos, un borrón): se adelgazan hasta una línea de una casilla (Zhang-Suen),
## se cortan en tramos entre cruces y se suavizan. Devuelve una lista de polilíneas en px.
func _senda() -> Array:
	var set_: Dictionary = {}
	for y in range(Cartografia.alto()):
		for x in range(Cartografia.ancho()):
			if Cartografia.pisado(Vector2i(x, y)):
				set_[Vector2i(x, y)] = true
	_adelgazar(set_)
	var tramos: Array = []
	var hechos: Dictionary = {}         # aristas ya recorridas
	var nudos: Array = []
	var resto: Array = []
	for c in set_:
		(resto if _vecinas(set_, c).size() == 2 else nudos).append(c)
	for inicio in nudos + resto:        # `resto` al final: solo quedan los lazos cerrados
		for v in _vecinas(set_, inicio):
			if hechos.has([inicio, v]):
				continue
			var linea: Array = [inicio, v]
			hechos[[inicio, v]] = true
			hechos[[v, inicio]] = true
			while true:
				var ultima: Vector2i = linea[-1]
				var vs: Array = _vecinas(set_, ultima)
				if vs.size() != 2 or ultima == inicio:
					break
				var sig: Vector2i = vs[0] if vs[1] == linea[-2] else vs[1]
				if hechos.has([ultima, sig]):
					break
				hechos[[ultima, sig]] = true
				hechos[[sig, ultima]] = true
				linea.append(sig)
			tramos.append(_suavizar(linea))
	return tramos


## Las casillas de la línea que tocan a `c`; una diagonal no cuenta si ya se llega por un lado.
static func _vecinas(set_: Dictionary, c: Vector2i) -> Array:
	var r: Array = []
	for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		if set_.has(c + v):
			r.append(c + v)
	for v in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		if set_.has(c + v) and not set_.has(c + Vector2i(v.x, 0)) and not set_.has(c + Vector2i(0, v.y)):
			r.append(c + v)
	return r


static func _adelgazar(set_: Dictionary) -> void:
	const VUELTA: Array = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
	var cambia: bool = true
	while cambia:
		cambia = false
		for fase in range(2):
			var fuera: Array = []
			for c in set_:
				var p: Array = []
				var n: int = 0
				for v in VUELTA:
					var hay: bool = set_.has(c + v)
					p.append(hay)
					n += 1 if hay else 0
				if n < 2 or n > 6:
					continue
				var saltos: int = 0
				for i in range(8):
					if not p[i] and p[(i + 1) % 8]:
						saltos += 1
				if saltos != 1:
					continue
				# p[0] norte, p[2] este, p[4] sur, p[6] oeste
				if fase == 0 and ((p[0] and p[2] and p[4]) or (p[2] and p[4] and p[6])):
					continue
				if fase == 1 and ((p[0] and p[2] and p[6]) or (p[0] and p[4] and p[6])):
					continue
				fuera.append(c)
			for c in fuera:
				set_.erase(c)
			cambia = cambia or not fuera.is_empty()


## De casillas a una línea de mano: un temblor fijo por casilla, media móvil (los extremos no se mueven, para que los tramos sigan unidos) y dos pasadas de Chaikin.
func _suavizar(linea: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(linea.size()):
		var c: Vector2i = linea[i]
		pts.append(Vector2(c) + Vector2(0.5, 0.5) + (Vector2(_azar(c, 41), _azar(c, 42)) - Vector2(0.5, 0.5)) * 1.1)
	for _n in range(4):
		var m := pts.duplicate()
		for i in range(1, pts.size() - 1):
			m[i] = (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25
		pts = m
	for i in range(pts.size()):
		pts[i] = _px(pts[i])
	for _n in range(2):
		var q := PackedVector2Array([pts[0]])
		for i in range(pts.size() - 1):
			q.append(pts[i].lerp(pts[i + 1], 0.25))
			q.append(pts[i].lerp(pts[i + 1], 0.75))
		q.append(pts[-1])
		pts = q
	return pts


## La senda, a trazos cortos.
func _trazos(pts: PackedVector2Array) -> void:
	const TRAZO := 6.0
	const HUECO := 4.5
	var recorrido: float = 0.0
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var largo := a.distance_to(b)
		var t: float = 0.0
		while t < largo:
			var fase: float = fmod(recorrido + t, TRAZO + HUECO)
			var queda: float = (TRAZO if fase < TRAZO else TRAZO + HUECO) - fase
			var t2: float = minf(largo, t + maxf(queda, 0.05))
			if fase < TRAZO:
				var p := a.lerp(b, t / largo)
				var al: float = _aire(p)
				if al > 0.05:
					draw_line(p, a.lerp(b, t2 / largo), Color(C_RUTA, 0.85 * al), 1.8, true)
			t = t2
		recorrido += largo


## Una salida: un aro de tinta con su punto dorado, y su nombre.
func _salida(f: Font, sal: Dictionary) -> void:
	var p := _px(Vector2(sal["celda"]) + Vector2(0.5, 0.5))
	var a := _aire(p)
	if a < 0.3:
		return
	draw_circle(p, 6.0, C_HOJA)
	draw_circle(p, 3.4, MenuPestanas.DORADO)
	draw_arc(p, 6.0, 0.0, TAU, 20, C_TINTA, 1.4, true)
	_rotulos.append(Rect2(p - Vector2(7, 7), Vector2(14, 14)))
	_nombre(f, String(sal["nombre"]), p + Vector2(0.0, 18.0), 14, false)


## Mid: una gota roja clavada donde está.
func _dibujar_mid() -> void:
	if Cartografia.jugador.x < 0:
		return
	var p := _px(Vector2(Cartografia.jugador) + Vector2(0.5, 0.5))
	draw_arc(p, 3.2, 0.0, TAU, 12, Color(C_TINTA, 0.5), 1.0, true)
	var cab := p + Vector2(0.0, -11.0)
	var gota := PackedVector2Array([p])
	for k in range(15):
		var t: float = lerpf(PI * 0.86, PI * 2.14, float(k) / 14.0)
		gota.append(cab + Vector2(cos(t), sin(t)) * 6.0)
	draw_colored_polygon(gota, C_MID)
	gota.append(gota[0])
	draw_polyline(gota, C_TINTA, 1.3, true)
	draw_circle(cab, 2.2, C_HOJA)
	_rotulos.append(Rect2(p + Vector2(-8, -19), Vector2(16, 23)))


## Un nombre centrado en `p`, con halo de pergamino. No cruza el lomo ni se sale de la hoja, y se aparta de los que ya están; si no cabe, no se escribe.
func _nombre(f: Font, texto: String, p: Vector2, tam: int, suave: bool) -> void:
	if p.x < 0.0 or p.y < 0.0 or p.x > _vista.x or p.y > _vista.y:
		return
	var an := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var izq: bool = p.x < _lomo()
	var x0: float = 4.0 if izq else MenuPestanas.LOMO_DER + 2.0
	var x1: float = (MenuPestanas.LOMO_IZQ - 2.0 if izq else size.x - 4.0) - an
	var x: float = clampf(p.x - an * 0.5, x0, maxf(x0, x1))
	for dy in [0.0, 16.0, -16.0, 32.0, -32.0]:
		var r := Rect2(x, p.y + dy - tam * 0.5, an, tam + 2.0)
		if r.intersects(Rect2(Vector2.ZERO, TITULO)) or r.position.y < 0.0 or r.end.y > _vista.y or _rotulos.any(func(o: Rect2) -> bool: return o.intersects(r)):
			continue
		var base := Vector2(x, r.position.y + tam * 0.85)
		draw_string_outline(f, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(C_HOJA, 0.95))
		draw_string(f, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(C_TINTA, 0.85) if suave else C_TINTA)
		_rotulos.append(r)
		return


## Al pie de la hoja izquierda, la zona y lo cartografiado; en la derecha, el encargo mientras dure.
func _pie(f: Font) -> void:
	var pc := Cartografia.porcentaje()
	draw_string(f, Vector2(0.0, size.y - 6.0), "%s · cartografiado %d %%" % [Cartografia.nombre_de(Cartografia.nivel), pc], HORIZONTAL_ALIGNMENT_CENTER,
		MenuPestanas.LOMO_IZQ, 15, MenuPestanas.TINTA)
	if Cartografia.nivel == Cartografia.NIVEL_ENCARGO and EncargoMarimanta.recibido() and not Flags.i().tiene(EncargoMarimanta.ENTREGADO):
		_en_hoja_derecha(f, "Encargo de Marimanta: %d %%%s" % [Cartografia.META, "  ✓" if pc >= Cartografia.META else ""], size.y - 6.0, 15)
	if Cartografia.porcentaje() == 0 and Cartografia.jugador.x < 0:
		_en_hoja_derecha(f, "En blanco: se irá dibujando conforme andes.", size.y * 0.45, 15)


func _en_hoja_derecha(f: Font, texto: String, y: float, tam: int) -> void:
	draw_string(f, Vector2(MenuPestanas.LOMO_DER, y), texto, HORIZONTAL_ALIGNMENT_CENTER, size.x - MenuPestanas.LOMO_DER, tam, MenuPestanas.TINTA)


func _cerrada(f: Font) -> void:
	# 2/12 (interfaz, tanda 3): el Mapa es una página del libro: el aviso va en la página derecha, sin caer sobre el lomo.
	var x0: float = MenuPestanas.LOMO_DER
	var ancho: float = size.x - x0
	var c := Vector2(x0 + ancho * 0.5, size.y * 0.36)
	draw_circle(c, 70.0, Color(BolsaUI.PERGAMINO_CLARO, 0.9))
	draw_arc(c, 70.0, 0.0, TAU, 48, Color(MenuPestanas.DORADO, 0.8), 3.0, true)
	MenuPestanas.icono(self, "mapa", c, 36.0, Color(0.31, 0.23, 0.15, 0.6), BolsaUI.PERGAMINO_CLARO)
	# Candado.
	var k := c + Vector2(44.0, 44.0)
	draw_arc(k + Vector2(0, -10), 9.0, PI, TAU, 16, MenuPestanas.TINTA, 3.0, true)
	draw_rect(Rect2(k + Vector2(-13, -10), Vector2(26, 20)), MenuPestanas.DORADO.darkened(0.2))
	draw_string(f, Vector2(x0, c.y + 112.0), "Sin cartografiar", HORIZONTAL_ALIGNMENT_CENTER, ancho, 28, MenuPestanas.DORADO.darkened(0.15))
	draw_string(f, Vector2(x0, c.y + 140.0), "La Maestre Marimanta te enseñará", HORIZONTAL_ALIGNMENT_CENTER, ancho, 15, MenuPestanas.TINTA)
	draw_string(f, Vector2(x0, c.y + 160.0), "a cartografiar la Fraga.", HORIZONTAL_ALIGNMENT_CENTER, ancho, 15, MenuPestanas.TINTA)
