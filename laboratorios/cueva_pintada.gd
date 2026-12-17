extends Node

var modo := -1
var cambios := []
var cartel := Label.new()
var variantes := {}
var tinta: Texture2D

const PIEDRA := """
uniform sampler2D tinta_b : repeat_enable, filter_linear_mipmap;
uniform vec2 raiz_b;
float pincel_b(vec2 q){
	vec2 t = vec2(q.x*.74-q.y*.67,q.y*.74+q.x*.67);
	float mancha = texture(tinta_b,t*.105).r;
	t.y += .11*mancha;
	float veta = texture(tinta_b,t*vec2(.129,.47)).r;
	float pelo = texture(tinta_b,t*vec2(.27,2.4)).r;
	return floor((mancha*.33+veta*.52+pelo*.15)*13.)/13.;
}
"""

const SUELO := """
	vec2 q_b = v_mundo.xz;
	float p_b = pincel_b(q_b);
	float isla_b = texture(tinta_b,q_b*.066).r;
	float musgo_b = smoothstep(.66,.735,isla_b+.32*(p_b-.5));
	musgo_b = max(musgo_b,smoothstep(.22,.62,texture(mascara_veg,mk_uv).r+.44*(p_b-.5)));
	vec3 roca_b = mix(vec3(.085,.124,.134),vec3(.31,.38,.41),p_b);
	roca_b = mix(roca_b,vec3(.07,.14,.037),musgo_b);
	vec2 corte_b = vec2(q_b.x*.57+q_b.y*.41,q_b.y*.83-q_b.x*.35);
	corte_b += vec2(isla_b,p_b)*.36;
	float plano_b = texture(tinta_b,floor(corte_b)*.121).r;
	vec2 borde_b = fract(corte_b);
	float junta_b = smoothstep(.0,.04,min(borde_b.x,borde_b.y));
	ALBEDO = mix(col,roca_b,.83)*vec3(.29,.50,.55)*(.09+1.58*p_b)*(.34+1.22*plano_b)*(.56+.44*junta_b);
	vec2 d_b = q_b-raiz_b;
	float reflejo_b = exp(-abs(d_b.x+.24*sin(d_b.y*3.))*.95-abs(d_b.y)*.33);
	float brillo_b = smoothstep(.46,.69,pincel_b(q_b*vec2(.95,1.56)));
	EMISSION = mix(vec3(.002,.012,.014),vec3(.004,.015,.003),musgo_b)*(.21+1.6*p_b)
		+ vec3(.002,.17,.15)*reflejo_b*(.12+brillo_b*1.6);
	vec2 fuego_b = d_b-vec2(-7.71,4.75);
	float calidez_b = exp(-abs(fuego_b.x-.27*fuego_b.y)*.86-abs(fuego_b.y)*.34);
	EMISSION += vec3(.32,.084,.004)*calidez_b*(.36+1.8*brillo_b);
	float contacto_b = .16+.84*smoothstep(.06,.68,d_pared);
	ALBEDO *= contacto_b;
	EMISSION *= contacto_b;
	k_hum = max(k_hum,.17+.5*brillo_b);
"""

const MURO := """
	vec3 w_b = combustion_pos;
	vec3 cara_b = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(cara_b,NORMAL)<0.) cara_b *= -1.;
	NORMAL = normalize(mix(NORMAL,cara_b,.46));
	float p_b = pincel_b(vec2(w_b.x+w_b.z*.81-w_b.y*.4,w_b.y*.65));
	float liquen_b = smoothstep(.68,.77,texture(tinta_b,w_b.xz*.096+w_b.y*.023).r+p_b*.13);
	ALBEDO = mix(a.rgb*vec3(.82,1.15,1.47),vec3(.095,.15,.043),liquen_b)*(.14+1.95*p_b);
	EMISSION += vec3(.003,.019,.027)*(.1+p_b);
"""

# Las losas se desfasan por hilada y cada cara tiene su propio tono.
const LOSAS := """
	vec2 t2 = vec2(q_b.x*.49-q_b.y*.26,q_b.y*.86+q_b.x*.24);
	t2 += (vec2(isla_b,p_b)-.5)*vec2(.31,.22);
	t2.x += fract(floor(t2.y)*.618)*.79;
	vec2 celda2 = floor(t2);
	float tono2 = textureLod(tinta_b,celda2*.137,0.).r;
	vec2 uv2 = fract(t2);
	vec2 borde2 = min(uv2,1.-uv2);
	float dist2 = min(min(borde2.x*1.65,borde2.y),borde2.x+borde2.y-.064);
	float bisel2 = smoothstep(.007,.036,dist2)*(1.-smoothstep(.036,.073,dist2));
	float junta2 = smoothstep(-.003,.022,dist2);
	float cara2 = .57+floor(tono2*7.)*.14;
	float marca2 = (.48+.98*p_b)*cara2*(.55+.45*junta2);
	vec3 laja2 = mix(vec3(.023,.055,.069),vec3(.069,.119,.132),tono2);
	laja2 *= marca2;
	laja2 += vec3(.034,.063,.071)*bisel2*step(.5,uv2.y)*p_b;
	musgo_b = smoothstep(.25,.91,musgo_b*.82+.65*(p_b-.34)+.14*(1.-junta2));
	ALBEDO = mix(laja2,vec3(.036,.075,.022)*(.15+1.6*p_b),musgo_b);
"""

