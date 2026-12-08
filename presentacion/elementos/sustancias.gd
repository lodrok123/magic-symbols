class_name Sustancias
extends RefCounted
## Fábrica de materiales de «sustancia» (8/12/2026, decisión de Pablo): un único shader (`sustancia.gdshader`) con los valores de cada materia.
## Hoy solo la RESINA; baba, aceite, barro y escombro seguirán el mismo patrón: una función estática que llama a `_material` con sus colores.
const SHADER = preload("res://presentacion/elementos/sustancia.gdshader")


## Material de la resina: ámbar translúcido con burbujas. `fundido` (0..1) se anima con `poner_fundido`.
static func resina() -> ShaderMaterial:
	return _material({
		"color_base": Color(0.851, 0.467, 0.169),     # #D9772B, el de objetos.tsv
		"color_nucleo": Color(0.45, 0.13, 0.04),
		"color_borde": Color(1.0, 0.58, 0.24),
		"color_burbuja": Color(1.0, 0.66, 0.34),
		"color_emision": Color(1.0, 0.36, 0.06),
	})


## Sube o baja el fundido (0 sólida, 1 fundida) de un material de sustancia.
static func poner_fundido(m: Material, k: float) -> void:
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("fundido", clampf(k, 0.0, 1.0))


static func _material(valores: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	for nombre in valores:
		m.set_shader_parameter(nombre, valores[nombre])
	return m
