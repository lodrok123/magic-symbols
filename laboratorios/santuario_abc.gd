extends Node
## Laboratorio aislado del ramal del santuario. Solo C modifica la presentación local.
const NOMBRES := ["A   Bosque base", "B   Pintado actual", "C   Bosque"]
const PISO := """
	vec2 local_santuario = (pm_real - foco_santuario) / celda;
	float radio_s = length(local_santuario * vec2(.68,1.));
	float grano_s = texture(trazo,pm_real*.17).r-.5;
	float margen_s = smoothstep(1.7,3.8,length((local_santuario-vec2(0.,1.4))*vec2(.84,.72))+.24*grano_s);
	float zona_s = 1.-smoothstep(4.,5.6,length(local_santuario-vec2(0.,1.4)));
	vec2 q_s = local_santuario * vec2(1.,1.55) + .5;
	q_s.x += .5*mod(floor(q_s.y),2.);
	vec2 junta_s = abs(fract(q_s)-.5);
	float borde_s = max(junta_s.x,junta_s.y)+grano_s*.058;
	float bloque_s = fract(sin(dot(floor(q_s),vec2(127.1,311.7)))*43758.54);
	float piedra_s = 1.-smoothstep(1.02,1.37,radio_s+grano_s*.3+bloque_s*.13);
	vec3 losa_s = mix(vec3(.155,.158,.15),vec3(.28,.266,.241),bloque_s)*(.94+grano_s*.38);
	losa_s *= 1.-.55*smoothstep(.454,.493,borde_s);
	losa_s *= 1.+.17*smoothstep(.4,.45,borde_s)*(1.-smoothstep(.45,.48,borde_s));
	float patina_ms = smoothstep(.32,.52,borde_s+.18*grano_s)*smoothstep(.17,.48,grano_s+.22*bloque_s);
	losa_s = mix(losa_s,vec3(.095,.143,.044),patina_ms*.68);
	col = mix(col,losa_s,piedra_s*.79*apaga*(1.-w.a));
	col *= mix(vec3(1.),mix(vec3(1.055,1.01,.96),vec3(.35,.52,.73),margen_s),zona_s);
	vec2 laxe_ms = (pm_real-foco_santuario)/celda + vec2(9.,3.);
	float r_ms = length(laxe_ms)+grano_s*.19;
	float halo_ms = smoothstep(1.48,2.38,r_ms)*(1.-smoothstep(3.12,4.35,r_ms));
	col *= mix(vec3(1.),vec3(.42,.64,.81),halo_ms);
	// Rojo: tramos de una casilla. Verde: recinto de tiro. Azul: umbrales.
	vec2 mapa_ms = local_santuario+vec2(23.,29.);
	vec4 tramos_ms = texture(plano_bosque,(mapa_ms+.5)/vec2(40.,92.));
	vec3 lectura_ms = tramos_ms.rgb;
	float paso_ms = smoothstep(.14,.93,lectura_ms.r+.31*grano_s+.12*sin(mapa_ms.y*3.2+mapa_ms.x*2.7));
	float vivo_ms = (1.-w.a)*apaga;
	vec3 tierra_ms = vec3(.32,.213,.112)*(.87+.25*grano_s+.12*marca4);
	col = mix(col,tierra_ms,paso_ms*.66*vivo_ms);
	// Losas partidas. Dos distancias a centros desplazados definen las juntas.
	vec2 deriva = vec2(texture(trazo,pm_real*.063).r,texture(trazo,pm_real.yx*.073+3.4).r)-.5;
	vec2 sendero = mapa_ms+deriva*.29+vec2(.107*sin(mapa_ms.y*2.7),.12*sin(mapa_ms.x*2.42));
	vec2 cantera = mat2(vec2(.963,.27),vec2(-.27,.963))*sendero*vec2(1.44,1.96);
	vec2 celda_l = floor(cantera);
	vec2 parte_l = fract(cantera);
	float proxima = 9.;
	float segunda = 9.;
	float tono_l = 0.;
	for(int iy=-1;iy<=1;iy++){
		for(int ix=-1;ix<=1;ix++){
			vec2 vecina = vec2(float(ix),float(iy));
			vec2 id_l = celda_l+vecina;
			vec3 azar_l = fract(sin(vec3(dot(id_l,vec2(41.7,289.1)),dot(id_l,vec2(324.3,17.1)),dot(id_l,vec2(62.1,153.4))))*15354.21);
			vec2 delta_l = vecina+.19+.62*azar_l.xy-parte_l;
			float dl = dot(delta_l,delta_l);
			segunda = min(segunda,max(dl,proxima));
			if(dl<proxima){ proxima=dl; tono_l=azar_l.z; }
		}
	}
	float junta_l = (segunda-proxima)*.58+.036*grano_s;
	float isla_l = texture(plano_bosque,(mapa_ms+.5+.72*deriva)/vec2(40.,92.)).a;
	float ruina_l = smoothstep(.31,.79,isla_l+.42*deriva.x+.34*grano_s+.45*(tono_l-.5));
	// Las gradas se hunden bajo el musgo al acercarse a los bordes de cada recinto.
	float distancia_l = min(length(mapa_ms-vec2(18.,61.)),min(length(mapa_ms-vec2(14.,26.)),length((mapa_ms-vec2(23.,29.))*vec2(1.,.84))));
	float curva_l = distancia_l+.35*deriva.x+.18*grano_s;
	float grada_l = smoothstep(1.05,1.42,curva_l)*(1.-smoothstep(1.68,2.52,curva_l));
	ruina_l = max(ruina_l,grada_l*smoothstep(.22,.77,tono_l+.47*deriva.y+.31*grano_s));
	float borde_l = smoothstep(.025,.088,junta_l);
	float erosion_l = smoothstep(.08,.2,junta_l+.07*grano_s);
	vec3 roca_l = mix(vec3(.146,.157,.126),vec3(.292,.258,.204),tono_l);
	roca_l *= (.87+.38*grano_s+.14*marca4+.11*(1.-erosion_l));
	vec3 musgo_l = mix(col*.81,vec3(.088,.13,.033),smoothstep(-.2,.36,deriva.y+.25*grano_s)*.68);
	float mantillo_l = smoothstep(.18,.88,isla_l+.24*grano_s+deriva.x)*(1.-borde_l*.86);
	col = mix(col,musgo_l,mantillo_l*.72*vivo_ms);
	col = mix(col,mix(musgo_l,roca_l,borde_l),ruina_l*.73*vivo_ms);
	// La luz cálida recorre el suelo entre claros, sin dibujar una línea.
	float sol_l = texture(luz_senda,(sendero+.5)/vec2(40.,92.)).r;
	float guia_l = smoothstep(.08,.94,sol_l+.34*deriva.y+.13*grano_s)*vivo_ms;
	col = mix(col,col*vec3(1.32,1.17,1.02)+vec3(.028,.014,.003),guia_l);
	float sala_ms = smoothstep(.27,.75,lectura_ms.g+.09*grano_s);
	col = mix(col,vec3(.071,.115,.146)*(.9+.28*grano_s+.12*marca4),sala_ms*.68);
	col *= mix(vec3(1.),vec3(.62,.79,.92),sala_ms);
	// Tierra ocre a este lado del pretil y losas frías al otro.
	vec2 p_ruina = mapa_ms;
	vec2 um_cap = (p_ruina-vec2(10.27,25.44))*vec2(1.05,.63);
	vec2 um_oc = (p_ruina-vec2(6.78,15.)) * vec2(.89,.46);
	vec2 um_do = (p_ruina-vec2(7.72,6.68))*vec2(.65,.97);
	float claro_tiro = 1.-smoothstep(.59,1.27,min(length(um_cap),min(length(um_oc),length(um_do)))+.15*grano_s);
	vec2 piso_hueco = abs(fract((mapa_ms+.5)*1.6)-.5);
	float borde_hueco = smoothstep(.44,.49,max(piso_hueco.x,piso_hueco.y)+.02*grano_s);
	col = mix(col,vec3(.30,.192,.094)*(.76+.26*grano_s+.19*marca4),claro_tiro*.66*vivo_ms);
	col = mix(col,mix(vec3(.089,.122,.127),vec3(.092,.123,.051),smoothstep(.19,.46,grano_s+.12*marca4))*(.96+.38*grano_s-.24*borde_hueco),sala_ms*.61);
	float entrada_ms = smoothstep(.16,.88,lectura_ms.b);
	vec3 entrada_color_ms = mapa_ms.x<18. ? vec3(.145,.195,.165) : vec3(.309,.206,.109);
	col = mix(col,entrada_color_ms*(.82+.39*grano_s),entrada_ms*.53*vivo_ms);
	float centro_ms = length(mapa_ms-vec2(18.,61.))+.16*grano_s;
	float anillo_ms = smoothstep(1.09,1.81,centro_ms)*(1.-smoothstep(2.22,3.8,centro_ms));
	col *= mix(vec3(1.),vec3(.44,.62,.75),anillo_ms*vivo_ms);
	vec3 granito_muro = mix(vec3(.135,.138,.101),vec3(.269,.244,.193),.57+.32*tono_l)*(.92+.26*grano_s+.14*marca4);
	col = mix(col,granito_muro*(.86+.14*borde_l),(1.-smoothstep(.97,1.57,centro_ms+.28*deriva.y))*.78*vivo_ms);
	col = mix(col,musgo_l,grada_l*(1.-borde_l)*.41*vivo_ms);
"""
var linde := preload("res://laboratorios/linde_santuario.gd").new()
var vestido := preload("res://laboratorios/vestido_santuario.gd").new()
var salto: Button
var en_laxe := false
@export var ruta_principal := false
@export var desde_terrafina := false
var boca
var modo := 0
var listo := false
var boton := Button.new()
var braseros := []
var suelo: ShaderMaterial
var base: Shader
var santuario: Shader
var luz := OmniLight3D.new()
var pintura
var centro: Vector3
@onready var nivel = get_parent()

