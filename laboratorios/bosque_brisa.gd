extends Node3D
## Dos lotes visuales sin física. Vi_viento es el mismo campo de árboles y hierba.
const CODIGO := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
global uniform vec4 vi_viento;
uniform bool polen;
uniform float muestra = -1.0;
uniform float bioma_cantidad = 1.0;
uniform float bioma_caida = 0.0;
uniform vec3 bioma_polvo = vec3(1.0,0.91,0.68);
varying vec3 tono;
varying float opacidad;

void vertex(){
	float t = muestra >= 0.0 ? muestra : TIME;
	vec4 sem = INSTANCE_CUSTOM;
	vec2 p = MODEL_MATRIX[3].xz;
	vec2 dir = vi_viento.xy;
	vec2 lat = vec2(-dir.y,dir.x);
	float frente = smoothstep(0.45,1.0,sin(dot(p,dir)*0.11-t*0.85)*0.5+0.5);
	float racha = frente*(0.6+0.4*sin(dot(p,lat)*0.07+t*0.23))*vi_viento.z;
	float ciclo = fract(sem.x+t/(polen? (8.5+sem.y*5.0):(5.8+sem.y*3.2)));
	float f = 6.283185*sem.z+t*(1.9+sem.w);
	float peso = smoothstep(0.0,0.12,ciclo)*(1.0-smoothstep(0.82,1.0,ciclo));
	vec2 avance = dir*(ciclo*(polen?3.6:4.7)+0.29*racha+0.13*sin(f));
	avance += lat*(sin(f*0.65)*0.32+0.16*cos(f*1.72));
	float altura = polen ? 0.5+1.9*sem.z+0.18*sin(f*0.56) : (3.3+1.1*sem.w)*(1.0-ciclo)+0.12*sin(f*1.4);
	if(polen) altura += (0.5-ciclo)*bioma_caida*2.7;
	vec3 centro = MODEL_MATRIX[3].xyz+vec3(avance.x,altura,avance.y);
	vec3 vert = (VIEW_MATRIX*vec4(centro,1.0)).xyz;
	if(polen){
		vert.xy += VERTEX.xy*(0.085+sem.w*0.072);
		tono = bioma_polvo*vec3(1.65,1.50549,1.07353);
		opacidad = peso*(0.44+0.24*sin(f*0.62)+0.12*racha);
	}else{
		float ang = f*0.57+0.36*sin(f);
		vec2 q = VERTEX.xy*vec2(1.0,0.26+0.30*abs(cos(f*1.2)));
		vert.xy += mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang)))*q*(0.19+sem.w*0.12);
		tono = mix(vec3(0.43,0.59,0.079),vec3(0.95,0.43,0.056),sem.y)*(0.86+0.17*cos(f));
		opacidad = peso;
	}
	opacidad *= 1.0-step(bioma_cantidad,sem.w);
	POSITION = PROJECTION_MATRIX*vec4(vert,1.0);
}
void fragment(){
	vec2 q = UV*2.0-1.0;
	if(polen){
		float d = dot(q,q);
		ALBEDO = tono;
		ALPHA = opacidad*(0.77*exp(-d*15.0)+0.23*exp(-d*3.5));
	}else{
		q.y += 0.12*(1.0-q.x*q.x);
		float borde = abs(q.y)-0.86*(1.0-q.x*q.x)*(1.0+0.19*q.x);
		ALBEDO = tono*(0.76+0.24*step(0.0,q.y)+0.36*(1.0-smoothstep(0.0,0.12,abs(q.y))));
		ALPHA = opacidad*(1.0-smoothstep(-0.09,0.08,borde));
	}
}
"""
var inicial: Vector4
var hierba: Node
var hojas: MultiMeshInstance3D
var motas: MultiMeshInstance3D
var rng := RandomNumberGenerator.new()

func preparar(bosque) -> void:
	inicial = Ocluso3D.viento_global()
	hierba = bosque._hierba
	rng.seed = 932
	var ramas: Array[Vector3] = []
	var aire: Array[Vector3] = []
	for id in bosque._lotes:
		if not bosque.VERDES_COPA.has(id) and bosque.TablaDecorado.copa_como(id) == "":
			continue
		for t: Transform3D in bosque._lotes[id]:
			for i in 2:
				var desplazamiento := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(0.85,1.85)
				ramas.append(Vector3(t.origin.x,bosque.ALTO,t.origin.z)+desplazamiento)
	for y in bosque._lado:
		for x in bosque._lado:
			if bosque._letra(Vector2i(x,y)) in [" ","#"]:
				continue
			for i in 2:
				aire.append(Vector3((x+rng.randf())*bosque.S,bosque.ALTO,(y+rng.randf())*bosque.S))
	var sh := Shader.new()
	sh.code = CODIGO
	hojas = _lote(ramas,sh,false)
	motas = _lote(aire,sh,true)
	print("V9 hojas ",ramas.size()," polen ",aire.size())

func _lote(posiciones: Array[Vector3],sh: Shader,polen: bool) -> MultiMeshInstance3D:
	var lote := MultiMesh.new()
	lote.transform_format = MultiMesh.TRANSFORM_3D
	lote.use_custom_data = true
	lote.mesh = QuadMesh.new()
	lote.instance_count = posiciones.size()
	for i in posiciones.size():
		lote.set_instance_transform(i,Transform3D(Basis.IDENTITY,posiciones[i]))
		lote.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("polen",polen)
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = lote
	nodo.extra_cull_margin = 7.0
	nodo.material_override = mat
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return nodo

func aplicar(capas: Vector3, instante: float) -> void:
	var dir := Vector2(inicial.x,inicial.y)
	Ocluso3D.poner_viento_global(dir, inicial.z*(1.0+0.65*capas.x))
	hierba.set_rafaga(Vector4.ZERO)
	hojas.visible = capas.y > 0
	motas.visible = capas.z > 0
	for lote in [hojas,motas]:
		lote.material_override.set_shader_parameter("muestra",instante)

func _exit_tree() -> void:
	if hierba != null:
		Ocluso3D.poner_viento_global(Vector2(inicial.x,inicial.y),inicial.z)
