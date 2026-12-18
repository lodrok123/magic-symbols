extends RefCounted
## 7/12/2026 · ¿El agua va DENTRO del molde de su pieza? Pablo: «haz pruebas combinando geometrías para testear que el agua se comporta
## dentro del molde del asset». Con las mallas DE VERDAD de las piezas (surcos, embudo, columna) hace colisiones de prueba y lanza rayos
## desde el agua:
##   · surco: bajo cada punto de la lámina hay fondo a lo hondo que toca (no flota sobre un hueco entre piezas), encima no hay piedra (no
##     queda enterrada bajo un labio u otra pieza) y a los lados hay pared por encima del agua, ni atravesada ni con hueco;
##   · embudo (a varios niveles): el borde de la lámina toca la pared por dentro (ni la cruza ni se queda corto), bajo ella hay fondo y
##     encima nada del embudo;
##   · columna (a varios niveles): el agua del pozo no asoma por fuera de la piedra (solo se ve por la ranura, que es para eso) y apoya en
##     el fondo del pozo.
## Uso: `var m := MoldeAgua.new(arbol)`, `await m.preparar([nodos de piezas])`, luego `m.surco(conexion)`, `await m.embudo(pulsador)`,
## `m.columna(conexion)` (devuelven la lista de fallos, cada uno con su peor caso) y `m.limpiar()`.

const CAPA: int = 1 << 19
const CAPA_AGUA: int = 1 << 20
const TOL: float = 0.012                    ## u: lo que el agua puede meterse en la piedra (la espuma de contacto lo tapa)
const HUECO: float = 0.035                  ## u: hueco máximo entre el agua y la pared que la contiene
const NO_SON_MOLDE: Array = ["Lamina", "flotador", "AguaPozo"]   ## mallas que no cuentan como piedra (el agua misma, lo que flota)

var arbol: SceneTree
var _cuerpos: Array = []
var _espacio: PhysicsDirectSpaceState3D = null
var stats: Dictionary = {}                 ## nombre -> peor valor medido (para el informe)


func _init(t: SceneTree) -> void:
	arbol = t


## Colisiones de prueba con las caras de todas las mallas bajo `nodos` (en coordenadas globales), en una capa propia. Con `aguas`, también
## las láminas de agua (otra capa: para ver si el agua cubre todo el camino y si hay dos capas una encima de otra).
func preparar(nodos: Array, aguas: Array = []) -> void:
	limpiar()
	for mi in aguas:
		if mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
			var caras := PackedVector3Array()
			var t: Transform3D = (mi as MeshInstance3D).global_transform
			for p in (mi as MeshInstance3D).mesh.get_faces():
				caras.append(t * p)
			_cuerpo(caras, CAPA_AGUA, String((mi as Node).get_parent().name))
	for n in nodos:
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var caras := PackedVector3Array()
		for mi in (n as Node).find_children("*", "MeshInstance3D", true, false):
			if _no_es_molde(mi as Node, n as Node):
				continue
			var m: Mesh = (mi as MeshInstance3D).mesh
			if m == null:
				continue
			var t: Transform3D = (mi as MeshInstance3D).global_transform
			for p in m.get_faces():
				caras.append(t * p)
		if caras.is_empty():
			continue
		_cuerpo(caras, CAPA, String((n as Node).name))
	await arbol.physics_frame
	await arbol.physics_frame
	_espacio = arbol.root.get_world_3d().direct_space_state


func _cuerpo(caras: PackedVector3Array, capa: int, nombre: String) -> void:
	var forma := ConcavePolygonShape3D.new()
	forma.backface_collision = true
	forma.set_faces(caras)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = capa
	cuerpo.collision_mask = 0
	cuerpo.set_meta("pieza", nombre)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cuerpo.add_child(cs)
	arbol.root.add_child(cuerpo)
	_cuerpos.append(cuerpo)


func limpiar() -> void:
	for c in _cuerpos:
		if is_instance_valid(c):
			(c as Node).queue_free()
	_cuerpos.clear()


func _no_es_molde(x: Node, tope: Node) -> bool:
	while x != null and x != tope.get_parent():
		for nombre in NO_SON_MOLDE:
			if String(x.name).begins_with(nombre):
				return true
		x = x.get_parent()
	return false


