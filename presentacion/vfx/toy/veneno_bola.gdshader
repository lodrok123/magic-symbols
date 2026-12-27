shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_opaque, shadows_disabled;

// BOLA DE GAS del druida (27/12/2026; lámina, viñeta 2): esfera luminosa y translúcida, borde encendido, un remolino claro dentro y silueta apenas irregular.
// parte 0 = la esfera · parte 1 = las llamas de gas de atrás (UV.x = a lo largo).
uniform vec3 luz : source_color;
uniform vec3 medio : source_color;
uniform vec3 sombra : source_color;
uniform vec3 hondo : source_color;
uniform vec3 claro : source_color;
uniform int parte = 0;
uniform float alfa = 1.0;

varying vec3 pm;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.17, 0.23));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	pm = VERTEX;
	if (parte == 0) {
		VERTEX += NORMAL * 0.045 * sin(TIME * 7.0 + VERTEX.x * 5.0 + VERTEX.y * 4.0 + VERTEX.z * 3.0);
	} else {
		float k = UV.x * UV.x;
		VERTEX.x += k * 0.22 * sin(TIME * 11.0 - UV.x * 6.0);
		VERTEX.y += k * 0.18 * sin(TIME * 13.0 - UV.x * 7.0 + 2.0);
	}
}

void fragment() {
	float frente = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 col;
	float a;
	if (parte == 0) {
		// el remolino, pintado en el plano que mira a la cámara para que siempre se lea
		vec3 n = normalize(NORMAL);
		float r = length(n.xy);
		float ang = atan(n.y, n.x);
		float giro = ang * 2.0 + r * 7.5 - TIME * 6.0 + ruido(pm * 2.4 + vec3(0.0, TIME * 1.7, 0.0)) * 3.2;
		float brazo = smoothstep(0.45, 0.95, sin(giro) * 0.5 + 0.5) * smoothstep(0.05, 0.30, r) * (1.0 - smoothstep(0.62, 0.85, r));
		float borde = 1.0 - smoothstep(0.10, 0.62, frente);
		float grano = ruido(pm * 3.2 - vec3(TIME * 2.2, 0.0, TIME));
		col = mix(medio * 0.72, medio, grano);
		col = mix(col, luz, smoothstep(0.55, 0.90, grano) * 0.5);
		col = mix(col, mix(luz, claro, 0.65), brazo);
		col = mix(col, mix(luz, claro, 0.35), borde);
		// brillo de arriba a la izquierda
		col = mix(col, claro, smoothstep(0.965, 0.995, dot(n, normalize(vec3(-0.45, 0.55, 0.70)))) * 0.85);
		a = mix(0.55, 0.97, max(borde, brazo)) * smoothstep(0.0, 0.16, frente + 0.03);
	} else {
		float hebra = ruido(vec3(UV.x * 5.0 - TIME * 9.0, UV.y * 9.0, pm.z));
		col = mix(mix(luz, claro, 0.4), medio, smoothstep(0.15, 0.85, UV.x));
		a = pow(frente, 0.8) * (1.0 - smoothstep(0.45, 1.0, UV.x)) * smoothstep(UV.x * 0.8 - 0.25, UV.x * 0.8 + 0.15, hebra + 0.15) * 0.85;
	}
	if (a * alfa <= 0.01) {
		discard;
	}
	ALBEDO = col;
	ALPHA = clamp(a * alfa, 0.0, 1.0);
}
