shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// SUSTANCIA (8/12/2026): shader común para materias viscosas del juego (resina, y más adelante baba, aceite, barro, escombro).
// Aspecto de ámbar translúcido estilizado, sin transparencia alfa (se simula con color): núcleo oscuro, borde claro por fresnel,
// burbujas atrapadas y vetas procedurales (ruido 3D en coordenadas de OBJETO, no depende de UVs ni de texturas de packs).
// Se usa con el helper `Sustancias` (presentacion/elementos/sustancias.gd), que pone los valores de cada sustancia.

group_uniforms colores;
/// Color del cuerpo de la sustancia (resina: #D9772B, el de objetos.tsv).
uniform vec4 color_base : source_color = vec4(0.851, 0.467, 0.169, 1.0);
/// Color del fondo, hacia donde miras a través de la masa. Rojizo y oscuro.
uniform vec4 color_nucleo : source_color = vec4(0.45, 0.13, 0.04, 1.0);
/// Color del borde claro (fresnel). Naranja-miel, nunca amarillo.
uniform vec4 color_borde : source_color = vec4(1.0, 0.58, 0.24, 1.0);
/// Color de las burbujas y de sus reflejos.
uniform vec4 color_burbuja : source_color = vec4(1.0, 0.66, 0.34, 1.0);
/// Color de la luz interior (emisión). Naranja-rojizo.
uniform vec4 color_emision : source_color = vec4(1.0, 0.36, 0.06, 1.0);

group_uniforms superficie;
/// Rugosidad: baja = brillo especular claro y duro.
uniform float rugosidad : hint_range(0.0, 1.0) = 0.12;
/// Fuerza del brillo especular.
uniform float especular : hint_range(0.0, 1.0) = 0.9;
/// Cuánto se aclara el borde por fresnel (0 = nada, 1 = todo el borde al color de borde).
uniform float fuerza_borde : hint_range(0.0, 1.5) = 1.0;
/// Potencia del fresnel: más alta = borde más fino.
uniform float potencia_borde : hint_range(0.5, 6.0) = 2.2;

group_uniforms burbujas;
/// Celdas de burbujas por unidad de objeto (más = burbujas más pequeñas).
uniform float escala_burbujas : hint_range(1.0, 60.0) = 12.0;
/// Cuántas burbujas se ven: 0 = ninguna, 1 = todas las celdas con burbuja.
uniform float densidad_burbujas : hint_range(0.0, 1.0) = 0.65;
/// Escala de las vetas (ruido grande que oscurece / aclara la masa).
uniform float escala_vetas : hint_range(0.5, 20.0) = 4.5;
/// Intensidad de las vetas.
uniform float fuerza_vetas : hint_range(0.0, 1.0) = 0.45;
/// Velocidad de la ondulación lenta de burbujas y vetas.
uniform float velocidad : hint_range(0.0, 2.0) = 0.25;

group_uniforms luz_interior;
/// Emisión débil constante (para que se lea translúcido aun en sombra).
uniform float emision_base : hint_range(0.0, 2.0) = 0.12;
/// Emisión extra al fundirse con el fuego (se ilumina por dentro).
uniform float emision_fundido : hint_range(0.0, 6.0) = 2.4;

group_uniforms fundido;
/// 0 = sólida, 1 = fundida por el fuego: brilla por dentro y la superficie se mueve.
uniform float fundido : hint_range(0.0, 1.0) = 0.0;
/// Cuánto ondula la superficie al fundirse (unidades de objeto).
uniform float ondulacion : hint_range(0.0, 0.1) = 0.02;

varying vec3 pos_obj;

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453123);
}

// Voronoi 3D: x = distancia a la burbuja más cercana, y = su radio relativo aleatorio, z = su azar de presencia.
vec3 burbujas_voronoi(vec3 p, float t) {
	vec3 ip = floor(p);
	vec3 fp = fract(p);
	float mejor = 9.0;
	float radio = 0.0;
	float azar = 0.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec3 g = vec3(float(i), float(j), float(k));
				vec3 h = hash3(ip + g);
				// el centro de cada burbuja deriva despacio
				vec3 c = g + 0.5 + 0.35 * sin(t + 6.2831 * h);
				float d = length(c - fp);
				if (d < mejor) {
					mejor = d;
					radio = h.x;
					azar = h.y;
				}
			}
		}
	}
	return vec3(mejor, radio, azar);
}

