@abstract
# HechizoVivo · formas y blancos: qué forma tiene una casilla o un modelo y dónde está lo que se mueve mientras se apunta.
extends "res://magia/hechizo_vivo/hechizo_vivo_base.gd"

## Dirección y desvío de la copia `i` de `n` de un proyectil: el abanico abre `dispersion` grados EN TOTAL (de −d/2 a +d/2 repartidos a partes iguales; una sola copia va recta) y las copias se
## separan `separacion` m de lado, centradas en la mano. Devuelve {dir: Vector3 horizontal-con-su-inclinación, desvio: Vector3 en u que se suma a la salida}.
static func salida_de_copia(hechizo: Hechizo, i: int, n: int, dir: Vector3) -> Dictionary:
	var d0: Vector3 = dir.normalized() if dir.length() > 0.001 else Vector3.RIGHT
	if n <= 1:
		return {"dir": d0, "desvio": Vector3.ZERO}
	# 8/12/2026: el abanico ABRE hacia el lado de cada copia. Antes la copia 0 salía desplazada a −lado y girada hacia +lado (girar +θ en torno a UP lleva
	# hacia −lado): las copias se cruzaban a ~2 casillas (0,575 m / tan 7,5°) y a esa distancia caían todas en la casilla del centro.
	var grados: float = lerpf(hechizo.dispersion * 0.5, -hechizo.dispersion * 0.5, float(i) / float(n - 1))
	var lado: Vector3 = d0.cross(Vector3.UP).normalized()
	var desvio: Vector3 = lado * ((float(i) - float(n - 1) * 0.5) * hechizo.separacion * Terreno3D.casilla)
	return {"dir": d0.rotated(Vector3.UP, deg_to_rad(grados)), "desvio": desvio}

## 28/10 · A2 (previsión del indicador, docs/PROPUESTA_COMBATE.md §7). Corre el hechizo EN SECO: las mismas reglas que al lanzarlo de verdad (el vuelo del proyectil con su gravedad, sus choques y su
## alcance; el camino de lo que viaja; las casillas de un volumen; el haz) pero sin aplicar nada — no suena, no emite señales, no levanta tierra ni echa agua, no crea zonas ni solideces, no golpea. En
## vez de golpear, ANOTA a quién habría golpeado (`_golpear`) y qué casillas de suelo habría marcado (`_marcar`). Devuelve:
##   golpes  [{obj, dir, punto, desde}] en el orden en que llegarían    suelo  [{elemento, celda}]    fines  [Vector3] dónde se detiene cada proyectil (vacío si no hay proyectil)
##   causas  [String] por qué se detuvo (golpe · muro · suelo · alcance · tiempo · frenado)    rebotes  cuántos rebotes dio en total
## NO cubre (se anota en la previsión): los eventos del hechizo (hijos, explosión en área `radio_explosion`, `al_golpear`…), los pulsos periódicos de las zonas, el empuje del gas a los enemigos ni los momentos
## de los glifos (el pulso de ᚱ). Un proyectil con `retorna` se prevé solo en la ida.
## Solo para la trayectoria en seco. El reloj de la vía avanza en ticks de mundo,
## independiente de la aceleración de salida y de la renovación del alcance al rebotar.
const PrevisionEnemigo = preload("res://magia/prevision_enemigo.gd")

var _enemigos_previstos: Dictionary = {}

var _antes_del_tiro: Array = []

var _despues_del_tiro: Array = []

var _vias: Dictionary = {}

func _prever_moviles(espera_s: float, dt: float) -> void:
	for b in lanz.get_tree().get_nodes_in_group(Reactivo3D.GRUPO_BRASERO):
		if b is Reactivo3D and b._vaiven.size() > 1 and b.is_physics_processing() and b.can_process():
			var via := Reactivo3D.PrevisionVaiven.new(b)
			for k in range(roundi(espera_s / dt)):
				via.avanzar(dt)
			_vias[b] = via
	for g in lanz.get_tree().get_nodes_in_group("combate3d"):
		if not g is Combate3D or g.muerto or not g.can_process() or not g.is_physics_processing():
			continue
		var copia := PrevisionEnemigo.new(g)
		if copia.mueve:
			for k in range(roundi(espera_s / dt)):
				copia.avanzar(dt)
			_enemigos_previstos[g] = copia
			# Cada proyectil es hijo del lanzador. A igual prioridad física
			# el árbol decide si ve al enemigo antes o después de su paso.
			if g.process_physics_priority < 0 or (g.process_physics_priority == 0 and not g.is_greater_than(lanz)):
				_antes_del_tiro.append(copia)
			else:
				_despues_del_tiro.append(copia)

