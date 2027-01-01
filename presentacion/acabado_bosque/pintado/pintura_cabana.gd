extends Node
## Comparador local. Los shaders originales quedan disponibles para volver al instante.
const PINCEL := """
uniform sampler2D trazo : repeat_enable, filter_linear_mipmap;
vec3 claro(vec2 p, float camino) {
	vec2 q = vec2(p.x*0.76-p.y*0.65,p.x*0.65+p.y*0.76);
	float masa = textureLod(trazo,q*vec2(.024,.046),0.).r;
	float hoja = textureLod(trazo,p*.12,0.).r;
	float sol = smoothstep(.51,.57,masa*.78+hoja*.22);
	float orilla = smoothstep(4.,15.,abs(p.x-30.)+max(0.,p.y-34.)*.65);
	float abierto = 1.-smoothstep(1.0,3.8,length((p-vec2(31.,33.))*vec2(.8,1.3)));
	sol = max(sol,abierto*.9)*(1.-orilla*.76);
	vec3 sombra = mix(vec3(.29,.44,.55),vec3(.68,.63,.85),camino);
	sombra *= mix(vec3(1.),vec3(.39,.62,.82),orilla);
	return mix(sombra,mix(vec3(1.09,.92,.72),vec3(2.6,1.54,1.19),camino),sol);
}
"""
const SUELO := """
	vec2 pincel = vec2(pm_real.x-pm_real.y*.83,pm_real.y+pm_real.x*.83);
	pincel.y += .14*sin(pincel.x*1.6)+.06*vf.g;
	float veta = texture(trazo,pincel*vec2(.14,.81)).r;
	float veta2 = texture(trazo,pincel*vec2(.28,1.7)).r;
	float golpe = smoothstep(.56,.60,veta*.72+veta2*.28);
	col *= mix(vec3(1.),claro(pm_real,v4_senda)*(.92+.26*golpe+.11*smoothstep(.48,.52,veta2)),v4_f);
"""
const COLOR := """
	// Agrupar pinceladas cercanas sin arrastrar colores al otro lado de una silueta.
	vec3 suma = c;
	float peso = 1.;
	for(int i=-2;i<=2;i++){
		vec2 paso = vec2(float(i),float(i)*-.55)*SCREEN_PIXEL_SIZE;
		vec3 vecino = textureLod(escena,SCREEN_UV+paso,0.).rgb;
		float k = 1.-smoothstep(.07,.24,length(vecino-c));
		suma += vecino*k;
		peso += k;
	}
	c = suma/peso;
	float valor = dot(c,vec3(.213,.715,.072));
	float frio = 1.-smoothstep(.14,.54,valor);
	float verde = smoothstep(.015,.14,c.g-c.b)*smoothstep(-.07,.08,c.g-c.r);
	c *= mix(vec3(1.),vec3(.79,.93,1.04),verde);
	c = mix(c,c*vec3(.61,.86,1.04)+vec3(.016,.043,.054),frio);
	c += vec3(.083,.022,-.025)*smoothstep(.53,.87,valor);
	c *= 1.-.24*smoothstep(.12,.43,dot(SCREEN_UV-.5,SCREEN_UV-.5));
"""

var cambios: Array = []
var version := 0
var filtrado := false
var pincel := preload("res://presentacion/acabado_bosque/pintado/cabana_pincel.gd").new()
var detalle := preload("res://presentacion/acabado_bosque/pintado/cabana_detalle.gd").new()
var listo := false
var cartel := Label.new()
var vista := Camera3D.new()
var niebla: Color
var densidad: float
var ambiente: Color
var ruido: Texture2D
var helechos: Array[Node3D] = []
var lente: CameraAttributes
var porche := OmniLight3D.new()
@onready var lugar = get_parent()

