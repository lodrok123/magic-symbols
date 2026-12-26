shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D fibra : repeat_enable, filter_linear_mipmap;
uniform bool lengua = false;
uniform float apertura = 1.0;
uniform float cometa = 0.0;
uniform float vida = 1.0;
uniform float altura = 1.0;
uniform float ancho = 1.0;
uniform float brillo = 1.0;
uniform float velocidad = 1.0;
uniform float ondulacion = 0.6;
uniform float tono = 0.0;
uniform float blandura = 0.22;
varying vec3 campo;
varying float fase;
varying float tramo;
varying float interior;
varying vec3 local_fuego;

varying vec2 plano_nucleo;
void vertex(){
	float t = TIME*velocidad;
	fase = 0.0;
	tramo = 0.0;
	interior = 0.0;
	if (!lengua) {
		vec3 n = VERTEX;
		float latido = sin(4.0*n.x+3.1*t)*cos(5.0*n.y-3.2*n.z-4.1*t);
		float r = 0.91 + 0.042*sin(5.0*t) + (0.055+0.07*apertura)*latido;
		VERTEX = n*r*vec3(ancho,ancho,1.0+0.18*cometa);
		campo = n;
	} else {
		float s = clamp(VERTEX.y+0.5,0.0,1.0);
		tramo = s;
		fase = INSTANCE_CUSTOM.x*TAU;
		float sem = INSTANCE_CUSTOM.y;
		float grande = INSTANCE_CUSTOM.z;
		vec2 disco = VERTEX.xz;
		float guia = 1.0-step(0.01,sem);
		float segunda = 1.0-step(0.02,abs(sem-0.472));
		float peso = guia + 0.62*segunda;
		float gesto = sin(3.8*t+fase+sem*5.0);
		float cola = smoothstep(0.36,1.0,s);
		float pulso = sin(10.0*s-5.0*t+fase);
		float a = fase+0.38*sin(sem*8.0)+1.35*t+mix(3.45,0.82,cometa)*s+0.32*gesto*s;
		vec2 normal = vec2(cos(a),sin(a));
		vec2 tangente = vec2(-normal.y,normal.x);
		float arco = sin(PI*s);
		float vuelta = (0.78+0.25*grande+0.15*gesto)*arco+cola*(0.35+0.27*sem);
		vec2 eje = normal*vuelta*(1.0-0.58*cometa);
		eje += tangente*cola*(0.32+0.2*pulso)*(1.0-0.58*cometa);
		eje += ondulacion*cola*vec2(sin(8.0*s-4.2*t+fase),cos(8.0*s-4.2*t+fase))*0.56;
		float r = pow(max(0.0,arco),0.78)*(0.55+0.45*grande)*(1.0-0.45*cola);
		vec2 cuerpo = eje+r*(normal*disco.x*(0.32+0.07*pulso+0.19*cometa)-tangente*disco.y*0.58);
		float largo = 0.42+0.58*grande+0.14*gesto;
		float z = -0.91+1.98*s+cola*altura*(0.83*largo+cometa*(0.62+5.25*peso+0.38*gesto));
				float u = smoothstep(0.35,0.96,s);
		float giro = u*(4.9+0.85*gesto);
		float bucle = (0.62+0.1*pulso)*(1.0-0.7*u);
		float base = fase+1.35*t+1.42+0.18*gesto;
		vec2 radial = vec2(cos(base),sin(base));
		vec2 espiral = radial*(1.17+0.19*gesto-bucle*cos(giro));
		espiral += vec2(-radial.y,radial.x)*0.36*sin(giro+fase);
		float mezcla = (1.0-peso*cometa)*(0.65+0.35*grande)*smoothstep(0.19,0.52,s);
		cuerpo += mezcla*(espiral-eje);
		z = mix(z,0.56+0.22*gesto+bucle*sin(giro),mezcla);
		// Dos llamas opuestas se enrollan en el plano longitudinal.
		if (sem > 0.53 && sem < 0.91) {
			float ciclo = 0.5+0.5*sin(5.2*t+fase);
			float q = smoothstep(0.13,1.0,s);
			float ang = q*(5.6+1.25*ciclo);
			float rr = (0.87+0.16*ciclo)*(1.0-0.84*q);
			float orient = fase+0.52*sin(2.4*t+sem)+0.4;
			vec2 ala = vec2(cos(orient),sin(orient));
			vec2 lado = vec2(-ala.y,ala.x);
			float grosor = pow(max(0.0,sin(PI*s)),0.65)*(0.35-0.22*q);
			float arranque = 1.0-smoothstep(0.16,0.51,s);
			grosor *= 1.0+0.38*arranque;
			float y = 1.18+0.26*ciclo-rr*cos(ang);
			cuerpo = ala*(y+grosor*disco.x*cos(ang))-lado*grosor*disco.y;
			z = 0.68+0.28*gesto+rr*sin(ang)-grosor*disco.x*sin(ang);
			z -= arranque*(0.39+0.12*gesto);
		}
VERTEX = vec3(cuerpo*ancho,z)*mix(0.61,1.0,apertura);
		if(INSTANCE_CUSTOM.w < 0.5){
			interior = 1.0;
			float radio = (0.78+0.12*pulso)*pow(1.0-s,0.82);
			vec2 vaiven = ondulacion*s*vec2(sin(7.5*s-4.1*t),cos(10.0*s-4.1*t))*0.48;
			VERTEX = vec3(vaiven + radio*vec2(disco.x,-disco.y)*ancho, s*(1.55+3.45*cometa)*altura);
		}
		campo = vec3(disco,s);
	}
	// Mismo espacio local para la esfera y las lenguas, incluso durante la carga.
	plano_nucleo = (mat3(MODELVIEW_MATRIX)*VERTEX).xy / max(length(MODELVIEW_MATRIX[0].xyz),0.001);
	local_fuego = VERTEX / vec3(max(ancho,0.01),max(ancho,0.01),1.0+0.18*cometa);
}

