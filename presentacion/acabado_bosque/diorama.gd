extends CanvasLayer
## V10 · Diorama: desenfoque de lente, color y contraste. En el juego va en la capa 0
## (la del tilt-shift y la viñeta, que se apagan) para que el HUD quede por encima.
const COLOR := """
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D escena : hint_screen_texture, repeat_disable, filter_linear;
uniform float tono;
uniform float contraste;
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

func aplicar(capas: Vector3) -> void:
	camara.attributes = lente if capas.x>0 else referencia
	visible = capas.y+capas.z>0
	acabado.set_shader_parameter("tono",capas.y)
	acabado.set_shader_parameter("contraste",capas.z)
