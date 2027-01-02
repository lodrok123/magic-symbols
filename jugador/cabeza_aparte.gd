class_name CabezaAparte
extends RefCounted
## LA CABEZA DEL CUERPO, EN SU PROPIA SUPERFICIE (1/1/2027, Pablo: lámina de doce caras «para el modelo femenino»).
##
## Una cabeza de recambio es una prenda que APAGA la cabeza del cuerpo y se pone en su sitio (Vecinos, `cabezas`). Para apagarla tiene que ser una
## superficie con nombre. El varón la trae así de su rig (`piel_cabeza`, tools/autorig_habitante_varon.py). El cuerpo de ella no: su cara va en
## `piel`, con los brazos y las manos. Ese cuerpo es también el de la JUGADORA, así que no se toca el .glb: al cargar una vecina se le parte
## `piel` en dos, lo de debajo del anillo del cuello (sigue siendo `piel`) y lo de encima (`piel_cabeza`, superficie nueva, la última). La
## jugadora no pasa por aquí.
##
## Basta la altura: en `piel`, entre el cuello de la camisa (1,255) y el borde de la melena por la nuca (1,28) solo está el cuello, y por
## encima todo es cabeza (medido sobre el .glb el 1/1/2027). El pelo que sobresale de las capuchas ya va en sus zonas `pelo_fuera_…`.
##
## 2/1/2027 (vestuario de las mouras, ronda de pulido): de paso se parten las PIERNAS por alturas (ZONAS_PIERNA), para que un calzado
## apague el pie que lleva dentro («oculta» en ropa.json: `piel_planta`, `piel_pie`, `piel_tobillo_1/_2`, `piel_pantorrilla_1…_4`, `piel_muslo`;
## el tobillo y la pantorrilla van en rebanadas para que una caña apague solo hasta donde llega. herramientas/rig/instalar_kit.py lleva la misma tabla).
## Sin eso el pie atravesaba suelas y cordones: la ropa de serie nunca tuvo ese problema porque el conjunto apaga el cuerpo entero.
##
## Se hace en `Pj3D._dar_forma` (FORMA_DE = «cabeza_aparte»), antes de preparar los materiales: la superficie nueva recibe los suyos como
## cualquier otra `piel…`. Una vez por malla y sesión.

const META: String = "cabeza_aparte"
const ZONA: String = "piel_cabeza"
## La superficie que lleva las piernas en el cuerpo de ella (tools/autorig_jugadora_intermedia.py): de ahí salen las ZONAS_PIERNA.
const DE_PIERNAS: String = "piel_cuerpo"
## El cuerpo de ella con la camiseta blanca sin tirantes ni escote (herramientas/rig/textura_cuerpo_vecina.py): con la de la jugadora, asomaban
## bajo las blusas abiertas. Solo para las vecinas; la jugadora no pasa por aquí.
const TEXTURA_VECINA: String = "res://arte/modelos/habitante_mujer_cuerpo.jpg"
const DE: String = "piel"                      ## la superficie que se parte
const ANILLO_CUELLO: float = 1.27              ## altura del corte en jugadora_intermedia (malla en reposo, metros)

## Zonas de las piernas: [nombre, altura desde, altura hasta] en la malla en reposo (metros). Solo lo que está entre las piernas
## (|x| < PIERNAS_X: las manos cuelgan más afuera). La planta es la suela del pie y los dedos por debajo; el muslo llega hasta la ingle.
const ZONAS_PIERNA: Array = [["piel_planta", -1.0, 0.045], ["piel_pie", 0.045, 0.11], ["piel_tobillo_1", 0.11, 0.165], ["piel_tobillo_2", 0.165, 0.22],
		["piel_pantorrilla_1", 0.22, 0.28], ["piel_pantorrilla_2", 0.28, 0.34], ["piel_pantorrilla_3", 0.34, 0.40], ["piel_pantorrilla_4", 0.40, 0.46],
		["piel_muslo", 0.46, 0.88]]
const PIERNAS_X: float = 0.26

static var _hechas: Dictionary = {}


