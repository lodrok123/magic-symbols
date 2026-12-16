extends CanvasLayer
## Comparador estático. Solo altera los materiales creados por esta instancia.
const RES := 10
const VISTAS := [Vector2(11.5, 15.5), Vector2(23.5, 3.5), Vector2(6.5, 5.5), Vector2(6.5, 5.25)]
const NOMBRES := ["Pradera", "Camino", "Río", "Río · detalle"]
const PARAM := """
uniform sampler2D lab_mapa : filter_linear, repeat_disable;
uniform vec3 lab_activo = vec3(0.0);
uniform vec3 lab_extra = vec3(0.0);
uniform vec3 lab_v3 = vec3(0.0);
uniform sampler2D lab_base : filter_linear, repeat_disable;
uniform float lab_v4 = 0.0;
uniform float lab_nivel = -100.0;
"""
const SUELO := """
	vec3 lab = texture(lab_mapa, pm_real / (celda * lado)).rgb;
	float pasto = w.r * apaga * lab_activo.x;
	col = mix(col, mix(mt(t,m), col, 0.62) * vec3(1.05,0.93,0.81), pasto * (1.0-lab.r));
	col *= mix(vec3(1.0), vec3(0.84,1.08,0.87), pasto * lab.r);
	float margen = smoothstep(0.04,0.94,lab.g + (r.b-0.5)*0.20);
	col = mix(col, mt(t,m), margen * w.r * apaga * lab_activo.y * 0.82);
"""
const RIBERA := """
	float humedad_lab = lab.b * lab_activo.z * (1.0-w.a);
	col = mix(col, mix(col, mt(t,m), 0.38) * vec3(0.53,0.65,0.63), humedad_lab);
	brillo_ribera *= 1.0 - 0.70 * humedad_lab;
	float copa_lab = texture(lab_mapa,pm_real/(celda*lado)).a * lab_extra.x;
	float sombra_lab = copa_lab * (0.72 + 0.28 * lab.r) * (1.0-w.a);
	col *= mix(vec3(1.0), vec3(0.46,0.64,0.68), sombra_lab);
	float huella_lab = lab_extra.y * w.b * smoothstep(0.4,1.0,lab.g) * apaga;
	col = mix(col, col * vec3(1.09,1.16,1.22),huella_lab);
	float playa_lab = lab_extra.z * smoothstep(0.08,0.85,lab.b) * (1.0-w.a);
	col *= mix(vec3(1.0),vec3(0.76,0.86,0.90),playa_lab);
	// Remansos de verde frío y bordes de tierra irregular, anclados al mundo.
	float verde_lab = lab_v3.x * w.r * apaga * (1.0-margen);
	col *= mix(vec3(1.0),vec3(0.76,0.92,1.18),verde_lab*(0.46+0.54*lab.r));
	float motas_lab = texture(campo,espejo(pm_real/(celda*lado)*11.3)).b;
	vec2 paso_lab = vec2(0.13/lado,0.0);
	vec2 uv_lab = pm_real/(celda*lado);
	float suave_lab = (lab.g*2.0 + texture(lab_mapa,uv_lab+paso_lab).g
		+ texture(lab_mapa,uv_lab-paso_lab).g + texture(lab_mapa,uv_lab+paso_lab.yx).g
		+ texture(lab_mapa,uv_lab-paso_lab.yx).g)/6.0;
	float borde_lab = lab_v3.y * apaga * (1.0-w.a) * (1.0-w.g)
		* smoothstep(0.02,0.68,suave_lab) * (1.0-smoothstep(0.32,1.0,w.b));
	float brotes_lab = smoothstep(0.18,0.86,0.38*motas_lab + 0.62*lab.r);
	col = mix(col, mix(mt(t,m),mh(t,m),brotes_lab),borde_lab*0.26);
	// Arena más cálida al secarse, con una banda de limo en la línea de agua.
	float limo_lab = smoothstep(0.84,1.0,lab.b+(motas_lab-0.5)*0.07);
	col *= mix(vec3(1.0),mix(vec3(1.24,1.08,0.93),vec3(0.75,0.81,0.79),limo_lab),playa_lab*lab_v3.z);
	vec3 base_lab = texture(lab_base,uv_lab).rgb * lab_v4;
	float tronco_lab = smoothstep(0.03,0.82,base_lab.g*(0.62+0.76*motas_lab))*w.r;
	col = mix(col,mt(t,m)*vec3(0.64,0.71,0.52),tronco_lab*0.83);
	col = mix(col,vec3(0.19,0.102,0.046),base_lab.b*w.r*0.68);
	col *= mix(vec3(1.0),vec3(0.42,0.46,0.48),base_lab.r);
	float arena_mojada = (1.0-smoothstep(lab_nivel-0.02,lab_nivel+0.10,pm.y))*playa_lab;
	col *= mix(vec3(1.0),vec3(0.57,0.77,0.83),arena_mojada);
	col *= iluminacion_v8(pm_real);
"""
const HIERBA := """
	vec3 lab = textureLod(lab_mapa, uv_e, 0.0).rgb;
	float vigor = mix(1.0, mix(0.42,1.18,lab.r), lab_activo.x);
	vigor *= (1.0-lab.g*lab_activo.y*0.8)*(1.0-lab.b*lab_activo.z*0.65);
	VERTEX *= vigor;
	tinte *= mix(vec3(1.0),mix(vec3(1.16,0.93,0.68),vec3(0.87,1.06,0.91),lab.r),lab_activo.x);
	tinte *= mix(vec3(1.0),vec3(0.53,0.69,0.73),lab_extra.x*textureLod(lab_mapa,uv_e,0.0).a);
	tinte *= mix(vec3(1.0),vec3(0.79,0.96,1.12),lab_v3.x);
	vec3 sotobosque = textureLod(lab_base,uv_e,0.0).rgb*lab_v4;
	VERTEX *= 1.0-0.8*sotobosque.g;
	tinte *= iluminacion_v8(origen.xz);
	tinte *= 1.0-0.38*sotobosque.r;
"""
@onready var bosque = get_parent()
var materiales: Array[ShaderMaterial] = []
var capas := Vector3.ONE
var despues := true
const Biomas = preload("res://presentacion/biomas/configuracion.gd")
@export var perfil_inicial: Biomas.Perfil
var version := 16
var biomas := Biomas.new()
var selector := OptionButton.new()
var perfiles: Array = Biomas.PERFILES.values()
var bioma: Biomas.Perfil
var objetivos := {}
var anterior := 15
var rastros := preload("res://laboratorios/bosque_rastros.gd").new()
var pincel := Label.new()
var diorama := preload("res://laboratorios/bosque_diorama.gd").new()
var lente := Vector3.ONE
var filas_previas: Array[HBoxContainer] = []
var brisa := preload("res://laboratorios/bosque_brisa.gd").new()
var aire := Vector3.ONE
var instante := 2.75
var luz := preload("res://laboratorios/bosque_luz.gd").new()
var iluminacion := Vector3.ONE
var viva := preload("res://laboratorios/bosque_agua_viva.gd").new()
var detalle := Vector3.ONE
var reloj := 2.75
var verificando := "--verificar" in OS.get_cmdline_user_args()
var costa_previa: Mesh
var costa_curva: Mesh
var superficies: Array[ShaderMaterial] = []
var efectos := Vector3.ONE
var vegetacion := preload("res://laboratorios/bosque_sotobosque.gd").new()
var talud: ShaderMaterial
var cantos := MultiMeshInstance3D.new()
var vista := 0
var foco := Vector2.ZERO
var panel := PanelContainer.new()
var titulo := Label.new()
var botones: Array[Button] = []
var listo := false

