// TRAMPA DEL GLIFO DE SUELO · piezas comunes de las versiones de fuego y agua.
// Se dibuja en una CAJA que rodea la casilla y se proyecta leyendo la profundidad: pinta el suelo liso y las briznas bajas (hasta ~0,25 u),
// desvaneciendo con la altura, sin descartar por la normal (las briznas son casi verticales). Lo que hay delante y queda fuera de la casilla no se toca.
// El dibujo se toma donde el rayo de la cámara cruza el plano del suelo (no donde está la brizna): la runa se ve sin deformar sobre la hierba.
// Las piernas de quien esté encima NO se tiñen: el nodo pasa en `cuerpos` dónde están (pies y radio) y ahí solo se pinta el suelo.
// Coordenadas del dibujo: `q` en lados de la trampa (0 = centro, ±0,5 = borde), -z (arriba de la runa) hacia el fondo, como el PlaneMesh de la versión actual.

uniform sampler2D prof : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D runa_sd : filter_linear, repeat_disable;   // distancia con signo a la runa (en lados; negativa dentro)
uniform float lado = 1.84;          // lado de la trampa (u)
uniform int version = 0;            // 0 runa viva · 1 suelo abierto · 2 onda
uniform float nace = 1.0;           // 0 → 1 al plantarse
uniform float vida = 1.0;           // 1 → 0 al caducar o al gastarse
uniform float disparo = -1.0;       // 0 → 1 mientras se dispara; < 0 = esperando
uniform float semilla = 0.0;
uniform vec4 cuerpos[6];             // xyz = pies (mundo), w = radio (0 = hueco libre)
uniform float alto_suelo = 0.14;    // lo que el centro de la caja queda sobre el suelo

float azar(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float ruido(vec2 p) {
	vec2 a = floor(p);
	vec2 b = fract(p);
	b = b * b * (3.0 - 2.0 * b);
	return mix(mix(azar(a), azar(a + vec2(1.0, 0.0)), b.x), mix(azar(a + vec2(0.0, 1.0)), azar(a + vec2(1.0)), b.x), b.y);
}

// Distancia con signo a la runa en el punto `q`.
float runa(vec2 q) {
	vec2 uv = q + 0.5;
	vec2 dentro = clamp(uv, vec2(0.0), vec2(1.0));
	return texture(runa_sd, dentro).r + length(uv - dentro);
}

float relleno(float d, float filo) {
	return 1.0 - smoothstep(-filo, filo, d);
}

// Capa `b` (color + alfa) encima de lo que lleva `a`.
vec4 encima(vec4 a, vec3 col, float alfa) {
	float t = alfa + a.a * (1.0 - alfa);
	if (t <= 0.0001) {
		return a;
	}
	return vec4((col * alfa + a.rgb * a.a * (1.0 - alfa)) / t, t);
}

// Reconstruye el punto: `q` = dónde se lee el dibujo, devuelve el peso (altura y límite de la casilla). `limite` en lados.
float punto(vec2 suv, mat4 inv_proj, mat4 inv_view, mat4 modelo, vec3 ojo, bool orto, float limite, out vec2 q) {
	float d = texture(prof, suv).r;
	vec4 v = inv_proj * vec4(suv * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	vec3 mundo = (inv_view * vec4(v.xyz, 1.0)).xyz;
	// Todo en el espacio de la TRAMPA: en una rampa la caja va inclinada con el suelo y aquí el suelo sigue siendo un plano.
	mat4 local = inverse(modelo);
	vec3 lp = (local * vec4(mundo, 1.0)).xyz;
	float h = lp.y + alto_suelo;
	vec3 rayo = orto ? normalize(-inv_view[2].xyz) : normalize(mundo - ojo);
	rayo = mat3(local) * rayo;
	vec3 plano = lp;
	if (rayo.y < -0.05) {
		plano = lp + rayo * ((-alto_suelo - lp.y) / rayo.y);
	}
	q = plano.xz / lado;
	vec2 r = abs(lp.xz / lado);
	float cerca = 1.0 - smoothstep(limite - 0.03, limite, max(r.x, r.y));
	float alto = 1.0 - smoothstep(0.15, 0.33, h);
	for (int i = 0; i < 6; i++) {
		if (cuerpos[i].w > 0.0) {
			float dentro = 1.0 - smoothstep(cuerpos[i].w * 0.85, cuerpos[i].w, length(mundo.xz - cuerpos[i].xz));
			alto *= 1.0 - dentro * smoothstep(0.006, 0.022, mundo.y - cuerpos[i].y);
		}
	}
	return cerca * alto * step(-0.2, h);
}

// Cuánta luz tiene lo que hay debajo: la trampa no brilla de noche donde no es brasa, y conserva el relieve de las briznas.
float luz_debajo(vec2 suv) {
	float l = dot(texture(pantalla, suv).rgb, vec3(0.2126, 0.7152, 0.0722));
	return clamp(0.16 + l * 4.2, 0.16, 1.05);
}
