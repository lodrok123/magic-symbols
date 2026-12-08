shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// SUSTANCIA (8/12/2026, 2.ª pasada): shader común para materias viscosas (resina, y más adelante baba, aceite, barro, escombro).
// Aspecto de MIEL / ámbar dorado, sin transparencia alfa (se simula con color): cuerpo dorado, zonas gruesas más anaranjadas, bordes finos
// luminosos, reflejos grandes color crema que recorren la curvatura (superficie húmeda) y burbujas SUAVES que se ven por dentro (con paralaje).
// Todo procedural en coordenadas de objeto: no depende de UVs ni de texturas de packs.
// Con `colgante` = 1 deforma una malla de `Sustancias.malla_colgante` (gota que se forma, se estira y cae; fundido que escurre hacia abajo).
// Se usa con `Sustancias` (presentacion/elementos/sustancias.gd) y `ResinaColgante` (presentacion/elementos/resina_colgante.gd).

group_uniforms colores;
/// Color de las zonas GRUESAS (resina: #D9772B, el de objetos.tsv): más anaranjado.
uniform vec4 color_base : source_color = vec4(0.851, 0.467, 0.169, 1.0);
/// Color del cuerpo de grosor medio: miel dorada anaranjada (nunca amarillo limón ni verdoso).
uniform vec4 color_miel : source_color = vec4(0.97, 0.54, 0.08, 1.0);
/// Color de las zonas muy finas (bordes, hilos): amarillo miel luminoso, cálido (nunca verdoso).
uniform vec4 color_borde : source_color = vec4(1.0, 0.72, 0.24, 1.0);
/// Color de las zonas más gruesas y hondas: naranja tostado (rojizo, sin llegar a marrón).
uniform vec4 color_tostado : source_color = vec4(0.74, 0.30, 0.04, 1.0);
/// Color de las burbujas interiores.
uniform vec4 color_burbuja : source_color = vec4(1.0, 0.84, 0.52, 1.0);
/// Color de los reflejos grandes y puntos de luz: crema.
uniform vec4 color_crema : source_color = vec4(1.0, 0.93, 0.74, 1.0);
/// Color de la luz interior (emisión). Naranja.
uniform vec4 color_emision : source_color = vec4(1.0, 0.45, 0.08, 1.0);

group_uniforms superficie;
/// Rugosidad: baja = brillo especular claro y duro (húmedo).
uniform float rugosidad : hint_range(0.0, 1.0) = 0.1;
/// Fuerza del brillo especular del motor.
uniform float especular : hint_range(0.0, 1.0) = 0.9;
/// Cuánto se aclara el borde fino (0 = nada, 1.5 = mucho).
uniform float fuerza_borde : hint_range(0.0, 1.5) = 1.0;
/// Potencia del fresnel: más alta = borde más fino.
uniform float potencia_borde : hint_range(0.5, 6.0) = 2.4;
/// Cuánto vira a naranja el centro grueso (0 = todo miel). Sin marrón.
uniform float grosor_color : hint_range(0.0, 1.0) = 0.85;

group_uniforms reflejos;
/// Fuerza de las manchas crema alargadas que recorren la curvatura (0 = sin ellas).
uniform float fuerza_reflejos : hint_range(0.0, 1.5) = 1.0;
/// Anchura de la mancha alargada principal (en componente de la normal de vista).
uniform float ancho_reflejo : hint_range(0.02, 0.4) = 0.11;
/// Posición lateral de la mancha principal (negativo = izquierda).
uniform float pos_reflejo : hint_range(-0.9, 0.9) = -0.5;
/// Fuerza de los puntos de luz pequeños.
uniform float fuerza_puntos : hint_range(0.0, 1.5) = 1.0;

