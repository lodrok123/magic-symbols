class_name Silueta
extends RefCounted

## SILUETAS: VARIOS CUERPOS SACADOS DE UNO (1/1/2027). Pablo: «Crea también un modelo de personaje más obeso para la cara gorda», «¿Podemos crear la
## variante gorda por Blender?» y, con las vecinas, «usando a la jugadora crea varios cuerpos distintos de mujer: más voluptuosa, más gorda, etc.».
##
## Una silueta no es un modelo nuevo: es una DEFORMACIÓN DEL ESPACIO que se aplica al cargar al cuerpo y a cada prenda que se le pone
## (`Pj3D.FORMA_DE`). La misma cuenta mueve la piel y la ropa, así que cada silueta lleva TODO el armario de su cuerpo, y el que venga, sin encajar
## nada otra vez ni guardar otro .glb. El esqueleto no cambia: mismos clips, mismas manos, mismas cabezas de recambio.
##
## Los números de cada silueta están en `nucleo/datos/siluetas.json`, que explica cada campo. Ese archivo lo lee también
## `herramientas/rig/engordar_glb.py`, que hace la misma cuenta sobre un .glb (para abrir el cuerpo en Blender o sacar uno fijo).
## Hasta esa fecha esto era `FormaGruesa`, con los números del varón grueso escritos aquí y repetidos en el guion.
##
## Cómo cambia el cuerpo (espacio de reposo del .glb: metros, Y arriba, +Z delante):
##  · TRONCO (cadera, columna, hombros, cuello): se ensancha o se estrecha desde su eje, distinto a los lados, por delante y por detrás, con un
##    tanto de base y «bultos» alrededor de una altura (busto, cintura, barriga, cadera). Se desvanece hasta NADA en el anillo del cuello.
##  · MUSLOS, PANTORRILLAS, BRAZOS y ANTEBRAZOS: se hinchan o afinan alrededor de su hueso, distinto arriba que abajo.
##  · Manos, pies y cabeza no cambian (guantes, botas y cabezas valen tal cual).
##  · Un vértice repartido entre varios huesos hace la media, con sus pesos, de lo que le pide cada uno: las uniones quedan suaves.
##
## Se hace una vez por malla, silueta y sesión (`malla_de`): un pueblo entero comparte cada malla.

const RUTA: String = "res://nucleo/datos/siluetas.json"
## Metadato de la MeshInstance3D que ya lleva una silueta (su id), para no deformarla dos veces.
const META_FORMA: String = "silueta"

const HUESOS_TRONCO: Array = ["Hips", "Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder", "Neck"]
## hueso de miembro (sin lado) -> el hueso donde acaba
const ACABA_EN: Dictionary = {"UpLeg": "Leg", "Leg": "Foot", "Arm": "ForeArm", "ForeArm": "Hand"}

## Clases de enlace (`_enlaces`).
const NADA: int = 0
const TRONCO: int = 1
const MIEMBRO: int = 2


## Los números de una silueta, ya leídos del json (lo que mira la cuenta vértice a vértice).
class Perfil extends RefCounted:
	var id: String = ""
	var anillo: float = 0.0
	var desde: float = 0.0
	var eje_y: PackedFloat32Array = PackedFloat32Array()
	var eje_z: PackedFloat32Array = PackedFloat32Array()
	var base: Vector3 = Vector3.ZERO                 ## a los lados, por delante, por detrás
	var bultos: Array[PackedFloat32Array] = []       ## cada uno: [alto, ancho, lados, delante, detrás, cuelga]
	var miembros: Dictionary = {}                    ## hueso (sin lado) -> [arranque, final]

	## El centro del tronco, de delante atrás, a la altura `y`.
	func eje(y: float) -> float:
		var n: int = eje_y.size()
		if n == 0:
			return 0.0
		if y <= eje_y[0]:
			return eje_z[0]
		for i in range(1, n):
			if y <= eje_y[i]:
				return lerpf(eje_z[i - 1], eje_z[i], (y - eje_y[i - 1]) / maxf(eje_y[i] - eje_y[i - 1], 1e-6))
		return eje_z[n - 1]


static var _perfiles: Dictionary = {}      ## id -> Perfil
static var _leido: bool = false


