shader_type spatial;
// MATERIAL MAESTRO DEL PACK «Stylescape: Ruins» (M_RuinsMaster), PORTADO A GODOT (2/12/2026).
// Pablo: «los shaders del pack no están metidos […] toma como referencia el estilo del pack, haz primero que se parezca TODO lo posible».
// Hasta hoy las piezas `ss_*` llevaban el color del pack sustituido por un tono liso y, al colocarlas, el material común del decorado (Ocluso3D:
// rampa toon, sin oclusión ni rugosidad del pack, y un musgo procedural propio). Este shader es el grafo de Unreal nodo a nodo (exportado a T3D con
// UnrealEditor-Cmd; M_RuinsMaster + MF_TopLayer + MatLayerBlend_Standard), con la luz PBR de serie de Godot (sin rampa toon):
//
//   BASE      color = Tint × Diffuse · normal = FlattenNormal(Normal, Normal Flatness) · rugosidad = AORS.g × Roughness Power ·
//             especular = AORS.b × Spec Power · oclusión = AORS.r × AO Power · metálico 0
//   CAPA      («Top Layer», el MUSGO): textura alineada al MUNDO (triplanar), una repetición cada 512 / Top Layer Tiling cm. Color = textura × Top Layer
//             Tint · especular = clamp(R ^ Top Layer Specular, 0,015, 0,5) · rugosidad = mix(Roughness Min, Roughness Max, contraste(R))
//   MEZCLA    alfa = clamp(mix(Top Layer Min Blend, Top Layer Max Blend, (n·arriba + 1) / 2)) × Top Layer Opacity, donde n es la normal del MUNDO con el
//             mapa de normales EXAGERADO × Blend Normal (50–100). Por eso el musgo sale en lo que mira arriba y se corta en los biseles (muros), o al
//             revés, solo en las juntas (suelos: Min 3, Max −2,2). Todo (color, normal, rugosidad, especular, oclusión) se mezcla con ese alfa.
// Lo que NO se porta: el «Rim Glow» (su potencia de serie es 0,001: no se ve) y las capas de nieve y arena (interruptores apagados en el pack).
// Los valores de cada material (MI_Walls, MI_Floors, MI_Stones…) los pone herramientas/generar_piezas_stylescape.gd desde arte/stylescape/informe*.json.
// Añadido del juego: el círculo de transparencia alrededor de la jugadora (el mismo de Ocluso3D, global `oc_jugador`).

global uniform vec4 oc_jugador;

uniform sampler2D tex_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_aors : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinte : source_color = vec3(1.0);            // Tint
uniform float normal_plana = 0.25;                        // Normal Flatness
uniform float spec_potencia = 1.0;                        // Spec Power
uniform float rug_potencia = 4.5;                         // Roughness Power
uniform float ao_potencia = 1.5;                          // AO Power

uniform sampler2D capa_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;     // Top Layer Diffuse (T_RockyMoss_D)
uniform sampler2D capa_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;     // Top Layer Normal
uniform vec3 capa_tinte : source_color = vec3(1.0);       // Top Layer Tint
uniform float capa_desaturacion = 0.0;                    // Desaturation
uniform float capa_opacidad = 1.0;                        // Top Layer Opacity
uniform float capa_mosaico = 10.0;                        // Top Layer Tiling
uniform float capa_mezcla_normal = 50.0;                  // Blend Normal
uniform float capa_min = -5.0;                            // Top Layer Min Blend
uniform float capa_max = 0.9;                             // Top Layer Max Blend
uniform float capa_spec = 1.5;                            // Top Layer Specular
uniform float capa_rug_contraste = 0.05;                  // Top Layer Roughness Contrast
uniform float capa_rug_min = 0.3;                         // Top Layer Roughness Min
uniform float capa_rug_max = 10.0;                        // Top Layer Roughness Max
uniform float capa_normal_suave = 1.25;                   // Top Layer Normal Softness (más = normal de la capa más plana)

