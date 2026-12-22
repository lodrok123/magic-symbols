shader_type spatial;
render_mode ambient_light_disabled, fog_disabled, cull_disabled;
// ESTILO COMÚN · objetos. Todo lo que no es follaje, corteza ni piedra (flores, setas, madera trabajada, atrezo, metal) pasa por el mismo embudo:
// 1) la textura original se lee suavizada (sin grano fino ni detalle fotográfico), 2) su color se lleva al rango de la carta (tope de saturación,
// valor dentro de un intervalo, tinte de familia opcional), 3) responde a la luz como el resto del bosque: mate, sin brillo especular ni metal,
// con la sombra teñida por la luz de cielo y un rebote cálido. Así una pieza de cualquier pack se lee pintada por la misma mano.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform bool usa_textura = true;
uniform vec4 color_base : source_color = vec4(1.0);
uniform bool usa_color_vertice = false;
uniform float suaviza = 1.6;               // sesgo de mipmap: cuánto detalle fino se quita
uniform float sat_max = 0.62;
uniform float valor_min = 0.10;
uniform float valor_max = 0.80;
uniform vec3 tinte : source_color = vec3(1.0);
uniform float fuerza_tinte = 0.0;          // 0 = color original normalizado · 1 = solo el tinte de la familia (con el valor de la textura)
uniform float corte = 0.0;                 // recorte por alfa (0 = opaco)
uniform vec3 color_sol : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 color_cielo : source_color = vec3(0.40, 0.50, 0.86);
uniform vec3 color_bruma : source_color = vec3(0.42, 0.56, 0.66);
uniform float bruma_desde = 20.0;
uniform float bruma_hasta = 85.0;
uniform float bruma_max = 0.42;
varying vec3 n_mundo;

void vertex() {
	n_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec4 t = vec4(1.0);
	if (usa_textura) {
		t = texture(textura, UV, suaviza);
	}
	vec3 col = t.rgb * color_base.rgb;
	if (usa_color_vertice) {
		col *= COLOR.rgb;
	}
	float a = usa_textura ? texture(textura, UV).a * color_base.a : color_base.a;
	ALPHA = corte > 0.0 ? a : 1.0;
	ALPHA_SCISSOR_THRESHOLD = corte > 0.0 ? corte : 0.5;
	// Saturación con tope y valor dentro del intervalo de la carta.
	float mx = max(col.r, max(col.g, col.b));
	float mn = min(col.r, min(col.g, col.b));
	float sat = (mx - mn) / max(mx, 0.001);
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(lum), col, min(1.0, sat_max / max(sat, 0.001)));
	float v = max(col.r, max(col.g, col.b));
	col *= mix(valor_min, valor_max, smoothstep(0.02, 0.92, v)) / max(v, 0.001);
	col = mix(col, tinte * clamp(lum * 1.7 + 0.12, 0.0, 1.0), fuerza_tinte);
	vec3 n = FRONT_FACING ? n_mundo : -n_mundo;
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
	vec3 ambiente = col * mix(color_cielo * 0.60, color_cielo, n.y * 0.5 + 0.5) * 0.78;
	ambiente += col * vec3(0.26, 0.20, 0.13) * mix(1.0, 0.70, smoothstep(0.1, 0.9, n.y));
	float d = length(VERTEX);
	float bruma = smoothstep(bruma_desde, bruma_hasta, d) * bruma_max;
	ALBEDO = mix(ALBEDO, vec3(0.0), bruma);
	EMISSION = mix(ambiente, color_bruma, bruma);
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float directa = smoothstep(-0.10, 0.70, dot(NORMAL, LIGHT));
		DIFFUSE_LIGHT += directa * ATTENUATION * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT) * 0.6 + 0.4, 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
}