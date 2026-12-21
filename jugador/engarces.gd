extends Node3D
## En coordenadas del tubo, independientes del ajuste de la manga.
const COLORES = [Color("ff7315"), Color("e3a34e"), Color("bb57ff"), Color("21e5ff")]
const EFECTOS = ["ardiente","tierra","velada","humeda"]
var piedras: Array[StandardMaterial3D] = []
var luz := OmniLight3D.new()
var activo := -1
var central: StandardMaterial3D
const INTERIOR := preload("res://jugador/interior_brazal.gdshader")
var _interior: ShaderMaterial
var _pasada_original: Material
var _nacar := Color.WHITE
var _emision_base := Color.BLACK
var _energia_base := 0.0
var _emite := false

# El efecto es visual. La infusión sigue vigente desde que se gasta la carga.
const SONIDOS := ["fuego_carga","tierra_carga","siseo_apagado","agua_carga"]
const TONOS := [1.32,0.78,1.30,1.29]
const VIAJE := 0.44
const FIN := 0.72
var inicio := -10.0
var destino := -1
var fase := 1.0
var llegada := 0.0
var previo := Color.WHITE
var _luces: MultiMesh
var _origen := Vector3.ZERO
var _centro := Vector3(0.002,-0.005,0.045)
var _bordes: Array[StandardMaterial3D] = []

static func sonar(indice: int, mundo: Node = null) -> void:
	if indice<0 or indice>=4:
		return
	if mundo==null:
		Sfx.play_ui(SONIDOS[indice],[-9.0,-6.0,-13.0,-11.0][indice],TONOS[indice])
	elif mundo.is_inside_tree():
		Sfx.play(mundo,SONIDOS[indice],TONOS[indice],[0.0,0.0,-3.0,-1.0][indice])

func enviar(indice: int, tiempo: float) -> void:
	destino = indice
	inicio = tiempo if indice>=0 else -10.0
	previo = central.albedo_color if central!=null else _nacar
	if indice>=0:
		var base := get_child(indice) as Node3D
		_origen = base.position+base.basis.z*0.006

func _montar_luces() -> void:
	# Los destellos comparten una sola malla. La profundidad del brazo
	# los oculta cuando el brazal mira al lado contrario.
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = MaterialPersonaje3D._shader_de("""
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 brillo;
varying float estrella;
void vertex(){
	brillo = COLOR;
	estrella = INSTANCE_CUSTOM.r;
}
void fragment(){
	vec2 q = abs(UV*2.0-1.0);
	float r = length(q);
	float nucleo = exp(-65.0*r*r);
	float halo = pow(max(0.0,1.0-r),3.0);
	float rayos = exp(-68.0*min(q.x,q.y))*pow(max(0.0,1.0-r),2.0)*estrella;
	ALBEDO = brillo.rgb*(halo*1.6+nucleo)+vec3(nucleo*estrella+rayos)*1.6;
	float mascara = clamp(halo*2.0+rayos+nucleo,0.0,1.0);
	ALBEDO /= max(mascara,0.001);
	ALPHA = brillo.a*mascara;
}
""")
	quad.material = mat
	_luces = MultiMesh.new()
	_luces.transform_format = MultiMesh.TRANSFORM_3D
	_luces.use_colors = true
	_luces.use_custom_data = true
	_luces.mesh = quad
	_luces.instance_count = 32
	_luces.visible_instance_count = 4
	var mi := MultiMeshInstance3D.new()
	mi.name = "LuzEngarces"
	mi.multimesh = _luces
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _punto(i:int,p:Vector3,tam:float,color:Color,intensidad:float,estrella:float=0.0) -> void:
	_luces.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*tam),p))
	_luces.set_instance_color(i,Color(color,clampf(intensidad,0.0,1.0)))
	_luces.set_instance_custom_data(i,Color(estrella,0,0,1))

func _ruta(u:float) -> Vector3:
	var p := _origen.lerp(_centro,u)
	p.z += sin(PI*u)*0.013
	p.x += sin(PI*u)*(0.004 if activo<2 else -0.004)
	return p

