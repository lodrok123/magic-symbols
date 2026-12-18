shader_type spatial;

instance uniform bool tablones = true;

// 11/12/2026 (Pablo: «usa una madera que sea correspondiente con la fachada del edificio»). Colores medidos en la textura de la fachada
// (arte/meshy/piezas/torre_verde_sumicio.glb, percentiles 15 y 85 de los píxeles de madera): las TABLAS (suelo, paños) son el castaño
// oscuro de las galerías y lo que va SIN tablones (barandillas, pilares, ventana, balcón) es el naranja de las barandillas de fuera.
// Antes: un pino claro propio (0,36-0,63 lineal) que no salía en la fachada. Se ponen en sRGB (source_color) y se retocan en el .tres.
uniform vec3 tabla_oscura : source_color = vec3(0.271, 0.149, 0.031);
uniform vec3 tabla_clara : source_color = vec3(0.486, 0.286, 0.118);
uniform vec3 baranda_oscura : source_color = vec3(0.580, 0.349, 0.161);
uniform vec3 baranda_clara : source_color = vec3(0.698, 0.443, 0.235);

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

vec3 madera(vec2 p) {
	const vec2 tam_tabla = vec2(1.95, 0.34);
	float hilera = floor(p.y / tam_tabla.y);
	vec2 tabla = (p + vec2(mod(hilera, 3.0) * 0.65, 0.0)) / tam_tabla;
	vec2 dentro = fract(tabla);
	vec2 borde = min(dentro, 1.0 - dentro) * tam_tabla;
	float distancia = min(borde.x, borde.y);
	float ondulacion = ruido(p * vec2(2.0, 6.0));
	float veta = ruido(vec2(p.x * 1.8, p.y * 55.0 + ondulacion * 1.35));
	float tono = 0.48 * veta + 0.22 * ondulacion + 0.30 * (tablones ? azar(floor(tabla)) : 0.55);
	vec3 fibra = tablones ? mix(tabla_oscura, tabla_clara, tono) : mix(baranda_oscura, baranda_clara, tono);
	float junta = tablones ? smoothstep(0.002, 0.015, distancia) : 1.0;
	return mix(fibra * 0.59, fibra, junta);
}

void fragment() {
	vec3 pesos = pow(abs(normalize(normal_mundo)), vec3(6.0));
	pesos /= pesos.x + pesos.y + pesos.z;
	ALBEDO = madera(punto_mundo.zy) * pesos.x
		+ madera(punto_mundo.xz) * pesos.y
		+ madera(punto_mundo.xy) * pesos.z;
	ROUGHNESS = 0.88;
}
