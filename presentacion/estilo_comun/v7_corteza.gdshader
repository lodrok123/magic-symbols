shader_type spatial;
render_mode ambient_light_disabled, fog_disabled;
// PILOTO V7 (parte del de V4)
// PILOTO V4 · corteza y madera: pardo cálido al sol, sombra fría, musgo en el pie y en la cara de umbría.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform bool usa_normal = false;
uniform bool usa_textura = true;             // false: piezas propias, tono por COLOR.g y oclusión por COLOR.r
uniform vec3 tono_oscuro : source_color = vec3(0.20, 0.135, 0.09);
uniform vec3 tono_claro : source_color = vec3(0.50, 0.33, 0.19);
uniform vec3 tono_musgo : source_color = vec3(0.13, 0.22, 0.05);
uniform float musgo = 0.7;
uniform float suelo_y = 1.035;
uniform vec3 color_sol : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 color_cielo : source_color = vec3(0.34, 0.46, 0.62);
uniform vec3 color_bruma : source_color = vec3(0.86, 0.66, 0.42);
uniform float bruma_desde = 26.0;
uniform float bruma_hasta = 80.0;
uniform float bruma_max = 0.32;
varying vec3 mundo;
varying vec3 n_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float v = 0.3;
	float ao = 1.0;
	if (usa_textura) {
		vec3 t = texture(textura, UV).rgb;
		v = dot(t, vec3(0.3, 0.6, 0.1));
	} else {
		// 5/12 (playtest V8: «poco detalle»): vetas VERTICALES (antes el ruido iba estirado en horizontal y salían bandas) y con más contraste.
		float veta = texture(ruido, vec2((mundo.x + mundo.z) * 2.4, mundo.y * 0.45)).b;
		v = 0.16 + COLOR.g * 0.22 + (veta - 0.5) * 0.42;
		ao = mix(0.55, 1.0, COLOR.r);
	}
	vec3 col = mix(tono_oscuro, tono_claro, smoothstep(0.02, 0.60, v)) * ao;
	float n = texture(ruido, mundo.xz * 0.35 + mundo.y * 0.21).r;
	float n2 = texture(ruido, mundo.xz * 1.3 + mundo.y * 0.9).g;
	// Musgo: sube por el pie, más por la cara norte (umbría) y en lo que mira hacia arriba (ramas gruesas y raíces).
	float pie = 1.0 - smoothstep(0.2, 2.6, mundo.y - suelo_y + (n - 0.5) * 1.6);
	float umbria = smoothstep(-0.2, 0.8, -n_mundo.z) * (1.0 - smoothstep(1.5, 6.0, mundo.y - suelo_y));
	float arriba = smoothstep(0.45, 0.9, n_mundo.y);
	float cubre = clamp(max(pie * 0.9, max(umbria * 0.6, arriba * 0.8)) * musgo + (n2 - 0.5) * 0.5, 0.0, 1.0);
	cubre = smoothstep(0.35, 0.65, cubre);
	col = mix(col, tono_musgo * (0.75 + 0.5 * n2), cubre);
	// Contacto con el suelo: la base se oscurece (humedad y oclusión).
	col *= mix(0.68, 1.0, smoothstep(-0.1, 0.9, mundo.y - suelo_y));
	if (!IN_SHADOW_PASS && PROJECTION_MATRIX[3][3] < 0.5) {
		// Un tronco pegado a la cámara se deshace en vez de tapar media pantalla.
		// Trama fina de pantalla (ruido de gradiente entrelazado): se ve como una veladura, no como un recorte.
		float trama = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		ALPHA = step(trama, smoothstep(1.4, 4.2, -VERTEX.z));
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	if (usa_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 0.8;
	}
	float d = length(VERTEX);
	float bruma = smoothstep(bruma_desde, bruma_hasta, d) * bruma_max;
	vec3 ambiente = col * mix(color_cielo * 0.5, color_cielo, n_mundo.y * 0.5 + 0.5) * 0.55;
	ALBEDO = mix(ALBEDO, vec3(0.0), bruma);
	EMISSION = mix(ambiente, color_bruma, bruma);
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float directa = max(dot(NORMAL, LIGHT), 0.0);
		DIFFUSE_LIGHT += directa * ATTENUATION * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
