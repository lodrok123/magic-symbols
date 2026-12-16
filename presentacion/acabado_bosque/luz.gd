extends RefCounted
## V8. Materiales del laboratorio, con la misma proyección solar en cada capa.
var campo: Texture2D
var ruido: Texture2D
var ancho: float
var direccion: Vector2
var materiales: Array[ShaderMaterial] = []
var entorno: Environment
var ambiente: Color
var energia: float
var sol: DirectionalLight3D
var tono: Color
var fijo: bool

const PARAM := """
uniform sampler2D ramas_lab : filter_linear,repeat_enable;
uniform sampler2D arboles_lab : filter_linear,repeat_disable;
uniform vec2 sol_lab;
uniform float campo_lab;
uniform vec3 luz_lab = vec3(0.0);
vec3 iluminacion_v8(vec2 p){
	if(luz_lab.x+luz_lab.y < 0.01) return vec3(1.0);
	float tiempo_lab = TIME * 0.48;
	vec2 brisa_lab = vec2(sin(tiempo_lab+p.y*0.57),cos(tiempo_lab*0.73+p.x*0.45));
	vec2 rayos_lab = p + sol_lab*3.65 + brisa_lab*0.09;
	float masa_lab = textureLod(arboles_lab,rayos_lab/campo_lab,0.0).a;
	float baja_lab = textureLod(arboles_lab,(p+sol_lab*1.72)/campo_lab,0.0).a;
	float sombra_lab = smoothstep(0.01,0.90,max(masa_lab,baja_lab*0.76));
	float ramas_a = textureLod(ramas_lab,(rayos_lab+brisa_lab*0.08)/17.0,0.0).r;
	float ramas_b = textureLod(ramas_lab,(p-brisa_lab*0.14)/6.7,0.0).r;
	float hueco_lab = smoothstep(0.48,0.66,ramas_a*0.66+ramas_b*0.34);
	float mancha_lab = smoothstep(0.01,0.48,max(masa_lab,baja_lab))*hueco_lab;
	vec3 frio_lab = mix(vec3(1.0),vec3(0.53,0.69,0.86),sombra_lab*luz_lab.y*(1.0-hueco_lab*luz_lab.x));
	return frio_lab*mix(vec3(1.0),vec3(1.36,1.21,1.04),mancha_lab*luz_lab.x);
}
"""
const BORDE := """
	vec3 n_lab = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
	float perfil_lab = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),1.8);
	float cara_lab = smoothstep(-0.2,0.85,dot(n_lab,normalize(vec3(sol_lab.x,0.64,sol_lab.y))));
	float borde_lab = perfil_lab*cara_lab*luz_lab.z;
	a.rgb *= mix(vec3(1.0),vec3(0.78,0.91,1.05),luz_lab.z*(1.0-cara_lab));
	brillo_extra += vec3(0.29,0.22,0.075)*borde_lab;
	if (copa_v11 > 0.0) {
		float verde_v11 = smoothstep(-0.15,0.07,(a.g-a.r)/max(a.g,0.01))*smoothstep(0.01,0.14,a.g-a.b);
		float alto_v11 = clamp((vy-caja_y.x)/max(0.001,caja_y.y),0.0,1.0);
		float hojas_v11 = verde_v11*smoothstep(0.17,0.43,alto_v11);
		float interior_v11 = 1.0-smoothstep(0.28,0.96,alto_v11+0.12*n_lab.y);
		vec3 matiz_v11 = mix(vec3(0.58,0.83,1.16),vec3(1.05,1.02,0.78),variedad_v11);
		matiz_v11 *= mix(vec3(1.08,1.06,0.98),vec3(0.52,0.66,0.78),interior_v11);
		a.rgb *= mix(vec3(1.0),matiz_v11,hojas_v11);
		float paso_v11 = perfil_lab*smoothstep(0.12,0.95,alto_v11)*hojas_v11;
		brillo_extra += vec3(0.23,0.28,0.065)*paso_v11*(0.24+0.76*cara_lab);
	}
	ALBEDO = a.rgb;
"""
## V11 · Copas: cada árbol gira y cambia un poco de tamaño y de matiz (su semilla sale de la
## posición). Gira la copa y no el pie, sobre el eje del árbol; la corteza va en el mismo
## material que las hojas, así que giran juntas.
const ARBOL := """
uniform float copa_v11 = 0.0;
varying float variedad_v11;
void vertex() {
	vec2 semilla_v11 = floor(MODEL_MATRIX[3].xz*16.0);
	variedad_v11 = fract(sin(dot(semilla_v11,vec2(12.9898,78.233)))*4375.5453);
	if(copa_v11>0.0){
		float altura_lab = smoothstep(0.16,0.76,(VERTEX.y-caja_y.x)/max(0.001,caja_y.y));
		float angulo_lab = (variedad_v11-0.5)*0.46*altura_lab;
		mat2 giro_lab = mat2(vec2(cos(angulo_lab),sin(angulo_lab)),vec2(-sin(angulo_lab),cos(angulo_lab)));
		VERTEX.xz = giro_lab*VERTEX.xz*(1.0+(variedad_v11-0.5)*0.14*altura_lab);
		NORMAL.xz = giro_lab*NORMAL.xz;
	}
"""
var copas: Array[ShaderMaterial] = []

