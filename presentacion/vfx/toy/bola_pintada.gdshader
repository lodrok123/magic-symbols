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
		float a = fase + 1.8*t + (3.3-1.6*cometa)*s + 0.27*sin(4.0*t+fase-7.0*s);
		vec2 normal = vec2(cos(a),sin(a));
		vec2 tangente = vec2(-normal.y,normal.x);
		float cola = smoothstep(0.39,1.0,s);
		float arco = sin(PI*min(s*1.14,1.0));
		float vuelta = (0.92*arco+0.28*s)*(1.0-0.65*cometa);
		float r = pow(max(0.0,sin(PI*s)),0.72)*(0.67+0.33*grande)*(1.0-0.32*cola);
		float pulso = sin(13.0*s-6.1*t+fase);
		vec2 eje = normal*(vuelta+0.105*pulso*s);
		eje += ondulacion*cola*vec2(sin(9.0*s-5.0*t+fase),cos(12.0*s-4.6*t+sem))*(0.78-0.35*cometa);
		vec2 cuerpo = eje + r*(normal*disco.x*(0.43+0.11*pulso+0.23*cometa)-tangente*disco.y*0.65);
		float largo = (0.62+0.38*grande)*(0.86+0.21*sem+0.09*pulso);
		float z = -0.91+1.98*s+cola*largo*altura*(1.72+5.9*cometa);
		VERTEX = vec3(cuerpo*ancho,z)*mix(0.61,1.0,apertura);
		if(INSTANCE_CUSTOM.w < 0.5){
			interior = 1.0;
			float radio = (0.78+0.12*pulso)*pow(1.0-s,0.82);
			vec2 vaiven = ondulacion*s*vec2(sin(7.5*s-4.1*t),cos(10.0*s-4.1*t))*0.48;
			VERTEX = vec3(vaiven + radio*vec2(disco.x,-disco.y)*ancho, s*(1.9+5.4*cometa)*altura);
		}
		campo = vec3(disco,s);
	}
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
		op = apertura*smoothstep(-0.26,0.26,trazo+0.27-0.17*s)*(1.0-smoothstep(0.76,1.0,s));
	}
	if(interior>0.5){
		v = 0.82 - 0.86*s + 0.84*trazo;
		op = apertura*(0.54+0.32*cometa)*smoothstep(0.0,0.16,s)*(1.0-smoothstep(0.24,1.0,s));
	}
	vec3 c = mix(vec3(0.55,0.055,0.009),vec3(1.04,0.185,0.014),smoothstep(0.0,0.32,v));
	c = mix(c,vec3(1.36,0.51,0.048),smoothstep(0.31,0.74,v));
	c = mix(c,vec3(1.48,1.02,0.37),smoothstep(0.76,1.10,v));
	ALBEDO = mix(c,c.bgr,tono)*brillo;
	ALPHA = op*vida;
}
