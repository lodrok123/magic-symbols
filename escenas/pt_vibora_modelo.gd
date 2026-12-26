extends Node3D
## 25/12/2026 · EL MODELO DE LA VÍBORA (arte/modelos/vibora/vibora.glb) puesto sobre líneas o en sus posturas. Solo dibujo: el ciclo, los golpes y las partes
## siguen en `pt_vibora_provisional.gd`. Sin `class_name`: se usa con `preload`.
##
## Todo está en coordenadas de la víbora (el nodo que lo contiene): el esqueleto no tiene transformaciones propias.
## Huesos: `Cabeza` y `Col_00`…`Col_19` son hermanos, hijos de `Raiz`. `Col_i` mira con su Y a la cola; `Cabeza` mira con su Y al morro; Z = lomo en los dos.
## Las posturas se leen de las animaciones al arrancar (primera clave): si se reemplaza el .glb con los mismos nombres, valen las nuevas.

const ESCENA: PackedScene = preload("res://arte/modelos/vibora/vibora.glb")

const N_COL: int = 20
const MORRO: float = 0.80                  ## u de la nuca (origen de `Cabeza`) al morro
const CENTRO_CABEZA: float = 0.28          ## u de la nuca al centro de la cabeza (donde va su diana)
const ALTO_EJE: float = 0.18               ## u del suelo al eje de la columna
const GRADOS_MANDIBULA: float = 40.0
const GRADOS_COLMILLOS: float = -82.0
const PASO_DENSO: float = 0.04             ## u: remuestreo de las líneas antes de suavizarlas
const VENTANA_SUAVE: int = 4               ## muestras a cada lado de la media móvil (dos pasadas)

var materiales: Array[StandardMaterial3D] = []          ## los de esta víbora (duplicados): Piel, Piezas, Ojos y Cuerno
var origenes := PackedVector3Array()       ## origen de cada `Col_i` y, al final, la punta de la cola
var nuca: Vector3 = Vector3.ZERO
var frente: Vector3 = Vector3(0, 0, 1)     ## hacia dónde apunta el morro

var _esqueleto: Skeleton3D
var _malla: MeshInstance3D
var _raiz: int = -1
var _cabeza: int = -1
var _col: Array[int] = []
var _mandibula: int = -1
var _colmillos: Array[int] = []
var _largos: Array[float] = []             ## largo de cada `Col_i`, del reposo
var _posturas: Dictionary = {}             ## nombre de animación -> {hueso: [posición, giro, escala]}
var _material_cuerno: StandardMaterial3D = null


func _init() -> void:
	name = "Modelo"
	var inst: Node3D = ESCENA.instantiate() as Node3D
	add_child(inst)
	_esqueleto = inst.find_children("*", "Skeleton3D", true, false)[0]
	_malla = inst.find_children("*", "MeshInstance3D", true, false)[0]
	_malla.extra_cull_margin = 4.0                     # los huesos la sacan lejos de su caja de reposo
	_raiz = _esqueleto.find_bone("Raiz")
	_cabeza = _esqueleto.find_bone("Cabeza")
	for i in range(N_COL):
		_col.append(_esqueleto.find_bone("Col_%02d" % i))
	_mandibula = _esqueleto.find_bone("Mandibula")
	_colmillos = [_esqueleto.find_bone("Colmillo_D"), _esqueleto.find_bone("Colmillo_I")]
	for i in range(N_COL - 1):
		_largos.append(_esqueleto.get_bone_global_rest(_col[i]).origin.distance_to(_esqueleto.get_bone_global_rest(_col[i + 1]).origin))
	_largos.append(_largos[N_COL - 2])
	for s in range(_malla.mesh.get_surface_count()):
		var m: StandardMaterial3D = (_malla.mesh.surface_get_material(s) as StandardMaterial3D).duplicate() as StandardMaterial3D
		_malla.set_surface_override_material(s, m)
		materiales.append(m)
		if m.resource_name == "Cuerno" or _malla.mesh.surface_get_name(s) == "Cuerno":
			_material_cuerno = m
	_leer_posturas(inst)


func _leer_posturas(inst: Node) -> void:
	var ap: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
	for nombre in ap.get_animation_list():
		var a: Animation = ap.get_animation(nombre)
		var pose: Dictionary = {}
		for i in range(_esqueleto.get_bone_count()):
			var r: Transform3D = _esqueleto.get_bone_rest(i)
			pose[i] = [r.origin, r.basis.get_rotation_quaternion(), r.basis.get_scale()]
		for pista in range(a.get_track_count()):
			var hueso: int = _esqueleto.find_bone(String(a.track_get_path(pista).get_concatenated_subnames()))
			if hueso < 0 or a.track_get_key_count(pista) == 0:
				continue
			var k: int = {Animation.TYPE_POSITION_3D: 0, Animation.TYPE_ROTATION_3D: 1, Animation.TYPE_SCALE_3D: 2}.get(a.track_get_type(pista), -1)
			if k >= 0:
				pose[hueso][k] = a.track_get_key_value(pista, 0)
		_posturas[String(nombre)] = pose
	ap.get_parent().remove_child(ap)
	ap.free()


