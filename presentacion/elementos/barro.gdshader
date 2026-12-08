shader_type spatial;
render_mode cull_back, depth_draw_always, diffuse_burley, specular_schlick_ggx;

// BARRO (8/12/2026, textura del puente de barro del puzle 12): shader opaco y mate, hermano de `sustancia.gdshader` (que es translúcido y viscoso y no sirve para tierra).
// Todo procedural en coordenadas de MUNDO (los tramos y los bultos del puente comparten material y se funden sin junta); no usa texturas de packs.
// Un solo parámetro continuo, `estado`: 0 = CRUDO (barro húmedo, oscuro, con grumos opacos y mates, charquitos planos y bajos), 1 = MOLDEADO (más liso y terroso, con
// pasadas anchas y curvas de la mano o la paleta, aún húmedo), 2 = COCIDO (terracota mate y apagada con grietas finas, irregulares y ramificadas). Entre medias se mezcla.
// `calor` (0..1) hace brillar las grietas al rojo mientras se cuece. `huella` (0/1) = fondo de una huella hundida (más oscuro, húmedo y brillante).
// Se usa con `Sustancias.barro()` (presentacion/elementos/sustancias.gd) y `PuenteBarro3D` (objetos/puente_barro_3d.gd).

group_uniforms estado_barro;
/// 0 = crudo, 1 = moldeado, 2 = cocido (continuo: las transiciones son una mezcla).
uniform float estado : hint_range(0.0, 2.0) = 0.0;
/// Brillo de horno de las grietas mientras se cuece (0..1).
uniform float calor : hint_range(0.0, 1.0) = 0.0;
/// 1 = fondo de huella hundida (más oscuro, húmedo y brillante).
uniform float huella : hint_range(0.0, 1.0) = 0.0;
/// Dirección del paso en el plano XZ (las pasadas del alisado van más o menos en esta dirección).
uniform vec2 dir_paso = vec2(0.0, 1.0);
/// Origen del puente en el mundo: las coordenadas del ruido se miden desde aquí (si no, a 30-40 unidades la precisión del hash se nota como cuadritos).
uniform vec3 origen_mundo = vec3(0.0);

group_uniforms colores_barro;
uniform vec3 color_crudo : source_color = vec3(0.21, 0.145, 0.10);
uniform vec3 color_moldeado : source_color = vec3(0.35, 0.235, 0.15);
uniform vec3 color_cocido : source_color = vec3(0.34, 0.175, 0.13);
uniform vec3 color_grieta : source_color = vec3(0.11, 0.05, 0.04);
uniform vec3 color_agua : source_color = vec3(0.15, 0.125, 0.10);
uniform vec3 color_brasa : source_color = vec3(1.0, 0.30, 0.08);

group_uniforms forma_barro;
uniform float escala_grumos = 4.2;
uniform float relieve = 0.6;
/// Celdas grandes de secado por unidad de mundo (las pequeñas salen de aquí, por zonas).
uniform float celdas_por_unidad = 1.7;

varying vec3 pos_m;
varying vec3 nor_m;
varying vec4 col_v;

/// 0 = cuerpo de barro; 1 = banda de contacto con el agua (espuma y agua turbia, sin relieve; usa el color de vértice: r = opacidad, g = espuma).
uniform float modo = 0.0;

void vertex() {
	col_v = COLOR;
	pos_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origen_mundo;
	nor_m = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float h31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

vec2 h22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x), mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x), mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.07 + 5.3) * 0.3 + vnoise(p * 4.1 + 9.1) * 0.15;
}

// Voronoi en 2D: x = distancia al centro más cercano, y = distancia al borde de celda (F2 - F1), z = identificador de celda (0..1).
vec3 voronoi(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = h22(ip + g);
			float d = length(g + o * 0.9 + 0.05 - fp);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = fract(o.x * 7.31 + o.y * 3.7);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(d1, d2 - d1, id);
}

float humedad_de(float e) {
	return e < 1.0 ? mix(1.0, 0.55, e) : mix(0.55, 0.0, clamp(e - 1.0, 0.0, 1.0));
}

// Pasadas del alisado: bandas anchas y suaves, curvas (la fase se deforma con ruido), más o menos a lo largo del paso.
float pasadas(vec3 p) {
	vec2 pd = normalize(dir_paso);
	float a = dot(p.xz, pd);
	float c = dot(p.xz, vec2(-pd.y, pd.x));
	float arco = c * 2.3 + 2.4 * fbm(vec3(a * 0.9, c * 0.9, 3.0)) + 0.35 * sin(a * 1.3);
	float b = 0.5 + 0.5 * sin(arco * 3.14159);
	return smoothstep(0.25, 0.9, b) * (0.6 + 0.4 * fbm(vec3(p.xz * 2.2, 7.0)));
}