func _enter_tree() -> void:
	Ocluso3D.preparar()

func _ready() -> void:
	await get_tree().process_frame
	pintura = nivel.get_node_or_null("Pintura")
	for i in 600:
		if pintura != null and pintura.listo and is_instance_valid(nivel._jugador):
			break
		await get_tree().process_frame
		pintura = nivel.get_node_or_null("Pintura")
	if pintura == null or not pintura.listo:
		push_error("No se pudo cargar Pintura")
		return
	var pz = nivel.get_node("Puzles")
	for id in ["cats8_bc","cats8_bb","cats8_ba"]:
		braseros.append(pz.nodo(id))
	centro = braseros[1].global_position
	add_child(vestido)
	vestido.montar()
	add_child(linde)
	linde.preparar(nivel,braseros)
	plano = _plano()
	guia = _guia()
	if desde_terrafina:
		boca = preload("res://laboratorios/boca_terrafina.gd").new()
		add_child(boca)
		boca.crear(true)
		if ruta_principal:
			nivel._hud_oculto=true
			# En la ruta ya se conoce Muro. La ceremonia debe enseñar el engarce del cofre.
			var piedra = pz.nodo("cats5_cofre")
			if piedra != null and piedra.glifo == "muro" and "muro" in Repertoire.active_sigils():
				piedra.glifo = ""
			set_process_input(false)
		else:
			pz.nodo("a_salida_1").destino = "Cueva_Terrafina:llegada_m1"
			Niveles.registrar("Cueva_Terrafina","res://laboratorios/PasadizoNatural.tscn")
		if nivel.cp_modo == 2:
			nivel.cp_elev = 66.
			nivel.cp_fov = 46.
		nivel._camara_salto = true
	else:
		var c := Vector2i(23,32)
		var pos := Terreno3D.centro_de(c,Terreno3D.y_pies(c))
		get_tree().get_first_node_in_group("spellcaster").jugador.position = pos
		nivel._jugador.position = pos
		nivel._camara_salto = true
		nivel._hud_oculto = true
		nivel._raton_liberado = true
		Repertoire.unlock_sigil("muro")
	suelo = nivel._mat_suelo
	base = suelo.shader
	var marca := "col *= mix(vec3(1.),pintura4,(1.-w.a)*apaga);"
	if not base.code.contains(marca):
		push_error("Ha cambiado el suelo P5")
		return
	santuario = Shader.new()
	santuario.code = base.code.replace("void fragment()", "uniform sampler2D plano_bosque : filter_linear, repeat_disable;\nuniform sampler2D luz_senda : filter_linear, repeat_disable;\nuniform vec2 foco_santuario;\nvoid fragment()").replace(marca,marca+PISO)
	add_child(luz)
	luz.global_position = centro+Vector3(0,4.4,1.8)
	luz.light_color = Color("ffe6b7")
	luz.omni_range = 8.5
	luz.omni_attenuation = 1.65
	var capa := CanvasLayer.new()
	capa.visible = not ruta_principal
	capa.layer = 95
	add_child(capa)
	capa.add_child(boton)
	boton.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	boton.offset_left = -334
	boton.offset_right = -18
	boton.offset_top = 12
	boton.offset_bottom = 60
	boton.focus_mode = Control.FOCUS_NONE
	boton.add_theme_font_size_override("font_size",17)
	for estado in ["normal","hover","pressed"]:
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color("182e31") if estado=="normal" else Color("305156")
		estilo.set_corner_radius_all(10)
		estilo.set_border_width_all(1)
		estilo.border_color = Color("dac596")
		boton.add_theme_stylebox_override(estado,estilo)
	salto = boton.duplicate() as Button
	capa.add_child(salto)
	salto.offset_top = 68
	salto.offset_bottom = 116
	salto.text = "Ir a la laxe de Rebote    ·    Ctrl+6"
	recorrido = boton.duplicate() as Button
	capa.add_child(recorrido)
	recorrido.offset_top = 124
	recorrido.offset_bottom = 172
	recorrido.text = "›  Bifurcación    ·    Ctrl+7"
	recorrido.pressed.connect(func(): ver_tramo(vista+1))
	salto.pressed.connect(viajar)
	if not desde_terrafina or nivel.cp_modo == 2:
		nivel.cp_dist = 14.5 if desde_terrafina else 12.
	boton.pressed.connect(alternar)
	poner(2)
	listo = true

