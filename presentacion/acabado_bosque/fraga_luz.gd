extends Node
## Acabado común de la Fraga. Cada bosque aporta su propia máscara de sendas y
## el atlas de pinceladas de BosqueV9. Sin luces ni pasadas de pantalla nuevas.
const SUELO := """
		// El ocre se limita a las rutas de tierra seca. La luz se rompe
		// en manchas a escala de copa y en trazos a escala de hoja.
		float pincel_f = santuario_f ? .48*punta2.r+.32*mancha2.r+.20*pincel2.g : .23*punta2.r+.52*mancha2.r+.10*pincel2.g+.055;
		float paso_f = smoothstep(.16,.76,sol_l+.5*(pincel_f-.46)+.34*deriva.x);
		
		// Pinceladas oblicuas fijas en el terreno. Variar la huella por hilera.
		vec2 huella_f=mat2(vec2(.82,.57),vec2(-.57,.82))*pm_real*vec2(3.76,5.21);
		huella_f+=.44*(punta2.rg-.5);
		huella_f.x+=.5*mod(floor(huella_f.y),2.);
		vec2 centro_f=floor(huella_f);
		float tinta_f=fract(sin(dot(centro_f,vec2(31.7,86.3)))*314.12);
		vec2 filo_f=abs(fract(huella_f)-.5);
		float trazo_f=1.-smoothstep(.44,.55,max(max(filo_f.x,filo_f.y),.72*(filo_f.x+filo_f.y)));
		float brocha_f=(tinta_f-.5)*trazo_f;
		// La orilla invade la senda en lenguas de hierba, dejando libre el centro.
		vec2 ondula_f=vec2(sin(pm_real.y*.89+pm_real.x*.32),cos(pm_real.x*.78-pm_real.y*.31));
		vec2 quiebro_f=.47*ondula_f+.78*(mancha2.rg-.5)+.28*(punta2.rg-.5);
		vec2 muestra_f=u7+quiebro_f/(celda*lado);
		vec4 terreno_f=texture(mapa,muestra_f);
		float via_f=max(texture(lab_mapa,muestra_f).g,terreno_f.b+terreno_f.g);
		// El tapiz vegetal solo avanza desde un margen de hierba cercano.
		vec2 radio_f=vec2(1.02/lado,0.);
		float orilla_f=max(max(texture(mapa,muestra_f+radio_f).r,texture(mapa,muestra_f-radio_f).r),
			max(texture(mapa,muestra_f+radio_f.yx).r,texture(mapa,muestra_f-radio_f.yx).r));
		float lim_f=max(max(via_f,camino3+w.g),max(sol_l,sf7.b));
		float lengua_f=.26*sin(pm_real.x*1.17+pm_real.y*.94)+.21*cos(pm_real.y*1.63-pm_real.x*.86);
		float tierra_f=max(via_f,.88*sol_l)+lengua_f+.62*(pincel_f-.52)+.23*brocha_f;
		float borde_f=smoothstep(.18,.67,lim_f)*(1.-smoothstep(.41,.89,tierra_f));
		float erosion_f=orilla_f+.75*lengua_f+.7*(mancha2.g-.5)+.46*brocha_f;
		float invade_f=smoothstep(.51,1.08,erosion_f)*smoothstep(.2,.72,w.g+w.b);
		borde_f=max(borde_f,invade_f);
		paso_f=mix(paso_f,smoothstep(.29,.83,tierra_f),.76*smoothstep(.16,.54,lim_f))*(1.-.84*invade_f);
		float mancha_f=.36+.19*sin(pm_real.x*1.35-pm_real.y*.82)
			+.18*sin(pm_real.y*1.92+pm_real.x*.54)+.63*(pincel_f-.44)+.16*grano_s+.25*brocha_f;
		// Desfase por la inclinación del sol entre las copas y el camino.
		vec2 luz_xz=pm_real+vec2(2.4,-1.65);
		float ventana_f=smoothstep(.34,1.12,sin(luz_xz.x*.61-luz_xz.y*.41)+.57*cos(luz_xz.y*.93+luz_xz.x*.28));
		float sol_f=smoothstep(.55,.78,mancha_f+.14*paso_f)*mix(.075,.91,ventana_f);
		sol_f*=mix(.12,1.,sol_fraga);
		// Rebote difuso en la tierra para que el camino siga visible a contraluz.
		float huella_luz_f=.76+.72*brocha_f+.24*(mancha2.r-.44);
		vec3 rebote_f=mix(vec3(.008,.025,.009),vec3(.102,.054,.022),paso_f);
		float seco_f = santuario_f ? (1.-sala_ms*.9)*(1.-ruina_l*.68)*(1.-entrada_ms) : .74;
		vec3 ocre_f = mix(vec3(.109,.058,.031),vec3(.36,.185,.071),smoothstep(.31,.60,pincel_f+.22*brocha_f));
		vec3 hierba_f = pintura7*vec3(.89,1.14,.91)+vec3(.007,.021,.012);
		vec3 base_f = mix(hierba_f,ocre_f,paso_f*.78)*(1.+.53*brocha_f);
		base_f *= mix(vec3(.65,.75,.93),santuario_f ? vec3(1.69,1.39,1.04) : vec3(1.11,1.05,1.),sol_f);
		base_f*=mix(vec3(.71,.81,.94),vec3(1.),ventana_f);
		base_f*=mix(vec3(.64,.83,1.08),vec3(1.),sol_fraga);
		vec3 ribazo_f=mix(vec3(.021,.069,.042),vec3(.113,.198,.039),smoothstep(.26,.65,pincel_f+.34*brocha_f));
		base_f=mix(base_f,ribazo_f*(.79+.69*sol_f),borde_f*.94);
		// La senda de los bosques de la ruta con la hierba en focos: tierra algo más clara y cálida (senda_f = 0 en los demás).
		float senda_m=senda_f*smoothstep(.20,.70,texture(lab_mapa,muestra_f).g+.22*(pincel_f-.5))*(1.-.45*borde_f);
		base_f=mix(base_f,vec3(.50,.31,.12)*(.80+.40*pincel_f+.32*brocha_f),senda_m*.85);
		EMISSION+=senda_m*vec3(.085,.053,.020)*(.80+.45*pincel_f+.5*brocha_f);
		float guijo_f=smoothstep(.89,.97,tinta_f)*trazo_f*paso_f;
		base_f=mix(base_f,vec3(.23,.18,.12)*(.75+.72*sol_f),guijo_f*.52);
		if(torcido_f){
			base_f=mix(base_f*vec3(.53,.44,.53),vec3(.05,.037,.075),.28);
			rebote_f*=vec3(.64,.45,.69);
			sol_f*=.32;
		}
		pintura7 = mix(pintura7,base_f,mix(seco_f,1.,invade_f*seco_f));
		EMISSION+=(1.-sol_fraga)*seco_f*seco2*paso_f*vec3(.009,.015,.022)*huella_luz_f;
		EMISSION+=sol_fraga*seco2*seco_f*rebote_f*huella_luz_f*(1.-.75*sol_f)*(santuario_f ? 1. : .19);
		EMISSION+=sol_fraga*seco2*seco_f*paso_f*sol_f*vec3(.405,.252,.058)*(.81+brocha_f)*(santuario_f ? 1. : .09);
		EMISSION += sol_fraga*seco2*seco_f*sol_f*base_f*(santuario_f ? vec3(1.16,.93,.34) : vec3(.19,.132,.066));
"""
const COPA := """
		float frente_f = dot(normalize(mat3(INV_VIEW_MATRIX)*NORMAL),vec3(-.62,.66,-.42));
		float golpe_f = .58*tinta8.r+.42*hoja8.r;
		float tono_f = .23*frente_f+.35*alto8+.21*claro8+.54*(golpe_f-.5)+.22*(sem8-.5);
		vec3 hoja_f = mix(vec3(.012,.065,.073),vec3(.048,.205,.117),smoothstep(.18,.32,tono_f));
		hoja_f = mix(hoja_f,vec3(.215,.47,.09),smoothstep(.50,.61,tono_f));
		hoja_f = mix(hoja_f,vec3(.92,.87,.13),smoothstep(.73,.82,tono_f));
		verde8 = mix(verde8,hoja_f,.9);
"""
const AIRE := """
	float sesgo_f = SCREEN_UV.x-.49*SCREEN_UV.y;
	float abertura_f = fract((centro_bosque.x-.31*centro_bosque.y)*.038);
	float eje_f = (sesgo_f-.23)*1.8+abertura_f;
	float franja_f = abs(fract(eje_f)-.5);
	float rayos_f = (1.-smoothstep(.025,.16,franja_f))*.058
		+(1.-smoothstep(.005,.032,abs(franja_f-.072)))*.024;
	c += (1.-c)*vec3(1.,.79,.32)*rayos_f*(1.-smoothstep(.0,.68,SCREEN_UV.y))*dia_f;
	float verde_f = smoothstep(.0,.11,c.g-c.r);
	float bajo_f = 1.-smoothstep(.16,.42,c.g);
	float velo_f=smoothstep(.01,.15,c.b-c.r)*(1.-smoothstep(.27,.58,c.g));
	c += (vec3(-.009,.014,-.006)*bajo_f-vec3(.019,.017,.056)*velo_f)*dia_f;
	c += (c-vec3(.24,.26,.23))*.074*dia_f;
	float oro_f = smoothstep(.12,.36,c.g-c.b)*smoothstep(.40,.81,c.g);
	c += oro_f*vec3(.04,.045,-.075)*dia_f;
	c=mix(c*vec3(.84,.92,1.03),c,dia_f);
	// Reservar el amarillo para los acentos, enfriar las medias tintas.
	float penumbra_f=1.-smoothstep(.36,.77,c.g);
	c*=mix(vec3(1.),vec3(.82,.91,.99),penumbra_f*dia_f);
	c *= mix(vec3(1.05,1.04,1.),vec3(1.12,1.13,1.00),verde_f);
	if(torcido_f){
		float luma_f=dot(c,vec3(.28,.61,.11));
		float ambar_f=smoothstep(.13,.4,c.r-c.b)*smoothstep(.6,.9,c.r);
		vec3 sombra_f=mix(vec3(.039,.023,.082),vec3(.32,.43,.48),smoothstep(.09,.78,luma_f));
		c=mix(mix(sombra_f,c*vec3(.74,.76,.93),.49),c*vec3(.94,.77,.58),ambar_f);
	}
"""
@export_enum("Fraga húmeda", "Otoño", "Bruma fría") var paleta := 0:
	set(valor):
		paleta=clampi(valor,0,2)
		if has_node("Arboleda"):
			get_node("Arboleda").paleta(paleta)

