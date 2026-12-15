extends SkeletonModifier3D

## Corrige solo la excursión horizontal del andar de la jugadora al leer.
## Conserva el plano de flexión y la orientación del tobillo del clip.
## La pelvis, el torso, las manos y el desplazamiento físico quedan intactos.
## 15/12/2026 (Pablo: «revisaría el paso lateral, las piernas están muy arqueadas»): de lado el pie abría el 94 % de la zancada frontal y además cada
## pierna se separaba un 14 % de su largo, y quedaba una V invertida. Ahora el paso lateral es más corto y casi sin separación extra: resbala algo más,
## pero se lee como un paso. `static var` para afinarlas en vivo.
static var ZANCADA_LATERAL: float = 0.6       ## parte de la zancada frontal que se lleva de lado (antes 0,94)
static var SEPARA_LATERAL: float = 0.05       ## separación extra de cada pierna en el paso lateral, en largos de pierna (antes 0,14)
static var GIRO_PIE_LATERAL: float = 14.0     ## grados que cada pie abre la punta hacia fuera en el paso lateral puro (0 = como el clip)
var _cuerpo: Node3D
var _arbol: ArbolAnimPj
var _muslos: Array[int] = []
var _pies: Array[int] = []
var _puntas: Array[int] = []
var _meta := Vector3.BACK
var _rumbo := Vector3.BACK
var _locales: Array[Vector3] = [Vector3.INF, Vector3.INF]

func preparar(cuerpo: Node3D, arbol: ArbolAnimPj, sk: Skeleton3D) -> bool:
	_cuerpo = cuerpo
	_arbol = arbol
	for lado in ["Left", "Right"]:
		var pre: String = "mixamorig_" + lado
		_muslos.append(sk.find_bone(pre + "UpLeg"))
		_pies.append(sk.find_bone(pre + "Foot"))
		_puntas.append(sk.find_bone(pre + "ToeBase"))
	if -1 in _muslos or -1 in _pies or -1 in _puntas:
		return false
	sk.add_child(self)
	return true

func orientar(movimiento: Vector3) -> void:
	var local := _cuerpo.global_basis.orthonormalized().inverse() * movimiento
	local.y = 0.0
	if local.length_squared() > 0.000001:
		_meta = local.normalized()

func apoyo(lado: int) -> Vector3:
	var p := _locales[lado - 1]
	if p == Vector3.INF or _arbol.mascara_libro == 0:
		return Vector3.INF
	return _cuerpo.to_global(p)

func _process_modification_with_delta(delta: float) -> void:
	if _arbol.mascara_libro == 0 or _arbol.estado_real() != "andar":
		_meta = Vector3.BACK
		_rumbo = Vector3.BACK
		_locales[0] = Vector3.INF
		_locales[1] = Vector3.INF
		return
	# El frente del modelo es +Z. Un cambio de sentido puede pasar por paso
	# corto, sin obligar a girar una pierna 180 grados en un solo fotograma.
	_rumbo = _rumbo.move_toward(_meta, 12.0 * delta)
	var sk := get_skeleton()
	var a_local := _cuerpo.global_transform.affine_inverse() * sk.global_transform
	for i in 2:
		if not _rumbo.is_equal_approx(Vector3.BACK):
			_orientar_pierna(sk, i, a_local)
		_locales[i] = a_local * sk.get_bone_global_pose(_puntas[i]).origin

func _orientar_pierna(sk: Skeleton3D, i: int, a_local: Transform3D) -> void:
	var muslo := _muslos[i]
	var pie := _pies[i]
	var inicial := sk.get_bone_global_pose(muslo)
	var tobillo := sk.get_bone_global_pose(pie)
	var tramo := tobillo.origin - inicial.origin
	var local := a_local.basis * tramo
	var cadera := a_local * inicial.origin
	var sentido := signf(cadera.x)
	var avance := cadera.z + local.z
	var lateral := absf(_rumbo.x)
	# Dejar sitio al pie que pasa por dentro en los pasos laterales.
	local.x += _rumbo.x * avance * ZANCADA_LATERAL + sentido * lateral * local.length() * SEPARA_LATERAL
	if sentido != 0.0:
		local.x = sentido * maxf(absf(cadera.x) * 0.30, sentido * (cadera.x + local.x)) - cadera.x
	local.z += avance * (_rumbo.z - 1.0)
	# Con un paso lateral más corto, rotar la pierna rígida enterraría la
	# puntera. Resolver los dos segmentos sin cambiar su longitud ni escalar.
	var rodilla := sk.get_bone_parent(pie)
	var inicial_rodilla := sk.get_bone_global_pose(rodilla)
	var femur := inicial_rodilla.origin - inicial.origin
	var canilla := tobillo.origin - inicial_rodilla.origin
	var largo := femur.length() + canilla.length()
	var alcance := largo * a_local.basis.y.length()
	var horizontal := Vector2(local.x, local.z).limit_length(sqrt(maxf(0.0, alcance * alcance - local.y * local.y)))
	local.x = horizontal.x
	local.z = horizontal.y
	var meta := a_local.basis.inverse() * local
	var distancia := clampf(meta.length(), absf(femur.length() - canilla.length()) + 0.0001, largo - 0.0001)
	var eje := meta.normalized()
	var polo := femur.slide(tramo.normalized())
	if polo.length_squared() < 0.000001:
		polo = a_local.basis.inverse() * Vector3.BACK
	var normal := (Quaternion(tramo.normalized(), eje) * polo).slide(eje).normalized()
	var proyeccion := (distancia * distancia + femur.length_squared() - canilla.length_squared()) / (2.0 * distancia)
	var altura := sqrt(maxf(0.0, femur.length_squared() - proyeccion * proyeccion))
	var hacia_rodilla := eje * proyeccion + normal * altura
	var giro := Quaternion(femur.normalized(), hacia_rodilla.normalized())
	var padre := sk.get_bone_global_pose(sk.get_bone_parent(muslo)).basis.orthonormalized()
	sk.set_bone_pose_rotation(muslo, (padre.inverse() * Basis(giro) * inicial.basis.orthonormalized()).get_rotation_quaternion())
	var r := Quaternion((giro * canilla).normalized(), (eje * distancia - hacia_rodilla).normalized())
	var tibia := Basis(r * giro) * inicial_rodilla.basis.orthonormalized()
	var arriba := sk.get_bone_global_pose(muslo).basis.orthonormalized()
	sk.set_bone_pose_rotation(rodilla, (arriba.inverse() * tibia).get_rotation_quaternion())
	# 15/12 (Pablo: «gira hacia fuera del cuerpo ligeramente los pies en el paso lateral»): cada pie abre la punta hacia su lado, tanto más cuanto más de lado va.
	var vertical := (a_local.basis.inverse() * Vector3.UP).normalized()
	var abre := Basis(vertical, sentido * lateral * deg_to_rad(GIRO_PIE_LATERAL))
	sk.set_bone_pose_rotation(pie, (tibia.inverse() * abre * tobillo.basis.orthonormalized()).get_rotation_quaternion())
