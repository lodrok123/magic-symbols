class_name FormaGruesa
extends RefCounted

## EL CUERPO GRUESO, SACADO DEL DEL VARÓN (1/1/2027, Pablo: «Crea también un modelo de personaje más obeso para la cara gorda» y
## «¿Podemos crear la variante gorda por Blender?»).
##
## No es un modelo nuevo: es una DEFORMACIÓN DEL ESPACIO que se aplica al cargar al cuerpo `habitante_varon` y a cada prenda que se le pone
## (`Pj3D.FORMA_DE`, el mecanismo que dejó `FormaVaron`). La misma cuenta mueve la piel y la ropa, así que el grueso lleva TODO el armario del
## varón, y el que venga, sin encajar nada otra vez ni guardar otro .glb. El esqueleto no cambia: mismos clips, mismas manos, mismas cabezas.
##
## Cómo engorda (espacio de reposo del .glb: metros, Y arriba, +Z delante):
##  · TRONCO (cadera, columna, hombros, cuello): se ensancha desde el eje del cuerpo, más hacia delante que a los lados, con el máximo en la
##    barriga; algo en el pecho y en las nalgas. Se desvanece hasta NADA en el anillo del cuello: las cabezas de recambio casan igual.
##  · MUSLOS, PANTORRILLAS, BRAZOS y ANTEBRAZOS: se hinchan alrededor de su hueso, más arriba que abajo.
##  · Manos, pies y cabeza no cambian.
##  · Un vértice repartido entre varios huesos hace la media, con sus pesos, de lo que le pide cada uno: las uniones quedan suaves.
##
## La regla es la de `herramientas/rig/engordar_glb.py`, que hace lo mismo sobre un .glb (para abrir el cuerpo grueso en Blender o sacar uno
## fijo). LAS CONSTANTES DE LOS DOS ARCHIVOS TIENEN QUE SER LAS MISMAS: quien toque unas toca las otras.
##
## Se hace una vez por malla y sesión (`malla_de`): un pueblo entero comparte cada malla gruesa.

## Metadato de la MeshInstance3D que ya lleva la forma (para no deformarla dos veces).
const META_FORMA: String = "forma_gruesa"

const ANILLO_CUELLO: float = 1.36      ## altura del anillo del cuello de habitante_varon: de ahí arriba no se toca nada
const EJE_Z: float = 0.0               ## centro del tronco de delante atrás
const BARRIGA: float = 0.98
const ANCHO_BARRIGA: float = 0.16
const PECHO: float = 1.20
const ANCHO_PECHO: float = 0.10
const NALGAS: float = 0.90
const ANCHO_NALGAS: float = 0.12
## Cuánto crece el tronco: [de base, con la barriga, con el pecho] a los lados y por delante; [de base, con las nalgas, con el pecho] por detrás.
const A_LOS_LADOS: Array = [0.07, 0.50, 0.05]
const POR_DELANTE: Array = [0.16, 1.40, 0.34]
const POR_DETRAS: Array = [0.10, 0.40, 0.08]
const CUELGA: float = 0.018            ## lo que baja la barriga por delante

const HUESOS_TRONCO: Array = ["Hips", "Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder", "Neck"]
## hueso (sin lado) -> [el hueso donde acaba, cuánto se hincha en su arranque, cuánto en su final] (fracción añadida al radio)
const MIEMBROS: Dictionary = {
	"UpLeg": ["Leg", 0.36, 0.18],
	"Leg": ["Foot", 0.18, 0.05],
	"Arm": ["ForeArm", 0.22, 0.20],
	"ForeArm": ["Hand", 0.20, 0.05],
}

## Clases de enlace (`_enlaces`).
const NADA: int = 0
const TRONCO: int = 1
const MIEMBRO: int = 2


static func _escalon(a: float, b: float, x: float) -> float:
	var t: float = clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _campana(x: float, centro: float, ancho: float) -> float:
	var d: float = (x - centro) / ancho
	return exp(-d * d)


## Lo que le pasa a un punto del tronco.
static func como_tronco(p: Vector3) -> Vector3:
	var z: float = p.z - EJE_Z
	var sube: float = 1.0 - _escalon(1.27, ANILLO_CUELLO - 0.015, p.y)      # 1 en el tronco, 0 en el anillo del cuello
	var barriga: float = _campana(p.y, BARRIGA, ANCHO_BARRIGA)
	var pecho: float = _campana(p.y, PECHO, ANCHO_PECHO)
	var ancho: float = 1.0 + sube * (float(A_LOS_LADOS[0]) + float(A_LOS_LADOS[1]) * barriga + float(A_LOS_LADOS[2]) * pecho)
	var delante: float = 1.0 + sube * (float(POR_DELANTE[0]) + float(POR_DELANTE[1]) * barriga + float(POR_DELANTE[2]) * pecho)
	var detras: float = 1.0 + sube * (float(POR_DETRAS[0]) + float(POR_DETRAS[1]) * _campana(p.y, NALGAS, ANCHO_NALGAS) + float(POR_DETRAS[2]) * pecho)
	var fondo: float = detras + (delante - detras) * _escalon(-0.03, 0.03, z)
	return Vector3(p.x * ancho, p.y - sube * CUELGA * barriga * _escalon(0.0, 0.08, z), EJE_Z + z * fondo)