static func _leer() -> void:
	if _leido:
		return
	_leido = true
	var f := FileAccess.open(RUTA, FileAccess.READ)
	if f == null:
		push_error("Silueta: no se puede leer %s" % RUTA)
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary) or not ((d as Dictionary).get("siluetas") is Dictionary):
		push_error("Silueta: %s no tiene «siluetas»" % RUTA)
		return
	for id in (d["siluetas"] as Dictionary):
		var s: Dictionary = d["siluetas"][id]
		var p := Perfil.new()
		p.id = String(id)
		p.anillo = float(s.get("anillo", 0.0))
		p.desde = float(s.get("desde", p.anillo - 0.09))
		for par in (s.get("eje", []) as Array):
			p.eje_y.append(float(par[0]))
			p.eje_z.append(float(par[1]))
		var b: Array = s.get("base", [0.0, 0.0, 0.0])
		p.base = Vector3(float(b[0]), float(b[1]), float(b[2]))
		for nombre in (s.get("bultos", {}) as Dictionary):
			var u: Dictionary = s["bultos"][nombre]
			p.bultos.append(PackedFloat32Array([float(u.get("alto", 0.0)), maxf(float(u.get("ancho", 0.1)), 0.001), float(u.get("lados", 0.0)),
				float(u.get("delante", 0.0)), float(u.get("detras", 0.0)), float(u.get("cuelga", 0.0))]))
		for hueso in (s.get("miembros", {}) as Dictionary):
			if ACABA_EN.has(hueso):
				p.miembros[hueso] = [float(s["miembros"][hueso][0]), float(s["miembros"][hueso][1])]
		_perfiles[p.id] = p


## Los ids de las siluetas del json.
static func ids() -> Array:
	_leer()
	return _perfiles.keys()


static func existe(id: String) -> bool:
	_leer()
	return _perfiles.has(id)


## Los números de la silueta `id`; null si no existe.
static func perfil(id: String) -> Perfil:
	_leer()
	return _perfiles.get(id) as Perfil


static func _escalon(a: float, b: float, x: float) -> float:
	var t: float = clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _campana(x: float, centro: float, ancho: float) -> float:
	var d: float = (x - centro) / ancho
	return exp(-d * d)


## Lo que le pasa a un punto del tronco con la silueta `f`.
static func como_tronco(p: Vector3, f: Perfil) -> Vector3:
	var centro: float = f.eje(p.y)
	var z: float = p.z - centro
	var sube: float = 1.0 - _escalon(f.desde, f.anillo - 0.015, p.y)      # 1 en el tronco, 0 en el anillo del cuello
	var lados: float = f.base.x
	var delante: float = f.base.y
	var detras: float = f.base.z
	var cuelga: float = 0.0
	for u in f.bultos:
		var c: float = _campana(p.y, u[0], u[1])
		lados += u[2] * c
		delante += u[3] * c
		detras += u[4] * c
		cuelga += u[5] * c
	var fondo: float = 1.0 + sube * (detras + (delante - detras) * _escalon(-0.03, 0.03, z))
	return Vector3(p.x * (1.0 + sube * lados), p.y - sube * cuelga * _escalon(0.0, 0.08, z), centro + z * fondo)


## Lo que le pasa a un punto de un miembro cuyo hueso va de `a` a `b`.
static func como_miembro(p: Vector3, a: Vector3, b: Vector3, arranque: float, final: float) -> Vector3:
	var eje: Vector3 = b - a
	var u: float = (p - a).dot(eje) / maxf(eje.length_squared(), 1e-9)
	# El pie de la perpendicular se toma sobre la recta ENTERA del hueso: así lo que queda más allá de sus extremos (el talón, la muñeca) solo
	# se aparta del eje y no se alarga a lo largo de él (el talón bajaba del suelo).
	var pie: Vector3 = a + eje * u
	return pie + (p - pie) * (1.0 + arranque + (final - arranque) * clampf(u, 0.0, 1.0))


