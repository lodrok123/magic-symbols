shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float edad;
uniform float fuerza;
void vertex(){
	vec2 tam = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	vec3 centro = MODELVIEW_MATRIX[3].xyz;
	centro.z += tam.x*.34;
	POSITION = PROJECTION_MATRIX*vec4(centro+vec3(VERTEX.xy*tam,0.),1.);
}

void fragment(){
	vec2 p = vec2(UV.x-.5,.5-UV.y)*2.;
	p.y -= .065*sin(edad*7.);
	float nube = 0.;
	for(int i=0;i<7;i++){
		float k = float(i);
		vec2 q = p-vec2(.195*(k-3.)+.055*sin(k+edad*6.),.13*cos(k*4.+edad*5.));
		float d = length(q*vec2(1.94,1.));
		nube = max(nube,1.-smoothstep(.28,.62,d));
	}
	float sombra = 1.-smoothstep(.27,.58,length(p*vec2(.78,1.)));
	vec3 col = mix(vec3(.71,.91,1.),vec3(.08,.14,.24),sombra);
	vec2 ojo = vec2(abs(p.x)-.185,p.y);
	float linea = abs(ojo.y+.045-4.*ojo.x*ojo.x);
	float cerrado = (1.-smoothstep(.038,.099,linea))*(1.-smoothstep(.09,.14,abs(ojo.x)));
	ALBEDO = mix(col,vec3(1.3,1.45,1.5),cerrado);
	ALPHA = fuerza*max(.92*sombra,.78*nube);
}
