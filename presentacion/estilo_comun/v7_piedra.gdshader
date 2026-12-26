shader_type spatial;
render_mode ambient_light_disabled, fog_disabled;
// PILOTO V7 · granito dorado: claro y cálido al sol, sombra violácea, sin trama fina (forma antes que detalle).
// PILOTO V4 · granito del castro. Una sola familia de piedra para rocas del pack, muros, losas y peldaños:
// gris cálido al sol, sombra fría, musgo en lo que mira al cielo, líquenes claros y humedad oscura en el contacto con el suelo.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D textura_musgo : source_color, filter_linear_mipmap, repeat_enable;
uniform bool usa_textura = true;
uniform bool usa_normal = false;
uniform bool usa_color = false;            // piezas propias: COLOR.r = oclusión de junta · COLOR.g = tono de la piedra
uniform vec3 tono_oscuro : source_color = vec3(0.16, 0.18, 0.20);
uniform vec3 tono_claro : source_color = vec3(0.60, 0.62, 0.59);
uniform vec3 tono_musgo_a : source_color = vec3(0.12, 0.20, 0.045);
uniform vec3 tono_musgo_b : source_color = vec3(0.36, 0.44, 0.10);
uniform vec3 tono_liquen : source_color = vec3(0.50, 0.50, 0.36);
uniform float musgo = 0.6;                 // cobertura de musgo en lo que mira arriba
uniform float liquen = 0.35;
uniform float suelo_y = 1.035;             // altura del suelo: por debajo de +0,5 u la piedra está húmeda
uniform float humedad = 0.6;
uniform float anillos = 0.0;               // petroglifo: cazoletas y círculos grabados en la cara superior (0 = sin grabado)
uniform vec3 anillos_centro = vec3(0.0);   // en espacio del modelo
uniform float anillos_escala = 1.0;
uniform float colgante = 0.0;              // hiedra que cuelga de la coronación por las caras verticales (0 = ninguna)
uniform float tope_y = 3.1;                // altura de la coronación (piezas del pack)
uniform float alto_pieza = 2.0;            // piezas propias: su alto; la distancia a la coronación sale de COLOR.b (el terreno las deforma)
uniform vec3 tono_hiedra_a : source_color = vec3(0.08, 0.24, 0.10);
uniform vec3 tono_hiedra_b : source_color = vec3(0.30, 0.54, 0.18);
uniform float glifo = 0.0;                 // brillo del grabado (santuario)
uniform vec3 color_glifo : source_color = vec3(0.35, 0.95, 0.75);
uniform vec3 color_sol : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 color_cielo : source_color = vec3(0.34, 0.46, 0.62);
uniform vec3 color_bruma : source_color = vec3(0.86, 0.66, 0.42);
uniform float bruma_desde = 26.0;
uniform float bruma_hasta = 80.0;
uniform float bruma_max = 0.28;
varying vec3 mundo;
varying vec3 n_mundo;
varying vec3 local;
varying vec3 n_local;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	local = VERTEX;
	n_local = NORMAL;
}

float surco(vec2 p) {
	// Círculos concéntricos con cazoleta central y un canal de salida, como los petroglifos gallegos.
	float r = length(p);
	float ang = atan(p.y, p.x);
	float anillo = abs(fract(r * 2.6 - 0.25) - 0.5);
	float s = (1.0 - smoothstep(0.06, 0.16, anillo)) * step(r, 1.55) * step(0.2, r);
	s = max(s, 1.0 - smoothstep(0.10, 0.17, r));
	float canal = (1.0 - smoothstep(0.03, 0.07, abs(ang - 0.6) * r)) * step(0.2, r) * step(r, 1.9);
	return max(s * (1.0 - canal * step(r, 1.55) * 0.0), canal);
}

