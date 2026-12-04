// Las mismas ondas del laboratorio, limitadas en las láminas finas y la orilla.
uniform float ref_reloj = 0.0;
uniform sampler2D ref_micro_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ref_micro_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ref_espuma : filter_linear, repeat_disable;
uniform vec2 ref_mundo = vec2(1.0);
uniform float ref_micro = 0.18;
uniform vec3 ref_absorcion = vec3(0.42, 0.075, 0.035);
uniform vec3 ref_tinte : source_color = vec3(0.025, 0.17, 0.25);
uniform float ref_turbidez = 0.0;
uniform float ref_rugosidad = 0.055;
vec3 ref_ola(vec2 p) {
	vec4 olas[3] = {vec4(0.94,0.34,0.015,4.8),vec4(-0.3,0.954,0.009,2.7),vec4(0.6,-0.8,0.004,1.65)};
	vec3 velocidades = vec3(1.25,1.7,2.1);
	vec3 r = vec3(0.0);
	for(int i=0;i<3;i++) {
		float k=6.28318530718/olas[i].w;
		float f=k*dot(olas[i].xy,p)-ref_reloj*velocidades[i];
		r+=vec3(olas[i].z*sin(f),olas[i].xy*(olas[i].z*k*cos(f)));
	}
	return r;
}
