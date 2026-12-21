extends RefCounted
const HEAD="""
uniform int fase7=0;
uniform float reloj7=0.;
uniform vec2 foco7;
uniform sampler2D flujo7:filter_linear_mipmap,repeat_disable;
uniform sampler2D luz7:filter_linear_mipmap,repeat_disable;
uniform sampler2D suelo7:filter_linear_mipmap,repeat_disable;
uniform sampler2D prox7:filter_linear_mipmap,repeat_disable;
uniform sampler2D copa7:filter_linear_mipmap,repeat_disable;
"""
const VERT="""
	if(fase7>0){
		vec3 pos7=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		vec2 uv7v=pos7.xz/(celda*lado);
		vec4 d7v=textureLod(prox7,uv7v,0.);
		float despl7=(textureLod(flujo7,uv7v,0.).a-.5)*.16;
		vec2 interior7=abs(fract(pos7.xz/2.3)-.5);
		float sello7=1.-smoothstep(.31,.499,max(interior7.x,interior7.y));
		VERTEX.y+=sello7*clamp(despl7,-.034,.041)*(1.-smoothstep(.01,.08,abs(pos7.y-1.035)))*(1.-smoothstep(.13,.74,d7v.b));
	}
"""
const PAINT="""
	float relieve7=0.;
	float humedad7=0.;
	if(fase7>0){
		vec2 u7=pm_real/(celda*lado);
		vec4 sf7=texture(suelo7,u7);
		vec4 luzp7=texture(luz7,u7);
		vec4 d7=texture(prox7,u7);
		vec4 cover7=texture(copa7,u7);
		vec4 flow7=texture(flujo7,u7);
		float ang7=.5*atan(flow7.y-.5,flow7.x-.5);
		vec2 eje7=vec2(cos(ang7),sin(ang7));
		vec2 st7=vec2(dot(eje7,p2),dot(vec2(-eje7.y,eje7.x),p2));
		vec2 deriva7=vec2(.13,.46)*mancha2.r+.035*flujo4;
		vec4 pasta7=texture(tinta2,st7*vec2(.094,.29)+deriva7);
		vec2 tile7=pliego4*.084+vec2(.314,.83);
		vec2 blend7=smoothstep(vec2(.12),vec2(.88),fract(tile7));
		vec4 tinta7=vec4(0.);
		for(int j7=0;j7<4;j7++){
			vec2 esquina7=vec2(float(j7%2),float(j7/2));
			vec2 pesos7=mix(1.-blend7,blend7,esquina7);
			vec2 offset7=fract(sin(mat2(vec2(31.3,17.4),vec2(7.43,5.51))*(floor(tile7)+esquina7))*1549.43);
			tinta7+=pesos7.x*pesos7.y*textureGrad(tinta2,tile7+offset7,dFdx(tile7),dFdy(tile7));
		}
		pasta7=mix(tinta7,pasta7,smoothstep(.03,.24,length(vec2(max(0.,flow7.x-.5),flow7.y-.5))));
		float huella7=length(fwidth(pm_real));
		float cercano7=1.-smoothstep(.009,.034,huella7);
		float brochazo7=mix(tinta7.g,pasta7.g,.4+.4*flow7.b);
		float senda7=smoothstep(.15,.83,mix(sf7.b,camino3,.62)+.48*(pasta7.r-.5)+.17*(brochazo7-.3));
		float margen7=4.*senda7*(1.-senda7);
		float veta7=smoothstep(.27,.72,pasta7.r*.54+tinta7.r*.29+.17*brochazo7);
		float erosion7=smoothstep(.21,.68,brochazo7+.35*(punta2.r-.5));
		float charco7=sf7.r;
		float sombra7=1.-luzp7.a;
		float valor7=max(.026,dot(col,vec3(.27,.62,.11)));
		vec3 arc7=mix(vec3(.79,.74,.72),vec3(1.17,1.08,.87),veta7);
		vec3 hoja7=mix(vec3(.63,.82,1.04),vec3(1.46,1.22,.73),veta7);
		vec3 pintura7=col*mix(hoja7,arc7,senda7);
		pintura7*=.94+.14*brochazo7+.08*erosion7*cercano7;
		pintura7=mix(pintura7,valor7*vec3(.76,1.17,.34),margen7*erosion7*.46);
		pintura7*=mix(vec3(1.09,1.04,.94),vec3(.69,.78,.85),clamp(charco7*.76+sf7.g*.34,0.,1.));
		pintura7+=valor7*vec3(.26,.17,.073)*sf7.g*d7.b*(.4+punta2.g);
		pintura7*=1.+.085*senda7-.10*margen7;
		relieve7=(brochazo7*.57+sf7.g*.31+pasta7.r*.45+erosion7*.17)*seco2*cercano7;
		humedad7=charco7*seco2;
		if(fase7>=2){
			float contacto7=clamp(.65*contacto6.r+.7*contacto6.g+.34*d7.r+.28*d7.g,0.,1.);
			vec3 ambiente7=mix(vec3(.65,.78,1.04),vec3(1.16,1.10,.96),cover7.g);
			pintura7*=ambiente7*(1.-.26*contacto7);
			pintura7+=luzp7.rgb*valor7*(.13+.22*sombra7);
			pintura7=mix(pintura7,valor7*vec3(.48,.66,.23),smoothstep(.44,.9,contacto7+.29*(pasta7.r-.4))*.47);
			pintura7+=vec3(.19,.28,.044)*hoja2*(1.-senda7)*valor7*cover7.g;
		}
		if(fase7>=4){
			vec2 viento7=vec2(.054,.021)*reloj7;
			float nube7=smoothstep(.27,.71,texture(tinta2,p2*.042+viento7).r);
			float sol7=smoothstep(.42,.78,texture(tinta2,p2*.143+viento7*.61).r+.18*tinta7.g);
			pintura7*=mix(vec3(.73,.82,.99),vec3(1.18,1.10,.94),nube7);
			pintura7+=vec3(.18,.13,.033)*sol7*cover7.g*(.19+valor7);
			pintura7=mix(pintura7,vec3(.18,.32,.34),.115*smoothstep(4.,12.,length(p2-foco7)));
		}
		if(fase7>=5){
			float reserva7=smoothstep(.42,1.9,length(p2-foco7));
			vec3 region7=mix(vec3(.71,.91,1.20),vec3(1.17,1.10,.81),cover7.g);
			region7=mix(region7,vec3(.66,1.05,1.21),smoothstep(.04,.77,d7.b));
			region7=mix(region7,vec3(1.14,1.03,.86),smoothstep(27.,45.,p2.y)*.65);
			region7=mix(region7,vec3(.94,.92,1.04),d7.g*.62);
			pintura7*=mix(region7,vec3(1.10,1.01,.92),senda7*.67);
			pintura7=mix(col*vec3(1.06,1.04,.99),pintura7,.47+.53*reserva7);
			pintura7+=valor7*vec3(.23,.17,.06)*smoothstep(.68,.94,tinta7.r)*reserva7;
		}
		col=mix(col,pintura7,seco2);
	}
"""

func build(shader:Shader)->Shader:
	var src:=shader.code.replace("shader_type spatial;","shader_type spatial;"+HEAD)
	if src.contains("void vertex() {"): src=src.replace("void vertex() {","void vertex() {"+VERT)
	elif not src.contains("void vertex("):src=src.replace("void fragment() {","void vertex(){"+VERT+"}\nvoid fragment() {")
	else:src=src.replace("void vertex(){","void vertex(){"+VERT)
	src=src.replace("ALBEDO = col * brillo",PAINT+"ALBEDO = col * brillo")
	src=src.replace("NORMAL_MAP = nr * 0.5 + 0.5;","""if(fase7>0){
		nr=normalize(nr+vec3(clamp(vec2(dFdx(relieve7),dFdy(relieve7)),vec2(-.14),vec2(.14))*.39,0.));
		ROUGHNESS=clamp(ROUGHNESS-.13*humedad7-.04*seco2*pincel2.r,0.,1.);
	}
	NORMAL_MAP = nr * 0.5 + 0.5;""")
	var s:=Shader.new()
	s.code=src
	return s