group_uniforms burbujas;
/// Celdas de burbujas por unidad de objeto (más = burbujas más pequeñas).
uniform float escala_burbujas : hint_range(1.0, 60.0) = 10.0;
/// Cuántas burbujas se ven (0 = ninguna).
uniform float densidad_burbujas : hint_range(0.0, 1.0) = 0.5;
/// Profundidad de la capa de burbujas más cercana (unidades de objeto): el paralaje las mete hacia dentro.
uniform float profundidad_burbujas : hint_range(0.0, 0.3) = 0.05;
/// Escala de las vetas suaves del color.
uniform float escala_vetas : hint_range(0.5, 20.0) = 4.0;
/// Intensidad de las vetas de color.
uniform float fuerza_vetas : hint_range(0.0, 1.0) = 0.3;
/// Escala del ruido amplio de ámbar y oro (más bajo = manchas más grandes).
uniform float escala_variacion : hint_range(0.5, 10.0) = 2.6;
/// Cuánto varía el color entre oro claro y ámbar hondo (0 = uniforme).
uniform float variacion_ambar : hint_range(0.0, 1.0) = 0.55;
/// Velocidad de la ondulación lenta de burbujas y vetas.
uniform float velocidad : hint_range(0.0, 2.0) = 0.2;

group_uniforms luz_interior;
/// Emisión débil constante (se lee translúcido aun en sombra).
uniform float emision_base : hint_range(0.0, 2.0) = 0.16;
/// Emisión extra al fundirse con el fuego.
uniform float emision_fundido : hint_range(0.0, 6.0) = 2.4;

group_uniforms fundido_params;
/// 0 = sólida, 1 = fundida por el fuego: brilla por dentro, ondula y (si es colgante) escurre hacia abajo.
uniform float fundido : hint_range(0.0, 1.0) = 0.0;
/// Cuánto ondula la superficie al fundirse (unidades de objeto).
uniform float ondulacion : hint_range(0.0, 0.1) = 0.012;

group_uniforms colgante_params;
/// 1 = esta malla es un colgante (`Sustancias.malla_colgante`) y se deforma con `ciclo`; 0 = malla cualquiera, sin deformar.
uniform float colgante : hint_range(0.0, 2.0) = 0.0;
/// Fase del goteo, 0..1 (la pone `ResinaColgante`): 0..0.8 la gota crece y el cuello se adelgaza; 0.8..0.92 la gota se suelta y el hilo se recoge.
uniform float ciclo : hint_range(0.0, 1.0) = 0.0;
/// Cuánto sube el extremo cuando la gota está recogida (unidades de objeto).
uniform float estiramiento : hint_range(0.0, 0.4) = 0.12;
/// Cuánto se adelgaza el cuello al llenarse la gota (0 = nada, 1 = hilo).
uniform float grosor_cuello : hint_range(0.0, 0.9) = 0.5;
/// Cuánto más pequeña es la gota recién formada (0 = igual, 0.6 = 40 % del tamaño).
uniform float crecimiento_gota : hint_range(0.0, 0.8) = 0.5;
/// Cuánto baja la gota al fundirse del todo (unidades de objeto): la distancia punta-suelo (la pone `ResinaColgante`).
uniform float bajada_fundido : hint_range(0.0, 0.5) = 0.14;
/// y local del centro de la gota (la pone `ResinaColgante`).
uniform float y_gota = -0.6;
/// Cuánto se hincha el cuello al fundirse (1 = como siempre, 0 = nada): el final del fundido lo baja a 0 para que la masa se alargue en un hilo y una gota gorda, no en una seta.
/// Cuánto crece la gota al fundirse (1.3 = como siempre; la resina del molino lo baja para que la gota final no sea mayor que el pegote).
uniform float crece_fundido : hint_range(0.0, 2.0) = 1.3;
/// Cuánto del ancho de la gota se conserva (1 = entera, ~0 = un hilo): en el final del fundido la gota gorda es una malla aparte y aquí solo queda el hilo.
uniform float colapso_gota : hint_range(0.0, 1.0) = 1.0;
uniform float hinchazon_fundido : hint_range(0.0, 1.0) = 1.0;

group_uniforms charco;
/// Radio medio del charco (unidades de objeto). Lo pone `ResinaColgante` (modo colgante = 2).
uniform float charco_radio = 0.13;
/// Altura del charco en el centro, sin el filete.
uniform float charco_alto = 0.03;
/// Radio de la columna del pegote que se apoya (donde empieza el filete); 0 = sin filete.
uniform float charco_columna = 0.0;
/// Radio del filete cóncavo: lo que sube la masa por encima del charco hasta el ecuador de la gota.
uniform float charco_filete = 0.0;
/// Tres fases propias del contorno y la ondulación de este charco (semilla).
uniform vec3 charco_fases = vec3(0.0, 1.0, 2.0);

