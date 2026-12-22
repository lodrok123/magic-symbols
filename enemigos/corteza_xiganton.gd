extends Node3D
## Piel exclusiva del Xigantón. Se reutiliza la geometría de reposo y
## cada ejemplar conserva sus materiales, reloj y esqueleto propios.
const PLACAS := 32
const DURACION := 1.15
static var _puntos: PackedVector3Array
static var _normales: PackedVector3Array
static var _peso: PackedFloat32Array
static var _hueso: PackedInt32Array
static var _uv: PackedVector2Array
static var _molde: ArrayMesh
static var _fuente: Mesh
static var _parches: Array[Dictionary] = []
static var _shader: Shader
var _piel: ShaderMaterial
var _sk: Skeleton3D
var _malla: MeshInstance3D
var _enlaces := PackedInt32Array()
var _desprendidas := 0
var _edad := 0.0
var _reloj := 0.0
var _restos: Array[Dictionary] = []
var _apagando := false
static var _bloques: Array[Dictionary] = []
var _caidos := 0
var _leno: CylinderMesh
var _material_astilla: ShaderMaterial


func montar(pj: Pj3D) -> bool:
	_sk = pj._esqueleto()
	if _sk == null:
		return false
	for nodo in pj._modelo.find_children("*","MeshInstance3D",true,false):
		var mi := nodo as MeshInstance3D
		if mi.skin != null and mi.mesh != null and mi.mesh.get_surface_count() == 1:
			_malla = mi
			break
	if _malla == null:
		return false
	var mat := _malla.get_active_material(0)
	if mat is ShaderMaterial:
		_piel = mat
	elif mat is StandardMaterial3D:
		_piel = MaterialPersonaje3D.juguete(mat)
		_piel.next_pass = mat.next_pass
		pj._juguete.append([mat,_piel,[mat.albedo_color,mat.emission_enabled,mat.emission,mat.emission_energy_multiplier,mat.shading_mode]])
	else:
		return false
	for k in _malla.skin.get_bind_count():
		var nombre := _malla.skin.get_bind_name(k)
		var b := _sk.find_bone(nombre) if nombre != &"" else _malla.skin.get_bind_bone(k)
		if b < 0:
			return false
		_enlaces.append(b)
	if _molde == null or _fuente != _malla.mesh:
		_preparar_molde(_malla.mesh)
	if _molde.get_surface_count() != 1:
		return false
	if _shader == null:
		var codigo := MaterialPersonaje3D.CODIGO_JUGUETE
		codigo = codigo.replace("void fragment() {",FUNCIONES+"\nvoid fragment() {")
		var salida := "EMISSION = col * plano + brillo + rebote_tela * (1.0-plano) + emision.rgb * emision_energia;"
		if not codigo.contains(salida):
			push_error("Corteza del Xigantón: ha cambiado la línea de EMISSION de MaterialPersonaje3D.CODIGO_JUGUETE y ya no se puede montar")
			return false
		_shader = Shader.new()
		_shader.code = codigo.replace(salida,salida+ACABADO)
	# Conservar el material de control que usa Pj3D para el destello de impacto.
	var parametros := {}
	for u in _piel.shader.get_shader_uniform_list():
		var valor: Variant = _piel.get_shader_parameter(u.name)
		if valor != null:
			parametros[u.name] = valor
	_piel.shader = _shader
	for clave in parametros:
		_piel.set_shader_parameter(clave,parametros[clave])
	_malla.mesh = _molde
	_malla.set_surface_override_material(0,_piel)
	_material_astilla = ShaderMaterial.new()
	_material_astilla.shader = Shader.new()
	_material_astilla.shader.code = ASTILLA
	_material_astilla.set_shader_parameter("mapa",_piel.get_shader_parameter("albedo_tex"))
	set_process(false)
	return true


