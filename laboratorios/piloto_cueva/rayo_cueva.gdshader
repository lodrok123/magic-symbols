shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Haz de un pozo de luz de la cueva (piloto de cueva V1): un cono que se ve más por el centro que por el canto y se apaga hacia el suelo.

uniform vec3 color = vec3(0.8, 0.92, 1.0);
uniform float fuerza = 0.1;
uniform float altura = 9.0;

varying float alto;

void vertex() {
	alto = VERTEX.y / altura + 0.5;      // 1 arriba, 0 en el suelo
}

void fragment() {
	float frente = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float caida = mix(0.18, 1.0, alto) * smoothstep(0.0, 0.12, alto);
	ALBEDO = color;
	ALPHA = clamp(fuerza * frente * caida, 0.0, 1.0);
}