varying vec3 pos_obj;
varying vec3 vista_obj;
varying float grosor_v;   // grosor local aproximado (radio del perfil o altura del charco), ya deformado

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453123);
}

// Voronoi 3D: x = distancia al centro más cercano, y = radio aleatorio, z = azar de presencia.
vec3 voronoi(vec3 p, float t) {
	vec3 ip = floor(p);
	vec3 fp = fract(p);
	float mejor = 9.0;
	float radio = 0.0;
	float azar = 0.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec3 g = vec3(float(i), float(j), float(k));
				vec3 h = hash3(ip + g);
				vec3 c = g + 0.5 + 0.35 * sin(t + 6.2831 * h);
				float d = length(c - fp);
				if (d < mejor) {
					mejor = d;
					radio = h.x;
					azar = h.y;
				}
			}
		}
	}
	return vec3(mejor, radio, azar);
}

float ruido_valor(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i).x, hash3(i + vec3(1, 0, 0)).x, f.x), mix(hash3(i + vec3(0, 1, 0)).x, hash3(i + vec3(1, 1, 0)).x, f.x), f.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)).x, hash3(i + vec3(1, 0, 1)).x, f.x), mix(hash3(i + vec3(0, 1, 1)).x, hash3(i + vec3(1, 1, 1)).x, f.x), f.y);
	return mix(a, b, f.z);
}

// Una burbuja interior SUAVE (sin contorno): 1 en el centro, 0 en el borde.
// Se suma la aportación de las 27 celdas vecinas (no solo la más cercana): sin cortes rectos en los límites de las celdas.
float burbuja(vec3 q, float densidad, float t) {
	vec3 ip = floor(q);
	vec3 fp = fract(q);
	float total = 0.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec3 g = vec3(float(i), float(j), float(k));
				vec3 h = hash3(ip + g);
				vec3 c = g + 0.5 + 0.35 * sin(t + 6.2831 * h);
				float r = mix(0.2, 0.42, h.x * h.x);
				float hay = step(h.y, densidad);
				total = max(total, (1.0 - smoothstep(r * 0.2, r, length(c - fp))) * hay);
			}
		}
	}
	return total;
}

// Superficie del charco (modo colgante = 2): cúpula con borde redondeado, ondulación grande y, si el pegote se apoya, un filete cóncavo que sube hasta su ecuador.
// s = radio relativo (0 centro, 1 borde), an = ángulo.
vec3 pos_charco(float s, float an) {
	float rho = 1.0 + 0.12 * sin(3.0 * an + charco_fases.x) + 0.06 * sin(5.0 * an + charco_fases.y) + 0.07 * sin(2.0 * an + charco_fases.z) + 0.025 * sin(9.0 * an + charco_fases.x * 2.0);
	float r = s * charco_radio * rho;
	float ond = 1.0 + 0.22 * sin(2.0 * an + charco_fases.y) * sin(s * 4.5 + charco_fases.z);
	float h = charco_alto * pow(clamp(1.0 - pow(s, 2.6), 0.0, 1.0), 0.42) * ond;
	if (charco_filete > 0.001) {
		float wf = max(charco_filete * 0.9, 0.02);
		float x = clamp((r - charco_columna) / wf, 0.0, 1.0);
		h += charco_filete * pow(1.0 - x, 3.0);
	}
	return vec3(r * cos(an), h, r * sin(an));
}