## Agrupar los triángulos exteriores por pequeñas regiones del cuerpo.
## Los mismos índices se usan para hundir la madera y soltar su superficie.
static func _preparar_molde(original: Mesh) -> void:
	_fuente = original
	var a := original.surface_get_arrays(0)
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	_puntos = pos
	_normales = normales
	_peso = a[Mesh.ARRAY_WEIGHTS]
	_hueso = a[Mesh.ARRAY_BONES]
	_uv = a[Mesh.ARRAY_TEX_UV]
	var datos := PackedFloat32Array()
	datos.resize(pos.size()*4)
	# Una muestra de la superficie por cada trozo que desaparece en el shader.
	var muestras := {}
	_bloques.clear()
	for i in pos.size():
		var p := pos[i]
		var celda := Vector3i((p*Vector3(4,3,4)).floor())
		if not muestras.has(celda):
			muestras[celda] = true
			var orden := (5.0-celda.y)*0.14 + float(posmod(celda.x*17+celda.y*7+celda.z*13,11))*0.025
			_bloques.append({"id":i,"orden":orden})
		datos[4*i] = p.x
		datos[4*i+1] = p.y
		datos[4*i+2] = p.z
		datos[4*i+3] = 4.0
	_bloques.sort_custom(func(a1: Dictionary,b1: Dictionary): return a1.orden < b1.orden)
	var zonas := {}
	for k in range(0,indices.size(),3):
		var i := indices[k]
		var j := indices[k+1]
		var l := indices[k+2]
		var p := (pos[i]+pos[j]+pos[l])/3.0
		if p.y < 0.20 or (absf(p.x) < 0.195 and p.y > 1.23):
			continue
		var n := (normales[i]+normales[j]+normales[l]).normalized()
		var radial := Vector3(p.x,0,p.z-0.045).normalized()
		if n.dot(radial) < 0.32:
			continue
		var celda := Vector3i((p*Vector3(6.6,4.6,7.2)+Vector3(0.44,0.12,0.37)).floor())
		if not zonas.has(celda):
			zonas[celda] = []
		var tri: Array = zonas[celda]
		tri.append(i)
		tri.append(j)
		tri.append(l)
	var candidatas: Array[Dictionary] = []
	for celda in zonas:
		var tri: Array = zonas[celda]
		if tri.size() < 54:
			continue
		var p := pos[tri[0]]
		var orden := 0.90*p.distance_to(Vector3(0,1.10,0.21)) + float(hash(celda)%997)/1850.0
		candidatas.append({"orden":orden, "tri":tri})
	candidatas.sort_custom(func(a1: Dictionary,b1: Dictionary): return a1.orden < b1.orden)
	_parches.clear()
	var total := mini(PLACAS,candidatas.size())
	for i in total:
		var zona := candidatas[int(i*candidatas.size()/float(total))]
		var inicio := 0.12 + 1.75*i/float(total)
		var tri := PackedInt32Array(zona.tri)
		var ids := {}
		var locales := PackedInt32Array()
		for id in tri:
			if not ids.has(id):
				ids[id] = ids.size()
			locales.append(ids[id])
			datos[id*4+3] = minf(datos[id*4+3],inicio)
		_parches.append({"inicio":inicio,"ids":PackedInt32Array(ids.keys()),"tri":locales})
	a[Mesh.ARRAY_CUSTOM0] = datos
	_molde = ArrayMesh.new()
	_molde.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	if _molde.get_surface_count() == 1:
		_molde.surface_set_material(0, original.surface_get_material(0))


func avanzar(delta: float, fase: int, fraccion: float) -> void:
	if _apagando or not is_instance_valid(_malla):
		return
	_reloj += delta
	# El daño previo al umbral abre las primeras vetas. Curarse no las cierra.
	var meta := float(fase-1)
	if fase == 1:
		meta += 0.32*smoothstep(0.06,0.40,1.0-fraccion)
	elif fase == 2:
		meta += 0.30*smoothstep(0.40,0.75,1.0-fraccion)
	_edad = move_toward(_edad,maxf(_edad,meta),delta/DURACION)
	_piel.set_shader_parameter("desgaste_x",_edad)
	_piel.set_shader_parameter("pulso_x",_reloj*3.3)
	while _desprendidas < _parches.size() and _parches[_desprendidas].inicio <= _edad:
		_soltar(_parches[_desprendidas])
		_desprendidas += 1


