// ESTELA EN V AL VADEAR (3/12/2026, Pablo: «un rastro en V continuo en vez de un anillo en cada paso»; idea del agua IWS).
//
// La ecuación de ondas de AguaOndas3D no dibuja una V con lo que anda la jugadora (va más despacio que las ondas: salen anillos
// metidos unos en otros). Así que la V se dibuja aparte, como dos líneas de espuma que salen de detrás del pie y se abren:
// AguaOndas3D guarda, por cada cosa que se mueve por el agua, sus últimas posiciones (cada ESTELA_CADA_S) con su edad y su
// rumbo, y las pasa aquí. Cada brazo es una polilínea: el punto i se separa del rastro `edad × estela_abre` u hacia su lado.
// Más vieja = más abierta, más ancha y más tenue. Hasta 2 estelas de 8 puntos.

uniform vec4 estela_pts[16];                   // por punto: x, z, edad (s), rumbo (rad). Estela k en [k*8, k*8+7], del más nuevo al más viejo
uniform ivec2 estela_cuantos = ivec2(0);       // puntos de cada estela (0 = no hay)
uniform float estela_fuerza = 0.6;             // espuma máxima de las líneas (0 = sin estela)
uniform float estela_abre = 1.0;               // u/s a los que se separa cada brazo (con la jugadora a ~3 u/s, cada brazo abre ~18°, como una estela de verdad)
uniform float estela_ancho = 0.06;             // ancho (u) de la línea al nacer; crece con la edad
uniform float estela_vida = 1.0;               // s que dura un punto (empieza a apagarse a la mitad)
uniform float estela_cola = 0.22;              // u por detrás del punto donde nace la V (el pie, no el centro)

float estela_dist_seg(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 1.0e-6), 0.0, 1.0);
	return length(p - a - ab * h);
}

// 0-1: cuánta espuma de estela hay en `xz`.
float estela_v(vec2 xz) {
	if (estela_fuerza <= 0.0) {
		return 0.0;
	}
	float m = 0.0;
	for (int k = 0; k < 2; k++) {
		int n = k == 0 ? estela_cuantos.x : estela_cuantos.y;
		if (n < 2) {
			continue;
		}
		// Descarte rápido: lejos del rastro no hay nada que mirar.
		vec4 p0 = estela_pts[k * 8];
		if (length(xz - p0.xy) > 2.5 + estela_vida * (estela_abre + 4.0)) {
			continue;
		}
		vec2 ant_i = vec2(0.0);
		vec2 ant_d = vec2(0.0);
		float ant_edad = 0.0;
		for (int i = 0; i < 8; i++) {
			if (i >= n) {
				break;
			}
			vec4 p = estela_pts[k * 8 + i];
			vec2 dir = vec2(cos(p.w), sin(p.w));
			vec2 per = vec2(-dir.y, dir.x);
			vec2 base = p.xy - dir * estela_cola;
			float sep = 0.06 + p.z * estela_abre;
			vec2 izq = base + per * sep;
			vec2 der = base - per * sep;
			if (i > 0) {
				float edad = 0.5 * (p.z + ant_edad);
				float w = estela_ancho * (1.0 + 1.5 * edad);
				float vida = 1.0 - smoothstep(estela_vida * 0.5, estela_vida, edad);
				float d = min(estela_dist_seg(xz, ant_i, izq), estela_dist_seg(xz, ant_d, der));
				m = max(m, (1.0 - smoothstep(w * 0.45, w, d)) * vida * (1.0 - 0.4 * edad / max(estela_vida, 0.01)));
			}
			ant_i = izq;
			ant_d = der;
			ant_edad = p.z;
		}
	}
	return m * estela_fuerza;
}