// Del juego (no del pack):
uniform float u_por_metro = 0.575;       // escala de las piezas (4 m = una casilla de 2,3 u): la capa se mide en centímetros del pack
uniform float ao_en_luz = 0.35;          // cuánto oscurece la oclusión también la luz directa (en Unreal solo la indirecta; aquí el ambiente es plano y sin esto no se nota)
uniform float desaturacion = 0.0;       // 7/12/2026 (Pablo, opción A): quita color a la base antes del tinte; lo usa la madera (MI_Wall_Wood)
uniform float alfa_min = 0.12;
uniform float margen = 0.5;

// --- 7/12/2026: LAS LOSAS DEL SUELO DEL JUEGO (presentacion/ruinas_completas_3d.gd las encienden con `suelo_juego = 1`; muros y demás piezas, apagado) ---
// Pablo: «Sí, empieza» (revisión de mejoras de las ruinas, MS de los estados del suelo y de la variación continua).
// 1) ESTADOS: la losa tapaba el suelo pintado y con él el mojado, el quemado y el helado. Aquí se lee la MISMA imagen de estado del juego
//    (`estado_juego`, R quemada · G mojada · B helada, un píxel por casilla) con el mismo contorno cortado por ruido que el suelo pintado.
// 2) VARIACIÓN CONTINUA: suciedad y musgo en manchas de mundo que cruzan varias losas (antes, 7/12 por la mañana, una variante por losa entera:
//    se leían cuadrados), y `suelo_marcas` (R = junto al muro: más musgo y suciedad · G = paso por puertas y pasillos: piedra gastada, más clara y lisa).
uniform float suelo_juego = 0.0;
uniform sampler2D estado_juego : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D suelo_campo : hint_default_white, filter_linear, repeat_enable;      // el ruido del suelo pintado (`campo`)
uniform sampler2D suelo_marcas : hint_default_black, filter_linear, repeat_disable;
uniform float celda = 2.3;
uniform float lado = 64.0;
uniform float estado_ruido_borde = 0.18;     // el `ruido` del suelo pintado: cuánto se tuerce la lectura de la casilla
uniform float estado_ruido = 0.6;
uniform float estado_filo = 0.06;
uniform vec3 carbon_mult = vec3(0.10, 0.09, 0.085);
uniform vec3 chamusco_mult = vec3(0.50, 0.38, 0.27);
uniform vec3 color_ceniza_gris : source_color = vec3(0.50, 0.49, 0.47);
uniform float quemado_losa = 0.75;
uniform vec3 tinte_mojado = vec3(0.62, 0.66, 0.78);
uniform float filo_mojado = 0.14;
uniform float rug_mojado = 0.18;
uniform float espec_mojado = 0.6;
uniform vec3 color_escarcha : source_color = vec3(0.84, 0.94, 0.98);
uniform float rug_hielo = 0.12;
uniform float espec_hielo = 0.7;
uniform float var_escala = 1.0;              // frecuencia de las manchas de suciedad y musgo (más = manchas más pequeñas)
uniform vec3 sucio_tinte = vec3(0.84, 0.74, 0.60);
uniform float sucio_fuerza = 0.7;
uniform float musgo_fuerza = 0.6;      // poco y claro: el musgo oscuro se confundía con lo quemado
uniform vec3 musgo_tinte = vec3(1.05, 1.18, 0.88);
uniform vec3 gastado_tinte = vec3(1.10, 1.07, 1.02);
uniform float gastado_fuerza = 0.6;

