shader_type spatial;
render_mode cull_disabled, specular_disabled;

// El primer canal UV sigue la superficie al deformarse. La parte entera de U
// identifica piel, pelo, paño, gorro, latón o cuero. El saco no usa este atlas.
float grano(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float moteado(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(grano(i),grano(i+vec2(1,0)),f.x),
	           mix(grano(i+vec2(0,1)),grano(i+vec2(1,1)),f.x),f.y)-.5;
}

void fragment() {
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	float tono = dot(n, normalize(vec3(-.43,.79,.46)));
	float borde = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	float zona = floor(UV.x);
	vec2 p = UV*vec2(1.54,2.1);
	float escala = max(length(dFdx(p)),length(dFdy(p)));
	float detalle = 1.0-smoothstep(.0012,.0048,escala);
	float trama = moteado(p*48.0) + detalle*.56*moteado(p*235.0);
	vec3 base = COLOR.rgb;
	vec3 sombra = vec3(.75,.78,.9);
	vec3 sol = vec3(1.11,1.07,1.03);
	float difusa = .37;
	vec3 relleno = vec3(.50,.45,.44);
	vec3 contorno = vec3(.044,.036,.023);
	if (zona==1.0) {
		// Subtonos cálidos en semisombra y luz filtrada en los bordes de las orejas.
		float medio = exp(-12.0*(tono-.1)*(tono-.1));
		sombra = vec3(.79,.76,.89);
		sol = vec3(1.025,1.01,1.05);
		float luma = dot(base,vec3(.30,.58,.12));
		base = mix(base,vec3(1.02,.985,.94)*luma,.16);
		base *= vec3(.96,.945,1.045) + vec3(.14,.067,.085)*trama;
		base *= mix(vec3(1.0),vec3(1.13,.955,.94),medio);
		contorno = vec3(.165,.094,.035)*smoothstep(.03,.31,base.r);
		relleno = vec3(.51,.49,.50);
		difusa = .262;
	} else if (zona==2.0) {
		base *= 1.0+.066*trama;
		relleno = vec3(.43,.43,.45);
		contorno = vec3(.083,.068,.046);
	} else if (zona==3.0 || zona==4.0 || zona==6.0) {
		float tejido = detalle * sin(1210.0*p.x+340.0*p.y)*sin(1240.0*p.y-310.0*p.x);
		base *= 1.0+.215*trama+.071*tejido;
		float oro = smoothstep(.3,.63,base.r) * (1.0-smoothstep(.15,.43,base.b));
		base *= mix(vec3(1.0),vec3(.86,.61,.985),oro);
		difusa = mix(.36,.245,oro);
		if (zona==4.0) {
			base *= vec3(1.21,.95,.93);
			contorno = vec3(.096,.028,.021);
			difusa = .454;
		}
	} else {
		float calido = smoothstep(.26,.60,base.r)*(1.0-smoothstep(.16,.37,base.b));
		base *= mix(vec3(1.0),vec3(.86,.62,.98),calido);
		difusa = mix(.38,.265,calido);
		relleno = vec3(.53,.47,.46);
		if (zona==5.0) {
			base *= 1.0+.42*pow(max(0.0,tono),11.0);
			contorno = vec3(.115,.069,.023);
		}
	}
	vec3 pigmento = base*mix(sombra,sol,smoothstep(-.45,.68,tono));
	ALBEDO = pigmento * difusa;
	ROUGHNESS = 1.0;
	EMISSION = pigmento*relleno+contorno*borde;
}

void light() {
	float w=dot(NORMAL,LIGHT)*.5+.5;
	float cel=.5*smoothstep(.28,.52,w)+.5*smoothstep(.62,.86,w);
	float tono=mix(cel,smoothstep(.14,.92,w),.38);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * (.18+.59*tono)*ATTENUATION;
}


