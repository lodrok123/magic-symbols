// DESTELLOS DE SOL EN EL AGUA (3/12/2026, decisión de Pablo «Destellos y flotación»).
// Idea tomada del agua «Godot 4 Water test» (IWS); el código es nuestro (aquel no trae licencia).
//
// Qué hace: reparte el agua en celdas (destello_densidad por u). En una parte de ellas (destello_cantidad) hay una chispa:
// un punto o una estrella de cuatro puntas, con su sitio, su parpadeo y una normal propia (la del agua más una inclinación
// al azar). En light() la chispa suma luz del SOL si esa normal refleja el sol hacia la cámara; con destello_sol < 1 se ve
// aunque no lo refleje, para que haya chispas con la cámara fija y cualquier sol. Sin luz direccional (cueva) no hay chispas,
// y la sombra las apaga.
//
// Uso en un shader de agua:
//   1. #include este archivo después de las varyings.
//   2. En fragment(), con `pm` (posición de mundo), `nm` (normal de mundo), la profundidad, el hielo y la espuma:
//        vec4 d_ = destello_fragmento(pm, nm, prof, hielo, espuma, TIME);
//        v_dest_n = normalize((VIEW_MATRIX * vec4(d_.xyz, 0.0)).xyz);  v_dest = d_.w;
//   3. En light():  SPECULAR_LIGHT += destello_luz(v_dest_n, v_dest, VIEW, LIGHT, LIGHT_COLOR, ATTENUATION, LIGHT_IS_DIRECTIONAL);

uniform float destello_fuerza = 1.0;          // 0 = sin destellos; luz que suma una chispa entera (× color del sol)
uniform float destello_densidad = 1.6;        // celdas por u (en cada celda cabe una chispa como mucho)
uniform float destello_cantidad = 0.30;       // fracción de celdas que tienen chispa (0-1)
uniform float destello_tam = 0.20;            // radio de la chispa, en fracción de celda
uniform float destello_estrella = 0.7;        // 0 = punto redondo, 1 = estrella de cuatro puntas
uniform float destello_parpadeo = 0.9;        // ciclos por segundo del parpadeo propio de cada chispa (cada una a su ritmo, ±30 %)
uniform float destello_pico = 10.0;           // lo breve que es cada encendido: más alto = encendidas menos rato
uniform float destello_inclina = 0.30;        // cuánto inclina cada celda su normal al azar (rad aprox.): más = las olas las encienden en más sitios
uniform float destello_nitidez = 220.0;       // exponente del reflejo del sol: más alto = solo las que lo reflejan de verdad
uniform float destello_sol = 0.6;             // 0 = se encienden aunque no reflejen el sol (estilizado), 1 = solo si lo reflejan (físico)
uniform float destello_deriva = 0.04;         // u/s que se desliza la red de chispas (con destello_dir_deriva)
uniform vec2 destello_dir_deriva = vec2(0.8, 0.6);
uniform float destello_prof_min = 0.06;       // por debajo de esta profundidad (u) no hay chispas (lámina de suelo mojado)
uniform vec3 destello_color : source_color = vec3(0.92, 1.0, 1.0);     // blanco con un punto turquesa (paleta del agua; nunca amarillo)

varying float v_dest;        // 0-1: cuánto brilla la chispa de este píxel (forma × parpadeo × máscaras)
varying vec3 v_dest_n;       // normal propia de la chispa, en espacio de vista (la usa light)

// Hash entero (sin senos: no se rompe con coordenadas grandes). Devuelve cuatro valores 0-1 por celda.
vec4 destello_hash4(vec2 c) {
	uvec2 q = uvec2(ivec2(c) + ivec2(32768));
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	uvec4 v = uvec4(h, h * 747796405u, h * 2891336453u, h * 1181783497u);
	v = (v ^ (v >> 15u)) * 2654435769u;
	v = v ^ (v >> 13u);
	return vec4(v & uvec4(0xFFFFu)) / 65535.0;
}

// xyz = normal de mundo de la chispa, w = cuánto brilla (0 = nada).
vec4 destello_fragmento(vec3 pm, vec3 nm, float prof, float hielo_, float espuma_, float t) {
	if (destello_fuerza <= 0.0) return vec4(nm, 0.0);
	vec2 q = pm.xz * destello_densidad + normalize(destello_dir_deriva) * destello_deriva * destello_densidad * t;
	float brillo_ = 0.0;
	vec3 n_mejor = nm;
	// La chispa puede asomar a la celda vecina (estrella larga): se miran las 4 celdas más cercanas.
	vec2 base = floor(q - 0.5);
	for (int j = 0; j < 2; j++) {
		for (int i = 0; i < 2; i++) {
			vec2 cc = base + vec2(float(i), float(j));
			vec4 r = destello_hash4(cc);
			vec4 r2 = destello_hash4(cc + vec2(71.0, 13.0));
			if (r2.x > destello_cantidad) continue;
			vec2 centro = cc + 0.2 + 0.6 * r.xy;
			vec2 d = q - centro;
			float fase = 6.2831853 * (t * destello_parpadeo * (0.7 + 0.6 * r2.y) + r.z);
			float pulso = pow(0.5 + 0.5 * sin(fase), destello_pico);
			float s = destello_tam * (0.55 + 0.45 * pulso);
			float punto = 1.0 - smoothstep(0.0, s, length(d));
			punto *= punto;
			// Estrella de cuatro puntas, girada al azar entre 0 y 45° (no todas iguales).
			float ang = r.w * 0.785398;
			vec2 dr = vec2(cos(ang) * d.x - sin(ang) * d.y, sin(ang) * d.x + cos(ang) * d.y);
			float brazo_x = (1.0 - smoothstep(0.0, s * 0.16, abs(dr.y))) * (1.0 - smoothstep(0.0, s * 2.2, abs(dr.x)));
			float brazo_y = (1.0 - smoothstep(0.0, s * 0.16, abs(dr.x))) * (1.0 - smoothstep(0.0, s * 2.2, abs(dr.y)));
			float estrella = max(punto, max(brazo_x, brazo_y));
			float forma = mix(punto, estrella, destello_estrella) * pulso;
			if (forma > brillo_) {
				brillo_ = forma;
				vec2 incl = (vec2(r2.z, r2.w) * 2.0 - 1.0) * destello_inclina;
				n_mejor = normalize(nm + vec3(incl.x, 0.0, incl.y));
			}
		}
	}
	float mascara = smoothstep(destello_prof_min, destello_prof_min * 2.5, prof) * (1.0 - hielo_) * (1.0 - clamp(espuma_ * 1.5, 0.0, 1.0));
	return vec4(n_mejor, brillo_ * mascara * destello_fuerza);
}

vec3 destello_luz(vec3 n_vista, float m, vec3 V, vec3 L, vec3 color_luz, float aten, bool direccional) {
	if (!direccional || m <= 0.0) return vec3(0.0);
	vec3 h = normalize(V + L);
	float al = pow(max(dot(normalize(n_vista), h), 0.0), destello_nitidez);
	return destello_color * color_luz * aten * m * mix(1.0, al, destello_sol);
}
