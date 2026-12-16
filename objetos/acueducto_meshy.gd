class_name AcueductoMeshy
extends RefCounted

## 7/12/2026 · Piezas de Meshy del activador de agua y de las conexiones (arte/meshy/activador_agua, LEEME.md): embudo, columna con engranaje,
## flotador, surco recto y codo, cerrojo con pestillo, cuenco de fuego y polea. `piezas/medidas.json` lo saca `scripts/preparar.py` midiendo
## cada malla con rayos (unidades del GLB, ejes de Godot). Con esas medidas el agua del juego va POR DENTRO de cada pieza: la lámina del
## embudo sigue su pared (la boca está inclinada y rebosa por delante), el agua del surco corre por su fondo, la columna se llena detrás de
## la ranura desde la entrada de abajo y el flotador flota en ella (calado 40 %); el engranaje gira lo que sube la cremallera.
## Sin los GLB (o con `usar = false`), todo vuelve a las piezas simples.

const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
const Norn = preload("res://presentacion/elementos/norn/materiales.gd")

static var usar: bool = true
## 7/12 · Bioma del nivel (la maqueta lo pone con su `estilo`): con «bosque» (y «pantano») o «cueva», cada pieza que tenga versión de ese
## bioma (`<pieza>_bosque`, `<pieza>_cueva` en medidas.json, de `scripts/piezas_bioma.py`) se cambia por ella; las que no (cerrojo, cuenco de
## fuego, polea, T y puente) siguen siendo las de ruinas. "" o «ruinas» = las de ruinas.
static var bioma: String = ""
const CARPETA: String = "res://arte/meshy/activador_agua/piezas/"
const CALADO: float = 0.4                   ## parte del alto del flotador que queda bajo el agua (madera)

static var _medidas: Dictionary = {}
static var _leidas: bool = false


static func medidas() -> Dictionary:
	if not _leidas:
		_leidas = true
		var f := FileAccess.open(CARPETA + "medidas.json", FileAccess.READ)
		if f != null:
			var d: Variant = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				_medidas = d
	return _medidas


## La clave de `nombre` en el bioma actual: `<nombre>_<bioma>` si existe; si no, la de ruinas.
static func clave(nombre: String) -> String:
	var b: String = {"bosque": "bosque", "pantano": "bosque", "cueva": "cueva"}.get(bioma, "")
	if b != "" and medidas().has(nombre + "_" + b):
		return nombre + "_" + b
	return nombre


static func hay(nombre: String) -> bool:
	var k: String = clave(nombre)
	return usar and medidas().has(k) and ResourceLoader.exists(CARPETA + String((medidas()[k] as Dictionary)["glb"]))


static func m(nombre: String) -> Dictionary:
	return medidas().get(clave(nombre), {})


static func pieza(nombre: String) -> Node3D:
	if not hay(nombre):
		return null
	var n: Node3D = (load(CARPETA + String(m(nombre)["glb"])) as PackedScene).instantiate() as Node3D
	n.name = nombre
	return n