## Primer choque de a a b: {d: distancia, pieza: nombre} o {} si nada.
func rayo(a: Vector3, b: Vector3, capa: int = CAPA) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, capa)
	q.hit_back_faces = true
	var r: Dictionary = _espacio.intersect_ray(q)
	if r.is_empty():
		return {}
	# `dentro`: el rayo sale de DENTRO de la piedra (choca con una cara por detrás); si no, había aire entre el punto y la cara
	var dentro: bool = (r["normal"] as Vector3).dot(b - a) > 0.0
	return {"d": a.distance_to(r["position"]), "pieza": String((r["collider"] as Node).get_meta("pieza", "")), "dentro": dentro}


func _pieza_bajo(p: Vector3) -> String:
	var h: Dictionary = rayo(p + Vector3.UP * 0.001, p - Vector3.UP * 0.3)
	return String(h.get("pieza", "nada"))


func _contar(nombre: String) -> void:
	stats[nombre] = float(stats.get(nombre, 0.0)) + 1.0


func _tipo(pieza: Node) -> String:
	var f: String = pieza.scene_file_path.get_file()
	return "surco_codo" if f.begins_with("surco_codo") else "surco_recto"


func _peor(nombre: String, valor: float, mayor_es_peor: bool = true) -> void:
	if not stats.has(nombre) or (valor > float(stats[nombre]) if mayor_es_peor else valor < float(stats[nombre])):
		stats[nombre] = valor


## Agrupa fallos por tipo: {tipo: [n, peor valor, dónde]}.
class Fallos:
	var d: Dictionary = {}
	func add(tipo: String, donde: String, valor: float = 0.0) -> void:
		if not d.has(tipo):
			d[tipo] = [0, -INF, ""]
		d[tipo][0] = int(d[tipo][0]) + 1
		if valor > float(d[tipo][1]):
			d[tipo][1] = valor
			d[tipo][2] = donde
	func lista() -> Array:
		var r: Array = []
		for k in d.keys():
			var v: float = float(d[k][1])
			r.append("%s ×%d (peor%s: %s)" % [k, int(d[k][0]), (" %.3f u" % v) if v > 0.0 else "", String(d[k][2])])
		return r


# -------------------------------------------------------------------------------------------------------------------------------------
#  Surco
# -------------------------------------------------------------------------------------------------------------------------------------

