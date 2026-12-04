extends RefCounted
const SH = preload("res://presentacion/elementos/humo_contacto.gdshader")
const Calidad = preload("res://nucleo/calidad_elementos.gd")

static func preparar(original: ShaderMaterial, factor: float = 0.65, contacto: bool = true) -> ShaderMaterial:
	var m := original.duplicate() as ShaderMaterial
	if contacto:
		m.shader=SH
		m.set_shader_parameter("suavidad_contacto",0.4)
	m.set_shader_parameter("opacidad",float(original.get_shader_parameter("opacidad"))*factor)
	return m
