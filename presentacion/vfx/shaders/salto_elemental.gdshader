shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec3 trayecto;
uniform float edad;
uniform bool fuego;
varying float ancho;

// Los extremos se proyectan con la c?mara actual, incluso si el salto va hacia el fondo.
void vertex(){
	vec3 d = mat3(VIEW_MATRIX)*trayecto;
	ancho = max(length(d.xy),0.015);
	vec2 eje = length(d.xy) > 0.015 ? normalize(d.xy) : vec2(1.,0.);
	vec2 normal = vec2(-eje.y,eje.x);
	if(normal.y < 0.){ normal *= -1.; }
	vec3 p = MODELVIEW_MATRIX[3].xyz + d*UV.x;
	p.xy += eje*(UV.x-.5)*.8 + normal*(.5-UV.y)*1.44;
	p.z += .22;
	POSITION = PROJECTION_MATRIX*vec4(p,1.);
}

float ruido(float x){
	return fract(sin(x*17.53+3.1)*1831.49);
}

float quebrado(float x,float fase){
	float i = floor(x);
	return mix(ruido(i+fase),ruido(i+1.+fase),fract(x))-.5;
}

void fragment(){
	float x = UV.x*(ancho+.8)-.4;
	float u = clamp(x/ancho,0.,1.);
	float y = (.5-UV.y)*1.44;
	float t = edad;
	float arco = 4.*u*(1.-u);
	float a = 0.;
	vec3 col = vec3(1.);
	float fin = length(vec2(x-ancho,y));
	if(fuego){
		float frente = min(1.,.10+t*3.3);
		float lomo = .235*arco+.055*sin(u*12.-t*18.);
		float v = y-lomo;
		float brasa = 0.;
		float cuerpo = 0.;
		for(int i=0;i<8;i++){
			float k = float(i);
			float f = t*2.35-k*.095;
			float h = clamp(f,0.,1.);
			vec2 q = vec2(x-h*ancho,v-.075*sin(3.*k+8.*t));
			q.y -= .24*max(0.,f-1.);
			float r = .15*(1.-.065*k)*smoothstep(-.18,.05,f)*(1.-smoothstep(.85,1.48,f));
			float d = length(q*vec2(.52,1.));
			cuerpo = max(cuerpo,1.-smoothstep(.38,1.,d/max(r,.001)));
			vec2 chispa = vec2(q.x,q.y-.19*sin(k*2.+t*3.));
			brasa = max(brasa,(1.-smoothstep(.01,.038,length(chispa*vec2(.47,1.))))*smoothstep(.0,.1,r));
		}
		float hilo = (1.-smoothstep(.02,.11,abs(v)))*smoothstep(-.08,.14,x)*(1.-smoothstep(frente*ancho,frente*ancho+.12,x))*(1.-smoothstep(.21,.6,t));
		float luz = max(cuerpo,hilo);
		col = mix(vec3(1.55,.095,.006),vec3(2.,1.16,.11),max(brasa,pow(luz,3.)));
		a = max(brasa,smoothstep(.04,.33,luz));
	}else{
		float fase = floor(t*6.)*17.;
		float linea = arco*(.38*quebrado(u*10.,fase)+.115*quebrado(u*22.,fase+4.));
		float d = abs(y-linea);
		float rama = abs(y-.17*arco-.23*arco*quebrado(u*8.,fase+7.));
		float zona = smoothstep(-.035,.015,x)*(1.-smoothstep(ancho,ancho+.04,x));
		float pulso = 1.-smoothstep(.61,.97,t);
		float haz = (1.-smoothstep(.014,.055,d))*zona;
		float fino = (1.-smoothstep(.0,.021,rama))*zona;
		float foco = (1.-smoothstep(.0,.31,fin))*(1.-smoothstep(.25,.87,t));
		float estrella = (1.-smoothstep(.06,.27,abs(x-ancho)+4.*abs(y)))*(1.-smoothstep(.31,.8,t));
		col = mix(vec3(1.4,.51,.01),vec3(2.,1.97,.94),max(max(haz,fino),foco));
		a = max(max(estrella,foco),max(haz+.38*(1.-smoothstep(.0,.13,d))*zona,fino)*pulso);
	}
	ALBEDO = col;
	ALPHA = min(1.,a)*(1.-smoothstep(.71,1.,t));
}