void fragment(){
	float t = TIME*velocidad;
	float s = tramo;
	vec2 p = campo.xy;
	if(lengua){
		p = vec2(s*1.65-t*0.89,campo.y*0.21+fase+0.13*sin(9.0*s-4.3*t));
	} else {
		float a = 1.5*t+1.7*campo.z;
		p = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p*0.43+vec2(0.21*t,campo.z*0.33);
	}
	float m = texture(ruido,p).r;
	float f = texture(ruido,p*1.85+0.21*m).r;
	float grano = texture(fibra,p*2.1+f*0.12).r;
	float trazo = 0.80*(m-0.5)+0.55*(f-0.5)+0.10*(grano-0.5);
	float frente = abs(dot(normalize(NORMAL),VIEW));
	float v = 0.29+0.82*frente-0.09*apertura+trazo;
	float op = smoothstep(0.02,0.28+blandura,frente+0.13);
	if(lengua){
		v = 0.83-0.55*s+trazo+0.13*sin(10.0*s-5.3*t+fase);
		op = apertura*smoothstep(-0.26,0.26,trazo+0.27-0.17*s)*(1.0-smoothstep(0.84,1.0,s-0.22*trazo));
	}
	if(interior>0.5){
		v = 0.82 - 0.86*s + 0.84*trazo;
		op = apertura*(0.48+0.24*cometa)*smoothstep(0.0,0.16,s)*(1.0-smoothstep(0.24,1.0,s));
	}
	vec3 c = mix(vec3(0.55,0.055,0.009),vec3(1.04,0.185,0.014),smoothstep(0.0,0.32,v));
	c = mix(c,vec3(1.36,0.51,0.048),smoothstep(0.31,0.74,v));
	c = mix(c,vec3(1.48,1.02,0.37),smoothstep(0.76,1.10,v));
	// Las vetas atraviesan la union. A mayor distancia vuelve el dibujo propio de cada punta.
	float distancia = length(local_fuego);
	float union_calor = 1.0-smoothstep(0.84,1.66,distancia);
	if(lengua){
		c *= mix(vec3(0.91,0.56,0.36),vec3(1.0),smoothstep(0.19,0.69,s));
	}
	if(!lengua || distancia < 1.67){
		vec3 n = local_fuego / max(0.88,distancia*0.68+0.26);
		float axial = mix(n.y,n.z,cometa);
		float ancho_veta = mix(n.z,n.y,cometa);
		vec2 uv = vec2(ancho_veta*0.49+n.x*0.38,axial*0.28-0.44*t);
		float curva = texture(ruido,uv+vec2(0.13*t,n.x*0.23)).r-0.5;
		uv.x += 0.26*curva+0.07*sin(3.8*axial-3.1*t+n.x*2.7);
		float llama = texture(ruido,uv*vec2(1.38,0.84)+vec2(0.0,0.32*curva)).r;
		float lengua_fina = texture(fibra,uv*vec2(2.15,1.21)+vec2(0.16*llama,-0.13*t)).r-0.5;
		float veta = 0.88*(llama-0.5)+0.23*curva+0.25*lengua_fina;
		float calor = 0.465+veta+0.10*(1.0-smoothstep(0.65,1.25,distancia));
		vec3 ascuas = mix(vec3(0.42,0.022,0.003),vec3(0.94,0.097,0.004),smoothstep(0.08,0.44,calor));
		ascuas = mix(ascuas,vec3(1.23,0.29,0.012),smoothstep(0.37,0.67,calor));
		ascuas = mix(ascuas,vec3(1.38,0.58,0.054),smoothstep(0.66,0.91,calor));
		// El relieve se desvanece antes de llegar al extremo de las llamas.
		float profundidad = (1.0-smoothstep(0.85,1.43,distancia))*(1.0-smoothstep(0.15,1.22,n.z));
		float relieve = calor + 0.26*lengua_fina + 0.11*curva;
		float giro_nucleo = 1.5*t+1.7*n.z;
		vec2 fireUV = mat2(vec2(cos(giro_nucleo),sin(giro_nucleo)),vec2(-sin(giro_nucleo),cos(giro_nucleo)))*n.xy*0.43+vec2(0.21*t,n.z*0.33);
		float m2 = texture(ruido,fireUV).r;
		float veta_c2 = 0.80*(m2-0.5)+0.55*(texture(ruido,fireUV*1.85+0.21*m2).r-0.5);
		relieve += 0.42*veta_c2;
		float ambar = smoothstep(0.49,0.75,relieve);
		float brasa = 1.0-smoothstep(0.25,0.48,relieve);
		ascuas *= 1.0 - vec3(0.13,0.21,0.09)*brasa*profundidad;
		ascuas = mix(ascuas,vec3(1.47,0.72,0.074),0.85*ambar*profundidad);
		float borde_sol = length(plano_nucleo*vec2(0.94,1.0))-0.38*veta-0.15*veta_c2;
		float corazon = (1.0-smoothstep(0.29,1.02,borde_sol))*(1.0-smoothstep(1.02,1.52,distancia));
		vec3 oro = mix(vec3(1.42,0.52,0.008),vec3(1.56,1.40,0.048),smoothstep(0.21,0.65,relieve+0.15*(1.0-borde_sol)));
		ascuas = mix(ascuas,oro,corazon);
		if(lengua){
			float salida = smoothstep(0.53,1.10,distancia+veta*0.21);
			c = mix(c,ascuas,union_calor);
			op = mix(op,apertura*salida*(0.73+0.22*llama),union_calor);
		}else{
			c = mix(ascuas,c,0.11);
			op = smoothstep(-0.15,0.48,frente+0.38*veta);
		}
	}
	ALBEDO = mix(c,c.bgr,tono)*brillo;
	ALPHA = op*vida;
}
