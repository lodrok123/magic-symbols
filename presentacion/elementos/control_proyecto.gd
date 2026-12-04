extends RefCounted
## Materiales del banco controlado: recursos propios, sin leer el paquete Norn.
const Recursos = preload("res://presentacion/elementos/recursos_elementales.gd")
const LIQUIDO = preload("res://presentacion/elementos/norn/liquido.gdshader")
const SOLIDO = preload("res://presentacion/elementos/norn/solido.gdshader")
const GAS = preload("res://presentacion/elementos/norn/gas.gdshader")
const HOJA = preload("res://presentacion/elementos/norn/impacto.gdshader")
static var shaders: Dictionary = {}

static func expandir(ruta: String) -> String:
	var resultado: String = ""
	for linea in FileAccess.get_file_as_string(ruta).split("\n"):
		if linea.strip_edges().begins_with("#include "):
			var referencia: String = linea.get_slice('"',1)
			var destino: String = referencia if referencia.begins_with("res://") else ruta.get_base_dir().path_join(referencia)
			resultado+=expandir(destino)+"\n"
		else: resultado+=linea+"\n"
	return resultado

static func congelar(material: ShaderMaterial) -> ShaderMaterial:
	var clave: String = material.shader.resource_path
	if not shaders.has(clave):
		var codigo: String = expandir(clave).replace("TIME","reloj_controlado")
		# En QuadMesh no hay INSTANCE_CUSTOM de partículas: mismo cuadro en A/B.
		codigo=codigo.replace("floor(fract(INSTANCE_CUSTOM.z) * 24.0)","8.0")
		codigo=codigo.replace("shader_type spatial;","shader_type spatial;\nuniform float reloj_controlado = 1.25;")
		var shader := Shader.new()
		shader.code=codigo
		shaders[clave]=shader
	var copia: ShaderMaterial = material.duplicate() as ShaderMaterial
	copia.shader=shaders[clave]
	copia.set_shader_parameter("reloj_controlado",1.25)
	return copia

static func liquido(base: Material) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=LIQUIDO
	if base is ShaderMaterial:
		mat.set_shader_parameter("somero",base.get_shader_parameter("tono_b"))
		mat.set_shader_parameter("hondo",base.get_shader_parameter("tono_a"))
		mat.set_shader_parameter("borde",base.get_shader_parameter("tinte_fresnel"))
		mat.set_shader_parameter("espuma",base.get_shader_parameter("tono_c"))
	else:
		mat.set_shader_parameter("somero",base.albedo_color)
		mat.set_shader_parameter("hondo",base.albedo_color.darkened(.2))
		mat.set_shader_parameter("borde",base.albedo_color.lightened(.1))
		mat.set_shader_parameter("alfa_somero",1.0)
		mat.set_shader_parameter("alfa_hondo",1.0)
		mat.set_shader_parameter("fuerza_espuma",0.0)
	return congelar(mat)

static func solido(color: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=SOLIDO
	mat.set_shader_parameter("residuo",true)
	mat.set_shader_parameter("seco",color)
	return mat

static func gas() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=GAS
	# Mismo color, extinción y muestras que el gas volumétrico propio.
	mat.set_shader_parameter("vapor",Color(.73,.85,.9))
	mat.set_shader_parameter("extincion",6.0)
	mat.set_shader_parameter("muestras",16)
	mat.set_shader_parameter("reloj",1.25)
	return mat

static func hoja() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=HOJA
	mat.set_shader_parameter("imagen",Recursos.HOJA)
	mat.set_shader_parameter("cuadricula",Vector2(6,4))
	mat.set_shader_parameter("fotograma",8)
	mat.set_shader_parameter("suavidad_contacto",0.4)
	return mat