void fragment() {
	float v = 0.45;
	if (usa_textura) {
		vec3 t = texture(textura, UV).rgb;
		v = dot(t, vec3(0.3, 0.59, 0.11));
	}
	vec3 n3 = texture(ruido, mundo.xz * 0.22 + mundo.y * 0.17).rgb;
	vec3 n4 = texture(ruido, mundo.xz * 1.1 + mundo.yy * 0.7).rgb;
	float tono = smoothstep(0.03, 0.62, v) * 0.45 + (n3.r - 0.5) * 0.30 + 0.38;
	float ao = 1.0;
	if (usa_color) {
		ao = mix(0.50, 1.0, COLOR.r);
		tono = 0.50 + (COLOR.g - 0.5) * 0.50 + (n3.g - 0.5) * 0.34 + (n4.b - 0.5) * 0.16;   // manchas medias: la cara al sol no queda lisa
	}
	vec3 col = mix(tono_oscuro, tono_claro, clamp(tono, 0.0, 1.0));
	col = mix(col, col * vec3(1.10, 0.98, 0.86), n3.b);                      // vetas cálidas del granito
	vec3 grano = texture(ruido, mundo.xz * 5.5 + mundo.yy * 4.1).rgb;        // mica y cuarzo: el moteado del granito
	col *= 0.93 + 0.14 * grano.b;
	// Vetas de escorrentía en las caras verticales: lo que el agua de lluvia deja al bajar.
	float veta = texture(ruido, vec2((mundo.x + mundo.z) * 0.9, mundo.y * 0.12)).r;
	col *= mix(1.0, 0.80 + 0.28 * veta, 1.0 - smoothstep(0.3, 0.7, abs(n_mundo.y)));
	// Líquenes: manchas claras redondeadas en las caras expuestas.
	float lq = smoothstep(0.66, 0.74, n4.g * 0.6 + n3.g * 0.4) * liquen * smoothstep(-0.2, 0.5, n_mundo.y);
	col = mix(col, tono_liquen, lq * 0.7);
	// Musgo: lo que mira al cielo, roto por ruido; más espeso en las juntas (ao bajo).
	float arriba = smoothstep(0.20, 0.85, n_mundo.y);
	float deposito = n3.g * 0.70 + n4.g * 0.30 + (1.0 - ao) * 0.18;
	float cubre = smoothstep(0.60 - musgo * 0.18, 0.75 - musgo * 0.18, deposito) * arriba * min(musgo * 1.6, 1.0);
	// El musgo se proyecta desde arriba en lo llano y de lado en lo empinado (si no, se estira en las caras verticales).
	vec3 tm = mix(texture(textura_musgo, vec2(mundo.x + mundo.z, mundo.y) * 0.55).rgb, texture(textura_musgo, mundo.xz * 0.55).rgb, smoothstep(0.45, 0.75, abs(n_mundo.y)));
	vec3 verde = mix(tono_musgo_a, tono_musgo_b, clamp(dot(tm, vec3(0.3, 0.6, 0.1)) * 1.4 + (n4.r - 0.5) * 0.5, 0.0, 1.0));
	col = mix(col, verde, cubre);
	if (colgante > 0.0) {
		// Ruina tragada por la vegetación: cortinas de hiedra de largo desigual que bajan desde arriba, con el borde roto en hojas.
		float lado = 1.0 - smoothstep(0.35, 0.75, abs(n_mundo.y));
		float columna = texture(ruido, vec2(mundo.x + mundo.z, 0.37) * 0.16).g * 0.6 + texture(ruido, vec2(mundo.x + mundo.z, 0.71) * 0.47).r * 0.4;
		float largo = mix(0.15, 1.9, smoothstep(0.38, 0.72, columna)) * colgante;
		float hoja = texture(ruido, vec2(mundo.x + mundo.z, mundo.y * 1.3) * 0.85).b;
		float hoja2 = texture(ruido, vec2(mundo.x - mundo.z, mundo.y) * 0.33).r;
		float baja = (usa_color ? (1.0 - COLOR.b) * alto_pieza : tope_y - mundo.y) + (hoja - 0.5) * 0.85;
		float hiedra = (1.0 - smoothstep(largo * 0.55, largo, baja)) * lado * step(0.2, largo);
		// Huecos de hoja: la cortina no es una placa; deja ver piedra entre racimos y se deshace hacia abajo.
		float calado = texture(ruido, vec2(mundo.x + mundo.z, mundo.y) * 1.9).g;
		hiedra *= smoothstep(0.30, 0.44, calado + hiedra * 0.22);
		vec3 verde_h = mix(tono_hiedra_a, tono_hiedra_b, smoothstep(0.30, 0.72, hoja * 0.6 + hoja2 * 0.4));
		col = mix(col, verde_h, hiedra * 0.95);
		cubre = max(cubre, hiedra);
	}
	// Humedad y tierra en el contacto con el suelo.
	float pie = (1.0 - smoothstep(0.0, 0.55, mundo.y - suelo_y + (n4.r - 0.5) * 0.3)) * humedad;
	col = mix(col, col * vec3(0.52, 0.56, 0.44), pie);
	col *= mix(ao, 1.0, cubre * 0.85);      // la hiedra y el musgo tapan las juntas: sin esto la cortina se leía en paños, uno por sillar
	float grabado = 0.0;
	if (anillos > 0.0) {
		vec2 p = (local.xz - anillos_centro.xz) / anillos_escala;
		grabado = surco(p) * smoothstep(0.55, 0.85, n_local.y) * anillos * (1.0 - cubre * 0.8);
		col = mix(col, col * 0.42, grabado);
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.7, pie);
	SPECULAR = 0.12;
	if (usa_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 0.30 * (1.0 - cubre * 0.6);
	}
	float d = length(VERTEX);
	float bruma = smoothstep(bruma_desde, bruma_hasta, d) * bruma_max;
	vec3 ambiente = col * mix(color_cielo * 0.60, color_cielo, n_mundo.y * 0.5 + 0.5) * 0.78;
	// Rebote cálido del suelo en las caras que no miran al cielo: la piedra a contraluz se lee violeta, no negra.
	ambiente += col * vec3(0.26, 0.20, 0.13) * mix(1.0, 0.70, smoothstep(0.1, 0.9, n_mundo.y));
	ambiente += color_glifo * grabado * glifo;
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