## 7/12 · RECORTA la pieza `nodo` por un plano GLOBAL: quita lo que queda del lado positivo de `plano` (corta los triángulos por la línea,
## con sus normales, UV y tangentes interpoladas; no estira ni aplasta nada). Para el final de un surco que no cabe entero (la cuerda acaba en
## la polea del pie del muro y el último recto se pasaba casi una pieza). Cada malla recortada es una copia: las demás piezas no cambian.
static func recortar(nodo: Node3D, plano: Plane) -> void:
	for mi in nodo.find_children("*", "MeshInstance3D", true, false):
		var inst: MeshInstance3D = mi
		if inst.mesh == null:
			continue
		var pl_local: Plane = inst.global_transform.affine_inverse() * plano
		var nueva := ArrayMesh.new()
		var queda: bool = false
		for si in range(inst.mesh.get_surface_count()):
			var arr: Array = inst.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx.resize(vs.size())
				for i in range(vs.size()):
					idx[i] = i
			var tiene_n: bool = ns.size() == vs.size()
			var tiene_uv: bool = uvs.size() == vs.size()
			var tiene_t: bool = tg.size() == vs.size() * 4
			var o_v := PackedVector3Array()
			var o_n := PackedVector3Array()
			var o_uv := PackedVector2Array()
			var o_t := PackedFloat32Array()
			for tri in range(0, idx.size() - 2, 3):
				var poli: Array = []
				var d: Array = []
				for e in range(3):
					var i: int = idx[tri + e]
					poli.append([vs[i], ns[i] if tiene_n else Vector3.UP, uvs[i] if tiene_uv else Vector2.ZERO,
							Vector4(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2], tg[i * 4 + 3]) if tiene_t else Vector4(1, 0, 0, 1)])
					d.append(pl_local.distance_to(vs[i]))
				var dentro: int = 0
				for x in d:
					if float(x) <= 0.0:
						dentro += 1
				if dentro == 0:
					continue
				if dentro < 3:
					var corte: Array = []
					for e in range(3):
						var a: Array = poli[e]
						var b: Array = poli[(e + 1) % 3]
						var da: float = d[e]
						var db: float = d[(e + 1) % 3]
						if da <= 0.0:
							corte.append(a)
						if (da <= 0.0) != (db <= 0.0):
							var f: float = da / (da - db)
							corte.append([(a[0] as Vector3).lerp(b[0], f), (a[1] as Vector3).lerp(b[1], f).normalized(),
									(a[2] as Vector2).lerp(b[2], f), (a[3] as Vector4).lerp(b[3], f)])
					poli = corte
				for e in range(1, poli.size() - 1):
					for v in [poli[0], poli[e], poli[e + 1]]:
						o_v.append(v[0])
						o_n.append(v[1])
						o_uv.append(v[2])
						var t4: Vector4 = v[3]
						o_t.append_array([t4.x, t4.y, t4.z, t4.w])
			if not o_v.is_empty():
				queda = true
			if o_v.is_empty():
				# (superficie entera fuera: un triángulo vacío, para que los materiales de la instancia sigan en su sitio)
				o_v.append_array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
				o_n.append_array([Vector3.UP, Vector3.UP, Vector3.UP])
				o_uv.append_array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
				o_t.append_array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
			var out: Array = []
			out.resize(Mesh.ARRAY_MAX)
			out[Mesh.ARRAY_VERTEX] = o_v
			out[Mesh.ARRAY_NORMAL] = o_n
			if tiene_uv:
				out[Mesh.ARRAY_TEX_UV] = o_uv
			if tiene_t:
				out[Mesh.ARRAY_TANGENT] = o_t
			nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
			nueva.surface_set_material(si, inst.mesh.surface_get_material(si))
		if not queda:
			# 7/12: todo fuera (un recto entero bajo una T o un puente): sin malla (un triángulo vacío rompía las colisiones de las pruebas)
			inst.mesh = null
			inst.visible = false
			continue
		inst.mesh = nueva


## 7/12 · Trozo de la lámina `base` (una superficie de triángulos sueltos, como las de `lamina_rejilla`) donde el valor por vértice
## `vals` (el punto del surco al que cae cada vértice) está entre `lo` y `hi`: el frente del agua que avanza por la pieza y, al vaciarse,
## la cola. Corta los triángulos por la línea, sin estirar nada. null si no queda nada.
static func lamina_entre(base: ArrayMesh, vals: PackedFloat32Array, lo: float, hi: float) -> ArrayMesh:
	if base == null or hi - lo < 0.002:
		return null
	var arr: Array = base.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var tiene_uv: bool = uvs.size() == vs.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var hay: bool = false
	for tri in range(0, vs.size() - 2, 3):
		var poli: Array = []
		var dentro: int = 0
		for e in range(3):
			var v: float = vals[tri + e]
			if v >= lo and v <= hi:
				dentro += 1
			poli.append([vs[tri + e], uvs[tri + e] if tiene_uv else Vector2.ZERO, v])
		if dentro < 3:
			poli = _cortar_valor(_cortar_valor(poli, lo, true), hi, false)
		if poli.size() < 3:
			continue
		hay = true
		for i in range(1, poli.size() - 1):
			for q in [poli[0], poli[i], poli[i + 1]]:
				st.set_uv(q[1])
				st.add_vertex(q[0])
	return st.commit() if hay else null


