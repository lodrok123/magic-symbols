extends MeshInstance3D
const SH = preload("res://laboratorios/agua_vapor_completo/gas_campo.gdshader")
var campo: RefCounted
var textura: ImageTexture3D
var material: ShaderMaterial
var ultima_version: int = -1
var bytes_subidos: int = 0
var subidas: int = 0
var desde: float = 0.0
var reloj: float = 0.0
var anterior := PackedFloat32Array()
var imagenes: Array[Image] = []


func enlazar(dato: RefCounted) -> void:
	campo = dato
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE
	mesh = cubo
	scale = Vector3(campo.tam) * campo.lado
	position = campo.origen + scale * 0.5
	material = ShaderMaterial.new()
	material.shader = SH
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actualizar(0.0)


func actualizar(dt: float) -> void:
	reloj += dt
	desde += dt
	if campo.version != ultima_version:
		var actual: PackedFloat32Array = campo.concentracion
		if anterior.size() != actual.size(): anterior = actual.duplicate()
		# Si llega otro cambio antes del fin de la transición, conservar lo
		# que se veía, en vez de saltar de nuevo al estado viejo completo.
		var factor: float = clampf(desde / 0.1, 0, 1)
		if textura != null:
			for i in range(anterior.size()): anterior[i] = lerpf(anterior[i], _ultima[i], factor)
		imagenes.clear()
		for z in range(campo.tam.z):
			var bytes := PackedByteArray()
			bytes.resize(campo.tam.x * campo.tam.y * 2)
			for y in range(campo.tam.y):
				for x in range(campo.tam.x):
					var i: int = campo.indice(Vector3i(x, y, z))
					var j: int = (y * campo.tam.x + x) * 2
					# La escala visual no elimina el inventario al cuantizarlo.
					bytes[j] = int(clampf(anterior[i] / 2.0, 0, 1) * 255.0)
					bytes[j + 1] = int(clampf(actual[i] / 2.0, 0, 1) * 255.0)
			imagenes.append(Image.create_from_data(campo.tam.x, campo.tam.y, false, Image.FORMAT_RG8, bytes))
		if textura == null:
			textura = ImageTexture3D.new()
			textura.create(Image.FORMAT_RG8, campo.tam.x, campo.tam.y, campo.tam.z, false, imagenes)
		else:
			textura.update(imagenes)
		_ultima = actual.duplicate()
		ultima_version = campo.version
		desde = 0.0
		subidas += 1
		bytes_subidos += actual.size() * 2
	material.set_shader_parameter("densidad", textura)
	material.set_shader_parameter("mezcla", clampf(desde / 0.1, 0, 1))
	material.set_shader_parameter("reloj", reloj)


var _ultima := PackedFloat32Array()
