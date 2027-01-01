shader_type canvas_item;
render_mode unshaded;
// 22/12/2026 (Pablo: «que el mapa sea natural») · EL MAPA A TINTA Y ACUARELA, sobre la propia página del libro (transparente donde no hay nada dibujado).
// Entra un píxel por casilla (`datos`: r suelo, g agua, b camino, a visto) y se lee con un B-spline y un poco de ruido: así las casillas se funden en
// contornos redondos, sin cuadros. Los árboles, la ruta, los nombres y la jugadora los dibuja encima `pagina_mapa.gd`.

uniform sampler2D datos : filter_linear, repeat_disable;
uniform vec2 casillas = vec2(1.0);      // ancho y alto del mapa, en casillas
uniform vec2 origen = vec2(0.0);        // dónde cae la casilla (0,0), en px de la página
uniform float paso = 13.0;              // px por casilla
uniform vec2 pagina = vec2(764.0, 322.0);
uniform float lomo = 379.0;             // x de la varilla del libro: ahí no se pinta
uniform float hueco = 36.0;             // px que se salta el dibujo al pasar de una hoja a la otra (nada queda debajo de la varilla)
uniform vec2 titulo = vec2(0.0);        // esquina de arriba a la izquierda que se deja libre para el título
uniform int modo = 0;                   // 0 bosque, 1 cueva, 2 ruinas

const vec3 TINTA = vec3(0.24, 0.16, 0.10);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

// B-spline cúbico con cuatro lecturas bilineales.
vec4 leer(vec2 c) {
	vec2 p = c - 0.5;
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 g = 1.0 - f;
	vec2 w0 = g * g * g / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 w3 = f * f * f / 6.0;
	vec2 w2 = 1.0 - w0 - w1 - w3;
	vec2 s0 = w0 + w1;
	vec2 s1 = w2 + w3;
	vec2 a = (i - 0.5 + w1 / s0) / casillas;
	vec2 b = (i + 1.5 + w3 / s1) / casillas;
	return (texture(datos, a) * s0.x + texture(datos, vec2(b.x, a.y)) * s1.x) * s0.y
		+ (texture(datos, vec2(a.x, b.y)) * s0.x + texture(datos, b) * s1.x) * s1.y;
}

// Una línea de pluma donde `v` vale 0. `px` es lo que cambia `v` en un píxel; `ancho`, en px.
float pluma(float v, float px, float ancho) {
	return 1.0 - smoothstep(ancho * 0.5, ancho * 0.5 + 0.9, abs(v) / max(px, 0.03));
}

void poner(inout vec4 base, vec3 color, float alfa) {
	alfa = clamp(alfa, 0.0, 1.0);
	float a = alfa + base.a * (1.0 - alfa);
	base.rgb = a > 0.0 ? (color * alfa + base.rgb * base.a * (1.0 - alfa)) / a : color;
	base.a = a;
}