## Sutherland–Hodgman por el valor (índice 2 de cada vértice [pos, uv, valor]): se queda con lo >= `lim` si `mayor`, si no con lo <= lim.
static func _cortar_valor(poli: Array, lim: float, mayor: bool) -> Array:
	var res: Array = []
	for i in range(poli.size()):
		var a: Array = poli[i]
		var b: Array = poli[(i + 1) % poli.size()]
		var a_in: bool = (float(a[2]) >= lim) if mayor else (float(a[2]) <= lim)
		var b_in: bool = (float(b[2]) >= lim) if mayor else (float(b[2]) <= lim)
		if a_in:
			res.append(a)
		if a_in != b_in:
			var f: float = (lim - float(a[2])) / (float(b[2]) - float(a[2]))
			res.append([(a[0] as Vector3).lerp(b[0], f), (a[1] as Vector2).lerp(b[1], f), lim])
	return res


## 7/12 · Cuánto le falta al agua de la pieza `nombre` (su rejilla) para llegar a su boca en `boca` (x, z del GLB), entrando hacia `hacia`
## (x, z): como `entra_x/z` del codo, para que el agua del recto de al lado empiece justo ahí (sin rendija ni dos capas). En unidades del GLB.
static func entra_rejilla(nombre: String, boca: Vector2, hacia: Vector2) -> float:
	var rj: Dictionary = m(nombre).get("rejilla", {})
	if rj.is_empty():
		return 0.0
	var paso: float = float(rj["paso"])
	for i in range(400):
		var q: Vector2 = boca + hacia.normalized() * paso * i
		var ix: int = roundi((q.x - float(rj["x0"])) / paso)
		var iz: int = roundi((q.y - float(rj["z0"])) / paso)
		if ix < 0 or iz < 0 or ix >= int(rj["nx"]) or iz >= int(rj["nz"]):
			continue
		if float((rj["h"] as Array)[iz * int(rj["nx"]) + ix]) < 9.0:
			return paso * i + paso * 0.5
	return 0.0


static func v3(a: Variant) -> Vector3:
	var l: Array = a
	return Vector3(float(l[0]), float(l[1]), float(l[2]))


## Malla de la superficie del agua a la altura `nivel` dentro de una boca medida por ángulos (`perfil`: por cada ángulo k·10°, desde +X
## hacia -Z, la lista [r, alto] del centro a la cresta). En cada ángulo el agua llega hasta donde el fondo alcanza `nivel`. Devuelve null
## si el nivel está por debajo del fondo.
static func lamina(medida: Dictionary, nivel: float) -> ArrayMesh:
	var perfiles: Array = medida.get("perfil", [])
	if perfiles.is_empty():
		return null
	var c: Vector3 = v3(medida["boca_centro"])
	var borde: PackedVector3Array = PackedVector3Array()
	var hay_agua: bool = false
	for k in range(perfiles.size()):
		var prof: Array = perfiles[k]
		var r: float = 0.0
		var anterior: Array = prof[0]
		if float(anterior[1]) < nivel:
			hay_agua = true
		r = float(prof[prof.size() - 1][0])
		for q in prof:
			var qa: Array = q
			if float(qa[1]) >= nivel:
				var z0: float = float(anterior[1])
				var f: float = 0.0 if absf(float(qa[1]) - z0) < 0.00001 else clampf((nivel - z0) / (float(qa[1]) - z0), 0.0, 1.0)
				r = lerpf(float(anterior[0]), float(qa[0]), f)
				break
			anterior = qa
		var ang: float = deg_to_rad(10.0 * k)
		borde.append(Vector3(c.x + r * cos(ang), nivel, c.z - r * sin(ang)))
	if not hay_agua:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var centro := Vector3(c.x, nivel, c.z)
	for k in range(borde.size()):
		var a: Vector3 = borde[k]
		var b: Vector3 = borde[(k + 1) % borde.size()]
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(centro)
		st.set_uv(Vector2(0.5 + (b.x - c.x) * 3.0, 0.5 + (b.z - c.z) * 3.0))
		st.add_vertex(b)
		st.set_uv(Vector2(0.5 + (a.x - c.x) * 3.0, 0.5 + (a.z - c.z) * 3.0))
		st.add_vertex(a)
	return st.commit()