func _ready() -> void:
	call_deferred("_montar")

func _montar() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = true
	for nodo in bosque.find_children("*", "CanvasLayer", true, false):
		if nodo != self:
			nodo.hide()
	var mapa := _mapa()
	bosque.add_child(diorama)
	diorama.preparar(bosque._camara)
	bosque.add_child(brisa)
	brisa.preparar(bosque)
	luz.preparar(bosque,mapa,verificando)
	diorama.acabado.set_shader_parameter("ramas",luz.ruido)
	diorama.acabado.set_shader_parameter("copas",mapa)
	diorama.acabado.set_shader_parameter("ancho_mundo",luz.ancho)
	diorama.acabado.set_shader_parameter("fase_fija",2.75 if verificando else -1.0)
	viva.preparar(bosque,cantos)
	_preparar_agua(mapa)
	bosque.add_child(vegetacion)
	vegetacion.preparar(bosque,mapa.get_image())
	_preparar_talud()
	if bosque._orilla_natural != null:
		costa_previa = bosque._orilla_natural.mesh
		costa_curva = preload("res://laboratorios/bosque_perfil_rio.gd").new().construir(
			costa_previa,bosque.ALTO_AGUA,bosque._agua_render.bajada_lamina)
	_adaptar(bosque._mat_suelo, "void fragment()", "vec3 col = mh(t, m) * w.r + mc(t, m) * w.g", mapa)
	for mat in [bosque._hierba._mat_matojo, bosque._hierba._mat_tarjeta]:
		if mat != null:
			_adaptar(mat, "void vertex()", "vec2 uv_e = origen.xz / (celda * lado);", mapa)
	_preparar_perfiles()
	_interfaz()
	_ir(2)
	listo = true
	_actualizar()
	if "--verificar" in OS.get_cmdline_user_args():
		await _verificar()

