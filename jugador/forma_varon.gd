class_name FormaVaron
extends RefCounted

## EL CUERPO DE VARÓN, SACADO DEL DE `jugadora_intermedia` (1/1/2027, Pablo: «crea un modelo masculino como base»).
##
## PROVISIONAL. Pablo, al ver la lámina: «no me convence la silueta. Se nota que está modificada». Las medidas salen (cadera/cintura de 1,80 a 1,09), pero
## lo que esta cuenta no toca delata el origen: las piernas (muslo curvo, rodillas hacia dentro), los hombros caídos y el tronco sin forma de espalda. No
## afinar más estas constantes: se ha pedido a Meshy un cuerpo de varón entero (arte/meshy/PROMPTS_HABITANTE_VARON.md). Cuando llegue, `habitante_varon`
## deja de pasar por aquí. Lo que sí puede quedar de este archivo es el mecanismo (una misma función del espacio para la piel y para la ropa) para pasar
## las prendas de ella al cuerpo de él, con medidas de los dos cuerpos en lugar de estas.
##
## No es un modelo nuevo: es una DEFORMACIÓN DEL ESPACIO, como `herramientas/rig/muslos_intermedia.py`. La misma cuenta se aplica al cuerpo y a cada prenda,
## así la ropa sigue a la piel y una prenda encajada UNA vez para la mujer vale también para el varón. El esqueleto NO cambia (mismos huesos, mismo reposo,
## mismo Skin): le valen los mismos clips y las mismas prendas. Lo que necesita mover articulaciones (hombros más anchos) no va aquí: lo pone
## `ProporcionChibi` en el juego, que mueve hueso y piel a la vez (`Complexion.CUERPOS["varon"]`).
## Se aplica al cargar (`Pj3D.FORMA_DE`), una vez por malla y sesión (`malla_de`): no hay .glb de varón que mantener al día cuando llega una prenda nueva.
##
## Medido en la mujer (alto 1,0, sin brazos): cintura ±0,058 de 0,58 a 0,68; cadera ±0,110 a 0,42 (cadera/cintura 1,9); pecho 5 mm por delante del vientre.
##
## Qué hace, por orden:
##   1) MUSLO: la sección se cierra alrededor del eje de cada pierna (deshace el ×1,20 de muslos_intermedia).
##   2) PELVIS: x se cierra desde el centro entre la ingle y la cintura.
##   3) TRONCO: x se abre de la cintura a la axila (la cintura deja de marcarse) y el fondo crece un poco.
##   4) PECHO y NALGA: lo que sobresale por delante del pecho y por detrás de la pelvis se aplana.
## Brazos y manos no se tocan (cuelgan a la altura de la cadera): todo se apaga con el peso de brazo, como en muslos_intermedia. La cabeza tampoco.
##
## LO QUE NO HACE: LA CABEZA. Se probó (1/1/2027) a recoger la melena hacia el cráneo para un corte corto y a ensanchar la mandíbula: el pelo de Meshy son
## mechones sueltos que al comprimirse se doblan y tapan las orejas, y la cara (pestañas, colorete, labios) va pintada en la textura. La cabeza de varón tiene
## que ser una pieza nueva (ver docs/CUERPOS_HABITANTES_2027-01-01.md).
##
## Coordenadas: las del GLB partidas por `ALTO_GLB` (alto 1,0, pies en y = 0, x a los lados, +z delante).

const ALTO_GLB: float = 1.7
## Metadato de la MeshInstance3D que ya lleva la forma (para no deformarla dos veces).
const META_FORMA: String = "forma_varon"