## Material del agua de estas piezas: el agua APROBADA (7/12, Pablo: «el agua tiene que comportarse como el agua aprobada»), el mismo
## líquido que el resto del agua contenida del juego (`RecursosElementales.liquido`: paleta oficial, cáusticas que se mueven, borde por
## Fresnel y espuma donde toca la piedra). El contacto se afina como en los recipientes de `MaterialPuzle3D`, porque el agua de un surco
## o de un embudo mide centímetros y el fundido de un charco la borraría. Con F8 (Norn), el líquido de Norn.
## En el surco el agua corre a unos 5 cm del fondo: con el contacto de un recipiente la espuma la tapaba entera (salía blanca), así que
## allí va `somera = true` (fundido de 8 mm y la espuma de contacto baja).
static func material_agua(somera: bool = false) -> ShaderMaterial:
	if Norn.activo():
		return Norn.liquido()
	var mat: ShaderMaterial = Recursos.liquido()
	mat.set_shader_parameter("suavidad_contacto", 0.008 if somera else 0.025)
	if somera:
		mat.set_shader_parameter("espuma_contacto", 0.08)
	return mat


# ---------------------------------------------------------------------------------------------------------------------------------------
#  Surco: escala de las piezas y cómo se tienden por un camino
# ---------------------------------------------------------------------------------------------------------------------------------------

## Ancho exterior del surco recto en el juego (u). El codo se escala para que su canal mida lo mismo por dentro.
const ANCHO_SURCO: float = 0.3


static func k_recto() -> float:
	return ANCHO_SURCO / float(m("surco_recto")["ancho_ext"])


static func k_codo() -> float:
	return k_recto() * float(m("surco_recto")["ancho_int"]) / float(m("surco_codo")["ancho_int"])


## 7/12 · El surco en T y el puente, escalados para que su canal mida por dentro lo mismo que el del recto.
static func k_t() -> float:
	return k_recto() * float(m("surco_recto")["ancho_int"]) / float(m("surco_t")["ancho_int"])


## 16/12 · `aumento` (medidas.json): el puente nuevo es tan ancho como el surco y, a la misma escala, se perdía; se agranda (uniforme,
## sin deformar) hasta medir lo que el del 7/12. Su canal queda algo más ancho que el del recto, como la boca de un puente.
static func k_puente() -> float:
	return k_recto() * float(m("surco_recto")["ancho_int"]) / float(m("surco_puente")["ancho_int"]) * float(m("surco_puente").get("aumento", 1.0))