// Lo que se ve del secado: 0 = dentro de una celda, 1 = en una grieta. Dos escalas: celdas grandes con grietas finas que a veces no cierran, y celdas pequeñas solo por zonas.
float secado(vec2 q, out float borde_celda, out float id_celda) {
	vec2 w = q + 0.35 * vec2(fbm(vec3(q * 1.7, 2.0)), fbm(vec3(q * 1.7, 9.0))) - 0.17;     // las celdas no son polígonos limpios
	vec3 v1 = voronoi(w * celdas_por_unidad + vec2(3.7, 1.9));
	vec3 v2 = voronoi(w * celdas_por_unidad * 3.1 + vec2(8.1, 4.4));
	float zona_fina = smoothstep(0.45, 0.62, fbm(vec3(q * 1.1, 4.0)));                      // celdas pequeñas solo en algunas zonas
	float sin_cerrar = smoothstep(0.2, 0.5, fbm(vec3(q * 2.6, 6.0)));                       // tramos de grieta que se pierden
	float g1 = (1.0 - smoothstep(0.012, 0.03 + 0.02 * vnoise(vec3(q * 7.0, 1.0)), v1.y)) * sin_cerrar;
	float g2 = (1.0 - smoothstep(0.008, 0.022, v2.y)) * zona_fina * smoothstep(0.1, 0.4, fbm(vec3(q * 3.7, 11.0)));
	borde_celda = min(v1.y, mix(1.0, v2.y * 2.4, zona_fina));
	id_celda = mix(v1.z, v2.z, zona_fina);
	return max(g1, g2);
}

float altura(vec3 p, float liso, float coc, float borde_celda) {
	float grumo = fbm(p * escala_grumos) * 0.9 + vnoise(p * escala_grumos * 3.3) * 0.2;
	float h = grumo * (1.0 - liso * 0.8) * 0.05;
	float grano = vnoise(p * 30.0) - 0.5;
	h += grano * 0.0025 * liso;
	h += pasadas(p) * 0.011 * liso * (1.0 - coc);
	h += (smoothstep(0.0, 0.3, borde_celda) - 0.6) * 0.01 * coc;
	return h;
}

