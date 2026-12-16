extends Node3D
## Capa visual del laboratorio. El mapa guarda contacto, suelo de árbol y raíces.
const RES := 20
var suelo: Image
var mapa: ImageTexture
var bosque
var azar := RandomNumberGenerator.new()
var grupos := {}
var hojas := SurfaceTool.new()
var n_hojas := 0

func preparar(m, campo: Image) -> void:
	bosque = m
	azar.seed = 7341
	var n: int = bosque._lado * RES
	suelo = Image.create_empty(n,n,false,Image.FORMAT_RGB8)
	hojas.begin(Mesh.PRIMITIVE_TRIANGLES)
	for id in bosque._lotes:
		var arbol: bool = bosque.VERDES_COPA.has(id) or bosque.TablaDecorado.copa_como(id) != ""
		var radio: float = bosque.SOMBRA_CONTACTO.get(id,0.0)
		if arbol:
			radio = maxf(radio,0.88)
		elif "seta" in id or "piedra" in id or "roca" in id:
			radio = maxf(radio,0.48)
		if radio <= 0.0:
			continue
		for t: Transform3D in bosque._lotes[id]:
			var p := Vector2(t.origin.x,t.origin.z)
			var r := radio * clampf(t.basis.get_scale().x,0.55,1.55)
			_mancha(p,r*1.35,0)
			if arbol:
				_base(p,r)
	_plantas(campo)
	if n_hojas > 0:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		hojas.set_material(mat)
		var mi := MeshInstance3D.new()
		mi.mesh = hojas.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	mapa = ImageTexture.create_from_image(suelo)
	print("V4 hojas ",n_hojas," grupos ",grupos.keys()," lotes ",get_child_count())

func _mancha(p: Vector2, radio: float, canal: int) -> void:
	var centro: Vector2 = p * (RES/bosque.S)
	var r: float = radio * RES/bosque.S
	var tam := suelo.get_width()
	for y in range(maxi(0,floori(centro.y-r)),mini(tam,ceili(centro.y+r))):
		for x in range(maxi(0,floori(centro.x-r)),mini(tam,ceili(centro.x+r))):
			var d := Vector2(x+0.5,y+0.5).distance_to(centro)/r
			var c := suelo.get_pixel(x,y)
			c[canal] = maxf(c[canal],1.0-smoothstep(0.08,1.0,d))
			suelo.set_pixel(x,y,c)

func _base(p: Vector2,r: float) -> void:
	_mancha(p,r*2.9,1)
	var angulo := azar.randf()*TAU
	for i in 5:
		var dir := Vector2.from_angle(angulo+i*1.257+azar.randf_range(-0.3,0.3))
		var largo := r*azar.randf_range(1.35,2.4)
		var curva := azar.randf_range(-0.32,0.32)
		for j in 17:
			var u := float(j)/16
			_mancha(p+dir*largo*u+dir.orthogonal()*curva*sin(u*PI),lerpf(0.28,0.085,u),2)
	for i in 16:
		var q := p+Vector2.from_angle(azar.randf()*TAU)*r*azar.randf_range(1.1,2.9)
		var c := Vector2i((q/bosque.S).floor())
		if bosque._en_mapa(c) and bosque._letra(c) in ["#","."]:
			_hoja(q)

func _hoja(p: Vector2) -> void:
	var v := Vector3.RIGHT.rotated(Vector3.UP,azar.randf()*TAU)*azar.randf_range(0.07,0.14)
	var w := v.cross(Vector3.UP)*0.46
	var centro := Vector3(p.x,bosque.ALTO+azar.randf_range(0.008,0.019),p.y)
	var color := Color("88623b").lerp(Color("d4ae55"),azar.randf()).srgb_to_linear()
	for lado in [-1,1]:
		for punto: Vector3 in [-v,w*lado,v]:
			hojas.set_normal(Vector3.UP)
			hojas.set_color(color if lado == 1 else color.darkened(0.17))
			hojas.add_vertex(centro+punto)
	n_hojas += 1

func _plantas(campo: Image) -> void:
	var paso: int = campo.get_width()/bosque._lado
	for y in bosque._lado:
		for x in bosque._lado:
			var c := Vector2i(x,y)
			if bosque._letra(c) not in [".","#"] or bosque._bloqueadas.has(c) or bosque._sin_hierba.has(c) or bosque._rc_enlosada.has(c):
				continue
			var local := Vector2(azar.randf_range(0.26,0.74),azar.randf_range(0.26,0.74))
			var p := Vector2(c)+local
			var datos := campo.get_pixelv(Vector2i(p*paso))
			if datos.g > 0.16 or suelo.get_pixelv(Vector2i(p*RES)).r > 0.12:
				continue
			var id := "flores_amarillas"
			var escala := 0.62
			if datos.b > 0.035:
				id = "helecho_ancho"
				escala = 0.68
			elif datos.a > 0.2 or bosque._letra(c) == "#":
				if azar.randf() > 0.39:
					continue
				id = "helecho" if azar.randf() < 0.55 else "helecho_ancho"
				escala = 0.52
			elif datos.r < 0.45 or azar.randf() > 0.24:
				continue
			if not grupos.has(id):
				grupos[id] = []
			for i in 2:
				var q: Vector2 = p*bosque.S + Vector2.from_angle(i*2.4)*i*0.24
				var s := escala*azar.randf_range(0.73,1.12)
				var pos := Vector3(q.x,bosque.ALTO-0.012,q.y)
				grupos[id].append(Transform3D(Basis(Vector3.UP,azar.randf()*TAU).scaled(Vector3.ONE*s),pos))
	_juncos()
	for id in grupos:
		var lista: Array = grupos[id]
		var partes: Array = bosque._plantilla(bosque._id_real(id))
		if partes.is_empty():
			continue
		for t: Transform3D in lista:
			_mancha(Vector2(t.origin.x,t.origin.z),t.basis.get_scale().x*0.54,0)
		for parte in partes:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = parte[0]
			mm.instance_count = lista.size()
			for i in lista.size():
				mm.set_instance_transform(i,lista[i]*parte[1])
			var nodo := MultiMeshInstance3D.new()
			nodo.multimesh = mm
			nodo.material_override = parte[2]
			nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(nodo)

func _juncos() -> void:
	var costa: MeshInstance3D = bosque._orilla_natural
	if costa == null:
		return
	var datos := costa.mesh.surface_get_arrays(0)
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var repliegue: PackedVector2Array = datos[Mesh.ARRAY_TEX_UV2]
	var anteriores: Array[Vector3] = []
	for i in puntos.size():
		var p := puntos[i]
		if absf(p.y-(bosque.ALTO_AGUA-0.012)) > 0.001 or repliegue[i].length() < 0.48:
			continue
		if anteriores.any(func(q: Vector3): return p.distance_to(q) < 1.65):
			continue
		var dentro := Vector3(repliegue[i].x,0,repliegue[i].y)
		var c := Vector2i((Vector2(p.x,p.z)+repliegue[i]*0.55)/bosque.S)
		if bosque._letra(c) not in [".","#","g"] or bosque._sin_hierba.has(c):
			continue
		anteriores.append(p)
		if not grupos.has("juncos"):
			grupos["juncos"] = []
		for k in 2:
			var s := azar.randf_range(0.52,0.87)
			var pos := p+dentro*(0.14+0.15*k)
			pos.y += 0.014*k
			grupos["juncos"].append(Transform3D(Basis(Vector3.UP,azar.randf()*TAU).scaled(Vector3.ONE*s),pos))