func _soltar(parche: Dictionary) -> void:
	if not is_instance_valid(_sk) or not _sk.is_inside_tree():
		return
	var xf: Array[Transform3D] = []
	for k in _enlaces.size():
		xf.append(_sk.global_transform * _sk.get_bone_global_pose(_enlaces[k]) * _malla.skin.get_bind_pose(k))
	var verts := PackedVector3Array()
	var tex := PackedVector2Array()
	var centro := Vector3.ZERO
	var salida := Vector3.ZERO
	for id in parche.ids:
		var v := Vector3.ZERO
		for j in 4:
			var ix: int = 4*id+j
			var w := _peso[ix]
			if w > 0.0:
				var tr := xf[_hueso[ix]]
				v += (tr * _puntos[id])*w
				salida += (tr.basis * _normales[id])*w
		centro += v
		verts.append(v)
		tex.append(_uv[id])
	centro /= verts.size()
	for i in verts.size():
		verts[i] -= centro
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_TEX_UV] = tex
	a[Mesh.ARRAY_INDEX] = parche.tri
	var trozo := MeshInstance3D.new()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	trozo.mesh = m
	trozo.material_override = _material_astilla
	trozo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trozo)
	trozo.top_level = true
	trozo.global_position = centro
	var radial := (centro-global_position)*Vector3(1,0,1)
	var dir := (radial.normalized()+salida.normalized()*0.72).normalized()
	var i := _desprendidas
	var vel := dir*(1.55+0.35*(i%4)) + Vector3.UP*(1.0+0.5*(i%3))
	_restos.append({"n":trozo,"vel":vel,"giro":Vector3(1,0.55,sin(i*2.7)).normalized(),"edad":0.0,"rebote":false,"suelo":global_position.y+0.07})
	set_process(true)


func _process(delta: float) -> void:
	for i in range(_restos.size()-1,-1,-1):
		var r := _restos[i]
		var n: MeshInstance3D = r.n
		r.edad += delta
		var t: float = r.edad
		var vel: Vector3 = r.vel
		vel.y -= delta*12.0
		var p := n.global_position + vel*delta
		if p.y < r.suelo:
			p.y = r.suelo
			if not r.rebote:
				vel *= Vector3(0.36,-0.23,0.36)
				r.rebote = true
			else:
				vel = Vector3.ZERO
		n.global_position = p
		r.vel = vel
		if vel.length_squared() > 0.001:
			n.rotate(r.giro,delta*5.2)
		if r.rebote and r.has("reposo"):
			n.quaternion = n.quaternion.slerp(r.reposo,1.0-exp(-delta*15.0))
		var fin: float = r.get("fin",1.34)
		n.scale = r.get("tam",Vector3.ONE)*maxf(0.001,1.0-smoothstep(fin-0.56,fin,t))
		if t >= fin:
			n.queue_free()
			_restos.remove_at(i)
	if _restos.is_empty():
		set_process(false)


func apagar(luz: float) -> void:
	_piel.set_shader_parameter("rescoldo_x",luz)


func desmoronar(k: float) -> void:
	_piel.set_shader_parameter("derrumbe_x",k)
	if _leno == null:
		_leno = CylinderMesh.new()
		_leno.radial_segments = 8
		_leno.rings = 2
		_leno.top_radius = 0.32
		_leno.bottom_radius = 0.5
		_leno.height = 1.0
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = MADERA
		_leno.material = m
		_ceniza()
	while _caidos < _bloques.size() and _bloques[_caidos].orden <= k:
		_lenos(_bloques[_caidos].id,_caidos)
		_caidos += 1


func _lenos(id: int, i: int) -> void:
	var centro := Vector3.ZERO
	for j in 4:
		var ix := 4*id+j
		if _peso[ix] > 0.0:
			var b := _hueso[ix]
			var tr := _sk.get_bone_global_pose(_enlaces[b])*_malla.skin.get_bind_pose(b)
			centro += (tr*_puntos[id])*_peso[ix]
	centro = _sk.global_transform*centro
	var n := MeshInstance3D.new()
	n.mesh = _leno
	add_child(n)
	n.top_level = true
	n.global_position = centro
	n.rotation = Vector3(sin(i*3.1),i*2.4,cos(i*0.79))
	var ancho := 0.14+0.078*(i%4)
	n.scale = Vector3(ancho,ancho*(1.4+0.3*(i%3)),ancho*0.84)
	var dir := (centro-global_position)*Vector3(1,0,1)
	var vel := dir.normalized()*(0.32+0.23*(i%5))+Vector3(sin(i),-0.45,cos(i))*0.54
	_restos.append({"n":n,"vel":vel,"giro":Vector3(1,sin(i),cos(i)).normalized(),"edad":0.0,
		"rebote":false,"suelo":global_position.y+ancho*0.44,"tam":n.scale,
		"reposo":Quaternion(Vector3.UP,i*2.4)*Quaternion(Vector3.RIGHT,PI*0.5),"fin":1.5+0.12*(i%5)})
	set_process(true)


