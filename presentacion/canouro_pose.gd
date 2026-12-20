extends SkeletonModifier3D
## Capa local sobre los clips Wolf. Los giros son aditivos, se resuelven después de la marcha.
var marcha: MarchaCuadrupedo3D
var prepara := 0.0
var agotado := 0.0
var vuelo := 0.0
var alerta := 0.0
var _respira := 0.0
var _h := {}

func montar(m: MarchaCuadrupedo3D) -> void:
	marcha = m
	var sk := m.get_parent() as Skeleton3D
	for id in ["Neck1","Neck2","Head","Tail1","Tail3","Tail6","Ear1.L","Ear1.R","Ear2.L","Ear2.R"]:
		var i := sk.find_bone(id)
		if i >= 0:
			_h[id] = i
	sk.add_child(self)

func _giro(id: String, eje: Vector3, grados: float) -> void:
	if _h.has(id):
		marcha._girar(_h[id],Quaternion(eje,deg_to_rad(grados)))

func _process_modification() -> void:
	if not is_instance_valid(marcha) or not marcha._listo:
		return
	_respira += get_process_delta_time()*(3.25 + 2.3*agotado)
	var aire := sin(_respira)
	var descenso := 5.0*prepara+5.0*agotado-5.0*alerta+aire*1.6-vuelo*7.0
	_giro("Neck1",marcha._lat,descenso*0.46)
	_giro("Neck2",marcha._lat,descenso*0.38)
	_giro("Head",marcha._lat,descenso*0.16-4.0*prepara)
	for lado in ["L","R"]:
		var signo := 1.0 if lado == "L" else -1.0
		_giro("Ear1."+lado,marcha._lat,-19.0*prepara-12.0*agotado-14.0*vuelo)
		_giro("Ear2."+lado,marcha._fw,signo*(4.0*aire+7.0*alerta))
	for k in 3:
		var id: String = ["Tail1","Tail3","Tail6"][k]
		_giro(id,Vector3.UP,sin(_respira*0.8-0.64*k)*(5.0+2.0*k)*(1.0-prepara))
		_giro(id,marcha._lat,3.8*alerta-6.0*agotado+4.0*vuelo)
	marcha._llevar_ataduras()