@export var retorcido:=false:
	set(valor):
		retorcido=valor
		_aplicar_forma()

func _aplicar_forma() -> void:
	if _material:_material.set_shader_parameter("torcido_f",retorcido)
	if _pantalla:_pantalla.set_shader_parameter("torcido_f",retorcido)
	if has_node("Arboleda"):get_node("Arboleda").cambiar_forma(retorcido)

func _ready() -> void:
	if OS.get_environment("MS_FRAGA_LUZ") == "0":
		return
	var nivel = get_parent()
	var entorno = nivel.get_node_or_null("Entorno")
	if entorno != null and not "santuario" in entorno:
		entorno=null
	if entorno:
		for i in 900:
			if entorno.listo and entorno.santuario != null and nivel._mat_suelo.shader == entorno.santuario:
				break
			await get_tree().process_frame
		if not entorno.listo:return
	if nivel.has_node("Pintura/BosqueV9"):
		_aplicar(nivel,entorno)
		_aplicar_forma()
	if DisplayServer.get_name() == "headless":return
	if nivel.nivel=="BosqueCabana" and not nivel.has_node("MaterialesCabana"):
		var casa:=preload("res://presentacion/acabado_bosque/patina_materiales.gd").new()
		casa.name="MaterialesCabana"
		nivel.add_child(casa)
	if OS.get_environment("MS_ARBOLEDA") != "0":
		_montar_arboleda(nivel)

