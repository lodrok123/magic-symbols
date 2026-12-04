@tool
extends Node3D
## Variante de color de una seta Meshy: misma malla, textura recoloreada (1/12/2026).
## Las texturas salen de una copia recoloreada de arte/meshy/piezas/*_0.jpg; el original no se toca.
## Con `emision`, usa un sombreador propio: la textura de emisión del StandardMaterial3D no se aplicaba
## en Compatibility (toda la malla salía blanca).

const CODIGO: String = """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D emision_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 color_emision : source_color = vec4(1.0, 0.75, 0.3, 1.0);
uniform float energia = 1.5;
void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb;
	ROUGHNESS = 0.8;
	EMISSION = texture(emision_tex, UV).rgb * color_emision.rgb * energia;
}
"""
static var _sombreador: Shader

@export var albedo: Texture2D
@export var emision: Texture2D
@export var energia_emision: float = 1.5

func _ready() -> void:
	_aplicar(self)

func _aplicar(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if emision != null:
			if _sombreador == null:
				_sombreador = Shader.new()
				_sombreador.code = CODIGO
			var sm := ShaderMaterial.new()
			sm.shader = _sombreador
			sm.set_shader_parameter("albedo_tex", albedo)
			sm.set_shader_parameter("emision_tex", emision)
			sm.set_shader_parameter("energia", energia_emision)
			mi.material_override = sm
		else:
			var base: Material = mi.get_active_material(0)
			var m: StandardMaterial3D = (base.duplicate() as StandardMaterial3D) if base is StandardMaterial3D else StandardMaterial3D.new()
			if albedo != null:
				m.albedo_texture = albedo
			mi.material_override = m
	for h in n.get_children():
		_aplicar(h)
