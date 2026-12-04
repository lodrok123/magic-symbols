extends Node
## Memoria visual local. La espuma nunca escribe en el agua física.
const CODIGO = """
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D anterior : filter_linear, repeat_disable;
uniform vec4 impactos[8];
uniform int cuantos=0;
uniform float paso=0.033333;
uniform vec2 corriente=vec2(0.012,0.003);
void fragment(){
 vec2 px=1.0/vec2(textureSize(anterior,0));
 vec2 uv=UV-corriente*paso;
 float h=texture(anterior,uv).r;
 float vecinos=(texture(anterior,uv+vec2(px.x,0)).r+texture(anterior,uv-vec2(px.x,0)).r+texture(anterior,uv+vec2(0,px.y)).r+texture(anterior,uv-vec2(0,px.y)).r)*0.25;
 h=mix(h,vecinos,0.08)*exp(-paso*0.9);
 for(int i=0;i<8;i++){if(i>=cuantos)break;vec2 d=UV-impactos[i].xy;float r=length(d);float anillo=exp(-pow((r-impactos[i].w)/max(impactos[i].w*0.32,0.003),2.0));h+=anillo*impactos[i].z;}
 float borde=min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y));
 COLOR=vec4(clamp(h,0.0,1.0)*smoothstep(0.005,0.03,borde),0,0,1);
}
"""
var vistas: Array[SubViewport] = []
var materiales: Array[ShaderMaterial] = []
var actual: int = 0
var acumulado: float = 0.0
var cola: Array[Vector4] = []
var activa: bool = true

func _ready() -> void:
	for i in range(2):
		var v := SubViewport.new()
		v.size=Vector2i(128,128)
		v.disable_3d=true
		v.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(v)
		var rect := ColorRect.new()
		rect.size=Vector2(128,128)
		var mat := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code=CODIGO
		mat.shader=sh
		rect.material=mat
		v.add_child(rect)
		vistas.append(v)
		materiales.append(mat)

func impacto(p: Vector2, fuerza: float = 0.5, radio: float = 0.035) -> void:
	if cola.size()<8: cola.append(Vector4(p.x,p.y,fuerza,radio))

func textura() -> Texture2D:
	return vistas[actual].get_texture() if vistas.size()==2 else null

func _process(delta: float) -> void:
	if not activa: return
	acumulado+=delta
	if acumulado<1.0/30.0: return
	var paso:float=minf(acumulado,0.2)
	acumulado=0.0
	var destino: int=1-actual
	var m: ShaderMaterial=materiales[destino]
	m.set_shader_parameter("anterior",vistas[actual].get_texture())
	m.set_shader_parameter("paso",paso)
	m.set_shader_parameter("cuantos",cola.size())
	var entradas: Array[Vector4]=[]
	for i in range(8): entradas.append(cola[i] if i<cola.size() else Vector4.ZERO)
	m.set_shader_parameter("impactos",entradas)
	cola.clear()
	vistas[destino].render_target_update_mode=SubViewport.UPDATE_ONCE
	actual=destino
