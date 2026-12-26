shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Orden de FeedbackReaccion3D.Rastro
uniform int tipo;
uniform float edad = 0.;
uniform float fuerza = 1.;
uniform vec3 direccion;
varying vec2 eje;

void vertex(){
	vec2 v = (mat3(VIEW_MATRIX)*direccion).xy;
	eje = length(v)>.01 ? normalize(v) : vec2(1.,0.);
	float tam = length(MODEL_MATRIX[0].xyz);
	vec3 centro = MODELVIEW_MATRIX[3].xyz;
	centro.z += tam*(tipo==1 ? .08 : .18);
	POSITION = PROJECTION_MATRIX*vec4(centro+vec3(VERTEX.xy*tam,0.),1.);
}

vec2 rotar(vec2 p,float a){
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
}

void fragment(){
	vec2 p = vec2(UV.x-.5,.5-UV.y)*2.;
	vec2 q = vec2(dot(p,eje),dot(p,vec2(-eje.y,eje.x)));
	float t = edad;
	vec3 col = vec3(1.);
	float a = 0.;
	if(tipo==0){
		// El veneno sube por ambos lados sin tapar la cara.
		for(int i=0;i<8;i++){
			float k = float(i);
			float f = fract(.95*t+k*.387);
			float lado = mod(k,2.)*2.-1.;
			vec2 c = vec2(lado*(.32+.09*sin(k*4.+t*5.)+.12*f),f*.98-.47);
			float rad = (.075+.029*cos(4.*k))*smoothstep(0.,.17,f);
			vec2 v = (p-c)/max(rad,.001);
			float d = length(v);
			float b = (1.-smoothstep(.86,1.,d))*(1.-smoothstep(.76,1.,f));
			if(b>a){
				float brillo = 1.-smoothstep(.08,.38,length(v-vec2(-.26,.34)));
				col = mix(vec3(.17,.61,.006),vec3(.64,1.3,.089),smoothstep(.33,.86,d));
				col = mix(col,vec3(1.6,1.7,.85),brillo);
				a = b*(.72+.28*smoothstep(.4,.8,d));
			}
		}
		a *= smoothstep(.0,.1,t);
	}else if(tipo==1){
		float x = -q.x;
		float linea = abs(abs(q.y)-.108-.025*sin(x*5.+t*8.));
		a = (1.-smoothstep(.008,.04,linea))*smoothstep(-.05,.08,x)*(1.-smoothstep(.14,.81,x))*.83;
		col = vec3(.38,1.1,1.55);
		for(int i=0;i<12;i++){
			float k = float(i);
			float f = fract(t*2.85+k*.31);
			vec2 v = q+vec2(f*(.65+.19*cos(k)),(.09+f*.23)*sin(k*5.));
			float d = abs(v.x)+2.5*abs(v.y);
			float b = (1.-smoothstep(.044,.109,d))*(1.-f);
			if(b>a){ a=b; col=vec3(1.2,1.6,2.); }
		}
		a *= smoothstep(0.,.08,t);
	}else if(tipo==2){
		float banda = p.y-.49+t*1.52-.82*p.x*p.x;
		float anillo = (1.-smoothstep(.025,.109,abs(banda)))*(1.-smoothstep(.31,.59,abs(p.x)));
		col = mix(vec3(.025,.47,1.3),vec3(.69,1.44,1.8),smoothstep(-.08,.06,banda));
		a = anillo;
		for(int i=0;i<12;i++){
			float k = float(i);
			float lado = mod(k,2.)*2.-1.;
			vec2 v = p-vec2(lado*(.2+.49*t+.103*cos(k*4.)),.41+.23*sin(k*3.7)-t*1.24+.21*t*t);
			float b = 1.-smoothstep(.028,.071,length(v*vec2(1.15,.72)));
			if(b>a){
				col = mix(vec3(.45,1.13,.038),vec3(.17,1.14,1.74),smoothstep(.1,.56,t+.18*cos(k)));
				a = b;
			}
		}
		a *= 1.-smoothstep(.52,.92,t);
	}else if(tipo==3){
		for(int i=0;i<16;i++){
			float k = float(i);
			vec2 c = vec2(sin(k*2.4)*(.33+.43*t),-.14+.103*cos(k*3.)+t*(.76+.49*cos(k*4.))-t*t*.4);
			vec2 v = rotar(p-c,k+t*5.);
			float d = abs(v.x)+abs(v.y)*1.8;
			float b = 1.-smoothstep(.04,.087,d);
			if(b>a){
				col = mix(vec3(1.92,.17,.003),vec3(1.95,1.2,.09),.5+.5*sin(k*2.+t*9.));
				a = b;
			}
		}
		a *= 1.-smoothstep(.38,1.,t);
	}else{
		// Los cascotes vuelven hacia el lado del que vino el empuje.
		float r = length(q);
		float pico = min(abs(q.x)+abs(q.y)*5.,abs(q.y)+abs(q.x)*5.);
		a = (1.-smoothstep(.17,.53,pico))*(1.-smoothstep(.03,.41,t));
		col = vec3(1.62,1.25,.63);
		float onda = (1.-smoothstep(.012,.049,abs(r-.11-.52*t)))*(1.-smoothstep(-.16,.06,q.x))*(1.-smoothstep(.16,.62,t));
		a = max(a,onda);
		for(int i=0;i<11;i++){
			float k = float(i);
			float ang = (k-5.)*.286;
			vec2 c = vec2(-cos(ang),sin(ang))*(.08+(.48+.32*cos(4.*k))*t*(2.-t));
			c.y += t*(.61-1.19*t);
			vec2 v = rotar(p-c,k+t*6.);
			float d = max(abs(v.x),abs(v.y)*1.35)/(.058+.024*sin(k));
			float b = (1.-smoothstep(.72,1.,d))*(1.-smoothstep(.72,.93,length(p)));
			if(b>a){
				col = mix(vec3(.23,.115,.051),vec3(.94,.69,.36),step(0.,v.y+.34*v.x));
				a = b;
			}
		}
		a *= 1.-smoothstep(.49,.96,t);
	}
	ALBEDO = col;
	ALPHA = a*fuerza;
}
