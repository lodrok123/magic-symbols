shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Piezas de roca de la cueva (hoja cueva_piezas, 31/12). La usa presentacion/muros_piezas_cueva.gd.
// Hace varias cosas sobre el material de Meshy: abate la parte alta que queda entre la cámara y la jugadora (la misma cuenta que CORTE en
// pasadizo_natural.gd, sin la erosión ni el desvío), lleva la piedra hacia un gris cálido y la aclara. El musgo, el óxido, la crema de la
// colada y la madera no se tocan.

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
uniform float abatir : hint_range(0.0, 1.0) = 1.0;
uniform float triplanar = 0.0;                                        // > 0: proyecta por el mundo (la roca de fondo, sin UV propias)

// Colada: acerca sus tonos cálidos a un crema medio (menos contraste entre vetas claras y oscuras).
uniform vec3 crema_media : source_color = vec3(0.74, 0.61, 0.46);
uniform float igualar : hint_range(0.0, 1.0) = 0.0;
uniform float brillo_crema = 1.0;
// El musgo de Meshy tira a mostaza: va a un verde oliva apagado, como el del suelo de la cueva.
uniform vec3 musgo_tono : source_color = vec3(0.30, 0.37, 0.21);
uniform float apagar_musgo : hint_range(0.0, 1.0) = 0.9;
uniform float vetas : hint_range(0.0, 1.0) = 0.0;                      // cuánto se apagan las vetas naranjas de la piedra
uniform float pie_abatido = 0.42;                                      // alto sobre el suelo a partir del que actúa el abatimiento
uniform float pie_visible = 0.55;                                      // de aquí para abajo ni el abatimiento ni el hueco quitan roca
// Hueco de la oclusión del juego (el mismo de las rocas de ahora, presentacion/ocluso_3d.gd): se abre cuando algo tapa a la jugadora.
global uniform vec4 oc_jugador;

varying vec3 v_normal;

varying vec3 v_mundo;
varying float v_bajado;                                               // cuánto se ha abatido (0 a 1)
varying float v_alto;                                                 // altura sobre el suelo ya abatida

void vertex() {
	vec3 wtf = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 ojo_tf = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	vec3 atras_tf = MAIN_CAM_INV_VIEW_MATRIX[2].xyz;
	vec2 centro_tf = ojo_tf.xz - atras_tf.xz * (ojo_tf.y - 0.45) / max(0.2, atras_tf.y);
	vec2 z_tf = normalize(atras_tf.xz);
	vec2 rel_tf = wtf.xz - centro_tf;
	float frente_tf = smoothstep(-0.4, 2.6, dot(rel_tf, z_tf));                      // rampa larga: sin cortes rectos
	float lado_tf = 1.0 - smoothstep(3.2, 6.8, abs(dot(rel_tf, vec2(z_tf.y, -z_tf.x))));
	float bajar_tf = abatir * frente_tf * lado_tf * (1.0 - smoothstep(4.4, 8.0, length(rel_tf)));
	// Solo se abate lo que sobresale del pie: lo que es muro sigue asomando del suelo.
	float base_tf = y_suelo + pie_abatido;
	float baja_tf = 0.94 * bajar_tf * max(0.0, wtf.y - base_tf);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, -baja_tf, 0.0);
	v_mundo = wtf;
	v_bajado = bajar_tf * smoothstep(base_tf, base_tf + 0.8, wtf.y);
	v_alto = wtf.y - baja_tf - y_suelo;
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
	c *= claridad;
	c *= mix(mix(pie, 1.0, v_bajado), 1.0, smoothstep(y_suelo - 0.05, y_suelo + 0.8, v_mundo.y));
	c *= COLOR.rgb;
	ALBEDO = c;
	NORMAL_MAP = mapa_normal;
	NORMAL_MAP_DEPTH = relieve;
	ROUGHNESS = rugosidad;
	SPECULAR = 0.25;
	EMISSION = c * (relleno + (triplanar > 0.0 ? 0.1 : 0.35) * v_bajado);   // lo abatido enseña caras sin luz: que no se vaya a negro (la masa de fondo, menos, para que no parezca suelo)
	if (oc_jugador.w > 0.0 && !IN_SHADOW_PASS && v_alto > pie_visible) {
		vec3 pv = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
		vec2 f = VERTEX.xy;
		if (PROJECTION_MATRIX[3][3] < 0.5) {
			f = VERTEX.xy * (pv.z / VERTEX.z);
		}
		float d = length(f - pv.xy);
		if ((-VERTEX.z) < (-pv.z - 0.5) && d < oc_jugador.w) {
			if (smoothstep(oc_jugador.w * 0.55, oc_jugador.w, d) < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
				discard;
			}
		}
	}
}
