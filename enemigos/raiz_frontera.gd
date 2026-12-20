extends Node3D
## Dos haces que corren a ras del suelo antes de cruzarse sobre el paso.
const MALLA := "shader_type spatial;\nrender_mode cull_disabled;\n"+TiranteEnredadera3D.MADERA+"""
uniform float avance = 0.0;
instance uniform float indice = 0.0;
varying float luz;
vec3 ruta(float t, float signo, float fase){
	float alto = smoothstep(0.19,1.14,t);
	float x = 1.24-0.64*smoothstep(0.0,0.28,t)-1.51*alto+0.19*sin(t*9.0);
	float y = -0.16+0.34*smoothstep(0.0,0.18,t)+2.25*alto;
	float giro = fase+t*11.4;
	return vec3(signo*(x+0.15*sin(giro)),y+0.10*sin(giro+1.3),signo*0.17+0.15*cos(giro)+0.13*sin(8.0*t));
}
void vertex(){
	float signo = mod(indice,2.0)*2.0-1.0;
	float fase = floor(indice*0.5)*2.0944;
	float k = clamp(avance-indice*0.027,0.0,1.0);
	float t = (VERTEX.y+0.5)*k;
	vec3 eje = normalize(ruta(t+0.002,signo,fase)-ruta(t-0.002,signo,fase));
	vec3 lado = normalize(cross(eje,vec3(0,0,1)));
	vec3 frente = cross(lado,eje);
	vec3 radio = lado*VERTEX.x+frente*VERTEX.z;
	float ancho = (0.134-0.059*t-0.007*indice)*smoothstep(0.0,0.14,k-t);
	VERTEX = ruta(t,signo,fase)+radio*ancho;
	NORMAL = normalize(radio);
	TANGENT = normalize(cross(eje,NORMAL));
	BINORMAL = eje;
	UV.y = t*3.1;
	luz = (1.0-smoothstep(0.0,0.22,k-t))*(1.0-smoothstep(1.0,1.36,avance));
}
void fragment(){
	vec3 nm;
	vec3 piel = vetas(UV,nm);
	NORMAL_MAP = nm;
	ALBEDO = piel;
	EMISSION = piel*0.19+vec3(0.63,1.55,0.02)*luz;
	ROUGHNESS = 0.93;
}"""

static var _shader: Shader

func crecer(duracion: float) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = MALLA
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	TiranteEnredadera3D.vestir_madera(mat)
	var tallo := CylinderMesh.new()
	tallo.height = 1.0
	tallo.top_radius = 1.0
	tallo.bottom_radius = 1.0
	tallo.cap_top = false
	tallo.cap_bottom = false
	tallo.radial_segments = 16
	tallo.rings = 60
	for n in 6:
		var m := MeshInstance3D.new()
		m.mesh = tallo
		m.material_override = mat
		m.extra_cull_margin = 2.6
		add_child(m)
		m.set_instance_shader_parameter("indice",float(n))
	if duracion <= 0.0:
		mat.set_shader_parameter("avance",1.4)
		return
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: mat.set_shader_parameter("avance",k),0.0,1.4,duracion)
	tw.parallel().tween_callback(_brote).set_delay(duracion*0.21)


func _brote() -> void:
	for signo: int in [-1,1]:
		var pie := to_global(Vector3(signo*0.65,0.13,0))
		Sensacion3D.polvo(get_parent(),pie,0.42)
		preload("res://enemigos/trazos_xiganton.gd").saltar(self,pie,true)