## Lo que le pasa a un punto de un miembro cuyo hueso va de `a` a `b`.
static func como_miembro(p: Vector3, a: Vector3, b: Vector3, arranque: float, final: float) -> Vector3:
	var eje: Vector3 = b - a
	var u: float = (p - a).dot(eje) / maxf(eje.length_squared(), 1e-9)
	# El pie de la perpendicular se toma sobre la recta ENTERA del hueso: así lo que queda más allá de sus extremos (el talón, la muñeca) solo
	# se aparta del eje y no se alarga a lo largo de él (el talón bajaba del suelo).
	var pie: Vector3 = a + eje * u
	return pie + (p - pie) * (1.0 + arranque + (final - arranque) * clampf(u, 0.0, 1.0))


## La posición gruesa de `p`. `enlaces` es lo que da `_enlaces`; `huesos` y `pesos`, los de la malla; `desde` y `cuantos`, los de este vértice.
static func deformar(p: Vector3, enlaces: Array, huesos: PackedInt32Array, pesos: PackedFloat32Array, desde: int, cuantos: int) -> Vector3:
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
				tronco = como_tronco(p)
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


## Las mallas ya engordadas en esta sesión: ruta del recurso de origen -> ArrayMesh.
static var _hechas: Dictionary = {}


## La malla gruesa de `origen`, de la caché si ya se hizo. Una malla sin ruta (hecha por código) se deforma cada vez.
static func malla_de(origen: Mesh, skin: Skin, sk: Skeleton3D) -> ArrayMesh:
	var clave: String = origen.resource_path
	if clave != "" and _hechas.has(clave):
		return _hechas[clave] as ArrayMesh
	var m: ArrayMesh = malla(origen, skin, sk)
	if clave != "":
		_hechas[clave] = m
	return m


## Cambia la malla de cada MeshInstance3D con piel que cuelgue de `nodo` por su versión gruesa. Los materiales puestos por encima se conservan
## (las superficies no cambian de orden). Devuelve cuántas mallas cambió.
static func dar_forma(nodo: Node, sk: Skeleton3D) -> int:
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
		mi.mesh = malla_de(mi.mesh, mi.skin, sk)
		for s in puestos.size():
			mi.set_surface_override_material(s, puestos[s])
		mi.set_meta(META_FORMA, true)
		n += 1
	return n


## Una copia de `origen` (malla del cuerpo o de una prenda suya) con la forma gruesa. Mismas superficies, nombres, materiales, UV y pesos.
static func malla(origen: Mesh, skin: Skin, sk: Skeleton3D) -> ArrayMesh:
	var enlaces: Array = _enlaces(skin, sk)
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
		if por_v > 0 and pes.size() == hue.size():
			for i in pos.size():
				var p: Vector3 = pos[i]
				var q: Vector3 = deformar(p, enlaces, hue, pes, i * por_v, por_v)
				pos[i] = q
				if nor.size() == pos.size():
					# Normal y tangente con el jacobiano de la deformación (diferencias finitas): la normal va con la inversa traspuesta.
					var j := Basis((deformar(p + Vector3(h, 0, 0), enlaces, hue, pes, i * por_v, por_v) - q) / h,
						(deformar(p + Vector3(0, h, 0), enlaces, hue, pes, i * por_v, por_v) - q) / h,
						(deformar(p + Vector3(0, 0, h), enlaces, hue, pes, i * por_v, por_v) - q) / h)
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
static func _enlaces(skin: Skin, sk: Skeleton3D) -> Array:
	var res: Array = []
	if skin == null:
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
		elif lado != "" and MIEMBROS.has(corto) and sitio.has(lado + String(MIEMBROS[corto][0])):
			var pierna: float = 0.0
			if corto == "UpLeg" or corto == "Leg":
				pierna = 1.0 if lado == "Left" else -1.0
			res.append([MIEMBRO, sitio[nombre], sitio[lado + String(MIEMBROS[corto][0])], float(MIEMBROS[corto][1]), float(MIEMBROS[corto][2]), pierna])
		else:
			res.append([NADA])
	return res
