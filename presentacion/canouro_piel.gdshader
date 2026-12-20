shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

// Usa las espirales pintadas en el albedo del GLB, sin modificar la importación.
uniform sampler2D piel : source_color, filter_linear_mipmap_anisotropic;
uniform float velo : hint_range(0.0,1.0) = 1.0;
uniform float restante = 0.0;
uniform float fuego = 0.0;
uniform float tension = 0.0;
uniform vec3 impacto;
uniform vec3 cabeza;
uniform vec3 direccion;
uniform float mueca = 0.;
varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	if(mueca>0.){
		vec3 cara=mundo-cabeza;
		float labio=smoothstep(.04,.19,dot(cara,direccion))*(1.-smoothstep(.24,.50,length(cara)));
		float lado=dot(cara,cross(direccion,vec3(0.,1.,0.)));
		mundo.y+=mueca*labio*(.025+.055*smoothstep(-.05,.11,lado));
		if(labio>0.001){
			VERTEX=(inverse(MODEL_MATRIX)*vec4(mundo,1.)).xyz;
		}
	}
	normal_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 base = texture(piel,UV).rgb;
	float valor = dot(base,vec3(0.25,0.6,0.15));
	float marca = smoothstep(0.045,0.17,base.b-base.r)*smoothstep(0.11,0.34,base.g);
	float hueso = smoothstep(0.13,0.35,base.r) * (1.-marca);
	float luz = clamp(dot(normalize(normal_mundo),normalize(vec3(-0.45,0.87,0.25)))*0.46+0.54,0.,1.);
	float borde = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float pelo = pow(max(valor,0.0001),0.60);
	vec3 violeta = mix(vec3(0.041,0.009,0.088),vec3(0.46,0.128,0.98),clamp(pelo*1.65,0.,1.));
	violeta = mix(violeta,base*1.18,hueso)*(0.45+0.72*luz);
	vec3 sombra = (vec3(0.006,0.006,0.012)+vec3(0.048,0.044,0.087)*pelo)*(.46+luz);
	sombra += borde*vec3(0.055,0.074,0.135) + hueso*base*0.19;
	violeta += borde*vec3(0.155,0.115,0.29);
	float latido = 0.9+0.10*sin(TIME*6.0);
	violeta = mix(violeta,vec3(0.43,0.92,1.52)*latido*(0.62+0.62*smoothstep(0.,0.28,restante)),marca);
	vec3 color = mix(violeta,sombra,velo);
	color += velo*marca*vec3(0.015,0.03,0.062)*(0.5+tension*1.8);
	float brasa = exp(-1.6*distance(mundo,impacto));
	color += fuego*velo*vec3(2.8,0.51,0.055)*brasa*(marca*2.+borde+0.55);
	float ojos = (1.-smoothstep(0.26,0.48,distance(mundo,cabeza)))*smoothstep(0.32,0.78,min(min(base.r,base.g),base.b));
	color += ojos*vec3(1.45,2.,2.8)*(1.+tension*1.6)*(1.-0.38*mueca);
	ALBEDO = color;
	ALPHA = 1.0;
}
