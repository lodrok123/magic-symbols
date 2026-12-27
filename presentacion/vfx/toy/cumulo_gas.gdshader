shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// CÚMULO DE HUMO (27/12/2026, lámina del druida, viñeta 3): un solo cartel con muchos bultos dibujados dentro. Cada bulto tiene el núcleo denso y se DISUELVE hacia el borde con un ruido animado
// (erosión por alfa): sin contorno duro ni rizos dibujados. Luz lima arriba y sombra oliva abajo en degradado suave. La opacidad es una sola (alfa): donde se juntan no se acumula.
uniform vec3 bultos[48];          // centro (x, y) y radio, en unidades del cartel (origen en el centro, y hacia arriba)
uniform int n = 0;
uniform vec2 medio = vec2(1.0, 1.0);        // media anchura y media altura del cartel
uniform vec3 color_luz : source_color = vec3(0.82, 0.93, 0.16);
uniform vec3 color_medio : source_color = vec3(0.47, 0.64, 0.05);
uniform vec3 color_sombra : source_color = vec3(0.19, 0.27, 0.03);
uniform float alfa = 1.0;
uniform float abre = 1.0;          // escala de los bultos desde la base
uniform float difuso = 0.09;       // anchura del borde blando
uniform float sube = 0.0;
uniform float tiempo = 0.0;

varying vec3 mundo;

float hash(vec2 p) {
	// sin trigonometría: con sin() y argumentos grandes la GPU dejaba escalones cuadrados
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	// cartel que mira a la cámara
	mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = mv;
	mundo = (INV_VIEW_MATRIX * mv * vec4(VERTEX, 1.0)).xyz;
}

float humo(vec2 p) {
	return ruido(p) * 0.66 + ruido(p * 2.13 + 5.0) * 0.26 + ruido(p * 4.31 + 11.0) * 0.08;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0 * medio;
	float radio = medio.x / 1.45;
	vec2 pr = p / radio;                                   // en radios del impacto: el grano del humo no depende del tamaño
	vec2 torcido = p + (vec2(humo(pr * 3.0 + vec2(0.0, -tiempo * 0.8)), humo(pr * 3.0 + vec2(7.0, -tiempo * 0.8))) - 0.5) * 0.20 * radio;
	float roe = (humo(pr * 4.2 + vec2(tiempo * 0.35, -tiempo * 1.1)) - 0.5) * 1.05;      // lo que el ruido se come del borde
	vec3 col = color_medio;
	float cubre = 0.0;
	vec2 base = vec2(0.0, -medio.y);
	for (int i = 0; i < n; i++) {
		vec2 c = base + (bultos[i].xy - base) * abre + vec2(0.0, sube);
		float r = bultos[i].z * abre;
		vec2 q = (torcido - c) / r;
		// las masas grandes, redondas (casi sin roer y de canto blando); las pequeñas del contorno, deshilachadas
		float grande = smoothstep(0.14, 0.23, bultos[i].z / radio);
		float d = length(q) + roe * mix(1.0, 0.32, grande);
		float a = 1.0 - smoothstep(mix(0.50, 0.80, grande) - difuso / r * 0.3, mix(1.18, 1.08, grande), d);
		if (a <= 0.0) {
			continue;
		}
		// volumen de bola: la normal de una esfera contra una luz de arriba a la izquierda
		vec2 e = q;
		float hondo = sqrt(max(1.0 - dot(e, e), 0.0));
		float arriba = dot(vec3(e, hondo), vec3(-0.28, 0.80, 0.53)) * 0.72 + 0.20;
		arriba = clamp(arriba + (humo(pr * 6.0 + vec2(5.0, -tiempo * 0.9)) - 0.5) * 0.30, 0.0, 1.0);      // grumos dentro de la masa
		vec3 tono = mix(color_sombra, color_medio, smoothstep(0.05, 0.55, arriba));
		tono = mix(tono, color_luz, smoothstep(0.52, 0.98, arriba));
		col = mix(col, tono, a * mix(0.6, 1.0, grande));       // la masa de delante tapa a la de detrás: cada una se lee como una bola
		cubre = cubre + a * (1.0 - cubre);
	}
	// un degradado de toda la masa (más clara arriba) y hebras claras por dentro
	float alt = clamp((p.y + medio.y) / radio / 1.3, 0.0, 1.0);
	col *= mix(0.86, 1.08, alt);
	col = mix(col, color_luz, smoothstep(0.60, 0.82, humo(pr * 3.0 + vec2(3.0, -tiempo * 0.9))) * 0.12);
	float velo = 0.92 + 0.14 * humo(pr * 4.0 + vec2(-tiempo * 0.4, -tiempo * 0.6));
	// el pie de la nube se deshace antes de tocar el suelo (sin corte recto)
	float al = clamp(smoothstep(0.0, 0.95, cubre) * velo, 0.0, 1.0) * alfa * smoothstep(0.0, 0.22, mundo.y + (ruido(p * 5.0 + 3.0) - 0.5) * 0.18);
	if (al <= 0.01) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(al, 0.0, 1.0);
}