# El río usa dos materiales de instancia, uno para el interior y otro para
# las regiones de orilla. No modificar los recursos de shader compartidos.
func _preparar_agua(mapa: Texture2D) -> void:
	var rio = bosque._agua_render
	_adaptar_agua(rio.material_override,mapa)
	if rio.get("_material_redondo") != null:
		_adaptar_agua(rio._material_redondo,mapa)

func _adaptar_agua(mat: ShaderMaterial, mapa: Texture2D) -> void:
	var codigo := mat.shader.code
	for archivo in ["agua_fragmento","agua_fragmento_orilla"]:
		var ruta := "res://presentacion/elementos/%s.gdshaderinc" % archivo
		var incluir := '#include "%s"' % ruta
		if codigo.contains(incluir):
			codigo = codigo.replace(incluir,(load(ruta) as ShaderInclude).code)
	var marca := "float pf = max(vprof_f, 0.0);" if codigo.contains("float pf = max(vprof_f") else "float pf = max(v_prof, 0.0);"
	if not codigo.contains(marca) or not codigo.contains("v_spec = mix(filtro_espec, 1.0, hielo);"):
		push_error("No se reconoce el filtro de agua del bosque")
		return
	var sh := Shader.new()
	codigo = codigo.replace("void fragment() {", """
		uniform sampler2D costa_lab : filter_linear, repeat_disable;
		uniform float ancho_lab;
		uniform vec3 efectos_lab = vec3(1.0);
		uniform float contacto_v6 = 0.0;
		uniform float bioma_flujo = 1.0;
		""" + viva.PARAM + luz.codigo() + rastros.PARAM + """
		void fragment() {
	""")
	codigo = codigo.replace("float vel = length(corr);","float vel = length(corr)*bioma_flujo;")
	codigo = codigo.replace(marca, marca + """
			vec4 costa_v5 = texture(costa_lab,pm.xz/ancho_lab);
			float agua_v5 = (1.0-hielo)*(1.0-cauce_f)*smoothstep(0.01,0.12,pf);
			float margen_v5 = smoothstep(0.12,0.99,costa_v5.b);
			float hondo_v5 = smoothstep(0.18,0.85,pf)*(1.0-margen_v5);
			float sombra_v5 = smoothstep(0.05,0.88,costa_v5.a);
			pf *= mix(1.0,1.0+0.20*hondo_v5-0.58*margen_v5,efectos_lab.x*agua_v5);
	""")
	var final_filtro := "v_spec = mix(filtro_espec, 1.0, hielo);"
	codigo = codigo.replace(final_filtro,final_filtro+"""
			float tinte_v5 = efectos_lab.x*agua_v5*(1.0-a_x);
			vec3 color_v5 = mix(vec3(0.82,0.92,0.96),vec3(0.99,1.12,0.96),margen_v5);
			EMISSION *= mix(vec3(1.0),color_v5,tinte_v5);
			EMISSION += vec3(0.025,0.105,0.06)*margen_v5*tinte_v5;
			// El ruido avanza con las dos fases de la corriente del río.
			float remolino_v5 = mix(ruido((pm.xz-dir*avance*fase1)*3.1),
				ruido((pm.xz-dir*avance*fase0)*3.1),peso0);
			float orla_v5 = smoothstep(0.88,0.994,costa_v5.b+0.09*(remolino_v5-0.5));
			float hilo_v5 = orla_v5*smoothstep(0.35,0.76,remolino_v5);
			// Una franja discontinua en la zona de contacto, siguiendo las olas.
			float roce_v6 = smoothstep(0.953,0.999,costa_v5.b+0.06*(remolino_v5-0.5));
			hilo_v5 += contacto_v6 * roce_v6 * smoothstep(0.31,0.70,remolino_v5)*0.82;
			float estela_v5 = franjas*(1.0-margen_v5)*0.065;
			EMISSION += vec3(0.68,0.98,0.93)*(0.23*hilo_v5+estela_v5)*efectos_lab.y*agua_v5*(1.0-a_x);
			float luz_v5 = efectos_lab.z*agua_v5;
			EMISSION *= 1.0-0.26*luz_v5*sombra_v5;
			EMISSION -= c_fx*(1.0-a_x)*luz_v5*(0.35+0.34*sombra_v5);
			v_spec *= 1.0-luz_v5*(0.46+0.40*sombra_v5);
			""" + viva.EFECTOS + rastros.AGUA + """
			EMISSION *= mix(vec3(1.0),iluminacion_v8(pm.xz),0.66*agua_v5);

	""")
	codigo = codigo.replace("v_dest = d_dest.w;", "v_dest = d_dest.w*(1.0-efectos_lab.z*(1.0-hielo)*(0.34+0.54*texture(costa_lab,pm.xz/ancho_lab).a));")
	if "--verificar" in OS.get_cmdline_user_args():
		codigo = codigo.replace("TIME","(2.75)")
	sh.code = codigo
	mat.shader = sh
	mat.set_shader_parameter("costa_lab",mapa)
	mat.set_shader_parameter("ancho_lab",float(bosque._lado)*bosque.S)
	mat.set_shader_parameter("roca_v7",viva.piedras)
	mat.set_shader_parameter("region_v7",viva.zona)
	luz.enlazar(mat)
	rastros.enlazar(mat)
	superficies.append(mat)