const PERFIL := """
	vec3 pared2 = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float alto2 = smoothstep(1.,2.8,pared2.y);
	vec2 quiebro2 = sin(pared2.xz*1.6+pared2.zx*.72+pared2.y*2.1);
	VERTEX += inverse(mat3(MODEL_MATRIX))*vec3(quiebro2.x*.15*alto2,-.13*(1.-alto2),quiebro2.y*.19*alto2);
"""

const ESTRATOS := """
	float estrato2 = floor(pincel_b(vec2(w_b.x*.7-w_b.z*.5,w_b.y*.48))*6.)/6.;
	float base2 = smoothstep(1.02,1.76,w_b.y);
	float verdin2 = smoothstep(.52,.75,liquen_b*.41+estrato2*.66+.32*(1.-base2));
	ALBEDO = mix(ALBEDO*vec3(.71,1.,1.16)*(.52+1.28*estrato2),vec3(.058,.134,.036)*(.3+p_b),verdin2);
	EMISSION += vec3(.001,.012,.017)*estrato2;
	ALBEDO *= .38+.62*base2;
"""

const FONDO := """
	vec2 pared3 = vec2(w_b.x+.6*w_b.z,w_b.y);
	float falla3 = abs(fract(pared3.x*.65+pared3.y*.19+.24*estrato2)-.5);
	float sombra3 = smoothstep(.01,.12,falla3);
	float azur3 = smoothstep(.18,.84,estrato2+.15*cara_b.y);
	vec3 mineral3 = mix(vec3(.015,.043,.063),vec3(.087,.174,.198),azur3);
	ALBEDO = mix(ALBEDO,mineral3,.39*(1.-verdin2))*(.62+.38*sombra3);
	EMISSION *= .34+.72*azur3;
	EMISSION += vec3(.002,.011,.014)*azur3*base2;
"""

func cambio(obj, propiedad, valor, fase := 1) -> void:
	cambios.append([obj,propiedad,obj.get(propiedad),valor,fase])

func pintar(mat, suelo: bool, raiz: Vector2) -> void:
	if not mat is ShaderMaterial or mat.shader == null:
		return
	var base: Shader = mat.shader
	if not variantes.has(base):
		var codigo := base.code
		var ancla := "ALBEDO = col;" if suelo else "ALBEDO = a.rgb;"
		if not codigo.contains(ancla):
			return
		codigo = codigo.replace("void fragment()",PIEDRA+"\nvoid fragment()")
		if suelo:
			codigo = codigo.replace(ancla,SUELO).replace("nn.x * normal_fuerza","nn.x * .21 * normal_fuerza").replace("nn.y * normal_fuerza","nn.y * .21 * normal_fuerza")
		else:
			codigo = codigo.replace(" + brillo_extra;"," + brillo_extra;"+MURO)
		var sh := Shader.new()
		sh.code = codigo
		var nueva := Shader.new()
		if suelo:
			var inicio := codigo.find("vec3 roca_b")
			var fin := codigo.find("vec2 d_b",inicio)
			codigo = codigo.left(inicio)+LOSAS+codigo.substr(fin)
			codigo = codigo.replace("(.21+1.6*p_b)","(.24+1.7*p_b)*marca2")
		else:
			codigo = codigo.replace("combustion_pos = (MODEL_MATRIX",PERFIL+"combustion_pos = (MODEL_MATRIX")
			codigo = codigo.replace(MURO,MURO.replace("cara_b,.46","cara_b,.78")+ESTRATOS)
		nueva.code = codigo
		var fondo := nueva
		if not suelo:
			fondo = Shader.new()
			fondo.code = codigo.replace(ESTRATOS,ESTRATOS+FONDO)
		variantes[base] = [sh,nueva,fondo]
	cambio(mat,"shader",variantes[base],2)
	mat.set_meta("centro_b",raiz)

