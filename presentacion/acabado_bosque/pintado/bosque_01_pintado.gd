extends Node
## Estilo pintado del bosque. 17/12: de serie en los bosques (lo monta prueba_test2.gd con `comparar = false`). En el laboratorio
## Bosque01Pintado (`comparar = true`) enseña el cartel y las teclas para comparar; en el juego no (la B es la bolsa).
@export var comparar := true
const Cabana := preload("res://presentacion/acabado_bosque/pintado/pintura_cabana.gd")
const Pincel := preload("res://presentacion/acabado_bosque/pintado/cabana_pincel.gd")
const Detalle := preload("res://presentacion/acabado_bosque/pintado/cabana_detalle.gd")
const MATA := """
	float masa_b = sin(combustion_pos.x*4.6+combustion_pos.z*2.7)*cos(combustion_pos.z*4.3-wy*2.);
	VERTEX.xz *= vec2(1.13,.94)+.09*masa_b;
	VERTEX.y = caja_y.x+(VERTEX.y-caja_y.x)*(.87+.13*masa_b);
"""
const ROCA := """
	vec3 nb = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	vec2 veta_b = manchas_casa(vec2(po.x+.56*po.z,po.y-.71*po.z+.19*po.x));
	float plano_b = dot(nb,vec3(-.69,.55,.23))+.3*(veta_b.x-.5)+.055*veta_b.y;
	vec3 tono_b = mix(vec3(.048,.065,.09),vec3(.17,.15,.13),smoothstep(.10,.19,plano_b));
	tono_b = mix(tono_b,vec3(.33,.24,.14),smoothstep(.55,.65,plano_b));
	float musgo_b = smoothstep(.66,.79,nb.y*.43+.61*veta_b.x+.07*veta_b.y);
	tono_b = mix(tono_b,vec3(.09,.14,.023)*(.7+.6*veta_b.y),musgo_b);
	a.rgb = mix(a.rgb,tono_b,.68);
"""
const CLARO := """
uniform sampler2D trazo : repeat_enable, filter_linear_mipmap;
vec3 claro(vec2 p,float camino){
	vec2 q = vec2(p.x*.76-p.y*.65,p.x*.65+p.y*.76);
	float masa = textureLod(trazo,q*vec2(.024,.046),0.).r;
	float hoja = textureLod(trazo,p*.12,0.).r;
	float dosel = textureLod(lab_mapa,p/(celda*lado),0.).a;
	float sol = smoothstep(.45,.56,masa*.78+hoja*.22-.09*dosel+.042*camino);
	vec3 sombra = mix(vec3(.32,.54,.69),vec3(.62,.67,.83),camino);
	sombra *= mix(vec3(1.),vec3(.56,.74,.91),dosel);
	return mix(sombra,mix(vec3(1.04,.96,.84),vec3(1.30,1.06,.96),camino),sol);
}
"""
@onready var lugar = get_parent()
const SENDA := """
	// El gradiente del camino da la dirección transversal. En los cruces se pierde
	// la dirección, así que allí se usan manchas cortas sin una orientación dominante.
	vec2 uv4 = pm_real/(celda*lado);
	vec2 paso4 = vec2(.48/lado,0.);
	vec2 grad4 = vec2(texture(lab_mapa,uv4+paso4).g-texture(lab_mapa,uv4-paso4).g,
		texture(lab_mapa,uv4+paso4.yx).g-texture(lab_mapa,uv4-paso4.yx).g);
	vec2 base4 = pm_real + vec2(lab.r,lab.b)*.32;
	float trazo4 = mix(texture(trazo,base4*vec2(.09,.31)).r,texture(trazo,base4*vec2(.31,.09)).r,
		smoothstep(-.24,.24,abs(grad4.x)-abs(grad4.y)));
	float ancho4 = texture(trazo,base4*.085).r;
	float marca4 = smoothstep(.44,.60,trazo4*.68+ancho4*.32);
	float senda4 = smoothstep(.14,.81,max(lab.g,w.b));
	vec3 lavado4 = mix(vec3(.77,.85,.89),vec3(.94,.88,.87),senda4);
	vec3 pintura4 = claro(pm_real,senda4)*lavado4*(.94+.16*marca4);
	col *= mix(vec3(1.),pintura4,(1.-w.a)*apaga);
"""
const VERDE := """
	float follaje4 = smoothstep(.0,.08,a.g-a.b)*smoothstep(-.055,.03,a.g-a.r);
	vec2 p4 = vec2(po.x-.6*po.z,po.y+.38*po.x+.55*po.z);
	vec2 manchas4 = manchas_casa(p4*.67);
	float cara4 = smoothstep(.46,.69,manchas4.x+.07*manchas4.y);
	vec3 jade4 = mix(vec3(.33,.56,.67),vec3(.81,.84,.72),cara4);
	a.rgb *= mix(vec3(1.),jade4,follaje4);
"""
var cuarta := {}
var filtro4: Shader
var redondos := {}
var hojas := preload("res://presentacion/acabado_bosque/pintado/hoja_grande_bosque.gd").new()
var ocultos := false
var detalle := Detalle.new()
var cambios := {}
var pantalla: ShaderMaterial
var filtro: Shader
var lente: CameraAttributes
var modo := 0
var preferido := 4
var listo := false
var cartel := Label.new()