func _preparar_talud() -> void:
	var costa: MeshInstance3D = bosque._orilla_natural
	if costa == null or costa.mesh.get_surface_count() < 2:
		return
	var base := costa.get_active_material(1) as ShaderMaterial
	if base == null or base != bosque._mat_lecho_agua:
		return
	# Solo se modifica la cara sumergida de la ribera, nunca el fondo del río.
	talud = base.duplicate()
	var shader := Shader.new()
	shader.code = base.shader.code.replace("void fragment()", "uniform float nivel_lab;\nvoid fragment()").replace("ALBEDO = col * brillo;", """
		float franja_lab = smoothstep(nivel_lab-0.26,nivel_lab,v_pos.y);
		ALBEDO = col * brillo * mix(vec3(1.0),vec3(0.36,0.44,0.45),franja_lab);
	""")
	talud.shader = shader
	talud.set_shader_parameter("nivel_lab",bosque.ALTO_AGUA)

func _adaptar(mat: ShaderMaterial, cabecera: String, marca: String, mapa: Texture2D) -> void:
	var codigo := mat.shader.code
	var pos := codigo.find(marca)
	if pos < 0 or not codigo.contains(cabecera):
		push_error("El shader del bosque ha cambiado. Revisar " + marca)
		return
	var fin := codigo.find(";", pos) + 1
	var nuevo := Shader.new()
	nuevo.code = codigo.insert(fin, SUELO if mat == bosque._mat_suelo else HIERBA + rastros.HIERBA).replace(cabecera, PARAM + luz.codigo() + rastros.PARAM + cabecera)
	if mat == bosque._mat_suelo:
		nuevo.code = nuevo.code.replace("ALBEDO = col * brillo", RIBERA + rastros.SUELO + "ALBEDO = col * brillo")
		nuevo.code = nuevo.code.replace("NORMAL_MAP_DEPTH = fuerza * 2.2;", """
		NORMAL_MAP_DEPTH = fuerza * 2.2 * (1.0-0.76*huella_lab) * (1.0-0.64*playa_lab);
		ROUGHNESS = mix(ROUGHNESS, 0.94, playa_lab*0.91);
		ROUGHNESS = mix(ROUGHNESS,0.97,lab_v3.z*smoothstep(0.02,0.3,lab.b)*(1.0-w.a));
		NORMAL_MAP_DEPTH *= 1.0 - 0.46*borde_lab;
		ROUGHNESS = mix(ROUGHNESS,0.67,max(f15.agua,f15.hielo));
		NORMAL_MAP_DEPTH *= 1.0-0.72*max(f15.agua,f15.hielo);
		NORMAL_MAP_DEPTH *= 1.0-0.64*f15.pisada;
		""")
	mat.shader = nuevo
	mat.set_shader_parameter("lab_mapa", mapa)
	mat.set_shader_parameter("lab_base",vegetacion.mapa)
	luz.enlazar(mat)
	rastros.enlazar(mat)
	materiales.append(mat)

