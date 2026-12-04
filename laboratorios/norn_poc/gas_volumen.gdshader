shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled;
// Volumen analítico de prueba, sin campo 3D de gas. La cantidad procede del
// modelo; el ruido solo dibuja detalle. Rayo paralelo para cámara ortogonal.
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 color_gas : source_color = vec4(0.72, 0.87, 0.9, 1.0);
uniform float cantidad = 1.0;
uniform float reloj = 0.0;
uniform bool ortografica = true;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	mat4 inversa_modelo = inverse(MODEL_MATRIX);
	vec3 camara = (inversa_modelo * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
	vec3 direccion = normalize(local - camara);
	vec3 inicio = camara;
	if (ortografica) {
		direccion = normalize((inversa_modelo * vec4(-INV_VIEW_MATRIX[2].xyz, 0.0)).xyz);
		inicio = local - direccion * 4.0;
	}
	vec3 segura = mix(vec3(0.00001), direccion, greaterThan(abs(direccion), vec3(0.00001)));
	vec3 t0 = (vec3(-0.5) - inicio) / segura;
	vec3 t1 = (vec3(0.5) - inicio) / segura;
	vec3 cerca = min(t0, t1);
	vec3 lejos = max(t0, t1);
	float entra = max(0.0, max(cerca.x, max(cerca.y, cerca.z)));
	float sale = min(lejos.x, min(lejos.y, lejos.z));
	float raw = textureLod(profundidad, SCREEN_UV, 0.0).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = raw * 2.0 - 1.0;
#endif
	vec4 fondo = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float profundidad_fondo = -fondo.z / fondo.w;
	float paso = max(0.0, sale - entra) / 16.0;
	float paso_mundo = length((MODEL_MATRIX * vec4(direccion * paso, 0.0)).xyz);
	float alfa = 0.0;
	for (int i = 0; i < 16; i++) {
		vec3 p = inicio + direccion * (entra + (float(i) + 0.5) * paso);
		vec3 mundo = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
		float distancia_vista = -(VIEW_MATRIX * vec4(mundo, 1.0)).z;
		if (distancia_vista > profundidad_fondo) { break; }
		float radio = length(p * vec3(2.0, 2.4, 2.0));
		float forma = 1.0 - smoothstep(0.45, 1.0, radio);
		float detalle = 0.72 + 0.28 * sin(mundo.x * 3.1 + reloj) * sin(mundo.y * 4.0 - reloj * 0.6 + mundo.z);
		float a = 1.0 - exp(-forma * detalle * cantidad * paso_mundo * 1.5);
		alfa += (1.0 - alfa) * a;
		if (alfa > 0.97) { break; }
	}
	ALBEDO = color_gas.rgb;
	ALPHA = clamp(alfa, 0.0, 0.9);
}
