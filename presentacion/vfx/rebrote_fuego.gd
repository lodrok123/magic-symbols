extends Node3D
## Una tanda por casilla apagada para poder cancelarla si vuelve a arder.
const CARBON := preload("res://presentacion/vfx/shaders/carbon_humedo.gdshader")
const BROTE := preload("res://presentacion/vfx/shaders/rebrote.gdshader")
const RUIDO := preload("res://assets/vfx/lelu_noise/T_PerlinNoise_Tiled.png")
const INICIO := 13.7
const DURACION := 14.0
const GRUPOS_POR_PASO := 24
var edad := 0.0
var zonas: Array
var indice := 0
var grupo := 0
var datos := PackedFloat32Array()
var rng := RandomNumberGenerator.new()
var suelo := ShaderMaterial.new()
var hojas := ShaderMaterial.new()
var hierba: MultiMeshInstance3D

func montar(marcas: Array) -> void:
	zonas = marcas
	global_position = zonas[0][0] + Vector3.UP*0.035
	rng.seed = hash(global_position)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	mm.mesh = plano
	mm.instance_count = zonas.size()
	for i in zonas.size():
		var p := to_local(zonas[i][0] + Vector3.UP*0.035)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*zonas[i][1]),p))
		mm.set_instance_custom_data(i,Color(p.length()*0.079,2.13+0.24*sin(i),0,0))
	suelo.shader = CARBON
	suelo.render_priority = 1
	suelo.set_shader_parameter("ruido",RUIDO)
	suelo.set_shader_parameter("contacto",global_position)
	_lote(mm,suelo)

func _lote(mm: MultiMesh, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var lote := MultiMeshInstance3D.new()
	lote.multimesh = mm
	lote.material_override = mat
	lote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lote.extra_cull_margin = 0.55
	add_child(lote)
	return lote

func _sembrar() -> void:
	var libres := GRUPOS_POR_PASO
	while libres > 0 and indice < zonas.size():
		var radio: float = zonas[indice][1]*0.43
		if grupo >= int(76.0*radio*radio):
			indice += 1
			grupo = 0
			continue
		var ang := rng.randf()*TAU
		var r := sqrt(rng.randf())
		var sitio: Vector3 = to_local(zonas[indice][0])+Vector3(cos(ang),0,sin(ang))*r*radio
		var vigor := rng.randf_range(0.125,0.29)*(0.86+0.14*cos(3.0*sitio.z+sitio.x))
		for i in rng.randi_range(4,8):
			var pie := sitio + Vector3(rng.randf_range(-0.096,0.096),0.012,rng.randf_range(-0.096,0.096))
			datos.append_array(PackedFloat32Array([1,0,0,pie.x,0,1,0,pie.y,0,0,1,pie.z,rng.randf(),rng.randf(),vigor*rng.randf_range(0.57,1.21),0.09-0.11*r]))
		grupo += 1
		libres -= 1
	if indice == zonas.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = datos.size() >> 4
		mm.buffer = datos
		datos.clear()
		hojas.shader = BROTE
		hierba = _lote(mm,hojas)
		hierba.hide()

func _process(delta: float) -> void:
	edad += delta
	if edad >= INICIO + DURACION + 1.5:
		queue_free()
		return
	if edad < 10.0 + delta:
		suelo.set_shader_parameter("transcurrido",minf(edad,10.0))
	if edad > 8.0 and hierba == null:
		_sembrar()
	suelo.set_shader_parameter("primavera", clampf((edad - 1.6) / 24.0, 0.0, 1.0))
	suelo.set_shader_parameter("retirada", smoothstep(20.0, 28.0, edad))
	if hierba != null:
		hierba.show()
		hojas.set_shader_parameter("primavera", clampf((edad - 7.5) / 15.0, 0.0, 1.0))
		hojas.set_shader_parameter("relevo", 1.0 - smoothstep(15.0, 26.0, edad))
