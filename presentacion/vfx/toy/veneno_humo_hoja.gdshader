shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// HUMO DE VENENO (27/12/2026): carteles que miran a la cámara con las hojas renderizadas como volumen (`herramientas/blender/vfx_veneno/humo_sim.py`).
// La hoja son máscaras: R = luz recibida, G = grosor, B = pliegue (sombra honda), A = cobertura; el color sale de la paleta.
// Por instancia (custom): x = opacidad, y = fotograma 0..15 (con mezcla), z = tinte ciruela 0..1, w = variante (parte entera: 0 a, 1 b, 2 c, 3 rastrera) + semilla (decimales).
// El que lo usa ordena las instancias de detrás adelante.
uniform vec3 luz : source_color;
uniform vec3 medio : source_color;
uniform vec3 sombra : source_color;
uniform vec3 hondo : source_color;
uniform vec3 claro : source_color;
uniform sampler2D hoja_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D hoja_b : filter_linear_mipmap, repeat_disable;
uniform sampler2D hoja_c : filter_linear_mipmap, repeat_disable;
uniform sampler2D hoja_r : filter_linear_mipmap, repeat_disable;
uniform sampler2D grano : filter_linear_mipmap, repeat_enable;
uniform sampler2D prof : hint_depth_texture, filter_nearest;
uniform float suave = 0.16;      // m de fundido contra el suelo y lo que atraviesa
uniform float empuje = 0.45;     // cuánto se adelanta hacia la cámara (en tamaños), para que el suelo no corte la base
// Los tres, a 0 por defecto (no cambian nada).
uniform float polvo = 0.0;       // 1 = polvo de pasos (tierra): relieve muy suavizado y sombra parda; 0 = gas de veneno, tres tonos con pliegues
uniform float niebla = 0.0;      // 1 = niebla baja (exhalación de la seta, nube del druida): muestreo desenfocado, canto ancho y deshilachado, apenas pliegues, aplastada
uniform float velo = 0.0;        // borde más translúcido, centro denso
uniform float espejo = 0.0;      // voltea en horizontal las instancias con semilla >= 0,5

varying flat vec4 dato;

void vertex() {
	dato = INSTANCE_CUSTOM;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	VERTEX.y *= mix(1.0, 0.64, niebla);
	VERTEX *= s;
	VERTEX.z += empuje * s;
}

vec4 toma(int var, vec2 uv, float borron) {
	if (var == 0) {
		return texture(hoja_a, uv, borron);
	}
	if (var == 1) {
		return texture(hoja_b, uv, borron);
	}
	if (var == 2) {
		return texture(hoja_c, uv, borron);
	}
	return texture(hoja_r, uv, borron);
}

