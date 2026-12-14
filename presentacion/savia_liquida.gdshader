shader_type spatial;
// 13/12/2026 (Pablo, revisión de reactivos, `tintero`: «Revisar el shader de la savia»). SAVIA CARMESÍ LÍQUIDA: la superficie del tintero (y los charcos de la
// raíz de Giamonios). Antes era un disco de un rojo plano con emisión, que se leía como plástico. Aquí:
//   · el color no es uno: se remueve despacio entre un carmesí hondo y uno vivo (ruido con el dominio deformado, como un líquido espeso que gira);
//   · hilos claros finos, la savia «viva», que cruzan la superficie y laten;
//   · borde oscuro donde toca la piedra (menisco) y un reflejo que se mueve con la ondulación de la normal;
//   · `lleno` 0..1 lo lleva de un poso oscuro y seco al líquido vivo, y `brillo` es la luz propia (lo que antes era la energía de emisión).
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 poso : source_color = vec4(0.06, 0.04, 0.04, 1.0);
uniform vec4 hondo : source_color = vec4(0.33, 0.012, 0.045, 1.0);
uniform vec4 vivo : source_color = vec4(0.80, 0.06, 0.11, 1.0);
uniform vec4 hilo : source_color = vec4(1.0, 0.42, 0.34, 1.0);
uniform float lleno : hint_range(0.0, 1.0) = 1.0;
uniform float brillo : hint_range(0.0, 3.0) = 0.0;
uniform float escala = 2.6;          // tamaño del dibujo (por unidad del mundo)
uniform float velocidad = 0.10;
uniform float radio = 0.5;           // radio del disco (u locales), para el menisco del borde; 0 = sin menisco

varying vec3 pos_mundo;
varying vec3 pos_local;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), u.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return v;
}

float campo(vec2 p, float t) {
	vec2 q = vec2(fbm(p + vec2(t, -t * 0.7)), fbm(p + vec2(5.2 - t * 0.8, 1.3 + t)));
	return fbm(p + 1.6 * q + vec2(-t * 0.5, t * 0.3));
}

void vertex() {
	pos_local = VERTEX;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * velocidad;
	vec2 p = pos_mundo.xz * escala;
	float n = campo(p, t);
	// Ondulación: la normal se inclina con la pendiente del campo (un reflejo que se mueve, no un plástico liso).
	float e = 0.06;
	float nx = campo(p + vec2(e, 0.0), t) - n;
	float nz = campo(p + vec2(0.0, e), t) - n;
	vec3 n_mundo = normalize(vec3(-nx * 5.0, 1.0, -nz * 5.0));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz, 0.75 * lleno));
	vec3 col = mix(hondo.rgb, vivo.rgb, smoothstep(0.30, 0.68, n));
	// Hilos claros: una banda estrecha del campo.
	float h = 1.0 - smoothstep(0.0, 0.035, abs(n - 0.56));
	float late = 0.65 + 0.35 * sin(TIME * 1.6 + n * 9.0);
	col = mix(col, hilo.rgb, h * 0.55 * late);
	// Menisco: se oscurece hacia el borde, donde toca la piedra.
	float borde = 0.0;
	if (radio > 0.0) {
		borde = smoothstep(radio * 0.80, radio, length(pos_local.xz));
	}
	col = mix(col, hondo.rgb * 0.6, borde * 0.8);
	ALBEDO = mix(poso.rgb, col, lleno);
	ROUGHNESS = mix(0.55, 0.07, lleno);
	SPECULAR = 0.65;
	METALLIC = 0.0;
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = (col * (0.45 + 0.9 * n) + hilo.rgb * h * late * 0.9) * brillo * (1.0 - borde * 0.6) + hilo.rgb * fres * 0.10 * lleno;
}
