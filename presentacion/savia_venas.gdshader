// Vetas de SAVIA DE GIAMONIOS sobre una raíz (7/12/2026, identidad de la Cueva de Terra Fina). Va como material_overlay: suma luz
// solo en unas vetas finas que corren a lo largo de la raíz (ruido «de cresta» en el espacio del mundo, estirado en `estira`), con un
// latido lento que sube y baja por la raíz. Colores de la savia del 24/11: granate apagado y vetas de oro. Sin chispas ni llama: no es fuego.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 savia : source_color = vec3(0.64, 0.14, 0.18);   // #A3242E (en pantalla, con blend_add, sale más claro: se baja con `fuerza`)
uniform vec3 oro : source_color = vec3(0.85, 0.65, 0.36);     // #D9A55B
uniform float fuerza = 0.9;
uniform float escala = 2.2;            // vetas por unidad
uniform vec3 estira = vec3(1.0, 0.35, 1.0);   // el ruido se estira en Y: las vetas bajan por la raíz
uniform float grosor = 0.035;           // ancho de la veta (0-1 de la cresta)
uniform float latido = 0.9;            // velocidad del latido (1/s)
uniform float latido_minimo = 0.35;

varying vec3 p_mundo;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ruido(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i + vec3(0, 0, 0)), hash(i + vec3(1, 0, 0)), f.x),
	               mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
	           mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
	               mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	p_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 q = p_mundo * escala * estira;
	float n = ruido(q) * 0.65 + ruido(q * 2.1 + 7.3) * 0.35;
	float cresta = 1.0 - abs(n * 2.0 - 1.0);
	float veta = smoothstep(1.0 - grosor, 1.0 - grosor * 0.35, cresta);
	float motas = step(0.985, ruido(p_mundo * 9.0)) * veta;
	float pulso = latido_minimo + (1.0 - latido_minimo) * (0.5 + 0.5 * sin(TIME * latido * 6.2832 - p_mundo.y * 1.4 + p_mundo.x * 0.3));
	vec3 c = savia * veta * pulso + oro * motas * 0.8;
	ALBEDO = c * fuerza;
}
