// CÁUSTICAS SOBRE TODO LO SUMERGIDO, COMO LUZ (3/12/2026).
//
// Primera versión (mañana del 3/12): una red turquesa SUMADA al fondo, igual en todas partes. Pablo: «se ve peor que sin ellas, salen
// líneas azules por todos lados, no parece agua». Esta versión las trata como lo que son, LUZ DEL SOL que las olas concentran:
//   · MULTIPLICA lo que hay debajo (fondo × (1 + luz)): aclara la piedra con su color, la arena con el suyo. El tinte es casi blanco.
//   · Solo donde da el SOL: lo que se ve en sombra (oscuro) no recibe (caus_proy_luz, por la luminancia del fondo visto).
//   · Líneas FINAS (caus_proy_fino), más gruesas, flojas y borrosas cuanto más agua hay encima (caus_proy_borroso).
//   · A MANCHAS: un ruido grande y lento las apaga a trozos (caus_proy_manchas), para que no sean una red continua de baldosas.
//   · Las DEFORMAN LAS OLAS de encima: la normal del agua (olas, ondas que reaccionan, estela) desplaza la red (caus_proy_onda).
//
// Cómo: con la profundidad de la escena se reconstruye el punto visto SIN refractar (piedra, pared del foso, pies de la jugadora, el suelo
// del lab); su normal sale de las derivadas de pantalla; la red se proyecta desde arriba en lo que mira hacia arriba y de lado en las caras
// verticales. Se aplica al fondo ANTES del filtro de Beer, así que se apaga con la profundidad como el resto.
// AguaRender3D apaga las cáusticas propias del lecho y de la capa de algas cuando estas están encendidas (CAUSTICAS_PROYECTADAS).
// Solo existe en el camino de la refracción / agua filtro (lee la pantalla y la profundidad).

uniform float caus_proy = 0.0;                 // cuánto aclara la luz en lo más brillante (fondo × (1 + esto)); 0 = apagadas. AguaRender3D pone CAUSTICAS_FUERZA
uniform float caus_proy_escala = 1.1;          // u de la celda de la red
uniform float caus_proy_vel = 0.07;            // velocidad de la red
uniform vec3 caus_proy_color : source_color = vec3(1.0, 0.98, 0.92);   // tinte de la luz: casi blanco (el color lo pone lo que hay debajo)
uniform float caus_proy_fino = 0.12;           // ancho del núcleo de la línea (en distancia de arista, ~celdas) con muy poca agua
uniform float caus_proy_halo = 0.35;           // luz del halo suave alrededor de cada línea (0 = solo el núcleo)
uniform float caus_proy_borroso = 0.12;        // lo que se ensancha la línea por u de agua encima (y se apaga en proporción)
uniform float caus_proy_manchas = 0.5;         // 0 = la red en todas partes; 1 = solo en manchas sueltas
uniform float caus_proy_manchas_escala = 0.28; // ciclos por u de esas manchas
uniform float caus_proy_onda = 0.8;            // cuánto desplazan la red las olas de encima (u por unidad de inclinación y por u de agua, hasta 1 u)
uniform float caus_proy_lados = 0.5;           // fuerza en las caras verticales respecto a las que miran arriba
uniform float caus_proy_hondo = 2.0;           // u bajo la lámina a partir de las que ya no llegan (se apagan desde la mitad)
uniform vec2 caus_proy_luz = vec2(0.02, 0.09); // luminancia del fondo visto: por debajo de x es sombra (nada), desde y luz entera (solo lo muy oscuro: el lecho de cantos ya es oscuro y está al sol)
uniform float caus_proy_suma = 0.12;           // parte de la luz que se SUMA (blanca cálida, no turquesa), para que se lea sobre un fondo oscuro; el resto multiplica

