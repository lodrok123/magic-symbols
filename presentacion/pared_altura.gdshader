// PARED DE ALTURA (8/12/2026, decisión C de Pablo: «shader y piezas»). Ver docs/CONCEPTO_ALTURAS_2026-12-08.md, 3.3.
// Costado de los cambios de altura (terrazas +1/+2; más adelante fosos y bordes del mapa) y de las piezas que lo visten.
//  · Textura de roca del bioma CON mapa de normales, proyectada en el mundo por los tres ejes (sin UV: vale para la malla quebrada y para las piezas).
//  · Repetición vertical ANCLADA AL NIVEL: `rep_v` = 2 niveles y `y_ancla` = el suelo, así una pared de 1 o 2 niveles nunca corta una fila a medias.
//  · Degradado vertical (COLOR.r = 0 al pie, 1 en la coronación, lo pone ParedAltura3D): pie oscuro y coronación algo más clara.
//  · Macrovariación por ruido del mundo (que diez casillas de pared no sean idénticas) y musgo arriba, donde gotea la terraza.
// Las piezas no traen COLOR: `usa_color` = false y el degradado sale de la altura del mundo (`y_pie`, `alto_pieza`).
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinte : source_color = vec3(1.0);
uniform float brillo = 1.0;
uniform float contraste = 1.0;           // 22/12: 1 = la textura tal cual; más, juntas y manchas más marcadas (el ladrillo de las ruinas)
uniform float rep_h = 2.3;               // u por repetición en horizontal
uniform float rep_v = 2.07;              // u por repetición en vertical (= 2 niveles)
uniform float y_ancla = 1.035;           // y del suelo: ahí empieza una repetición
uniform float fuerza_normal = 1.0;
uniform bool normal_dx = true;           // mapas de normales de Unreal: el verde va al revés
uniform float pie_oscuro = 0.58;         // valor al pie (1 = sin oscurecer)
uniform float pie_alto = 0.40;           // 11/12: en unidades de 2 niveles (0,40 = 0,83 u sobre el pie), igual en paredes de 1 y de 2 niveles
uniform float cima_clara = 1.10;
uniform float var_macro = 0.22;
uniform float escala_macro = 0.35;
uniform vec3 color_musgo : source_color = vec3(0.30, 0.40, 0.16);
uniform float musgo = 0.0;
uniform bool usa_color = true;
uniform float y_pie = 1.035;             // sin COLOR: y del pie de la pieza
uniform float alto_pieza = 2.07;         // sin COLOR: alto en que llega a la coronación
uniform float rugosidad = 0.92;

varying vec3 v_pos;
varying vec3 v_nor;
varying float v_t;      // pie: altura sobre el pie (0 al pie)
varying float v_c;      // coronación: 1 arriba (11/12: con COLOR, por distancia en u a la coronación, no por fracción del alto)

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return ruido(p) * 0.6 + ruido(p * 2.17 + 7.3) * 0.3 + ruido(p * 4.9 + 1.7) * 0.1;
}

vec3 normal_ts(vec2 uv) {
	vec2 xy = texture(tex_normal, uv).rg * 2.0 - 1.0;
	if (normal_dx) {
		xy.y = -xy.y;
	}
	xy *= fuerza_normal;
	return vec3(xy, sqrt(max(0.0, 1.0 - dot(xy, xy))));
}

void vertex() {
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_t = usa_color ? COLOR.r : clamp((v_pos.y - y_pie) / max(alto_pieza, 0.01), 0.0, 1.0);
	v_c = usa_color ? 1.0 - COLOR.g : v_t;
}

void fragment() {
	vec3 N = normalize(v_nor);
	vec3 w = pow(abs(N), vec3(4.0));
	w /= (w.x + w.y + w.z);
	float yv = (v_pos.y - y_ancla) / rep_v;
	vec2 uv_x = vec2(v_pos.z / rep_h, -yv);
	vec2 uv_z = vec2(v_pos.x / rep_h, -yv);
	vec2 uv_y = v_pos.xz / rep_h;
	vec3 alb = texture(tex_albedo, uv_x).rgb * w.x + texture(tex_albedo, uv_y).rgb * w.y + texture(tex_albedo, uv_z).rgb * w.z;
	alb = max(vec3(0.0), (alb - vec3(0.14)) * contraste + vec3(0.14));
	// Normales por los tres ejes, mezcla «whiteout» (la normal del mapa se suma a la de la malla en cada plano).
	vec3 tx = normal_ts(uv_x);
	vec3 ty = normal_ts(uv_y);
	vec3 tz = normal_ts(uv_z);
	tx = vec3(tx.xy + N.zy, abs(tx.z) * N.x);
	ty = vec3(ty.xy + N.xz, abs(ty.z) * N.y);
	tz = vec3(tz.xy + N.xy, abs(tz.z) * N.z);
	vec3 nw = normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	float t = v_t;
	float macro = fbm(vec2(v_pos.x + v_pos.z * 0.71, v_pos.y * 1.6 + v_pos.z * 0.37) * escala_macro);
	vec3 c = alb * tinte * brillo;
	c *= 1.0 + (macro - 0.5) * 2.0 * var_macro;
	c *= mix(pie_oscuro, 1.0, smoothstep(0.0, pie_alto, t));
	c *= mix(1.0, cima_clara, smoothstep(0.72, 1.0, v_c));
	// Musgo: arriba (donde gotea la terraza) y en las caras que miran algo hacia arriba.
	float m = musgo * smoothstep(0.55, 1.0, v_c + (fbm(v_pos.xz * 1.3 + v_pos.y) - 0.5) * 0.6);
	m = max(m, musgo * smoothstep(0.55, 0.9, nw.y));
	c = mix(c, color_musgo * (0.75 + macro * 0.5), clamp(m, 0.0, 0.85));
	ALBEDO = c;
	ROUGHNESS = rugosidad;
	SPECULAR = 0.2;
}
