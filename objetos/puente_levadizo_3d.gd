extends Node3D
## Tablero rígido con bisagra en la primera orilla de `celdas` y dos cuerdas independientes.

signal losa_lista(celda: Vector2i)
signal completo

const Geo = preload("res://objetos/mecanismos/geometria_mecanismos.gd")
const ANGULO_INICIAL := -0.62
const DURA_CAIDA := 0.65
const ALTO_DINTEL := 3.3
const RADIO_POLEA := 0.15

var tendido := false
var _celdas: Array = []
var _tablero := Node3D.new()
var _cuerdas: Array[Cuerda3D] = []
var _tiros: Array[Node3D] = []
var _marcas_fibra: Array[MeshInstance3D] = []
var _caida: Tween
var _largo: float
var _ancho: float


func preparar(celdas: Array) -> void:
	_celdas = celdas
	var primera: Vector2i = celdas.front()
	var paso: Vector2i = celdas[1] - primera
	var avance := Vector3(paso.x, 0.0, paso.y)
	var cas: float = Terreno3D.casilla
	var y: float = Terreno3D.y_pies(primera - paso)
	var centro: Vector3 = Terreno3D.centro_de(primera, y)
	transform = Transform3D(Basis(Vector3.UP.cross(avance), Vector3.UP, avance), centro - avance * cas * 0.5)
	_largo = cas * celdas.size()
	_ancho = cas * 0.96
	_montar_tablero()
	_montar_soporte()


func _montar_tablero() -> void:
	_tablero.name = "Tablero"
	add_child(_tablero)
	_tablero.rotation.x = ANGULO_INICIAL
	var madera := Geo.comun("madera")
	var hierro := Geo.comun("hierro")
	_entablado()
	for lado in [-1.0, 1.0]:
		var x: float = _ancho * 0.4 * lado
		Geo.caja(_tablero, Vector3(0.18, 0.20, _largo), Vector3(x, -0.20, _largo * 0.5), madera)
		Geo.caja(_tablero, Vector3(0.20, 0.14, 0.24), _punta(lado), hierro)


func _montar_soporte() -> void:
	var madera := Geo.comun("madera")
	var piedra := Geo.comun("piedra")
	var hierro := Geo.comun("hierro")
	for lado in [-1.0, 1.0]:
		var x: float = _ancho * 0.5 * lado
		Geo.caja(self, Vector3(0.39, 0.33, 0.56), Vector3(x, 0.12, -0.34), piedra)
		Geo.caja(self, Vector3(0.24, ALTO_DINTEL, 0.24), Vector3(x, ALTO_DINTEL * 0.5, -0.34), madera)
		Geo.caja(self, Vector3(0.30, 0.24, 0.48), Vector3(x, -0.08, -0.11), hierro)
		var tornapunta := Geo.caja(self, Vector3(0.15, 1.65, 0.15), Vector3(x, 0.81, -0.72), madera)
		tornapunta.rotation.x = 0.49
		Geo.caja(self, Vector3(0.28, 0.14, 0.32), Vector3(x, ALTO_DINTEL - 0.28, -0.34), hierro)
	Geo.caja(self, Vector3(_ancho + 0.48, 0.25, 0.29), Vector3(0, ALTO_DINTEL, -0.34), madera)
	Geo.tubo(self, Vector3(-_ancho * 0.55, -0.08, 0), Vector3(_ancho * 0.55, -0.08, 0), 0.08, hierro)
	Geo.caja(self, Vector3(_ancho, 0.28, 0.38), Vector3(0, -0.27, _largo - 0.05), piedra)


func _punta(lado: float) -> Vector3:
	return Vector3(_ancho * 0.4 * lado, 0.06, _largo - 0.16)


func enlazar_cuerdas(a: Cuerda3D, b: Cuerda3D) -> void:
	# La cuerda que acaba más a la izquierda sale de la argolla izquierda.
	_cuerdas.assign([a, b])
	_cuerdas.sort_custom(func(c1: Cuerda3D, c2: Cuerda3D) -> bool:
		return to_local(c1.global_position).x < to_local(c2.global_position).x)
	var fibra := Geo.material(Color(0.86, 0.63, 0.32))
	var hierro := Geo.comun("hierro")
	for i in range(_cuerdas.size()):
		var cuerda: Cuerda3D = _cuerdas[i]
		cuerda.como_anclaje()        # 16/12: anilla en el suelo y la cuerda de pie, sin poste (lámina de Pablo)
		var lado := -1.0 if i == 0 else 1.0
		var anclaje := Vector3(_punta(lado).x, ALTO_DINTEL - 0.15, 0.05)
		var terminal := to_local(cuerda.extremo_superior())
		var punta := _punta(lado)
		var salida: Vector3 = _tablero.transform * punta
		var recorrido := _montar_polea(salida, anclaje, terminal, hierro)
		var tramo := _tiro_de_modelo(recorrido, fibra)
		tramo.name = "Tiro%d" % (i + 1)
		_tiros.append(tramo)
		cuerda.rota.connect(tramo.hide)
		_marcar_fibra(cuerda, terminal, fibra)
		# Al romperse una cuerda queda un cabo flojo en la esquina. La otra sigue tensa.
		var cabo := MeshInstance3D.new()
		_tablero.add_child(cabo)
		cabo.mesh = Geo.cuerda(PackedVector3Array([punta, punta + Vector3(0, 0.12, 0.12),
			punta + Vector3(0.05 * lado, -0.15, 0.25), punta + Vector3(0.08 * lado, -0.48, 0.30)]), 0.044)
		cabo.material_override = fibra
		cabo.hide()
		cuerda.rota.connect(cabo.show)


