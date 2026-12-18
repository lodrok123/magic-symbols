shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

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
uniform float columnas = 1.0;
varying vec3 local;
varying vec2 muro;
varying float fase;
varying float brasa;

void vertex() {
	float y = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	vec2 radial = VERTEX.xz;
	fase = fract(INSTANCE_CUSTOM.x - (INSTANCE_CUSTOM.z > 1.5 ? 0.031 : 0.0)) * TAU;
	float x = INSTANCE_CUSTOM.y - 0.5;
	float d = abs(2.0*x);
	float abrir = smoothstep(0.52*d, 0.52*d + 0.48, cierre);
	float apagar = smoothstep(0.64*(1.0-d), 0.64*(1.0-d)+0.36, retira);
	float fuerza = abrir * (1.0-apagar) * vida;
	float t = TIME * velocidad;
	float onda = 6.7*y - 3.8*t + fase;
	float pulso = 1.0 + 0.094*sin(4.8*t+fase) + 0.04*sin(7.7*t-fase);
	// Los pies se solapan. El último tramo se afina y sigue el rizo sin doblarse en ángulo.
	float r = (1.0-smoothstep(0.11,1.16,y)) * (1.0-y*y*y*y);
	r *= 1.0 + 0.105*sin(onda)*y;
	float u = y*(1.34-0.34*y);
	float deriva = sin(1.7*t + 1.8*x*columnas);
	float curva = (INSTANCE_CUSTOM.z == 1.0 ? 0.53 : 1.0)*y*(0.89*sin(8.4*u-3.45*t+fase) + 0.48*deriva + 0.24*sin(fase));
	vec2 centro = vec2(curva, 0.36*y*cos(onda*0.81 + fase)) * ondulacion;
	local = vec3(radial.x, y, radial.y);
	VERTEX.xz = (radial*r*ancho + centro) * sqrt(fuerza);
	VERTEX.y = y * altura * fuerza * pulso;
	// El fragmento nace en la curva de su llama. La posición de salida queda
	// fijada al instante de emisión, de modo que asciende con su propia inercia.
	brasa = -1.0;
	if (INSTANCE_CUSTOM.z > 1.5) {
		float ciclo = 1.14 + 0.22*sin(fase);
		float edad = fract(t/ciclo + fase/TAU);
		float inicio = t - edad*ciclo;
		float latido = 1.0 + 0.094*sin(4.8*inicio+fase) + 0.04*sin(7.7*inicio-fase);
		float viento = sin(1.7*inicio + 1.8*x*columnas);
		float origen = (0.89*sin(8.4-3.45*inicio+fase) + 0.48*viento + 0.24*sin(fase))*ondulacion;
		float tam = smoothstep(0.0,0.12,edad)*(1.0-smoothstep(0.29,0.77,edad));
		float radio = tam*0.095*pow(max(0.0, sin(PI*y)),0.68)*(1.35-y);
		float vuelo = edad*(0.57-0.15*edad);
		vec2 deriva_brasa = vec2(origen + edad*(0.48*sin(fase)+0.23) + 0.12*sin(edad*9.0), 0.23*cos(fase)+edad*0.21);
		VERTEX.xz = (deriva_brasa + vec2(0.13*y*y*tam,0.0) + radial*radio*ancho)*sqrt(fuerza);
		VERTEX.y = (0.91*latido + vuelo + y*tam*0.135)*altura*fuerza;
		brasa = edad;
	}
	// Mismo espacio en todas las filas, incluso cuando se desplaza el hechizo.
	muro = vec2(x*columnas + VERTEX.x*mix(0.88,0.72,INSTANCE_CUSTOM.z), y*pulso*INSTANCE_CUSTOM.w);
}

void fragment() {
	float t = TIME * velocidad;
	float y = muro.y;
	float x = muro.x + 0.13*sin(10.0*y-3.2*t+2.7*muro.x) + 0.065*sin(17.0*y-4.3*t-4.0*muro.x);
	float veta = sin(5.2*x + 1.7*y) + 0.52*sin(11.9*x-6.0*y+2.2*t) + 0.28*sin(23.0*x+9.0*y-3.7*t);
	float comun = 0.99 - 1.28*y + 0.19*veta;
	float a = atan(local.z,local.x);
	float onda = 6.0*local.y - 4.1*t + fase;
	float punta = 1.01 - 1.08*local.y + 0.17*sin(3.0*a + 1.7*sin(onda) + fase) + 0.06*sin(5.0*a-onda);
	float calor = mix(comun, punta, smoothstep(0.28,0.88,local.y)*smoothstep(0.16,0.5,y));
	if (brasa >= 0.0) { calor = 0.83 - 0.65*local.y - 0.55*brasa; }
	float s = 0.009 + 0.10*blandura;
	vec3 c = mix(vec3(0.73,0.019,0.006),vec3(1.0,0.075,0.006),smoothstep(0.14-s,0.14+s,calor));
	c = mix(c,vec3(1.12,0.19,0.006),smoothstep(0.39-s,0.39+s,calor));
	c = mix(c,vec3(1.26,0.48,0.012),smoothstep(0.62-s,0.62+s,calor));
	c = mix(c,vec3(1.42,0.91,0.18),smoothstep(0.85-s,0.85+s,calor));
	ALBEDO = mix(c,c.bgr,tono) * brillo;
}