void fragment() {
	vec3 p = pos_m;
	if (modo > 0.5) {
		float ruido = fbm(vec3(p.xz * 3.2, 1.0 + TIME * 0.05));
		float espuma = smoothstep(0.35, 0.75, col_v.g * (0.55 + 0.9 * ruido));
		vec3 turbio = vec3(0.19, 0.145, 0.10);
		ALBEDO = mix(turbio, vec3(0.78, 0.74, 0.66), espuma);
		ALPHA = clamp(col_v.r * (0.55 + 0.45 * ruido) + espuma * 0.35, 0.0, 0.85);
		ROUGHNESS = 0.6;
		SPECULAR = 0.2;
		METALLIC = 0.0;
	} else {
	vec3 n = normalize(nor_m);
	vec3 an = abs(n);
	vec2 q = an.y > 0.6 ? p.xz : (an.x > an.z ? p.zy : p.xy);
	float e = clamp(estado, 0.0, 2.0);
	float liso = smoothstep(0.0, 1.0, min(e, 1.0));
	float coc = smoothstep(0.0, 1.0, clamp(e - 1.0, 0.0, 1.0));
	float hum = humedad_de(e);
	hum = max(hum, huella * (1.0 - coc));

	// grietas de secado (solo se ven al cocer)
	float borde;
	float id_celda;
	float g_cruda = secado(q, borde, id_celda);
	float grieta = g_cruda * smoothstep(0.12, 0.6, coc);
	float cerca = (1.0 - smoothstep(0.03, 0.14, borde)) * (1.0 - grieta);
	float tostado = 1.0 - smoothstep(0.0, 0.3, borde);

	// relieve: normal a partir del gradiente de la altura (en mundo), sin depender de las UV
	float eps = 0.012;
	float h0 = altura(p, liso, coc, borde);
	float hx = altura(p + vec3(eps, 0.0, 0.0), liso, coc, borde);
	float hy = altura(p + vec3(0.0, eps, 0.0), liso, coc, borde);
	float hz = altura(p + vec3(0.0, 0.0, eps), liso, coc, borde);
	vec3 grad = vec3(hx - h0, hy - h0, hz - h0) / eps;
	grad -= n * dot(grad, n);
	vec3 nm = normalize(n - grad * 9.0 * relieve);
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);

	// color de base por estado, con variación amplia (zonas más rojizas, más grises, más oscuras)
	vec3 base = e < 1.0 ? mix(color_crudo, color_moldeado, e) : mix(color_moldeado, color_cocido, e - 1.0);
	float amplio = fbm(p * 1.9 + 11.0);
	float parches = fbm(p * 0.9 + 27.0);
	base *= 0.8 + 0.4 * amplio;
	base = mix(base, base * vec3(1.18, 0.95, 0.82), smoothstep(0.55, 0.8, parches) * (0.3 + 0.3 * liso) * (1.0 - 0.6 * coc));
	base = mix(base, base * vec3(0.92, 0.95, 1.0) * 1.08, smoothstep(0.6, 0.85, 1.0 - parches) * 0.35 * (1.0 - coc));
	base *= mix(1.0, 0.8, hum * 0.55);                               // el barro mojado es más oscuro
	float pas = pasadas(p);
	base *= 1.0 + (pas - 0.45) * 0.14 * liso * (1.0 - coc);          // marcas anchas del alisado
	base *= 1.0 + (id_celda - 0.5) * 0.2 * coc;                      // cocido: cada celda algo distinta,
	base *= 1.0 - tostado * 0.2 * coc;                               // tostado en el borde de las celdas
	base *= 1.0 + cerca * 0.1 * coc;
	base = mix(base, base * vec3(1.14, 1.06, 1.0) + 0.02, smoothstep(0.62, 0.82, fbm(p * 2.8 + 40.0)) * 0.55 * coc);   // y manchas de sequedad más claras

	// piedrecitas y briznas (en todos los estados)
	vec2 qs = q * 9.0;
	vec2 cs = floor(qs);
	vec2 fs = fract(qs);
	vec2 oh = h22(cs + 41.0);
	float aparece = step(0.9, oh.x);
	float piedra = aparece * (1.0 - smoothstep(0.07, 0.14, length(fs - (0.2 + 0.6 * oh.y * vec2(1.0, 0.8)))));
	base = mix(base, vec3(0.34, 0.31, 0.27) * (0.8 + 0.4 * oh.y), piedra * 0.85);
	vec2 qb = q * 6.0;
	vec2 cb = floor(qb);
	vec2 ob = h22(cb + 77.0);
	float ang = ob.y * 6.2831;
	vec2 fb = fract(qb) - 0.5;
	vec2 rb = vec2(cos(ang) * fb.x + sin(ang) * fb.y, -sin(ang) * fb.x + cos(ang) * fb.y);
	float brizna = step(0.9, ob.x) * (1.0 - smoothstep(0.012, 0.03, abs(rb.y))) * (1.0 - smoothstep(0.1, 0.2, abs(rb.x)));
	base = mix(base, vec3(0.30, 0.25, 0.13), brizna * 0.8 * (1.0 - coc * 0.4));

	// charquitos planos y bajos de agua (solo en superficies casi horizontales; en el crudo y algo en el moldeado)
	float plano = smoothstep(0.93, 0.99, n.y);
	float charco = smoothstep(0.66, 0.72, fbm(p * 2.6 + 2.0)) * smoothstep(0.6, 1.0, hum) * plano * (1.0 - huella);

	base = mix(base, color_grieta, grieta);
	base = mix(base, color_agua, charco * 0.75);
	base = mix(base, base * vec3(0.5, 0.46, 0.44), huella * (1.0 - coc));

	// brillo: el barro es mate; lo húmedo se nota en lo oscuro y en los charquitos, no en destellos
	float rug = mix(0.95, 0.72, clamp(hum * (0.4 + 0.6 * liso), 0.0, 1.0));
	rug = mix(rug, 0.2, charco);
	rug = mix(rug, 0.32, huella * (1.0 - coc));
	ALBEDO = base;
	float orilla = col_v.r;
	if (orilla < 0.999) {
		ALPHA = smoothstep(0.35, 0.65, orilla + (fbm(vec3(p.xz * 4.0, 5.0)) - 0.5) * 0.5);
	}
	ROUGHNESS = clamp(rug, 0.05, 1.0);
	SPECULAR = mix(0.12, 0.45, clamp(charco + huella * (1.0 - coc), 0.0, 1.0));
	METALLIC = 0.0;
	EMISSION = color_brasa * calor * (0.12 + 1.6 * grieta + 0.3 * cerca);
}
}
