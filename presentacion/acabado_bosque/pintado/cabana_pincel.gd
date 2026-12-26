extends RefCounted

# Cuatro sectores con pesos continuos para evitar saltos de un sector a otro al mover la cámara.
const PARAM := """
uniform vec3 reserva_pj = vec3(-2.,-2.,.1);
vec3 aguada(vec2 uv,vec2 pixel,vec3 centro){
	vec3 suma_p = vec3(0.);
	float total_p = 0.;
	for(int i=0;i<4;i++){
		vec2 signo = vec2(i%2==0?1.:-1.,i<2?1.:-1.);
		vec3 media = vec3(0.);
		vec3 cuadrado = vec3(0.);
		for(int j=0;j<3;j++){
			for(int k=0;k<3;k++){
				vec2 d = vec2(float(j),float(k))*signo;
				vec3 color_p = textureLod(escena,uv+pixel*vec2(d.x*1.52+d.y*.52,d.y-d.x*.74),0.).rgb;
				media += color_p;
				cuadrado += color_p*color_p;
			}
		}
		media /= 9.;
		vec3 varianza = max(vec3(0.),cuadrado/9.-media*media);
		float w = 1./(.004+dot(varianza,vec3(1.)));
		suma_p += media*w*w;
		total_p += w*w;
	}
	vec3 tinta = suma_p/max(total_p,.0001);
	float borde = 1.-smoothstep(.085,.29,length(tinta-centro));
	float distancia = length((uv-reserva_pj.xy)*vec2(pixel.y/pixel.x*1.55,1.));
	return mix(centro,tinta,.47*borde*smoothstep(reserva_pj.z,reserva_pj.z*1.58,distancia));
}
"""
const MATA := """
	float lomo = sin(w.x*4.6+w.z*2.7)*cos(w.z*4.3-w.y*2.);
	float altura_m = smoothstep(.02,.74,VERTEX.y);
	VERTEX.xz *= vec2(1.21,.91)+.13*lomo;
	VERTEX.y *= .71+.17*azar+.18*lomo;
	VERTEX.x += altura_m*(azar-.5)*.39;
"""
const FOLLAJE := """
	float luz_m = dot(n_mundo,vec3(-.44,.63,.1))+.64*(grande.r-.5)+.2*(fino.g-.5);
	vec3 masa_m = mix(vec3(.012,.053,.041),vec3(.052,.15,.067),smoothstep(.01,.12,luz_m));
	masa_m = mix(masa_m,vec3(.24,.32,.066),smoothstep(.53,.65,luz_m));
	base = mix(base,masa_m,.81)*(.8+.34*smoothstep(.47,.57,grande.g));
	ALBEDO = base;
"""
const BOLO := """
	vec3 sitio = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	float nivel_b = smoothstep(.07,.53,sitio.y-suelo_y);
	float rotura = sin(sitio.x*3.1+sitio.z)*cos(sitio.z*2.8+sitio.y*1.7);
	vec3 salto = vec3(.083*rotura,-.13+.103*rotura,.055*sin(sitio.y*4.+sitio.x));
	VERTEX += inverse(mat3(MODEL_MATRIX))*(salto*nivel_b);
"""
const GRANITO := """
	vec3 cara_b = normalize(cross(dFdx(mundo),dFdy(mundo)));
	float luz_b = dot(mix(n_mundo,cara_b*sign(dot(cara_b,n_mundo)),.54),vec3(-.69,.55,.23));
	luz_b += .28*(veta_c.x-.5)+.04*veta_c.y;
	vec3 piedra_b = mix(vec3(.042,.055,.076),vec3(.139,.134,.139),smoothstep(.13,.21,luz_b));
	piedra_b = mix(piedra_b,vec3(.30,.21,.128),smoothstep(.54,.65,luz_b));
	float liquen_b = smoothstep(.64,.72,n4.g*.61+n3.r*.39);
	float musgo_b = smoothstep(.71,.81,n_mundo.y*.38+n3.g*.63+veta_c.x*.25);
	piedra_b = mix(piedra_b,vec3(.095,.138,.025)*(.64+.78*veta_c.y),musgo_b);
	col = mix(col,piedra_b+vec3(.19,.18,.113)*liquen_b,alto_c*.87);
"""

var cambios := {}
var material: ShaderMaterial
var normal: Shader
var filtro: Shader

func preparar(lugar, detalle, pasadas: Array) -> void:
	material = lugar._acabado_bosque.diorama.acabado
	for c in pasadas:
		if c[0] == material:
			normal = c[2]
	filtro = Shader.new()
	filtro.code = normal.code.replace("void fragment()",PARAM+"void fragment()").replace("c = suma/peso;","c = aguada(SCREEN_UV,SCREEN_PIXEL_SIZE,suma/peso);")
	var mata: ShaderMaterial = lugar._materiales.get("v7copa|arbusto")
	if mata:
		var sh := Shader.new()
		sh.code = mata.shader.code.replace("float fase =",MATA+"float fase =").replace("ALBEDO = base;",FOLLAJE).replace("0.10 / racimo","0.047 / racimo")
		cambios[mata] = [mata.shader,sh]
	for clave in lugar._materiales:
		if not "|roca|" in clave:
			continue
		var roca = lugar._materiales[clave]
		if not detalle.nuevos.has(roca) or cambios.has(roca):
			continue
		var base: Shader = detalle.nuevos[roca]
		var sh := Shader.new()
		sh.code = base.code.replace("void vertex() {","void vertex() {"+BOLO).replace("ALBEDO = col;",GRANITO+"ALBEDO = col;")
		cambios[roca] = [base,sh]
	print("V3 arbusto ",mata != null," materiales de roca ",cambios.size()-int(mata!=null))

func aplicar(entorno: bool, filtrar: bool) -> void:
	for m in cambios:
		m.shader = cambios[m][int(entorno)]
	material.shader = filtro if filtrar else normal
