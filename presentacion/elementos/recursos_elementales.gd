extends RefCounted
## Materiales completos compartidos por el laboratorio y el juego. Los
## shaders por sí solos no incluyen las texturas que necesita el material.
const Paleta = preload("res://presentacion/vfx/toy/agua_paleta.gd")
const LIQUIDO = preload("res://presentacion/elementos/liquido_volumen.gdshader")
const VAPOR = preload("res://presentacion/elementos/vapor_suave.gdshader")
const CAUSTICAS = preload("res://assets/vfx/lelu_noise/T_Noise_Wf4.png")
const FLUJO = preload("res://assets/vfx/lelu_noise/T_Noise_W5i.png")
const HOJA = preload("res://art/fx/vapor.png")

static func liquido(shader: Shader = LIQUIDO) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader=shader
	for nombre in Paleta.uniforms(): m.set_shader_parameter(nombre,Paleta.uniforms()[nombre])
	m.set_shader_parameter("causticas",CAUSTICAS)
	m.set_shader_parameter("flujo",FLUJO)
	m.set_shader_parameter("suavidad_contacto",0.25)
	return m

static func vapor(hoja: Texture2D = HOJA, opacidad: float = 0.65, contacto: bool = true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader=VAPOR
	m.set_shader_parameter("hoja",hoja)
	m.set_shader_parameter("opacidad",opacidad)
	m.set_shader_parameter("suavidad_contacto",0.4 if contacto else 0.0)
	return m
