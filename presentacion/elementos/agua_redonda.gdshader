
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://presentacion/elementos/agua_declaraciones.gdshaderinc"

void vertex() {
	ivec2 s = textureSize(datos_a, 0);
	vec2 q = UV * vec2(s) - 0.5;
	ivec2 i = ivec2(floor(q));
	vec2 f = fract(q);
	Troc a = troc(i); Troc b = troc(i + ivec2(1, 0));
	Troc c = troc(i + ivec2(0, 1)); Troc d = troc(i + ivec2(1, 1));
	vec4 pesos = vec4((1.0-f.x)*(1.0-f.y),f.x*(1.0-f.y),(1.0-f.x)*f.y,f.x*f.y);
	pesos *= vec4(a.mojado,b.mojado,c.mojado,d.mojado);
	float suma = dot(pesos, vec4(1.0));
	pesos /= max(suma, 0.00001);
	float altura = dot(pesos,vec4(a.y,b.y,c.y,d.y));
	float prof = dot(pesos,vec4(a.prof,b.prof,c.prof,d.prof));
	float perfil = clamp(UV2.x, 0.0, 1.0);
	float hielo = dot(pesos,vec4(a.hielo,b.hielo,c.hielo,d.hielo));
	float orilla = dot(pesos,vec4(a.orilla,b.orilla,c.orilla,d.orilla));
	vec2 wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
	float ola = (0.55*sin(TIME*1.698+dot(wp,vec2(1.3,0.9)))+0.45*sin(TIME*2.732+dot(wp,vec2(-0.7,1.6))))*orilla*(1.0-hielo)*perfil;
	VERTEX.y = altura - prof*(1.0-perfil) + orilla_mov*ola;
	v_prof = max(0.001, prof*perfil);
	v_corr = a.corr*pesos.x+b.corr*pesos.y+c.corr*pesos.z+d.corr*pesos.w;
	v_caida = a.caida*pesos.x+b.caida*pesos.y+c.caida*pesos.z+d.caida*pesos.w;
	v_grad = vec2((b.y+d.y)-(a.y+c.y),(c.y+d.y)-(a.y+b.y))/(2.0*lado_trocito);
	v_grad += -NORMAL.xz / max(NORMAL.y,0.05) * prof;
	v_pend = dot(pesos,vec4(a.pend,b.pend,c.pend,d.pend));
	v_oleaje = ola;
	v_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

#include "res://presentacion/elementos/agua_fragmento.gdshaderinc"