## La posición de `p` con la silueta `f`. `enlaces` es lo que da `_enlaces`; `huesos` y `pesos`, los de la malla; `desde` y `cuantos`, los de
## este vértice.
static func deformar(p: Vector3, f: Perfil, enlaces: Array, huesos: PackedInt32Array, pesos: PackedFloat32Array, desde: int, cuantos: int) -> Vector3:
	var q: Vector3 = Vector3.ZERO
	var suma: float = 0.0
	var tronco: Vector3 = Vector3.ZERO
	var hay_tronco: bool = false
	var pierna: float = 0.0      # peso de pierna con signo de lado
	for k in cuantos:
		var w: float = pesos[desde + k]
		if w <= 0.0:
			continue
		var e: Array = enlaces[huesos[desde + k]] if huesos[desde + k] < enlaces.size() else [NADA]
		var destino: Vector3 = p
		if int(e[0]) == TRONCO:
			if not hay_tronco:
				tronco = como_tronco(p, f)
				hay_tronco = true
			destino = tronco
		elif int(e[0]) == MIEMBRO:
			destino = como_miembro(p, e[1], e[2], float(e[3]), float(e[4]))
			pierna += w * float(e[5])
		q += destino * w
		suma += w
	if suma <= 0.0:
		return p
	q /= suma
	# Los muslos hinchados no pueden cruzarse: cada pierna se queda en su lado.
	var lado: float = signf(pierna)
	if absf(pierna) / suma > 0.5 and p.x * lado > 0.0:
		q.x = lado * maxf(q.x * lado, minf(p.x * lado, 0.004))
	return q


## ¿Le toca algo a este vértice? (Los de la cabeza, las manos y los pies se quedan como están: ni se cuentan.)
static func _se_mueve(enlaces: Array, huesos: PackedInt32Array, pesos: PackedFloat32Array, desde: int, cuantos: int) -> bool:
	for k in cuantos:
		if pesos[desde + k] > 0.0 and huesos[desde + k] < enlaces.size() and int(enlaces[huesos[desde + k]][0]) != NADA:
			return true
	return false


## Las mallas ya hechas en esta sesión: «silueta|origen» -> ArrayMesh. El origen es la ruta de su recurso o, si no la tiene (la malla de una
## vecina ya partida por CabezaAparte), su identidad; esas se guardan en `_origenes` para que sigan vivas y su identidad no se repita.
static var _hechas: Dictionary = {}
static var _origenes: Array = []


## La malla de `origen` con la silueta `id`, de la caché si ya se hizo.
static func malla_de(origen: Mesh, skin: Skin, sk: Skeleton3D, id: String) -> ArrayMesh:
	var clave: String = "%s|%s" % [id, origen.resource_path if origen.resource_path != "" else "#%d" % origen.get_instance_id()]
	if _hechas.has(clave):
		return _hechas[clave] as ArrayMesh
	var m: ArrayMesh = malla(origen, skin, sk, id)
	_hechas[clave] = m
	if origen.resource_path == "":
		_origenes.append(origen)
	return m


## Cambia la malla de cada MeshInstance3D con piel que cuelgue de `nodo` por su versión con la silueta `id`. Los materiales puestos por encima se
## conservan (las superficies no cambian de orden). Devuelve cuántas mallas cambió (0 si la silueta no existe).
static func dar_forma(nodo: Node, sk: Skeleton3D, id: String) -> int:
	if not existe(id):
		push_error("Silueta: no existe «%s» en %s" % [id, RUTA])
		return 0
	var n: int = 0
	var mallas: Array[Node] = nodo.find_children("*", "MeshInstance3D", true, false)
	if nodo is MeshInstance3D:
		mallas.append(nodo)
	for x in mallas:
		var mi := x as MeshInstance3D
		if mi == null or mi.mesh == null or mi.skin == null or mi.has_meta(META_FORMA):
			continue
		var puestos: Array = []
		for s in mi.mesh.get_surface_count():
			puestos.append(mi.get_surface_override_material(s))
		mi.mesh = malla_de(mi.mesh, mi.skin, sk, id)
		for s in puestos.size():
			mi.set_surface_override_material(s, puestos[s])
		mi.set_meta(META_FORMA, id)
		n += 1
	return n