func viajar() -> void:
	ver_tramo(7 if en_laxe else 6)

func alternar() -> void:
	poner((modo+1)%3)

func _input(e: InputEvent) -> void:
	# Antes de que la cámara recapture el cursor al pulsar en el laboratorio.
	if listo and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		if recorrido.get_global_rect().has_point(e.position):
			recorrido.pressed.emit()
		elif salto.get_global_rect().has_point(e.position):
			salto.pressed.emit()
		elif boton.get_global_rect().has_point(e.position):
			boton.pressed.emit()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if listo and e is InputEventKey and e.pressed and not e.echo and e.ctrl_pressed and e.keycode in [KEY_6,KEY_7]:
		if e.keycode==KEY_6:
			viajar()
		else:
			ver_tramo(vista+1)
		get_viewport().set_input_as_handled()
	if listo and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F6:
		alternar()
		get_viewport().set_input_as_handled()

func poner(n: int) -> void:
	modo = n
	if suelo.shader == santuario:
		suelo.shader = base
	pintura.poner(0 if n==0 else 6)
	if n==2:
		suelo.shader = santuario
		suelo.set_shader_parameter("plano_bosque",plano)
		suelo.set_shader_parameter("luz_senda",guia)
		suelo.set_shader_parameter("trazo",pintura.detalle.textura)
		suelo.set_shader_parameter("foco_santuario",Vector2(centro.x,centro.z))
	vestido.visible = n==2
	if boca!=null:
		boca.visible = n==2
	linde.aplicar(n==2)
	luz.visible = n==2
	boton.text = NOMBRES[n]+"      ›   Cambiar  F6"

