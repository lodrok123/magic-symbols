shader_type spatial;
render_mode cull_disabled;
uniform sampler2D textura_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D textura_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool tiene_normal = false;
uniform float rugosidad = 0.3;
uniform int luz_tipo = 1;
uniform bool esporas_blancas = false;
uniform vec4 centros[8];
varying vec3 punto_modelo;

void vertex(){punto_modelo=VERTEX;}

void fragment() {
	vec3 t = texture(textura_color, UV).rgb;
	if(esporas_blancas){
		float oliva=smoothstep(0.28,0.45,(t.g-t.b)/max(t.g,0.001))*(1.0-smoothstep(1.2,1.35,t.r/max(t.g,0.001)));
		t=mix(t,vec3(0.83,0.79,0.64),oliva);
	}
	float anillos=0.0;
	if(luz_tipo==2){
		float distancia=1e8;
		vec4 centro=vec4(0.0);
		for(int i=0;i<8;i++){
			float d=length(punto_modelo-centros[i].xyz);
			if(centros[i].w>0.0 && d<distancia){distancia=d;centro=centros[i];}
		}
		if(centro.w>0.0){
			float r=length(punto_modelo.xz-centro.xz)/centro.w;
			float trazo=min(abs(r-0.42),abs(r-0.73));
			float copa=smoothstep(0.09,0.22,t.b-min(t.r,t.g));
			anillos=(1.0-smoothstep(0.035,0.075,trazo))*copa;
			t=mix(t,vec3(0.38,0.025,0.7),copa);
			t=mix(t,vec3(0.06,0.72,0.92),anillos);
		}
	}
	ALBEDO = t;
	ROUGHNESS = rugosidad;
	METALLIC = 0.0;
	SPECULAR = 0.65;
	if(tiene_normal){NORMAL_MAP = texture(textura_normal,UV).rgb; NORMAL_MAP_DEPTH = 0.4;}
	float mascara = luz_tipo == 1
		? smoothstep(0.20,0.35,t.g-t.b)*smoothstep(0.8,1.0,t.r)
		: (luz_tipo==2 ? anillos : 0.0);
	EMISSION = (luz_tipo == 1 ? vec3(1.0,0.65,0.22) : vec3(0.08,0.7,1.0)) * mascara * 0.6;
}
