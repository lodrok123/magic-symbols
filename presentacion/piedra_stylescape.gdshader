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
uniform float alfa_min = 0.12;
uniform float margen = 0.5;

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
	vec3 base = texture(tex_color, UV).rgb * tinte;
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