## Parte la malla del cuerpo que cuelgue de `nodo`. Las prendas (que también pasan por `Pj3D._dar_forma`) no tienen superficie `piel` y se
## quedan como están. Devuelve cuántas mallas cambió.
static func partir(nodo: Node) -> int:
	var n: int = 0
	var mallas: Array[Node] = nodo.find_children("*", "MeshInstance3D", true, false)
	if nodo is MeshInstance3D:
		mallas.append(nodo)
	for x in mallas:
		var mi := x as MeshInstance3D
		if mi == null or mi.mesh == null or mi.skin == null or mi.has_meta(META) or mi.has_meta("ropa_id"):
			continue
		var nueva: Mesh = malla_de(mi.mesh)
		if nueva != mi.mesh:
			mi.mesh = nueva
			mi.set_meta(META, true)
			n += 1
	return n


## La malla partida de `origen` (de la caché si ya se hizo), o `origen` tal cual si no hay nada que partir.
static func malla_de(origen: Mesh, anillo: float = ANILLO_CUELLO) -> Mesh:
	var clave: String = origen.resource_path
	if clave != "" and _hechas.has(clave):
		return _hechas[clave] as Mesh
	var m: Mesh = malla(origen, anillo)
	if clave != "":
		_hechas[clave] = m
	return m


static func _nombre(origen: Mesh, s: int) -> String:
	var nombre: String = (origen as ArrayMesh).surface_get_name(s) if origen is ArrayMesh else ""
	var mat: Material = origen.surface_get_material(s)
	return mat.resource_name if nombre == "" and mat != null else nombre


## Una copia de `origen` con `piel` partida por `anillo`: las demás superficies igual y en el mismo orden, y `piel_cabeza` al final, con una
## copia del material de `piel` que se llama como ella. Devuelve `origen` si no tiene `piel`, si ya tiene `piel_cabeza` o si el corte deja un
## lado vacío.
static func malla(origen: Mesh, anillo: float = ANILLO_CUELLO) -> Mesh:
	var cual: int = -1
	var cuerpo: int = -1
	for s in origen.get_surface_count():
		var nombre: String = _nombre(origen, s)
		if nombre == ZONA:
			return origen
		if nombre == DE:
			cual = s
		elif nombre == DE_PIERNAS:
			cuerpo = s
	if cual < 0:
		return origen
	if cuerpo < 0:
		cuerpo = cual      # un cuerpo con toda la piel en una superficie: las piernas salen de la misma
	var a: Array = origen.surface_get_arrays(cual)
	if a[Mesh.ARRAY_INDEX] == null or origen.surface_get_arrays(cuerpo)[Mesh.ARRAY_INDEX] == null:
		return origen
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var abajo := PackedInt32Array()
	var arriba := PackedInt32Array()
	for t in range(0, ind.size() - 2, 3):
		var c: Vector3 = (pos[ind[t]] + pos[ind[t + 1]] + pos[ind[t + 2]]) / 3.0
		if c.y >= anillo:
			arriba.append_array(ind.slice(t, t + 3))
		else:
			abajo.append_array(ind.slice(t, t + 3))
	if abajo.is_empty() or arriba.is_empty():
		return origen
	# Las piernas, por alturas, de la superficie que las lleva (en ella, `piel_cuerpo`: `piel` es solo cabeza, cuello y manos).
	var ac: Array = a if cuerpo == cual else origen.surface_get_arrays(cuerpo)
	var posc: PackedVector3Array = ac[Mesh.ARRAY_VERTEX]
	var indc: PackedInt32Array = abajo if cuerpo == cual else (ac[Mesh.ARRAY_INDEX] as PackedInt32Array)
	var resto := PackedInt32Array()
	var piernas: Array = []
	# Una pasada por zona, con la lista en una variable con tipo: un PackedInt32Array sacado de un Array es una COPIA, y lo añadido se pierde.
	for k in ZONAS_PIERNA.size() + 1:
		var lista := PackedInt32Array()
		for t in range(0, indc.size() - 2, 3):
			var c: Vector3 = (posc[indc[t]] + posc[indc[t + 1]] + posc[indc[t + 2]]) / 3.0
			var zona: int = -1
			if absf(c.x) < PIERNAS_X:
				for z in ZONAS_PIERNA.size():
					if c.y >= float(ZONAS_PIERNA[z][1]) and c.y < float(ZONAS_PIERNA[z][2]):
						zona = z
						break
			if zona == (k if k < ZONAS_PIERNA.size() else -1):
				lista.append_array(indc.slice(t, t + 3))
		if k < ZONAS_PIERNA.size():
			piernas.append(lista)
		else:
			resto = lista
	if resto.is_empty():      # no debería: el torso se queda siempre
		resto = indc
		for k in piernas.size():
			piernas[k] = PackedInt32Array()
	if cuerpo == cual:
		abajo = resto
	var res := ArrayMesh.new()
	for s in origen.get_surface_count():
		var formato: int = (origen as ArrayMesh).surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if origen is ArrayMesh else 0
		var matrices: Array = origen.surface_get_arrays(s)
		if s == cual:
			matrices = _trozo(a, abajo)
		elif s == cuerpo:
			matrices = _trozo(ac, resto)
		res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, matrices, [], {}, formato)
		res.surface_set_name(s, _nombre(origen, s))
		res.surface_set_material(s, _material(origen, s) if s == cual or s == cuerpo else origen.surface_get_material(s))
	# Las zonas nuevas, cada una con una copia del material de su superficie que se llama como ella. La cabeza, la última (como desde el 1/1/2027).
	var zonas: Array = []
	for k in ZONAS_PIERNA.size():
		zonas.append([String(ZONAS_PIERNA[k][0]), piernas[k], ac, cuerpo])
	zonas.append([ZONA, arriba, a, cual])
	for z in zonas:
		if (z[1] as PackedInt32Array).is_empty():
			continue
		var de: int = int(z[3])
		var f: int = (origen as ArrayMesh).surface_get_format(de) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if origen is ArrayMesh else 0
		res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _trozo(z[2], z[1]), [], {}, f)
		var ultima: int = res.get_surface_count() - 1
		res.surface_set_name(ultima, String(z[0]))
		var mat: Material = _material(origen, de)
		if mat != null:
			mat = mat.duplicate()
			mat.resource_name = String(z[0])
		res.surface_set_material(ultima, mat)
	return res