# Las sendas de los mapas comunes usan el canal azul de suelo7.
# Solo el santuario tiene sus máscaras propias de salas y umbrales.
const RUTA := """
		bool santuario_f=false;
		float sol_l=.78*smoothstep(.23,.94,sf7.b);
		vec2 deriva=mancha2.rg-.5;
		float grano_s=.35*(punta2.g-.5);
		float sala_ms=0.;
		float ruina_l=0.;
		float entrada_ms=0.;
"""
const PATIO := """
	// Lajas desplazadas del patio, limitadas a la piedra_cab del mapa.
	vec2 patio_f=pm_real/celda-centro_casa;
	float borde_casa=1.-smoothstep(3.12,3.8,max(abs(patio_f.x),abs(patio_f.y)*1.95));
	float suelo_casa=w.a*borde_casa*(1.-smoothstep(.01,.19,max(max(q,mo),he)));
	if(suelo_casa>.005){
		vec2 q_cab=patio_f*vec2(1.17,1.42)+.034*(punta2.rg-.5);
		q_cab.x+=.5*mod(floor(q_cab.y),2.);
		float tono_cab=fract(sin(dot(floor(q_cab),vec2(53.61,18.33)))*184.13);
		vec2 eje_cab=abs(fract(q_cab)-.5);
		float junta_cab=max(max(eje_cab.x,eje_cab.y),.57*(eje_cab.x+eje_cab.y));
		float filo_cab=smoothstep(.413,.455,junta_cab);
		float grieta_cab=smoothstep(.455,.49,junta_cab);
		vec3 piedra_cab=mix(vec3(.069,.084,.118),vec3(.178,.198,.223),tono_cab);
		piedra_cab*=.76+.49*pincel2.r+.28*filo_cab;
		vec3 liquen_cab=mix(vec3(.029,.032,.024),vec3(.079,.138,.025),smoothstep(.31,.67,mancha2.r));
		col=mix(col,mix(piedra_cab,liquen_cab,grieta_cab),suelo_casa*.96);
	}
"""