# R vigor vegetal, G sendero, B línea de agua, A cobertura de copas.
func _mapa() -> ImageTexture:
	var n: int = bosque._lado * RES
	var img := Image.create_empty(n,n,false,Image.FORMAT_RGBA8)
	var sombra: Image = bosque._generar_manta_bosque().get_image()
	sombra.resize(n,n,Image.INTERPOLATE_BILINEAR)
	for y in n:
		for x in n:
			var p := (Vector2(x,y)+Vector2.ONE*0.5)/RES
			var v: float = bosque._vruido(p*0.72,217)*0.73 + bosque._vruido(p*2.7,419)*0.27
			img.set_pixel(x,y,Color(smoothstep(0.27,0.71,v),0,0,sombra.get_pixel(x,y).r))
	for y in bosque._lado:
		for x in bosque._lado:
			if bosque._letra(Vector2i(x,y)) == "g":
				_extender(img,Rect2(x,y,1,1),0.53,1)
	var costa: MeshInstance3D = bosque._orilla_natural
	if costa != null:
		var puntos := {}
		for p: Vector3 in costa.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(p.y - (bosque.ALTO_AGUA - 0.012)) < 0.001:
				puntos[Vector2(p.x,p.z)/bosque.S] = true
		for p: Vector2 in puntos:
			_extender(img,Rect2(p,Vector2.ZERO),0.83,2)
		_agrupar_cantos(puntos)
	return ImageTexture.create_from_image(img)

# Muestrea la malla de playa para apoyar cada grupo en el borde real.
func _agrupar_cantos(puntos: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 731
	var centros: Array[Vector2] = []
	var piezas: Array[Transform3D] = []
	for p: Vector2 in puntos:
		var centro: Vector2 = p * bosque.S
		if rng.randf() > 0.22:
			continue
		if centros.any(func(q: Vector2): return centro.distance_to(q) < 1.35):
			continue
		centros.append(centro)
		var giro := rng.randf()*TAU
		var tam := rng.randf_range(0.20,0.36)
		for i in 3:
			var escala := tam * [1.0,0.61,0.39][i] as float
			var punto := centro + Vector2.from_angle(giro+i*2.15)*tam*(0.0 if i == 0 else 0.72)
			var pos := Vector3(punto.x,bosque.ALTO_AGUA+escala*0.08,punto.y)
			var base := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(escala,escala*0.62,escala*0.79))
			piezas.append(Transform3D(base,pos))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BordePiedras3D._malla_canto(true)
	mm.instance_count = piezas.size()
	for i in piezas.size():
		mm.set_instance_transform(i,piezas[i])
		mm.set_instance_color(i,Color("605b52").lerp(Color("ac9976"),rng.randf()))
	cantos.multimesh = mm
	bosque.add_child(cantos)

func _extender(img: Image, zona: Rect2, radio: float, canal: int) -> void:
	var limites := Rect2i((zona.position*RES).floor(), zona.size*RES)
	limites = limites.grow(ceili(radio*RES)+1).intersection(Rect2i(Vector2i.ZERO,img.get_size()))
	for y in range(limites.position.y,limites.end.y):
		for x in range(limites.position.x,limites.end.x):
			var p := (Vector2(x,y)+Vector2.ONE*0.5)/RES
			var d := p.distance_to(p.clamp(zona.position,zona.end))
			var c := img.get_pixel(x,y)
			var ancho := radio*(0.78+0.44*c.r)
			c[canal] = maxf(c[canal],1.0-smoothstep(0.0,ancho,d))
			img.set_pixel(x,y,c)

func _preparar_perfiles() -> void:
	bioma = perfil_inicial if perfil_inicial != null else Biomas.resolver(bosque.estilo,bosque.zona_luz)
	if not perfiles.has(bioma):
		perfiles.append(bioma)
	objetivos = {
		"sol":bosque._sol, "entorno":bosque._env, "suelo":bosque._mat_suelo,
		"agua":superficies, "vegetacion":materiales.slice(1), "hierba":bosque._hierba,
		"grupos":vegetacion.get_children(), "atmosfera":diorama.acabado,
		"hojas":brisa.hojas.material_override, "particulas":brisa.motas.material_override
	}

func _seleccionar(indice: int) -> void:
	bioma = perfiles[indice]
	selector.select(indice)
	version = 16
	anterior = 15
	despues = true
	_actualizar()

func _exit_tree() -> void:
	biomas.restaurar()