func _ready() -> void:
	await get_tree().process_frame
	var bosque = lugar._acabado_bosque
	while is_instance_valid(bosque) and not bosque.hecho:
		if not is_inside_tree(): return        # 31/12 (MS-1067): se sale del nivel con el acabado a medio hacer
		await get_tree().process_frame
	if not is_instance_valid(bosque) or not bosque.listo or lugar._mat_suelo == null or bosque.diorama == null or bosque.diorama.acabado == null:
		if comparar:
			push_error("No se pudo preparar el acabado de Bosque 01")
		return
	detalle.textura = bosque.luz.ruido
	lente = lugar._camara.attributes
	for mat in bosque.materiales:
		var codigo: String = mat.shader.code
		if mat == lugar._mat_suelo:
			# Las máscaras del mapa sustituyen a las coordenadas del claro de la cabaña.
			var suelo := Cabana.SUELO.replace("vf.g","lab.r").replace("v4_senda","lab.g").replace("v4_f","(1.-w.a)*apaga")
			codigo = codigo.replace("col *= iluminacion_v8(pm_real);",suelo)
		else:
			codigo = codigo.replace("tinte *= iluminacion_v8(origen.xz);","tinte *= claro(origen.xz,0.)*vec3(.89,.94,1.);")
		var inicio := "void vertex()" if codigo.contains("void vertex()") else "void fragment()"
		_guardar(mat,codigo.replace(inicio,CLARO+inicio))
		var nuevo: String = mat.shader.code
		nuevo = nuevo.replace("col *= iluminacion_v8(pm_real);",SENDA).replace("tinte *= iluminacion_v8(origen.xz);","tinte *= claro(origen.xz,0.)*vec3(.71,.81,.88);")
		var sh4 := Shader.new()
		sh4.code = nuevo.replace(inicio,CLARO+inicio)
		cuarta[mat] = sh4
	var matas := {}
	for mi in lugar._props.find_children("lote_arbusto*","MultiMeshInstance3D",true,false):
		matas[mi.material_override] = true
		var mesh: Mesh = mi.multimesh.mesh
		for i in mesh.get_surface_count():
			matas[mesh.surface_get_material(i)] = true
	for m in lugar._materiales_copas:
		if not matas.has(m):
			detalle._registrar(m,m.shader,Detalle.BOSQUE,"bosque")
	for m in matas:
		if m is ShaderMaterial:
			detalle._registrar(m,m.shader,Detalle.BOSQUE,"mata")
			if detalle.nuevos.has(m):
				var sh: Shader = detalle.nuevos[m]
				if not sh.code.contains("float masa_b"):
					sh.code = sh.code.replace("vy = VERTEX.y;","vy = VERTEX.y;"+MATA)
	for m in lugar._contacto_rocas:
		detalle._registrar(m,m.shader,ROCA,"granito")
	var grupos := {}
	for mi in lugar._props.find_children("*","MultiMeshInstance3D",true,false):
		if mi.multimesh == null:
			continue
		var id := String(mi.multimesh.get_meta("modelo_bosque",""))
		if id in ["arbol_redondo","arbol_redondo_2","arbusto"]:
			redondos[mi] = mi.visible
			var grupo := "árbol" if id.begins_with("arbol") else "mata"
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				grupos[grupo] = grupos.get(grupo,0)+mi.multimesh.instance_count
	print("Lotes redondos ",grupos)
	var cache := {}
	for m in detalle.nuevos:
		var anterior: Shader = detalle.nuevos[m]
		if not anterior.code.contains("float verde_c"):
			continue
		if not cache.has(anterior):
			var sh4 := Shader.new()
			sh4.code = anterior.code.replace("ALBEDO = a.rgb;",VERDE+"\n ALBEDO = a.rgb;").replace("(.085+.115*abanico)","(-.12+.14*abanico)").replace("(.87+.13*masa_b)","(.71+.16*masa_b)").replace("vec2(1.13,.94)","vec2(1.02,.78)")
			cache[anterior] = sh4
		cuarta[m] = cache[anterior]
	print("Bosque pintado ",detalle.familias," suelo y hierba ",cambios.size())
	pantalla = bosque.diorama.acabado
	var color := pantalla.shader.code.replace("niebla*0.32","niebla*0.055").replace("haz*paso*0.34","haz*paso*0.065")
	color = color.replace("float y = dot(c,",Cabana.COLOR+"\n float y = dot(c,")
	_guardar(pantalla,color)
	filtro = Shader.new()
	filtro.code = color.replace("void fragment()",Pincel.PARAM+"void fragment()").replace("c = suma/peso;","c = aguada(SCREEN_UV,SCREEN_PIXEL_SIZE,suma/peso);")
	# Reducir el verde lima también en las variantes de borde que no usan Ocluso3D.
	var verdes := """
		float verde4 = smoothstep(.045,.15,c.g-c.b)*smoothstep(.0,.13,c.g-c.r);
		c = mix(c,c*vec3(.85,.83,.94)+vec3(.009,.012,.021),verde4);
	"""
	for base in [cambios[pantalla][1],filtro]:
		var ajustado := Shader.new()
		ajustado.code = base.code.replace("float valor =",verdes+"float valor =")
		if base == filtro:
			filtro4 = ajustado
		else:
			cuarta[pantalla] = ajustado
	var capa := CanvasLayer.new()
	capa.layer = 90
	add_child(capa)
	capa.add_child(cartel)
	cartel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	cartel.offset_left = -302
	cartel.offset_right = 302
	cartel.offset_top = 10
	cartel.offset_bottom = 44
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(.035,.09,.10,.9)
	fondo.set_corner_radius_all(8)
	cartel.add_theme_stylebox_override("normal",fondo)
	lugar._props.add_child(hojas)
	hojas.preparar(lugar,VERDE)
	cartel.visible = comparar
	listo = true
	poner(6)
	# El laboratorio conserva sus comparaciones P1–P5. La partida usa el acabado completo.
	if not comparar and OS.get_environment("MS_BOSQUE_V9") != "0":
		var acabado := preload("res://presentacion/acabado_bosque/pintado/bosque.gd").new()
		acabado.name = "BosqueV9"
		add_child(acabado)
		acabado.iniciar(lugar, self)

