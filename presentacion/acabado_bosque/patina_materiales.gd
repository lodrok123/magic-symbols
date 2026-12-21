extends Node
## Ensayo de acabados. Se conservan las texturas originales y el relieve.
const ATLAS = preload("res://presentacion/acabado_bosque/pintado/pinceles.png")
const PARAM = """
uniform sampler2D trazo_fraga : filter_linear_mipmap,repeat_enable;
uniform float sol_fraga=1.;
"""
const PINTURA = """
	{
	vec3 pf=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 nf=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec2 uvf=pf.xz+vec2(.41,-.74)*pf.y;
	vec4 mancha=texture(trazo_fraga,uvf*vec2(.075,.112));
	vec4 pigmento=texture(trazo_fraga,uvf*vec2(.34,.59)+mancha.r*.041);
	float golpe=.52*mancha.r+.48*pigmento.r;
	float bisel=smoothstep(.03,.25,1.-max(max(abs(nf.x),abs(nf.y)),abs(nf.z)));
	float cara=dot(nf,normalize(vec3(-.72,.79,-.26)));
	float calidez=smoothstep(.28,.65,.41*mancha.r+.24*pigmento.r+.32*cara+.13*sin(uvf.x*.88-uvf.y*1.16));
	float sol=calidez*sol_fraga;
	float valor_f=dot(ALBEDO,vec3(.27,.58,.15));
	float luz_f=mix(valor_f,floor(valor_f*18.+.5)/18.,.32);
	vec3 plano_frio=vec3(.46,.61,.88);
	vec3 plano_sol=vec3(1.64,1.15,.66);
	vec3 color_f=mix(plano_frio,plano_sol,sol);
	// Los sillares conservan el color de la piedra en los cantos.
	float musgo_f=smoothstep(.012,.065,ALBEDO.g-ALBEDO.r);
	vec3 base_f=mix(ALBEDO,luz_f*color_f,.81);
	base_f=mix(base_f,ALBEDO*mix(vec3(.41,.84,.83),vec3(1.3,1.32,.42),sol),musgo_f);
	float verdin_f=smoothstep(.53,.78,pigmento.r*.49+mancha.g*.51+.28*musgo_f);
	base_f=mix(base_f,base_f*vec3(.56,1.06,.53),verdin_f*.36*(1.-bisel));
	base_f*=.81+.36*smoothstep(.31,.59,golpe);
	base_f+=vec3(.09,.056,.026)*bisel*sol;
	ALBEDO=base_f;
	EMISSION+=sol*base_f*vec3(.22,.15,.076);
	}
"""
const TABLAS = """
	{
	vec3 pos_f=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 veta_f=vec2(pos_f.x+pos_f.z,pos_f.y+.13*pos_f.z);
	float corte_f=texture(trazo_fraga,veta_f*vec2(.56,.14)).r;
	float area_f=texture(trazo_fraga,veta_f*.121).r;
	float sol_f=sol_fraga*smoothstep(.23,.66,.68*area_f+.32*corte_f);
	float fibra_f=smoothstep(.28,.63,corte_f);
	float madera_f=.42+.58*smoothstep(-.01,.065,ALBEDO.r-ALBEDO.b);
	vec3 cobre_f=mix(vec3(.87,.64,.58),vec3(1.59,1.13,.77),sol_f);
	vec3 laja_f=mix(vec3(.42,.64,.97),vec3(.96,1.14,1.24),sol_f);
	vec3 tinta_f=mix(laja_f,cobre_f,madera_f);
	ALBEDO*=mix(vec3(1.),tinta_f,.85)*(.82+.33*fibra_f);
	EMISSION+=ALBEDO*sol_f*vec3(.18,.112,.054);
	}
"""
var cambios:={}
var capa:Control
var shaders:={}
var ultima:=-1.
const VELADURA="""
shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D vista:hint_screen_texture,filter_linear,repeat_disable;
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 c=textureLod(vista,uv,0.).rgb;
	vec3 suma=c;
	float peso=1.;
	for(int i=0;i<6;i++){
		float a=float(i)*1.0472;
		vec2 delta=vec2(2.35*cos(a)+.77*sin(a),1.52*sin(a));
		vec3 vecino=textureLod(vista,uv+delta*SCREEN_PIXEL_SIZE,0.).rgb;
		float w=1.-smoothstep(.043,.23,distance(c,vecino));
		suma+=vecino*w;
		peso+=w;
	}
	c=mix(c,suma/peso,.83);
	float y=dot(c,vec3(.23,.66,.11));
	float sombra=1.-smoothstep(.16,.53,y);
	float verde=smoothstep(.02,.16,c.g-c.r)*smoothstep(.01,.20,c.g-c.b);
	c*=mix(vec3(1.),vec3(.82,.93,1.05),verde);
	c=mix(c,c*vec3(.61,.86,1.07)+vec3(.009,.028,.043),sombra);
	c+=vec3(.067,.029,-.028)*smoothstep(.5,.91,y);
	c*=1.-.21*smoothstep(.10,.51,dot(uv-.5,uv-.5));
	COLOR=vec4(clamp(c,0.,1.),1.);
}
"""
func aplicar(m:ShaderMaterial,bloque:String):
	if cambios.has(m) or not m.shader:return
	var original:=m.shader
	var clave:=str(original.get_instance_id())+"_"+str(bloque.hash())
	if not shaders.has(clave):
		var s:=original.code
		var fin:=s.find("void light(")
		if fin<0:fin=s.length()
		var corte:=s.rfind("}",fin-1)
		if corte<s.find("void fragment(") or not s.contains("shader_type spatial;"):return
		var sh:=Shader.new()
		sh.code=s.insert(corte,bloque).replace("shader_type spatial;","shader_type spatial;"+PARAM)
		shaders[clave]=sh
	cambios[m]=original
	m.shader=shaders[clave]
	m.set_shader_parameter("trazo_fraga",ATLAS)