float ruido_valor(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i).x, hash3(i + vec3(1, 0, 0)).x, f.x), mix(hash3(i + vec3(0, 1, 0)).x, hash3(i + vec3(1, 1, 0)).x, f.x), f.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)).x, hash3(i + vec3(1, 0, 1)).x, f.x), mix(hash3(i + vec3(0, 1, 1)).x, hash3(i + vec3(1, 1, 1)).x, f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	pos_obj = VERTEX;
	if (fundido > 0.0) {
		// la superficie se mueve al fundirse
		float o = sin(VERTEX.x * 23.0 + TIME * 3.1) * sin(VERTEX.y * 19.0 - TIME * 2.3) * sin(VERTEX.z * 21.0 + TIME * 2.7);
		VERTEX += NORMAL * o * ondulacion * fundido;
	}
}

void fragment() {
	float t = TIME * velocidad;
	// ondulación lenta del dominio del ruido: más viva al fundirse
	vec3 q = pos_obj + 0.03 * vec3(sin(pos_obj.y * 9.0 + t * 2.0), sin(pos_obj.z * 9.0 + t * 1.7), sin(pos_obj.x * 9.0 + t * 2.3)) * (1.0 + 2.0 * fundido);

	// vetas: ruido grande en dos octavas
	float v = ruido_valor(q * escala_vetas + vec3(0.0, t * 0.5, 0.0)) * 0.65 + ruido_valor(q * escala_vetas * 2.3 - vec3(t * 0.3)) * 0.35;
	float veta = smoothstep(0.35, 0.8, v);

	// burbujas atrapadas
	vec3 b = burbujas_voronoi(q * escala_burbujas, t);
	float r = mix(0.1, 0.3, b.y * b.y);
	float hay = step(b.z, densidad_burbujas);
	float cuerpo = (1.0 - smoothstep(r * 0.8, r, b.x)) * hay;
	float anillo = smoothstep(r * 0.55, r, b.x) * (1.0 - smoothstep(r, r * 1.35, b.x)) * hay;
	// el centro de la burbuja es un punto de luz
	float brillo = (1.0 - smoothstep(0.0, r * 0.35, b.x)) * hay;

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), potencia_borde);

	// masa: del núcleo oscuro al color base, con las vetas
	// profundidad: cuanto más de frente se mira, más hondo (más oscuro) se ve el interior
	float hondo = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 masa = mix(color_base.rgb, color_nucleo.rgb, hondo * 0.75);
	masa = mix(masa, color_nucleo.rgb * 0.8, (1.0 - veta) * fuerza_vetas * 0.7);
	masa = mix(masa, color_base.rgb * 1.15, veta * fuerza_vetas * 0.35 * (1.0 - hondo * 0.5));
	// las burbujas dejan ver un interior más claro y un anillo más oscuro (borde de la burbuja)
	masa = mix(masa, color_burbuja.rgb * 0.65, cuerpo * 0.4);
	masa = mix(masa, color_nucleo.rgb * 0.45, anillo * 0.7);
	masa = mix(masa, color_burbuja.rgb, brillo * 0.5);
	// borde claro por fresnel
	vec3 col = mix(masa, color_borde.rgb, clamp(fres * fuerza_borde, 0.0, 1.0));

	ALBEDO = col;
	ROUGHNESS = clamp(rugosidad + cuerpo * 0.04, 0.0, 1.0);
	SPECULAR = especular;
	METALLIC = 0.0;
	// luz interior: más fuerte en el centro de la masa (menos fresnel) y en las burbujas; el fundido la sube
	float interior = (1.0 - fres * 0.6) * (0.6 + 0.4 * veta + 0.5 * cuerpo);
	float e = emision_base + emision_fundido * fundido * (0.8 + 0.4 * sin(TIME * 4.0 + pos_obj.y * 12.0));
	EMISSION = color_emision.rgb * e * interior;
}