func _ready() -> void:
	while not get_parent().v4_listo:
		await get_tree().process_frame
	var lugar = get_parent()
	var lab = lugar._pc_lab
	var n := FastNoiseLite.new()
	n.frequency = .032
	n.fractal_octaves = 3
	tinta = ImageTexture.create_from_image(n.get_seamless_image(384,384))
	var raiz := Vector2(-500,-500)
	for h in lugar.v5_hitos:
		if h.tipo == "raiz":
			raiz = h.pos
	cambio(lugar._env,"ambient_light_color",Color("77bcca"))
	cambio(lugar._env,"ambient_light_energy",lugar._env.ambient_light_energy*1.32)
	for l in lugar.find_children("*","OmniLight3D",true,false):
		var c: Color = l.light_color
		var pos: Vector3 = l.global_position
		if Vector2(pos.x,pos.z).distance_to(raiz)<1.9 and c.g>c.r:
			var planta := c.b > c.g
			cambio(l,"light_color",Color("33ffdf"))
			cambio(l,"light_energy",l.light_energy*(1.12 if planta else 2.45))
			cambio(l,"omni_range",l.omni_range*(1. if planta else 1.4))
		elif l.find_parent("Antorcha_*") != null:
			cambio(l,"light_color",Color("ff8025"))
			cambio(l,"omni_range",l.omni_range*1.14)
	pintar(lab._mat,true,raiz)
	var vistos := {}
	for mi in lab._paredes:
		if not is_instance_valid(mi):
			continue
		var mat = mi.get_active_material(0)
		if not vistos.has(mat):
			vistos[mat] = true
			pintar(mat,false,raiz)
	print("Cueva pintada · materiales de muro ", vistos.size(), " · variantes ", variantes.size())
	var jardin := Node3D.new()
	add_child(jardin)
	jardin.visible = false
	cambio(jardin,"visible",true,2)
	var helecho = preload("res://arte/meshy/piezas/helecho_ancho.glb")
	for punto in [Vector3(-4.4,2.4,.15),Vector3(-3.3,1.65,.45),Vector3(3.35,1.8,.24),Vector3(6.7,1.8,.7),Vector3(-4.9,3.2,11.86),Vector3(4.85,3.1,11.94)]:
		var hoja = helecho.instantiate()
		jardin.add_child(hoja)
		hoja.rotation.y = punto.x*1.7
		var caja: AABB = lugar._caja(hoja,Transform3D.IDENTITY)
		hoja.scale *= punto.y/maxf(caja.size.x,caja.size.z)
		hoja.position = Vector3(raiz.x+punto.x,Terreno3D.alto_suelo-.07,raiz.y+punto.z)-Vector3(caja.get_center().x,caja.position.y,caja.get_center().z)*punto.y/maxf(caja.size.x,caja.size.z)
		for m in hoja.find_children("*","MeshInstance3D",true,false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var verde := StandardMaterial3D.new()
			verde.albedo_color = Color(.49,.72,.69)
			verde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			verde.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.material_overlay = verde
	var frondas = preload("res://laboratorios/frondas_cueva.gd").new()
	add_child(frondas)
	frondas.crear(raiz)
	frondas.visible = false
	cambio(frondas,"visible",true,3)
	var ramas = preload("res://laboratorios/raices_cueva.gd").new()
	add_child(ramas)
	ramas.crear(raiz,tinta)
	ramas.visible = false
	cambio(ramas,"visible",true,4)
	var capa := CanvasLayer.new()
	capa.layer = 90
	add_child(capa)
	capa.add_child(cartel)
	cartel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	cartel.offset_left = -258
	cartel.offset_right = 258
	cartel.offset_top = 10
	cartel.offset_bottom = 44
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(.035,.09,.10,.9)
	cartel.add_theme_stylebox_override("normal",fondo)
	poner(4)

func poner(v: int) -> void:
	modo = v
	for c in cambios:
		if not is_instance_valid(c[0]):
			continue
		if v>=2 and c[1]=="shader":
			c[0].shader = c[3][v-2]
			c[0].set_shader_parameter("tinta_b",tinta)
			c[0].set_shader_parameter("raiz_b",c[0].get_meta("centro_b"))
		else:
			c[0].set(c[1],c[3] if v>=c[4] else c[2])
	cartel.text = ["Original","Luz","Cueva Pintada 1","Cueva Pintada 2","Cueva Pintada 3"][v]+"  ·  B 2/3   J 1   O Original   Y Luz   U Ocultar"

func _input(e: InputEvent) -> void:
	if modo<0 or not e is InputEventKey or not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_B: poner(3 if modo==4 else 4)
		KEY_J: poner(4 if modo==2 else 2)
		KEY_O: poner(4 if modo==0 else 0)
		KEY_Y: poner(4 if modo==1 else 1)
		KEY_U: cartel.visible = not cartel.visible
		_: return
	get_viewport().set_input_as_handled()
