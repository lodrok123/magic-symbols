extends RefCounted
## Efectos locales del encuentro, sin colisiones ni daño adicional.
static func pieza(padre: Node, geo: Mesh, color: Color) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=geo
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=color
	n.material_override=mat
	padre.add_child(n)
	return n

static func halo(padre: Node, radio: float, color: Color) -> MeshInstance3D:
	var anillo:=TorusMesh.new()
	anillo.inner_radius=radio*.87
	anillo.outer_radius=radio
	anillo.rings=36
	anillo.ring_segments=6
	return pieza(padre,anillo,color)

static func mota(n: Node3D) -> void:
	var luz:=OmniLight3D.new()
	luz.light_color=Color("ffe299")
	luz.light_energy=1.6
	luz.omni_range=1.65
	n.add_child(luz)
	luz.position.y=.55
	var aro:=halo(n,.38,Color(1.7,1.35,.49,.82))
	aro.position.y=.14
	var tw:=aro.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tw.tween_property(aro,"scale",Vector3.ONE*1.35,.58)
	tw.tween_property(aro,"scale",Vector3.ONE,.58)

static var bruma: Shader
static func humo_suelo(n: MeshInstance3D, rastro: bool) -> ShaderMaterial:
	if bruma==null:
		bruma=Shader.new()
		bruma.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float intensidad = 1.;
uniform bool rastro;
uniform float semilla;
void fragment(){
	vec2 p=UV*2.-1.;
	float t=TIME*4.+semilla;
	float onda=sin(p.y*8.+t)*.05+sin(p.y*17.-t*1.6)*.035;
	float d=abs(p.x+onda);
	float niebla=.5+.24*sin(p.y*10.+p.x*5.-t)+.19*cos(p.x*11.+t*.73);
	float borde=smoothstep(.43,.79,d)*(1.-smoothstep(.79,1.,d));
	float foco=1.-smoothstep(.03,.24,d);
	if(rastro){
		ALBEDO=mix(vec3(.033,.005,.058),vec3(.39,.052,.23),niebla)+vec3(1.7,.28,.09)*borde*(.36+niebla);
		ALPHA=intensidad*(1.-smoothstep(.79,1.,d))*(1.-smoothstep(.51,1.,abs(p.y)))*.85;
	}else{
		ALBEDO=mix(vec3(.06,.018,.095),vec3(1.45,.42,.045),foco+.26*niebla)+vec3(.84,.9,1.)*smoothstep(.62,1.,intensidad)*foco;
		ALPHA=(1.-smoothstep(.22,1.,d))*(.62+niebla*.33+foco*.22);
	}
}
"""
	var mat:=ShaderMaterial.new()
	mat.shader=bruma
	mat.set_shader_parameter("rastro",rastro)
	mat.set_shader_parameter("semilla",float(n.get_instance_id()%71))
	n.material_override=mat
	return mat

static func estela(em: Node3D, frente: Vector3) -> void:
	var suelo:=PlaneMesh.new()
	suelo.size=Vector2(1.76,1.98)
	var huella:=pieza(em,suelo,Color.WHITE)
	huella.global_basis=Basis.looking_at(frente,Vector3.UP)
	huella.position.y=-.065
	var mat:=humo_suelo(huella,true)
	var tw:=huella.create_tween()
	tw.tween_interval(1.98)
	tw.tween_method(func(valor: float): mat.set_shader_parameter("intensidad",valor),1.,0.,.42)

static func brasas(m: Node, punto: Vector3, dir: Vector3) -> void:
	var geo:=BoxMesh.new()
	geo.size=Vector3(.058,.096,.065)
	for k in 12:
		var n:=pieza(m,geo,Color(2.2,.51+.14*(k%4),.09))
		n.global_position=punto+Vector3.UP*.56
		var fin:=punto+dir*.68+Vector3.RIGHT.rotated(Vector3.UP,k*2.4)*(.64+.25*(k%5))
		var tw:=n.create_tween()
		tw.tween_property(n,"global_position",fin.lerp(punto,.47)+Vector3.UP*(.83+.28*(k%4)),.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(n,"global_position",fin,.30+.04*(k%3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(n,"scale",Vector3.ONE*.05,.39)
		tw.tween_callback(n.queue_free)

static func velo(m: Node, punto: Vector3, dir: Vector3, atraer: bool) -> void:
	var geo:=SphereMesh.new()
	geo.radial_segments=12
	geo.rings=6
	var eje:=dir.cross(Vector3.UP)
	for k in 16:
		var n:=pieza(m,geo,Color(.012,.008,.024,.52))
		var a:=k*2.4
		var borde:=punto+(eje*cos(a)+Vector3.UP*sin(a))*(.62+.065*(k%5))+dir*(.75+.1*(k%4))
		if not atraer:
			borde=punto+Vector3.RIGHT.rotated(Vector3.UP,a)*(1.3+.33*(k%4))-Vector3.UP*.68
		n.global_position=borde if atraer else punto
		n.scale=Vector3.ONE*(.64 if atraer else .18)
		var tw:=n.create_tween().set_parallel()
		var dur:=.32+.045*(k%6)
		tw.tween_property(n,"global_position",punto if atraer else borde,dur).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(n,"scale",Vector3.ONE*(.14 if atraer else 1.28),dur)
		tw.tween_property(n.material_override,"albedo_color:a",0.,dur*.55).set_delay(dur*.45)
		tw.chain().tween_callback(n.queue_free)

static func garras(aviso: Node3D, p: Vector3, dir: Vector3, largo: float, ancho: float, dur: float) -> void:
	# La lógica del aviso y la ventana de esquiva siguen en AvisoAtaque3D.
	for hijo in aviso.get_children():
		if hijo is MeshInstance3D: hijo.hide()
	var lado:=dir.cross(Vector3.UP)
	for k in range(-1,2):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 18:
			var par:=PackedVector3Array()
			for q in 2:
				var u:float=(j+q)/18.
				var curva:=sin(PI*u)
				var centro:=dir*largo*u+lado*ancho*k*(.80+.13*curva)
				var radio:=ancho*(.08+.132*curva)
				par.append(centro-lado*radio)
				par.append(centro+lado*radio)
			for ix in [0,1,2,2,1,3]:
				st.set_uv(Vector2(float(ix%2),(j+floorf(float(ix)/2.))/18.))
				st.add_vertex(par[ix])
		var surco:=pieza(aviso,st.commit(),Color(1.42,.51,.1,.79))
		var mat:=humo_suelo(surco,false)
		mat.set_shader_parameter("intensidad",0.)
		surco.global_position=p+Vector3.UP*.092
		var tw:=surco.create_tween()
		tw.tween_method(func(valor: float): mat.set_shader_parameter("intensidad",valor),0.,1.,dur*.32).set_delay(dur*.64)