func _interfaz() -> void:
	add_child(panel)
	panel.position = Vector2(16,16)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color("102522ed")
	fondo.set_corner_radius_all(12)
	fondo.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel",fondo)
	var caja := VBoxContainer.new()
	panel.add_child(caja)
	caja.add_child(titulo)
	var eleccion := HBoxContainer.new()
	caja.add_child(eleccion)
	var etiqueta := Label.new()
	etiqueta.text = "V16    B · Bioma"
	eleccion.add_child(etiqueta)
	eleccion.add_child(selector)
	selector.focus_mode = Control.FOCUS_NONE
	selector.item_selected.connect(_seleccionar)
	for p in perfiles:
		selector.add_item(p.nombre)
	selector.select(perfiles.find(bioma))
	titulo.modulate = Color("b8f5cf")
	var fila := HBoxContainer.new()
	caja.add_child(fila)
	for nombre in ["Espacio · A/B","1   Hierba","2   Camino","3   Ribera","Tab   Zona","V   Versión","4   Profundidad","5   Corriente","6   Reflejos","7   Reflejo verde","8   Espuma","9   Hojas","L   Luz","S   Sombra","C   Copas","R   Ráfagas","F   Hojas al vuelo","P   Polen","D   Enfoque","T   Color","K   Contraste","11  Copas","12  Musgo","13  Bruma","14  Huellas","15  Magia"]:
		if botones.size() in [6,9,12,15,18,21]:
			fila = HBoxContainer.new()
			caja.add_child(fila)
			if botones.size() < 21:
				filas_previas.append(fila)
				fila.hide()
		var b := Button.new()
		b.text = nombre
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_accion.bind(botones.size()))
		botones.append(b)
		fila.add_child(b)
	var ayuda := Label.new()
	ayuda.text = "A  Comparar   ·   M  Más   ·   Flechas  Mover   ·   Rueda  Zoom   ·   H  Ocultar   ·   Esc  Salir"
	ayuda.add_theme_font_size_override("font_size",13)
	caja.add_child(ayuda)
	pincel.add_theme_font_size_override("font_size",13)
	caja.add_child(pincel)

func _accion(i: int) -> void:
	if i == 0:
		despues = not despues
	elif i == 4:
		_ir((vista+1)%VISTAS.size())
	elif i == 5:
		version = 16 if version == 1 else version - 1
		anterior = maxi(0,version-1)
		despues = true
	elif i >= 21:
		version = i-10
		anterior = version-1
		despues = true
		_demostracion()
	elif i >= 18:
		version = maxi(10,version)
		despues = true
		lente[i-18] = 1.0-lente[i-18]
	elif i >= 15:
		version = maxi(9,version)
		despues = true
		aire[i-15] = 1.0-aire[i-15]
	elif i >= 12:
		version = maxi(8,version)
		despues = true
		iluminacion[i-12] = 1.0-iluminacion[i-12]
	elif i >= 9:
		version = maxi(7,version)
		despues = true
		detalle[i-9] = 1.0-detalle[i-9]
	elif i >= 6:
		version = maxi(5,version)
		despues = true
		efectos[i-6] = 1.0-efectos[i-6]
	else:
		despues = true
		capas[i-1] = 1.0-capas[i-1]
	_actualizar()