void fragment() {
	int var = int(floor(dato.w));
	float semilla = fract(dato.w);
	float f = clamp(dato.y, 0.0, 15.0);
	float f0 = floor(f);
	float f1 = min(f0 + 1.0, 15.0);
	vec2 q = vec2((espejo > 0.5 && semilla >= 0.5) ? 1.0 - UV.x : UV.x, UV.y);
	vec2 uv0 = (q + vec2(mod(f0, 4.0), floor(f0 / 4.0))) * 0.25;
	vec2 uv1 = (q + vec2(mod(f1, 4.0), floor(f1 / 4.0))) * 0.25;
	if (niebla > 0.5) {
		// NIEBLA: la hoja solo da la masa (muy desenfocada, con un resto de forma); el ruido le deshace el canto y la hace correr
		vec2 ondea = vec2(texture(grano, UV * 0.7 + vec2(semilla * 5.0, -TIME * 0.06), 4.0).r, texture(grano, UV * 0.7 + vec2(TIME * 0.05, semilla * 9.0), 4.0).r) - 0.5;
		vec2 w = clamp(q + ondea * 0.10, vec2(0.02), vec2(0.98));
		vec2 w0 = (w + vec2(mod(f0, 4.0), floor(f0 / 4.0))) * 0.25;
		vec2 w1 = (w + vec2(mod(f1, 4.0), floor(f1 / 4.0))) * 0.25;
		vec4 ancho = mix(toma(var, w0, 3.6), toma(var, w1, 3.6), f - f0);
		vec4 forma = mix(toma(var, w0, 1.4), toma(var, w1, 1.4), f - f0);
		float n = texture(grano, UV * 0.9 + vec2(semilla * 7.0, semilla * 3.0 - TIME * 0.11), 4.0).r;
		float a = smoothstep(0.02, 0.90, mix(ancho.a, forma.a, 0.55));
		a *= smoothstep(0.0, 0.75, a + (n - 0.5) * 0.35 + 0.18);
		a *= 1.0 - smoothstep(0.30, 0.50, length((UV - vec2(0.5, 0.56)) * vec2(1.0, 1.15)));      // nunca el borde recto del fotograma
		a *= clamp(dato.x, 0.0, 1.0);
		if (a <= 0.006) {
			discard;
		}
		float k = mix(mix(ancho.r, forma.r, 0.65), 0.60, 0.15) + (0.55 - UV.y) * 0.35;
		vec3 col = mix(medio * 0.80, luz * 0.90, smoothstep(0.30, 0.92, k));
		col = mix(col, mix(hondo, sombra, k), dato.z);
		float d = texture(prof, SCREEN_UV).r;
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
		ALBEDO = col;
		ALPHA = a * clamp((VERTEX.z - v.z / v.w) / suave, 0.0, 1.0);
	} else {
	vec4 t = mix(toma(var, uv0, 0.0), toma(var, uv1, 0.0), f - f0);
	float n = texture(grano, UV * 2.3 + vec2(semilla * 7.0, semilla * 3.0 - TIME * 0.11)).r;
	float a = t.a;
	// al final la deshace un ruido fino, primero por donde es delgada
	float gasta = smoothstep(10.0, 15.0, f);
	a *= mix(1.0, smoothstep(gasta * 0.65 - 0.15, gasta * 0.65 + 0.15, t.g * 0.55 + n * 0.65), step(0.001, gasta));
	a *= clamp(dato.x, 0.0, 1.0) * (0.95 + 0.10 * n);
	a *= mix(1.0, mix(0.30, 1.0, smoothstep(0.06, 0.62, t.g)), velo);
	if (a <= 0.008) {
		discard;
	}
	vec3 col;
	if (polvo > 0.5) {
		// tierra: la base un poco más oscura y el relieve de R apenas
		float k = smoothstep(0.20, 0.95, mix(t.r, 0.66, 0.62)) + (n - 0.5) * 0.05 + (0.55 - UV.y) * 0.75;
		col = mix(sombra, medio, smoothstep(-0.05, 0.40, k));
		col = mix(col, luz, smoothstep(0.46, 0.84, k) * 0.92);
		col = mix(col, claro, smoothstep(0.86, 1.02, k) * 0.45);
		col = mix(col, sombra, smoothstep(0.45, 1.0, t.b) * 0.30);
		col = mix(col, medio, (1.0 - smoothstep(0.05, 0.40, t.g)) * 0.35);
	} else {
		// veneno: tres zonas (lima arriba a la izquierda de cada voluta, medio, oliva oscuro en pliegues y por debajo), con paso corto pero sin escalón
		float k = t.r + (0.55 - UV.y) * 0.16 + (n - 0.5) * 0.05;
		vec3 oliva = medio * 0.20;
		col = mix(oliva, medio * 0.66, smoothstep(0.20, 0.48, k));
		col = mix(col, luz * 0.72, smoothstep(0.64, 0.94, k));
		col = mix(col, claro * vec3(0.82, 0.95, 0.80), smoothstep(0.96, 1.16, k) * 0.35);
		col = mix(col, oliva * 0.55, smoothstep(0.20, 0.80, t.b) * 0.72);
		// CAPAS: el canto y lo delgado, translúcidos y algo más oscuros; el centro grueso, denso y luminoso
		float grueso = smoothstep(0.12, 0.90, t.g);
		col *= mix(0.66, 1.08, grueso);
		a *= mix(0.52, 0.95, grueso);
		// los jirones de fuera: ciruela FRÍO (azulado), apagado y oscuro
		vec3 ciruela = mix(vec3(0.020, 0.009, 0.048), vec3(0.070, 0.032, 0.140), smoothstep(0.25, 0.85, k));
		col = mix(col, ciruela, dato.z);
		a *= mix(0.90, 1.0, smoothstep(0.15, 0.75, t.r));      // gas: los pliegues dejan ver un poco a través
	}
	float d = texture(prof, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	a *= clamp((VERTEX.z - v.z / v.w) / suave, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = a;
	}
}
