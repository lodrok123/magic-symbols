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

const Decorado = preload("res://presentacion/tabla_decorado_bioma.gd")
# Instancias del muro de árboles. Una malla de consulta por recurso, no por árbol.
static var _empalizadas: Dictionary = {}
static var _bosque: Dictionary = {}
static var _triangulos: Dictionary = {}
static var _mundo_id: int = 0
static var _formas: Dictionary = {}          ## Vector2i -> Array de PackedVector2Array (polígonos convexos cerrados en planta, mundo): pared `#`, solo lo alto
static var _bajos: Dictionary = {}           ## Vector2i -> true: casilla bloqueada (no `#`) con algún casco de decorado bajo
static var _altos: Dictionary = {}           ## Vector2i -> Array de polígonos ALTOS del decorado de las casillas bloqueadas que no son `#` (los mismos que `Terreno3D.huellas_poli`)


## Rehace la tabla si ha cambiado el nivel. Barato si no.
static func _preparar() -> void:
	var m: Node3D = Terreno3D.mundo_s
	if m == null or not is_instance_valid(m):
		olvidar()
		return
	if m.get_instance_id() == _mundo_id:
		return
	olvidar()
	_mundo_id = m.get_instance_id()
	var lotes: Variant = m.get("_lotes")
	if not (lotes is Dictionary):
		return
	var cierre: Dictionary = {}
	var masa: Dictionary = {}
	if m.get("estilo") == "bosque" and m.has_method("_plantilla"):
		for fila in Decorado.filas("bosque", "cierre_borde"):
			cierre[fila[0]] = true
		for fila in Decorado.filas("bosque", "masa_menor"):
			masa[fila[0]] = true
	for id in (lotes as Dictionary):
		var ribete := cierre.has(id)
		var natural := not cierre.is_empty() and (ribete or masa.has(id) or Decorado.es_arbol(String(id)))
		var nubes: Array = Pieza3D.cascos_colision(String(id))
		if nubes.is_empty():
			continue
		var traspasable: bool = ColisionPieza.modo(String(id)) == "ninguna"
		for t in ((lotes as Dictionary)[id] as Array):
			var tr: Transform3D = t
			var c_pieza: Vector2i = Terreno3D.celda_de(tr.origin)
			if not cierre.is_empty() and id == "empalizada_goblin":
				_empalizadas[c_pieza] = tr
			var en_masa := natural and Terreno3D.en_mapa(c_pieza) and Terreno3D.letra_de(c_pieza) == "#"
			if en_masa:
				if not _bosque.has(c_pieza):
					_bosque[c_pieza] = []
				if not ribete:
					_bosque[c_pieza].append([id, tr])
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
				# El cierre señala el límite para caminar. No proyectar su silueta
				# sobre la altura de vuelo. Las raíces de puzle son objetos aparte.
				var bajo: bool = cima < ALTO_BAJO_U or (ribete and en_masa)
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


## 20/12/2026 · OPTIMIZACIÓN (tirón de 3,7 a 5,9 s la primera vez que un hechizo choca con un muro del bosque, medido con herramientas/medir_primer_hechizo.gd):
## `_preparar` (la tabla de cascos por casilla de arriba) se hacía en el PRIMER choque de un hechizo con una pared `#`, dentro del paso de física, y recorre todas
## las piezas del decorado: 5 s en el Bosque 01. Con PRECALENTAR = true se hace al cargar, detrás del velo de «Preparando efectos…» (`PruebaTest2._precalentar`),
## junto con la malla de triángulos de cada pieza de la masa (`generate_triangle_mesh`, 1 ms en total). Es solo una caché de lo mismo que se calculaba bajo demanda:
## el resultado de cada choque es el mismo (herramientas/prueba_triangulos_precalentados.gd compara las tablas y los contactos). A false vuelve a hacerse bajo demanda.
const PRECALENTAR: bool = true