func _aplicar(nivel,entorno) -> void:
	var pintura = nivel.get_node("Pintura")
	if not pintura.has_node("BosqueV9"):
		return
	var suelo: ShaderMaterial = nivel._mat_suelo
	var marca := "col=mix(col,pintura7,seco2);"
	if not suelo.shader.code.contains(marca):
		return
	var sh := Shader.new()
	var bloque:=("bool santuario_f=true;" if entorno else RUTA)+SUELO
	var codigo:=suelo.shader.code.replace("shader_type spatial;","shader_type spatial; uniform float sol_fraga = 0.; uniform bool torcido_f=false; uniform float senda_f = 0.;").replace(marca,bloque+marca)
	if nivel.nivel=="BosqueCabana":
		codigo=codigo.replace("shader_type spatial;","shader_type spatial; uniform vec2 centro_casa;").replace("ALBEDO = col * brillo",PATIO+"ALBEDO = col * brillo")
		codigo=codigo.replace("NORMAL_MAP_DEPTH = fuerza *","NORMAL_MAP_DEPTH = mix(1.,.09,suelo_casa) * fuerza *")
	sh.code=codigo
	if entorno:entorno.santuario = sh
	suelo.shader = sh
	if nivel.has_method("foco_en") and not nivel.focos().is_empty():
		suelo.set_shader_parameter("senda_f",1.)
	if nivel.nivel=="BosqueCabana":
		var hogar=nivel.find_child("*cab_casa",true,false)
		if hogar:
			suelo.set_shader_parameter("centro_casa",Vector2(hogar.global_position.x,hogar.global_position.z)/nivel.S+Vector2(0,2))
	_material = suelo
	var cache := {}
	var mats: Array = pintura.cuarta.keys()
	mats.append_array(pintura.hojas.detalle.nuevos.keys())
	for mat in mats:
		if not mat is ShaderMaterial or mat.shader == null:
			continue
		var previo: Shader = mat.shader
		var punto := "a.rgb=mix(a.rgb,verde8,"
		if not previo.code.contains(punto) or previo.code.contains("float frente_f"):
			continue
		if not cache.has(previo):
			var copa := Shader.new()
			copa.code = previo.code.replace(punto,COPA+punto).replace("float r = oc_jugador.w;","float r = oc_jugador.w*1.42;")
			cache[previo] = copa
		mat.shader = cache[previo]
	var pantalla: ShaderMaterial = pintura.pantalla
	var color := Shader.new()
	color.code = pantalla.shader.code.replace("shader_type canvas_item;","shader_type canvas_item; uniform float dia_f; uniform bool torcido_f=false;").replace("COLOR = vec4(clamp(c,",AIRE+"COLOR = vec4(clamp(c,").replace("haz*paso*0.065","haz*paso*0.105")
	pantalla.shader = color
	_pantalla = pantalla
	_actualizar_sol()
	var brisa = nivel._acabado_bosque.brisa
	var hojas: ShaderMaterial = brisa.hojas.material_override
	var aire := Shader.new()
	aire.code = hojas.shader.code.replace("0.19+sem.w*0.12","0.105+sem.w*0.065").replace("opacidad = peso;","opacidad = peso*smoothstep(2.,6.,-vert.z);")
	hojas.shader = aire
	var fraga = nivel.get_node_or_null("Fraga")
	if fraga and fraga.get("lluvia"):
		var gota = fraga.lluvia.draw_pass_1
		gota.size = Vector3(.009,.17,.009)
		gota.material.albedo_color = Color(.76,.88,1,.26)
	var plantas: ShaderMaterial = pintura.get_node("BosqueV9").windmat
	var brotes := Shader.new()
	brotes.code = plantas.shader.code.replace("uniform vec3 actor;", "uniform vec3 actor; uniform vec2 ancho_f; uniform sampler2D guia_f:filter_linear,repeat_disable;").replace("mundo=VERTEX;", """
		mundo=VERTEX;
		float via_f=textureLod(guia_f,VERTEX.xz/ancho_f,0.).r;
		VERTEX.y-=smoothstep(.24,.63,via_f)*.36;
	""").replace("ALBEDO=c;", "ALBEDO=c*vec3(.65,.76,.82);")
	if not entorno:
		brotes.code=brotes.code.replace("ancho_f,0.).r","ancho_f,0.).b")
	plantas.shader = brotes
	var guia:Texture2D=entorno.guia if entorno else suelo.get_shader_parameter("suelo7")
	plantas.set_shader_parameter("guia_f",guia)
	var tam:=Vector2(guia.get_size()) if entorno else Vector2.ONE*float(nivel._lado)
	plantas.set_shader_parameter("ancho_f",tam*nivel.S)
	print("Fraga luz: ",cache.size()," variantes de copa")


var _pantalla: ShaderMaterial
var _material: ShaderMaterial
var _hora := -1.0

func _process(_delta: float) -> void:
	if _material and _pantalla and absf(_hora-CicloDia3D.HORA)>.025:
		_actualizar_sol()

func _actualizar_sol() -> void:
	_hora = CicloDia3D.HORA
	var dia := 1.-CicloDia3D.noche_k(_hora)
	_material.set_shader_parameter("sol_fraga",dia)
	_pantalla.set_shader_parameter("dia_f",dia)


func _montar_arboleda(nivel:Node) -> void:
	if not nivel.is_node_ready():
		await nivel.ready
	var lotes = nivel.get_node_or_null("ArbolesPorDistancia")
	if lotes == null:
		return
	while not lotes.listo:
		await get_tree().process_frame
	var bosque := preload("res://presentacion/acabado_bosque/arboleda_fraga.gd").new()
	bosque.name = "Arboleda"
	add_child(bosque)
	bosque.montar(nivel)
	bosque.paleta(paleta)
	_aplicar_forma()