void vertex() {
	pos_obj = VERTEX;
	vec3 cam_obj = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
	vista_obj = cam_obj - VERTEX;
	float f = fundido;
	grosor_v = UV.x;
	if (colgante > 1.5) {
		// charco: toda su forma sale de los uniformes (el pegote que cae lo sujeta por un filete continuo)
		float s0 = UV2.x;
		float an0 = UV2.y;
		vec3 P = pos_charco(s0, an0);
		vec3 tj = pos_charco(s0, an0 + 0.04) - pos_charco(s0, an0 - 0.04);
		vec3 ti = pos_charco(min(s0 + 0.01, 1.0), an0) - pos_charco(max(s0 - 0.01, 0.0), an0);
		vec3 nn = cross(tj, ti);
		VERTEX = P;
		NORMAL = length(nn) > 0.000001 ? normalize(nn) : vec3(0.0, 1.0, 0.0);
		grosor_v = min(P.y * 1.5, 0.125);     // acotado: el filete alto no se vuelve una banda tostada
		pos_obj = P;
		f = 0.0;
	} else if (colgante > 0.5) {
		float wn = COLOR.r;   // peso del cuello
		float wb = COLOR.g;   // peso de la gota
		float u = COLOR.b;    // 0 arriba .. 1 punta
		float wt = COLOR.a;   // peso de la masa de arriba (la unión al eje)
		float g = clamp(ciclo / 0.8, 0.0, 1.0);
		float s = smoothstep(0.0, 1.0, clamp((ciclo - 0.8) / 0.12, 0.0, 1.0));
		float c = g * (1.0 - s);   // cuánto está llena la gota
		float rg = mix(1.0 - crecimiento_gota, 1.0, c) * (1.0 + crece_fundido * f);   // tamaño de la gota
		// la gota se encoge (también en vertical) alrededor de su centro
		VERTEX.y = mix(VERTEX.y, y_gota + (VERTEX.y - y_gota) * rg, wb);
		float rad = mix(1.0, rg, wb) * mix(1.0, colapso_gota, wb);
		rad *= 1.0 - grosor_cuello * c * wn;                 // el cuello se adelgaza
		rad *= 1.0 - 0.6 * f * wt;                           // fundido: la unión se vacía...
		rad *= 1.0 + 1.2 * f * wn * (1.0 - 0.5 * c) * hinchazon_fundido;         // ...y la masa baja por el cuello
		grosor_v *= rad;
		VERTEX.xz *= rad;
		VERTEX.y += (1.0 - c) * estiramiento * u;            // recogida = el extremo sube
		VERTEX.y -= bajada_fundido * f * wb;                 // fundido: la gota baja hasta el suelo
	}
	if (f > 0.0) {
		float o = sin(VERTEX.x * 23.0 + TIME * 3.1) * sin(VERTEX.y * 19.0 - TIME * 2.3) * sin(VERTEX.z * 21.0 + TIME * 2.7);
		VERTEX += NORMAL * o * ondulacion * f;
	}
}