func preparar(bosque, mapa: Texture2D, captura: bool) -> void:
	fijo = captura
	campo = mapa
	ancho = bosque._lado*bosque.S
	sol = bosque._sol
	tono = sol.light_color
	var eje := sol.global_basis.z
	direccion = Vector2(eje.x,eje.z)/maxf(0.1,eje.y)
	entorno = bosque.get_world_3d().environment
	ambiente = entorno.ambient_light_color
	energia = entorno.ambient_light_energy
	preparar_ruido()
	var shaders := {}
	for mat: ShaderMaterial in bosque._materiales_copas:
		if mat in materiales or not mat.shader.code.contains("ALBEDO = a.rgb;") or not mat.shader.code.contains("void vertex() {"):
			continue
		var viejo := mat.shader
		if not shaders.has(viejo):
			var sh := Shader.new()
			sh.code = viejo.code.replace("void vertex() {",ARBOL).replace("void fragment() {","uniform vec2 sol_lab;\nuniform vec3 luz_lab;\nvoid fragment() {").replace("ALBEDO = a.rgb;",BORDE)
			shaders[viejo] = sh
		mat.shader = shaders[viejo]
		mat.set_shader_parameter("sol_lab",direccion)
		copas.append(mat)
		materiales.append(mat)
	print("V8 materiales de copa ",materiales.size()," dirección ",direccion)

## El ruido de ramas (V8) que también usan V12, V13 y V15. Hace falta aunque no haya sol.
func preparar_ruido() -> void:
	if ruido != null:
		return
	var n := FastNoiseLite.new()
	n.seed = 827
	n.frequency = 0.036
	n.fractal_octaves = 3
	ruido = ImageTexture.create_from_image(n.get_seamless_image(384,384))

func codigo() -> String:
	return PARAM.replace("TIME","(2.75)") if fijo else PARAM

func enlazar(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("ramas_lab",ruido)
	mat.set_shader_parameter("arboles_lab",campo)
	mat.set_shader_parameter("sol_lab",direccion)
	mat.set_shader_parameter("campo_lab",ancho)
	materiales.append(mat)

var _ajustes := Vector3.ZERO
var _color_puesto: Color

func aplicar(ajustes: Vector3) -> void:
	_ajustes = ajustes
	for mat in materiales:
		mat.set_shader_parameter("luz_lab",ajustes)
	entorno.ambient_light_color = ambiente.lerp(Color(0.75,0.85,1.0),ajustes.y*0.65)
	entorno.ambient_light_energy = energia*(1.0-0.09*ajustes.y)
	sol.light_color = tono.lerp(Color(1.0,0.94,0.81),ajustes.x*0.60)
	_color_puesto = sol.light_color
	_energia_puesta = entorno.ambient_light_energy

var _energia_puesta := 0.0

## Cada fotograma en el juego: el ciclo de día (y la luz por zonas) reescriben el color
## y la dirección del sol. El color nuevo pasa a ser la base y se vuelve a calentar; la
## dirección nueva se lleva a todos los materiales (manchas de luz, sombra y borde de copas).
## En el laboratorio no hacía falta: tenía el juego en pausa.
func seguir() -> void:
	if sol == null or not is_instance_valid(sol):
		return
	if not sol.light_color.is_equal_approx(_color_puesto):
		tono = sol.light_color
		sol.light_color = tono.lerp(Color(1.0,0.94,0.81),_ajustes.x*0.60)
		_color_puesto = sol.light_color
	if not is_equal_approx(entorno.ambient_light_energy,_energia_puesta):
		energia = entorno.ambient_light_energy
		entorno.ambient_light_energy = energia*(1.0-0.09*_ajustes.y)
		_energia_puesta = entorno.ambient_light_energy
	if not entorno.ambient_light_color.is_equal_approx(ambiente.lerp(Color(0.75,0.85,1.0),_ajustes.y*0.65)):
		ambiente = entorno.ambient_light_color
		entorno.ambient_light_color = ambiente.lerp(Color(0.75,0.85,1.0),_ajustes.y*0.65)
	var eje := sol.global_basis.z
	var nueva := Vector2(eje.x,eje.z)/maxf(0.1,eje.y)
	if nueva.distance_to(direccion) > 0.002:
		direccion = nueva
		for mat in materiales:
			mat.set_shader_parameter("sol_lab",direccion)