func _process(_delta: float) -> void:
	# En el comparador el rótulo de zona taparía el objeto de la prueba.
	if listo and vista>=0:
		var rotulo := get_tree().root.get_node_or_null("RotuloZona")
		if rotulo!=null:
			rotulo.visible = false
	if listo and desde_terrafina and nivel.cp_modo==2:
		var pj:Vector3=nivel._jugador.global_position
		var cam:Camera3D=nivel._camara
		var apertura := smoothstep(0.,6.,87.5-pj.z/Terreno3D.casilla)
		nivel.cp_elev = lerpf(66.,57.,apertura)
		cam.global_position = pj + Vector3.UP*.45 + cam.global_basis.z*nivel.cp_dist
	if listo and desde_terrafina and modo==2:
		boca.actualizar(nivel._jugador.global_position,nivel._camara)
	if listo and modo==2:
		vestido.actualizar(nivel._jugador.global_position,nivel._camara)
		var llamas := 0
		for b in braseros:
			if b.is_lit:
				llamas += 1
		luz.light_energy = .85 + (1.26 if llamas==3 else 0.)

const VISTAS := [
	["Bifurcación",18,39,0.,18.],
	["Piedra de Muro",18,63,0.,16.],
	["Sendero",18,49,0.,11.],
	["Capilla",10,26,54.,11.],
	["Antorcha oculta",6,15,-90.,11.],
	["Doble rebote",8,7,0.,11.],
	["Laxe",14,28,0.,14.],
	["Tres braseros",23,32,0.,12.],
	["Entrada",30,87,0,15],
	["Vereda de zarzas",29,80,13,11],
	["Claro de las lesmas",27,71,0,17],
	["Cuatro antorchas",31,65,0,15],
	["Triángulo",31,55,0,15],
	["Cortina de zarzas",18,54,0,12],
	["Emboscada",18,41,90,16],
	["Contrafuego",24,25,0,15],
	["Corro del chamán",20,12,0,17],
	["Paso al este",26,9,-90,12],
	["Salida al bosque",33,7,0,15]
]
var recorrido:Button
var vista := -1
var plano:ImageTexture
var guia:ImageTexture

