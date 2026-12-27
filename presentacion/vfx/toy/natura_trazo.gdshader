shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

// TRAZO A PINCEL DEL SELLO: línea de luz clara con grosor vivo (UV2.x), canto con pelo de pincel y halo contenido. UV.x = largo en u · UV.y = -1..1 a través (el halo llega a ±1).
// UV2.y = 1: trozo ya recortado por la malla (los fragmentos del sello roto), se pinta liso.
uniform vec3 c_crema : source_color;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.2));          // los colores de vértice llegan en sRGB
	float al = COLOR.a;
	if (UV2.y < 0.5) {
		float pelo = ruido(vec2(UV.x * 26.0, UV.y * 2.2)) * 0.6 + ruido(vec2(UV.x * 70.0, UV.y * 6.0)) * 0.4;
		float medio = UV2.x * (0.34 + 0.16 * (pelo - 0.5));
		float d = abs(UV.y);
		float linea = 1.0 - smoothstep(medio - 0.07, medio + 0.05, d);
		// pinceladas secas que asoman fuera del canto
		float seco = (1.0 - smoothstep(medio + 0.04, medio + 0.22, d)) * smoothstep(0.55, 0.80, ruido(vec2(UV.x * 17.0, UV.y * 11.0))) * 0.55;
		float halo = pow(clamp(1.0 - d, 0.0, 1.0), 2.2) * 0.34 * clamp(UV2.x, 0.0, 1.0);
		float alma = 1.0 - smoothstep(0.0, medio * 0.75, d);
		col = mix(col, c_crema, alma * 0.62);
		al *= clamp(max(max(linea, seco), halo), 0.0, 1.0);
	}
	ALBEDO = col;
	ALPHA = clamp(al, 0.0, 1.0);
}