# 1) Muslo: eje de la cadera a la rodilla (cabezas de LeftUpLeg y LeftLeg del GLB, entre 1,7).
const CADERA: Vector3 = Vector3(0.055, 0.495, 0.011)
const RODILLA: Vector3 = Vector3(0.068, 0.290, -0.004)
const G_MUSLO: Array = [[0.27, 1.0], [0.35, 0.82], [0.44, 0.80], [0.52, 1.0]]
const R_MUSLO: float = 0.055
const DESVANECE_MUSLO: float = 0.06
# 2) Pelvis y 3) tronco: factor de x por alturas. Entre los dos queda una línea casi recta de la cadera a la axila.
const X_PELVIS: Array = [[0.36, 1.0], [0.43, 0.86], [0.51, 0.86], [0.56, 1.0]]
const X_TRONCO: Array = [[0.525, 1.0], [0.585, 1.30], [0.655, 1.30], [0.72, 1.0]]
const FONDO_TRONCO: float = 0.35          ## cuánto del ensanche de x pasa también al fondo (z)
const Z_CENTRO_TRONCO: float = 0.027      ## centro del tronco en z (medido: de −0,02 a +0,075)
# 4) Pecho: lo que pasa de Z_PECHO por delante se encoge; nalga: lo que pasa de Z_NALGA por detrás.
const Y_PECHO: Array = [[0.60, 0.0], [0.635, 1.0], [0.685, 1.0], [0.71, 0.0]]
const Z_PECHO: float = 0.058
const K_PECHO: float = 0.35
const Y_NALGA: Array = [[0.40, 0.0], [0.45, 1.0], [0.52, 1.0], [0.57, 0.0]]
const Z_NALGA: float = -0.030
const K_NALGA: float = 0.6
## Sufijos de hueso que cuentan como brazo y como cabeza (nombres `mixamorig_*`).
const HUESOS_BRAZO: Array = ["Arm", "ForeArm", "Hand"]
const HUESOS_CABEZA: Array = ["Head", "HeadTop_End", "headfront"]