## 16/12 (Pablo: «¿por qué no usas el asset de cuerda aquí?»): el tiro se hace con el MODELO de la cuerda (`cuerda_tensa`, el mismo de las cuerdas del juego)
## repetido a lo largo de cada tramo recto, sin estirarlo (los trozos se solapan al final). La curva sobre la polea, muy corta, va con la malla de
## siempre y el material del modelo. Sin el modelo, todo con la malla de siempre.
const TRAMO_MIN_MODELO := 0.35
func _tiro_de_modelo(recorrido: PackedVector3Array, fibra: Material) -> Node3D:
	var tiro := Node3D.new()
	add_child(tiro)
	var hay: bool = PiezaFuego3D.usar_modelos and PiezaFuego3D.hay_modelo("cuerda_tensa")
	var mat: Material = fibra
	var curva := PackedVector3Array()
	for k in range(1, recorrido.size()):
		var a: Vector3 = recorrido[k - 1]
		var b: Vector3 = recorrido[k]
		if not hay or a.distance_to(b) < TRAMO_MIN_MODELO:
			if curva.is_empty():
				curva.append(a)
			curva.append(b)
			continue
		if curva.size() > 1:
			_tramo_malla(tiro, curva, mat)
		curva = PackedVector3Array()
		var m: Material = _tramo_modelo(tiro, a, b)
		if m != null:
			mat = m
	if curva.size() > 1:
		_tramo_malla(tiro, curva, mat)
	return tiro


