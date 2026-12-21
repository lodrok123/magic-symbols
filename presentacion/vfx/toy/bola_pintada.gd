extends RefCounted

# Escala local en radios. El proyectil mira a -Z y la cola crece hacia +Z.
static var esfera: SphereMesh
static var filamentos: MultiMesh

static func montar(padre: Node3D, radio: float, vertical: float) -> void:
	if esfera == null:
		esfera = SphereMesh.new()
		esfera.radius = 1.0
		esfera.height = 2.0
		esfera.radial_segments = 32
		esfera.rings = 18
		var tubo := CylinderMesh.new()
		tubo.height = 1.0
		tubo.top_radius = 1.0
		tubo.bottom_radius = 1.0
		tubo.radial_segments = 9
		tubo.rings = 35
		filamentos = MultiMesh.new()
		filamentos.transform_format = MultiMesh.TRANSFORM_3D
		filamentos.use_custom_data = true
		filamentos.mesh = tubo
		filamentos.instance_count = 7
		for i in 6:
			filamentos.set_instance_transform(i, Transform3D.IDENTITY)
			filamentos.set_instance_custom_data(i, Color(float(i)/6.0, fposmod(i*0.618,1.0), 1.0 if i%2 == 0 else 0.0, 1.0))
		filamentos.custom_aabb = AABB(Vector3(-4,-4,-2), Vector3(8,8,14))
		# La séptima malla une las lenguas al núcleo cuando se estiran.
		filamentos.set_instance_transform(6, Transform3D.IDENTITY)
		filamentos.set_instance_custom_data(6, Color(0,0,0,0))
	var nucleo := MeshInstance3D.new()
	nucleo.name = "Llama"
	nucleo.mesh = esfera
	var manto := MultiMeshInstance3D.new()
	manto.name = "Envoltura"
	manto.multimesh = filamentos
	for parte: GeometryInstance3D in [nucleo, manto]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://presentacion/vfx/toy/bola_pintada.gdshader")
		mat.set_shader_parameter("lengua", parte == manto)
		mat.set_shader_parameter("cometa", 0.0)
		mat.set_shader_parameter("ruido", preload("res://assets/vfx/lelu_noise/T_PerlinNoise_Tiled.png"))
		mat.set_shader_parameter("fibra", preload("res://assets/vfx/lelu_noise/T_Noise1_tiled.png"))
		mat.render_priority = 1 if parte == manto else 0
		parte.material_override = mat
		parte.scale = Vector3(radio, radio*vertical, radio)
		parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(parte)