## La lámina de agua de cada tramo de `c` (ConexionesPuzle3D.Conexion, ya llena) contra las piezas del surco.
func surco(c: Object) -> Array:
	var f := Fallos.new()
	var agua: Vector2 = AcueductoMeshy.agua_surco()
	var hondo_max: float = agua.x + 0.03
	var pts: Array = c.puntos
	var rellenos: Array = c.get("_rellenos")
	for k in range(rellenos.size()):
		var piv: Node3D = rellenos[k]["pivote"]
		if piv == null or piv.get_child_count() == 0:
			continue
		var r: MeshInstance3D = piv.get_child(0) as MeshInstance3D
		if r == null or not (r.mesh is PlaneMesh) or not r.visible:
			continue
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var l: float = a.distance_to(b)
		if Vector2(b.x - a.x, b.z - a.z).length() < 0.05:
			continue                                   # vertical (no lleva agua)
		var dir: Vector3 = (b - a) / l
		var tam: Vector2 = (r.mesh as PlaneMesh).size
		var t: Transform3D = r.global_transform
		var lado: Vector3 = Vector3(-dir.z, 0.0, dir.x).normalized()
		var arriba: Vector3 = t.basis.y.normalized()
		var giro_ini: bool = k > 0
		var giro_fin: bool = k < pts.size() - 2
		var z: float = -tam.y * 0.5
		while z <= tam.y * 0.5 + 0.001:
			for fx in [-0.92, 0.0, 0.92]:
				var p: Vector3 = t * Vector3(float(fx) * tam.x * 0.5, 0.0, z)
				var s: float = (p - a).dot(dir)                    # a lo largo del tramo (de a hacia b)
				var donde: String = "tramo %d, s=%.2f de %.2f, %s" % [k, s, l, "centro" if fx == 0.0 else ("izq" if fx < 0.0 else "dcha")]
				# fondo: bajo el agua, piedra a lo hondo que toca
				var fondo: Dictionary = rayo(p + arriba * 0.001, p - arriba * 0.3)
				if fondo.is_empty():
					f.add("agua sin fondo (sobre un hueco)", donde)
				else:
					_peor("surco: hondo bajo la lámina", float(fondo["d"]))
					if float(fondo["d"]) > hondo_max:
						f.add("agua muy por encima del fondo", donde, float(fondo["d"]))
				# techo: nada de piedra de surco encima (el embudo o la columna pueden cubrir las puntas)
				var techo: Dictionary = rayo(p + arriba * 0.002, p + arriba * 0.5)
				if not techo.is_empty() and String(techo["pieza"]).begins_with("surco"):
					f.add("agua enterrada bajo el surco", donde + " bajo " + String(techo["pieza"]), float(techo["d"]))
				# paredes: solo en el centro y lejos de los giros (allí un lado se abre al otro brazo)
				if fx == 0.0 and (s > agua.y * 1.5 or not giro_ini) and (s < l - agua.y * 1.5 or not giro_fin) and s > 0.05 and s < l - 0.05:
					var dl: Dictionary = rayo(p, p - lado * 0.4)
					var dr: Dictionary = rayo(p, p + lado * 0.4)
					if not dl.is_empty() and not dr.is_empty():
						var desc: float = (float(dr["d"]) - float(dl["d"])) * 0.5          # > 0: el agua va hacia la izquierda del canal
						_peor("surco: agua descentrada en su canal", absf(desc))
						if absf(desc) > TOL:
							f.add("agua descentrada en su canal", donde + " (%+.3f, %s)" % [desc, _pieza_bajo(p)], absf(desc))
					for sg in [-1.0, 1.0]:
						var pared: Dictionary = dl if sg < 0.0 else dr
						var nombre_lado: String = "izq" if sg < 0.0 else "dcha"
						if pared.is_empty():
							f.add("sin pared al lado del agua (se saldría)", donde + " " + nombre_lado)
						else:
							var hueco: float = float(pared["d"]) - tam.x * 0.5
							_peor("surco: hueco agua-pared", hueco)
							_peor("surco: agua dentro de la pared", -hueco)
							if hueco < -TOL:
								f.add("agua atravesando la pared", donde + " " + nombre_lado, -hueco)
							elif hueco > HUECO:
								f.add("hueco entre agua y pared", donde + " " + nombre_lado, hueco)
			z += 0.06
	# 7/12: el agua de cada pieza (su lámina sale de la rejilla de su canal): fondo debajo, nada del surco encima
	for ac in c.get("_aguas_pieza"):
		var mi: MeshInstance3D = ac["nodo"]
		if mi == null or mi.mesh == null:
			continue
		var v: PackedVector3Array = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var t: Transform3D = mi.global_transform
		var arriba: Vector3 = t.basis.y.normalized()
		var paso: int = maxi(1, v.size() / 3 / 300) * 3            # como mucho ~300 triángulos por pieza
		var pieza: String = String(mi.get_parent().name)
		for i in range(0, v.size() - 2, paso):
			var a3: Vector3 = t * v[i]
			var cen: Vector3 = (a3 + t * v[i + 1] + t * v[i + 2]) / 3.0
			for p in [cen, cen.lerp(a3, 0.7)]:
				var donde: String = "%s del surco en s=%.2f..%.2f, (%.2f, %.2f)" % [pieza, float(ac["s_ini"]), float(ac["s_fin"]), (p as Vector3).x, (p as Vector3).z]
				# (desde 3 cm por encima: las mallas de Meshy son una cáscara sin grosor ni base y el fondo entre dos casillas de la rejilla va
				# interpolado; en el borde del agua, contra una pared empinada, un punto un pelo por debajo de la cáscara no vería nada debajo)
				var fondo: Dictionary = rayo(p + arriba * 0.03, p - arriba * 0.3)
				if fondo.is_empty():
					# ¿un agujerito de la malla o agua de verdad fuera? a 1 cm alrededor
					var alrededor: int = 0
					for o in [Vector3(0.01, 0, 0), Vector3(-0.01, 0, 0), Vector3(0, 0, 0.01), Vector3(0, 0, -0.01)]:
						if not rayo(p + o + arriba * 0.03, p + o - arriba * 0.3).is_empty():
							alrededor += 1
					var loc: Vector3 = t.affine_inverse() * p
					var caja: Array = (AcueductoMeshy.m(_tipo(mi.get_parent())).get("rejilla", {}) as Dictionary).get("caja", [])
					var junta: bool = caja.size() == 4 and minf(minf(absf(loc.x - float(caja[0])), absf(loc.x - float(caja[2]))), \
							minf(absf(loc.z - float(caja[1])), absf(loc.z - float(caja[3])))) < 0.006
					if not rayo(p + arriba * 0.5, p + arriba * 0.002).is_empty():
						_contar("pieza: agua tapada por un labio, sin suelo debajo (no se ve)")
					elif alrededor >= 3:
						_contar("pieza: agujeritos de la malla bajo el agua")
					elif junta:
						_contar("pieza: agua sobre la rendija de una junta entre piezas (< 2 cm)")
					else:
						f.add("agua de la pieza sin fondo (fuera de la pieza)", donde + " (local %s)" % str(loc))
				else:
					_peor("pieza: hondo bajo la lámina", float(fondo["d"]))
				# encima: bajo un saliente de la pared (con aire entre medias) vale, es el molde; DENTRO de la piedra, no
				var techo: Dictionary = rayo(p + arriba * 0.001, p + arriba * 0.5)
				if not techo.is_empty() and bool(techo["dentro"]):
					f.add("agua de la pieza dentro de la piedra", donde + " bajo " + String(techo["pieza"]), float(techo["d"]))
	# a lo largo del camino, cada 1 cm: agua en todo el tramo en llano o en bajada y una sola capa. Un trozo seco o con dos capas de más
	# de 2 cm es fallo; los de menos (la junta de dos piezas que no son cortes limpios) se cuentan aparte.
	if not (c.get("_aguas_pieza") as Array).is_empty():
		var tramos: Dictionary = {"seco": [], "doble": []}            # [s_ini, s_fin, dónde]
		var s: float = 0.03
		while s < float(c.total) - 0.03:
			var p: Vector3 = c.call("punto", s)
			var k: int = 0
			while k < pts.size() - 2 and s > float(c.largos[k + 1]):
				k += 1
			var d: Vector3 = (pts[k + 1] as Vector3) - (pts[k] as Vector3)
			if Vector2(d.x, d.z).length() > 0.05:
				var donde: String = "s=%.2f (tramo %d)" % [s, k]
				# (desde 1 u por encima: el agua del puente va por lo alto del arco; 16/12, con el puente nuevo agrandado pasa de 0,4 u en bosque)
				var h1: Dictionary = rayo(p + Vector3.UP * 1.0, p - Vector3.UP * 0.4, CAPA_AGUA)
				var que: String = ""
				if h1.is_empty():
					que = "seco"
				else:
					var y1: float = (p + Vector3.UP * 1.0).y - float(h1["d"])
					var q1: Vector3 = Vector3(p.x, y1 - 0.0005, p.z)
					var h2: Dictionary = rayo(q1, q1 - Vector3.UP * 0.02, CAPA_AGUA)
					if not h2.is_empty():
						que = "doble"
						donde += " (%s y %s)" % [String(h1["pieza"]), String(h2["pieza"])]
					_peor("camino: altura del agua sobre el camino", y1 - p.y)
				for clave_t in ["seco", "doble"]:
					var lista: Array = tramos[clave_t]
					if que == clave_t:
						if not lista.is_empty() and absf(float(lista[-1][1]) - (s - 0.01)) < 0.001:
							lista[-1][1] = s
						else:
							lista.append([s, s, donde])
			s += 0.01
		for clave_t in ["seco", "doble"]:
			for tr in tramos[clave_t]:
				var largo: float = float(tr[1]) - float(tr[0]) + 0.01
				if largo > 0.025:                  # (dos muestras seguidas = 1-2 cm: junta)
					f.add("trozo seco en el camino" if clave_t == "seco" else "dos capas de agua", String(tr[2]), largo)
				else:
					_contar("camino: %s de 1-2 cm en una junta" % ("rendija seca" if clave_t == "seco" else "solape de dos capas"))
	return f.lista()