func _guardar(mat: ShaderMaterial, codigo: String) -> void:
	var sh := Shader.new()
	sh.code = codigo
	cambios[mat] = [mat.shader,sh]

func poner(n: int) -> void:
	if n != 0:
		preferido = n
	if (mini(n,4)+1)/2 != (mini(modo,4)+1)/2:
		detalle.aplicar(n!=0)
		lugar._camara.attributes = lente if n==0 else lugar._acabado_bosque.diorama.referencia
		for mat in cambios:
			if mat != pantalla:
				mat.shader = cuarta[mat] if n>=3 else cambios[mat][int(n!=0)]
				if n!=0:
					mat.set_shader_parameter("trazo",detalle.textura)
		if n>=3:
			for mat in cuarta:
				if not cambios.has(mat):
					mat.shader = cuarta[mat]
					mat.set_shader_parameter("pincel_casa",detalle.textura)
	pantalla.shader = [cambios[pantalla][0],cambios[pantalla][1],filtro,cuarta[pantalla],filtro4,cuarta[pantalla],filtro4][n]
	modo = n
	hojas.visible = n>=5 and not ocultos
	for mi in redondos:
		mi.visible = redondos[mi] and n<5 and not (ocultos and n>=3)
	cartel.text = ["Original","P3","P3 + filtro","P4","P4 + filtro","P5","P5 + filtro"][modo]+(" sin copas" if ocultos and n>=3 else "")+" · B P4/P5 · K P3 · N Original · Y Filtro · L Copas · U Ocultar"

func _process(_delta: float) -> void:
	if modo not in [2,4,6] or not is_instance_valid(lugar._jugador):
		return
	var cam: Camera3D = lugar._camara
	var pies: Vector3 = lugar._jugador.global_position
	var tam := get_viewport().get_visible_rect().size
	var centro := cam.unproject_position(pies+Vector3.UP*.58)/tam
	pantalla.set_shader_parameter("reserva_pj",Vector3(centro.x,centro.y,maxf(.026,absf(cam.unproject_position(pies).y/tam.y-centro.y)*1.44)))

func _input(e: InputEvent) -> void:
	if not listo or not comparar or not e is InputEventKey or not e.pressed or e.echo or e.ctrl_pressed or e.alt_pressed:
		return
	match e.keycode:
		KEY_B:
			ocultos = false
			poner(modo-2 if modo>=5 else 5 if modo in [1,3] else 6)
		KEY_K: poner(1 if modo in [3,5] else 2)
		KEY_N: poner(preferido if modo==0 else 0)
		KEY_Y: poner([6,2,1,4,3,6,5][modo])
		KEY_L:
			ocultos = not ocultos
			poner(modo if modo>=3 else 4)
		KEY_U: cartel.visible = not cartel.visible
		_: return
	get_viewport().set_input_as_handled()
