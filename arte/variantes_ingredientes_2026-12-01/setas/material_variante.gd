extends Node3D
## Propuesta aislada: misma geometría/UV y normales; sustituye solo material.
@export var textura: String = ""
@export var rugosidad: float = 0.3
@export var grietas_electricas: bool = false
@export var resonancia: bool = false
@export var esporas: bool = false
@export var esporas_luminosas: bool = false

func _ready() -> void:
	if textura.is_empty():
		return
	var tex: Texture2D
	if ResourceLoader.exists(textura):
		tex = load(textura) as Texture2D
	else:
		# Antes de abrir el editor, la PNG nueva aún no está importada. La
		# lectura absoluta sirve a la captura; tras importar usa Texture2D.
		var img := Image.new()
		if img.load(ProjectSettings.globalize_path(textura)) != OK:
			push_error("No se pudo leer textura variante: " + textura)
			return
		tex = ImageTexture.create_from_image(img)
	for mi in find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var previo: Material = mi.get_active_material(i)
			var mat: StandardMaterial3D = previo.duplicate() as StandardMaterial3D if previo is StandardMaterial3D else StandardMaterial3D.new()
			mat.albedo_color = Color.WHITE
			mat.albedo_texture = tex
			mat.roughness = rugosidad
			mat.metallic = 0.0
			mat.normal_scale = 0.4
			mi.set_surface_override_material(i,mat)
			if grietas_electricas or resonancia or esporas:
				var luz := ShaderMaterial.new()
				luz.shader = load("res://arte/variantes_ingredientes_2026-12-01/setas/variante_luminosa.gdshader")
				luz.set_shader_parameter("textura_color",tex)
				luz.set_shader_parameter("textura_normal",mat.normal_texture)
				luz.set_shader_parameter("tiene_normal",mat.normal_texture != null)
				luz.set_shader_parameter("rugosidad",rugosidad)
				luz.set_shader_parameter("luz_tipo",1 if grietas_electricas else (2 if resonancia else 0))
				luz.set_shader_parameter("esporas_blancas",esporas)
				if resonancia:
					luz.set_shader_parameter("centros",_centros_cap(mi.mesh))
				mi.set_surface_override_material(i,luz)
	if esporas or esporas_luminosas:
		_poner_esporas()

func _poner_esporas() -> void:
	# Muestra estática para revisar identidad: no simula la reacción del juego.
	var puntos: Array[Vector3] = []
	var caja: AABB
	var primera: bool = true
	for mi in find_children("*","MeshInstance3D",true,false):
		var tf: Transform3D = global_transform.affine_inverse() * mi.global_transform
		var b: AABB = tf * mi.get_aabb()
		caja = b if primera else caja.merge(b)
		primera = false
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for k in range(0,vs.size(),maxi(1,vs.size()/180)):
				var p: Vector3 = tf * vs[k]
				if p.y > caja.position.y + caja.size.y * 0.5 and (tf.basis * ns[k]).normalized().y > 0.5:
					puntos.append(p)
	if puntos.is_empty(): return
	var cantidad: int = 7 if esporas_luminosas else 28
	for i in cantidad:
		var mi := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = caja.size.y * (0.025 if esporas_luminosas else 0.014)
		esfera.height = esfera.radius * 2.0
		esfera.radial_segments = 8
		esfera.rings = 4
		mi.mesh = esfera
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.15,0.85,1.0) if esporas_luminosas else Color(0.97,0.96,0.88)
		m.roughness = 0.22
		if esporas_luminosas:
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 0.6
		mi.material_override = m
		add_child(mi)
		var p: Vector3 = puntos[(i * 13) % puntos.size()]
		p.y += caja.size.y * (0.10 + float(i%4)*0.035) if esporas_luminosas else -caja.size.y*(0.04+float(i%6)*0.018)
		p.x += sin(float(i)*2.4)*caja.size.x*0.08
		if not esporas_luminosas: p.z += caja.size.z*0.09
		mi.position = p
	if not esporas_luminosas:
		var alto: Vector3 = puntos[0]
		for p in puntos:
			if p.y>alto.y:alto=p
		for i in 3:
			var nube := MeshInstance3D.new()
			var esfera := SphereMesh.new()
			esfera.radius = caja.size.y*0.075
			esfera.height = esfera.radius*1.6
			nube.mesh = esfera
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.94,0.96,1.0,0.22)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			nube.material_override = m
			nube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(nube)
			nube.position = alto+Vector3((i-1)*caja.size.x*0.095,-caja.size.y*0.15,caja.size.z*0.3)

func _centros_cap(malla: Mesh) -> PackedVector4Array:
	# Las islas UV no conservan círculos continuos. Se identifican las copas por
	# color de la textura original y conectividad geométrica para proyectar los
	# anillos en 3D, sin dibujar otra imagen ni cambiar un vértice.
	var original: Texture2D = load("res://arte/meshy/piezas/setas_rojas_0.jpg") as Texture2D
	var img: Image = original.get_image()
	if img.is_compressed():img.decompress()
	var posiciones: Dictionary = {}
	var vecinos: Dictionary = {}
	for s in malla.get_surface_count():
		var a: Array = malla.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var inds: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var claves: Dictionary = {}
		for i in vs.size():
			var c: Color = img.get_pixel(clampi(int(uv[i].x*img.get_width()),0,img.get_width()-1),clampi(int(uv[i].y*img.get_height()),0,img.get_height()-1))
			if c.r>0.35 and c.r>c.g*1.25 and c.r>c.b*1.25 and ns[i].y>0.2:
				var k: Vector3 = vs[i].snapped(Vector3.ONE*0.0001)
				claves[i]=k
				posiciones[k]=vs[i]
				if not vecinos.has(k): vecinos[k]=[]
		for t in range(0,inds.size(),3):
			for j in 3:
				var i1: int = inds[t+j]
				var i2: int = inds[t+(j+1)%3]
				if claves.has(i1) and claves.has(i2):
					vecinos[claves[i1]].append(claves[i2])
					vecinos[claves[i2]].append(claves[i1])
	var vistos: Dictionary = {}
	var grupos: Array = []
	for k in posiciones:
		if vistos.has(k):continue
		var cola: Array = [k]
		vistos[k]=true
		var grupo: Array = []
		while not cola.is_empty():
			var actual: Vector3 = cola.pop_back()
			grupo.append(posiciones[actual])
			for v in vecinos[actual]:
				if not vistos.has(v):
					vistos[v]=true
					cola.append(v)
		if grupo.size()>8: grupos.append(grupo)
	grupos.sort_custom(func(a: Array,b: Array)->bool:return a.size()>b.size())
	var centros := PackedVector4Array()
	for i in 8:
		if i>=grupos.size(): centros.append(Vector4.ZERO);continue
		var caja := AABB(grupos[i][0],Vector3.ZERO)
		for p in grupos[i]: caja=caja.expand(p)
		var centro: Vector3 = caja.get_center()
		centros.append(Vector4(centro.x,centro.y,centro.z,maxf(caja.size.x,caja.size.z)*0.5))
	print("Copas para anillos: ",mini(grupos.size(),8))
	return centros