varying vec3 pos_mundo;
varying vec3 n_geo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n_geo = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec3 desempaquetar(vec2 rg) {
	vec2 xy = rg * 2.0 - 1.0;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

void fragment() {
	// --- BASE ---
	vec3 base = texture(tex_color, UV).rgb;
	base = mix(base, vec3(dot(base, vec3(0.3, 0.59, 0.11))), desaturacion) * tinte;
	vec3 aors = texture(tex_aors, UV).rgb;
	vec3 nt = desempaquetar(texture(tex_normal, UV).rg);
	vec3 n_base_t = normalize(mix(nt, vec3(0.0, 0.0, 1.0), normal_plana));                 // FlattenNormal
	vec3 n_base = normalize(TANGENT * n_base_t.x + BINORMAL * n_base_t.y + NORMAL * n_base_t.z);     // en vista
	float rug_base = clamp(aors.g * rug_potencia, 0.0, 1.0);
	float spec_base = clamp(aors.b * spec_potencia, 0.0, 1.0);
	float ao_base = clamp(aors.r * ao_potencia, 0.0, 1.0);

	// --- MEZCLA: la normal del mundo con el mapa exagerado ---
	vec3 n_ex_t = mix(vec3(0.0, 0.0, 1.0), n_base_t, capa_mezcla_normal);
	vec3 n_ex = normalize(TANGENT * n_ex_t.x + BINORMAL * n_ex_t.y + NORMAL * n_ex_t.z);
	float arriba = (INV_VIEW_MATRIX * vec4(n_ex, 0.0)).y;
	float alfa = clamp(mix(capa_min, capa_max, arriba * 0.5 + 0.5), 0.0, 1.0) * COLOR.a * capa_opacidad;

	// --- CAPA (triplanar en el mundo) ---
	vec3 p = pos_mundo / u_por_metro * 100.0 * capa_mosaico / 512.0;
	vec3 w = pow(abs(n_geo), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 capa = texture(capa_color, p.zy).rgb * w.x + texture(capa_color, p.xz).rgb * w.y + texture(capa_color, p.xy).rgb * w.z;
	float r_capa = capa.r;
	capa *= capa_tinte;
	capa = mix(capa, vec3(dot(capa, vec3(0.3, 0.59, 0.11))), capa_desaturacion);
	float spec_capa = clamp(pow(r_capa, capa_spec), 0.015, 0.5);
	float rug_capa = clamp(mix(capa_rug_min, capa_rug_max, clamp(mix(-capa_rug_contraste, 1.0 + capa_rug_contraste, r_capa), 0.0, 1.0)), 0.0, 1.0);
	vec3 nm = desempaquetar(texture(capa_normal, p.xz).rg);
	vec3 n_capa_m = normalize(n_geo + vec3(nm.x, 0.0, -nm.y) / max(capa_normal_suave, 0.01) * 0.6);
	vec3 n_capa = normalize((VIEW_MATRIX * vec4(n_capa_m, 0.0)).xyz);

	// --- MatLayerBlend_Standard ---
	ALBEDO = mix(base, capa, alfa);
	NORMAL = normalize(mix(n_base, n_capa, alfa));
	ROUGHNESS = mix(rug_base, rug_capa, alfa);
	SPECULAR = mix(spec_base, spec_capa, alfa);
	METALLIC = 0.0;
	AO = mix(ao_base, 1.0, alfa);
	AO_LIGHT_AFFECT = ao_en_luz;

	// --- 7/12: losas del suelo del juego (ver arriba) ---
	if (suelo_juego > 0.5) {
		// casillas, como el suelo pintado. La posición se saca de la vista (no de `pos_mundo`): en un MultiMesh esa no lleva la de cada losa
		vec2 c = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz / celda;
		vec3 col = ALBEDO;
		float rug = ROUGHNESS;
		float esp = SPECULAR;
		// variación continua: dos ruidos de mundo (grueso + fino) para que el borde de cada mancha sea irregular y cruce las juntas
		vec2 qv = c / lado * var_escala;
		float n_s = texture(suelo_campo, qv + vec2(0.13, 0.71)).r * 0.6 + texture(suelo_campo, c / lado * 4.1 + vec2(0.57, 0.29)).g * 0.4;
		float n_m = texture(suelo_campo, qv + vec2(0.83, 0.37)).g * 0.6 + texture(suelo_campo, c / lado * 4.7 + vec2(0.21, 0.91)).b * 0.4;
		vec2 marcas = texture(suelo_marcas, c / lado).rg;
		float sucio = smoothstep(0.52, 0.66, n_s + marcas.r * 0.22) * (1.0 - marcas.g * 0.7);
		float musgo = smoothstep(0.55, 0.70, n_m + marcas.r * 0.28) * (1.0 - marcas.g);
		col = mix(col, col * sucio_tinte, sucio * sucio_fuerza);
		col = mix(col, max(capa * musgo_tinte, col * vec3(0.92, 1.0, 0.86)), musgo * musgo_fuerza);
		rug = mix(rug, rug_capa, musgo * musgo_fuerza);
		col = mix(col, col * gastado_tinte, marcas.g * gastado_fuerza);
		rug = mix(rug, rug * 0.85, marcas.g * gastado_fuerza);
		// estados del juego (la misma lectura que CODIGO_SUELO de presentacion/prueba_test2.gd, rama V4)
		vec4 rr = texture(suelo_campo, c / lado);
		vec2 uvm = (c + (rr.rg - 0.5) * 2.0 * estado_ruido_borde) / lado;
		vec3 est = texture(estado_juego, uvm).rgb;
		float nq = texture(suelo_campo, c / lado * 2.3).r * 0.55 + texture(suelo_campo, c / lado * 5.7 + vec2(0.37, 0.11)).g * 0.45;
		float nm = texture(suelo_campo, c / lado * 2.9 + vec2(0.52, 0.23)).g * 0.55 + texture(suelo_campo, c / lado * 6.3 + vec2(0.11, 0.71)).r * 0.45;
		float nh = texture(suelo_campo, c / lado * 3.3 + vec2(0.81, 0.47)).r * 0.55 + texture(suelo_campo, c / lado * 7.1 + vec2(0.29, 0.93)).g * 0.45;
		float fq = est.r + (nq - 0.5) * estado_ruido;
		float q = smoothstep(0.5 - estado_filo, 0.5 + estado_filo, fq) * quemado_losa;
		float dentro = smoothstep(0.5 + estado_filo, 0.5 + estado_filo + 0.22, fq);
		float mancha = smoothstep(0.46, 0.64, texture(suelo_campo, c / lado * 9.0).b * 0.5 + texture(suelo_campo, c / lado * 15.0 + vec2(0.2, 0.6)).g * 0.5);
		vec3 quemado = mix(col * chamusco_mult, mix(col * carbon_mult, color_ceniza_gris * (0.8 + 0.4 * rr.a), mancha), dentro);
		col = mix(col, quemado, q);
		float fm = est.g + (nm - 0.5) * estado_ruido;
		float mo = smoothstep(0.5 - estado_filo, 0.5 + estado_filo, fm);
		float filo_m = mo * (1.0 - smoothstep(0.5 + estado_filo, 0.5 + estado_filo + 0.2, fm));
		col = mix(col, col * tinte_mojado, mo);
		col *= 1.0 - filo_mojado * filo_m;
		float fh = est.b + (nh - 0.5) * estado_ruido;
		float he = smoothstep(0.5 - estado_filo, 0.5 + estado_filo, fh);
		col = mix(col, mix(col * vec3(0.8, 0.95, 1.05), color_escarcha * (0.9 + 0.2 * rr.a), 0.7), he);
		rug = mix(mix(rug, rug_mojado, mo), rug_hielo, he);
		esp = max(esp, max(mo * espec_mojado, he * espec_hielo));
		ALBEDO = col;
		ROUGHNESS = rug;
		SPECULAR = esp;
	}

	// --- del juego: círculo de transparencia alrededor de la jugadora (igual que Ocluso3D) ---
	if (oc_jugador.w > 0.0 && !IN_SHADOW_PASS) {
		vec3 pv = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
		vec2 f = VERTEX.xy;
		if (PROJECTION_MATRIX[3][3] < 0.5) {
			f = VERTEX.xy * (pv.z / VERTEX.z);
		}
		float r = oc_jugador.w;
		float d = length(f - pv.xy);
		bool delante = (-VERTEX.z) < (-pv.z - margen);
		if (delante && d < r) {
			float k = smoothstep(r * 0.55, r, d);
			float ruido = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			if (mix(alfa_min, 1.0, k) < ruido) {
				discard;
			}
		}
	}
}
