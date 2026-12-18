shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

uniform sampler2D ruido_a : repeat_enable, filter_linear;
uniform sampler2D ruido_fino : repeat_enable, filter_linear;
uniform float altura = 1.0;
uniform float ancho = 1.0;
uniform float ondulacion = 0.6;
uniform float velocidad = 1.0;
uniform float brillo = 1.0;
uniform float tono = 0.0;
uniform float blandura = 0.22;
uniform float vida = 1.0;
uniform float cierre = 1.0;
uniform float retira = 0.0;
vec3 paleta_haz(float v, float fibra) {
	vec3 c = vec3(0.55,0.055,0.009);
	c = mix(c,vec3(1.04,0.185,0.014),smoothstep(0.0,0.32,v));
	c = mix(c,vec3(1.36,0.51,0.048),smoothstep(0.31,0.74,v));
	c = mix(c,vec3(1.48,1.02,0.37),smoothstep(0.76,1.10,v));
	return c*(0.98+0.04*fibra);
}

uniform vec3 medidas;
varying vec3 punto;
varying float fuerza;

void vertex() {
	float t = TIME * velocidad;
	float x = VERTEX.x;
	float d = abs(x)/medidas.x;
	float y = clamp(VERTEX.y/medidas.y+0.5,0.0,1.0);
	float z = VERTEX.z/medidas.z;
	float k = x*4.6 + 0.44*sin(2.7*x-2.0*t);
	float pliegue = sin(2.3*k-3.1*t+3.0*y+0.12*z);
	float cresta = 1.04+0.081*sin(k+1.9*t)+0.048*pliegue+0.025*sin(4.5*k-4.1*t);
	float abrir = smoothstep(0.52*d,0.52*d+0.48,cierre);
	fuerza = vida*abrir*(1.0-smoothstep(0.64*(1.0-d),0.64*(1.0-d)+0.36,retira));
	float filo = smoothstep(0.68,1.0,y);
	float fin = smoothstep(0.83,1.0,d);
	VERTEX.y = medidas.y*y*altura*cresta*fuerza*(1.0-0.24*fin-0.032*z*z*filo);
	VERTEX.z = medidas.z*fuerza*(z*ancho*(0.78-0.42*y-0.245*filo)*(1.0-0.6*fin)+ondulacion*y*(0.42*sin(k+3.8*y-2.7*t)+0.21*pliegue));
	VERTEX.x += min(0.17,medidas.x*0.12)*y*ondulacion*sin(5.3*y-2.8*t+k*0.59);
	punto = vec3(x,y,z);
}

void fragment() {
	float t = TIME * velocidad;
	float y = punto.y;
	float z = punto.z;
	float x = punto.x+0.09*sin(6.7*y-3.7*t+3.4*punto.x)+0.056*z;
	vec2 uv = vec2(0.38*x,0.41*y-t*0.29);
	float lavado = texture(ruido_a,uv).r;
	float veta = texture(ruido_a,uv*vec2(2.9,1.6)+0.19*lavado).r;
	float fibra = texture(ruido_fino,uv*vec2(4.7,1.9)+0.18*veta).r;
	float trazo = 0.62*(lavado-0.5)+0.41*(veta-0.5)+0.16*(fibra-0.5);
	float aire = smoothstep(0.42,1.0,y);
	float bruma = texture(ruido_a,uv*vec2(1.7,1.3)+vec2(0.08*veta,0.07*t)).r;
	float borde = y+aire*(0.23*trazo+0.13*(bruma-0.5));
	float hilo = exp(-34.0*abs(borde-0.865));
	float llama = pow(max(0.0,sin(17.0*x+4.0*lavado+2.0*y)),6.0);
	float calor = 0.88-0.84*y+trazo+0.27*llama+0.62*hilo;
	float lado = 1.0-smoothstep(0.84,1.03,abs(punto.x)/medidas.x+0.19*trazo);
	float densidad = 0.82-0.59*y+0.74*trazo+0.33*hilo;
	vec3 c = paleta_haz(calor,fibra);
	ALBEDO = mix(c,c.bgr,tono)*brillo;
	ALPHA = clamp(densidad,0.04,0.98)*lado*fuerza*smoothstep(-0.02,0.11+0.08*veta,y)*(1.0-smoothstep(0.61,1.005+blandura*0.05,borde));
}



