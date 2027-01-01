shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Piezas de roca de la cueva (hoja cueva_piezas, 31/12). La usa presentacion/muros_piezas_cueva.gd.
// Hace varias cosas sobre el material de Meshy: la lleva hacia un gris cálido, la aclara, oscurece la roca baja y, SOLO en las paredes de
// fondo y con la cámara girada más de 100°, las hunde enteras (`hundir_atras`). Todo lo demás que va bajo se baja FIJO al montarlo
// (muros_piezas_cueva.gd): entre -100° y +100° de giro nada cambia de altura ni de claridad. Nada depende de dónde estén la cámara o la
// jugadora. El musgo, el óxido, la crema de la colada y la madera no se tocan.

uniform sampler2D t_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rugosidad : hint_range(0.0, 1.0) = 0.88;
uniform float relieve : hint_range(0.0, 2.0) = 1.0;
uniform vec3 gris_calido : source_color = vec3(0.569, 0.522, 0.455);   // #918574
uniform float calido : hint_range(0.0, 1.0) = 0.8;
uniform float claridad : hint_range(0.0, 3.0) = 1.0;
uniform float relleno : hint_range(0.0, 1.0) = 0.0;                   // luz propia mínima, del mismo color
uniform float pie : hint_range(0.0, 1.0) = 0.55;                      // oscurecimiento del arranque contra el suelo
uniform float y_suelo = 1.0;
uniform vec2 umbral_calida = vec2(0.13, 0.24);                       // rojo menos azul a partir del que un color ya es cálido y se respeta
instance uniform float hundir_atras = 0.0;                             // u que se hunde con la cámara al norte (giro de más de 100°)
instance uniform float oscuro_fijo = 0.0;                              // lo bajada que está desde que se montó (0 a 1)
uniform float hundir_escala : hint_range(0.0, 1.0) = 1.0;             // 0: nada se mueve al girar (vistas de la captura)
// La pared de una sola pieza que rodea la arena no se puede bajar entera: baja sus vértices altos según la dirección desde el centro. El lado
// sur (el de la cámara), bajo y fijo; los lados, a media altura y fijos; el fondo norte, alto, y solo baja con la cámara girada.
uniform float radial = 0.0;
uniform vec2 radial_centro = vec2(0.0);
uniform float radial_alto = 1.3;
uniform float radial_lado = 2.2;
uniform float radial_fondo = 8.0;
// Y baja además junto al paso de entrada y la sala del muro, fuera de la arena: dos rectángulos de suelo (x0, z0, x1, z1, u).
uniform vec4 paso_a = vec4(0.0);
uniform vec4 paso_b = vec4(0.0);
uniform float oscuro_bajo : hint_range(0.0, 1.0) = 0.7;               // claridad de la roca bajada
uniform float triplanar = 0.0;                                        // > 0: proyecta por el mundo (la roca de fondo, sin UV propias)

// Colada: acerca sus tonos cálidos a un crema medio (menos contraste entre vetas claras y oscuras).
uniform vec3 crema_media : source_color = vec3(0.74, 0.61, 0.46);
uniform float igualar : hint_range(0.0, 1.0) = 0.0;
uniform float brillo_crema = 1.0;
// El musgo de Meshy tira a mostaza: va a un verde oliva apagado, como el del suelo de la cueva.
uniform vec3 musgo_tono : source_color = vec3(0.30, 0.37, 0.21);
uniform float apagar_musgo : hint_range(0.0, 1.0) = 0.9;
uniform float vetas : hint_range(0.0, 1.0) = 0.0;                      // cuánto se apagan las vetas naranjas de la piedra
uniform float pie_visible = 0.55;                                      // de aquí para abajo el hueco de la oclusión no quita roca
// Hueco de la oclusión del juego (el mismo de las rocas de ahora, presentacion/ocluso_3d.gd): se abre cuando algo tapa a la jugadora.
global uniform vec4 oc_jugador;

varying vec3 v_normal;

varying vec3 v_mundo;
varying float v_oscuro;                                               // cuánto está bajada (0 a 1), para oscurecerla
varying float v_alto;                                                 // altura sobre el suelo, ya hundida
varying float v_abre;                                                 // cuánto queda del hueco de la oclusión (1 = entero)

// Cuánto baja un vértice de la pared de la arena junto al rectángulo de suelo `r`: al sur de él queda bajo, a los lados a media altura y al
// norte (su fondo) solo baja lo que diga `atras`.
float baja_paso(vec2 p, float alto, vec4 r, float atras) {
	vec4 dist = vec4(p.y - r.w, r.y - p.y, r.x - p.x, p.x - r.z);          // al sur, al norte, al oeste, al este
	float fuera_x = max(max(r.x - p.x, p.x - r.z), 0.0);
	float fuera_z = max(max(r.y - p.y, p.y - r.w), 0.0);
	vec4 fuera = vec4(fuera_x, fuera_x, fuera_z, fuera_z);
	vec4 vale = (vec4(1.0) - smoothstep(vec4(0.0), vec4(1.5), fuera)) * step(vec4(-0.5), dist) * (vec4(1.0) - smoothstep(vec4(6.0), vec4(6.9), dist));
	vec4 tope = vec4(0.8, 0.8, 2.0, 2.0) + max(dist - vec4(3.0), vec4(0.0)) * 0.727;
	vec4 b = vec4(1.0, atras, 1.0, 1.0) * vale * max(vec4(0.0), vec4(alto) - tope);
	return max(max(b.x, b.y), max(b.z, b.w));
}