## El material de la piel de una vecina: el de `origen`, con TEXTURA_VECINA si es el cuerpo de la jugadora.
static func _material(origen: Mesh, s: int) -> Material:
	var mat: Material = origen.surface_get_material(s)
	if not (mat is BaseMaterial3D) or not origen.resource_path.contains("jugadora_intermedia") or not ResourceLoader.exists(TEXTURA_VECINA):
		return mat
	var nombre: String = mat.resource_name
	mat = mat.duplicate()
	mat.resource_name = nombre
	(mat as BaseMaterial3D).albedo_texture = load(TEXTURA_VECINA) as Texture2D
	return mat


## Las matrices de una superficie con solo los triángulos de `indices` y solo los vértices que usan.
static func _trozo(a: Array, indices: PackedInt32Array) -> Array:
	var cuantos: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var nuevo := PackedInt32Array()
	nuevo.resize(cuantos)
	nuevo.fill(-1)
	var viejos := PackedInt32Array()
	var ind := PackedInt32Array()
	ind.resize(indices.size())
	for i in indices.size():
		var v: int = indices[i]
		if nuevo[v] < 0:
			nuevo[v] = viejos.size()
			viejos.append(v)
		ind[i] = nuevo[v]
	var res: Array = []
	res.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var por_v: int = (a[k] as Variant).size() / cuantos      # 1 (posición, normal, UV), 4 (tangente, huesos, pesos) u 8
		var de: Variant = a[k]
		var a_: Variant = de.duplicate()
		a_.resize(viejos.size() * por_v)
		for i in viejos.size():
			for j in por_v:
				a_[i * por_v + j] = de[viejos[i] * por_v + j]
		res[k] = a_
	res[Mesh.ARRAY_INDEX] = ind
	return res