# -------------------------------------------------------------------------------------------------------------------------------------
#  Cuerda con poleas (7/12)
# -------------------------------------------------------------------------------------------------------------------------------------

## La cuerda de `c` (Conexion con `_cuerda`, objetos/cuerda_polea_3d.gd) tal como está ahora, contra las piezas del surco: en el suelo va por
## el FONDO del canal (debajo, a menos de su grosor y un poco más, hay piedra) y no está dentro de la piedra; en la subida, solo eso último.
## Lo que abraza una rueda y los 10 cm de cada punta no cuentan. Un trozo malo de más de 2 cm es fallo; los sueltos se cuentan aparte.
func cuerda(c: Object) -> Array:
	var f := Fallos.new()
	var cu: Object = c.get("_cuerda")
	if cu == null:
		return ["sin cuerda"]
	var eje: PackedVector3Array = cu.call("eje_actual")
	var muestras: Array = cu.get("muestras")
	var ruedas: Array = cu.get("ruedas")
	var largo: float = cu.get("largo")
	var r: float = 0.022
	var tramos: Dictionary = {}                     # qué -> [[l0, l1, dónde]]
	for i in range(1, eje.size()):
		var m: Dictionary = muestras[i]
		var l: float = m["l"]
		if l < 0.1 or l > largo - 0.1:
			continue
		var p: Vector3 = eje[i]
		var junto_rueda: bool = false
		for rd in ruedas:
			if p.distance_to(rd["centro"]) < float(rd["radio"]) + 0.12:
				junto_rueda = true
		if junto_rueda:
			continue
		var que: String = ""
		var arriba: Dictionary = rayo(p, p + Vector3.UP * 0.6)
		if not arriba.is_empty() and bool(arriba["dentro"]):
			que = "la cuerda va dentro de la piedra"
		var vertical: bool = absf((eje[i] - eje[i - 1]).normalized().y) > 0.9
		if que == "" and not vertical:
			var abajo: Dictionary = rayo(p + Vector3.UP * 0.001, p - Vector3.UP * 0.3)
			if abajo.is_empty():
				que = "la cuerda no tiene surco debajo"
			else:
				var hueco: float = float(abajo["d"]) - 0.001 - r
				_peor("cuerda: hueco bajo la cuerda", hueco)
				_peor("cuerda: cuerda hundida en el fondo", -hueco)
				if hueco > 0.035:
					que = "la cuerda flota sobre el surco"
				elif hueco < -0.012:
					que = "la cuerda se hunde en el fondo"
		if que == "":
			continue
		var lista: Array = tramos.get(que, [])
		if not lista.is_empty() and l - float(lista[-1][1]) < 0.06:
			lista[-1][1] = l
		else:
			lista.append([l, l, "l=%.2f" % l])
		tramos[que] = lista
	for que in tramos.keys():
		for tr in tramos[que]:
			var lt: float = float(tr[1]) - float(tr[0])
			if lt > 0.02:
				f.add(que, String(tr[2]), lt)
			else:
				_contar("cuerda: %s, punto suelto (< 2 cm)" % que)
	return f.lista()