// Hash ENTERO por celda (dos valores 0-1). El de fract de productos amplifica diferencias de redondeo de la GPU: la misma celda, vista
// desde dos píxeles vecinos en vueltas distintas del bucle, salía con otro centro y la red quedaba cortada en rectas.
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

// Ruido suave (0-1) con el mismo hash entero: decide dónde hay manchas de luz.
float caus_ruido(vec2 p) {
	vec2 pf = floor(p);
	ivec2 i = ivec2(pf);
	vec2 f = p - pf;
	f = f * f * (3.0 - 2.0 * f);
	float a = caus_hash2(i).x;
	float b = caus_hash2(i + ivec2(1, 0)).x;
	float c = caus_hash2(i + ivec2(0, 1)).x;
	float d = caus_hash2(i + ivec2(1, 1)).x;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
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

// Una línea de luz: un núcleo nítido y un halo suave alrededor (caus_proy_halo), para que se lea a la distancia de la cámara del juego
// sin ser un trazo de rotulador.
float caus_linea(float d, float ancho) {
	return (1.0 - smoothstep(0.0, ancho, d)) + caus_proy_halo * (1.0 - smoothstep(0.0, ancho * 3.5, d));
}

// Dos redes que se cruzan; donde coinciden, más luz (como las líneas que se juntan en el fondo de una piscina).
float caus_red(vec2 q, float t, float ancho) {
	float a1 = caus_linea(caus_arista(q / caus_proy_escala + vec2(t * 0.15, -t * 0.1), t), ancho);
	float a2 = caus_linea(caus_arista(q / (caus_proy_escala * 0.73) + vec2(-t * 0.12, t * 0.17) + 3.7, t * 1.3 + 1.7), ancho * 1.2);
	return clamp(a1 * 0.7 + a2 * 0.5 + a1 * a2 * 0.5, 0.0, 1.0);
}

// Intensidad (0-1) de la luz concentrada en el punto `geo` (mundo) visto bajo el agua, con normal `n`, `columna` u de agua encima y la
// inclinación del agua de encima `incl` (nm.xz). `t_s` = TIME. Quien llama multiplica el fondo: fondo × (1 + color × esto × caus_proy × sol).
float causticas_luz(vec3 geo, vec3 n, float columna, vec2 incl, float t_s) {
	if (caus_proy <= 0.0 || columna <= 0.0) {
		return 0.0;
	}
	float t = t_s * caus_proy_vel * 6.0;
	vec2 desvio = incl * min(columna, 1.0) * caus_proy_onda;
	float ancho = caus_proy_fino + columna * caus_proy_borroso;
	float arriba = smoothstep(0.35, 0.75, abs(n.y));
	float c = 0.0;
	if (arriba > 0.01) {
		c += caus_red(geo.xz + desvio, t, ancho) * arriba;
	}
	if (arriba < 0.99) {
		vec2 lado = abs(n.x) > abs(n.z) ? geo.zy : geo.xy;
		c += caus_red(lado + desvio, t, ancho) * (1.0 - arriba) * caus_proy_lados;
	}
	// Manchas: un ruido grande que se desliza despacio deja zonas con luz y zonas casi sin ella.
	float m = caus_ruido(geo.xz * caus_proy_manchas_escala + vec2(t * 0.05, t * 0.03)) * 0.65
			+ caus_ruido(geo.xz * caus_proy_manchas_escala * 2.1 - vec2(t * 0.04, -t * 0.06) + 5.3) * 0.35;
	float manchas = mix(1.0, smoothstep(0.35, 0.7, m), caus_proy_manchas);
	float hay = smoothstep(0.02, 0.10, columna);                                       // sin agua encima no hay nada que concentre la luz
	float borrosa = 1.0 / (1.0 + columna * caus_proy_borroso * 8.0);                    // más agua: más ancha y más floja
	float lejos = 1.0 - smoothstep(caus_proy_hondo * 0.5, caus_proy_hondo, columna);
	return c * manchas * hay * borrosa * lejos;
}
