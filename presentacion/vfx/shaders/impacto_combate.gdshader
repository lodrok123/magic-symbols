shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Orden de FeedbackReaccion3D.Impacto
uniform int tipo = 0;
uniform float edad = 0.0;
uniform vec3 frente = vec3(1.,0.,0.);
varying vec2 eje;

void vertex(){
	vec2 d = (mat3(VIEW_MATRIX)*frente).xy;
	eje = length(d) > 0.025 ? normalize(d) : vec2(1.,0.);
	float tam = length(MODEL_MATRIX[0].xyz);
	vec3 centro = MODELVIEW_MATRIX[3].xyz;
	centro.z += tam * 0.17;
	POSITION = PROJECTION_MATRIX*vec4(centro+vec3(VERTEX.xy*tam,0.),1.);
}

vec2 girar(vec2 p,float a){
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
}

void fragment(){
	vec2 p = vec2(UV.x-0.5,0.5-UV.y)*2.;
	float t = edad;
	float r = length(p);
	float a = 0.;
	vec3 col = vec3(1.);
	if(tipo == 0){
		float pulso = 1.-smoothstep(.15,.64,t);
		vec2 q = abs(girar(p,.24));
		vec2 b = abs(girar(p,1.025));
		float linea = min(max(q.x,q.y)+6.*min(q.x,q.y),1.55*max(b.x,b.y)+7.*min(b.x,b.y));
		float s = .44+.48*smoothstep(0.,.26,t);
		float punta = (1.-smoothstep(s-.085,s,linea))*pulso;
		float brasa = 0.;
		for(int i=0;i<8;i++){
			float k = float(i);
			vec2 v = girar(p,k*.785+.54);
			v.x -= .21+(.49+.17*sin(k*7.))*(1.-pow(1.-t,3.));
			brasa = max(brasa,1.-smoothstep(.08,.13,abs(v.x)+2.5*abs(v.y)));
		}
		float luz = (1.-smoothstep(.0,.48,r))*pulso;
		col = mix(vec3(1.5,.38,.015),vec3(2.,1.43,.34),clamp(luz*2.+brasa*.53+punta*.44,0.,1.));
		a = max(max(punta,luz*.88),brasa*smoothstep(.04,.22,t));
	}else if(tipo == 1){
		vec2 q = p/(.7+.3*smoothstep(0.,.19,t));
		float x = abs(q.x);
		float borde = max(max(x-.38,q.y+.34*x-.49),max(-q.y+.64*x-.55,-q.y+2.2*x-1.04));
		float aro = (1.-smoothstep(.025,.075,abs(borde)))*(1.-smoothstep(.4,.8,t));
		float chispa = 0.;
		vec2 v = vec2(dot(p,eje),dot(p,vec2(-eje.y,eje.x)));
		for(int i=0;i<6;i++){
			vec2 b = girar(v,(float(i)-2.5)*.51);
			b.x -= .12+(.74-.15*mod(float(i),2.))*(1.-pow(1.-t,2.));
			chispa = max(chispa,1.-smoothstep(.09,.16,abs(b.x)+5.*abs(b.y)));
		}
		float brillo = (1.-smoothstep(.0,.45,r))*(1.-smoothstep(.06,.32,t));
		col = mix(vec3(.045,.42,1.25),vec3(1.2,1.7,2.),max(chispa,brillo+aro*.68));
		a = max(max(aro,chispa),max(brillo,.42*(1.-smoothstep(-.05,.05,borde))*(1.-smoothstep(.25,.68,t))));
	}else{
		bool roca = tipo == 3;
		vec3 base = roca ? vec3(.55,.17,.035) : vec3(.035,.49,1.);
		vec3 filo = roca ? vec3(1.4,.85,.27) : vec3(1.,1.6,1.8);
		col = filo;
		a = (1.-smoothstep(.0,.46,r))*(1.-smoothstep(.0,.22,t));
		for(int i=0;i<12;i++){
			float k = float(i);
			vec2 v = girar(vec2(1.,0.),k*2.4);
			vec2 centro = v*(.16+(.58+.21*cos(k*8.))*t*(2.-t));
			centro.y = centro.y*.66+t*(.96-1.74*t);
			vec2 b = girar(p-centro,k*4.+t*5.*sin(k+1.));
			b /= (.13+.045*cos(k*5.))*(1.-.7*smoothstep(.33,1.,t));
			float d = abs(b.x)*(roca ? 1.28 : 1.95)+abs(b.y)*.86+.25*b.y;
			float alpha = (1.-smoothstep(.83,1.,d))*(1.-smoothstep(.74,.97,r));
			if(alpha>a){
				col = mix(base,filo,max(smoothstep(.56,.86,d),step(.0,b.x+.23*b.y)*.67));
				a = alpha;
			}
		}
	}
	ALBEDO = col;
	ALPHA = a*(1.-smoothstep(.56,1.,t));
}