static func _suave(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _rampa(v: float, puntos: Array) -> float:
	if v <= float(puntos[0][0]):
		return float(puntos[0][1])
	for i in range(1, puntos.size()):
		if v <= float(puntos[i][0]):
			var a: float = float(puntos[i - 1][0])
			var va: float = float(puntos[i - 1][1])
			return va + (float(puntos[i][1]) - va) * _suave((v - a) / (float(puntos[i][0]) - a))
	return float(puntos[puntos.size() - 1][1])


## p (alto 1,0) -> p de varón. `brazo` y `cabeza` son la suma de pesos del vértice en esos huesos (0..1).
static func deformar(p: Vector3, brazo: float, cabeza: float) -> Vector3:
	var f: float = 1.0 - _suave(brazo / 0.2)
	var cuerpo: float = f * (1.0 - _suave((cabeza - 0.5) / 0.4))     # ni brazos ni cabeza
	var x: float = p.x
	var y: float = p.y
	var z: float = p.z
	if cuerpo > 0.0:
		# 1) muslo
		var g: float = _rampa(y, G_MUSLO)
		if g != 1.0:
			var lado: float = 1.0 if x >= 0.0 else -1.0
			var t: float = (y - RODILLA.y) / (CADERA.y - RODILLA.y)
			var ex: float = lado * (RODILLA.x + (CADERA.x - RODILLA.x) * t)
			var ez: float = RODILLA.z + (CADERA.z - RODILLA.z) * t
			var dx: float = x - ex
			var dz: float = z - ez
			var r: float = sqrt(dx * dx + dz * dz)
			if r > 1e-6:
				var d: float = (g - 1.0) * minf(r, R_MUSLO) * (1.0 - _suave((r - R_MUSLO) / DESVANECE_MUSLO))
				x += dx / r * d * cuerpo
				z += dz / r * d * cuerpo
		# 2) pelvis y 3) tronco
		var kx: float = _rampa(y, X_PELVIS) * _rampa(y, X_TRONCO)
		var kt: float = _rampa(y, X_TRONCO)
		x *= 1.0 + (kx - 1.0) * cuerpo
		z = Z_CENTRO_TRONCO + (z - Z_CENTRO_TRONCO) * (1.0 + (kt - 1.0) * FONDO_TRONCO * cuerpo)
		# 4) pecho y nalga
		var wp: float = _rampa(y, Y_PECHO) * cuerpo
		if wp > 0.0 and z > Z_PECHO:
			z = Z_PECHO + (z - Z_PECHO) * (1.0 + (K_PECHO - 1.0) * wp)
		var wn: float = _rampa(y, Y_NALGA) * cuerpo
		if wn > 0.0 and z < Z_NALGA:
			z = Z_NALGA + (z - Z_NALGA) * (1.0 + (K_NALGA - 1.0) * wn)
	return Vector3(x, y, z)


## Las mallas ya deformadas en esta sesión: ruta del recurso de origen -> ArrayMesh de varón. Un pueblo entero comparte cada malla (una cuenta por prenda).
static var _hechas: Dictionary = {}


## La malla de varón de `origen`, de la caché si ya se hizo. La clave es la ruta del recurso (la de la malla dentro de su .glb importado); una malla sin ruta
## (hecha por código) se deforma cada vez.
static func malla_de(origen: Mesh, skin: Skin, sk: Skeleton3D) -> ArrayMesh:
	var clave: String = origen.resource_path
	if clave != "" and _hechas.has(clave):
		return _hechas[clave] as ArrayMesh
	var m: ArrayMesh = malla(origen, skin, sk)
	if clave != "":
		_hechas[clave] = m
	return m


## Cambia la malla de cada MeshInstance3D con piel que cuelgue de `nodo` por su versión de varón. `sk` es el esqueleto del personaje (una prenda que aún no
## cuelga de él trae los huesos por índice de enlace). Los materiales puestos por encima (`surface_override_material`) se conservan: las superficies no cambian
## de orden. Devuelve cuántas mallas cambió.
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


## Una copia de `origen` (malla del cuerpo o de una prenda, a ALTO_GLB de alto) con la forma de varón. Mismas superficies, nombres, materiales, UV y pesos.
## `skin` es el Skin de su MeshInstance3D y `sk` su esqueleto: de ahí salen los nombres de hueso de cada índice de enlace.
static func malla(origen: Mesh, skin: Skin, sk: Skeleton3D) -> ArrayMesh:
	var clase: PackedInt32Array = _clases_de_enlace(skin, sk)     # 0 nada, 1 brazo, 2 cabeza
	var res := ArrayMesh.new()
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
		var h: float = 0.0015
		for i in pos.size():
			var w: Vector2 = Vector2.ZERO      # (brazo, cabeza)
			for k in por_v:
				var c: int = clase[hue[i * por_v + k]] if hue[i * por_v + k] < clase.size() else 0
				if c == 1:
					w.x += pes[i * por_v + k]
				elif c == 2:
					w.y += pes[i * por_v + k]
			var p: Vector3 = pos[i] / ALTO_GLB
			var q: Vector3 = deformar(p, w.x, w.y)
			pos[i] = q * ALTO_GLB
			if nor.size() == pos.size():
				# Normal y tangente con el jacobiano de la deformación (diferencias finitas): la normal va con la inversa traspuesta.
				var jx: Vector3 = (deformar(p + Vector3(h, 0, 0), w.x, w.y) - q) / h
				var jy: Vector3 = (deformar(p + Vector3(0, h, 0), w.x, w.y) - q) / h
				var jz: Vector3 = (deformar(p + Vector3(0, 0, h), w.x, w.y) - q) / h
				var j := Basis(jx, jy, jz)
				if absf(j.determinant()) > 1e-5:
					var n: Vector3 = (j.inverse().transposed() * nor[i])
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


## Para cada enlace del Skin: 1 si es hueso de brazo, 2 de cabeza, 0 el resto.
static func _clases_de_enlace(skin: Skin, sk: Skeleton3D) -> PackedInt32Array:
	var res := PackedInt32Array()
	if skin == null:
		return res
	res.resize(skin.get_bind_count())
	for b in skin.get_bind_count():
		var nombre: String = skin.get_bind_name(b)
		if nombre == "" and sk != null and skin.get_bind_bone(b) >= 0:
			nombre = sk.get_bone_name(skin.get_bind_bone(b))
		res[b] = _clase(nombre)
	return res


static func _clase(hueso: String) -> int:
	var corto: String = hueso.trim_prefix("mixamorig_").trim_prefix("mixamorig:")
	if HUESOS_CABEZA.has(corto):
		return 2
	var sin_lado: String = corto.trim_prefix("Left").trim_prefix("Right")
	if HUESOS_BRAZO.has(sin_lado) or sin_lado.begins_with("Hand"):
		return 1
	return 0
