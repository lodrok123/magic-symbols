shader_type spatial;
render_mode cull_disabled;

// 27/12/2026 · El metal de la tapadera del goblin (Pablo: «le falta pulido»: al rojo se volvía un círculo naranja plano). En frío es el mismo cobre de antes
// (mismo color, metal, rugosidad y un hilo de brillo para la cueva). Al calentarse, el calor nace en el centro de la cara (donde da el haz) y llega al borde;
// cerco, reborde, remaches y asa van por detrás (`retraso`) y el relieve se sigue viendo porque el brillo se sombrea con la normal. Al enfriarse se apaga
// primero el borde y quedan un tono tiznado y brasas en el centro. Los pone `TapaderaViva3D`.

uniform vec3 color_base : source_color = vec3(0.72, 0.36, 0.22);
uniform sampler2D textura : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D textura_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float fuerza_normal = 0.0;
uniform float color_vertice = 0.0;
uniform float metalico = 0.55;
uniform float rugosidad = 0.35;
uniform float brillo_frio = 0.14;
uniform float modelado = 0.0;           // 28/12: luz propia fija a la cámara: los niveles son casi todo ambiente y sin ella el relieve no se lee

uniform float lustre_ancho = 0.34;      // el brillo de cobre pulido, ancho y anaranjado
uniform float lustre_vivo = 0.42;       // y el dorado que salta de golpe en golpe

uniform mat4 al_disco = mat4(1.0);      // de la malla al espacio de la tapadera (z = la cara)
uniform mat3 al_disco_n = mat3(1.0);    // lo mismo para la normal
uniform float radio_disco = 0.285;
uniform float calor = 0.0;
uniform float enfria = 0.0;             // 0 calentándose · 1 enfriándose
uniform float retraso = 0.0;            // cantos, asa e interior van por detrás
uniform float potencia = 1.0;
uniform vec3 tono_tibio : source_color = vec3(0.56, 0.05, 0.0);
uniform vec3 tono_rojo : source_color = vec3(0.80, 0.07, 0.01);
uniform vec3 tono_vivo : source_color = vec3(1.0, 0.36, 0.04);
uniform sampler2D sombra_asa : hint_default_black, filter_linear, repeat_disable;   // dónde está el asa vista de frente: a su pie el plato brilla menos y el asa se despega
uniform float con_textura = 0.0;
uniform vec4 golpe = vec4(0.0);         // xy = dónde ha dado · z = edad 0..1 · w = fuerza

varying vec3 en_disco;
varying vec3 normal_disco;
varying vec3 tangente_disco;
varying vec3 binormal_disco;
varying vec3 frente_vista;             // hacia dónde mira la tapadera, visto desde la cámara

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	en_disco = (al_disco * vec4(VERTEX, 1.0)).xyz;
	normal_disco = al_disco_n * NORMAL;
	tangente_disco = al_disco_n * TANGENT;
	binormal_disco = al_disco_n * BINORMAL;
	frente_vista = (MODELVIEW_MATRIX * vec4(inverse(mat3(al_disco)) * vec3(0.0, 0.0, 1.0), 0.0)).xyz;
}

