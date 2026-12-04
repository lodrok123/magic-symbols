shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
// Ensayo original para Godot: onda en coordenadas mundiales y normal de
// sus derivadas. El reloj lo manda el laboratorio para poder pausar el A/B.
uniform float reloj = 0.0;
uniform bool corregir_normal = true;
uniform bool mostrar_normales = false;
uniform vec4 color_agua : source_color = vec4(0.13, 0.61, 0.67, 1.0);
varying vec3 posicion_mundo;

void vertex() {
	vec2 p = VERTEX.xz;
	float a = dot(p, vec2(1.1, 0.75)) + reloj * 0.8;
	float b = dot(p, vec2(-0.65, 1.25)) - reloj * 0.62;
	float fuerza = 0.055 * pow(max(NORMAL.y, 0.0), 2.0);
	VERTEX.y += fuerza * (0.65 * sin(a) + 0.35 * sin(b));
	if (corregir_normal) {
		vec2 pendiente = fuerza * (0.65 * cos(a) * vec2(1.1, 0.75) + 0.35 * cos(b) * vec2(-0.65, 1.25));
		NORMAL = normalize(NORMAL - vec3(pendiente.x, 0.0, pendiente.y));
	}
	posicion_mundo = VERTEX;
}

void fragment() {
	float espuma = smoothstep(0.82, 0.98, UV.x);
	float veta = 0.5 + 0.5 * sin(posicion_mundo.x * 2.2 + posicion_mundo.z * 3.1 + reloj);
	ALBEDO = mix(color_agua.rgb * (0.88 + 0.12 * veta), vec3(0.78, 0.95, 0.92), espuma * 0.65);
	ROUGHNESS = 0.23;
	SPECULAR = 0.65;
	if (mostrar_normales) {
		ALBEDO = NORMAL * 0.5 + 0.5;
		EMISSION = ALBEDO * 0.4;
	}
}