func _pos_objeto(obj: Node3D) -> Vector3:
	if _enemigos_previstos.has(obj):
		return _enemigos_previstos[obj].mundo
	return _vias[obj].mundo if _vias.has(obj) else obj.global_position

func _solida_vuelo(c: Vector2i) -> bool:
	if not _vias.is_empty():
		for b in _vias:
			var via: Reactivo3D.PrevisionVaiven = _vias[b]
			if via.bloquea:
				if Lanzador3D.celda_de(via.mundo) == c:
					return true
				if b.celda == c:
					return Terreno3D.altura_magia(c) >= 1 or Terreno3D.cubre_hielo(c)
	return Lanzador3D.celda_solida(c, 0)

## Mantener el rayo del mundo para el resto. La caja del farol viaja con él en la copia.
func _areas_vuelo(espacio: PhysicsDirectSpaceState3D, inicio: Vector3, dir: Vector3, largo: float) -> Array:
	var hits := lanz._rayo_areas(espacio, inicio, dir, largo)
	if _vias.is_empty() and _enemigos_previstos.is_empty():
		return hits
	for i in range(hits.size()-1,-1,-1):
		if _vias.has(hits[i]["obj"]) or _enemigos_previstos.has(hits[i]["obj"]):
			hits.remove_at(i)
	# Consultar la cápsula real desde el segmento trasladado. Así no queda
	# una segunda diana en la posición que ocupaba antes de disparar.
	for g: Combate3D in _enemigos_previstos:
		var prevista: Vector3 = _enemigos_previstos[g].mundo
		var margen := largo + maxf(2.0,g.altura)
		if inicio.distance_squared_to(prevista) > margen * margen:
			continue
		for hit in lanz._rayo_areas(espacio,inicio + (g.global_position - prevista),dir,largo):
			if hit["obj"] == g:
				hits.append(hit)
				break
	for b: Reactivo3D in _vias:
		var forma := b._forma_cuerpo
		if forma == null or forma.disabled or not forma.shape is BoxShape3D or b.collision_layer == 0:
			continue
		var tf := forma.global_transform
		tf.origin += _pos_objeto(b) - b.global_position
		var inv := tf.affine_inverse()
		var tam := (forma.shape as BoxShape3D).size
		var punto: Variant = AABB(-tam * 0.5,tam).intersects_segment(inv * inicio, inv * (inicio + dir * largo))
		if punto != null:
			hits.append({"obj":b,"dist":inicio.distance_to(tf * (punto as Vector3))})
	hits.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a["dist"] < b["dist"])
	return hits

static func _nombre_obj(obj: Object) -> String:
	if obj is Reactivo3D:
		return String((obj as Reactivo3D).tipo)
	var sc: Script = obj.get_script() as Script
	if sc != null and sc.get_global_name() != &"":
		return String(sc.get_global_name())
	return String((obj as Node).name) if obj is Node else "?"

## 20/12/2026 · ¿Se conoce la forma de lo que ocupa la casilla sólida `c`? La de los objetos y piezas (`Terreno3D.es_parcial`) o, en una pared `#` de un mapa de letras,
## la de su decorado (`FormasHechizo`, solo para hechizos). Lo usan el proyectil, el haz y `Lanzador3D.trazar`: una sola regla para todas las formas.
static func forma_conocida(c: Vector2i) -> bool:
	if Terreno3D.es_parcial(c, true):
		return true
	return CHOQUE_POR_FORMA and Terreno3D.letra_de(c) == "#" and FormasHechizo.tiene(c)

## ¿Toca el punto `q` la forma de lo que ocupa `c`? (con el margen de siempre: el radio del cuerpo de la jugadora, `MARGEN_FORMA_U`)
static func toca_forma(c: Vector2i, q: Vector3) -> bool:
	if CHOQUE_POR_FORMA and Terreno3D.letra_de(c) == "#" and not Terreno3D.es_parcial(c, true) and FormasHechizo.tiene(c):
		return FormasHechizo.toca(c, q, MARGEN_FORMA_U)
	if CHOQUE_POR_FORMA and FormasHechizo.tiene_bajo(c):
		return FormasHechizo.toca_sin_bajo(c, q)           # 20/12 (Pablo): el decorado bajo (helechos, raíces, matas) se sobrevuela
	return Terreno3D.choca_huella(c, q)

