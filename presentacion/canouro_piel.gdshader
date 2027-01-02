shader_type spatial;
render_mode unshaded, blend_mix, depth_prepass_alpha, shadows_disabled;

// Usa las espirales pintadas en el albedo del GLB, sin modificar la importación.
uniform sampler2D piel : source_color, filter_linear_mipmap_anisotropic;
uniform float velo : hint_range(0.0,1.0) = 1.0;
uniform float restante = 0.0;
uniform float apagado = 0.;
uniform float orilla = 0.;
uniform float absorcion = 0.;
uniform float fuego = 0.0;
uniform float tension = 0.0;
uniform vec3 impacto;
uniform vec3 cabeza;
uniform float acecho = 0.;
uniform mat4 a_reposo;
uniform float mirada = 1.;
uniform float despertar = 0.;
uniform float mueca = 0.;
varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	if (acecho>0.) {
		// El labio se recoge en el lado cercano, en coordenadas de la malla en reposo.
		vec3 cara=(a_reposo*vec4(mundo,1.)).xyz;
		vec3 d=(cara-vec3(-.052,.339,.494))/vec3(.023,.017,.041);
		float labio=exp(-dot(d,d))*mueca;
		vec3 delta=vec3(-.001,.006,-.003)*labio;
		VERTEX+=inverse(mat3(a_reposo*MODEL_MATRIX))*delta;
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
	sombra += borde*vec3(0.055,0.074,0.135) + hueso*base*0.16;
	violeta += borde*vec3(0.155,0.115,0.29);
	float latido = 0.9+0.10*sin(TIME*6.0);
	violeta = mix(violeta,vec3(0.43,0.92,1.52)*latido*(0.62+0.62*smoothstep(0.,0.28,restante)),marca);
	vec3 color = mix(violeta,sombra,velo);
	color += velo*marca*vec3(0.015,0.03,0.062)*(0.5+tension*1.8);
	float brasa = exp(-1.6*distance(mundo,impacto));
	color += fuego*velo*vec3(2.8,0.51,0.055)*brasa*(marca*2.+borde+0.55);
	float ojos = (1.-smoothstep(0.17,0.29,distance(mundo,cabeza)))*smoothstep(0.32,0.78,min(min(base.r,base.g),base.b));
	color += despertar*(marca + 0.13*borde)*vec3(.18,.62,1.12);
	color += mirada*ojos*vec3(1.45,2.,2.8)*(1.+tension*1.6)*(1.-0.38*mueca);
	if (acecho>0. && ojos>0.) {
		vec3 cara=(a_reposo*vec4(mundo,1.)).xyz;
		bool cerca=cara.x<-.032;
		vec3 o=cara-(cerca ? vec3(-.055,.376,.492) : vec3(-.014,.375,.512));
		float altura=o.y+(cerca ? o.x : -o.x)*.36;
		float parpado=1.-smoothstep(.0001,.0018,altura-(cerca ? -.0006 : .0003));
		float cuenca=1.-smoothstep(.009,.015,length(o));
		vec3 iris=vec3(.52,.77,.94)*parpado;
		color=mix(color,vec3(.012,.012,.026)+iris*cuenca,acecho*ojos);
	}
	color += orilla*velo*(.13+borde)*vec3(.26,.21,.56);
	color *= 1.-absorcion*.9;
	ALBEDO = mix(color,sombra*.48,apagado);
	ALPHA = 1.0;
}
