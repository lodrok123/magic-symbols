shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D piedra : source_color, filter_linear_mipmap;
uniform vec2 guia[5];
uniform float brillo = 0.0;

uniform float desgaste = 0.0;
varying vec3 pos_losa;

float grano(vec2 p) {
	vec3 q = fract(vec3(floor(p).xyx) * 0.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

void vertex() {
	pos_losa = VERTEX;
}

float surco(vec2 p) {
	float d = 2.0;
	for(int i=1;i<5;i++){
		vec2 v = guia[i]-guia[i-1];
		vec2 u = p-guia[i-1];
		d = min(d, length(u-v*clamp(dot(u,v)/dot(v,v),0.0,1.0)));
	}
	return d;
}

void fragment() {
	vec3 base = texture(piedra,UV).rgb;
	vec3 color = base;
	float luz = 0.0;
	if(COLOR.r > 0.9){
		vec2 p = (UV-vec2(0.5))*vec2(0.73,1.0)*0.943/0.52+vec2(0.5);
		float d = surco(p);
		float aa = max(fwidth(d)*0.65,0.001);
		float hueco = 1.0-smoothstep(0.028-aa,0.028+aa,d);
		float borde = 1.0-smoothstep(0.035-aa,0.035+aa,surco(p-vec2(0.005,0.009)));
		color = mix(color, vec3(0.74,0.57,0.33),borde*0.8);
		color = mix(color, vec3(0.016,0.011,0.009),hueco);
		luz = brillo*(hueco+0.38*exp(-d*16.0));
	}else if(COLOR.r < 0.6){
		vec3 roca = texture(piedra,vec2(0.5+0.32*(pos_losa.x+pos_losa.y),0.50+pos_losa.z*0.8)).rgb;
		color = COLOR.r > 0.2 ? roca*0.53 : mix(base,roca,0.42)*1.12;
	}
	// Barrido desde la esquina rota. La misma altura local rige las motas.
	float borde_polvo = 0.5-pos_losa.y-0.36*pos_losa.x+0.035*sin(24.0*pos_losa.x+9.0*pos_losa.y);
	float ceniza = borde_polvo + 0.066*(grano(pos_losa.xy*41.0)-0.5)
		+ 0.125*(grano(pos_losa.xy*183.0)-0.5) - mix(-0.26,1.26,desgaste);
	if(ceniza<0.0) discard;
	float filo = 1.0-smoothstep(0.0,0.06,ceniza);
	ALBEDO = color;
	ROUGHNESS = 0.94;
	EMISSION = filo*vec3(1.05,0.62,0.22) + color*0.30 + vec3(0.20,1.0,0.84)*luz*2.0;
}