void fragment() {
	vec2 px = UV * pagina;
	vec2 c = (px - vec2(px.x > lomo ? hueco * 0.5 : -hueco * 0.5, 0.0) - origen) / paso;
	float mano = modo == 2 ? 0.16 : (modo == 1 ? 0.75 : 0.95);       // las ruinas se trazan casi a regla
	vec2 q = c + (vec2(ruido(c * 0.6), ruido(c * 0.6 + 31.0)) - 0.5) * mano + (vec2(ruido(c * 1.9 + 7.0), ruido(c * 1.9 + 53.0)) - 0.5) * mano * 0.35;
	vec4 d = leer(q);
	vec2 al_borde = min(c, casillas - c) + (ruido(c * 0.9 + 17.0) - 0.5) * 1.6;
	float fuera = smoothstep(0.2, 1.3, min(al_borde.x, al_borde.y));
	float grano = ruido(px * 0.045) * 0.6 + ruido(px * 0.17) * 0.4;
	float presion = 0.65 + 0.9 * ruido(px * 0.06 + 11.0);            // la pluma aprieta más o menos

	float suelo = d.r - 0.42;
	float agua = d.g - 0.44;
	float camino = d.b - 0.40;
	float ps = fwidth(suelo);
	float pa = fwidth(agua);
	float pc = fwidth(camino);
	float en_suelo = smoothstep(-0.03, 0.03, suelo);
	float en_agua = smoothstep(-0.03, 0.03, agua);
	float en_camino = smoothstep(-0.05, 0.05, camino) * (1.0 - en_agua);

	vec4 o = vec4(TINTA, 0.0);
	// La masa que no se pisa.
	float masa = 1.0 - en_suelo;
	if (modo == 0) {
		poner(o, vec3(0.36, 0.45, 0.25), masa * (0.20 + 0.20 * grano));
	} else {
		// Rayado de roca pegado al borde: manojos de tres trazos, cada uno en su dirección.
		vec2 z = c * (modo == 2 ? 1.35 : 1.1);
		vec2 iz = floor(z);
		float giro = modo == 2 ? 0.785 : azar(iz) * 3.1416;
		vec2 l = fract(z) - 0.5;
		float r = dot(l, vec2(cos(giro), sin(giro)));
		float raya = 1.0 - smoothstep(0.035, 0.085, abs(fract(r * 3.0 + 0.5) - 0.5) / 3.0);
		float orilla = smoothstep(0.05, 0.16, d.r) * masa;
		poner(o, vec3(0.42, 0.36, 0.30), orilla * 0.20);
		poner(o, TINTA, raya * orilla * 0.55);
	}
	// El suelo: una aguada, más cargada en el borde, como la acuarela al secarse.
	vec3 tierra = modo == 0 ? vec3(0.66, 0.70, 0.40) : vec3(0.70, 0.62, 0.50);
	float carga = 1.0 - smoothstep(0.0, 0.30, suelo);
	poner(o, tierra, en_suelo * ((modo == 0 ? 0.16 : 0.30) + 0.22 * grano + 0.20 * carga));
	// El camino de tierra, con el borde a trazo roto.
	poner(o, vec3(0.80, 0.62, 0.38), en_camino * (0.50 + 0.25 * grano));
	float roto = smoothstep(0.42, 0.52, ruido(px * 0.13 + 71.0));
	poner(o, TINTA, pluma(camino, pc, 1.0) * roto * (1.0 - en_agua) * en_suelo * 0.60);
	// El agua: aguada azul, orilla doble y ondas sueltas.
	float honda = smoothstep(0.0, 0.35, agua);
	poner(o, vec3(0.36, 0.56, 0.68), en_agua * (0.80 - 0.28 * honda + 0.15 * grano));
	float fila = px.y / 6.5 + 0.35 * sin(px.x * 0.33 + floor(px.y / 6.5) * 2.4);
	float onda = (1.0 - smoothstep(0.07, 0.17, abs(fract(fila) - 0.5))) * step(0.60, ruido(vec2(px.x * 0.075, floor(fila) * 5.3)));
	poner(o, vec3(0.16, 0.30, 0.42), onda * smoothstep(0.10, 0.18, agua) * 0.60);
	poner(o, vec3(0.16, 0.28, 0.38), pluma(agua, pa, 1.1 * presion) * 0.85);
	// El contorno de lo que se pisa.
	poner(o, TINTA, pluma(suelo, ps, (modo == 0 ? 1.1 : 1.9) * presion) * (1.0 - en_agua) * (modo == 0 ? 0.60 : 0.92));

	// Lo visto acaba deshilachado, no en un círculo; la tinta no llega al filo de la página ni a la varilla del lomo.
	float visto = smoothstep(0.30, 0.72, d.a + (ruido(c * 1.1 + 5.0) - 0.5) * 0.36);
	vec2 al_filo = min(px, pagina - px) + (ruido(px * 0.05) - 0.5) * 14.0;
	float hoja = smoothstep(2.0, 20.0, min(al_filo.x, al_filo.y));
	float varilla = smoothstep(hueco * 0.5 - 4.0, hueco * 0.5 + 3.0, abs(px.x - lomo));
	vec2 bajo_titulo = px - titulo + (ruido(px * 0.05 + 9.0) - 0.5) * 14.0;
	float rotulo = titulo.x > 0.0 ? smoothstep(0.0, 18.0, max(bajo_titulo.x, bajo_titulo.y)) : 1.0;
	o.a *= visto * hoja * varilla * rotulo * fuera;
	COLOR = o;
}