## 20/12/2026 · ¿Puede un hechizo cruzar la casilla sólida `c` (sin tocar su modelo) entrando desde `entra` y saliendo a `sale`? Las que no son pared «#», sí.
## La pared «#» es pared por diseño (el muro de la ruina, la masa del bosque): por sus huecos solo se pasa RECORTANDO UNA ESQUINA (entra y sale por dos caras vecinas,
## hacia una casilla que no es pared). Así la flecha que roza la esquina del muro no se para en el aire (rv26_barril_muro B), y la que atraviesa el muro de la ruina
## por un hueco entre piezas no llega a lo que solo se alcanza rebotando (lm_muro_esquina nd_*: la recta cruza casi una casilla de muro, 2 u).
## `cuerda`: cuánto recorre la recta dentro de `c` (u). Recortar la esquina es pasar menos de CUERDA_ESQUINA de casilla.
const CUERDA_ESQUINA: float = 0.3

static func cruza_pared(c: Vector2i, entra: Vector2i, sale: Vector2i, cuerda: float) -> bool:
	if Terreno3D.letra_de(c) != "#":
		return true
	if not Terreno3D.en_mapa(sale) or Terreno3D.letra_de(sale) == "#":
		return false
	return absi(sale.x - entra.x) == 1 and absi(sale.y - entra.y) == 1 and cuerda <= Terreno3D.casilla * CUERDA_ESQUINA

## 20/12/2026 · ¿Cierra la casilla `c` un paso de puzle (seto, bloque, puerta, muro rompible, barril…)? Esas paran el proyectil aunque pase junto al modelo, como siempre: los puzles
## cuentan con ellas. El decorado, los árboles, las piedras, los muros de ruina y los braseros no: se cruzan por sus huecos (la misma regla que la franja anti-colarse de la jugadora).
static func celda_cierra_paso(c: Vector2i) -> bool:
	var f: Terreno3D.FuenteSolidez = Terreno3D.fuente
	if f == null:
		return true
	for forma in f._formas_de(c):
		if f._cierra_paso(forma as Dictionary):
			return true
	return false

const LADO_MAX_MODELO_U: float = 6.0          ## una malla más ancha que esto no es el cuerpo del objeto (un suelo, un charco grande)

static var _cajas_modelo: Dictionary = {}     ## instance_id -> [Transform3D global del objeto, Rect2 en planta (x, z)] (Rect2() vacío = sin mallas)

## La caja (mundo) de las mallas visibles de `obj`. AABB de tamaño 0 si no tiene.
static func caja_modelo(obj: Node3D) -> AABB:
	planta_modelo(obj)
	var e: Array = _cajas_modelo.get(obj.get_instance_id(), [])
	return e[2] if e.size() > 2 else AABB()

## La planta (x, z) de las mallas visibles de `obj`, en el mundo. Rect2 de tamaño 0 si no tiene.
static func planta_modelo(obj: Node3D) -> Rect2:
	var id: int = obj.get_instance_id()
	var tf: Transform3D = obj.global_transform
	if _cajas_modelo.has(id) and (_cajas_modelo[id] as Array)[0] == tf:
		return (_cajas_modelo[id] as Array)[1]
	var r := Rect2()
	var caja3 := AABB()
	var hay: bool = false
	var pila: Array = [obj]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).visible:
			var caja: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).mesh.get_aabb()
			if caja.size.x <= LADO_MAX_MODELO_U and caja.size.z <= LADO_MAX_MODELO_U:
				var r2 := Rect2(caja.position.x, caja.position.z, caja.size.x, caja.size.z)
				r = r2 if not hay else r.merge(r2)
				caja3 = caja if not hay else caja3.merge(caja)
				hay = true
		if n is Combate3D and n != obj:
			continue
		for h2 in n.get_children():
			pila.append(h2)
	if _cajas_modelo.size() > 4096:
		_cajas_modelo.clear()
	_cajas_modelo[id] = [tf, r if hay else Rect2(), caja3 if hay else AABB()]
	return r if hay else Rect2()
