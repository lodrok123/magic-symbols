shader_type spatial;

// 12/12/2026 (Pablo: «mejora los interiores para hacerlos más variados, ahora mismo cromáticamente solo hay marrón y satura»).
// Muros de la Torre Verde por dentro: zócalo de sillares de granito (el de la fachada, percentiles 15 y 85 de sus píxeles grises,
// aclarados un poco para que se lea a la sombra) y encima un encalado con el color de cada planta. La cal se desconcha a trozos y deja ver
// la piedra. Con `losas` el material es un enlosado de granito para el suelo (la planta baja).
// Cada planta tiene su .tres (muro_torre_<planta>.tres): ahí se cambian los colores sin tocar el shader.

uniform vec3 cal : source_color = vec3(0.86, 0.81, 0.70);
uniform vec3 granito_oscuro : source_color = vec3(0.33, 0.32, 0.30);
uniform vec3 granito_claro : source_color = vec3(0.53, 0.50, 0.46);
uniform vec3 mortero : source_color = vec3(0.24, 0.23, 0.21);
// Altura del zócalo de piedra sobre el suelo de la planta (m).
uniform float alto_zocalo = 0.62;
// Cuánta piedra asoma por la cal (0 = nada, 0,5 = mucha).
uniform float desconchado : hint_range(0.0, 0.6) = 0.18;
// Y del suelo de la sala en el mundo. La pone interior_torre.gd al montar (en el editor la sala está en 0).
uniform float suelo_y = 0.0;
uniform bool losas = false;

varying vec3 punto_mundo;
varying vec3 normal_mundo;

void vertex() {
	punto_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float azar(vec2 celda) {
	return fract(sin(dot(celda, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 celda = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(
		mix(azar(celda), azar(celda + vec2(1.0, 0.0)), f.x),
		mix(azar(celda + vec2(0.0, 1.0)), azar(celda + vec2(1.0)), f.x), f.y);
}

float manchas(vec2 p) {
	return 0.55 * ruido(p) + 0.3 * ruido(p * 2.7 + 3.1) + 0.15 * ruido(p * 7.3 + 9.4);
}

// Sillares a soga: piedra con su tono, grano fino y llaga de mortero.
vec3 sillares(vec2 p, vec2 tam) {
	float hilera = floor(p.y / tam.y);
	vec2 q = (p + vec2(mod(hilera, 2.0) * tam.x * 0.5, 0.0)) / tam;
	vec2 dentro = fract(q);
	vec2 borde = min(dentro, 1.0 - dentro) * tam;
	float distancia = min(borde.x, borde.y);
	float tono = 0.55 * azar(floor(q)) + 0.3 * ruido(p * 9.0) + 0.15 * ruido(p * 31.0);
	vec3 piedra = mix(granito_oscuro, granito_claro, tono);
	float junta = smoothstep(0.008, 0.03, distancia);
	return mix(mortero, piedra, junta);
}

vec3 muro(vec2 p, float h) {
	vec3 piedra = sillares(p, vec2(0.62, 0.31));
	if (h < alto_zocalo) {
		return piedra;
	}
	float m = manchas(p * vec2(1.6, 2.2));
	// La cal: casi lisa, con un velo más oscuro abajo (polvo) y manchas suaves.
	vec3 encalado = cal * (0.9 + 0.12 * m);
	encalado *= mix(0.86, 1.0, smoothstep(alto_zocalo, alto_zocalo + 0.5, h));
	// Donde la cal se ha caído asoma la piedra, con el borde suave y aún con restos de blanco (no un agujero negro).
	float pelado = smoothstep(1.0 - desconchado, 1.0 - desconchado + 0.1, m);
	vec3 color = mix(encalado, mix(piedra, encalado, 0.35), pelado);
	// Remate del zócalo: una banda de piedra un poco más oscura.
	float remate = 1.0 - smoothstep(0.0, 0.05, h - alto_zocalo);
	return mix(color, granito_oscuro * 0.85, remate);
}

void fragment() {
	vec3 n = normalize(normal_mundo);
	vec3 a = abs(n);
	float h = punto_mundo.y - suelo_y;
	vec3 color;
	if (losas) {
		color = sillares(punto_mundo.xz, vec2(0.92, 0.62));
	} else if (a.y > 0.7) {
		// La cara de arriba de los muros (se ve desde la cámara): cal más apagada.
		color = cal * 0.72;
	} else if (a.x > a.z) {
		color = muro(vec2(punto_mundo.z, h), h);
	} else {
		color = muro(vec2(punto_mundo.x, h), h);
	}
	ALBEDO = color;
	ROUGHNESS = 0.92;
}
