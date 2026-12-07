shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 color_cielo : source_color = vec3(0.40, 0.50, 0.86);
uniform vec3 color_bruma : source_color = vec3(0.42, 0.56, 0.66);
uniform vec3 sombra : source_color = vec3(0.09, 0.20, 0.13);
uniform vec3 medio : source_color = vec3(0.28, 0.43, 0.20);
uniform vec3 luz : source_color = vec3(0.56, 0.66, 0.32);
global uniform vec4 oc_jugador;
varying vec3 mundo;
varying vec3 n_mundo;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 0.9 + w.x * 0.6 + w.z * 0.3) * 0.012 * COLOR.g;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	// Las hojas de doble cara conservan la normal modelada: la cara trasera no invierte la luz de cielo.
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
	float n = texture(ruido, mundo.xz * 0.16).r;
	float altura = COLOR.g;
	vec3 col = mix(sombra, medio, smoothstep(0.05, 0.65, altura));
	col = mix(col, luz, smoothstep(0.50, 1.0, altura) * 0.6);
	col *= 0.88 + COLOR.r * 0.18 + (n - 0.5) * 0.12;
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	vec3 ambiente = col * (color_cielo * mix(0.48, 0.82, altura) + vec3(0.12, 0.15, 0.09));
	float bruma = smoothstep(20.0, 85.0, length(VERTEX)) * 0.42;
	ALBEDO *= 1.0 - bruma;
	EMISSION = mix(ambiente, color_bruma, bruma);
	// Solo se disuelve lo que tapa el pecho. Sin desaparición general por cercanía a cámara.
	if (oc_jugador.w > 0.0 && mundo.y > oc_jugador.y + 0.95 && !IN_SHADOW_PASS) {
		vec3 pv = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
		vec2 f = VERTEX.xy;
		if (PROJECTION_MATRIX[3][3] < 0.5) { f *= pv.z / min(VERTEX.z, -0.001); }
		if (-VERTEX.z < -pv.z - 0.35) {
			float trama = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			if (trama > smoothstep(0.55, 1.15, length(f - pv.xy))) { discard; }
		}
	}
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float difusa = LIGHT_IS_DIRECTIONAL ? smoothstep(-0.15, 0.8, nl) : max(nl * 0.6 + 0.4, 0.0);
	DIFFUSE_LIGHT += difusa * ATTENUATION * LIGHT_COLOR / PI;
}
