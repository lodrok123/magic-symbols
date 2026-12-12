shader_type spatial;

// 12/12/2026: alfombras de lana de la Torre Verde, para que las plantas no sean solo madera. Van sobre una caja plana (BoxMesh 1×1×1
// escalada): el dibujo se mide en metros con la escala del nodo, así que una alfombra larga no estira la cenefa.
// Colores apagados (lana teñida), cada planta con los suyos en su .tres.

uniform vec3 fondo : source_color = vec3(0.50, 0.20, 0.16);
uniform vec3 cenefa : source_color = vec3(0.86, 0.78, 0.60);
uniform vec3 dibujo : source_color = vec3(0.24, 0.27, 0.36);
// Ancho de la cenefa (m).
uniform float ancho_cenefa = 0.16;
// Rombos del centro por metro.
uniform float rombos = 1.6;

varying vec2 local;
varying vec2 tam;

void vertex() {
	tam = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	local = VERTEX.xz * tam;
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

void fragment() {
	vec2 medio = tam * 0.5;
	// Distancia al borde de la alfombra, en metros.
	vec2 al_borde = medio - abs(local);
	float borde = min(al_borde.x, al_borde.y);
	vec3 color = fondo;
	// Rombos del campo.
	vec2 r = abs(fract(local * rombos) - 0.5);
	float rombo = step(r.x + r.y, 0.28) - step(r.x + r.y, 0.16);
	color = mix(color, dibujo, rombo * step(ancho_cenefa + 0.08, borde));
	// Cenefa con una línea del dibujo dentro.
	float en_cenefa = 1.0 - step(ancho_cenefa, borde);
	color = mix(color, cenefa, en_cenefa);
	float linea = step(ancho_cenefa * 0.4, borde) * (1.0 - step(ancho_cenefa * 0.62, borde));
	color = mix(color, dibujo, linea);
	// Ribete oscuro en el canto.
	color *= mix(0.72, 1.0, smoothstep(0.0, 0.03, borde));
	// Lana: grano fino.
	color *= 0.9 + 0.12 * ruido(local * 60.0) + 0.05 * ruido(local * 7.0);
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