## 7/12 · Lámina que SIGUE el fondo (el puente sube y baja): `hondo` por encima del fondo de cada casilla de canal de la rejilla (unidades
## del GLB), recortada a `x_min`..`x_max`. Triángulos sueltos con UV, como `lamina_rejilla`.
static func lamina_sobre_fondo(nombre: String, hondo: float) -> ArrayMesh:
	var mp: Dictionary = m(nombre)
	if not mp.has("rejilla"):
		return null
	var clave_l: String = "%s|fondo|%.4f" % [clave(nombre), hondo]
	if _laminas.has(clave_l):
		return _laminas[clave_l]
	var rj: Dictionary = mp["rejilla"]
	var x0: float = float(rj["x0"])
	var z0: float = float(rj["z0"])
	var paso: float = float(rj["paso"])
	var nx: int = int(rj["nx"])
	var nz: int = int(rj["nz"])
	var h: Array = rj["h"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var hay: bool = false
	for iz in range(nz - 1):
		for ix in range(nx - 1):
			var c: Array = [Vector2i(ix, iz), Vector2i(ix + 1, iz), Vector2i(ix + 1, iz + 1), Vector2i(ix, iz + 1)]
			var ps: Array = []
			for e in c:
				var v: float = float(h[(e as Vector2i).y * nx + (e as Vector2i).x])
				if v >= 9.0:
					break
				var q := Vector2(x0 + (e as Vector2i).x * paso, z0 + (e as Vector2i).y * paso)
				ps.append(Vector3(q.x, v + hondo, q.y))
			if ps.size() < 4:
				continue
			hay = true
			for i in [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = ps[i]
				st.set_uv(Vector2(p.x, p.z) * 3.0)
				st.add_vertex(p)
	var malla: ArrayMesh = st.commit() if hay else null
	_laminas[clave_l] = malla
	return malla


## Hundimiento de la pieza para que el FONDO de su canal quede a ras del suelo (las piezas no se deforman: se hunden).
static func hundir(nombre: String, k: float) -> float:
	return -float(m(nombre)["fondo"]) * k


## Alto (sobre el fondo, ya a ras) al que corre el agua del surco y su ancho, en u. 7/12: el ancho es el del canal ÚTIL a la altura del
## agua (`agua_ancho` de `scripts/medir_agua.py`: lo libre en TODA la pieza; el canal de Meshy serpentea y no mide igual en todas partes).
static func agua_surco() -> Vector2:
	var r: Dictionary = m("surco_recto")
	var k: float = k_recto()
	return Vector2((float(r["labio"]) - float(r["fondo"])) * k * 0.45, float(r.get("agua_ancho", r["ancho_int"])) * k)


## 7/12 · Nivel del agua dentro de la pieza `nombre` (unidades del GLB, con la pieza escalada `k`): el del surco (`agua_surco().x` sobre
## el fondo, que queda a ras) pero NUNCA por encima de su rebose (`rebose` de `scripts/medir_agua.py`: por encima, el agua se saldría por
## un labio bajo; el recto de Meshy rebosa al 44 % de su hondo y su codo al 48 %) y NUNCA por debajo de su `paso_agua` (el nivel al que el
## agua llega de una boca a la otra: el codo de ruinas tiene un escalón en el brazo +X, al 30 % del hondo, y por debajo esa punta queda seca).
static func nivel_agua(nombre: String, k: float) -> float:
	var mp: Dictionary = m(nombre)
	var fondo: float = float(mp["fondo"])
	var deseado: float = fondo + agua_surco().x / k
	if mp.has("paso_agua"):         # el agua se embalsa hasta pasar el escalón (y un poco más, para que corra)
		deseado = maxf(deseado, float(mp["paso_agua"]) + 0.1 * (float(mp["labio"]) - fondo))
	if mp.has("rebose"):
		return minf(deseado, float(mp["rebose"]) - 0.04 * (float(mp["labio"]) - fondo))
	return deseado


## 7/12 · Lámina del agua de la pieza `nombre` (recto o codo) a la altura `nivel` (unidades del GLB), entre `x_min` y `x_max` de la pieza:
## la superficie del agua sobre la rejilla del fondo de su canal (`rejilla` de `scripts/medir_agua.py`), por marching squares. Llega justo
## hasta donde la pared alcanza el nivel, siga la curva que siga y serpentee lo que serpentee el canal. null si no hay rejilla o agua.
static var _laminas: Dictionary = {}
static func lamina_rejilla(nombre: String, nivel: float, x_min: float = -INF, x_max: float = INF) -> ArrayMesh:
	var mp: Dictionary = m(nombre)
	if not mp.has("rejilla"):
		return null
	var clave_l: String = "%s|%.4f|%.4f|%.4f" % [clave(nombre), nivel, maxf(x_min, -99.0), minf(x_max, 99.0)]
	if _laminas.has(clave_l):
		return _laminas[clave_l]
	var rj: Dictionary = mp["rejilla"]
	var x0: float = float(rj["x0"])
	var z0: float = float(rj["z0"])
	var paso: float = float(rj["paso"])
	var nx: int = int(rj["nx"])
	var nz: int = int(rj["nz"])
	var h: Array = rj["h"]
	var caja: Array = rj.get("caja", [-INF, -INF, INF, INF])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var hay_agua: bool = false
	for iz in range(nz - 1):
		for ix in range(nx - 1):
			var xa: float = x0 + ix * paso
			if xa + paso < x_min or xa > x_max:
				continue
			var esquinas: Array = [Vector2(ix, iz), Vector2(ix + 1, iz), Vector2(ix + 1, iz + 1), Vector2(ix, iz + 1)]
			var vals: Array = []
			var alguno: bool = false
			for e in esquinas:
				var v: float = nivel - float(h[int((e as Vector2).y) * nx + int((e as Vector2).x)])
				vals.append(v)
				alguno = alguno or v > 0.0
			if not alguno:
				continue
			# la casilla recortada por el nivel (esquinas en orden horario vista desde arriba), en coordenadas de la pieza
			var poli: Array = []
			for i in range(4):
				var a: Vector2 = esquinas[i]
				var b: Vector2 = esquinas[(i + 1) % 4]
				var va: float = vals[i]
				var vb: float = vals[(i + 1) % 4]
				if va > 0.0:
					poli.append(Vector2(x0, z0) + a * paso)
				if (va > 0.0) != (vb > 0.0):
					poli.append(Vector2(x0, z0) + a.lerp(b, va / (va - vb)) * paso)
			poli = _recortar(_recortar(poli, maxf(x_min, caja[0]), true, 0), minf(x_max, caja[2]), false, 0)
			poli = _recortar(_recortar(poli, caja[1], true, 1), caja[3], false, 1)
			if poli.size() < 3:
				continue
			hay_agua = true
			for i in range(1, poli.size() - 1):
				for q in [poli[0], poli[i], poli[i + 1]]:
					st.set_uv((q as Vector2) * 3.0)
					st.add_vertex(Vector3((q as Vector2).x, nivel, (q as Vector2).y))
	var malla: ArrayMesh = st.commit() if hay_agua else null
	_laminas[clave_l] = malla
	return malla


static func _en_planta(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z).normalized()


## Recorta el polígono (x, z) por la recta x = `lim` (`eje` 0) o z = `lim` (`eje` 1): se queda con lo >= lim si `mayor`, si no con lo
## <= lim. Sutherland–Hodgman.
static func _recortar(poli: Array, lim: float, mayor: bool, eje: int) -> Array:
	if poli.is_empty() or is_inf(lim):
		return poli
	var res: Array = []
	for i in range(poli.size()):
		var a: Vector2 = poli[i]
		var b: Vector2 = poli[(i + 1) % poli.size()]
		var a_in: bool = (a[eje] >= lim) if mayor else (a[eje] <= lim)
		var b_in: bool = (b[eje] >= lim) if mayor else (b[eje] <= lim)
		if a_in:
			res.append(a)
		if a_in != b_in:
			res.append(a.lerp(b, (lim - a[eje]) / (b[eje] - a[eje])))
	return res


## Tiende el surco por `puntos` (globales, en el suelo). En los giros de 90° en planta pone un codo; en lo demás, rectos seguidos (si no
## cabe uno entero, se solapan un poco; se alternan 4 mm de alto para que no parpadeen). Un tramo vertical (sube por el marco) va con rectos
## de pie, abiertos hacia `normal`. Devuelve el nodo con todo.
static func tender_surco(puntos: Array, normal: Vector3, sin_codo: Array = []) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "SurcoMeshy"
	if puntos.size() < 2:
		return raiz
	var kr: float = k_recto()
	var kc: float = k_codo()
	var mc: Dictionary = m("surco_codo")
	var esq: Vector3 = v3(mc["esquina"])
	var brazo_x: float = float(mc["brazo_x"]) * kc
	var brazo_z: float = float(mc["brazo_z"]) * kc
	# recortes por extremo de cada tramo (lo que ocupa el codo)
	var corte_ini: Array = []
	var corte_fin: Array = []
	var entra_ini: Array = []                     ## 7/12: lo que le falta al agua del codo para llegar a la punta de su brazo (`entra_x/z`)
	var entra_fin: Array = []
	for k in range(puntos.size() - 1):
		corte_ini.append(0.0)
		corte_fin.append(0.0)
		entra_ini.append(0.0)
		entra_fin.append(0.0)
	var codos: Array = []
	var codos_k: Array = []                       ## 7/12: el punto del camino de cada codo (para su lámina de agua)
	for k in range(1, puntos.size() - 1):
		var p: Vector3 = puntos[k]
		var d_in: Vector3 = (p - (puntos[k - 1] as Vector3))
		var d_out: Vector3 = ((puntos[k + 1] as Vector3) - p)
		if absf(d_in.y) > 0.05 or absf(d_out.y) > 0.05 or d_in.length() < 0.05 or d_out.length() < 0.05 or sin_codo.has(k):
			continue                                      # (7/12: `sin_codo`: ahí va otra pieza, la T de una bifurcación)
		var u: Vector3 = -d_in.normalized()
		var v: Vector3 = d_out.normalized()
		if absf(u.dot(v)) > 0.2:
			continue                                  # no es un giro de 90°
		# brazo +X del codo y brazo -Z: el par (u, v) o (v, u) que no lo refleje (X × -Z = +Y)
		var bx: Vector3 = u
		var bz: Vector3 = v
		if u.cross(v).y < 0.0:
			bx = v
			bz = u
		var brazo_in: float = brazo_x if bx == u else brazo_z      # lo que ocupa el codo en el tramo que llega
		var brazo_out: float = brazo_z if bx == u else brazo_x     # y en el que sale
		# ¿caben los brazos en los dos tramos? (si no, rectos solapados)
		# el primer tramo puede meterse un poco bajo el activador y el último en la columna o el marco
		var holgura_in: float = 0.6 if k == 1 else 0.0
		var holgura_out: float = 0.6 if k == puntos.size() - 2 else 0.0
		if d_in.length() + holgura_in < brazo_in + 0.05 or d_out.length() + holgura_out < brazo_out + 0.05:
			continue
		var base_c := Basis(bx, Vector3.UP, -bz)
		var t := Transform3D(base_c.scaled(Vector3(kc, kc, kc)), Vector3.ZERO)
		var origen: Vector3 = p - base_c * (Vector3(esq.x, 0.0, esq.z) * kc)
		origen.y = p.y + hundir("surco_codo", kc)
		codos.append(Transform3D(t.basis, origen))
		codos_k.append(k)
		corte_fin[k - 1] = brazo_in
		corte_ini[k] = brazo_out
		var media_celda: float = float((mc.get("rejilla", {}) as Dictionary).get("paso", 0.0)) * 0.5
		var ex: float = (float(mc.get("entra_x", 0.0)) + media_celda) * kc
		var ez: float = (float(mc.get("entra_z", 0.0)) + media_celda) * kc
		entra_fin[k - 1] = ex if bx == u else ez
		entra_ini[k] = ez if bx == u else ex
	raiz.set_meta("corte_ini", corte_ini)
	raiz.set_meta("corte_fin", corte_fin)
	for i in range(codos.size()):
		var c: Node3D = pieza("surco_codo")
		if c != null:
			raiz.add_child(c)
			c.transform = codos[i]
			c.set_meta("k", codos_k[i])
	var largo_r: float = float(m("surco_recto")["largo"]) * kr
	var cz: float = float(m("surco_recto")["centro_z"]) * kr
	var solape_codo: float = float(mc["ancho_int"]) * kc * 0.25
	var alterna: int = 0
	for k in range(puntos.size() - 1):
		var a: Vector3 = puntos[k]
		var b: Vector3 = puntos[k + 1]
		var d: Vector3 = b - a
		var l: float = d.length()
		if l < 0.02:
			continue
		var dir: Vector3 = d / l
		var l0: float = l
		var ultimo: bool = k == puntos.size() - 2
		# en un giro sin codo los dos rectos llegan hasta cubrir la esquina (medio ancho de más)
		var mas_ini: float = ANCHO_SURCO * 0.5 if k > 0 and float(corte_ini[k]) == 0.0 else 0.0
		var mas_fin: float = ANCHO_SURCO * 0.5 if not ultimo and float(corte_fin[k]) == 0.0 else 0.0
		# 7/12: contra un codo el recto se mete `solape_codo` en su brazo: la punta del codo de Meshy es irregular y, a tope, en el centro
		# del canal quedaban 2 cm sin piedra ni agua (lo vio `prueba_agua_en_molde.gd`)
		var c_ini: float = maxf(0.0, float(corte_ini[k]) - solape_codo) if float(corte_ini[k]) > 0.0 else 0.0
		var c_fin: float = maxf(0.0, float(corte_fin[k]) - solape_codo) if float(corte_fin[k]) > 0.0 else 0.0
		l = l - c_ini + mas_ini - c_fin + mas_fin
		if l < 0.05:
			continue                                  # lo cubren los codos
		a = a + dir * (c_ini - mas_ini)
		b = a + dir * l
		var vertical: bool = absf(dir.y) > 0.9
		# 7/12: en una bajada (un desnivel del suelo) el recto se INCLINA entero; con UP a pelo la base salía cizallada (pieza deformada)
		var eje_y: Vector3 = normal.normalized() if vertical else (Vector3.UP - dir * dir.y).normalized()
		var eje_z: Vector3 = dir.cross(eje_y).normalized()
		var base_r := Basis(dir, eje_y, eje_z)
		# 7/12: siempre un poco solapados (las puntas de las piezas no son cortes limpios: a tope, entre dos quedaba una rendija sin fondo)
		var n: int = maxi(1, ceili(l / (largo_r * 0.97) - 0.02))
		var hueco: float = 0.0 if n == 1 else (l - largo_r) / float(n - 1)
		# 7/12 · el agua del tramo (en metros desde su principio): de donde acaba el codo de antes (o del principio; tras un giro SIN codo,
		# medio ancho después: la esquina la cubre el de antes) a donde empieza el codo de después (o el final; medio ancho más en un giro
		# sin codo). Cada recto lleva su trozo, cortado a mitad del solape con el de al lado (sin dos capas de agua).
		var media_agua: float = float(m("surco_recto")["ancho_int"]) * kr * 0.5      # todo el canal (el de antes cubre la esquina entera)
		# (solo en un GIRO sin codo: donde el surco sigue recto en planta, aunque cambie la pendiente, el agua acaba justo en el vértice)
		var giro_ini: bool = mas_ini > 0.0 and _en_planta(dir).dot(_en_planta((puntos[k] as Vector3) - (puntos[k - 1] as Vector3))) < 0.9
		var giro_fin: bool = mas_fin > 0.0 and _en_planta(dir).dot(_en_planta((puntos[k + 2] as Vector3) - (puntos[k + 1] as Vector3))) < 0.9
		# (contra un codo, el agua del recto se mete en su brazo justo lo que le falta a la del codo para llegar a la punta)
		# (tras un giro sin codo, el agua del de antes llega de lado hasta media lámina, no medio canal: ahí empieza esta)
		var media_lamina: float = float(m("surco_recto").get("agua_ancho", m("surco_recto")["ancho_int"])) * kr * 0.5
		var ws: float = float(corte_ini[k]) - float(entra_ini[k]) if float(corte_ini[k]) > 0.0 else (media_lamina if giro_ini else 0.0)
		var we: float = l0 - float(corte_fin[k]) + float(entra_fin[k]) if float(corte_fin[k]) > 0.0 else (l0 + media_agua if giro_fin else l0)
		var piezas_tramo: Array = []
		for i in range(n):
			var centro: Vector3 = a + dir * (largo_r * 0.5 + hueco * i)
			if n == 1 and l < largo_r:
				# un tramo más corto que una pieza: sobra por el lado que queda tapado (bajo el activador en el primero; dentro de la
				# columna o del marco en el último); en medio, centrado
				if k == 0 and not ultimo:
					centro = b - dir * largo_r * 0.5
				elif ultimo and k > 0 and vertical:
					centro = b - dir * largo_r * 0.5          # el que sube por el marco: lo que sobra queda bajo el suelo
				elif ultimo and k > 0:
					centro = a + dir * largo_r * 0.5
				else:
					centro = (a + b) * 0.5
			var r: Node3D = pieza("surco_recto")
			if r == null:
				continue
			raiz.add_child(r)
			var sube: float = hundir("surco_recto", kr) + (0.004 if alterna % 2 == 1 else 0.0)
			alterna += 1
			r.transform = Transform3D(base_r.scaled(Vector3(kr, kr, kr)), centro + eje_y * sube - eje_z * cz)
			piezas_tramo.append([r, (centro - (puntos[k] as Vector3)).dot(dir)])
		if vertical:
			continue
		for i in range(piezas_tramo.size()):
			var s_i: float = piezas_tramo[i][1]
			var lo: float = maxf(s_i - largo_r * 0.5, ws)
			var hi: float = minf(s_i + largo_r * 0.5, we)
			if i > 0:
				lo = maxf(lo, (s_i + float(piezas_tramo[i - 1][1])) * 0.5)
			if i < piezas_tramo.size() - 1:
				hi = minf(hi, (s_i + float(piezas_tramo[i + 1][1])) * 0.5)
			if hi - lo < 0.005:
				continue
			var rp: Node3D = piezas_tramo[i][0]
			rp.set_meta("tramo", k)
			rp.set_meta("s_ini", lo)
			rp.set_meta("s_fin", hi)
			rp.set_meta("x_min", (lo - s_i) / kr)
			rp.set_meta("x_max", (hi - s_i) / kr)
	return raiz
