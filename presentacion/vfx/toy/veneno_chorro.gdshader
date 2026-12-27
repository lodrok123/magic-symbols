shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// SURTIDOR DE GAS de la seta (27/12/2026): encendido junto a las láminas, con degradado, y deshecho en hebras en la punta. La malla (`nubes.py`) va de z=0 (nace) a z=1.
// Por instancia (custom): x = opacidad, y = cuánto se ha deshecho ya, w = semilla.
uniform vec3 luz : source_color;
uniform vec3 medio : source_color;
uniform vec3 sombra : source_color;
uniform vec3 hondo : source_color;
uniform vec3 claro : source_color;

varying vec3 pm;
varying flat vec4 dato;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	pm = VERTEX;
	dato = INSTANCE_CUSTOM;
}

void fragment() {
	float u = clamp(pm.z, 0.0, 1.0);
	float ang = atan(pm.y, pm.x);
	float hebra = ruido(vec2(ang * 3.0 + dato.w * 17.0, u * 3.5 - TIME * 5.0)) * 0.65 + ruido(vec2(ang * 7.0, u * 9.0 - TIME * 8.0)) * 0.35;
	// de cara pesa; el canto del cono se funde
	float frente = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float a = frente * mix(1.0, 0.40, u) * smoothstep(0.0, 0.07, u);
	a *= smoothstep(u * 0.85 - 0.30 + dato.y * 0.7, u * 0.85 + 0.12 + dato.y * 0.7, hebra);
	a *= 0.55 + 0.90 * hebra;
	a *= 1.0 - smoothstep(0.80, 1.0, u);
	vec3 col = mix(claro, luz, smoothstep(0.06, 0.34, u));
	col = mix(col, medio, smoothstep(0.45, 0.95, u));
	col = mix(col, claro, smoothstep(0.62, 0.85, hebra) * (1.0 - u) * 0.6);
	a = clamp(a * dato.x * 1.7, 0.0, 1.0);
	if (a <= 0.008) {
		discard;
	}
	ALBEDO = col;
	ALPHA = a;
}