func _ceniza() -> void:
	var polvo := CPUParticles3D.new()
	polvo.emitting = false
	polvo.one_shot = true
	polvo.amount = 245
	polvo.lifetime = 1.95
	polvo.explosiveness = 0.64
	polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	polvo.emission_box_extents = Vector3(1.0,0.88,0.72)
	polvo.direction = Vector3.UP
	polvo.spread = 83.0
	polvo.initial_velocity_min = 0.6
	polvo.initial_velocity_max = 1.75
	polvo.gravity = Vector3(0.36,0.28,0.04)
	polvo.angular_velocity_max = 290
	polvo.angular_velocity_min = -290
	polvo.scale_amount_min = 0.18
	polvo.scale_amount_max = 1.1
	var curva := Gradient.new()
	curva.offsets = PackedFloat32Array([0.0,0.18,0.63,1.0])
	curva.colors = PackedColorArray([Color(0.98,0.49,0.17),Color(0.26,0.20,0.16),Color(0.52,0.48,0.43,0.63),Color(0.65,0.62,0.58,0)])
	polvo.color_ramp = curva
	var q := QuadMesh.new()
	q.size = Vector2(0.043,0.068)
	var mota := GradientTexture2D.new()
	mota.width = 32
	mota.height = 32
	mota.fill = GradientTexture2D.FILL_RADIAL
	mota.fill_from = Vector2(0.5,0.5)
	mota.fill_to = Vector2(1.0,0.5)
	mota.gradient = Gradient.new()
	mota.gradient.offsets = PackedFloat32Array([0.0,0.32,1.0])
	mota.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.9),Color(1,1,1,0)])
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = mota
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = mat
	polvo.mesh = q
	add_child(polvo)
	polvo.position = Vector3.UP*1.24
	polvo.emitting = true


const MADERA := """
shader_type spatial;
varying float corte;
void vertex(){
	corte = step(0.5,abs(NORMAL.y));
	VERTEX.y += 0.17*sin(VERTEX.x*13.0+VERTEX.z*9.0);
	VERTEX.xz *= 0.91+0.13*sin(VERTEX.z*11.0+VERTEX.y*3.0);
}
void fragment(){
	float veta = sin(UV.x*100.53+sin(UV.y*6.0+UV.x*25.13));
	ALBEDO = mix(vec3(0.14,0.056,0.022),vec3(0.52,0.24,0.079),corte)*(0.82+0.18*veta);
	ROUGHNESS = 0.95;
}
"""