## Prepara la tabla de cascos y las mallas de triángulos de la masa `#` y devuelve cuántas mallas ha hecho. Llamarla con el nivel ya montado.
static func precalentar() -> int:
	if not PRECALENTAR:
		return 0
	_preparar()
	var hechas: int = 0
	var mundo: Node3D = Terreno3D.mundo_s
	if mundo == null or not is_instance_valid(mundo) or not mundo.has_method("_plantilla"):
		return 0
	var ids: Dictionary = {}
	for cel in _bosque:
		for pieza in (_bosque[cel] as Array):
			ids[pieza[0]] = true
	for id in ids:
		for parte in mundo.call("_plantilla", id):
			var m := parte[0] as Mesh
			if m != null and not _triangulos.has(m):
				_triangulos[m] = m.generate_triangle_mesh()
				hechas += 1
	return hechas


## Olvida la tabla (un nivel que cambia sus piezas en juego, las pruebas).
static func olvidar() -> void:
	_mundo_id = 0
	_empalizadas.clear()
	_bosque.clear()
	_triangulos.clear()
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


## El margen del cuerpo sirve para detectar el choque. La chispa se apoya en
## la arista que lo provocó. Sin casco cercano se conserva el punto lógico.
static func superficie(c: Vector2i, p: Vector2, margen: float) -> Vector2:
	_preparar()
	var polis: Array
	if Terreno3D.letra_de(c) == "#" and not Terreno3D.es_parcial(c, true):
		polis = _formas.get(c, [])
	elif _bajos.has(c):
		polis = _altos.get(c, [])
	else:
		polis = Terreno3D.huellas_poli.get(c, [])
	var mejor := p
	var limite := margen * margen
	for pl: PackedVector2Array in polis:
		if Geometry2D.is_point_in_polygon(p, pl):
			return p
		for i in range(pl.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(p, pl[i], pl[i + 1])
			var d2 := p.distance_squared_to(q)
			if d2 <= limite:
				limite = d2
				mejor = q
	return mejor


## Solo en la masa forestal. Buscar corteza a la altura de la mano sin
## prolongar el daño ni cruzar al claro siguiente. Un hueco no lanza chispas.
static func contacto_bosque(c: Vector2i, inicio: Vector3, dir: Vector3, alcance: float) -> Dictionary:
	_preparar()
	if not _bosque.has(c) or alcance <= 0.0:
		return {}
	var limite := alcance
	var vistas: Dictionary = {}
	var recorrido := 0.0
	var dentro := false
	while recorrido <= alcance:
		var cel := Terreno3D.celda_de(inicio + dir * recorrido)
		if cel == c:
			dentro = true
		if dentro:
			if not _bosque.has(cel) or Terreno3D.cubre_hielo(cel) or Terreno3D.altura_en(cel) > 0:
				limite = maxf(0.0, recorrido - 0.08)
				break
			vistas[cel] = true
		# camino() puede retroceder ocho décimas de casilla al salir
		# de una esquina sólida. Buscar hasta la casilla que detectó trazar.
		elif recorrido > Terreno3D.casilla:
			return {}
		recorrido += 0.08
	if not dentro:
		return {}
	var normal := Vector3.ZERO
	var lado := dir.cross(Vector3.UP)
	for cel in vistas:
		for pieza in _bosque[cel]:
			for parte in Terreno3D.mundo_s.call("_plantilla", pieza[0]):
				var m := parte[0] as Mesh
				if m == null:
					continue
				var tf: Transform3D = pieza[1] * parte[1]
				var caja: AABB = tf * m.get_aabb()
				if caja.grow(0.12).intersects_segment(inicio, inicio + dir * limite) == null:
					continue
				if not _triangulos.has(m):
					_triangulos[m] = m.generate_triangle_mesh()
				var tm: TriangleMesh = _triangulos[m]
				if tm == null:
					continue
				var inv := tf.affine_inverse()
				for desplazamiento: float in [0.0, -0.12, 0.12]:
					var origen := inicio + lado * desplazamiento
					var r := tm.intersect_segment(inv * origen, inv * (origen + dir * limite))
					if r.is_empty():
						continue
					limite = clampf((tf * (r.position as Vector3) - origen).dot(dir), 0.0, limite)
					normal = (inv.basis.transposed() * (r.normal as Vector3)).normalized()
					if normal.dot(dir) > 0.0:
						normal = -normal
	return {"punto": inicio + dir * limite, "normal": normal, "celdas": vistas}


## Afinar solo la presentación del tope elegido por trazar. Una casilla que
## sella un puzle sigue cerrada incluso si la recta pasa al lado de su modelo.
## En ese caso acaba el chorro sin inventar un impacto contra el objeto.
static func contacto_objeto(c: Vector2i, mano: Vector3, dir: Vector3, fin: Vector3, alcance: float, golpes: Array) -> Dictionary:
	var mundo := Terreno3D.mundo_s
	if not is_instance_valid(mundo) or mundo.get("estilo") != "bosque" or not Terreno3D.en_mapa(c):
		return {}
	if Terreno3D.letra_de(c) == "#" or Terreno3D.cubre_hielo(c) or Terreno3D.altura_en(c) > 0:
		return {}
	_preparar()
	var piezas: Array = []
	var celdas := {c: true}
	var vistos: Dictionary = {}
	var golpeados: Dictionary = {}
	for gp in golpes:
		if is_instance_valid(gp.obj):
			golpeados[gp.obj] = true
	for forma in Terreno3D.fuente._formas_de(c):
		var obj := (forma.ref as WeakRef).get_ref() as Node3D
		if not is_instance_valid(obj) or vistos.has(obj) or not obj.is_visible_in_tree():
			continue
		vistos[obj] = true
		var directo := golpeados.has(obj)
		if not directo and Terreno3D.fuente._cierra_paso(forma) and obj.has_method("on_spell_hit"):
			continue
		for n in obj.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh != null and mi.is_visible_in_tree() and mi.skin == null:
				piezas.append([mi.mesh, mi.global_transform, directo])
	if _empalizadas.has(c):
		for delta in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var vecina: Vector2i = c + delta
			if not _empalizadas.has(vecina):
				continue
			for parte in mundo.call("_plantilla", "empalizada_goblin"):
				piezas.append([parte[0], _empalizadas[vecina] * parte[1], false])
	if piezas.is_empty() and vistos.is_empty():
		return {}
	var distancia := (fin - mano).dot(dir)
	var mejor: Dictionary = {}
	var coste := INF
	var lado := dir.cross(Vector3.UP)
	for pieza in piezas:
		var mesh: Mesh = pieza[0]
		var tf: Transform3D = pieza[1]
		if mesh == null or is_zero_approx(tf.basis.determinant()):
			continue
		var caja := tf * mesh.get_aabb()
		var centro := caja.get_center()
		var axial := (centro - mano).dot(dir)
		if axial < 0.0 or absf(axial - distancia) > Terreno3D.casilla * 1.65 or caja.size.length() > 8.0:
			continue
		var inv := tf.affine_inverse()
		var limites := minf(alcance, distancia + Terreno3D.casilla * 1.5)
		var y := clampf(mano.y, caja.position.y + caja.size.y * 0.18, caja.end.y - caja.size.y * 0.18)
		var altura := Vector3.UP * (y - mano.y)
		# Eje del haz, bordes y parte alta de un objeto bajo. Solo un golpe
		# confirmado autoriza a buscar contacto fuera del grosor del chorro.
		var rayos := [Vector3.ZERO, altura, altura + lado * 0.16, altura - lado * 0.16]
		if pieza[2]:
			rayos.append(centro - mano - dir * axial)
		for offset: Vector3 in rayos:
			var origen := mano + offset
			var hasta := origen + dir * limites
			if caja.intersects_segment(origen, hasta) == null:
				continue
			if not _triangulos.has(mesh):
				_triangulos[mesh] = mesh.generate_triangle_mesh()
			var tm: TriangleMesh = _triangulos[mesh]
			if tm == null:
				continue
			var r := tm.intersect_segment(inv * origen, inv * hasta)
			if r.is_empty():
				continue
			var punto: Vector3 = tf * (r.position as Vector3)
			var d := (punto - mano).dot(dir)
			var valor := d + offset.length() * 0.6
			if valor >= coste or d < 0.08:
				continue
			coste = valor
			var normal := (inv.basis.transposed() * (r.normal as Vector3)).normalized()
			if normal.dot(dir) > 0.0:
				normal = -normal
			mejor = {"punto": punto, "normal": normal, "celdas": celdas}
	if mejor.is_empty():
		return {"punto": fin, "normal": Vector3.ZERO, "celdas": celdas, "sellado": true}
	var cel := Terreno3D.celda_de(mejor.punto)
	if _empalizadas.has(c) and _empalizadas.has(cel):
		celdas[cel] = true
	return mejor
