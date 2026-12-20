extends MeshInstance3D
const SH = preload("res://presentacion/elementos/gas_campo.gdshader")
const Calidad = preload("res://nucleo/calidad_elementos.gd")
const Norn = preload("res://presentacion/elementos/norn/materiales.gd")
var campo: RefCounted
var textura: ImageTexture3D
var material: ShaderMaterial
var ultima_version: int = -1
var bytes_subidos: int = 0
var subidas: int = 0
var escala_densidad: float = 2.0
var seguir_calidad: bool = false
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
	if Norn.activo(): material=Norn.gas()
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actualizar(0.0)


func actualizar(dt: float) -> void:
	if seguir_calidad and material != null: material.set_shader_parameter("muestras",int(Calidad.valores().gas_muestras))
	if is_inside_tree() and material != null:
		var camara: Camera3D = get_viewport().get_camera_3d()
		if camara != null: material.set_shader_parameter("ortografica",camara.projection==Camera3D.PROJECTION_ORTHOGONAL)
	reloj += dt
	desde += dt
	if campo.version != ultima_version:
		var actual: PackedFloat32Array = campo.concentracion
		if anterior.size() != actual.size(): anterior = actual.duplicate()
		# Si llega otro cambio antes del fin de la transición, conservar lo
		# que se veía, en vez de saltar de nuevo al estado viejo completo.
		var factor: float = clampf(desde / 0.1, 0, 1)
		# 20/12 (rendimiento): mismos bytes que antes, pero con índices corridos en vez de campo.indice(Vector3i) por celda
		# (el orden z, y, x del bucle ES el orden del índice) y arrays locales.
		var ant: PackedFloat32Array = anterior
		if textura != null:
			var ult: PackedFloat32Array = _ultima
			for i in range(ant.size()): ant[i] = lerpf(ant[i], ult[i], factor)
			anterior = ant
		imagenes.clear()
		var tx: int = campo.tam.x
		var ty: int = campo.tam.y
		var i: int = 0
		for z in range(campo.tam.z):
			var bytes := PackedByteArray()
			bytes.resize(tx * ty * 2)
			var j: int = 0
			for n in range(tx * ty):
				# La escala visual no elimina el inventario al cuantizarlo.
				bytes[j] = int(clampf(ant[i] / escala_densidad, 0, 1) * 255.0)
				bytes[j + 1] = int(clampf(actual[i] / escala_densidad, 0, 1) * 255.0)
				i += 1
				j += 2
			imagenes.append(Image.create_from_data(tx, ty, false, Image.FORMAT_RG8, bytes))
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