void vertex() {
	vec3 en_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Solo el giro: 0 hasta unos 101° de giro, 1 desde unos 130°. Es la cámara principal también en la pasada de sombras.
	float atras = smoothstep(0.2, 0.65, -normalize(MAIN_CAM_INV_VIEW_MATRIX[2].xz).y) * hundir_escala;
	float baja = hundir_atras * atras;                                 // igual para todos los vértices de la pieza
	v_oscuro = max(oscuro_fijo, atras * smoothstep(0.1, 0.9, hundir_atras));
	v_abre = 1.0 - v_oscuro;
	if (radial > 0.0) {
		vec2 fuera = normalize(en_mundo.xz - radial_centro);
		float al_sur = smoothstep(0.3, 0.75, fuera.y);
		float al_norte = smoothstep(0.3, 0.75, -fuera.y);
		float alto = en_mundo.y - y_suelo;
		float tope = mix(mix(radial_lado, radial_alto, al_sur), radial_fondo, al_norte);
		float fija = max(0.0, alto - tope);
		fija = max(fija, max(baja_paso(en_mundo.xz, alto, paso_a, atras), baja_paso(en_mundo.xz, alto, paso_b, atras)));
		baja = max(fija, atras * al_norte * max(0.0, alto - radial_alto));
		v_oscuro = max(al_sur, atras * al_norte);
		v_abre = 1.0 - v_oscuro;
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, -baja, 0.0);
	v_mundo = en_mundo;                                                // la textura y el pie no resbalan por la roca al hundirse
	v_alto = en_mundo.y - baja - y_suelo;
	v_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 c;
	vec3 mapa_normal;
	if (triplanar > 0.0) {
		vec3 peso = pow(abs(v_normal), vec3(3.0));
		peso /= peso.x + peso.y + peso.z;
		vec3 q = v_mundo * triplanar;
		c = texture(t_color, q.zy).rgb * peso.x + texture(t_color, q.xz).rgb * peso.y + texture(t_color, q.xy).rgb * peso.z;
		mapa_normal = texture(t_normal, q.zy).rgb * peso.x + texture(t_normal, q.xz).rgb * peso.y + texture(t_normal, q.xy).rgb * peso.z;
	} else {
		c = texture(t_color, UV).rgb;
		mapa_normal = texture(t_normal, UV).rgb;
	}
	// Máscaras sobre el color tal como se ve (gamma aproximada), para no depender del espacio lineal.
	vec3 s = sqrt(c);
	float musgo = smoothstep(0.005, 0.07, s.g - max(s.r * 0.99, s.b));
	// Musgo amarillo (verde y rojo parejos y poco azul). La colada (igualar > 0) no tiene: su crema se confundiría.
	float mostaza = smoothstep(0.76, 0.88, s.g / max(0.001, s.r)) * smoothstep(0.07, 0.18, s.g - s.b) * step(igualar, 0.001);
	musgo = max(musgo, mostaza);
	float calida = smoothstep(umbral_calida.x, umbral_calida.y, s.r - s.b) * (1.0 - musgo);        // madera, óxido, crema
	float piedra = (1.0 - musgo) * (1.0 - calida);
	float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
	vec3 tono = gris_calido / max(0.001, dot(gris_calido, vec3(0.2126, 0.7152, 0.0722)));
	c = mix(c, luma * tono, calido * piedra);
	c = mix(c, luma * tono, vetas * calida);
	float claro = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(c, musgo_tono * (claro / max(0.001, dot(musgo_tono, vec3(0.2126, 0.7152, 0.0722)))) * 0.48, apagar_musgo * musgo);
	float es_crema = smoothstep(0.03, 0.1, s.r - s.b) * (1.0 - musgo);
	c = mix(c, crema_media, igualar * es_crema);
	c *= mix(1.0, brillo_crema, es_crema);
	c *= claridad * mix(1.0, oscuro_bajo, v_oscuro);
	c *= mix(pie, 1.0, smoothstep(y_suelo - 0.05, y_suelo + 0.8, v_mundo.y));
	c *= COLOR.rgb;
	ALBEDO = c;
	NORMAL_MAP = mapa_normal;
	NORMAL_MAP_DEPTH = relieve;
	ROUGHNESS = rugosidad;
	SPECULAR = 0.25;
	EMISSION = c * relleno;
	// El hueco, solo para lo que sigue alto: en un muro ya hundido no se ve abrirse un agujero al andar.
	float radio = oc_jugador.w * 0.5 * v_abre;                          // la mitad: solo cuando la roca le tapa el cuerpo
	if (radio > 0.05 && !IN_SHADOW_PASS && v_alto > pie_visible) {
		vec3 pv = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
		vec2 f = VERTEX.xy;
		if (PROJECTION_MATRIX[3][3] < 0.5) {
			f = VERTEX.xy * (pv.z / VERTEX.z);
		}
		float d = length(f - pv.xy);
		if ((-VERTEX.z) < (-pv.z - 0.5) && d < radio) {
			if (smoothstep(radio * 0.55, radio, d) < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
				discard;
			}
		}
	}
}