func _animar(tiempo: float) -> void:
	var edad := tiempo-inicio
	var viaja := activo>=0 and activo==destino and edad>=0.0 and edad<FIN
	fase = clampf(edad/VIAJE,0.0,1.0) if viaja else 1.0
	llegada = smoothstep(0.32,VIAJE,edad)*(1.0-smoothstep(VIAJE,FIN,edad)) if viaja else 0.0
	for i in 4:
		var base := get_child(i) as Node3D
		if not _gemas[i].visible:
			_bordes[i].emission_energy_multiplier = 0.0
			_punto(i,base.position,0.01,Color.BLACK,0.0)
			continue
		var pulso := 0.5+0.5*sin(tiempo*2.6+i*1.7)
		var intensidad := 0.12+0.07*pulso
		_bordes[i].emission = COLORES[i].lerp(Color("ffd992"),0.38)
		_bordes[i].emission_energy_multiplier = 0.30+0.15*pulso
		_punto(i,base.position+base.basis.z*0.006,0.032,COLORES[i],intensidad+(0.21 if activo==i else 0.0))
	_luces.visible_instance_count = 32 if viaja else 4
	if activo < 0:
		return
	var color: Color = COLORES[activo]
	if central!=null:
		central.albedo_color = previo.lerp(_nacar*color,smoothstep(0.69,1.0,fase))
		central.emission = color
		central.emission_energy_multiplier = 0.24*smoothstep(0.68,1.0,fase)+llegada*0.82
	if not viaja:
		return
	var fuerza := smoothstep(0.0,0.07,edad)*(1.0-smoothstep(VIAJE,0.59,edad))
	for i in 18:
		var k := float(i)/18.0
		var u := clampf(fase-k*0.59,0.0,1.0)
		_punto(4+i,_ruta(u),0.011-0.006*k,color,fuerza*(1.0-k)*0.68)
	var punta := _ruta(fase)
	_punto(22,punta,0.033,color,fuerza,1.0)
	_punto(23,punta,0.044,color,fuerza*0.31)
	_punto(24,_centro,0.061,color,llegada*0.59,0.48)
	for i in 7:
		var u := clampf(fase-float(i)*0.06,0.0,1.0)
		var ang := 2.4*i+u*5.2
		var offset := Vector3(cos(ang),sin(ang),0.18)*0.009*sin(u*PI)
		_punto(25+i,_ruta(u)+offset,0.005,color.lightened(0.32),fuerza*0.9,0.7)



static func tubo() -> Basis:
	var eje := Vector3(-0.156,0.648,-0.745).normalized()
	var x := eje.cross(Vector3(0.009,0.021,0.024)).normalized()
	return Basis(x,eje,x.cross(eje))

static func montar(pieza: Node3D):
	var nodo = pieza.get_node_or_null("Engarces")
	if nodo == null:
		nodo = new()
		nodo.name = "Engarces"
		pieza.add_child(nodo)
		nodo._vincular(pieza)
		nodo.construir()
		nodo.iluminar(-1,0.0)
		Estado.i().cambiado.connect(nodo._actualizar_huecos)
	return nodo

static func _material_piedra(raiz: Node) -> StandardMaterial3D:
	var mallas := raiz.find_children("*", "MeshInstance3D", true, false)
	if raiz is MeshInstance3D:
		mallas.append(raiz)
	for mi in mallas:
		var m3: MeshInstance3D = mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for s in range(m3.mesh.get_surface_count()):
			var mat: Material = m3.get_active_material(s)
			if mat is StandardMaterial3D and String(mat.resource_name).begins_with("piedra"):
				var copia: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				_marcar_local(copia)
				m3.set_surface_override_material(s, copia)
				return copia
	return null


# Cada vista y la partida conservan materiales independientes.
func _vincular(pieza: Node3D) -> void:
	central = _material_piedra(pieza)
	if central != null:
		_pasada_original = central.next_pass
		_interior = ShaderMaterial.new()
		_interior.shader = INTERIOR
		_interior.render_priority = 1
		_interior.next_pass = _pasada_original
		_nacar = central.albedo_color
		_emite = central.emission_enabled
		_emision_base = central.emission
		_energia_base = central.emission_energy_multiplier

# Pj3D conserva estas instancias al marcar el equipo para la silueta.
static func _marcar_local(mat: StandardMaterial3D) -> void:
	MaterialPersonaje3D.marcar_plantilla(mat)
	mat.set_meta("plantilla",true)

func corte(padre: Node3D, r: float, arriba: float, h: float, z: float, color: Color, metal: float) -> StandardMaterial3D:
	var m := CylinderMesh.new()
	m.radial_segments = 10
	m.rings = 0
	m.top_radius = arriba
	m.bottom_radius = r
	m.height = h
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = 0.22
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.22
	_marcar_local(mat)
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.rotation.x = PI/2
	mi.position.z = z
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mat

var _gemas: Array[MeshInstance3D] = []
var _fondos: Array[MeshInstance3D] = []

