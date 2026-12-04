extends "res://presentacion/vfx/toy/humo_regla.gd"
## Adaptador visual por herencia: modifica solo el material de este emisor,
## conservando la integración de partículas y la caché oficial intactas.
static var _shader_contacto: Shader


func preparar_contacto(factor: float, usar: bool) -> void:
	var m: ShaderMaterial = HumoRegla.material_de(materia).duplicate() as ShaderMaterial
	if usar:
		if _shader_contacto == null:
			_shader_contacto = Shader.new()
			var codigo: String = m.shader.code.replace("void fragment() {", "#include \"res://laboratorios/agua_vapor_completo/contacto.gdshaderinc\"\nvoid fragment() {")
			var fin: int = codigo.rfind("}")
			_shader_contacto.code = codigo.substr(0, fin) + "ALPHA *= contacto_suave(SCREEN_UV, VERTEX.z, INV_PROJECTION_MATRIX);\n" + codigo.substr(fin)
		m.shader = _shader_contacto
		m.set_shader_parameter("suavidad_contacto", 0.4)
	m.set_shader_parameter("opacidad", float(m.get_shader_parameter("opacidad")) * factor)
	_mi.material_override = m