void fragment() {
	float t = TIME * velocidad;
	vec3 vo = normalize(vista_obj);
	vec3 n = normalize(NORMAL);
	float f = fundido;

	// vetas suaves de color
	vec3 q = pos_obj + 0.02 * vec3(sin(pos_obj.y * 9.0 + t * 2.0), sin(pos_obj.z * 9.0 + t * 1.7), sin(pos_obj.x * 9.0 + t * 2.3)) * (1.0 + 2.0 * f);
	float v = ruido_valor(q * escala_vetas + vec3(0.0, t * 0.5, 0.0));

	float hondo = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - hondo, potencia_borde);

	// grosor aproximado: radio local del perfil (dato de vértice) + fresnel (mirar de frente = atravesar más masa) + vetas
	float th = smoothstep(0.015, 0.14, grosor_v);
	float espesor = clamp(th * 0.78 + hondo * 0.22 + (v - 0.5) * fuerza_vetas * 0.5, 0.0, 1.0);
	// rampa de profundidad: amarillo miel fino -> miel anaranjada -> naranja del icono -> tostado en lo más hondo, con transición suave
	vec3 col = mix(color_borde.rgb, color_miel.rgb, smoothstep(0.05, 0.45, espesor));
	col = mix(col, color_base.rgb, smoothstep(0.35, 0.8, espesor) * grosor_color);
	col = mix(col, color_tostado.rgb, smoothstep(0.72, 1.0, espesor) * grosor_color * 0.8);
	// variaciones amplias y suaves de ámbar y oro (ruido de baja frecuencia en espacio de objeto); las zonas hondas se oscurecen hacia el tostado, sin subir el brillo
	float amplio = ruido_valor(pos_obj * escala_variacion + vec3(1.7, 4.1, 0.3) + vec3(0.0, t * 0.3, 0.0));
	col = mix(col, color_borde.rgb * 0.92, smoothstep(0.55, 0.85, amplio) * variacion_ambar * (1.0 - espesor * 0.5));
	col = mix(col, color_tostado.rgb * 0.9, (1.0 - smoothstep(0.12, 0.45, amplio)) * variacion_ambar * (0.35 + 0.65 * espesor));
	// luz que entra por el lado opuesto a la cámara y atraviesa la masa: brilla dorado donde es fina
	float trans = clamp(dot(vec3(0.45, 0.35, -0.8), n) + 0.4, 0.0, 1.0) * (1.0 - espesor * 0.6);
	col = mix(col, color_borde.rgb, trans * 0.35);

	// burbujas interiores: dos capas metidas hacia dentro según la vista (paralaje); sin contorno oscuro
	vec3 p1 = (pos_obj - vo * profundidad_burbujas) * escala_burbujas;
	vec3 p2 = (pos_obj - vo * profundidad_burbujas * 2.6 + vec3(3.7, 1.3, 8.1)) * escala_burbujas * 0.7;
	float b1 = burbuja(p1, densidad_burbujas, t);
	float b2 = burbuja(p2, densidad_burbujas, t * 0.8) * 0.65;
	float bb = clamp(b1 + b2, 0.0, 1.0);
	col = mix(col, color_burbuja.rgb, bb * 0.85);
	col = mix(col, color_crema.rgb, bb * bb * 0.4);

	// borde fino luminoso
	col = mix(col, color_borde.rgb, clamp(fres * fuerza_borde, 0.0, 1.0));

	// reflejos falsos en espacio de vista que dependen del grosor local: anchos en los abultamientos, finos en el cuello, de intensidad variable
	// (ruido a lo largo y un leve meandro lateral para que no parezcan pintados)
	float anch = ancho_reflejo * (0.3 + 1.4 * th);
	float meandro = (ruido_valor(vec3(pos_obj.y * 5.0, 2.3, pos_obj.x * 5.0)) - 0.5) * 0.28;
	float b_alta = 1.0 - smoothstep(anch * 0.3, anch, abs(n.x - pos_reflejo - meandro));
	float varia = smoothstep(0.2, 0.75, ruido_valor(vec3(pos_obj.y * 9.0 + 3.0, pos_obj.x * 6.0, 1.7)));
	float mancha = b_alta * smoothstep(0.1, 0.5, n.z) * smoothstep(-0.55, 0.0, n.y) * (0.25 + 0.75 * varia) * (0.35 + 0.65 * th);
	float b_baja = 1.0 - smoothstep(anch * 0.25, anch * 0.8, abs(n.x + pos_reflejo * 0.9 - meandro));
	float luna = b_baja * smoothstep(0.1, 0.5, n.z) * (1.0 - smoothstep(-0.35, 0.1, n.y)) * 0.5 * (0.3 + 0.7 * varia) * th;
	float punto1 = smoothstep(0.972, 0.99, dot(n, normalize(vec3(-0.30, 0.60, 0.74))));
	float punto2 = smoothstep(0.985, 0.996, dot(n, normalize(vec3(0.42, -0.45, 0.78)))) * 0.8;
	float hl = clamp((mancha + luna) * fuerza_reflejos + (punto1 + punto2) * fuerza_puntos, 0.0, 1.0);

	ALBEDO = mix(col, color_crema.rgb, hl * 0.85);
	ROUGHNESS = rugosidad;
	SPECULAR = especular;
	METALLIC = 0.0;
	// luz interior: más fuerte donde es fino/claro y en las burbujas; el fundido la sube y la hace latir
	float interior = (0.7 + 0.5 * fres + 0.4 * bb);
	float e = emision_base + emision_fundido * f * (0.8 + 0.4 * sin(TIME * 4.0 + pos_obj.y * 12.0));
	EMISSION = color_emision.rgb * e * interior + color_crema.rgb * hl * 0.35 + color_miel.rgb * trans * 0.18;
	BACKLIGHT = color_miel.rgb * (1.0 - espesor * 0.5) * 0.5;
}