func _ready() -> void:
	await get_tree().process_frame
	while lugar._acabado_bosque != null and not lugar._acabado_bosque.hecho:
		await get_tree().process_frame
	var bosque = lugar._acabado_bosque
	if bosque == null or not bosque.listo:
		push_error("La comparación necesita el acabado de bosque")
		return
	ruido = bosque.luz.ruido
	niebla = lugar._env.fog_light_color
	densidad = lugar._env.fog_density
	ambiente = lugar._env.ambient_light_color
	_preparar(lugar._mat_suelo,"col *= iluminacion_v8(pm_real);",SUELO,true)
	_preparar(lugar._hierba_v4._mat_matojo,"tinte *= iluminacion_v8(origen.xz);","tinte *= claro(origen.xz,0.) * vec3(.89,.94,1.);",true)
	_preparar(bosque.diorama.acabado,"float y = dot(c,",COLOR+"\n float y = dot(c,",false)
	lente = lugar._camara.attributes
	for piedra in lugar._mats_luz:
		if not piedra.shader.resource_path.ends_with("v7_piedra.gdshader"):
			continue
		_preparar(piedra,"ALBEDO = col;", """
			// Mantener la pizarra limpia. Reservar el musgo para el granito elevado.
			float altura_cab = smoothstep(.20,.52,mundo.y-suelo_y);
			float canto_cab = smoothstep(.56,.73,n_mundo.y + .3*(n4.r-.5));
			float faceta = smoothstep(-.12,.34,dot(n_mundo,vec3(-.72,.51,.23))+.15*(n4.g-.5));
			vec3 roca_cab = col*mix(vec3(.25,.33,.51),vec3(.78,.76,.76),faceta);
			float mata_cab = texture(ruido,mundo.xz*.08).r;
			roca_cab = mix(roca_cab,vec3(.115,.16,.026),canto_cab*smoothstep(.52,.65,mata_cab+.15*(n4.g-.5))*.86);
			col = mix(col,roca_cab,altura_cab);
			ALBEDO = col;""",false)
	add_child(porche)
	porche.position = Vector3(11.5*Terreno3D.casilla,2.4,11.12*Terreno3D.casilla)
	porche.light_color = Color(1.,.61,.28)
	porche.light_energy = 5.
	porche.omni_range = 4.2
	# Frondas en los márgenes de la entrada, fuera de la senda.
	for d in [[8.0,18.3,1.65],[8.65,18.7,1.12],[9.1,19.1,1.4],[17.6,18.9,1.3],[18.4,18.35,1.65],[18.9,18.0,1.0]]:
		var q := Vector2(d[0],d[1])*Terreno3D.casilla
		var planta = lugar._v4_pieza(lugar.PN+"pn_fantasyforest_largefern3.tscn",Vector3(q.x,lugar._y_suelo(q),q.y),d[2],"helecho")
		if planta:
			helechos.append(planta)
	add_child(vista)
	vista.current = false
	var capa := CanvasLayer.new()
	capa.layer = 90
	add_child(capa)
	capa.add_child(cartel)
	cartel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cartel.position += Vector2(-365,-58)
	cartel.size = Vector2(730,36)
	cartel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cartel.add_theme_font_size_override("font_size",17)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(.035,.09,.10,.9)
	fondo.set_corner_radius_all(8)
	cartel.add_theme_stylebox_override("normal",fondo)
	detalle.preparar(lugar,cambios,ruido)
	pincel.preparar(lugar,detalle,cambios)
	listo = true
	poner(3,true)

func _preparar(mat: ShaderMaterial, clave: String, cambio: String, pincel: bool) -> void:
	var codigo := mat.shader.code
	if not codigo.contains(clave):
		push_error("Cabaña sin enganche para "+clave)
		return
	if pincel:
		var inicio := "void vertex()" if codigo.contains("void vertex()") else "void fragment()"
		codigo = codigo.replace(inicio,PINCEL+inicio)
	var sh := Shader.new()
	if mat == lugar._acabado_bosque.diorama.acabado:
		codigo = codigo.replace("niebla*0.32","niebla*0.055").replace("haz*paso*0.34","haz*paso*0.065")
	sh.code = codigo.replace(clave,cambio)
	cambios.append([mat,mat.shader,sh,pincel])

func poner(nueva: int, filtro := false) -> void:
	if version >= 2:
		pincel.aplicar(false,false)
		detalle.aplicar(false)
	version = nueva
	filtrado = filtro and version >= 2
	var si := version > 0
	porche.visible = si
	for planta in helechos:
		planta.visible = si
	lugar._camara.attributes = lugar._acabado_bosque.diorama.referencia if si else lente
	for c in cambios:
		c[0].shader = c[2] if si else c[1]
		if si and c[3]:
			c[0].set_shader_parameter("trazo",ruido)
	lugar._env.fog_light_color = Color(.085,.29,.32) if si else niebla
	lugar._env.fog_density = .34 if si else densidad
	lugar._env.ambient_light_color = Color(.51,.69,.8) if si else ambiente
	if version >= 2:
		detalle.aplicar(true)
		pincel.aplicar(version == 3,filtrado)
	cartel.text = ["Original","Pintado 1","Pintado 2","Pintado 3"][version]+(" + filtro" if filtrado else "")+"   ·   F Filtro   ·   G Rocas y matas   ·   B V1/V2   ·   N Original   ·   O Cámara   ·   H Ocultar"

func _process(_delta: float) -> void:
	if not filtrado:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(lugar._jugador):
		return
	var pies: Vector3 = lugar._jugador.global_position
	var tam := get_viewport().get_visible_rect().size
	var centro := cam.unproject_position(pies+Vector3.UP*.58)/tam
	pincel.material.set_shader_parameter("reserva_pj",Vector3(centro.x,centro.y,maxf(.026,absf(cam.unproject_position(pies).y/tam.y-centro.y)*1.44)))

func _input(e: InputEvent) -> void:
	if not listo or not e is InputEventKey or not e.pressed or e.echo or e.ctrl_pressed or e.alt_pressed:
		return
	match e.keycode:
		KEY_F: poner(maxi(version,2),not filtrado)
		KEY_G: poner(2 if version==3 else 3,filtrado)
		KEY_B: poner(1 if version == 2 else 2)
		KEY_N: poner(0 if version else 2)
		KEY_H: cartel.visible = not cartel.visible
		KEY_O: conjunto(not vista.current)
		_: return
	get_viewport().set_input_as_handled()

func conjunto(si: bool) -> void:
	if not si:
		lugar._camara.make_current()
		return
	# Mismo punto de vista de la captura de conjunto incluso al entrar desde el sur.
	var celda := Vector2i(13,14)
	var foco := Terreno3D.centro_de(celda,Terreno3D.y_pies(celda))
	foco.z -= 1.53
	vista.set_perspective(55.,lugar._camara.near,lugar._camara.far*3.)
	vista.rotation_degrees = Vector3(-36,0,0)
	vista.global_position = foco + vista.global_basis.z * 23.8
	vista.make_current()
