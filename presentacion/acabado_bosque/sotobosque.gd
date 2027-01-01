extends Node3D
## V4 · Sotobosque. El mapa guarda contacto, suelo de árbol y raíces; las plantas y las
## hojas secas van troceadas por sectores para que solo se dibuje lo que se ve.
const Rejilla := preload("res://presentacion/acabado_bosque/rejilla.gd")
const RES := 20
const SECTOR := 8          ## casillas por lado de cada trozo de plantas y hojas
var suelo: Image
var bytes_suelo := PackedByteArray()     ## los bytes de `suelo` mientras se pinta
var tam := 0
var n_lotes := 0
var mapa: ImageTexture
var bosque
var azar := RandomNumberGenerator.new()
var grupos := {}
var hojas := {}             ## sector → SurfaceTool de las hojas secas del suelo
var n_hojas := 0

func preparar(m, campo: Image) -> void:
	pintar_arboles(m)
	terminar(campo)

## Contacto, suelo y raíces de cada árbol, y las hojas secas. Solo lee el nivel y
## escribe en bytes y SurfaceTools propios: el acabado lo llama desde un hilo.
func pintar_arboles(m) -> void:
	bosque = m
	azar.seed = 7341
	tam = bosque._lado * RES
	bytes_suelo.resize(tam*tam*3)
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

## Plantas, juncos y nodos (hilo principal), después de `pintar_arboles`.
func terminar(campo: Image) -> void:
	var n := tam
	_plantas(campo)
	if n_hojas > 0:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		for s in hojas:
			var st: SurfaceTool = hojas[s]
			st.set_material(mat)
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
	suelo = Image.create_from_data(n,n,false,Image.FORMAT_RGB8,bytes_suelo)
	mapa = ImageTexture.create_from_image(suelo)
	var cuentas := {}
	for id in grupos:
		cuentas[id] = grupos[id].size()
	print("V4 hojas ",n_hojas," plantas ",cuentas," trozos ",get_child_count())

func _mancha(p: Vector2, radio: float, canal: int) -> void:
	# En bytes (como guardaba la imagen RGB8): mismo resultado que get/set_pixel, mucho más rápido.
	var centro: Vector2 = p * (RES/bosque.S)
	var r: float = radio * RES/bosque.S
	for y in range(maxi(0,floori(centro.y-r)),mini(tam,ceili(centro.y+r))):
		for x in range(maxi(0,floori(centro.x-r)),mini(tam,ceili(centro.x+r))):
			var d := Vector2(x+0.5,y+0.5).distance_to(centro)/r
			if d >= 1.0:
				continue
			var t := clampf((d-0.08)/0.92,0.0,1.0)
			var valor := int((1.0-t*t*(3.0-2.0*t))*255.0)     # trunca, como set_pixel en RGB8
			var k := (y*tam+x)*3+canal
			if valor > bytes_suelo[k]:
				bytes_suelo[k] = valor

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
	var s := Vector2i((p/(bosque.S*SECTOR)).floor())
	if not hojas.has(s):
		hojas[s] = SurfaceTool.new()
		hojas[s].begin(Mesh.PRIMITIVE_TRIANGLES)
	var st: SurfaceTool = hojas[s]
	for lado in [-1,1]:
		for punto: Vector3 in [-v,w*lado,v]:
			st.set_normal(Vector3.UP)
			st.set_color(color if lado == 1 else color.darkened(0.17))
			st.add_vertex(centro+punto)
	n_hojas += 1

