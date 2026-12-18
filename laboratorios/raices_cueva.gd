extends MeshInstance3D

# Cada punto indica el centro del anillo y el radio local de la raíz.
func crear(centro: Vector2, tinta: Texture2D) -> void:
	position = Vector3(centro.x,Terreno3D.alto_suelo,centro.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for recorrido in [
		[[2.15,4.7,-.85,.56],[1.84,3.2,-.25,.43],[1.53,2,.08,.36],[1.29,1.14,.28,.31],[.85,.47,.45,.28],[.26,.14,.53,.18],[-.42,.065,1.05,.1],[-1,-.04,1.35,.014]],
		[[1.83,3.2,-.23,.23],[1.19,2.1,.07,.17],[.92,1.5,.15,.13],[.38,1.18,.27,.11],[-.21,1,.34,.075],[-.51,.61,.41,.035],[-.42,-.07,.59,.01]],
		[[1.29,1.12,.28,.18],[1.38,.69,.54,.15],[1.23,.29,.87,.11],[1.58,.08,1.22,.075],[2.25,-.03,1.47,.012]],
		[[-.32,3.4,-.92,.37],[-.44,2.22,-.17,.29],[-.68,1.32,.19,.25],[-1.16,.83,.44,.28],[-1.56,.36,.78,.26],[-2.15,.22,1.11,.19],[-2.85,.18,1.19,.108],[-3.72,-.06,1.62,.015]],
		[[-.68,1.32,.19,.16],[-1.42,.97,.22,.134],[-1.83,.56,.45,.117],[-2.39,.24,.63,.08],[-3.05,-.03,.54,.016]],
		[[-1.52,.38,.77,.17],[-1.65,.21,1.19,.11],[-2.12,.15,1.58,.07],[-2.41,-.04,1.99,.013]],
		[[-1.13,.86,.46,.15],[-.78,.64,.72,.126],[-.74,.34,1,.09],[-1.16,.097,1.37,.071],[-1.39,-.05,1.78,.008]]
	]:
		_rama(st,recorrido)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fibra : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 q = UV;
	float placa = texture(fibra,q*vec2(.55,.17)).r;
	q.x += .048*placa;
	float veta = texture(fibra,q*vec2(2.3,.21)).r;
	float hilo = texture(fibra,q*vec2(6.3,.51)).r;
	float valor = floor((placa*.25+veta*.55+hilo*.2)*9.)/9.;
	float musgo = smoothstep(.57,.72,placa*.72+veta*.28+COLOR.g*.13);
	vec3 madera = mix(vec3(.045,.018,.009),vec3(.27,.128,.036),valor);
	ALBEDO = mix(madera,vec3(.072,.142,.023),musgo)*(.34+valor*1.12);
	ROUGHNESS = .96;
	SPECULAR = .12;
	vec3 cara = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL = normalize(mix(NORMAL,cara*sign(dot(cara,NORMAL)),.46));
}
"""
	mat.set_shader_parameter("fibra",tinta)
	st.set_material(mat)
	mesh = st.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var vertices := 0

func _rama(st: SurfaceTool, puntos: Array) -> void:
	var curva := Curve3D.new()
	for p in puntos:
		curva.add_point(Vector3(p[0],p[1],p[2]))
	for i in puntos.size():
		var tangente := (curva.get_point_position(mini(i+1,puntos.size()-1))-curva.get_point_position(maxi(i-1,0)))*.145
		curva.set_point_in(i,-tangente)
		curva.set_point_out(i,tangente)
	var eje := Vector3.BACK
	var lados := 15
	var pasos := (puntos.size()-1)*4
	var inicio := vertices
	vertices += (pasos+1)*(lados+1)
	for j in pasos+1:
		var t := j*.25
		var pos := curva.samplef(t)
		var dir := (curva.samplef(minf(t+.01,puntos.size()-1))-curva.samplef(maxf(t-.01,0.))).normalized()
		eje = eje.slide(dir).normalized()
		var radio := lerpf(puntos[j/4][3],puntos[mini(j/4+1,puntos.size()-1)][3],fmod(t,1.))
		for k in lados+1:
			var n := eje.rotated(dir,TAU*k/lados+.19*t)
			var veta := .5+.5*sin((k%lados)*8.15+t*.67)
			var color := Color("503225").lerp(Color("ac7337"),.18+.68*veta)
			if n.y+.35*sin(t*3.+(k%lados))>.63:
				color = color.lerp(Color("648435"),.74)
			st.set_color(color)
			st.set_uv(Vector2(float(k)/lados,t))
			st.set_normal(n)
			st.add_vertex(pos+n*radio*(.66+.24*veta))
			if j>0 and k<lados:
				var fila := lados+1
				var a := inicio+j*fila+k
				var b := a+1
				for indice in [a-fila,a,b,b,b-fila,a-fila]:
					st.add_index(indice)
