class_name FormasHechizo
extends RefCounted
## 20/12/2026 · LA FORMA DE LO QUE SE VE DENTRO DE UNA PARED «#», SOLO PARA LOS HECHIZOS (revisión de colisiones fantasma; Pablo: «elimínalas por sistema»).
##
## En los mapas de letras la pared `#` (la masa del bosque, la roca de la cueva) bloquea su casilla ENTERA, para todos: la jugadora, los enemigos, las rutas y los
## hechizos. Para la jugadora es a propósito (detrás no hay nivel: no debe colarse en la masa), pero un hechizo que choca con la casilla entera se para en el aire,
## hasta 1,15 u antes del árbol o la piedra que hay dentro (medido con herramientas/prueba_fantasmas_hechizos.gd: el 70-90 % de los fantasmas de los bosques).
## Aquí se guardan, por casilla `#`, los cascos en planta de las piezas del decorado que caen en ella (`Pieza3D.cascos_colision`: el tronco de los árboles, el
## contorno del resto, a la altura del cuerpo; los mismos que usan los niveles horneados y `Terreno3D.huellas_poli`). Con ellos el proyectil y el haz chocan con
## el modelo y cruzan los huecos (`HechizoVivo.forma_conocida` / `toca_forma`). Una `#` sin ninguna pieza sigue siendo la casilla entera.
## No cambia nada de lo que ve la jugadora (`Terreno3D.es_parcial` / `choca_huella` no lo leen).

##
## 20/12/2026 · EL DECORADO BAJO NO PARA LOS HECHIZOS (Pablo: «Yes, fly over», tarjeta «¿pasan por encima de los helechos, raíces y matas bajas?»). Un casco cuya cima queda por
## debajo de ALTO_BAJO_U (la flecha vuela a 0,9 u del suelo) no cuenta: helechos, raíces, matas y musgo se sobrevuelan. Vale en las paredes `#` y en las casillas bloqueadas por
## decorado (`toca_sin_bajo`, que es `Terreno3D.choca_huella` sin esos cascos). Lo reactivo (zarzas, arbustos que arden, hierbas que se recogen) no es decorado de `_lotes`: sigue igual.
const ALTO_BAJO_U: float = 0.75

static var _mundo_id: int = 0
static var _formas: Dictionary = {}          ## Vector2i -> Array de PackedVector2Array (polígonos convexos cerrados en planta, mundo): pared `#`, solo lo alto
static var _bajos: Dictionary = {}           ## Vector2i -> true: casilla bloqueada (no `#`) con algún casco de decorado bajo
static var _altos: Dictionary = {}           ## Vector2i -> Array de polígonos ALTOS del decorado de las casillas bloqueadas que no son `#` (los mismos que `Terreno3D.huellas_poli`)


## Rehace la tabla si ha cambiado el nivel. Barato si no.
static func _preparar() -> void:
	var m: Node3D = Terreno3D.mundo_s
	if m == null or not is_instance_valid(m):
		_mundo_id = 0
		_formas.clear()
		return
	if m.get_instance_id() == _mundo_id:
		return
	_mundo_id = m.get_instance_id()
	_formas.clear()
	_bajos.clear()
	_altos.clear()
	var lotes: Variant = m.get("_lotes")
	if not (lotes is Dictionary):
		return
	for id in (lotes as Dictionary):
		var nubes: Array = Pieza3D.cascos_colision(String(id))
		if nubes.is_empty():
			continue
		var traspasable: bool = ColisionPieza.modo(String(id)) == "ninguna"
		for t in ((lotes as Dictionary)[id] as Array):
			var tr: Transform3D = t
			var c_pieza: Vector2i = Terreno3D.celda_de(tr.origin)
			var propia: bool = Terreno3D.bloqueada(c_pieza) and Terreno3D.letra_de(c_pieza) != "#" and Terreno3D.letra_de(c_pieza) != "~"
			var en_huella: bool = not traspasable or propia          # la misma condición con que la pone Terreno3D.calcular_huellas
			for nube in nubes:
				var p2 := PackedVector2Array()
				var cima: float = -INF
				for v in (nube as PackedVector3Array):
					var w: Vector3 = tr * v
					p2.append(Vector2(w.x, w.z))
					cima = maxf(cima, v.y * tr.basis.get_scale().y)
				var casco: PackedVector2Array = Geometry2D.convex_hull(p2)
				if casco.size() < 4:
					continue
				var bajo: bool = cima < ALTO_BAJO_U
				if en_huella:
					for dy in range(-1, 2):
						for dx in range(-1, 2):
							var q := c_pieza + Vector2i(dx, dy)
							if Terreno3D.en_mapa(q) and Terreno3D.bloqueada(q) and Terreno3D.letra_de(q) != "#" and Terreno3D.letra_de(q) != "~":
								if bajo:
									_bajos[q] = true
								else:
									if not _altos.has(q):
										_altos[q] = []
									(_altos[q] as Array).append(casco)
				var lo := Vector2(INF, INF)
				var hi := Vector2(-INF, -INF)
				for q in casco:
					lo = lo.min(q)
					hi = hi.max(q)
				var c0: Vector2i = Terreno3D.celda_de(Vector3(lo.x, 0.0, lo.y))
				var c1: Vector2i = Terreno3D.celda_de(Vector3(hi.x, 0.0, hi.y))
				for cy in range(c0.y, c1.y + 1):
					for cx in range(c0.x, c1.x + 1):
						var c := Vector2i(cx, cy)
						if Terreno3D.en_mapa(c) and Terreno3D.letra_de(c) == "#":
							if not _formas.has(c):
								_formas[c] = []
							if not bajo:
								(_formas[c] as Array).append(casco)       # una `#` con solo decorado bajo se conoce, pero no tiene nada con que chocar