# -------------------------------------------------------------------------------------------------------------------------------------
#  Embudo
# -------------------------------------------------------------------------------------------------------------------------------------

## La lámina del embudo de `pul` (Pulsador3D con `_embudo_modelo`) a varios niveles, contra el propio embudo.
func embudo(pul: Object) -> Array:
	var f := Fallos.new()
	var lam: MeshInstance3D = pul.get("_embudo_agua")
	if lam == null:
		return ["sin lámina"]
	for nv in [0.15, 0.4, 0.7, 1.0]:
		pul.call("_poner_nivel_embudo", nv)
		if lam.mesh == null:
			f.add("sin agua a nivel %.2f" % nv, "")
			continue
		var v: PackedVector3Array = (lam.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var t: Transform3D = lam.global_transform
		var c: Vector3 = t * v[0]                          # cada triángulo empieza por el centro
		var vistos: Dictionary = {}
		for i in range(1, v.size()):
			if i % 3 == 0:
				continue
			var bb: Vector3 = t * v[i]
			var clave: Vector3i = Vector3i(roundi(bb.x * 1000), roundi(bb.y * 1000), roundi(bb.z * 1000))
			if vistos.has(clave):
				continue
			vistos[clave] = true
			var radio: float = Vector2(bb.x - c.x, bb.z - c.z).length()
			if radio < 0.01:
				continue
			var hacia: Vector3 = Vector3(bb.x - c.x, 0.0, bb.z - c.z) / radio
			var ang: float = rad_to_deg(atan2(-hacia.z, hacia.x))
			var donde: String = "nivel %.2f, %.0f°" % [nv, ang]
			# del centro hacia el borde, a la altura del agua: la pared, justo en el borde de la lámina
			var pared: Dictionary = rayo(c, c + hacia * (radio + 0.3))
			if pared.is_empty():
				f.add("el agua no tiene pared (se saldría)", donde)
			else:
				var hueco: float = float(pared["d"]) - radio
				_peor("embudo: hueco agua-pared", hueco)
				_peor("embudo: agua dentro de la pared", -hueco)
				if hueco < -TOL:
					f.add("la lámina cruza la pared", donde, -hueco)
				elif hueco > HUECO:
					f.add("hueco entre lámina y pared", donde, hueco)
			# por dentro: fondo debajo y nada encima
			for fr in [0.5, 0.94]:
				var q: Vector3 = c.lerp(bb, float(fr))
				if rayo(q + Vector3.UP * 0.001, q - Vector3.UP * 1.0).is_empty():
					f.add("agua sin fondo", donde + " a %.0f %%" % (float(fr) * 100.0))
				var techo: Dictionary = rayo(q + Vector3.UP * 0.002, q + Vector3.UP * 0.6)
				if not techo.is_empty() and String(techo["pieza"]).begins_with("embudo"):
					f.add("agua bajo el labio del embudo", donde + " a %.0f %%" % (float(fr) * 100.0))
	pul.call("_poner_nivel_embudo", 0.0)
	return f.lista()


# -------------------------------------------------------------------------------------------------------------------------------------
#  Columna
# -------------------------------------------------------------------------------------------------------------------------------------

## El agua del pozo de la columna de `c` a varios niveles: no asoma fuera de la piedra (salvo por la ranura) y apoya en el fondo.
func columna(c: Object) -> Array:
	var f := Fallos.new()
	var agua: MeshInstance3D = c.get("_agua_col")
	var col: Node3D = c.get("_col_modelo")
	if agua == null or col == null:
		return ["sin columna"]
	var mc: Dictionary = AcueductoMeshy.m("columna")
	var rx: Array = mc["ranura_x"]
	var x_r: float = (float(rx[0]) + float(rx[1])) * 0.5
	var medio_r: float = (float(rx[1]) - float(rx[0])) * 0.5
	var z_cara: float = float(mc["cara_delante"])
	var guardado: float = float(c.nivel)
	var tc: Transform3D = col.global_transform
	var centro_col: Vector3 = tc * Vector3(x_r, 0.0, float(mc["ranura_fondo"]))
	for nv in [0.05, 0.5, 1.0]:
		c.nivel = nv
		c.call("_poner_columna_meshy")
		var caja: Vector3 = (agua.mesh as BoxMesh).size
		var ta: Transform3D = agua.global_transform
		# esquinas y medios de las caras laterales, a media altura y arriba
		for py in [-0.45, 0.45]:
			for px in [-0.5, 0.0, 0.5]:
				for pz in [-0.5, 0.5]:
					var p_loc: Vector3 = Vector3(px * caja.x, py, pz * caja.z)
					var p: Vector3 = ta * p_loc
					var p_col: Vector3 = tc.affine_inverse() * p
					# (lo que da a la ranura, de frente: el agua del pozo queda un 8 % del hondo detrás de la cara)
					var por_ranura: bool = absf(p_col.x - x_r) <= medio_r and p_col.z >= z_cara - maxf(0.05, 0.12 * (z_cara - float(mc["ranura_fondo"])))
					var donde: String = "nivel %.2f, (%+.1f, %+.1f, %+.1f)" % [nv, px, py, pz]
					# hacia fuera de la columna, en planta: tiene que haber piedra (si no, el agua se ve por fuera)
					var fuera: Vector3 = p - centro_col
					fuera.y = 0.0
					if fuera.length() < 0.001:
						continue
					fuera = fuera.normalized()
					if por_ranura:
						continue
					var h: Dictionary = rayo(p, p + fuera * 1.5)
					if h.is_empty():
						f.add("agua fuera de la piedra (se ve por fuera)", donde)
		# fondo bajo el agua
		var abajo: Vector3 = ta * Vector3(0.0, -0.5, 0.0)
		var fondo: Dictionary = rayo(abajo + Vector3.UP * 0.01, abajo - Vector3.UP * 0.3)
		if fondo.is_empty():
			f.add("el agua del pozo no apoya en nada", "nivel %.2f" % nv)
		else:
			_peor("columna: hueco bajo el agua", float(fondo["d"]) - 0.01)
			if float(fondo["d"]) - 0.01 > HUECO:
				f.add("el agua del pozo flota sobre su fondo", "nivel %.2f" % nv, (float(fondo["d"]) - 0.01))
	c.nivel = guardado
	c.call("_poner_columna_meshy")
	return f.lista()
