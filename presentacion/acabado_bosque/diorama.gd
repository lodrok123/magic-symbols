extends CanvasLayer
## V10 · Diorama: desenfoque de lente, color y contraste. En el juego va en la capa 0
## (la del tilt-shift y la viñeta, que se apagan) para que el HUD quede por encima.
const COLOR := """
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D escena : hint_screen_texture, repeat_disable, filter_linear;
uniform float tono;
uniform float contraste;
uniform sampler2D ramas : repeat_enable, filter_linear;
uniform sampler2D copas : repeat_disable, filter_linear;
uniform vec2 centro_bosque;
uniform vec2 escala_vista;
uniform float ancho_mundo;
uniform float atmosfera;
uniform float fase_fija = -1.0;
void fragment(){
	vec3 c = textureLod(escena,SCREEN_UV,0.0).rgb;
	float y = dot(c,vec3(0.2126,0.7152,0.0722));
	// Quitar la dominante amarilla de la vegetación sin enfriar la arena.
	float bosque = smoothstep(-0.06,0.14,c.g-c.r)*smoothstep(0.07,0.38,c.g-c.b);
	float sombra = 1.0-smoothstep(0.13,0.58,y);
	vec3 corregido = c + bosque*vec3(-0.055,-0.012,0.058);
	corregido += vec3(-0.010,0.013,0.034)*sombra;
	corregido += vec3(0.023,0.009,-0.006)*smoothstep(0.63,0.95,y);
	c = mix(c,corregido,tono);
	// Curva suave de luminancia que mantiene los extremos y el detalle del agua.
	float l = dot(c,vec3(0.2126,0.7152,0.0722));
	float s = l*(1.0-l)*(l-0.46)*0.53;
	vec2 radio = (SCREEN_UV-0.5)*vec2(1.48,1.66);
	float margen = smoothstep(0.25,1.13,dot(radio,radio));
	c = (c + s*contraste)*(1.0-0.14*margen*contraste);
	// V13 · Atmósfera: bruma baja que se mueve despacio (más bajo las copas y junto al agua)
	// y haces de luz cálida en la parte alta del encuadre, anclados al mundo.
	if(atmosfera>0.0){
		float t = fase_fija<0.0 ? TIME : fase_fija;
		vec2 p = centro_bosque+(SCREEN_UV-0.5)*escala_vista;
		vec4 entorno = texture(copas,p/ancho_mundo);
		float velo = texture(ramas,p/29.0+vec2(-0.006,0.002)*t).r;
		float niebla = (0.25+entorno.b*0.52+entorno.a*0.28)*smoothstep(0.23,0.81,velo);
		niebla *= 0.26+0.74*(1.0-smoothstep(0.02,0.64,SCREEN_UV.y));
		c = mix(c,vec3(0.70,0.85,0.86),niebla*0.32);
		float eje = p.x+0.41*p.y+sin(t*0.31+p.x*0.8)*0.065;
		float franja = texture(ramas,vec2(eje*0.035,p.y*0.002)).r;
		float detalle = texture(ramas,vec2(eje*0.13,p.y*0.008)).r;
		float haz = smoothstep(0.54,0.79,franja*0.70+detalle*0.30);
		float paso = 1.0-smoothstep(0.04,0.77,SCREEN_UV.y);
		c += (1.0-c)*vec3(1.0,0.91,0.56)*haz*paso*0.34;
	}
	COLOR = vec4(clamp(c,0.0,1.0),1.0);
}
"""
var camara: Camera3D
var referencia: CameraAttributes
var lente: CameraAttributesPractical
var acabado := ShaderMaterial.new()

func preparar(cam: Camera3D, capa: int = 0) -> void:
	layer = capa
	camara = cam
	referencia = cam.attributes
	lente = referencia.duplicate() if referencia is CameraAttributesPractical else CameraAttributesPractical.new()
	var pantalla := ColorRect.new()
	pantalla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pantalla.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	acabado.shader = Shader.new()
	acabado.shader.code = COLOR
	pantalla.material = acabado
	add_child(pantalla)
	enfocar(40.0)

## `distancia`: de la cámara al punto del suelo que se ve en el centro (el
## laboratorio la deja fija a 40 u; el juego la mide cada fotograma).
func enfocar(distancia: float) -> void:
	# Convertir la altura del encuadre en profundidad a lo largo del eje óptico.
	var eje := camara.global_basis.z
	var semi := camara.size*0.5*Vector2(eje.x,eje.z).length()/maxf(absf(eje.y),0.15)
	lente.dof_blur_far_enabled = true
	lente.dof_blur_near_enabled = true
	lente.dof_blur_far_distance = distancia+maxf(1.40,semi*0.56)
	lente.dof_blur_far_transition = maxf(1.0,semi*0.55)
	lente.dof_blur_near_distance = maxf(0.5,distancia-maxf(3.75,semi*0.88))
	lente.dof_blur_near_transition = maxf(3.8,semi*0.85)
	lente.dof_blur_amount = lerpf(0.042,0.057,smoothstep(5.0,10.0,camara.size))
	# V13: qué trozo del mundo se ve, para anclar la bruma y los haces al suelo.
	var centro := camara.global_position-eje*distancia
	var tam := camara.get_viewport().get_visible_rect().size
	acabado.set_shader_parameter("centro_bosque",Vector2(centro.x,centro.z))
	acabado.set_shader_parameter("escala_vista",Vector2(tam.x/tam.y,1.0/maxf(0.2,eje.y))*camara.size)

## `ambiente`: V13, bruma y haces de luz.
func aplicar(capas: Vector3, ambiente: bool = false) -> void:
	camara.attributes = lente if capas.x>0 else referencia
	visible = capas.y+capas.z>0 or ambiente
	acabado.set_shader_parameter("atmosfera",1.0 if ambiente else 0.0)
	acabado.set_shader_parameter("tono",capas.y)
	acabado.set_shader_parameter("contraste",capas.z)