func _actualizar_huecos() -> void:
	for i in _gemas.size():
		var puesta := Estado.i().engarzada(i)
		_gemas[i].visible = puesta
		_fondos[i].visible = not puesta

func construir() -> void:
	basis = tubo()
	for i in 4:
		var base := Node3D.new()
		add_child(base)
		base.rotation.y = (1.5-i)*0.46
		base.position = base.basis.z * [0.032,0.036,0.037,0.031][i] + Vector3.UP*0.029
		corte(base,0.008,0.008,0.008,-0.003,Color("895024"),0.6)
		_bordes.append(corte(base,0.008,0.0071,0.0016,0.0015,Color("ffc456"),0.54))
		var fondo := corte(base,0.00645,0.00625,0.00055,0.00252,Color("181018"),0.0)
		fondo.roughness = 1.0
		fondo.metallic_specular = 0.0
		fondo.emission_enabled = false
		_fondos.append(base.get_child(-1) as MeshInstance3D)
		var aro := TorusMesh.new()
		aro.inner_radius = 0.0058
		aro.outer_radius = 0.0074
		aro.material = _bordes[i]
		var bisel := MeshInstance3D.new()
		bisel.mesh = aro
		bisel.rotation.x = PI/2
		bisel.position.z = 0.00245
		bisel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		base.add_child(bisel)
		piedras.append(corte(base,0.0061,0.0035,0.003,0.0037,COLORES[i],0.24))
		_gemas.append(base.get_child(-1) as MeshInstance3D)
	_actualizar_huecos()
	luz.omni_range = 0.032
	luz.omni_attenuation = 0.38
	luz.visible = false
	add_child(luz)
	_montar_luces()

func iluminar(indice: int, tiempo: float) -> void:
	_actualizar_huecos()
	if indice>=0 and not _gemas[indice].visible:
		indice = -1
	if activo != indice:
		activo = indice
		if central != null:
			central.albedo_color = _nacar * COLORES[indice] if indice >= 0 else _nacar
			central.emission_enabled = indice >= 0 or _emite
			central.emission = COLORES[indice] if indice >= 0 else _emision_base
			central.emission_energy_multiplier = 0.24 if indice >= 0 else _energia_base
		for i in 4:
			piedras[i].emission_energy_multiplier = 0.22
		luz.visible = activo >= 0
		if luz.visible:
			var base := get_child(activo) as Node3D
			luz.position = base.position + base.basis.z * 0.012
			luz.light_color = COLORES[activo]
	if activo >= 0:
		var pulso := sin(tiempo*4.2)
		piedras[activo].emission_energy_multiplier = 2.15 + 0.65*pulso
		luz.light_energy = 0.38 + 0.125* pulso
	_animar(tiempo)
	if _interior != null:
		var elemental := activo in [0,1,3]
		var pasada: Material = _interior if elemental else _pasada_original
		if central.next_pass != pasada:
			central.next_pass = pasada
		if elemental:
			_interior.set_shader_parameter("elemento",activo)
			_interior.set_shader_parameter("reloj",tiempo)
			_interior.set_shader_parameter("entrada",smoothstep(0.61,1.0,fase))
			_interior.set_shader_parameter("pulso",llegada)

# Posiciones sobre el icono del brazal de 256 px, orientado hacia la izquierda.
static func dibujar_icono(panel: CanvasItem, textura: Texture2D, rect: Rect2, activa: int) -> void:
	panel.draw_texture_rect(textura,rect,false)
	var k := rect.size.x/256.0
	if Estado.i().engarzada(activa):
		var color: Color = COLORES[activa]
		panel.draw_set_transform(rect.position+Vector2(150,122)*k,0.33,Vector2(0.65,1.0)*k)
		panel.draw_circle(Vector2.ZERO,26.,Color(color,0.84),true,-1.,true)
		panel.draw_circle(Vector2(-6,-9),6.,Color(Color.WHITE,0.8),true,-1.,true)
		panel.draw_set_transform(Vector2.ZERO)
	for i in 4:
		var p := rect.position+Vector2(91+16*i,131+8*i)*k
		var tiene := Estado.i().engarzada(i)
		var tinta: Color = COLORES[i] if tiene else Color("1d1410")
		if tiene and i==activa:
			panel.draw_circle(p,15.*k,Color(tinta,0.43),true,-1.,true)
		panel.draw_circle(p,9.*k,Color("d9a854"),true,-1.,true)
		panel.draw_circle(p,7.*k,tinta,true,-1.,true)
		if tiene:
			panel.draw_circle(p-Vector2(2,2)*k,2.4*k,Color.WHITE,true,-1.,true)