const ASTILLA := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D mapa : source_color;
void fragment(){
	vec3 t = texture(mapa,UV).rgb;
	vec3 cara = t*vec3(0.79,0.43,0.18)+vec3(0.085,0.022,0.003);
	ALBEDO = FRONT_FACING ? cara : vec3(0.59,0.092,0.009);
}
"""

## Las coordenadas de reposo se interpolan con la piel. Las vetas no
## se deslizan al girar, respirar, cambiar de tamaño o caer de rodillas.
const FUNCIONES := """
uniform float orden_moura = -1.0;
uniform float desgaste_x = 0.0;
uniform float pulso_x = 0.0;
uniform float rescoldo_x = 1.0;
uniform float derrumbe_x = -1.0;
varying vec4 reposo_x;
void vertex(){
	reposo_x = CUSTOM0;
	float edad = desgaste_x - CUSTOM0.w;
	float borde = smoothstep(-0.15,0.0,edad)*(1.0-smoothstep(0.0,0.05,edad));
	VERTEX += NORMAL*(0.012*borde - 0.013*smoothstep(-0.02,0.05,edad));
}
vec3 veta_x(vec3 celda){
	vec3 q = fract(celda*vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yxz+33.33);
	return fract((q.xxy+q.yxx)*q.zyx);
}
// La diferencia entre los dos centros más próximos delimita las placas.
float fractura_x(vec3 p){
	vec3 celda = floor(p);
	vec3 f = fract(p);
	vec2 d = vec2(8.0);
	for(int z=-1;z<=1;z++){
		for(int y=-1;y<=1;y++){
			for(int x=-1;x<=1;x++){
				vec3 b = vec3(float(x),float(y),float(z));
				vec3 r = b + 0.16 + 0.68*veta_x(celda+b) - f;
				float l = dot(r,r);
				d = vec2(min(d.x,l),min(d.y,max(d.x,l)));
			}
		}
	}
	return sqrt(d.y)-sqrt(d.x);
}
"""
const ACABADO := """
	if (orden_moura >= 0.0){
		vec3 pos = reposo_x.xyz;
		float dist = length((pos-vec3(0.,1.12,0.19))*vec3(1.,0.74,0.82));
		float avance = (orden_moura-1.28)*0.86;
		float veta = sin(pos.y*36.0 + pos.x*17.0 + sin(pos.z*27.0)+sin(pos.y*18.0+pos.x*22.0));
		float savia = exp(-abs(veta)*10.0)*exp(-abs(avance+dist-0.98)*6.0);
		float luz = smoothstep(1.7,2.44,orden_moura);
		ALBEDO *= 0.45+0.55*luz;
		EMISSION *= 0.45+0.55*luz;
		EMISSION += vec3(0.35,1.08,0.043)*savia;
	}
	if (derrumbe_x >= 0.0){
		vec3 c = floor(reposo_x.xyz*vec3(4.0,3.0,4.0));
		float orden = (5.0-c.y)*0.14 + mod(dot(c,vec3(17.0,7.0,13.0)),11.0)*0.025;
		if (orden <= derrumbe_x) { discard; }
	}
	if (desgaste_x > 0.001 && emision_energia < 0.01){
		vec3 p = reposo_x.xyz;
		float brasa = smoothstep(1.05,1.94,desgaste_x);
		float secado = smoothstep(0.0,0.91,desgaste_x);
		float hoja = smoothstep(-0.025,0.055,t.g-t.r*0.86);
		float valor = dot(t.rgb,vec3(0.3,0.58,0.12));
		// El incendio se extiende del esternón hacia hombros, brazos y piernas.
		float distancia = length((p-vec3(0.0,1.12,0.15))*vec3(1.0,0.88,0.72));
		float fibra = sin(p.x*24.0+p.y*8.0+sin(p.z*18.0))*sin(p.y*18.0+p.z*23.0);
		float umbral = distancia*1.52+0.14*fibra+0.09*sin(p.y*40.0-p.x*11.0);
		float abierta = smoothstep(umbral-0.18,umbral+0.06,desgaste_x);
		float perdida = smoothstep(-0.01,0.045,desgaste_x-reposo_x.w);
		float carbon = max(perdida,abierta*(0.53+0.39*brasa));
		vec3 q = p*vec3(5.5,3.25,5.9);
		q += 0.14*sin(q.yzx*2.10+q.zxy)+0.028*sin(q.zxy*7.0+q.xyz);
		float grieta = fractura_x(q);
		float ancho = (0.024+0.026*brasa)*(1.0+0.25*fibra);
		float aa = clamp(fwidth(grieta)*0.46,0.008,0.058);
		float linea = 1.0-smoothstep(ancho-aa,ancho+aa,grieta);
		float borde = 1.0-smoothstep(0.01,0.14,grieta);
		float cara = 1.0-smoothstep(0.82,1.15,length((p-vec3(0.0,1.34,0.28))/vec3(0.135,0.16,0.14)));
		float ojos = cara*smoothstep(0.105,0.21,t.g-t.r);
		carbon *= 1.0-0.66*cara;
		float ascua = (1.0-0.94*cara)*secado*abierta*mix(1.0,0.26,hoja);
		float arde = 0.82+0.18*sin(pulso_x + p.y*4.5 + fibra);
		// En la segunda fase se conservan zonas vivas entre el ocre y el carbón.
		vec3 ocre = vec3(1.22,0.46,0.088)*valor;
		vec3 seca = mix(col,ocre,secado*mix(0.32,0.89,hoja));
		vec3 quemada = vec3(0.058,0.039,0.038)*(0.32+valor*2.5+0.14*fibra);
		vec3 piel = mix(seca,quemada,carbon);
		piel *= 1.0-0.63*borde*ascua;
		ALBEDO = piel*(1.0-plano);
		vec3 incandescente = vec3(1.0,0.115,0.009)*borde*borde*0.43;
		incandescente += vec3(1.9,0.33+0.18*brasa,0.018)*linea;
		float frente = 1.0-smoothstep(0.0,0.13,abs(desgaste_x-reposo_x.w));
		EMISSION = piel*plano + brillo*(1.0-0.80*carbon) + rescoldo_x*(
			incandescente*ascua*arde*(0.65+0.72*brasa) + vec3(0.55,0.075,0.005)*frente);
		EMISSION += rescoldo_x*secado*ojos*vec3(1.7,0.47,0.022);
	}
"""
