shader_type spatial;
render_mode ambient_light_disabled;
// PILOTO V3 · suelo del fondo escénico (fuera del mapa): manto de bosque oscuro que se funde con la bruma.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 color_sol : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 color_cielo : source_color = vec3(0.34, 0.46, 0.62);
uniform vec3 color_bruma : source_color = vec3(0.86, 0.66, 0.42);
uniform float bruma_desde = 26.0;
uniform float bruma_hasta = 80.0;
uniform float bruma_max = 0.6;
varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = texture(ruido, mundo.xz * 0.05).rgb;
	vec3 f = texture(ruido, mundo.xz * 0.6).rgb;
	vec3 col = mix(vec3(0.060, 0.095, 0.040), vec3(0.16, 0.22, 0.07), n.r * 0.7 + f.g * 0.3);
	col = mix(col, vec3(0.12, 0.085, 0.045), smoothstep(0.55, 0.8, n.g) * 0.6);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float d = length(VERTEX);
	float bruma = smoothstep(bruma_desde, bruma_hasta, d) * bruma_max;
	ALBEDO = mix(ALBEDO, vec3(0.0), bruma);
	EMISSION = mix(col * color_cielo * 0.8, color_bruma, bruma);
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += smoothstep(0.0, 0.7, dot(NORMAL, LIGHT)) * ATTENUATION * color_sol * 1.2;
	}
}
