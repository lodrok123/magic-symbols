extends Node3D
## Unión de los muros y el firme. Las piedras bajas, hierbas y sombras son sólo visuales.
const Corrales = preload("res://escenas/monte_sumicio_corrales.gd")
const GRANITO = preload("res://arte/suelo_meshy/empedrado_sumicio_granito.png")
const NORMAL = preload("res://arte/suelo_meshy/empedrado_sumicio_granito_normal.png")
const RUIDO = """
float veta_ms(vec2 p){
	vec2 i=floor(p), u=fract(p);
	u=u*u*(3.0-2.0*u);
	vec4 s=fract(sin(dot(i,vec2(57.7,113.1))+vec4(0.,57.7,113.1,170.8))*4375.5);
	return mix(mix(s.x,s.y,u.x),mix(s.z,s.w,u.x),u.y);
}
"""
const FIRME = """
	// El ancho del paso limpio sigue el mapa. El musgo crece en las juntas y en las orillas.
	if(pm.z < 52.0 && pm.x < 51.0){
		vec2 aldea=pm.xz;
		float sombra_ms=1.;
		float entrada_ms=0.;
		for(int j=0;j<5;j++){
			vec2 local_ms=aldea-casas_ms[j].xy;
			float d_ms=length(local_ms);
			sombra_ms=min(sombra_ms,smoothstep(1.63,3.54,d_ms));
			entrada_ms=max(entrada_ms,(1.-smoothstep(.59,1.33,abs(local_ms.x)))*(1.-smoothstep(.66,1.92,abs(local_ms.y-2.9))));
		}
		float nube_ms=.58*veta_ms(aldea*.77)+.28*veta_ms(aldea*2.7)+.14*veta_ms(aldea*9.3);
		float cerca_ms=texture(mapa,c/lado).a;
		float pie_ms=1.-sombra_ms;
		float canto_ms=1.-smoothstep(.03,.89,cerca_ms+.5*(nube_ms-.5));
		float desgaste_ms=min(1.,.08+.91*canto_ms+.67*pie_ms)*(1.0-entrada_ms);
		float grieta_ms=1.-smoothstep(.08,.38,dot(losa,vec3(.27,.58,.15)));
		float mata_ms=smoothstep(.35,.76,nube_ms+.21*grieta_ms);
		vec3 tierra_ms=mix(vec3(.092,.058,.032),vec3(.068,.116,.047),mata_ms)*(.6+.65*nube_ms);
		col=mix(col,tierra_ms,w.a*min(.85,desgaste_ms*(.5+.72*mata_ms)));
		col=mix(col,col*vec3(.58,.78,.49),w.a*grieta_ms*mata_ms*.58);
		col*=mix(vec3(.70,.77,.78),vec3(1.05,1.02,.92),smoothstep(.22,.82,nube_ms));
		col*=1.-.56*pie_ms+.08*entrada_ms;
	}
"""
static func suelo(mat:ShaderMaterial, casas:Array) -> void:
	var codigo:=mat.shader.code
	if not codigo.contains("float q;") or casas.size()!=5:
		push_warning("Sumicio: revisar la capa de desgaste del empedrado")
		return
	var propio:=Shader.new()
	propio.code=codigo.replace("void fragment() {","uniform vec2 casas_ms[5];\n"+RUIDO+"void fragment() {").replace("float q;",FIRME+"\n	float q;")
	var centros:=PackedVector2Array()
	for casa in casas:
		centros.append(Vector2(casa.global_position.x,casa.global_position.z))
	mat.shader=propio
	mat.set_shader_parameter("casas_ms",centros)

var rng:=RandomNumberGenerator.new()
var losas:=SurfaceTool.new()

func _cara(a:Vector3,b:Vector3,c:Vector3,color:Color) -> void:
	var normal:=(b-a).cross(c-a).normalized()
	if normal.y<0.:
		normal=-normal
	for punto:Vector3 in [a,c,b]:
		losas.set_uv(Vector2(punto.x,punto.z)*.46)
		losas.set_color(color)
		losas.set_normal(normal)
		losas.add_vertex(punto)

func _laja(p:Vector3, ancho:float, fondo:float, h:float, ang:float, color:Color) -> void:
	var borde:=PackedVector3Array()
	var cima:=PackedVector3Array()
	var giro:=Basis(Vector3.UP,ang)
	for v in [Vector2(-.37,-.5),Vector2(.34,-.5),Vector2(.5,-.29),Vector2(.5,.32),Vector2(.26,.5),Vector2(-.31,.5),Vector2(-.5,.34),Vector2(-.5,-.22)]:
		var r:Vector3=giro*Vector3(v.x*ancho,0,v.y*fondo)*rng.randf_range(.85,1.06)
		borde.append(p+r+Vector3.UP*.009)
		cima.append(p+r*.84+Vector3.UP*h*rng.randf_range(.8,1.))
	for i in 8:
		var j:=(i+1)%8
		_cara(cima[j],cima[i],p+Vector3.UP*h,color)
		_cara(borde[i],cima[i],cima[j],color.darkened(.24))
		_cara(borde[i],cima[j],borde[j],color.darkened(.24))

