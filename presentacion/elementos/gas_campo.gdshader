shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled;
uniform sampler3D densidad : filter_linear, repeat_disable;
uniform vec4 color_gas : source_color = vec4(0.73, 0.85, 0.9, 1);
uniform float mezcla = 1.0;
uniform float extincion = 6.0;
uniform float reloj = 0.0;
uniform int muestras = 16;
uniform bool ortografica = true;
uniform bool depurar_densidad = false;
uniform float borde_fundido = 0.0;   // 28/12/2026: fracción del lado de la caja en la que el gas se funde a nada hacia los costados y el techo (0 = como antes)
#include "res://presentacion/elementos/contacto.gdshaderinc"
varying vec3 local;

void vertex() { local = VERTEX; }

float hash_nube(vec3 p) {
	p=fract(p*vec3(0.1031,0.1030,0.0973));
	p+=dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}

float ruido_nube(vec3 p) {
	vec3 c=floor(p);vec3 f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash_nube(c),hash_nube(c+vec3(1,0,0)),f.x),mix(hash_nube(c+vec3(0,1,0)),hash_nube(c+vec3(1,1,0)),f.x),f.y),mix(mix(hash_nube(c+vec3(0,0,1)),hash_nube(c+vec3(1,0,1)),f.x),mix(hash_nube(c+vec3(0,1,1)),hash_nube(c+vec3(1,1,1)),f.x),f.y),f.z);
}

void fragment() {
	mat4 inversa_modelo = inverse(MODEL_MATRIX);
	vec3 camara = (inversa_modelo * vec4(INV_VIEW_MATRIX[3].xyz, 1)).xyz;
	vec3 rayo = normalize(local - camara);
	vec3 origen_rayo = camara;
	if (ortografica) {
		rayo = normalize((inversa_modelo * vec4(-INV_VIEW_MATRIX[2].xyz, 0)).xyz);
		origen_rayo = local - rayo * 4.0;
	}
	vec3 seguro = mix(vec3(0.00001), rayo, greaterThan(abs(rayo), vec3(0.00001)));
	vec3 t0 = (vec3(-0.5) - origen_rayo) / seguro;
	vec3 t1 = (vec3(0.5) - origen_rayo) / seguro;
	vec3 t_cerca = min(t0,t1); vec3 t_lejos = max(t0,t1);
	float comienzo = max(0.0, max(t_cerca.x,max(t_cerca.y,t_cerca.z)));
	float fin = min(t_lejos.x,min(t_lejos.y,t_lejos.z));
	float profundidad_bruta = textureLod(escena_profundidad, SCREEN_UV, 0).r;
	vec3 ndc = vec3(SCREEN_UV*2.0-1.0,profundidad_bruta);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = profundidad_bruta*2.0-1.0;
#endif
	vec4 fondo = INV_PROJECTION_MATRIX * vec4(ndc,1);
	float distancia_fondo = -fondo.z/fondo.w;
	float paso = max(0.0,fin-comienzo)/float(muestras);
	float paso_mundo = length((MODEL_MATRIX*vec4(rayo*paso,0)).xyz);
	float alfa = 0.0;
	vec3 color = vec3(0);
	for (int i=0;i<32;i++) {
		if (i>=muestras) { break; }
		vec3 p = origen_rayo+rayo*(comienzo+(float(i)+0.5)*paso);
		vec3 mundo = (MODEL_MATRIX*vec4(p,1)).xyz;
		float distancia = -(VIEW_MATRIX*vec4(mundo,1)).z;
		if (distancia>distancia_fondo) { break; }
		vec2 d = textureLod(densidad,p+vec3(0.5),0).rg;
		float cantidad = mix(d.r,d.g,mezcla);
		// El ruido nunca desplaza el límite del campo ni puede borrar gas.
		float detalle = mix(0.35,1.35,smoothstep(0.18,0.85,ruido_nube(mundo*2.5+vec3(-0.3,0.5,-0.1)*reloj)));
		if (borde_fundido > 0.0) {
			// El gas se amontona contra las paredes de su caja y enseñaba el canto recto: un rectángulo gris. Redondo en planta y suave arriba; el suelo no se toca.
			float lado = 1.0-smoothstep(0.5-borde_fundido,0.5,length(p.xz));
			cantidad *= lado*(1.0-smoothstep(0.5-borde_fundido,0.5,p.y));
		}
		float opacidad = 1.0-exp(-extincion*cantidad*detalle*paso_mundo);
		float arriba = textureLod(densidad,p+vec3(0.5)+vec3(0,0.07,0),0).g;
		vec3 tono = color_gas.rgb*mix(0.65,1.0,1.0-smoothstep(0.0,0.45,arriba));
		if (depurar_densidad) { tono = vec3(cantidad,1.0-cantidad,0.2); }
		color += (1.0-alfa)*tono*opacidad;
		alfa += (1.0-alfa)*opacidad;
		if (alfa>0.97) { break; }
	}
	ALBEDO = color/max(alfa,0.0001);
	ALPHA = min(alfa,0.97);
}