func _actualizar() -> void:
	biomas.restaurar()
	var activas := capas if despues else Vector3.ZERO
	var etapa := version if despues else 0
	diorama.aplicar(lente if etapa >= 10 else Vector3.ZERO,etapa >= 13)
	for copa in luz.copas:
		copa.set_shader_parameter("copa_v11",1.0 if etapa>=11 else 0.0)
	rastros.actualizar(etapa)
	_rotulo()
	brisa.aplicar(aire if despues and version >= 9 else Vector3.ZERO,instante if verificando else -1.0)
	luz.aplicar(iluminacion if despues and version >= 8 else Vector3.ZERO)
	var perfil := version >= 6 and activas.z > 0.0 and costa_curva != null
	if costa_curva != null:
		bosque._orilla_natural.mesh = costa_curva if perfil else costa_previa
		cantos.position.y = -0.055 if perfil else 0.0
		if bosque._orilla_cantos != null:
			bosque._orilla_cantos.position.y = -0.055 if perfil else 0.0
	for mat in materiales:
		mat.set_shader_parameter("lab_nivel",bosque.ALTO_AGUA-bosque._agua_render.bajada_lamina if perfil else -100.0)
		mat.set_shader_parameter("lab_activo",activas)
		mat.set_shader_parameter("lab_extra",activas if version >= 2 else Vector3.ZERO)
		mat.set_shader_parameter("lab_v3",activas if version >= 3 else Vector3.ZERO)
		mat.set_shader_parameter("lab_v4",activas.x if version >= 4 else 0.0)
	vegetacion.visible = version >= 4 and activas.x > 0
	var v5 := despues and version >= 5 and not superficies.is_empty()
	for mat in superficies:
		mat.set_shader_parameter("capas_v7",detalle if despues and version >= 7 else Vector3.ZERO)
		_poner_hojas(mat,viva.posiciones(reloj))
		mat.set_shader_parameter("contacto_v6",1.0 if perfil else 0.0)
		mat.set_shader_parameter("efectos_lab",efectos if v5 else Vector3.ZERO)
	cantos.visible = version >= 2 and activas.z > 0.0
	if talud != null:
		bosque._orilla_natural.set_surface_override_material(1,talud if version >= 3 and activas.z > 0 else null)
	if etapa == 16:
		biomas.aplicar(bioma,objetivos)
		for mat in superficies:
			mat.set_shader_parameter("capas_v7",Vector3(detalle.x,detalle.y*bioma.corriente,detalle.z*bioma.corriente))
	var nombre: String = ["Original","V1   Base","V2   Pulido","V3   Transiciones","V4   Sotobosque","V5   Agua","V6   Orilla","V7   Río vivo","V8   Luz del bosque","V9   Brisa","V10   Diorama","V11   Copas","V12   Musgo y desgaste","V13   Atmósfera","V14   Huellas","V15   Elementos","V16   "+bioma.nombre][version]
	titulo.text = "BOSQUE 01     /     %s     ·     %s" % [NOMBRES[vista],nombre if despues else "A   Original"]
	for i in 5:
		botones[21+i].modulate = Color("a1ffba") if etapa==11+i else Color("939e9b")
	for i in 3:
		botones[i+1].modulate = Color("a1ffba") if activas[i] else Color("939e9b")
		botones[i+18].modulate = Color("a1ffba") if despues and version >= 10 and lente[i] else Color("939e9b")
		botones[i+15].modulate = Color("a1ffba") if despues and version >= 9 and aire[i] else Color("939e9b")
		botones[i+12].modulate = Color("a1ffba") if despues and version >= 8 and iluminacion[i] else Color("939e9b")
		botones[i+9].modulate = Color("a1ffba") if despues and version >= 7 and detalle[i] else Color("939e9b")
		botones[i+6].modulate = Color("a1ffba") if v5 and efectos[i] else Color("939e9b")

func _ir(i: int) -> void:
	vista = i
	foco = VISTAS[i]
	_demostracion()
	bosque._camara.size = 5.0 if i == 3 else 10.0
	_centrar()

func _centrar() -> void:
	var cam: Camera3D = bosque._camara
	var centro := Vector3(foco.x*bosque.S,bosque.ALTO,foco.y*bosque.S)
	cam.global_position = centro + cam.global_basis.z*40.0
	diorama.enfocar()
	bosque._hierba.actualizar(centro,true)

func _poner_hojas(mat: ShaderMaterial, posiciones: PackedVector4Array) -> void:
	for i in posiciones.size():
		mat.set_shader_parameter("h%d_v7" % i,posiciones[i])

func _process(delta: float) -> void:
	if not listo:
		return
	if not verificando and version >= 14 and despues:
		rastros.tiempo += delta
		if version < 16 and not rastros.editado and rastros.tiempo > 31.0:
			_demostracion()
		rastros.actualizar(version)
	if not verificando and version >= 7 and despues and detalle.z > 0.0:
		reloj += delta
		var posiciones := viva.posiciones(reloj)
		for mat in superficies:
			_poner_hojas(mat,posiciones)
	var d := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if d != Vector2.ZERO:
		foco = (foco+d*delta*4.0).clamp(Vector2.ZERO,Vector2.ONE*bosque._lado)
		_centrar()

func _rotulo() -> void:
	pincel.visible = despues and version>=14
	pincel.text = "Arrastra para caminar   ·   Q  Muestra   ·   X  Limpiar"
	if version >= 15:
		pincel.text += "\nE  Cambiar elemento   ·   Clic derecho   " + rastros.TIPOS[rastros.tipo]

func _demostracion() -> void:
	rastros.tiempo = 20.0
	rastros.muestra(foco*bosque.S,vista)
	if version==16:
		rastros.limpiar()

