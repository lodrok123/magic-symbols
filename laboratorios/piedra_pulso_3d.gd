extends MeshInstance3D
## Pieza de piedra maciza. Coordenadas del perímetro en el grabado de la reliquia.
## Frente local +Z, eje largo +Y. El canto y los dos biseles tienen geometría propia.
const BORDE := [
	Vector2(.12,.106),Vector2(.16,.079),Vector2(.176,.05),Vector2(.26,.024),
	Vector2(.37,.021),Vector2(.43,.029),Vector2(.58,.019),Vector2(.66,.013),
	Vector2(.69,.065),Vector2(.736,.091),Vector2(.729,.124),Vector2(.759,.158),
	Vector2(.838,.167),Vector2(.869,.211),Vector2(.867,.38),Vector2(.878,.422),
	Vector2(.868,.474),Vector2(.881,.578),Vector2(.875,.719),Vector2(.886,.75),
	Vector2(.868,.795),Vector2(.875,.902),Vector2(.847,.971),Vector2(.796,.987),
	Vector2(.58,.987),Vector2(.52,.979),Vector2(.35,.99),Vector2(.197,.976),
	Vector2(.169,.949),Vector2(.129,.931),Vector2(.126,.875),Vector2(.14,.832),
	Vector2(.124,.78),Vector2(.13,.695),Vector2(.15,.64),Vector2(.13,.581),
	Vector2(.139,.437),Vector2(.125,.387),Vector2(.13,.285),Vector2(.14,.216),
	Vector2(.124,.186)]
const RELACION := 0.73
const TUMBAR := -PI/2
var largo: float
var dentro: Vector3
var arriba: Vector3
var giro_inicial: float
var giro_final: float
var material: ShaderMaterial
var polvo: MultiMeshInstance3D
var ceniza: ShaderMaterial

func preparar(s: CeremoniaCofre3D, tex: Texture2D, guia: PackedVector2Array) -> void:
	name = "LosaDePulso"
	mesh = _tallar()
	material = ShaderMaterial.new()
	material.shader = preload("res://laboratorios/piedra_pulso.gdshader")
	material.set_shader_parameter("piedra",tex)
	material.set_shader_parameter("guia",guia)
	material_override = material
	var caja := s.ctrl._caja()
	var ejes := s.ctrl.global_basis
	var ancho := caja.size.x * ejes.x.length()
	var fondo := caja.size.z * ejes.z.length()
	largo = minf(0.98, minf(ancho*0.68, fondo*0.70/0.57))
	dentro = s.ctrl.to_global(caja.get_center())
	arriba = s._alto
	var hacia := s._pj.global_position - arriba if is_instance_valid(s._pj) else s._cam.global_basis.z
	hacia.y = 0.0
	giro_final = atan2(hacia.x,hacia.z)
	# Empezar con el eje largo paralelo al ancho interior, independientemente del mapa.
	var eje := ejes.x.normalized()
	if eje.dot(hacia) < -0.01:
		eje = -eje
	giro_inicial = atan2(eje.x,eje.z)
	if absf(ejes.x.normalized().dot(hacia.normalized())) < 0.1 and sin(giro_inicial-giro_final)<0:
		giro_inicial += PI
	posar(0,0,0)
	if not s.efectos_reducidos:
		_preparar_polvo()

func posar(altura: float, giro: float, brillo: float) -> void:
	var y := lerp_angle(giro_inicial,giro_final,giro)
	var x := lerpf(TUMBAR,0.0,giro)
	var orientacion := Basis(Vector3.UP,y) * Basis(Vector3.RIGHT,x)
	global_transform = Transform3D(orientacion.scaled(Vector3.ONE*largo),dentro.lerp(arriba,altura))
	material.set_shader_parameter("brillo",brillo)

static func _punto(uv: Vector2, perfil: Vector2) -> Vector3:
	return Vector3((uv.x-.5)*RELACION*perfil.x,(.5-uv.y)*perfil.x,perfil.y)

static func _vertice(st: SurfaceTool, uv: Vector2, perfil: Vector2, cara: float) -> void:
	st.set_uv(uv)
	st.set_color(Color(cara,0,0))
	st.add_vertex(_punto(uv,perfil))

static func _tallar() -> ArrayMesh:
	# Los perfiles indican la escala del contorno y su profundidad respecto al centro.
	var perfiles := [Vector2(.943,.066),Vector2(1,.039),Vector2(.994,-.043),Vector2(.942,-.066)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in BORDE.size():
		var a: Vector2 = BORDE[i]
		var b: Vector2 = BORDE[(i+1)%BORDE.size()]
		for p in [Vector2(.5,.5),a,b]:
			_vertice(st,p,perfiles[0],1.0)
		for p in [Vector2(.5,.5),b,a]:
			_vertice(st,p,perfiles[3],0.7)
		for j in 3:
			var cara := 0.35 if j == 1 else 0.0
			var base: Vector2 = perfiles[j]
			var fin: Vector2 = perfiles[j+1]
			_vertice(st,a,base,cara)
			_vertice(st,a,fin,cara)
			_vertice(st,b,fin,cara)
			_vertice(st,a,base,cara)
			_vertice(st,b,fin,cara)
			_vertice(st,b,base,cara)
	st.generate_normals()
	return st.commit()

const DURACION_ROTURA := 1.40

func _preparar_polvo() -> void:
	var granos := MultiMesh.new()
	granos.transform_format = MultiMesh.TRANSFORM_3D
	granos.use_colors = true
	granos.use_custom_data = true
	granos.mesh = QuadMesh.new()
	granos.instance_count = 3400
	polvo = MultiMeshInstance3D.new()
	polvo.multimesh = granos
	polvo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	polvo.extra_cull_margin = 1.5
	ceniza = ShaderMaterial.new()
	ceniza.shader = preload("res://laboratorios/polvo_pulso.gdshader")
	polvo.material_override = ceniza
	polvo.hide()
	add_child(polvo)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3847
	var contorno := PackedVector2Array(BORDE)
	for i in granos.instance_count:
		var uv := Vector2.ZERO
		while not Geometry2D.is_point_in_polygon(uv,contorno):
			uv = Vector2(rng.randf_range(0.12,0.89),rng.randf())
		var p := _punto(uv,Vector2(1,rng.randf_range(-0.035,0.08)))
		var frente := 0.5-p.y-0.36*p.x+0.035*sin(24.0*p.x+9.0*p.y)
		var nace := DURACION_ROTURA*inverse_lerp(-0.26,1.26,frente+rng.randf_range(-0.05,0.05))
		var datos := Color(nace,rng.randf_range(0.42,0.86),rng.randf_range(-0.42,0.52),rng.randf_range(-0.22,0.52))
		granos.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		granos.set_instance_custom_data(i,datos)
		var tono := Color("82634b").lerp(Color("efd498"),rng.randf())
		granos.set_instance_color(i,Color("fff0bc") if i%12==0 else tono)

func deshacer(segundos: float) -> void:
	material.set_shader_parameter("desgaste",clampf(segundos/DURACION_ROTURA,0.0,1.0))
	if polvo != null:
		polvo.visible = segundos > 0.0
		ceniza.set_shader_parameter("segundos",segundos)

