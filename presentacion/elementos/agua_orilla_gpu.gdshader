
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://presentacion/elementos/agua_declaraciones.gdshaderinc"
// 3/12/2026 · ORILLA POR SHADER. La malla es una rejilla regular fija por región (sin recortar, creada una sola vez). El contorno se calcula aquí: el campo de cobertura
// (núcleo cúbico sobre los trocitos con agua, recorte contra los trocitos cerrados y los límites del mapa) con el peso de cada trocito CONTINUO en su profundidad y la
// profundidad ya interpolada entre `datos_a` y `datos_b` por `mezcla`. Así el contorno se mueve sin saltos de un trocito entre dos lecturas de la simulación.
// 4/12/2026 · SEGUNDA TANDA. (1) El campo se evalúa POR FRAGMENTO en la banda del borde (agua_fragmento_orilla.gdshaderinc, copia del include con ese bloque): el corte, el perfil
// y su normal ya no salen de la interpolación lineal entre vértices (dientes). (2) Núcleo más ancho y suave (`orilla_radio2`, `orilla_umbral` calibrado para que un frente recto
// quede en el borde de la celda) y peso lineal en la profundidad: contorno redondo, sin cruces ni saltos al unirse un trocito. El modo CPU (orilla_dinamica.gd) conserva sus constantes.
uniform sampler2D cerrado_mapa : filter_nearest, hint_default_black, repeat_disable;   // R8: > 0 = trocito cerrado (pared o tierra); lo sube GDScript solo cuando cambia
uniform float orilla_p0 = 0.02;          // profundidad (u) a la que un trocito empieza a contar en el campo…
uniform float orilla_p1 = 0.08;          // …y a la que cuenta entero (peso 1)
uniform float orilla_peso_suave = 0.0;   // 0 = el peso sube lineal entre p0 y p1; 1 = smoothstep (1,5 veces más brusco en el centro del tramo)
uniform float orilla_radio2 = 2.4;       // radio² del núcleo, en trocitos² (el modo CPU usa 1,21). Hasta 4,0: la ventana de 4×4 trocitos lo cubre entero
uniform float orilla_umbral = 0.9392;    // valor del campo en el contorno; con un frente recto de trocitos mojados deja el borde a media celda del último centro (calibrado para radio2 = 2,4)
uniform float orilla_banda = 1.3;        // el campo se recalcula por fragmento mientras su valor (interpolado) sea menor que esto DENTRO del agua; más adentro el bisel ya vale 1 (el campo sube ~2,5 por u)
uniform float orilla_banda_fuera = 0.45; // y mientras sea mayor que −esto FUERA: debe cubrir el error de interpolar el campo en una celda de la rejilla (GDScript lo ajusta a la subdivisión; más fuera se descarta sin evaluar)

uniform float orilla_alzado = 0.012;     // la malla nunca baja de suelo + esto: el contorno visible lo corta el campo exacto (discard), no la intersección lineal de la rejilla con el suelo (eso daba dientes del tamaño de la celda)

const float PERFIL_ANCHO = 0.42;         // lado de trocito × esto = ancho del bisel del borde

varying vec2 v_xz;                       // posición (xz de la simulación) del fragmento
varying float v_c;                       // valor del campo en el vértice (< 0 fuera del agua), interpolado: decide si el fragmento está en la banda del borde
varying float v_pf;                      // profundidad del vértice (sin el perfil), para recalcular el perfil por fragmento
varying float v_alt;                     // altura de la superficie del vértice (sin el perfil)
varying vec2 v_grad0;                    // pendiente de la altura de los trocitos, sin el término del perfil

bool es_cerrado(ivec2 c) {
	return texelFetch(cerrado_mapa, c, 0).r > 0.001;
}

float peso_trocito(float prof) {
	float lineal = clamp((prof - orilla_p0) / max(orilla_p1 - orilla_p0, 0.0001), 0.0, 1.0);
	return mix(lineal, lineal * lineal * (3.0 - 2.0 * lineal), orilla_peso_suave);
}