func _planta(id:String, p:Vector3, ancho:float, alto:float, giro:float) -> void:
	var mi:Node3D
	var caja:AABB
	if id=="roca_musgo_p":
		mi=PiezaBosque3D.crear("roca_musgo_p")
		if mi==null:
			return
		caja=(mi as MeshInstance3D).get_aabb()
	else:
		var escena:=preload("res://arte/meshy/piezas/helecho_ancho.glb") if id=="helecho_ancho" else preload("res://arte/meshy/piezas/musgo_colgante.glb")
		mi=escena.instantiate()
		add_child(mi)
		caja=Corrales._caja(mi)
	var k:=ancho/maxf(.01,maxf(caja.size.x,caja.size.z))
	mi.scale=Vector3(k,alto/maxf(.01,caja.size.y),k)
	mi.rotation.y=giro
	var centro:=caja.get_center()
	centro.y=caja.position.y
	mi.position=p-mi.basis*centro
	if mi.get_parent()==null:
		add_child(mi)

func _casa(casa:Node3D,maq) -> void:
	var b:Node3D=maq.bisagra(casa)
	var umbral:=b.global_position+casa.global_basis.x*float(b.get_meta("medio_ancho",.45))
	var frente:=casa.global_basis.z.normalized()
	var lateral:=casa.global_basis.x.normalized()
	var radio:=umbral.distance_to(casa.global_position)
	
	for j in 4:
		var n:=2 if j<2 else 3
		for i in n:
			if j==3 and i==1:
				continue
			var p:=umbral+frente*(.21+j*.407)+lateral*((i-(n-1)*.5)*.54+rng.randf_range(-.075,.075))
			p.y=Corrales.suelo(p)
			_laja(p,.56,.45,.092-j*.012,rng.randf_range(-.15,.15),Color("b8ad95").lightened(rng.randf_range(0,.26)))
	for i in 38:
		var a:=.53+i*(TAU-1.06)/37.+rng.randf_range(-.045,.045)
		var lado:=frente*cos(a)+lateral*sin(a)
		var p:=casa.global_position+lado*(radio+rng.randf_range(.08,.32))
		p.y=Corrales.suelo(p)
		if absf(p.y-casa.global_position.y)>.33:
			continue
		_laja(p,rng.randf_range(.3,.68),rng.randf_range(.29,.55),rng.randf_range(.095,.26),a,Color("aaa98e").lightened(rng.randf_range(.01,.32)))
		# Mantener el musgo y los helechos por debajo de las jardineras del frente.
		var bajo_ventana:=cos(a)>.26
		if sin(a*3.1+casa.position.x)>.03:
			_planta("roca_musgo_p",p+lado*.13,.78,.15,a)
			if i%2==0:
				_planta("helecho_ancho",p+lado*.26,rng.randf_range(.55,1.08),rng.randf_range(.29,.62)*(.48 if bajo_ventana else 1.),a)
		if i%5==1:
			if bajo_ventana:
				_planta("musgo_colgante",p-lado*.05+Vector3.UP*.12,.49,.241,a)
			else:
				_planta("musgo_colgante",p-lado*.05+Vector3.UP*.35,.68,.57,a)

func montar(maq) -> void:
	rng.seed=8201
	losas.begin(Mesh.PRIMITIVE_TRIANGLES)
	for casa in maq.casas():
		_casa(casa,maq)
	# Bordes rotos en las curvas. Las piezas quedan al nivel de las juntas del suelo.
	for tramo in [[22.8,43.,22.9,37.],[29.8,42.7,29.4,36.],[29.4,36.,28.4,30.6],[27.2,26.5,29.7,22.3],[21.4,26.7,18.3,27.7],[15.4,28.,14.,30.6],[31.7,22.8,35.6,22.7],[20.7,33.7,22.2,35.4],[29.,27.8,32.4,28.],[26.5,26.1,25.9,25.6]]:
		var a:=Vector2(tramo[0],tramo[1])
		var b:=Vector2(tramo[2],tramo[3])
		var giro:=(b-a).angle()
		var n:=ceili(a.distance_to(b)*3.)
		for i in n:
			if rng.randf()<.28:
				continue
			var v:=a.lerp(b,float(i)/n)+Vector2.from_angle(giro+PI*.5)*rng.randf_range(-.32,.32)
			var p:=Vector3(v.x,0,v.y)
			p.y=Corrales.suelo(p)
			_laja(p,rng.randf_range(.23,.48),rng.randf_range(.24,.54),rng.randf_range(.046,.089),-giro+rng.randf_range(-.6,.6),Color("b4b198").lightened(rng.randf_range(.01,.36)))
			if i%4==0:
				_planta("roca_musgo_p",p,.67,.085,giro)
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=GRANITO
	mat.vertex_color_use_as_albedo=true
	mat.normal_enabled=true
	mat.normal_texture=NORMAL
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.95
	losas.generate_tangents()
	losas.set_material(mat)
	var m:=MeshInstance3D.new()
	m.mesh=losas.commit()
	add_child(m)