func _aplicar(pose: Dictionary) -> void:
	for i in pose:
		_esqueleto.set_bone_pose_position(i, pose[i][0])
		_esqueleto.set_bone_pose_rotation(i, pose[i][1])
		_esqueleto.set_bone_pose_scale(i, pose[i][2])


## La postura `nombre` tal cual, entera movida `desplazamiento`.
func poner_postura(nombre: String, desplazamiento: Vector3 = Vector3.ZERO) -> void:
	_aplicar(_posturas.get(nombre, _posturas.get("reposo", {})))
	_esqueleto.set_bone_pose_position(_raiz, _esqueleto.get_bone_pose_position(_raiz) + desplazamiento)
	origenes.clear()
	for i in range(N_COL):
		origenes.append(_esqueleto.get_bone_global_pose(_col[i]).origin)
	var ultimo: Transform3D = _esqueleto.get_bone_global_pose(_col[N_COL - 1])
	origenes.append(ultimo.origin + ultimo.basis.y * _largos[N_COL - 1])
	var c: Transform3D = _esqueleto.get_bone_global_pose(_cabeza)
	nuca = c.origin
	frente = c.basis.y.normalized()


## Lo que ocupa en planta una postura sin la cabeza: [centro (x, 0, z), radio desde el centro hasta el eje más lejano].
func planta_de(nombre: String) -> Array:
	poner_postura(nombre)
	var minimo := Vector2(INF, INF)
	var maximo := Vector2(-INF, -INF)
	for p in origenes:
		minimo = minimo.min(Vector2(p.x, p.z))
		maximo = maximo.max(Vector2(p.x, p.z))
	var centro: Vector2 = (minimo + maximo) * 0.5
	var radio: float = 0.0
	for p in origenes:
		radio = maxf(radio, centro.distance_to(Vector2(p.x, p.z)))
	return [Vector3(centro.x, 0.0, centro.y), radio]


## Tiende el cuerpo sobre `puntos` (el primero es la nuca; de ahí hacia la cola). Si la línea se queda corta, sigue por su último tramo.
## `mira` = hacia dónde apunta el morro; `boca` 0..1 abre la mandíbula; `colmillos` 0..1 los despliega.
func poner_en_linea(puntos: PackedVector3Array, mira: Vector3, boca: float = 0.0, colmillos: float = 0.0) -> void:
	if puntos.size() < 2:
		return
	_aplicar(_posturas.get("reposo", {}))
	var r: Transform3D = _esqueleto.get_bone_rest(_raiz)
	_esqueleto.set_bone_pose_position(_raiz, r.origin)
	_esqueleto.set_bone_pose_rotation(_raiz, r.basis.get_rotation_quaternion())
	_esqueleto.set_bone_pose_scale(_raiz, Vector3.ONE)
	var a_local: Transform3D = r.affine_inverse()

	origenes = _repartir(_suavizar(_densificar(puntos)))
	nuca = origenes[0]
	frente = mira.normalized()

	var z := Vector3.ZERO
	var t_antes := Vector3.ZERO
	for i in range(N_COL):
		var t: Vector3 = (origenes[i + 1] - origenes[i]).normalized()
		if i == 0:
			z = _lomo(t, -frente)
		else:
			z = Quaternion(t_antes, t) * z                 # el lomo se transporta de hueso en hueso: no se retuerce
			var arriba: Vector3 = Vector3.UP - t * t.y
			if arriba.length() > 0.7 and z.dot(arriba) > 0.0:
				z = z.lerp(arriba.normalized(), 0.25)
			z = (z - t * z.dot(t)).normalized()
		t_antes = t
		_esqueleto.set_bone_pose(_col[i], a_local * Transform3D(Basis(t.cross(z), t, z), origenes[i]))
	var zc: Vector3 = _lomo(frente, Vector3.BACK)
	_esqueleto.set_bone_pose(_cabeza, a_local * Transform3D(Basis(frente.cross(zc), frente, zc), nuca))

	_girar(_mandibula, GRADOS_MANDIBULA * clampf(boca, 0.0, 1.0))
	for h in _colmillos:
		_girar(h, GRADOS_COLMILLOS * clampf(colmillos, 0.0, 1.0))


## El lomo (Z) de un hueso que va hacia `t`: la vertical; si va casi vertical, `si_no`.
func _lomo(t: Vector3, si_no: Vector3) -> Vector3:
	var z: Vector3 = Vector3.UP - t * t.y
	if z.length() < 0.15:
		z = si_no - t * si_no.dot(t)
	return z.normalized()


