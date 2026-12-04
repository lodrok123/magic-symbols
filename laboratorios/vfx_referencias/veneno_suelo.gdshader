shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float edad = 0.0;
uniform float fuerza = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	float crece = smoothstep(0.0, 0.22, edad);
	float radio = (0.62 + 0.08 * sin(a*7.0+0.7) + 0.055*sin(a*13.0) + 0.025*sin(a*23.0+edad)) * crece;
	float d = r - radio;
	float forma = 1.0-smoothstep(-0.02, 0.015, d);
	float contorno = exp(-abs(d)*80.0);
	float manchas = sin(p.x*9.0+sin(p.y*11.0+edad*0.4)*1.6) + sin(p.y*13.0+sin(p.x*8.0)*1.3);
	float grieta = pow(max(0.0, 1.0-abs(manchas)*5.0), 3.0);
	vec3 base = mix(vec3(0.05,0.19,0.015),vec3(0.28,0.6,0.025),grieta*0.65);
	ALBEDO = base + vec3(0.38,0.66,0.05)*contorno;
	EMISSION = vec3(0.12,0.36,0.01)*(contorno+grieta*0.12)*fuerza;
	ALPHA = forma * (0.7 + contorno*0.25) * clamp((4.8-edad)/1.1,0.0,1.0);
}