const HUELLAS := [Rect2i(14,29,1,3),Rect2i(22,31,2,2),Rect2i(18,46,1,2),Rect2i(30,85,1,2),Rect2i(18,54,1,2),Rect2i(24,33,2,1),Rect2i(16,19,1,1),Rect2i(26,24,2,1),Rect2i(17,58,2,2),Rect2i(18,63,2,2),Rect2i(14,35,1,3),Rect2i(21,36,2,2),Rect2i(26,32,2,2),Rect2i(30,81,2,2),Rect2i(30,83,2,4),Rect2i(29,79,1,3),Rect2i(23,67,2,2),Rect2i(27,67,2,1),Rect2i(29,62,6,1),Rect2i(30,52,3,2),Rect2i(17,52,3,1),Rect2i(17,42,3,2),Rect2i(22,21,2,2),Rect2i(23,9,7,1),Rect2i(32,7,3,3),Rect2i(16,15,2,2)]

func _plano() -> ImageTexture:
	var img := Image.create(40,92,false,Image.FORMAT_RGBA8)
	var m = linde.mapa
	for y in range(1,91):
		for x in range(1,39):
			var c := Vector2i(x,y)
			var camino:bool = m[y][x] in [".","g"] and ((m[y][x-1]=="#" and m[y][x+1]=="#") or (m[y-1][x]=="#" and m[y+1][x]=="#"))
			var recinto := Rect2i(7,23,2,4).has_point(c) or Rect2i(9,13,2,5).has_point(c) or Rect2i(7,4,5,1).has_point(c)
			var umbral := x in [14,22] and y in [35,36,37]
			var calzada := 0.
			if m[y][x] in [".","g","S","T"]:
				for tramo in HUELLAS:
					if tramo.has_point(c):
						calzada = .75+.13*sin(x*3.2+y*1.6)
						break
			if desde_terrafina and y>=83:
				calzada=0.
			img.set_pixel(x,y,Color(float(camino),float(recinto),float(umbral),calzada))
	return ImageTexture.create_from_image(img)

func ver_tramo(i:int) -> void:
	vista = i%VISTAS.size()
	var v:Array = VISTAS[vista]
	var c := Vector2i(v[1],v[2])
	if vista==6 and not nivel.get_node("Puzles").nodo("cats10_premio").es_oculto:
		c = Vector2i(14,27)
	var p := Terreno3D.centro_de(c,Terreno3D.y_pies(c))
	get_tree().get_first_node_in_group("spellcaster").jugador.position = p
	nivel._jugador.position = p
	nivel._giro_cam = v[3]
	nivel.cp_dist = v[4]
	nivel._camara_salto = true
	en_laxe = vista==6
	salto.text = ("Ir a los tres braseros" if en_laxe else "Ir a la laxe de Rebote")+"    ·    Ctrl+6"
	recorrido.text = "›  "+VISTAS[(vista+1)%VISTAS.size()][0]+"    ·    Ctrl+7"
const RUTAS := [
	[[30,87],[31,84],[30,82],[29,80],[29,76],[28,73]],
	[[27,71],[26,68],[23,67],[23,65],[20,64],[18,63],[18,61],[18,58],[19,56],[18,53],[18,49]],
	[[28,69],[28,66],[30,64],[31,62]],[[29,60],[29,56],[31,53]],
	[[18,46],[18,43],[17,41],[18,39],[15,37],[14,34],[14,28]],
	[[18,39],[21,37],[22,35],[23,32],[23,30]],
	[[27,33],[27,26],[25,24]],[[16,23],[16,18],[18,15]],
	[[21,12],[23,10],[25,9],[31,9],[33,7]]
]
func _guia() -> ImageTexture:
	var luz_m := Image.create(40,92,false,Image.FORMAT_R8)
	for ruta in RUTAS:
		for i in range(1,ruta.size()):
			var a := Vector2(ruta[i-1][0],ruta[i-1][1])
			var b := Vector2(ruta[i][0],ruta[i][1])
			for y in range(int(minf(a.y,b.y))-1,int(maxf(a.y,b.y))+2):
				for x in range(int(minf(a.x,b.x))-1,int(maxf(a.x,b.x))+2):
					if linde.mapa[y][x] not in [".","g","z","S","T"]:
						continue
					var p := Vector2(x,y)
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
					var f := (1.-smoothstep(.0,1.55,d))*(.71+.21*sin(x*1.35+y*.92))
					luz_m.set_pixel(x,y,Color(maxf(luz_m.get_pixel(x,y).r,f),0,0))
	return ImageTexture.create_from_image(luz_m)





