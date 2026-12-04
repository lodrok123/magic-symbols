extends RefCounted
## Adaptación experimental aislada. F8 solo cambia presentación, nunca guardado.
const Datos = preload("res://presentacion/elementos/norn/parametros.gd")
const LIQUIDO = preload("res://presentacion/elementos/norn/liquido.gdshader")
const SOLIDO = preload("res://presentacion/elementos/norn/solido.gdshader")
const GAS = preload("res://presentacion/elementos/norn/gas.gdshader")
const FUEGO = preload("res://presentacion/elementos/norn/fuego.gdshader")
const IMPACTO = preload("res://presentacion/elementos/norn/impacto.gdshader")
static var texturas: Dictionary = {}
static var forzado: int = -1
const ENLACES: Dictionary = {
 "somero":"_ShallowColor","hondo":"_DeepColor","borde":"_FresnelColor","espuma":"_FoamColor",
 "alfa_somero":"_ShallowAlpha","alfa_hondo":"_DeepAlpha","alfa_borde":"_FresnelAlphaStrength","alfa_global":"_WaterAlpha",
 "frecuencia_a":"_WaveScaleA","frecuencia_b":"_WaveScaleB","velocidad_a":"_WaveSpeedA","velocidad_b":"_WaveSpeedB",
 "fuerza_normal":"_WaveNormalStrength","escala_mundial":"_VolumeWaveWorldScale","nitidez":"_TriplanarSharpness",
 "distancia_profundidad":"_DepthFadeDistance","ruido_profundidad":"_DepthNoiseStrength","potencia_borde":"_FresnelPower",
 "suavidad":"_Smoothness","distancia_espuma":"_FoamDistance","fuerza_espuma":"_FoamStrength","alfa_espuma":"_FoamAlphaBoost"}

static func activo() -> bool:
	return forzado==1 if forzado>=0 else OS.get_cmdline_user_args().has("norn")

static func liquido(tipo: String = "agua") -> ShaderMaterial:
	var id: String = {"agua":"M_ElementWater_Handwritten","baba":"M_ElementSticky_Projectile","veneno":"M_ElementPoison_Projectile"}.get(tipo,"M_ElementWater_Handwritten")
	var datos: Dictionary = Datos.MATERIALES[id]
	var mat := ShaderMaterial.new()
	mat.shader=LIQUIDO
	for uniforme in ENLACES:
		var clave: String = ENLACES[uniforme]
		if datos.numeros.has(clave): mat.set_shader_parameter(uniforme,float(datos.numeros[clave]))
		elif datos.colores.has(clave):
			var c: Array = datos.colores[clave]
			mat.set_shader_parameter(uniforme,Vector2(c[0],c[1]) if uniforme in ["velocidad_a","velocidad_b"] else Color(c[0],c[1],c[2],c[3]))
	return mat

static func solido(residuo: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=SOLIDO
	mat.set_shader_parameter("residuo",residuo)
	return mat

static func fuego() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=FUEGO
	return mat

static func gas(toxico: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=GAS
	mat.set_shader_parameter("fraccion_toxica",1.0 if toxico else 0.0)
	return mat

static func impacto(tipo: String = "salpicadura") -> ShaderMaterial:
	var archivo: String = {"salpicadura":"splat02_flat_3x3.png","nube_particulas":"cloud_2x2_hardshadow.png","gota":"drop_trsp.png","burbuja":"bubble_soap.png"}.get(tipo,"splat02_flat_3x3.png")
	if not texturas.has(archivo):
		# Referencia local excluida de importación/exportación. La prueba no altera
		# el original ni exige reimportar las bibliotecas de arte del proyecto.
		var ruta: String = "res://referencias/norn_elementales/originales/Assets/ThirdParty/Epic Toon FX/Textures/"+archivo
		var imagen: Image = Image.load_from_file(ruta)
		if imagen==null: return null
		texturas[archivo]=ImageTexture.create_from_image(imagen)
	var mat := ShaderMaterial.new()
	mat.shader=IMPACTO
	mat.set_shader_parameter("imagen",texturas[archivo])
	mat.set_shader_parameter("cuadricula",Vector2(3,3) if tipo=="salpicadura" else (Vector2(2,2) if tipo=="nube_particulas" else Vector2.ONE))
	mat.set_shader_parameter("suavidad_contacto",0.25)
	return mat