func montar(lugar,modo):
	var ruina:bool=modo=="ruina"
	var raiz=lugar.get_node("Gondemunde") if ruina else lugar
	for n in raiz.find_children("*","MeshInstance3D",true,false):
		if not n.mesh:continue
		if not ruina:
			var ruta:=str(n.get_path())
			if not (ruta.contains("/cab_") or ruta.contains("_cab_")) or ruta.contains("cab_cofre"):continue
		for i in n.mesh.get_surface_count():
			var m=n.get_active_material(i)
			if not m is ShaderMaterial or not m.shader:continue
			var s:String=m.shader.code
			if ruina:
				if s.contains("varying vec3 piedra_p;"):aplicar(m,PINTURA)
				elif s.contains("uniform sampler2D madera") and s.contains("clase<2.5"):aplicar(m,TABLAS)
			elif s.contains("ALBEDO = a.rgb;") or s.contains("ALBEDO = col;"):
				var piedra:bool=str(n.get_path()).contains("muro") or str(n.get_path()).contains("esquinal")
				if str(n.get_path()).contains("tejado") or str(n.get_path()).contains("pizarra"):
					aplicar(m,TABLAS.replace("mix(laja_f,cobre_f,madera_f)","laja_f*vec3(.78,.89,1.01)"))
				else:
					aplicar(m,PINTURA if piedra else TABLAS)
	# Dentro del bosque ya hay un suelo y una pasada de color para todo el nivel.
	if modo=="puesto":
		ultima=-1.
		_process(0.)
		print("Materiales del puesto: ",cambios.size())
		return
	if not ruina and lugar._mat_suelo is ShaderMaterial:
		aplicar(lugar._mat_suelo,PINTURA.replace("luz_f*color_f,.81","luz_f*color_f,.54").replace("1.64,1.15,.66","1.08,.91,.76"))
	var rect:=ColorRect.new()
	capa=rect
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var filtro:=ShaderMaterial.new()
	filtro.shader=Shader.new()
	filtro.shader.code=VELADURA
	rect.material=filtro
	ultima=-1.
	_process(0.)
	print("PÁTINA ",modo," materiales ",cambios.size()," shaders ",shaders.size())
func _process(_delta):
	var k:=1.-CicloDia3D.noche_k(CicloDia3D.HORA)
	if absf(ultima-k)<.02:return
	ultima=k
	for m in cambios:m.set_shader_parameter("sol_fraga",k)
func restaurar():
	if capa:capa.visible=false
	for m in cambios:m.shader=cambios[m]
	cambios.clear()

# El comparador y la escena pintada de laboratorio gestionan sus propios efectos.
func _ready() -> void:
	if name!="MaterialesCabana" or DisplayServer.get_name()=="headless":return
	var lugar=get_parent()
	if lugar.has_node("AcabadoMateriales") or lugar.has_node("Pintura") and lugar.nivel=="CabanaGuardabosques":
		return
	if not lugar.is_node_ready():await lugar.ready
	while not Niveles._lista(get_tree(),lugar):
		await get_tree().process_frame
	montar(lugar,"puesto" if lugar.nivel=="BosqueCabana" else "casa")

func _exit_tree() -> void:
	if name=="MaterialesCabana":restaurar()

