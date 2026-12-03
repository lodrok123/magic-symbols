// CÁUSTICAS SOBRE TODO LO SUMERGIDO (3/12/2026, Pablo: «cáusticas en todo lo sumergido»; idea del agua IWS, código nuestro).
//
// Antes solo el material del lecho del río (LechoRio3D) y la capa de las algas y rocas pintaban la red de luz. Ahora la pinta
// el AGUA sobre lo que se ve a través de ella: con la profundidad de la escena se reconstruye el punto visto (piedra, pared del
// foso, pies de la jugadora, el suelo del lab), su normal sale de las derivadas de pantalla y la red se proyecta desde arriba
// en lo que mira hacia arriba y de lado en las caras verticales. Se suma al fondo ANTES del filtro de Beer, así que se tiñe y se
// apaga con la profundidad como el resto del fondo.
//
// La red es la misma de LechoRio3D (dos redes de Voronoi que se cruzan, más fuerte con poco agua). Para no pintarla dos veces,
// AguaRender3D apaga las cáusticas propias del lecho y de la capa de algas cuando estas están encendidas (CAUSTICAS_PROYECTADAS).
// Solo existe en el camino de la refracción / agua filtro (lee la pantalla y la profundidad).

uniform float caus_proy = 0.0;                 // fuerza (luz sumada); 0 = apagadas. AguaRender3D pone LechoRio3D.CAUS_FUERZA
uniform float caus_proy_escala = 1.25;         // u de la red
uniform float caus_proy_vel = 0.07;            // velocidad de la red
uniform vec3 caus_proy_color : source_color = vec3(0.70, 0.96, 1.0);
uniform float caus_proy_prof_poca = 0.25;      // con menos agua que esto (u) son caus_proy_poca veces más fuertes
uniform float caus_proy_poca = 2.2;
uniform float caus_proy_lados = 0.75;          // fuerza en las caras verticales respecto a las que miran arriba
uniform float caus_proy_hondo = 2.5;           // u bajo la lámina a partir de las que ya no llegan (se apagan desde la mitad)

// Hash ENTERO por celda (dos valores 0-1). El de LechoRio3D (fract de productos) amplifica diferencias de redondeo de la GPU: la misma
// celda, vista desde dos píxeles vecinos en vueltas distintas del bucle, salía con otro centro y la red quedaba cortada en rectas.
vec2 caus_hash2(ivec2 c) {
	uvec2 q = uvec2(c + ivec2(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	h = (h ^ (h >> 13u)) * 3266489917u;
	h = h ^ (h >> 16u);
	uint h2 = h * 747796405u + 2891336453u;
	h2 = (h2 ^ (h2 >> 15u)) * 2654435769u;
	h2 = h2 ^ (h2 >> 13u);
	return vec2(float(h >> 8u), float(h2 >> 8u)) * (1.0 / 16777216.0);
}

// Distancia a la arista de Voronoi (F2 - F1) con centros que se mueven despacio; 5 × 5 celdas (con 3 × 3 salen costuras rectas).
float caus_arista(vec2 p, float t) {
	vec2 pf = floor(p);
	ivec2 i = ivec2(pf);
	vec2 f = p - pf;
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = caus_hash2(i + ivec2(x, y));
			o = 0.5 + 0.38 * sin(t * (0.6 + o) + 6.2831 * o);
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

float caus_red(vec2 q, float t) {
	float a1 = 1.0 - smoothstep(0.0, 0.32, caus_arista(q / caus_proy_escala + vec2(t * 0.15, -t * 0.1), t));
	float a2 = 1.0 - smoothstep(0.0, 0.32, caus_arista(q / (caus_proy_escala * 0.73) + vec2(-t * 0.12, t * 0.17) + 3.7, t * 1.3 + 1.7));
	return smoothstep(0.2, 1.3, a1 + a2 * 0.85);
}

// Luz de las cáusticas en el punto `geo` (mundo) visto bajo el agua, con normal `n` y `columna` u de agua encima. `t_s` = TIME.
vec3 causticas_en(vec3 geo, vec3 n, float columna, float t_s) {
	if (caus_proy <= 0.0 || columna <= 0.0) {
		return vec3(0.0);
	}
	float t = t_s * caus_proy_vel * 6.0;
	float arriba = smoothstep(0.35, 0.75, abs(n.y));
	float c = 0.0;
	if (arriba > 0.01) {
		c += caus_red(geo.xz, t) * arriba;
	}
	if (arriba < 0.99) {
		vec2 lado = abs(n.x) > abs(n.z) ? geo.zy : geo.xy;
		c += caus_red(lado, t) * (1.0 - arriba) * caus_proy_lados;
	}
	float hay = smoothstep(0.03, 0.14, columna);
	float fuerte = mix(caus_proy_poca, 1.0, smoothstep(caus_proy_prof_poca, 0.9, columna));
	float lejos = 1.0 - smoothstep(caus_proy_hondo * 0.5, caus_proy_hondo, columna);
	return caus_proy_color * c * caus_proy * fuerte * hay * lejos;
}
