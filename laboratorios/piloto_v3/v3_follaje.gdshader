shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, depth_draw_opaque;
// PILOTO V3 · follaje pintado. La forma la da la malla; el color sale de tres tonos (sombra fría, verde medio, luz cálida) y de una normal
// «de copa» (esférica desde el centro del árbol), como en la vegetación de Tiny Glade o Ghibli: masas suaves en vez de hojas sueltas con ruido.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 tono_sombra : source_color = vec3(0.060, 0.14, 0.10);
uniform vec3 tono_medio : source_color = vec3(0.17, 0.32, 0.08);
uniform vec3 tono_luz : source_color = vec3(0.52, 0.58, 0.12);
uniform vec3 tono_otono : source_color = vec3(0.62, 0.36, 0.07);
uniform float otono = 0.0;                 // cuánto pueden virar a ocre algunas copas (por instancia)
uniform vec3 centro_copa = vec3(0.0, 0.6, 0.0);   // en espacio del modelo
uniform float radio_copa = 1.0;            // radio aproximado (modelo): para el degradado de abajo arriba
uniform float esferica = 0.75;             // 0 = normal de la malla · 1 = normal de copa
uniform float movimiento = 0.02;
uniform float corte = 0.42;
uniform vec3 color_sol : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 color_cielo : source_color = vec3(0.34, 0.46, 0.62);
uniform vec3 color_bruma : source_color = vec3(0.86, 0.66, 0.42);
uniform float bruma_desde = 26.0;
uniform float bruma_hasta = 80.0;
uniform float bruma_max = 0.55;
uniform float traslucido = 0.55;
global uniform vec4 oc_jugador;
varying vec3 mundo;
varying vec3 n_copa;
varying float altura_rel;
varying float azar;

void vertex() {
	vec3 origen = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	azar = fract(sin(dot(origen.xz, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 local = VERTEX - centro_copa;
	altura_rel = clamp(local.y / max(radio_copa, 0.001) * 0.5 + 0.5, 0.0, 1.0);
	n_copa = normalize((MODEL_MATRIX * vec4(normalize(local + vec3(0.0, radio_copa * 0.35, 0.0)), 0.0)).xyz);
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fase = TIME * 0.9 + mundo.x * 0.35 + mundo.z * 0.27 + azar * 6.0;
	float vaiven = (sin(fase) + sin(fase * 2.3 + 1.7) * 0.4) * movimiento * altura_rel;
	VERTEX.x += vaiven;
	VERTEX.z += vaiven * 0.6;
}

void fragment() {
	vec4 t = texture(textura, UV);
	float opacidad = 1.0;
	if (oc_jugador.w > 0.0 && !IN_SHADOW_PASS) {
		vec3 pv = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
		vec2 f = VERTEX.xy;
		if (PROJECTION_MATRIX[3][3] < 0.5) { f *= pv.z / min(VERTEX.z, -0.001); }
		if (-VERTEX.z < -pv.z - 0.35 && mundo.y > oc_jugador.y + 0.1) {
			float n = texture(ruido, mundo.xz * 0.6 + mundo.y * 0.3).r;
			opacidad = smoothstep(2.0, 3.6, length(f - pv.xy) + (n - 0.5) * 0.9);
		}
	}
	if (!IN_SHADOW_PASS && PROJECTION_MATRIX[3][3] < 0.5) {
		// La cámara dentro o pegada a una copa: las hojas a menos de ~5 u se deshacen (con ruido, no en un plano de corte).
		float nc = texture(ruido, mundo.xz * 0.8 + mundo.y * 0.6).b;
		opacidad *= smoothstep(3.2, 5.6, -VERTEX.z + (nc - 0.5) * 1.6);
	}
	ALPHA = t.a * opacidad;
	ALPHA_SCISSOR_THRESHOLD = corte;
	// Tono: la textura solo modula un poco (así no salen motas); la masa la dan la altura en la copa y un ruido ancho de mundo.
	float valor = dot(t.rgb, vec3(0.25, 0.62, 0.13));
	float ancho = texture(ruido, mundo.xz * 0.045 + vec2(mundo.y * 0.03, 0.0)).g;
	float k = clamp(altura_rel * 0.75 + (valor - 0.35) * 0.35 + (ancho - 0.5) * 0.35, 0.0, 1.0);
	vec3 medio = mix(tono_medio, tono_otono, otono * smoothstep(0.62, 0.9, azar));
	vec3 luz = mix(tono_luz, tono_otono * 1.25, otono * smoothstep(0.62, 0.9, azar));
	vec3 base = mix(tono_sombra, medio, smoothstep(0.0, 0.55, k));
	base = mix(base, luz, smoothstep(0.55, 1.0, k) * 0.55);
	base *= 0.88 + 0.24 * azar;
	ALBEDO = base;
	vec3 nv = normalize((VIEW_MATRIX * vec4(n_copa, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, nv, esferica));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// Luz del cielo propia (el ambiente global no entra: es del agua) y bruma cálida con la distancia.
	float hacia_arriba = n_copa.y * 0.5 + 0.5;
	vec3 ambiente = base * mix(color_sol * 0.60, color_cielo, hacia_arriba) * mix(0.70, 1.0, altura_rel) * 0.92;
	float d = length(VERTEX);
	float bruma = smoothstep(bruma_desde, bruma_hasta, d) * bruma_max;
	ALBEDO = mix(ALBEDO, vec3(0.0), bruma);
	EMISSION = mix(ambiente, color_bruma, bruma);
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float nl = dot(NORMAL, LIGHT);
		float directa = smoothstep(-0.25, 0.75, nl);                 // envolvente: la copa se redondea sin mancha negra
		float contra = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 3.0) * traslucido * (1.0 - directa);   // hojas a contraluz
		DIFFUSE_LIGHT += (directa + contra * 1.3) * ATTENUATION * color_sol * 1.25;
	} else {
		DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT) * 0.6 + 0.4, 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
