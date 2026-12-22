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
	float r = (1.0-smoothstep(0.06,1.12,y)) * (1.0-y*y*y*y);
	r *= 1.0 + 0.15*sin(onda)*y + 0.095*sin(15.0*y - 5.2*t + fase)*y;
	float u = y*(1.34-0.34*y);
	float deriva = sin(1.7*t + 1.8*x*columnas);
	float curva = (INSTANCE_CUSTOM.z == 1.0 ? 0.53 : 1.0)*y*(0.59*sin(8.4*u-3.45*t+fase) + 0.56*deriva + 0.24*sin(fase));
	vec2 centro = vec2(curva, 0.36*y*cos(onda*0.81 + fase)) * ondulacion;
	local = vec3(radial.x, y, radial.y);
	VERTEX.xz = (radial*r*ancho + centro) * sqrt(fuerza);
	float pliegue = 0.13*sin(4.0*radial.x + 3.0*radial.y + onda) * sin(PI*y);
	VERTEX.y = y * altura * fuerza * pulso * (1.0+pliegue);
	// El fragmento nace en la curva de su llama. La posición de salida queda
	// fijada al instante de emisión, de modo que asciende con su propia inercia.
	brasa = -1.0;
	if (INSTANCE_CUSTOM.z > 1.5) {
		float ciclo = 1.14 + 0.22*sin(fase);
		float edad = fract(t/ciclo + fase/TAU);
		float inicio = t - edad*ciclo;
		float latido = 1.0 + 0.094*sin(4.8*inicio+fase) + 0.04*sin(7.7*inicio-fase);
		float viento = sin(1.7*inicio + 1.8*x*columnas);
		float origen = (0.59*sin(8.4-3.45*inicio+fase) + 0.56*viento + 0.24*sin(fase))*ondulacion;
		float tam = smoothstep(0.0,0.12,edad)*(1.0-smoothstep(0.29,0.77,edad));
		float radio = tam*0.064*pow(max(0.0, sin(PI*y)),0.68)*(1.35-y);
		float vuelo = edad*(0.57-0.15*edad);
		vec2 deriva_brasa = vec2(origen + edad*(0.48*sin(fase)+0.23) + 0.12*sin(edad*9.0), 0.23*cos(fase)+edad*0.21);
		VERTEX.xz = (deriva_brasa + vec2(0.13*y*y*tam,0.0) + radial*radio*ancho)*sqrt(fuerza);
		VERTEX.y = (0.91*latido + vuelo + y*tam*0.108)*altura*fuerza;
		brasa = edad;
	}
	// Mismo espacio en todas las filas, incluso cuando se desplaza el hechizo.
	muro = vec2(x*columnas + VERTEX.x*mix(0.88,0.72,INSTANCE_CUSTOM.z), y*pulso*INSTANCE_CUSTOM.w*(1.0+pliegue));
	if (brasa>=0.0) {
		VERTEX.x *= 0.73;
		VERTEX.y *= 0.94;
	}
}

// Mismos colores lineales, umbrales y grano de presentacion/vfx/haz_gas/shaders/raymarch_toon.glsl.
// El haz mide masa en el gas. Aquí se estima por altura, orientación y pliegues.
vec3 paleta_haz(float v, float fibra) {
	vec3 c = vec3(0.55,0.055,0.009);
	c = mix(c,vec3(1.04,0.185,0.014),smoothstep(0.0,0.32,v));
	c = mix(c,vec3(1.36,0.51,0.048),smoothstep(0.31,0.74,v));
	c = mix(c,vec3(1.48,1.02,0.37),smoothstep(0.76,1.10,v));
	return c*(0.98+0.04*fibra);
}

void fragment() {
	float t = TIME * velocidad;
	float y = muro.y;
	float u = local.y;
	// Eje del chorro orientado hacia arriba. La deriva sigue al muro al moverse.
	vec3 q = vec3(-4.6*y, muro.x*1.38, local.z*0.68);
	float fase_gas = q.x*0.94+t*5.2;
	float barrido = 0.33*sin(fase_gas+0.85*q.z)+0.16*sin(0.59*fase_gas+q.y*1.9);
	vec2 arco = vec2(q.y+barrido,q.z+0.36*cos(fase_gas*0.74+0.8*q.y));
	float rizo = sin(arco.x*3.6+1.6*sin(arco.y*2.0+fase_gas*0.63));
	float cinta = 1.0-smoothstep(0.10,0.64,abs(rizo+0.25*cos(fase_gas+arco.y)));
	float mancha = texture(ruido_a,vec2(q.x*0.096+t*0.54,arco.x*0.56+arco.y*0.39)).r;
	float fibra = texture(ruido_fino,vec2(q.x*0.17+t*0.77,arco.y*1.07+arco.x*0.68)).r;
	float veta = 0.6*(mancha-0.5)+0.25*(fibra-0.5)+0.14*rizo;
	float borde = abs(dot(normalize(cross(dFdx(VERTEX),dFdy(VERTEX))), VIEW));
	float masa = clamp(0.70-0.57*y-0.23*u+0.53*veta+0.18*(borde-0.5),0.0,1.0);
	float calor = 0.90*masa + 0.23*(mancha-0.5)+0.038*(fibra-0.5)
		+ 0.24*cinta*smoothstep(0.04,0.44,masa)+0.07*rizo;
	float velo = 1.0-smoothstep(0.32,1.09,u+0.08*y-veta*1.17);
	float opacidad = (0.035+0.61*velo)*smoothstep(0.0,0.40+blandura,borde+0.08) * smoothstep(-0.02,0.19,u);
	opacidad *= 1.0-smoothstep(0.86,1.04,u-0.23*veta);
	opacidad *= smoothstep(-0.49,0.12,veta+0.26-0.34*u);
	// El borde de combustión penetra en el lecho de brasas a distintas alturas.
	float rescoldo = sin(11.0*muro.x+2.7*local.z)+0.56*sin(21.3*muro.x+1.6*t);
	float pie = 0.19+0.12*rescoldo+0.14*(mancha-0.5);
	opacidad *= smoothstep(pie-0.20,pie+0.18,u);
	calor -= (1.0-smoothstep(0.0,0.44,u))*(0.26+0.16*rescoldo);
	if (brasa>=0.0) {
		calor = 0.94 - 0.51*u - 0.38*brasa;
		opacidad = 0.9*smoothstep(0.0,0.45,borde)*(1.0-smoothstep(0.32,0.76,brasa));
	}
	vec3 c = paleta_haz(calor, fibra);
	ALBEDO = mix(c,c.bgr,tono)*brillo;
	ALPHA = opacidad;
}









