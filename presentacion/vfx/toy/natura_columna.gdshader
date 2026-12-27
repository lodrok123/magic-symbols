shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

// RAYAS DE LUZ DE LA CURA (lámina del chamán, viñeta 4): finas, casi verticales con un leve meneo, el pie ovalado fundido en el resplandor del suelo y la cima deshecha
// sin escalones. Menos blancas que las cruces, que mandan. Quad de 1×1 con el pie en el origen, vuelto hacia la cámara girando solo sobre la vertical.
// INSTANCE_CUSTOM: x fase · y brillo · z cuánto ha subido · w apagado.
uniform vec3 c_esmeralda : source_color;
uniform vec3 c_menta_sombra : source_color;
uniform vec3 c_menta : source_color;

varying vec4 dato;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	dato = INSTANCE_CUSTOM;
	float h = 1.0 - UV.y;
	float onda = sin(h * 5.0 - TIME * 3.5 + dato.x * 6.28) * 0.55 * h + sin(h * 11.0 - TIME * 5.0 + dato.x * 11.0) * 0.16 * h;
	vec3 esc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 pie = MODEL_MATRIX[3].xyz;
	vec3 lado = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 mundo = pie + lado * (VERTEX.x + onda) * esc.x + vec3(0.0, VERTEX.y * esc.y, 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = mundo;
}

void fragment() {
	float h = 1.0 - UV.y;
	float x = clamp(abs(UV.x - 0.5) * 2.0, 0.0, 1.0);
	// ruido muy estirado en vertical y sin umbral duro: la cima se rompe en hebras suaves, no en cuadritos
	float n = ruido(vec2(UV.x * 1.3 + dato.x * 17.0, h * 5.0 - TIME * 2.2)) * 0.65 + ruido(vec2(UV.x * 2.0 + dato.x * 31.0, h * 11.0 - TIME * 3.5)) * 0.35;
	float ancho = mix(1.0, 0.45, smoothstep(0.2, 1.0, h));
	float cuerpo = pow(clamp(1.0 - x / ancho, 0.0, 1.0), 1.3);
	float cima = 1.0 - smoothstep(0.42, 1.0, h);
	cima *= mix(1.0, smoothstep(0.20, 0.75, n) * 1.3, smoothstep(0.30, 0.80, h));
	float pie = smoothstep(0.02 + 0.12 * x * x, 0.20 + 0.10 * x * x, h);      // primer quinto fundido, con el canto en óvalo
	float sube = 1.0 - smoothstep(dato.z - 0.20, dato.z, h);
	vec3 col = mix(c_menta_sombra, c_esmeralda, smoothstep(0.25, 0.85, h));
	col = mix(col, c_menta, pow(cuerpo, 2.0) * (1.0 - smoothstep(0.2, 0.6, h)) * 0.8);
	ALBEDO = col;
	ALPHA = clamp(cuerpo * cima * pie * sube * dato.y * (1.0 - dato.w), 0.0, 1.0);
}
