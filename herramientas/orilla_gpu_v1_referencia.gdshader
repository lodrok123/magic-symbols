
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://presentacion/elementos/agua_declaraciones.gdshaderinc"
// REFERENCIA DE MEDIDA (no se usa en el juego): el shader de la primera entrega de la orilla por shader (3/12/2026), con el campo solo en los vértices, núcleo 1,21 y peso smoothstep.
// La herramienta captura_orilla_gpu.gd lo intercambia por el actual (argumento `abba`) para medir el coste de GPU antes y después de la segunda tanda.
uniform sampler2D cerrado_mapa : filter_nearest, hint_default_black, repeat_disable;
uniform float orilla_p0 = 0.02;
uniform float orilla_p1 = 0.08;
uniform float perfil_neg = 6.0;
const float ORILLA_UMBRAL = 0.45;
const float ORILLA_RADIO2 = 1.21;
const float PERFIL_ANCHO = 0.42;
bool es_cerrado(ivec2 c) { return texelFetch(cerrado_mapa, c, 0).r > 0.001; }
vec3 campo_orilla(vec2 p) {
	float l = lado_trocito;
	ivec2 s = textureSize(datos_a, 0);
	vec2 q = p / l - vec2(0.5);
	ivec2 centro = ivec2(floor(q));
	float suma = 0.0;
	vec2 grad = vec2(0.0);
	for (int dy = -1; dy <= 2; dy++) {
		for (int dx = -1; dx <= 2; dx++) {
			ivec2 c = centro + ivec2(dx, dy);
			if (c.x < 0 || c.y < 0 || c.x >= s.x || c.y >= s.y) { continue; }
			if (es_cerrado(c)) { continue; }
			float w = smoothstep(orilla_p0, orilla_p1, dato(c).g);
			if (w <= 0.0) { continue; }
			vec2 d = q - vec2(c);
			float peso = max(0.0, 1.0 - dot(d, d) / ORILLA_RADIO2);
			suma += w * peso * peso * peso;
			grad += w * d * (-6.0 * peso * peso / (ORILLA_RADIO2 * l));
		}
	}
	float valor = suma - ORILLA_UMBRAL;
	vec2 cel = p / l;
	ivec2 celda = ivec2(floor(cel));
	for (int dy = -1; dy <= 1; dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			ivec2 c = celda + ivec2(dx, dy);
			if (c.x < 0 || c.y < 0 || c.x >= s.x || c.y >= s.y) { continue; }
			if (!es_cerrado(c)) { continue; }
			vec2 dif = cel - vec2(c) - vec2(0.5);
			vec2 dist = abs(dif) - vec2(0.5);
			float recorte = max(dist.x, dist.y) * 3.0;
			if (recorte < valor) {
				valor = recorte;
				grad = dist.x > dist.y ? vec2(sign(dif.x), 0.0) * 3.0 / l : vec2(0.0, sign(dif.y)) * 3.0 / l;
			}
		}
	}
	if (cel.x < valor) { valor = cel.x; grad = vec2(1.0, 0.0) / l; }
	if (cel.y < valor) { valor = cel.y; grad = vec2(0.0, 1.0) / l; }
	if (float(s.x) - cel.x < valor) { valor = float(s.x) - cel.x; grad = vec2(-1.0, 0.0) / l; }
	if (float(s.y) - cel.y < valor) { valor = float(s.y) - cel.y; grad = vec2(0.0, -1.0) / l; }
	return vec3(valor, grad);
}
void vertex() {
	float l = lado_trocito;
	vec2 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 campo = campo_orilla(wp);
	vec2 g = campo.yz;
	float glen = max(length(g), 0.0001);
	float t = campo.x / glen / (l * PERFIL_ANCHO);
	float tc = clamp(t, 0.0, 1.0);
	float altura_p = sqrt(max(0.0, tc * (2.0 - tc)));
	float perfil = t >= 0.0 ? altura_p : t * perfil_neg;
	float derivada = tc < 1.0 ? min(8.0, (1.0 - tc) / max(0.05, altura_p) / (l * PERFIL_ANCHO)) : 0.0;
	vec2 pend_p = (g / glen) * derivada;
	NORMAL = normalize(vec3(-pend_p.x, 1.0, -pend_p.y));
	vec2 q = wp / l - 0.5;
	ivec2 i = ivec2(floor(q));
	vec2 f = fract(q);
	Troc a = troc(i); Troc b = troc(i + ivec2(1, 0));
	Troc c = troc(i + ivec2(0, 1)); Troc d = troc(i + ivec2(1, 1));
	vec4 pesos = vec4((1.0-f.x)*(1.0-f.y),f.x*(1.0-f.y),(1.0-f.x)*f.y,f.x*f.y);
	vec4 bilineal = pesos;
	pesos *= vec4(a.mojado,b.mojado,c.mojado,d.mojado);
	float suma = dot(pesos, vec4(1.0));
	if (suma < 0.00001) { pesos = bilineal; suma = 1.0; }
	pesos /= suma;
	float altura = dot(pesos,vec4(a.y,b.y,c.y,d.y));
	float prof = dot(pesos,vec4(a.prof,b.prof,c.prof,d.prof));
	float prof_p = max(prof, 0.0);
	float perfil_c = max(perfil, 0.0);
	float hielo = dot(pesos,vec4(a.hielo,b.hielo,c.hielo,d.hielo));
	float orilla = dot(pesos,vec4(a.orilla,b.orilla,c.orilla,d.orilla));
	float ola = (0.55*sin(TIME*1.698+dot(wp,vec2(1.3,0.9)))+0.45*sin(TIME*2.732+dot(wp,vec2(-0.7,1.6))))*orilla*(1.0-hielo)*perfil_c;
	VERTEX.y = altura - prof_p*(1.0-perfil_c) + orilla_mov*ola;
	v_prof = perfil >= 0.0 ? max(0.001, prof_p*perfil) : max(prof_p, minima)*perfil;
	v_corr = a.corr*pesos.x+b.corr*pesos.y+c.corr*pesos.z+d.corr*pesos.w;
	v_caida = a.caida*pesos.x+b.caida*pesos.y+c.caida*pesos.z+d.caida*pesos.w;
	v_grad = vec2((b.y+d.y)-(a.y+c.y),(c.y+d.y)-(a.y+b.y))/(2.0*lado_trocito);
	v_grad += -NORMAL.xz / max(NORMAL.y,0.05) * prof_p;
	v_pend = dot(pesos,vec4(a.pend,b.pend,c.pend,d.pend));
	v_oleaje = ola;
	v_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
#include "res://presentacion/elementos/agua_fragmento.gdshaderinc"