func _plantas(campo: Image) -> void:
	var con_focos: bool = bosque.has_method("foco_en") and not bosque.focos().is_empty()
	var paso: int = campo.get_width()/bosque._lado
	for y in bosque._lado:
		for x in bosque._lado:
			var c := Vector2i(x,y)
			if bosque._letra(c) not in [".","#"] or bosque._bloqueadas.has(c) or bosque._sin_hierba.has(c) or bosque._rc_enlosada.has(c):
				continue
			var local := Vector2(azar.randf_range(0.26,0.74),azar.randf_range(0.26,0.74))
			var p := Vector2(c)+local
			var datos := campo.get_pixelv(Vector2i(p*paso))
			if datos.g > 0.16 or bytes_suelo[(int(p.y*RES)*tam+int(p.x*RES))*3] > 30:     # 0,12 en bytes (30,6)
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
			# 1/1/2027: en focos. Se pregunta DESPUÉS de las tiradas de arriba y las de abajo se gastan igual: lo demás queda donde estaba.
			var brota: bool = not con_focos or _en_foco(c,p)
			if brota and not grupos.has(id):
				grupos[id] = []
			for i in 2:
				var q: Vector2 = p*bosque.S + Vector2.from_angle(i*2.4)*i*0.24
				var s := escala*azar.randf_range(0.73,1.12)
				var pos := Vector3(q.x,bosque.ALTO-0.012,q.y)
				var base := Basis(Vector3.UP,azar.randf()*TAU).scaled(Vector3.ONE*s)
				if brota:
					grupos[id].append(Transform3D(base,pos))
	_juncos()
	for id in grupos:
		var lista: Array = grupos[id]
		var partes: Array = bosque._plantilla(bosque._id_real(id))
		if partes.is_empty():
			continue
		# Por sectores de SECTOR × SECTOR casillas: un MultiMesh se dibuja entero,
		# así que uno para todo el mapa pintaba todas las plantas aunque no se vieran.
		var sectores := {}
		for t: Transform3D in lista:
			_mancha(Vector2(t.origin.x,t.origin.z),t.basis.get_scale().x*0.54,0)
			var s := Vector2i((Vector2(t.origin.x,t.origin.z)/(bosque.S*SECTOR)).floor())
			if not sectores.has(s):
				sectores[s] = []
			sectores[s].append(t)
		for s in sectores:
			var trozo: Array = sectores[s]
			for parte in partes:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = parte[0]
				mm.instance_count = trozo.size()
				for i in trozo.size():
					mm.set_instance_transform(i,trozo[i]*parte[1])
				var nodo := MultiMeshInstance3D.new()
				nodo.multimesh = mm
				nodo.material_override = parte[2]
				nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(nodo)
				n_lotes += 1

## Con la línea `; focos_hierba`, las plantas del claro solo salen en los focos; bajo los árboles, en corros sueltos en vez de una por casilla.
const FOCO_CLARO := 0.35
const CORRO_ARBOLES := 0.62          ## ruido a partir del cual hay corro de plantas bajo los árboles (más alto = menos)
func _en_foco(c: Vector2i,p: Vector2) -> bool:
	if bosque._letra(c) == "#":
		return bosque._vruido(p/3.6,83) >= CORRO_ARBOLES
	return bosque.foco_en(p) >= FOCO_CLARO

func _juncos() -> void:
	var costa: MeshInstance3D = bosque._orilla_natural
	if costa == null:
		return
	var datos := costa.mesh.surface_get_arrays(0)
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	var repliegue: PackedVector2Array = datos[Mesh.ARRAY_TEX_UV2]
	var anteriores := {}       # rejilla de 1,65 u: solo se miran las 9 celdas vecinas
	for i in puntos.size():
		var p := puntos[i]
		if absf(p.y-(bosque.ALTO_AGUA-0.012)) > 0.001 or repliegue[i].length() < 0.48:
			continue
		if Rejilla.cerca(anteriores,p,1.65):
			continue
		var dentro := Vector3(repliegue[i].x,0,repliegue[i].y)
		var c := Vector2i((Vector2(p.x,p.z)+repliegue[i]*0.55)/bosque.S)
		if bosque._letra(c) not in [".","#","g"] or bosque._sin_hierba.has(c):
			continue
		Rejilla.poner(anteriores,p,1.65)
		if not grupos.has("juncos"):
			grupos["juncos"] = []
		for k in 2:
			var s := azar.randf_range(0.52,0.87)
			var pos := p+dentro*(0.14+0.15*k)
			pos.y += 0.014*k
			grupos["juncos"].append(Transform3D(Basis(Vector3.UP,azar.randf()*TAU).scaled(Vector3.ONE*s),pos))
