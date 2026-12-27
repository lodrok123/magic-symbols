shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// ESTELAS DE LA ONDA: velos translúcidos en arco (radio 1, cabeza en UV.y = 1). Canto exterior (UV.x = 1) definido, canto interior que se deshace hacia dentro y
// tres hebras claras que corren a lo largo. Más apagadas que el sello. Sin recortes duros: la cola se apaga antes de quedar más fina que un píxel.
uniform vec3 c_sombra : source_color;
uniform vec3 c_esmeralda : source_color;
uniform vec3 c_hoja : source_color;
uniform vec3 c_luz : source_color;
uniform float ancho_k = 1.0;        // estrecha la cinta hacia su eje sin cambiar el radio del arco
uniform float erosion = 0.0;
uniform float opacidad = 0.85;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float r = length(VERTEX.xz);
	VERTEX.xz *= (1.0 + (r - 1.0) * ancho_k) / max(r, 0.001);
	VERTEX.y *= ancho_k * 0.35;
}

// una hebra en la altura `en` de la cinta, con el ancho nunca por debajo de un píxel largo
float hebra(float x, float u, float en, float fase) {
	float c = en + 0.035 * sin(u * 11.0 - TIME * 5.0 + fase);
	float px = fwidth(x);
	float g = max(0.028, px * 1.1);
	float trozo = smoothstep(0.30, 0.75, ruido(vec2(u * 7.0 - TIME * 2.6 + fase, fase)));
	return (1.0 - smoothstep(g * 0.35, g + px, abs(x - c))) * trozo;
}

void fragment() {
	float x = UV.x;
	float u = UV.y;
	float veta = ruido(vec2(u * 9.0 - TIME * 2.0, x * 5.0)) * 0.65 + ruido(vec2(u * 23.0 - TIME * 3.5, x * 9.0)) * 0.35;
	float fuera = 1.0 - smoothstep(0.93, 1.0, x);                             // canto exterior definido
	float dentro = smoothstep(0.0, 0.62, x - (veta - 0.5) * 0.75 - erosion * 0.6);   // hacia dentro se deshace
	float cola = smoothstep(0.04, 0.48, u - erosion * 0.45);
	float punta = 1.0 - smoothstep(0.93, 1.0, u);
	float filo = smoothstep(0.76, 0.90, x) * fuera;
	float h = max(hebra(x, u, 0.74, 0.0), max(hebra(x, u, 0.50, 2.3) * 0.8, hebra(x, u, 0.30, 4.6) * 0.55));
	vec3 col = mix(c_sombra, c_esmeralda, smoothstep(0.05, 0.55, x));
	col = mix(col, c_hoja, filo * 0.75);
	col = mix(col, c_luz, h * 0.85);
	float al = dentro * fuera * (0.18 + 0.20 * veta) + filo * 0.20 + h * 0.62 * smoothstep(0.0, 0.2, x);
	ALBEDO = col;
	ALPHA = clamp(al * opacidad * cola * punta, 0.0, 1.0);
}