## Una copia de `origen` (malla del cuerpo o de una prenda suya) con la silueta `id`. Mismas superficies, nombres, materiales, UV y pesos.
static func malla(origen: Mesh, skin: Skin, sk: Skeleton3D, id: String) -> ArrayMesh:
	var f: Perfil = perfil(id)
	var enlaces: Array = _enlaces(skin, sk, f)
	var res := ArrayMesh.new()
	var h: float = 0.0002
	for s in origen.get_surface_count():
		var a: Array = origen.surface_get_arrays(s)
		var nombre: String = ""
		if origen is ArrayMesh:
			nombre = (origen as ArrayMesh).surface_get_name(s)
		var mat: Material = origen.surface_get_material(s)
		if nombre == "" and mat != null:
			nombre = mat.resource_name
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var tan: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		var hue: PackedInt32Array = a[Mesh.ARRAY_BONES] if a[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var pes: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS] if a[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var por_v: int = hue.size() / pos.size() if pos.size() > 0 else 0
		if f != null and por_v > 0 and pes.size() == hue.size():
			for i in pos.size():
				if not _se_mueve(enlaces, hue, pes, i * por_v, por_v):
					continue
				var p: Vector3 = pos[i]
				var q: Vector3 = deformar(p, f, enlaces, hue, pes, i * por_v, por_v)
				pos[i] = q
				if nor.size() == pos.size():
					# Normal y tangente con el jacobiano de la deformación (diferencias finitas): la normal va con la inversa traspuesta.
					var j := Basis((deformar(p + Vector3(h, 0, 0), f, enlaces, hue, pes, i * por_v, por_v) - q) / h,
						(deformar(p + Vector3(0, h, 0), f, enlaces, hue, pes, i * por_v, por_v) - q) / h,
						(deformar(p + Vector3(0, 0, h), f, enlaces, hue, pes, i * por_v, por_v) - q) / h)
					if absf(j.determinant()) > 1e-5:      # donde los muslos se tocan la deformación aplasta: ahí la normal se queda
						var n: Vector3 = j.inverse().transposed() * nor[i]
						if n.length_squared() > 1e-12:
							nor[i] = n.normalized()
						if tan.size() == pos.size() * 4:
							var t: Vector3 = j * Vector3(tan[i * 4], tan[i * 4 + 1], tan[i * 4 + 2])
							if t.length_squared() > 1e-12:
								t = t.normalized()
								tan[i * 4] = t.x
								tan[i * 4 + 1] = t.y
								tan[i * 4 + 2] = t.z
			a[Mesh.ARRAY_VERTEX] = pos
			if nor.size() == pos.size():
				a[Mesh.ARRAY_NORMAL] = nor
			if tan.size() == pos.size() * 4:
				a[Mesh.ARRAY_TANGENT] = tan
		var formato: int = 0
		if origen is ArrayMesh:
			# Solo las banderas de diseño (8 pesos, etc.): las de compresión se recalculan al añadir.
			formato = (origen as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, formato)
		res.surface_set_name(s, nombre)
		res.surface_set_material(s, mat)
	return res


## Para cada enlace del Skin, qué le pide a sus vértices: [NADA], [TRONCO] o [MIEMBRO, arranque, final, cuánto al arrancar, cuánto al acabar, lado]
## (lado: +1 pierna izquierda, −1 derecha, 0 brazo). Los sitios de los huesos salen de la pose de enlace, que es el reposo del .glb.
static func _enlaces(skin: Skin, sk: Skeleton3D, f: Perfil) -> Array:
	var res: Array = []
	if skin == null or f == null:
		return res
	var nombres: Array = []
	var sitio: Dictionary = {}
	for b in skin.get_bind_count():
		var nombre: String = skin.get_bind_name(b)
		if nombre == "" and sk != null and skin.get_bind_bone(b) >= 0:
			nombre = sk.get_bone_name(skin.get_bind_bone(b))
		nombre = nombre.trim_prefix("mixamorig_").trim_prefix("mixamorig:")
		nombres.append(nombre)
		sitio[nombre] = skin.get_bind_pose(b).affine_inverse().origin
	for nombre in nombres:
		var lado: String = "Left" if String(nombre).begins_with("Left") else ("Right" if String(nombre).begins_with("Right") else "")
		var corto: String = String(nombre).trim_prefix(lado)
		if HUESOS_TRONCO.has(nombre):
			res.append([TRONCO])
		elif lado != "" and f.miembros.has(corto) and sitio.has(lado + String(ACABA_EN[corto])):
			var pierna: float = 0.0
			if corto == "UpLeg" or corto == "Leg":
				pierna = 1.0 if lado == "Left" else -1.0
			res.append([MIEMBRO, sitio[nombre], sitio[lado + String(ACABA_EN[corto])], float(f.miembros[corto][0]), float(f.miembros[corto][1]), pierna])
		else:
			res.append([NADA])
	return res
