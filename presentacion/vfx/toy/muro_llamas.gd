extends RefCounted

## Una sola malla cerrada compartida. Cada instancia conserva su fase al alargar
## el muro desde el centro. Los ejes locales son ancho, alto y profundidad.
## false recupera el sombreado V3 al construir el siguiente muro.
static var pintado: bool = true
static var _molde: CylinderMesh

static func montar(padre: Node3D, a: float, alto: float, b: float) -> void:
	if _molde == null:
		_molde = CylinderMesh.new()
		_molde.top_radius = 1.0
		_molde.bottom_radius = 1.0
		_molde.height = 1.0
		_molde.radial_segments = 12
		_molde.rings = 31

	var nx := 2 * clampi(roundi(a / 0.85), 1, 23) + 1
	## El área lógica y la huella de las ascuas conservan el fondo del hechizo.
	var fondo := b * 0.60 if pintado else b
	var nz := 2 * clampi(floori(fondo / 0.55), 0, 3) + 1
	var dx := 2.0 * a / nx
	var dz := 2.0 * fondo / nz
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.use_custom_data = true
	lote.mesh = _molde
	lote.instance_count = nx * nz * 3 + nx
	var k := 0
	for fila in nz:
		var j := fila - (nz >> 1)
		for columna in nx:
			var i := columna - (nx >> 1)
			var borde := absf(float(i)) / (0.5 * nx)
			var pico := 0.24 + 0.085 * cos(i * 2.7 + j)
			for capa in 3:
				# Cresta central y dos frentes bajos desfasados, visibles por ambas caras.
				var lado := float(capa - 1)
				var fase := fposmod(2.31 * i + 4.77 * j + 1.93 * capa, TAU)
				var x := dx * (i + (0.22 * lado + 0.09 * sin(fase)) * (1.0 - borde))
				var z := dz * (j + 0.31 * lado + 0.115 * cos(fase))
				var h := pico if capa == 1 else 0.17 + 0.10 * sin(fase * 2.0)
				var rx := dx * (0.88 if capa == 1 else 0.72)
				var rz := dz * (0.49 if capa == 1 else 0.23)
				var escala := Vector3(rx, alto * h, rz)
				lote.set_instance_transform(k, Transform3D(Basis.from_scale(escala), Vector3(x, 0, z)))
				## Fase, posición longitudinal normalizada, capa y altura relativa.
				lote.set_instance_custom_data(k, Color(fase / TAU, 0.5 + 0.5 * x / a, absf(lado), h))
				k += 1
				# Un fragmento por columna central, en el mismo lote que las llamas.
				if capa == 1 and j == 0:
					lote.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(rx, alto, rz)), Vector3(x, 0, z)))
					lote.set_instance_custom_data(k, Color(fposmod(fase / TAU + 0.031, 1.0), 0.5 + 0.5 * x / a, 2.0, h))
					k += 1
	var margen := Vector3(a + dx, alto * 3.4, b + dz)
	lote.custom_aabb = AABB(Vector3(-margen.x, -0.05, -margen.z), Vector3(2 * margen.x, margen.y + 0.1, 2 * margen.z))
	var fuego := MultiMeshInstance3D.new()
	fuego.name = "Llamas3D"
	fuego.multimesh = lote
	fuego.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://presentacion/vfx/toy/muro_llamas.gdshader") if pintado else preload("res://presentacion/vfx/toy/muro_llamas_toon.gdshader")
	material.set_shader_parameter("columnas", float(nx))
	if pintado:
		material.set_shader_parameter("ruido_a", preload("res://assets/vfx/lelu_noise/T_PerlinNoise_Tiled.png"))
		material.set_shader_parameter("ruido_fino", preload("res://assets/vfx/lelu_noise/T_Noise1_tiled.png"))
	fuego.material_override = material
	padre.add_child(fuego)
	if pintado:
		_ascuas(padre, a, b)
		_cortina(padre, a, alto, fondo, material)

static func _ascuas(padre: Node3D, a: float, b: float) -> void:
	var suelo := MeshInstance3D.new()
	suelo.name = "Ascuas"
	var plano := PlaneMesh.new()
	plano.size = Vector2(2.0*a + 1.0, 2.0*b + 1.05)
	plano.subdivide_width = clampi(ceili(a * 38.0), 16, 192)
	plano.subdivide_depth = clampi(ceili(b * 44.0), 14, 64)
	suelo.mesh = plano
	suelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://presentacion/vfx/toy/muro_ascuas.gdshader")
	mat.set_shader_parameter("radio", Vector2(a,b))
	mat.render_priority = -3
	suelo.material_override = mat
	padre.add_child(suelo)

## Volumen cerrado. La misma función de altura deforma frente, dorso y cubierta.
static func _cortina(padre: Node3D, a: float, alto: float, b: float, fuente: ShaderMaterial) -> void:
	var cuerpo := MeshInstance3D.new()
	cuerpo.name = "Cortina"
	var caja := BoxMesh.new()
	caja.size = Vector3(2*a, alto, 2*b)
	caja.subdivide_width = clampi(ceili(42*a), 32, 240)
	caja.subdivide_height = 22
	caja.subdivide_depth = clampi(ceili(16*b), 6, 32)
	cuerpo.mesh = caja
	cuerpo.custom_aabb = AABB(Vector3(-a-0.4, -0.1, -3*b), Vector3(2*a+0.8, 3.8*alto+0.2, 6*b))
	cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://presentacion/vfx/toy/muro_cortina.gdshader")
	mat.set_shader_parameter("medidas", Vector3(a, alto, b))
	for textura in ["ruido_a", "ruido_fino"]:
		mat.set_shader_parameter(textura, fuente.get_shader_parameter(textura))
	mat.render_priority = -1
	cuerpo.material_override = mat
	padre.add_child(cuerpo)



