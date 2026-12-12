shader_type spatial;
render_mode ambient_light_disabled, fog_disabled;
// PILOTO V7 · copas en volumen. Las mallas son bolas abolladas (herramientas/blender/piloto_v7_arboles.py); aquí se pintan en tres tonos
// de la carta de color, con racimos de hojas hechos de ruido (en el tono y en la normal) y un borde que recoge el sol a contraluz.
// COLOR.r = oclusión (lo que mira abajo y al tronco, oscuro) · COLOR.g = tono de cada bola.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tono_sombra : source_color = vec3(0.05, 0.15, 0.10);
uniform vec3 tono_medio : source_color = vec3(0.20, 0.38, 0.10);
uniform vec3 tono_luz : source_color = vec3(0.62, 0.68, 0.18);
uniform vec3 tono_otono : source_color = vec3(0.80, 0.42, 0.08);
uniform float otono = 0.0;                 // fracción de árboles que viran a ocre
uniform float racimo = 0.9;                // tamaño de los racimos de hojas (u de mundo)
uniform float abulta = 0.10;               // cuánto se hincha la silueta con el ruido (fracción del tamaño de la malla)
uniform float movimiento = 0.03;
uniform vec3 color_sol : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 color_cielo : source_color = vec3(0.40, 0.50, 0.86);
uniform vec3 color_bruma : source_color = vec3(0.42, 0.56, 0.66);
uniform float bruma_desde = 20.0;
uniform float bruma_hasta = 85.0;
uniform float bruma_max = 0.42;
global uniform vec4 oc_jugador;
varying vec3 mundo;
varying vec3 n_mundo;
varying float azar;

void vertex() {
	vec3 origen = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	azar = fract(sin(dot(origen.xz, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float escala = length(MODEL_MATRIX[0].xyz);
	float n = (textureLod(ruido, w.xz * 0.11 / racimo, 0.0).b + textureLod(ruido, w.xy * 0.11 / racimo + vec2(0.37, 0.61), 0.0).b) * 0.5;
	float fase = TIME * 0.8 + w.x * 0.3 + w.z * 0.23 + azar * 6.0;
	VERTEX += NORMAL * (n - 0.45) * abulta * 2.2 / max(escala, 0.001) * escala;
	VERTEX.x += (sin(fase) + sin(fase * 2.1 + 1.3) * 0.4) * movimiento * COLOR.b;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float trama = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float opacidad = 1.0;
	if (!IN_SHADOW_PASS) {
		if (oc_jugador.w > 0.0) {
			vec3 pv = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
			vec2 f = VERTEX.xy;
			if (PROJECTION_MATRIX[3][3] < 0.5) { f *= pv.z / min(VERTEX.z, -0.001); }
			if (-VERTEX.z < -pv.z - 0.35 && mundo.y > oc_jugador.y + 0.1) {
				opacidad = smoothstep(1.8, 3.4, length(f - pv.xy));
			}
		}
		if (PROJECTION_MATRIX[3][3] < 0.5) {
			// 10/12: antes 2,6–5,4 u. Una copa grande pegada a la cámara quedaba a media trama en toda esa franja y se veía como un
			// velo verde amarillento sobre la parte baja de la pantalla (Pablo: «banda amarilla abajo»). Ahora el paso es corto y más lejos.
			opacidad *= smoothstep(4.0, 4.9, -VERTEX.z);
		}
	}
	ALPHA = step(trama, opacidad);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// Tres proyecciones mezcladas según hacia dónde mira la cara: con una sola, el ruido se estira en rayas por los costados de la bola.
	vec3 peso = n_mundo * n_mundo;
	peso /= peso.x + peso.y + peso.z;
	float fg = 0.10 / racimo;
	float ff = 0.34 / racimo;
	vec3 grande = texture(ruido, mundo.zy * fg).rgb * peso.x + texture(ruido, mundo.xz * fg + 0.37).rgb * peso.y + texture(ruido, mundo.xy * fg + 0.61).rgb * peso.z;
	vec3 fino = texture(ruido, mundo.zy * ff + 0.21).rgb * peso.x + texture(ruido, mundo.xz * ff + 0.53).rgb * peso.y + texture(ruido, mundo.xy * ff + 0.17).rgb * peso.z;
	// Racimos: el tono sube y baja a saltos suaves; la normal se inclina con ellos para que el sol los modele.
	float k = COLOR.r * 0.50 + (n_mundo.y * 0.5 + 0.5) * 0.30 + (grande.b - 0.5) * 0.70 + (fino.b - 0.5) * 0.45;
	float es_ocre = step(1.0 - otono, azar);
	vec3 medio = mix(tono_medio, tono_otono, es_ocre * 0.85);
	vec3 luz = mix(tono_luz, tono_otono * 1.35, es_ocre * 0.85);
	vec3 sombra = mix(tono_sombra, tono_otono * 0.30, es_ocre * 0.7);
	vec3 base = mix(sombra, medio, smoothstep(0.24, 0.46, k));
	base = mix(base, luz, smoothstep(0.56, 0.78, k));
	base *= 0.90 + 0.20 * COLOR.g;
	base *= 0.92 + 0.16 * azar;
	ALBEDO = base;
	vec3 inclina = (VIEW_MATRIX * vec4(fino.rgb - 0.5, 0.0)).xyz;
	NORMAL = normalize(NORMAL + inclina * 0.55);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float arriba = n_mundo.y * 0.5 + 0.5;
	vec3 ambiente = base * mix(color_cielo * 0.50, color_cielo, arriba) * mix(0.45, 1.0, COLOR.r) * 0.62;
	float d = length(VERTEX);
	float bruma = smoothstep(bruma_desde, bruma_hasta, d) * bruma_max;
	ALBEDO = mix(ALBEDO, vec3(0.0), bruma);
	EMISSION = mix(ambiente, color_bruma, bruma);
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float nl = dot(NORMAL, LIGHT);
		float directa = smoothstep(-0.10, 0.55, nl);
		// Borde a contraluz: el contorno de la copa se enciende cuando el sol queda detrás.
		float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * clamp(dot(-VIEW, LIGHT) * 0.6 + 0.4, 0.0, 1.0);
		DIFFUSE_LIGHT += (directa + borde * 0.9) * ATTENUATION * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT) * 0.6 + 0.4, 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
