extends RefCounted
## 13/12/2026 (Pablo, revisión de reactivos, `l_raiz`: «Mejoraría el asset. También le daría una identidad tipo raíz de Giamonios (con savia carmesí)»).
## Viste una raíz como RAÍZ DE GIAMONIOS: vetas de savia carmesí que laten a lo largo de la madera (el mismo sombreador de las raíces del rostro de Giamonios,
## `savia_venas.gdshader`, como `material_overlay`), y un charquito de savia líquida al pie, con una luz roja muy suave.
## Sin `class_name` (se precarga): `const RaizGiamonios = preload("res://presentacion/raiz_giamonios.gd")`.
##   RaizGiamonios.vestir(nodo_de_la_raiz, alto_en_u)

const SAVIA := preload("res://laboratorios/identidad_cueva/savia_venas.gdshader")
const CARMESI := Color(0.86, 0.07, 0.13)          ## la savia de la vena y del tintero (objetos/vena_savia_3d.gd)
const CARMESI_CLARO := Color(1.0, 0.36, 0.30)


## El overlay de vetas (uno por raíz: cada una late a su aire no hace falta; comparten material).
static func material_vetas() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SAVIA
	m.set_shader_parameter("savia", CARMESI)
	m.set_shader_parameter("oro", CARMESI_CLARO)
	m.set_shader_parameter("fuerza", 2.2)
	m.set_shader_parameter("escala", 5.5)
	m.set_shader_parameter("grosor", 0.075)
	m.set_shader_parameter("latido", 0.45)
	m.set_shader_parameter("latido_minimo", 0.55)
	return m


## La savia del charco: el mismo líquido del tintero (savia_liquida.gdshader), con poca luz propia.
static func _mat_charco(radio: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://presentacion/savia_liquida.gdshader")
	m.set_shader_parameter("lleno", 1.0)
	m.set_shader_parameter("brillo", 0.12)
	m.set_shader_parameter("escala", 4.0)
	m.set_shader_parameter("radio", radio)
	return m


## `raiz`: el nodo del modelo ya colocado. `alto`: lo que mide de alto en u (para repartir las gotas). Añade los adornos como hijos de `raiz`
## (con su escala: se pasan las medidas en u del mundo y aquí se deshace la escala del nodo).
static func vestir(raiz: Node3D, alto: float = 1.0) -> void:
	if raiz == null:
		return
	var vetas: ShaderMaterial = material_vetas()
	for m in raiz.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_overlay = vetas
	var adorno := Node3D.new()
	adorno.name = "savia_giamonios"
	raiz.add_child(adorno)
	var k: float = 1.0 / maxf(absf(raiz.scale.x), 0.001)
	adorno.scale = Vector3.ONE * k
	# El charquito al pie, hacia la cámara (sur), medio metido bajo las raíces (rezuma de ellas), y una salpicadura.
	for d in [[Vector3(0.1, 0.02, 0.36), 0.15], [Vector3(0.25, 0.02, 0.44), 0.09], [Vector3(-0.3, 0.02, 0.36), 0.05]]:
		var charco := MeshInstance3D.new()
		var disco := CylinderMesh.new()
		disco.top_radius = float(d[1])
		disco.bottom_radius = float(d[1])
		disco.height = 0.02
		disco.radial_segments = 20
		charco.mesh = disco
		charco.material_override = _mat_charco(float(d[1]))
		charco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		charco.position = d[0]
		adorno.add_child(charco)
	var luz := OmniLight3D.new()
	luz.name = "LuzSavia"
	luz.light_color = Color(0.95, 0.18, 0.16)
	luz.light_energy = 0.25
	luz.omni_range = 2.2
	luz.shadow_enabled = false
	luz.light_specular = 0.0
	luz.position = Vector3(0.0, alto * 0.6, 0.5)
	adorno.add_child(luz)
