extends MeshInstance3D
const Materiales = preload("res://presentacion/elementos/norn/materiales.gd")
var edad: float = 0.0
var duracion: float = 0.65
var fotogramas: int = 9
func preparar(tipo: String = "salpicadura", color: Color = Color.WHITE) -> void:
	var plano := QuadMesh.new()
	plano.size=Vector2(1.2,1.2)
	mesh=plano
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: ShaderMaterial = Materiales.impacto(tipo)
	if material==null: queue_free();return
	material.set_shader_parameter("tinte",color)
	material_override=material
	fotogramas=9 if tipo=="salpicadura" else (4 if tipo=="nube_particulas" else 1)
func _process(dt: float) -> void:
	edad+=dt
	if material_override is ShaderMaterial:
		material_override.set_shader_parameter("fotograma",mini(fotogramas-1,int(edad/duracion*fotogramas)))
	if edad>=duracion: queue_free()