void fragment() {
	vec4 t = texture(textura, UV);
	vec3 base = color_base * t.rgb * mix(vec3(1.0), COLOR.rgb, color_vertice);
	vec2 p = en_disco.xy;
	float r = clamp(length(p) / radio_disco, 0.0, 1.0);
	float martillo = ruido(p * 38.0);                       // los golpes de martillo del cobre
	float grano = ruido(p * 90.0 + 7.3);
	// Sube: del centro al borde. Baja: el borde se apaga antes.
	float sube = clamp(calor * 2.15 - r * 1.20 - retraso, 0.0, 1.0);
	float baja = clamp(calor * 1.55 - r * 1.05 - retraso * 0.5, 0.0, 1.0);
	float h = mix(sube, baja, enfria);
	// Recién empezado, el centro ya se ve rojo desde la cámara del juego.
	float centro = smoothstep(0.08, 0.24, calor) * (1.0 - smoothstep(0.18, 0.70, r)) * (1.0 - enfria);
	h = max(h, centro * 0.60 * potencia);
	h = clamp(h + (martillo - 0.5) * 0.16 * smoothstep(0.02, 0.2, calor), 0.0, 1.0);

	vec3 tono = mix(tono_tibio, tono_rojo, smoothstep(0.12, 0.55, h));
	tono = mix(tono, tono_vivo, smoothstep(0.62, 1.0, h) * (1.0 - 0.80 * smoothstep(0.12, 0.85, r)));
	// Relieve: una luz fija sobre la propia tapadera, para que cantos, cerco, asa y remaches se sigan distinguiendo cuando brilla ella sola.
	// 28/12: con el mapa de normales, para que el martillado y el canal también modulen el rojo (la misma mezcla que hace Godot con NORMAL_MAP).
	vec3 mapa = vec3(texture(textura_normal, UV).rg * 2.0 - 1.0, 0.0);
	mapa.z = sqrt(max(0.0, 1.0 - dot(mapa.xy, mapa.xy)));
	vec3 liso = normalize(normal_disco);
	vec3 con_relieve = normalize(tangente_disco) * mapa.x + normalize(binormal_disco) * mapa.y + liso * mapa.z;
	vec3 n = normalize(mix(liso, con_relieve, clamp(fuerza_normal, 0.0, 1.0)));
	float luz = clamp(dot(n, normalize(vec3(-0.45, 0.60, 0.66))), 0.0, 1.0);
	float relieve = mix(0.22, 1.12, pow(luz, 2.2));
	float dibujo = 0.80 + 0.40 * martillo + 0.14 * (grano - 0.5);
	float asa = 1.0 - 0.52 * smoothstep(0.25, 0.70, calor) * smoothstep(0.0, 0.55, texture(sombra_asa, p / (2.0 * radio_disco) + 0.5).r);
	// Con textura (el modelo), su dibujo sigue mandando cuando brilla: lo oscuro (hollín, juntas, muescas) brilla menos y lo pulido más.
	float claro = dot(t.rgb, vec3(0.45, 0.45, 0.10));
	dibujo *= mix(1.0, clamp(0.14 + claro * 3.0, 0.22, 1.40), con_textura);      // el atlas manda: hollín y abolladuras brillan menos
	float latido = 1.0 + 0.11 * sin(TIME * 8.5 - r * 3.0);
	float visto = smoothstep(0.02, 0.32, h);
	vec3 brillo = tono * visto * relieve * dibujo * asa * latido * potencia;

	// Lo que ha estado al rojo queda oscuro (tiznado) mientras se enfría.
	float tizne = enfria * smoothstep(0.02, 0.22, calor) * (1.0 - smoothstep(0.2, 0.7, h));
	vec3 albedo = mix(base, base * 0.16, smoothstep(0.04, 0.55, h));
	albedo = mix(albedo, base * 0.30, tizne);
	// Brasas en el centro: motas que parpadean.
	float mota = smoothstep(0.60, 0.84, ruido(p * 46.0 + vec2(3.1, 9.7)));
	float parpadeo = 0.65 + 0.35 * sin(TIME * 6.0 + ruido(p * 17.0) * 12.0);
	float brasas = enfria * mota * parpadeo * (1.0 - smoothstep(0.22, 0.62, r)) * smoothstep(0.03, 0.16, calor) * (1.0 - smoothstep(0.55, 0.9, h));
	brillo += tono_vivo * brasas * 0.85;
	brillo *= 1.0 + 0.9 * centro * (1.0 - smoothstep(0.30, 0.70, calor));

	// El golpe parado: un fogonazo pequeño e irregular donde ha dado, unos 0,08 s (las chispas saltan aparte).
	vec3 destello = vec3(0.0);
	if (golpe.w > 0.001) {
		float d = distance(p, golpe.xy);
		float ang = atan(p.y - golpe.y, p.x - golpe.x);
		float pico = ruido(vec2(ang * 3.2 + golpe.x * 71.0, golpe.y * 53.0));
		float borde = 0.012 + 0.050 * pico * pico;
		float nucleo = (1.0 - smoothstep(borde * 0.35, borde, d)) * (1.0 - smoothstep(0.14, 0.27, golpe.z));
		destello = vec3(1.0, 0.56, 0.16) * nucleo * 2.6 * golpe.w;
	}

	// Luz propia, fija en pantalla (arriba a la izquierda): al girar la tapadera, la sombra y el lustre recorren la chapa. No depende del nivel.
	vec3 nv = normalize(mix(NORMAL, TANGENT * mapa.x + BINORMAL * mapa.y + NORMAL * mapa.z, clamp(fuerza_normal, 0.0, 1.0)));
	vec3 clave = normalize(vec3(-0.45, 0.62, 0.64));
	// La sombra usa el relieve a medias: entero, el martillado parecía cuero. El lustre lo usa casi entero y se rompe en los golpes.
	vec3 frente = normalize(frente_vista);
	vec3 suave = normalize(mix(NORMAL, nv, 0.6));
	float forma = mix(1.0, mix(0.60, 1.28, smoothstep(-0.25, 0.95, dot(suave, normalize(clave + frente * 0.6)))), modelado);
	// El goblin se ve desde arriba y la tapa mira al frente: un reflejo fijo en pantalla caería siempre fuera. Sigue a la tapa a medias, así se
	// desliza por la cúpula al girar sin perderse.
	vec3 medio = normalize(mix(normalize(clave + vec3(0.0, 0.0, 1.0)), normalize(frente + vec3(-0.16, 0.24, 0.0)), 0.72));
	float en_frio = modelado * (1.0 - smoothstep(0.0, 0.3, h)) * (1.0 - tizne);
	float ancho = pow(max(dot(normalize(mix(NORMAL, nv, 0.45)), medio), 0.0), 34.0);
	float vivo = pow(max(dot(nv, medio), 0.0), 150.0);
	vec3 lustre = (vec3(1.0, 0.50, 0.22) * ancho * lustre_ancho + vec3(1.0, 0.78, 0.52) * vivo * lustre_vivo) * en_frio * (0.20 + 1.3 * t.rgb.r);
	albedo *= forma;

	ALBEDO = albedo;
	METALLIC = mix(metalico, 0.08, smoothstep(0.0, 0.5, max(h, tizne)));
	ROUGHNESS = mix(rugosidad, 0.78, max(smoothstep(0.1, 0.7, h), tizne));
	NORMAL_MAP = texture(textura_normal, UV).rgb;
	NORMAL_MAP_DEPTH = fuerza_normal;
	EMISSION = base * brillo_frio * forma * (1.0 - smoothstep(0.0, 0.3, h)) * (1.0 - tizne) + lustre + brillo + destello;
}