func _tramo_malla(padre: Node3D, pts: PackedVector3Array, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	padre.add_child(mi)
	mi.mesh = Geo.cuerda(pts, 0.05)
	mi.material_override = mat


## Trozos del modelo desde `a` hasta `b` (el modelo cuelga desde su origen hacia -Y). Devuelve el material del modelo, para la curva.
func _tramo_modelo(padre: Node3D, a: Vector3, b: Vector3) -> Material:
	var dir: Vector3 = (b - a).normalized()
	var largo_total: float = a.distance_to(b)
	var y_eje: Vector3 = -dir
	var ref: Vector3 = Vector3.FORWARD if absf(y_eje.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x_eje: Vector3 = y_eje.cross(ref).normalized()
	var z_eje: Vector3 = x_eje.cross(y_eje).normalized()
	var base := Basis(x_eje, y_eje, z_eje)
	var mat: Material = null
	var largo: float = -1.0
	var hecho: float = 0.0
	while hecho < largo_total - 0.01:
		var pieza: Node3D = PiezaFuego3D.crear("cuerda_tensa")
		padre.add_child(pieza)
		var desde: float = 0.0
		if largo < 0.0:
			var caja: AABB = Cuerda3D._caja_local(pieza)
			largo = caja.size.y if caja.size.y > 0.1 else 1.3
			for mi in pieza.find_children("*", "MeshInstance3D", true, false):
				var mm := mi as MeshInstance3D
				if mm.material_override != null:
					mat = mm.material_override
				elif mm.mesh != null and mm.mesh.get_surface_count() > 0:
					mat = mm.mesh.surface_get_material(0)
				if mat != null:
					break
		desde = minf(hecho, maxf(largo_total - largo, 0.0))
		pieza.transform = Transform3D(base, a + dir * desde)
		hecho += largo
	return mat


func _montar_polea(salida: Vector3, centro: Vector3, terminal: Vector3, hierro: Material) -> PackedVector3Array:
	var ida := (salida - centro).normalized()
	var vuelta := (terminal - centro).normalized()
	var eje := ida.cross(vuelta).normalized()
	if eje.is_zero_approx():
		eje = Vector3.RIGHT
	Geo.caja(self, Vector3(0.22, 0.22, 0.4), centro + Vector3(0, 0.03, -0.2), hierro)
	Geo.tubo(self, centro - eje * 0.10, centro + eje * 0.10, RADIO_POLEA - 0.045, hierro)
	for lado in [-1.0, 1.0]:
		var borde: Vector3 = centro + eje * 0.10 * lado
		Geo.tubo(self, borde - eje * 0.026, borde + eje * 0.026, RADIO_POLEA + 0.06, Geo.comun("bronce"))
	Geo.tubo(self, centro - eje * 0.16, centro + eje * 0.16, 0.055, hierro)
	var entrada := ida.rotated(eje, -PI * 0.5)
	var salida_polea := vuelta.rotated(eje, PI * 0.5)
	var pts := PackedVector3Array([salida])
	for i in range(7):
		pts.append(centro + entrada.slerp(salida_polea, i / 6.0) * RADIO_POLEA)
	pts.append(terminal)
	return pts


func _marcar_fibra(cuerda: Cuerda3D, terminal: Vector3, fibra: Material) -> void:
	# Fibras sueltas en el tramo que alcanza la flecha, separadas del herraje.
	var fibras := MeshInstance3D.new()
	var raiz := terminal + Vector3.DOWN * 0.43
	fibras.mesh = Geo.cuerda(PackedVector3Array([raiz + Vector3(-0.15, -0.3, 0.04),
		raiz + Vector3(-0.09, -0.11, 0.07), raiz + Vector3(0, 0.05, 0.08),
		raiz + Vector3(0.09, -0.09, 0.06), raiz + Vector3(0.15, -0.24, 0.03)]), 0.025)
	fibras.material_override = fibra
	add_child(fibras)
	_marcas_fibra.append(fibras)
	cuerda.rota.connect(fibras.hide)


func tender() -> void:
	if tendido or _caida != null:
		return
	if _cuerdas.size() != 2 or not (_cuerdas[0].rota_ya and _cuerdas[1].rota_ya):
		return
	_caida = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_caida.tween_property(_tablero, "rotation:x", 0.0, DURA_CAIDA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_caida.tween_callback(_asentar)
	_caida.tween_callback(func() -> void:
		Sfx.play(self, "mecanismo_asienta")
		completo.emit())


func tender_ya() -> void:
	if tendido:
		return
	if _caida != null:
		_caida.kill()
	for cuerda in _cuerdas:
		cuerda.restaurar_rota()
	for tiro in _tiros:
		tiro.hide()
	for fibras in _marcas_fibra:
		fibras.hide()
	_asentar()


func _asentar() -> void:
	_tablero.rotation.x = 0.0
	_caida = null
	tendido = true
	for c in _celdas:
		Terreno3D.fijar_y_puente(c, global_position.y)
		losa_lista.emit(c)

# Una sección biselada por tablón. Las vetas siguen la fibra local incluso al caer.
func _entablado() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 712968
	var n := maxi(2,roundi(_largo / 0.36))
	var paso := _largo / n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clavos := MultiMesh.new()
	clavos.transform_format = MultiMesh.TRANSFORM_3D
	var cabeza := CylinderMesh.new()
	cabeza.radial_segments = 6
	cabeza.top_radius = 0.024
	cabeza.bottom_radius = 0.034
	cabeza.height = 0.019
	cabeza.material = Geo.material(Color("49372d"),true)
	clavos.mesh = cabeza
	clavos.instance_count = 2*n
	for i in n:
		var z := paso*(i+0.5)
		var y := rng.randf_range(-0.006,0.004)
		var a := -_ancho*0.5-rng.randf_range(0.0,0.075)
		var b := _ancho*0.5+rng.randf_range(0.0,0.075)
		var r := paso*0.5-rng.randf_range(0.008,0.016)
		var tinte := Color("bd8957").lerp(Color("8e5938"),rng.randf())
		var perfil := [Vector2(-r,-0.13),Vector2(-r,-0.024),Vector2(-r+0.023,0),Vector2(r-0.023,0),Vector2(r,-0.024),Vector2(r,-0.13)]
		var caras := [0.59,1.14,1.0,0.87,0.57,0.45]
		for j in 6:
			var p:Vector2 = perfil[j]
			var q:Vector2 = perfil[(j+1)%6]
			var tono := tinte*float(caras[j])
			tono.a = 1.0
			for par in [[a,p],[b,q],[a,q],[a,p],[b,p],[b,q]]:
				var t:Vector2 = par[1]
				st.set_color(tono)
				st.set_uv(Vector2(par[0],t.x+float(i)*2.1))
				st.add_vertex(Vector3(par[0],y+t.y,z+t.x))
		for lado in 2:
			var x := a if lado==0 else b
			for j in range(1,5):
				for k in ([0,j,j+1] if lado==0 else [0,j+1,j]):
					var p:Vector2 = perfil[k]
					st.set_color(tinte.darkened(0.24))
					st.set_uv(p)
					st.add_vertex(Vector3(x,y+p.y,z+p.x))
			clavos.set_instance_transform(i*2+lado,Transform3D(Basis.IDENTITY,Vector3((lado*2-1)*(_ancho*0.5-0.16),y+0.003,z+rng.randf_range(-0.026,0.026))))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode cull_disabled;
void fragment(){
	float x=UV.x;
	float v=UV.y;
	float t=v*76.0+1.55*sin(x*3.1+v*5.0)+0.6*sin(x*8.0+v*13.0);
	float grano=0.052*sin(t)+0.028*sin(2.43*t+x*3.5)-0.115*smoothstep(0.84,1.0,sin(t*0.54));
	ALBEDO=COLOR.rgb*(0.94+grano);
	ROUGHNESS=0.87;
}"""
	mi.material_override = mat
	_tablero.add_child(mi)
	var pernos := MultiMeshInstance3D.new()
	pernos.multimesh = clavos
	_tablero.add_child(pernos)