func _girar(hueso: int, grados: float) -> void:
	var reposo: Quaternion = _esqueleto.get_bone_rest(hueso).basis.get_rotation_quaternion()
	_esqueleto.set_bone_pose_rotation(hueso, reposo * Quaternion(Vector3.RIGHT, deg_to_rad(grados)))


## Capa encima de la piel (el incandescente de cuando arde); null la quita.
func poner_capa(m: Material) -> void:
	if _malla.material_overlay != m:
		_malla.material_overlay = m


## Grados que está abierta la mandíbula ahora mismo.
func apertura() -> float:
	var reposo: Quaternion = _esqueleto.get_bone_rest(_mandibula).basis.get_rotation_quaternion()
	return rad_to_deg(reposo.angle_to(_esqueleto.get_bone_pose_rotation(_mandibula)))


func morro() -> Vector3:
	return nuca + frente * MORRO


func centro_cabeza() -> Vector3:
	return nuca + frente * CENTRO_CABEZA


## El punto del cuerpo a `s` u del centro de la cabeza, siguiendo la columna (se queda 0,1 u antes de la punta de la cola).
func punto_del_cuerpo(s: float) -> Vector3:
	var linea := PackedVector3Array([centro_cabeza()])
	linea.append_array(origenes)
	var total: float = 0.0
	for i in range(1, linea.size()):
		total += linea[i - 1].distance_to(linea[i])
	var queda: float = minf(s, total - 0.1)
	for i in range(1, linea.size()):
		var tramo: float = linea[i - 1].distance_to(linea[i])
		if queda <= tramo:
			return linea[i - 1].lerp(linea[i], queda / maxf(tramo, 0.001))
		queda -= tramo
	return linea[linea.size() - 1]


static func _densificar(puntos: PackedVector3Array) -> PackedVector3Array:
	var res := PackedVector3Array([puntos[0]])
	for i in range(1, puntos.size()):
		var n: int = maxi(1, ceili(puntos[i - 1].distance_to(puntos[i]) / PASO_DENSO))
		for k in range(1, n + 1):
			res.append(puntos[i - 1].lerp(puntos[i], float(k) / float(n)))
	return res


## Media móvil con la ventana simétrica (los extremos no se mueven): quita las esquinas sin pasarse de la línea.
static func _suavizar(puntos: PackedVector3Array) -> PackedVector3Array:
	var res: PackedVector3Array = puntos
	for _pasada in range(2):
		var nueva := res.duplicate()
		for i in range(1, res.size() - 1):
			var v: int = mini(VENTANA_SUAVE, mini(i, res.size() - 1 - i))
			var suma := Vector3.ZERO
			for k in range(i - v, i + v + 1):
				suma += res[k]
			nueva[i] = suma / float(2 * v + 1)
		res = nueva
	return res


## Los orígenes de la columna y la punta de la cola sobre la línea, cada uno a la distancia de su hueso.
func _repartir(linea: PackedVector3Array) -> PackedVector3Array:
	var res := PackedVector3Array([linea[0]])
	var j: int = 0
	var p: Vector3 = linea[0]
	var sigue: Vector3 = (linea[linea.size() - 1] - linea[linea.size() - 2]).normalized()
	for largo in _largos:
		var queda: float = largo
		while j < linea.size() - 1 and p.distance_to(linea[j + 1]) <= queda:
			queda -= p.distance_to(linea[j + 1])
			p = linea[j + 1]
			j += 1
		p = p.move_toward(linea[j + 1], queda) if j < linea.size() - 1 else p + sigue * queda
		res.append(p)
	return res


## El cuerno solo (su superficie), con la base centrada en el origen y el morro hacia +Z, y el material de esta víbora. No se deforma: se escala entero.
func malla_cuerno() -> MeshInstance3D:
	var mesh: ArrayMesh = _malla.mesh as ArrayMesh
	var superficie: int = materiales.find(_material_cuerno)
	var datos: Array = mesh.surface_get_arrays(superficie)
	var v: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var bajo: float = INF
	var alto: float = -INF
	for p in v:
		bajo = minf(bajo, p.y)
		alto = maxf(alto, p.y)
	var base := Vector3.ZERO
	var n: int = 0
	for p in v:
		if p.y < bajo + (alto - bajo) * 0.15:
			base += p
			n += 1
	base /= float(maxi(n, 1))
	base.y = bajo
	for i in range(v.size()):
		v[i] -= base
	datos[Mesh.ARRAY_VERTEX] = v
	datos[Mesh.ARRAY_BONES] = null
	datos[Mesh.ARRAY_WEIGHTS] = null
	var nueva := ArrayMesh.new()
	nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	nueva.surface_set_material(0, _material_cuerno)
	var mi := MeshInstance3D.new()
	mi.name = "Cuerno"
	mi.mesh = nueva
	mi.set_meta("alto", alto - bajo)
	return mi
