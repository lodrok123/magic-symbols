shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform bool aturdido = false;
uniform float edad = 0.0;
uniform float fuerza = 1.0;
uniform vec3 origen = vec3(1.,0.,0.);
varying vec2 eje;

void vertex() {
	vec2 d = (mat3(VIEW_MATRIX)*origen).xy;
	eje = length(d) > 0.025 ? normalize(d) : vec2(0.,-1.);
	vec2 tam = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	vec3 centro = MODELVIEW_MATRIX[3].xyz;
	centro.z += tam.x * (aturdido ? 0.05 : 0.16);
	POSITION = PROJECTION_MATRIX*vec4(centro+vec3(VERTEX.xy*tam,0.),1.);
}

float trazo(vec2 p, vec2 a, vec2 b, float radio) {
	vec2 d = b-a;
	float u = clamp(dot(p-a,d)/max(dot(d,d),0.00001),0.,1.);
	return 1.-smoothstep(0.0,radio*(1.0-0.64*u),length(p-a-d*u));
}

void fragment() {
	vec2 p = vec2(UV.x-0.5,0.5-UV.y)*2.;
	vec3 color = vec3(0.);
	float alfa = 0.;
	if (aturdido) {
		p.y *= 0.51;
		float t = edad*4.4;
		for (int i=0;i<3;i++) {
			float a = t+float(i)*2.0943951;
			vec2 c = vec2(0.68*cos(a),0.148*sin(a)+0.038*sin(2.*a+t));
			float cerca = 0.5-0.5*sin(a);
			vec2 cola = c;
			float rastro = 0.;
			for (int j=1;j<=3;j++) {
				float b = a-0.20*float(j);
				vec2 fin = vec2(0.68*cos(b),0.148*sin(b)+0.038*sin(2.*b+t));
				rastro = max(rastro,trazo(p,cola,fin,0.043)*(1.-float(j)*0.20));
				cola = fin;
			}
			vec2 q = p-c;
			float radio = (0.134+0.060*cerca)*(0.65+0.35*fuerza);
			float ang = atan(q.y,q.x+0.00001)+0.25*sin(a*2.)-0.31;
			float sector = abs(mod(ang+0.628319,1.256637)-0.628319);
			float d = length(q)/radio*(cos(sector)+1.46*sin(sector));
			float silueta = 1.-smoothstep(1.09,1.36,d);
			float luz = 1.-smoothstep(0.82,1.07,d);
			float resplandor = 1.-smoothstep(0.25,1.5,length(q)/radio);
			vec3 oro = mix(vec3(1.55,0.62,0.045),vec3(2.2,1.85,0.57),1.-smoothstep(0.0,0.86,d));
			vec3 tono = mix(vec3(1.55,0.78,0.09),mix(vec3(0.24,0.089,0.009),oro,luz),silueta);
			float k = max(silueta,max(0.32*resplandor,rastro));
			if(k>alfa){ color=tono; alfa=k; }
		}
		alfa *= fuerza;
	} else {
		// El rebote sale hacia el origen del golpe y deja ver el cuerpo.
		vec2 q = vec2(dot(p,eje),dot(p,vec2(-eje.y,eje.x)));
		float t = clamp(edad/0.46,0.,1.);
		float abre = 1.-pow(1.-t,3.);
		float r = 0.33+0.18*abre;
		float y = abs(q.y);
		float borde = q.x+0.76*y*y;
		float perfil = 1.-smoothstep(0.19,0.38+0.20*abre,y);
		float filo = (1.-smoothstep(0.008,0.061,abs(borde-r)))*perfil;
		float reflejo = (1.-smoothstep(0.0,0.16,abs(borde-r+0.048)))*perfil;
		float chispas = 0.;
		for(int i=0;i<5;i++){
			float a = float(i-2)*0.55;
			vec2 dir = vec2(cos(a),sin(a));
			float largo = 0.45+0.10*cos(3.1*float(i));
			vec2 punta = vec2(0.39,0.)+dir*(largo*abre);
			chispas = max(chispas,trazo(q,punta,punta-dir*(0.21-0.12*t),0.045));
		}
		float destello = 1.-smoothstep(0.0,0.25,length(q-vec2(r,0.)));
		float luz = max(filo,chispas);
		color = mix(vec3(0.12,0.32,0.55),vec3(1.55,2.1,2.28),luz);
		color += vec3(0.78,0.88,1.)*destello*(1.-t);
		alfa = max(max(reflejo*0.91,filo),chispas)*(1.-smoothstep(0.35,1.0,t));
	}
	ALBEDO = color;
	ALPHA = alfa;
}