// x = valor del campo (≥ 0 dentro del agua), yz = su gradiente por unidad de mundo. p en unidades de mundo.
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
			if (c.x < 0 || c.y < 0 || c.x >= s.x || c.y >= s.y) {
				continue;
			}
			if (es_cerrado(c)) {
				continue;
			}
			float w = peso_trocito(dato(c).g);
			if (w <= 0.0) {
				continue;
			}
			vec2 d = q - vec2(c);
			float peso = max(0.0, 1.0 - dot(d, d) / orilla_radio2);
			suma += w * peso * peso * peso;
			grad += w * d * (-6.0 * peso * peso / (orilla_radio2 * l));
		}
	}
	float valor = suma - orilla_umbral;
	// Recorte contra las cajas reales de los trocitos cerrados.
	vec2 cel = p / l;
	ivec2 celda = ivec2(floor(cel));
	for (int dy = -1; dy <= 1; dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			ivec2 c = celda + ivec2(dx, dy);
			if (c.x < 0 || c.y < 0 || c.x >= s.x || c.y >= s.y) {
				continue;
			}
			if (!es_cerrado(c)) {
				continue;
			}
			vec2 dif = cel - vec2(c) - vec2(0.5);
			vec2 dist = abs(dif) - vec2(0.5);
			float recorte = max(dist.x, dist.y) * 3.0;
			if (recorte < valor) {
				valor = recorte;
				grad = dist.x > dist.y ? vec2(sign(dif.x), 0.0) * 3.0 / l : vec2(0.0, sign(dif.y)) * 3.0 / l;
			}
		}
	}
	// Límites del mapa.
	if (cel.x < valor) {
		valor = cel.x;
		grad = vec2(1.0, 0.0) / l;
	}
	if (cel.y < valor) {
		valor = cel.y;
		grad = vec2(0.0, 1.0) / l;
	}
	if (float(s.x) - cel.x < valor) {
		valor = float(s.x) - cel.x;
		grad = vec2(-1.0, 0.0) / l;
	}
	if (float(s.y) - cel.y < valor) {
		valor = float(s.y) - cel.y;
		grad = vec2(0.0, -1.0) / l;
	}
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
	float perfil = sqrt(max(0.0, tc * (2.0 - tc)));
	float derivada = tc < 1.0 ? min(8.0, (1.0 - tc) / max(0.05, perfil) / (l * PERFIL_ANCHO)) : 0.0;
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
	if (suma < 0.00001) {
		pesos = bilineal;      // vértice fuera del agua con los cuatro trocitos secos: valores de los vecinos, sin NaN
		suma = 1.0;
	}
	pesos /= suma;
	float altura = dot(pesos,vec4(a.y,b.y,c.y,d.y));
	float prof = dot(pesos,vec4(a.prof,b.prof,c.prof,d.prof));
	float prof_p = max(prof, 0.0);
	float hielo = dot(pesos,vec4(a.hielo,b.hielo,c.hielo,d.hielo));
	float orilla = dot(pesos,vec4(a.orilla,b.orilla,c.orilla,d.orilla));
	float ola = (0.55*sin(TIME*1.698+dot(wp,vec2(1.3,0.9)))+0.45*sin(TIME*2.732+dot(wp,vec2(-0.7,1.6))))*orilla*(1.0-hielo)*perfil;
	float suelo_v = altura - prof_p + min(bajada_lamina, 0.5 * prof_p);      // la altura del suelo bajo el vértice (la lámina ya va bajada ajada_lamina en 	roc)
	VERTEX.y = max(altura - prof_p*(1.0-perfil), suelo_v + orilla_alzado) + orilla_mov*ola;
	v_prof = max(0.001, prof_p*perfil);
	v_corr = a.corr*pesos.x+b.corr*pesos.y+c.corr*pesos.z+d.corr*pesos.w;
	v_caida = a.caida*pesos.x+b.caida*pesos.y+c.caida*pesos.z+d.caida*pesos.w;
	v_grad0 = vec2((b.y+d.y)-(a.y+c.y),(c.y+d.y)-(a.y+b.y))/(2.0*lado_trocito);
	v_grad = v_grad0 - NORMAL.xz / max(NORMAL.y,0.05) * prof_p;
	v_pend = dot(pesos,vec4(a.pend,b.pend,c.pend,d.pend));
	v_oleaje = ola;
	v_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	v_xz = wp;
	v_c = campo.x;
	v_pf = prof_p;
	v_alt = altura;
}

#include "res://presentacion/elementos/agua_fragmento_orilla.gdshaderinc"