## Olvida la tabla (un nivel que cambia sus piezas en juego, las pruebas).
static func olvidar() -> void:
	_mundo_id = 0
	_formas.clear()
	_bajos.clear()
	_altos.clear()


## ¿Hay cascos de decorado conocidos dentro de la pared `#` de la casilla `c`?
static func tiene(c: Vector2i) -> bool:
	_preparar()
	return _formas.has(c)


## ¿Toca el punto `p` (en planta), con un margen `margen`, alguno de los cascos de la casilla `c`?
static func toca(c: Vector2i, p: Vector3, margen: float) -> bool:
	_preparar()
	var p2 := Vector2(p.x, p.z)
	for poli in (_formas.get(c, []) as Array):
		var pl: PackedVector2Array = poli
		if Geometry2D.is_point_in_polygon(p2, pl):
			return true
		for i in range(pl.size() - 1):
			if p2.distance_to(Geometry2D.get_closest_point_to_segment(p2, pl[i], pl[i + 1])) <= margen:
				return true
	return false


## ¿Hay decorado bajo en la casilla bloqueada (no `#`) `c`? Solo entonces cambia algo `toca_sin_bajo`.
static func tiene_bajo(c: Vector2i) -> bool:
	_preparar()
	return _bajos.has(c)


## `Terreno3D.choca_huella` sin el decorado bajo (mapas de letras): ¿toca el punto `p` lo que ocupa `c`, a la altura del vuelo de un hechizo?
## Las mismas formas que `FuenteCasillas.choca_punto` (cascos de piezas, círculos de las piezas sin casco, formas de los objetos de juego), quitando los cascos bajos.
static func toca_sin_bajo(c: Vector2i, p: Vector3) -> bool:
	_preparar()
	var f: Terreno3D.FuenteSolidez = Terreno3D.fuente
	if not (f is Terreno3D.FuenteCasillas):
		return Terreno3D.choca_huella(c, p)
	var hay_forma: bool = _bajos.has(c)
	var p2 := Vector2(p.x, p.z)
	for poli in (_altos.get(c, []) as Array):
		hay_forma = true
		if _toca_poli(p2, poli as PackedVector2Array, Terreno3D.FuenteSolidez.RADIO_CUERPO):
			return true
	if Terreno3D.huellas.has(c):
		hay_forma = true
		for h in (Terreno3D.huellas[c] as Array):
			var hv: Vector3 = h
			if Vector2(p.x - hv.x, p.z - hv.y).length() <= hv.z + Terreno3D.MARGEN_HUELLA:
				return true
	var l: String = Terreno3D.letra_de(c)
	if Terreno3D.bloqueada(c) and l != "#" and l != "~" and l != " ":
		var toca: int = f._toca_formas(c, p)
		if toca == 1:
			return true
		if toca == 0:
			hay_forma = true
	return not hay_forma


static func _toca_poli(p2: Vector2, pl: PackedVector2Array, margen: float) -> bool:
	if Geometry2D.is_point_in_polygon(p2, pl):
		return true
	for i in range(pl.size() - 1):
		if p2.distance_to(Geometry2D.get_closest_point_to_segment(p2, pl[i], pl[i + 1])) <= margen:
			return true
	return false
