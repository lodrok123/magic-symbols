shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// PIEZAS DE NATURALEZA DEL CHAMÁN (hojas, helechos, brotes, zarcillos, flores, cruces, volutas): luz propia en tres tonos con paso blando, haz y envés distintos,
// crecen de la raíz a la punta (UV.y), se marchitan doblándose, se deshacen por erosión y se queman en rojo-naranja. Los colores llegan de `natura_paleta.gd`.
// COLOR de la malla: R tono pintado · G materia (0 hoja · .25 tallo · .5 pétalo · .75 botón · 1 cruz) · A radio del tallo / 0.1.
uniform vec3 c_sombra : source_color;
uniform vec3 c_esmeralda : source_color;
uniform vec3 c_hoja : source_color;
uniform vec3 c_luz : source_color;
uniform vec3 c_crema : source_color;
uniform vec3 c_oro : source_color;
uniform vec3 c_enves : source_color;
uniform vec3 c_tallo_sombra : source_color;
uniform vec3 c_tallo : source_color;
uniform vec3 c_tallo_luz : source_color;
uniform vec3 c_menta_sombra : source_color;
uniform vec3 c_menta : source_color;
uniform vec3 c_menta_luz : source_color;
uniform vec3 c_fuego : source_color;
uniform vec3 c_brasa : source_color;
uniform vec3 c_ceniza : source_color;
uniform float crece = 1.0;
uniform float marchito = 0.0;
uniform float erosion = 0.0;
uniform float quema = 0.0;
uniform float brillo = 0.0;
uniform float grano = 7.0;               // tamaño de las mordidas de la erosión y la quema
uniform bool por_instancia = false;       // MultiMesh: crece, marchito, erosión y quema en INSTANCE_CUSTOM

varying vec4 masc;
varying vec4 vida;
varying vec3 objeto;

float azar(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(azar(i), azar(i + vec3(1, 0, 0)), f.x), mix(azar(i + vec3(0, 1, 0)), azar(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(azar(i + vec3(0, 0, 1)), azar(i + vec3(1, 0, 1)), f.x), mix(azar(i + vec3(0, 1, 1)), azar(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	masc = COLOR;
	vida = por_instancia ? INSTANCE_CUSTOM : vec4(crece, marchito, erosion, quema);
	objeto = VERTEX;
	if (masc.g > 0.15 && masc.g < 0.4) {
		// el tallo que crece acaba en punta: se estrecha hacia su eje junto al frente, sin estirar nada
		VERTEX -= NORMAL * masc.a * 0.1 * smoothstep(vida.x - 0.20, vida.x, UV.y) * step(vida.x, 0.999);
	}
	if (vida.y > 0.0) {
		// marchitarse: se vence hacia el suelo, más cuanto más lejos de la raíz
		float a = vida.y * 1.5 * UV.y;
		float y = VERTEX.y;
		float z = VERTEX.z;
		VERTEX.y = y * cos(a) - abs(z) * sin(a) * 0.3;
		VERTEX.z = z + y * sin(a) * 0.7;
	}
}

vec3 tres(vec3 a, vec3 b, vec3 c, float t) {
	return mix(mix(a, b, smoothstep(0.10, 0.48, t)), c, smoothstep(0.62, 0.98, t));
}

void fragment() {
	if (UV.y > vida.x + 0.002) {
		discard;
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float luz = smoothstep(-0.35, 0.95, dot(n, normalize(vec3(-0.40, 0.78, 0.48))));
	float t = clamp(masc.r * 0.66 + luz * 0.52 - 0.10, 0.0, 1.0);
	float m = masc.g;
	vec3 col;
	if (m > 0.9) {
		col = tres(c_menta_sombra, c_menta, c_menta_luz, clamp(t * 1.15, 0.0, 1.0));
		float borde = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
		col = mix(col, c_menta_luz, borde * 0.45);
	} else if (m > 0.6) {
		col = tres(c_oro * 0.55, c_oro, c_crema, t);
	} else if (m > 0.4) {
		col = tres(mix(c_enves, c_crema, 0.35), c_crema * 0.93, c_crema * 1.04, t);
	} else if (m > 0.15) {
		col = tres(c_tallo_sombra, c_tallo, c_tallo_luz, t);
	} else {
		col = tres(c_sombra, mix(c_esmeralda, c_hoja, 0.62), c_luz, t);
		if (!FRONT_FACING) {
			col = mix(col, c_enves * (0.55 + 0.65 * t), 0.55);
		}
	}
	col *= 1.0 + brillo;
	if (vida.y > 0.0) {
		col = mix(col, col * vec3(0.62, 0.52, 0.30), vida.y);
	}
	float r = ruido(objeto * grano) * 0.75 + ruido(objeto * grano * 2.4) * 0.25;
	if (vida.z > 0.001) {
		float u = vida.z * 1.1;
		if (r < u - 0.05) {
			discard;
		}
		col = mix(col, c_luz, 1.0 - smoothstep(u - 0.02, u + 0.06, r));
	}
	if (vida.w > 0.001) {
		// quemarse: la brasa avanza desde la punta hacia la raíz y deja ceniza antes de desaparecer
		float f = vida.w * 1.9 - (1.0 - UV.y) * 0.45 - r * 0.45;
		if (f > 0.95) {
			discard;
		}
		col = mix(col, c_fuego, smoothstep(-0.25, 0.08, f));
		col = mix(col, c_brasa * 1.1, smoothstep(0.10, 0.28, f) * (1.0 - smoothstep(0.42, 0.60, f)));
		col = mix(col, c_ceniza, smoothstep(0.55, 0.80, f));
	}
	ALBEDO = col;
}
