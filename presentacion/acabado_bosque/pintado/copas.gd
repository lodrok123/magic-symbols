extends RefCounted

var bases: Dictionary={}

const HEAD="""
uniform sampler2D rebote7:filter_linear,repeat_disable;
uniform bool luz_copa=false;
const int etapa8=3;
uniform float ancho8;
uniform sampler2D trazo8:repeat_enable,filter_linear_mipmap;
uniform sampler2D sitio8:repeat_disable,filter_linear;
varying float sem8;
varying vec3 mundo8;
"""
const VERT="""
	vec3 raiz8=MODEL_MATRIX[3].xyz;
	sem8=fract(sin(dot(floor(raiz8.xz*4.),vec2(7.7,18.3)))*1452.36);
	mundo8=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(etapa8>=1){
		vec3 rel8=mundo8-raiz8;
		float h8=smoothstep(.35,2.4,mundo8.y-1.035);
		float t8=sem8*6.28;
		float r8=.13*sin(t8)+.065*sin(3.2*rel8.y+t8+rel8.x*1.6);
		vec3 off8=vec3(rel8.x*r8+.18*cos(t8),(.24*cos(t8)+.085*sin(rel8.x*3.+t8)+.085*sin(rel8.z*2.7)),rel8.z*(.11*cos(t8)-r8*.45)+.11*sin(t8));
		VERTEX+=inverse(mat3(MODEL_MATRIX))*off8*h8;
	}
"""
const PIGMENT="""
	if(luz_copa){
		vec3 poshoja7=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		vec4 ambientehoja7=texture(rebote7,poshoja7.xz/ancho8);
		vec3 nh7=mat3(INV_VIEW_MATRIX)*NORMAL;
		float contra7=max(0.,dot(nh7,normalize(vec3(-.6,.38,.53))));
		vec3 pigmento7=a.rgb*mix(vec3(.74,.87,1.08),vec3(1.09,1.04,.84),clamp(.27+.39*nh7.y+.4*ambientehoja7.a,0.,1.));
		pigmento7+=ambientehoja7.rgb*.046+vec3(.078,.073,.013)*contra7*contra7;
		pigmento7*=mix(vec3(.82,.93,1.12),vec3(1.12,1.05,.82),ambientehoja7.a);
		a.rgb=mix(a.rgb,pigmento7,follaje4);
	}

	if(etapa8>=2){
		vec2 xy8=mundo8.xz+vec2(.34,-.68)*mundo8.y;
		vec4 loc8=texture(sitio8,mundo8.xz/ancho8);
		vec4 tinta8=texture(trazo8,xy8*vec2(.119,.177));
		vec4 hoja8=texture(trazo8,xy8*vec2(.42,.64)+.08*tinta8.r);
		float zona8=.5+.24*sin(mundo8.x*.396+mundo8.z*.31)+.17*cos(mundo8.z*.68-mundo8.x*.31)+.24*(sem8-.5)-.28*loc8.b;
		float claro8=smoothstep(.25,.78,zona8);
		float luz8=smoothstep(.27,.75,tinta8.r*.65+.26*hoja8.r+.26*hoja8.g);
		float alto8=smoothstep(.68,4.35,mundo8.y);
		vec3 azul8=vec3(.46,.79,1.14);
		vec3 lima8=vec3(1.63,1.22,.63);
		vec3 tintaBase8=mix(azul8,lima8,claro8);
		vec3 verde8=a.rgb*tintaBase8*(.76+.32*alto8+.34*luz8);
		verde8+=mix(vec3(.006,.026,.031),vec3(.066,.06,.008),claro8)*(.36+.77*luz8);
		if(etapa8>=3){
			float faceta8=smoothstep(.38,.57,.53*tinta8.r+.31*hoja8.r+.32*hoja8.g);
			float borde8=smoothstep(.45,.69,hoja8.r+.16*hoja8.g);
			float brote8=faceta8*(.24+.76*borde8)*(.45+.55*alto8);
			verde8*=.86+.25*faceta8;
			verde8+=mix(vec3(.022,.072,.051),vec3(.167,.136,.021),claro8)*brote8;
			verde8=mix(verde8,vec3(.355,.235,.034),smoothstep(.76,.94,zona8)*brote8*.62);
		}
		a.rgb=mix(a.rgb,verde8,clamp(follaje4*1.34,0.,1.));
	}
"""

func setup(scene,paint,tex,fields):
	var targets:Array=paint.cuarta.keys()
	for m in paint.hojas.detalle.nuevos:
		if not targets.has(m):targets.append(m)
	for m in targets:
		if not m is ShaderMaterial or m.shader==null:continue
		var old:Shader=m.shader
		var src:=old.code

		if not src.contains("float follaje4 ="):continue
		if not bases.has(old):
			var sh:=Shader.new()
			src=src.replace("shader_type spatial;","shader_type spatial;"+HEAD)
			var cut:=src.find("{",src.find("void vertex("))
			if cut<=0:continue
			src=src.insert(cut+1,VERT)
			src=src.replace("ALBEDO = a.rgb;",PIGMENT+"ALBEDO = a.rgb;")
			sh.code=src
			bases[old]=sh
		m.shader=bases[old]
		m.set_shader_parameter("rebote7",fields.luz7)
		m.set_shader_parameter("luz_copa",paint.cuarta.has(m))
		m.set_shader_parameter("trazo8",tex)
		m.set_shader_parameter("sitio8",fields.prox7)
		m.set_shader_parameter("ancho8",scene._lado*scene.S)