func _unhandled_input(e: InputEvent) -> void:
	if not listo or not despues or version<14:
		return
	var elemento := false
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			rastros.ultimo = Vector2.INF
		elif e.button_index == MOUSE_BUTTON_RIGHT and version >= 15:
			elemento = true
		else:
			return
	elif not (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		return
	var cam: Camera3D = bosque._camara
	var punto = Plane(Vector3.UP,bosque.ALTO).intersects_ray(cam.project_ray_origin(e.position),cam.project_ray_normal(e.position))
	if punto == null:
		return
	var p := Vector2(punto.x,punto.z)
	if not rastros.editado:
		rastros.limpiar()
		rastros.editado = true
	if elemento:
		rastros.poner(p,rastros.tipo)
	else:
		rastros.caminar(p)
	get_viewport().set_input_as_handled()

func _input(e: InputEvent) -> void:
	if not listo:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		bosque._camara.size = clampf(bosque._camara.size + (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1),4,22)
		diorama.enfocar()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE: _accion(0)
			KEY_1,KEY_2,KEY_3: _accion(e.keycode-KEY_1+1)
			KEY_4,KEY_5,KEY_6: _accion(e.keycode-KEY_4+6)
			KEY_7,KEY_8,KEY_9: _accion(e.keycode-KEY_7+9)
			KEY_L: _accion(12)
			KEY_S: _accion(13)
			KEY_C: _accion(14)
			KEY_R: _accion(15)
			KEY_F: _accion(16)
			KEY_P: _accion(17)
			KEY_D: _accion(18)
			KEY_T: _accion(19)
			KEY_K: _accion(20)
			KEY_M:
				for fila in filas_previas:
					fila.visible = not fila.visible
				panel.reset_size()
			KEY_B: _seleccionar((selector.selected+1)%perfiles.size())
			KEY_Q:
				rastros.tiempo = 20.0
				rastros.muestra(foco*bosque.S,vista)
			KEY_E:
				rastros.tipo = rastros.tipo%7+1
				_rotulo()
			KEY_X:
				rastros.limpiar()
				rastros.editado = true
			KEY_A:
				var superior := anterior+1
				version = anterior if version == superior else superior
				despues = true
				_actualizar()
			KEY_TAB: _accion(4)
			KEY_V: _accion(5)
			KEY_H: panel.visible = not panel.visible
			KEY_ESCAPE: get_tree().quit()
			_: return
	else:
		return
	get_viewport().set_input_as_handled()

func _verificar() -> void:
	panel.hide()
	biomas.restaurar()
	var musgo_inicial: Variant = bosque._mat_suelo.get_shader_parameter("bioma_musgo")
	var densidad_inicial: Variant = superficies[0].get_shader_parameter("filtro_dens")
	var perfiles_ok := true
	for i in [1,2]:
		_ir(i)
		for j in range(perfiles.size()):
			instante = 2.75
			reloj = 2.75
			despues = j != 0
			rastros.limpiar()
			_seleccionar(j)
			perfiles_ok = perfiles_ok and is_equal_approx(float(superficies[0].get_shader_parameter("filtro_dens")),bioma.densidad)
			await get_tree().process_frame
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://bioma_%d_%d.png" % [i,j])
	# Verificar los controles y la caducidad fuera de las capturas.
	_accion(25)
	var pulsacion := InputEventKey.new()
	pulsacion.pressed = true
	pulsacion.keycode = KEY_A
	_input(pulsacion)
	var valido := version==14 and perfiles_ok
	valido = valido and is_same(musgo_inicial,bosque._mat_suelo.get_shader_parameter("bioma_musgo"))
	valido = valido and is_same(densidad_inicial,superficies[0].get_shader_parameter("filtro_dens"))
	print("V16 perfiles ",perfiles.size()," restauración ",valido)
	_input(pulsacion)
	valido = valido and version==15
	var clic := InputEventMouseButton.new()
	clic.pressed = true
	clic.position = get_viewport().get_visible_rect().size*0.5
	clic.button_index = MOUSE_BUTTON_LEFT
	_unhandled_input(clic)
	rastros.caminar(rastros.ultimo+Vector2.RIGHT*1.1)
	valido = valido and rastros.cuenta==3
	clic.button_index = MOUSE_BUTTON_RIGHT
	for i in 7:
		rastros.tipo = i+1
		_unhandled_input(clic)
	rastros.actualizar(15)
	valido = valido and rastros.cuenta==10 and bosque._mat_suelo.get_shader_parameter("cantidad_lab")==10
	rastros.tiempo += 13.0
	rastros.actualizar(15)
	valido = valido and bosque._mat_suelo.get_shader_parameter("cantidad_lab")==0
	print("BOSQUE VISUAL controles y caducidad ",valido," materiales ",materiales.size()," ",OS.get_user_data_dir())
	await get_tree().process_frame
	print("Agua V5 superficies ",superficies.size())
	get_tree().quit(0 if valido and materiales.size() >= 2 and superficies.size() == 2 else 1)
