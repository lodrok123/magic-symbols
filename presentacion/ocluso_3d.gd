class_name Ocluso3D
extends RefCounted

## TRANSPARENCIA ALREDEDOR DEL JUGADOR (y recorte del toldo del puesto).
##
## Lo que queda ENTRE la cámara y el jugador (árboles, setos, el puesto...) se vuelve translúcido en un círculo de
## pantalla centrado en él, para que no se pierda detrás del decorado. Es un descarte con trama (dither), sin mezcla
## alfa: no ordena nada, no cuesta overdraw y no rompe la sombra.
##
## Cómo funciona:
##   - `preparar()` registra UN parámetro de shader global ("oc_jugador": xyz = pecho del jugador, w = radio en metros,
##     0 = apagado). Se llama una vez antes de crear materiales.
##   - `convertir(material)` devuelve un ShaderMaterial equivalente al StandardMaterial3D de Meshy (albedo, color,
##     metálico/rugosidad, normal, emisión, culling) que además lee ese parámetro. Lo que no sea un material opaco
##     normal (transparente, sin sombreado) se deja como está.
##   - `actualizar(pos, radio)` se llama cada frame con la posición del jugador.
##   - `poner_color` / `poner_emision` tintan cualquiera de los dos tipos de material (Reactivo3D los usa).
##   - `recortar_toldo(malla)` quita del puesto de mercado la parte DELANTERA del toldo, que desde la cámara del juego
##     tapaba al tendero.
##
##   - V6: el mismo material trae los uniforms `quemado` y `disolver` (ver más abajo); `convertir_nodo` lo pone en una pieza ya montada (el escudo).
##
## Pj3D, VFX, suelo y hierba no pasan por aquí (no se vuelven translúcidos).

const PARAM: String = "oc_jugador"
const PARAMS_APARTAR: PackedStringArray = ["ap_p", "ap_r1", "ap_r2", "ap_r3", "ap_r4", "ap_r5"]     ## W5: ver el shader común
const ALFA_MIN: float = 0.12            ## opacidad en el centro del círculo (0 = agujero limpio)
const MARGEN_PROFUNDIDAD: float = 0.5   ## lo que está a menos de esto por detrás del jugador no se recorta

## --- V6 (docs/PLAN_EOW_VISUAL.md): QUEMADO y DISOLVER POR CELDAS en el mismo material ---
## Dos uniforms 0..1 que el Juego anima desde `Reactivo3D` y `Escudo3D` (nada de partículas, igual que en EoW):
##   quemado   albedo × carbón con una máscara de ruido cuyo frente avanza (de abajo arriba y con ruido); en el frente, brasas naranjas
##             emisivas que parpadean; hacia el final lo ya quemado pasa de carbón a ceniza gris. 0 = sano (sin coste: el bloque no se ejecuta).
##   disolver  celdas Voronoi (en coordenadas del OBJETO, a escala de mundo) que desaparecen una a una con un borde brillante del color
##             `disolver_color`. Se descarta en el pipeline opaco (como el dither del jugador), así que la sombra se deshace a la vez.
## Por qué uniforms normales y no `instance uniform`: cada objeto reactivo YA trae sus copias de material (`Reactivo3D._recoger_materiales`) y el
## escudo se las pide aquí (`convertir_nodo`), así que no se duplica nada; y un instance uniform afectaría a todos los materiales de la malla.
## Con `usar_quemado_disolver = false` el Juego vuelve al comportamiento anterior (tinte uniforme CHAMUSCADO y encoger al consumirse).
static var usar_quemado_disolver: bool = true

## Bloque de ambiente: la rampa toon del decorado (la de suelo, agua y lecho). alse vuelve a la luz Lambert de antes SIN recompilar:
## es un global (amb_rampa), asi que cambia a la vez todos los materiales ya creados (para comparar A/B en la misma escena).
static var usar_rampa: bool = true:
	set(v):
		usar_rampa = v
		Ambiente3D.poner_rampa(v)
const QUEMADO_CARBON: Color = Color(0.11, 0.095, 0.085)     ## lo que multiplica al albedo donde ya pasó el frente
const QUEMADO_CENIZA: Color = Color(0.52, 0.51, 0.49)       ## color al que tiende lo quemado al final (ceniza gris)
const QUEMADO_BRASA: Color = Color(1.0, 0.42, 0.08)         ## brasas en el frente
const QUEMADO_BRASA_ENERGIA: float = 2.0
const QUEMADO_ANCHO_FRENTE: float = 0.22                    ## grosor del frente (en unidades de la máscara 0..1; más = frente más difuso)
const QUEMADO_RUIDO_ESCALA: float = 4.0                     ## frecuencia del ruido de la máscara, en 1/m (mayor = manchas más pequeñas)
const DISOLVER_CELDA: float = 0.2                           ## tamaño de celda Voronoi en metros (objetos del decorado)
const DISOLVER_CELDA_ESCUDO: float = 0.085                  ## el escudo mide 0,55 m: con 0,2 serían dos celdas
const DISOLVER_BORDE: float = 0.2                           ## anchura del borde brillante (fracción de la «vida» de cada celda)
const DISOLVER_COLOR: Color = Color(1.0, 0.5, 0.12)         ## color del borde (se puede cambiar por material: `poner_disolver_color`)
const DISOLVER_ENERGIA: float = 1.8

static var _listo: bool = false
static var _shaders: Dictionary = {}    ## variante de culling -> Shader

const CODIGO: String = """
shader_type spatial;
render_mode CULL;

global uniform vec4 oc_jugador;
// Bloque de ambiente (Ambiente3D): amb_sombra = (rgb lo que llega a la sombra, ya en lineal; a = contraste base de la rampa); amb_rampa.x = 1 rampa toon, 0 luz Lambert de siempre.
global uniform vec4 amb_sombra;
global uniform vec4 amb_rampa;
// W5 (2/11): arbustos y helechos se apartan al pasar la jugadora. `ap_p` = (pie xyz, radio; 0 = apagado) y `ap_r1..5` = rastro (xyz, peso del muelle), que escribe `Caminar3D`.
global uniform vec4 ap_p;
global uniform vec4 ap_r1;
global uniform vec4 ap_r2;
global uniform vec4 ap_r3;
global uniform vec4 ap_r4;
global uniform vec4 ap_r5;
// 7/12 (Pablo: «enredaderas y viento»): el viento es uno para todo el mapa. `vi_viento` = (dirección x, dirección z, fuerza de las rachas, 0) y
// `vi_rafaga` = el soplo de un impacto (centro x, centro z, radio del frente, fuerza; 0 = nada). Los escribe `Ocluso3D` (viento_global / tick_rafaga).
global uniform vec4 vi_viento;
global uniform vec4 vi_rafaga;
global uniform vec4 vi_rafaga2;     // (velocidad del frente m/s, vaivén Hz, amortiguación, duración del vaivén s)
uniform float rampa_contraste = 1.0;   // offset por FAMILIA dentro de la rampa comun (no hay rampa propia): multiplica a amb_sombra.a
uniform float rampa_sombra = 1.0;      // 1 = tinte de sombra completo, 0 = sin tinte (la sombra no se enfria)
uniform float apartar = 0.0;            // 0 = no se aparta; > 0 = fuerza (1 = arbusto). Solo `poner_apartar` lo sube

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 color : source_color = vec4(1.0);
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_emision : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 emision : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emision_energia = 1.0;
uniform float metalico = 0.0;
uniform float rugosidad = 1.0;
uniform float especular = 0.5;
uniform float usa_orm = 0.0;
uniform float usa_normal = 0.0;
uniform float usa_vertex = 0.0;
uniform float caras_iguales = 0.0;      // 2/12: tarjetas de hierba con UNA normal fija (hacia arriba): la cara de atrás se ilumina como la de delante (si no, vista por detrás sale negra)
uniform float alfa_min = 0.12;
uniform float cerca_camara = 0.0;       // 10/12: > 0 = en perspectiva, lo que está a menos de esto de la cámara (u) se desvanece con trama (una copa pegada a la cámara tapaba media pantalla). 0 = apagado, como siempre
uniform float recorte = 0.0;           // 7/11: recorte por alfa de la textura (follaje de tarjetas). 0 = sin recorte (todo lo que no era alpha scissor); > 0 = umbral del material de origen
uniform float margen = 0.5;
uniform vec3 uv_escala = vec3(1.0);
uniform vec3 uv_desp = vec3(0.0);

// V6: quemado y disolver por celdas (ver el comentario de la clase).
uniform float quemado : hint_range(0.0, 1.0) = 0.0;
// Combustibles: frente desde el impacto, compartido por todas las mallas del objeto.
uniform float combustion_activa = 0.0;
uniform vec3 combustion_origen = vec3(0.0);
uniform mat4 combustion_espacio;
uniform float combustion_radio = 1.0;
uniform float combustion_progreso = 0.0;
uniform float combustion_calor = 0.0;
uniform float combustion_tela = 0.0;
uniform float combustion_fibra = 0.0;
uniform float combustion_humedad = 0.0;
// Reacciones de hongos: cero en el resto del decorado.
uniform float seta_contraccion = 0.0;
uniform float seta_hielo = 0.0;
uniform float seta_agua = 0.0;
uniform float seta_resonante = 0.0;
uniform float obj_mojado = 0.0;
uniform float obj_hielo = 0.0;
uniform float obj_frente_hielo = 1.0;
uniform float obj_calor = 0.0;
uniform float obj_energia = 0.0;
uniform float obj_agotado = 0.0;
uniform float obj_frutos_vacios = 0.0;
varying vec3 combustion_pos;
uniform float disolver : hint_range(0.0, 1.0) = 0.0;
uniform vec4 carbon_color : source_color = vec4(0.11, 0.095, 0.085, 1.0);
uniform vec4 ceniza_color : source_color = vec4(0.52, 0.51, 0.49, 1.0);
uniform vec4 brasa_color : source_color = vec4(1.0, 0.42, 0.08, 1.0);
uniform float brasa_energia = 2.0;
uniform float frente = 0.22;
uniform float ruido_escala = 4.0;
uniform float celda = 0.2;
uniform float borde = 0.2;
uniform vec4 disolver_color : source_color = vec4(1.0, 0.5, 0.12, 1.0);
uniform float disolver_energia = 3.0;
uniform float corte_y = -1000.0;        // V6 restos: por debajo de esta altura del MUNDO no se dibuja (la enredadera brota de la tierra). -1000 = sin efecto
uniform vec2 caja_y = vec2(0.0, 0.0);   // y mínima y alto de la malla (espacio local): da la altura para que el fuego suba
uniform float viento = 0.0;             // bloque 1 EoW: árboles y arbustos se mecen (0 = quieto). Necesita caja_y para saber qué es copa y qué es pie
uniform float viento_desde = 0.0;       // 16/12 (Pablo: «el viento no debería afectar a los troncos»): fracción de la altura donde empieza la copa; por debajo, quieto

uniform sampler2D contacto_suelo : filter_linear, repeat_disable;
uniform vec2 contacto_altura = vec2(0.0);
uniform float contacto_extension = 1.0;
uniform float fuerza_contacto = 0.0;
uniform vec3 paleta_copa : source_color = vec3(0.5);
uniform float fuerza_paleta_copa = 0.0;
uniform float piedra_mate = 0.0;
uniform float musgo_ruina = 0.0;
uniform vec2 musgo_altura = vec2(0.0, 1.0);
varying vec2 contacto_xz;

varying vec3 po;    // posición en el objeto, a escala de mundo (la celda no cambia si lo escalan)
varying float vy;   // altura local
varying float wy;   // altura en el MUNDO (solo para corte_y)

float h31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 h33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1.0, 0.0, 0.0)), f.x), mix(h31(i + vec3(0.0, 1.0, 0.0)), h31(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(h31(i + vec3(0.0, 0.0, 1.0)), h31(i + vec3(1.0, 0.0, 1.0)), f.x), mix(h31(i + vec3(0.0, 1.0, 1.0)), h31(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

// Voronoi 3D: x = identificador aleatorio de la celda (0..1), y = distancia al punto, z = distancia al borde de la celda.
vec3 voronoi(vec3 p) {
	vec3 ip = floor(p);
	vec3 fp = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int k = -1; k <= 1; k++) {
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec3 g = vec3(float(i), float(j), float(k));
				float d = length(g + h33(ip + g) - fp);
				if (d < d1) {
					d2 = d1;
					d1 = d;
					id = h31(ip + g + 17.0);
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return vec3(id, d1, d2 - d1);
}

vec2 apartar_de(vec2 o, vec4 r, float radio) {
	vec2 d = o - r.xz;
	return normalize(d + vec2(0.001, 0.0)) * (1.0 - smoothstep(0.0, radio, length(d))) * r.w;
}

// RACHA (7/12): un frente de viento más fuerte que cruza el mapa en la dirección del viento, unos 7 s entre una y otra; su fuerza cambia
// despacio de un sitio a otro para que no sean todas iguales. 0 = calma, 1 = racha plena. La misma cuenta está en la hierba (Hierba3D).
float racha_en(vec2 p, vec2 dir) {
	float r = smoothstep(0.45, 1.0, sin(dot(p, dir) * 0.11 - TIME * 0.85) * 0.5 + 0.5);
	return r * (0.6 + 0.4 * sin(dot(p, vec2(-dir.y, dir.x)) * 0.07 + TIME * 0.23));
}

// RÁFAGA (7/12): cuánto se inclina hacia fuera una planta a `d` m del impacto. Su vaivén amortiguado empieza cuando le llega el frente
// (`r` = vi_rafaga: centro, segundos, fuerza; `p` = vi_rafaga2) y se apaga con la distancia hasta `alcance`. La misma cuenta, en la hierba.
float rafaga_muelle(float d, vec4 r, vec4 p, float alcance) {
	float tau = r.z - d / max(p.x, 0.1);
	if (r.w == 0.0 || tau <= 0.0 || tau >= p.w) {
		return 0.0;
	}
	float m = exp(-p.z * tau) * cos(6.2832 * p.y * tau) * (1.0 - tau / p.w) * (1.0 - exp(-tau * 30.0));
	return r.w * m * (1.0 - smoothstep(alcance * 0.3, alcance, d));
}

instance uniform float mata_id = 0.0;
instance uniform vec4 mata_impacto = vec4(0.0);
instance uniform vec4 mata_pie = vec4(0.0);
varying float mojado_mata;
void vertex() {
	if (seta_contraccion > 0.0 && caja_y.y > 0.0001) {
		float copa = smoothstep(0.30, 0.65, (VERTEX.y - caja_y.x) / caja_y.y);
		VERTEX.xz *= 1.0 - 0.13 * copa * seta_contraccion;
		VERTEX.y -= caja_y.y * 0.07 * copa * seta_contraccion;
	}
	combustion_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	po = VERTEX * length(MODEL_MATRIX[0].xyz);
	vy = VERTEX.y;
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	if (fuerza_contacto > 0.0) {
		contacto_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	}
	// VIENTO (como la vegetación de EoW: toda la mata se balancea y las puntas aletean). El peso sale de la altura dentro de la malla: el pie
	// no se mueve y la copa sí. Se mide en metros del mundo (sirve igual con piezas escaladas) y la fase sale de la posición de la copia, para
	// que dos árboles vecinos no se muevan a la vez. Va después de po/vy/wy: el quemado y el disolver no «bailan» con la copa.
	if (viento > 0.0 && caja_y.y > 0.0001) {
		// 16/12: el peso cuenta desde donde empieza la copa (`viento_desde`): el tronco no se inclina; la copa se mece sobre él.
		float h = clamp((VERTEX.y - caja_y.x - viento_desde * caja_y.y) / max(caja_y.y * (1.0 - viento_desde), 0.0001), 0.0, 1.0);
		vec3 base_w = MODEL_MATRIX[3].xyz;
		float fase = base_w.x * 0.31 + base_w.z * 0.47;
		// 7/12: dirección común (`vi_viento`; sin registrar vale 0 y se usa la de siempre) y RACHAS: al pasar una, la mata se inclina a favor del
		// viento, se mece más y las puntas aletean más deprisa.
		vec2 dir2 = length(vi_viento.xy) > 0.01 ? normalize(vi_viento.xy) : vec2(0.8, 0.6);
		float racha = racha_en(base_w.xz, dir2) * vi_viento.z;
		float balanceo = (sin(TIME * 1.3 + fase) * 0.7 + sin(TIME * 2.1 + fase * 1.9) * 0.3) * (1.0 + 0.8 * racha);
		// 12/12 (Pablo, vídeo: «hay un temblor irreal en los árboles»): la racha multiplicaba a TIME dentro del seno (`TIME * (5.7 + 2.5 * racha)`), así que al
		// cambiar la racha la fase saltaba `TIME * 2.5 * Δracha`: con un minuto de juego, las puntas vibraban a más de 20 veces por segundo, y peor cuanto más
		// rato abierto. Ahora la frecuencia es fija y la racha solo cambia cuánto aletean. La fase entre vértices se mide en METROS (antes en unidades de la malla:
		// en un pino grande cada vértice iba por su cuenta y la copa «hervía»): los vértices vecinos se mueven juntos.
		float esc = length(MODEL_MATRIX[0].xyz);
		float aleteo = sin(TIME * 5.7 + dot(VERTEX * esc, vec3(1.7, 1.3, 1.5)) + fase) * (1.0 + 1.2 * racha);
		float alto_m = caja_y.y * esc;
		vec3 dir = vec3(dir2.x, 0.0, dir2.y);
		vec3 lado = vec3(-dir2.y, 0.0, dir2.x);
		vec3 desp = (dir * (balanceo + 1.1 * racha) * 0.035 * h * h + lado * aleteo * 0.012 * h) * alto_m * viento;
		VERTEX += (transpose(mat3(MODEL_MATRIX)) * desp) / max(esc * esc, 0.0001);
	}
	// RÁFAGA DE IMPACTO (7/12): un hechizo que golpea cerca empuja las plantas hacia fuera (lo que se mece con el viento o se aparta al pasar;
	// las piedras no). Un frente se abre desde el impacto; cada planta, al llegarle, se inclina hacia fuera y vuelve con muelle (rafaga_muelle),
	// menos cuanto más lejos (hasta vi_viento.w m). Como el viento, en metros del mundo y con el pie quieto.
	if (vi_rafaga.w != 0.0 && (viento > 0.0 || apartar > 0.0) && caja_y.y > 0.0001) {
		float h3 = clamp((VERTEX.y - caja_y.x - viento_desde * caja_y.y) / max(caja_y.y * (1.0 - viento_desde), 0.0001), 0.0, 1.0);
		vec3 base_r = MODEL_MATRIX[3].xyz;
		vec2 dr = base_r.xz - vi_rafaga.xy;
		float esc3 = length(MODEL_MATRIX[0].xyz);
		vec2 emp = normalize(dr + vec2(0.001, 0.0)) * rafaga_muelle(length(dr), vi_rafaga, vi_rafaga2, max(vi_viento.w, 2.5));
		vec3 desp3 = vec3(emp.x, 0.0, emp.y) * (h3 * h3 * 0.12 * caja_y.y * esc3);
		VERTEX += (transpose(mat3(MODEL_MATRIX)) * desp3) / max(esc3 * esc3, 0.0001);
	}
	// W5: APARTADO. La mata se inclina alejándose de la jugadora (y de su rastro, con muelle), más cuanto más alto el vértice; el pie no se mueve. Como el viento: se mide en metros del mundo.
	if (apartar > 0.0 && ap_p.w > 0.0 && caja_y.y > 0.0001) {
		float h2 = clamp((VERTEX.y - caja_y.x) / caja_y.y, 0.0, 1.0);
		vec3 base_a = MODEL_MATRIX[3].xyz;
		float esc2 = length(MODEL_MATRIX[0].xyz);
		vec2 ap = apartar_de(base_a.xz, vec4(ap_p.xyz, 1.0), ap_p.w) + apartar_de(base_a.xz, ap_r1, ap_p.w) + apartar_de(base_a.xz, ap_r2, ap_p.w)
				+ apartar_de(base_a.xz, ap_r3, ap_p.w) + apartar_de(base_a.xz, ap_r4, ap_p.w) + apartar_de(base_a.xz, ap_r5, ap_p.w);
		float am = length(ap);
		ap *= min(am, 1.0) / max(am, 0.0001);
		vec3 desp2 = vec3(ap.x, 0.0, ap.y) * (h2 * h2 * 0.3 * caja_y.y * esc2 * apartar);
		VERTEX += (transpose(mat3(MODEL_MATRIX)) * desp2) / max(esc2 * esc2, 0.0001);
	}
	// 7/12 (MS-320): un combustible que se consume no se borra entero: las ramas se encogen hacia el pie y la mata se hunde un poco
	// (como un seto que se deshace en brasas). Solo con el frente de combustión (`combustion_activa`); el resto del decorado no cambia.
	if (combustion_activa > 0.5 && disolver > 0.0 && caja_y.y > 0.0001) {
		float hc = clamp((VERTEX.y - caja_y.x) / caja_y.y, 0.0, 1.0);
		float k = smoothstep(0.0, 1.0, disolver);
		VERTEX.xz *= 1.0 - 0.30 * k * hc;
		VERTEX.y = mix(VERTEX.y, caja_y.x, 0.45 * k * hc);
	}
	mojado_mata = 0.0;
	if (mata_id > 0.5 && abs(mata_id - float(INSTANCE_ID + 1)) < 0.5) {
		vec3 p_mata = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float escala_mata = max(0.1, mata_pie.w / 1.32);
		vec3 mata_rama = (p_mata - mata_pie.xyz) / escala_mata;
		vec3 mata_frente = mata_pie.xyz - mata_impacto.xyz;
		vec2 mata_rumbo = mata_frente.xz / max(length(mata_frente.xz), 0.01);
		float mata_dist = length((p_mata - mata_impacto.xyz)*vec3(1.,.79,.73)) / escala_mata;
		float mata_edad = max(0.,mata_impacto.w-.145*max(0.,mata_dist-.31));
		float mata_onda = sin(mata_rama.x*8.+mata_rama.z*4.)*cos(mata_rama.y*9.-mata_rama.z*6.);
		float mata_peso = smoothstep(.04,1.14,mata_rama.y);
		float mata_fuerza = 1.-smoothstep(.38,1.65,mata_dist)*.76;
		mojado_mata = smoothstep(0.,.32,mata_edad)*mata_fuerza*(1.-smoothstep(3.,8.,mata_edad))*(.91+.09*mata_onda);
		float mata_latido = sin((11.+mata_onda*1.35)*mata_edad)*exp(-3.9*mata_edad)*mata_fuerza;
		float mata_temblor = sin(mata_edad*16.+mata_rama.z)*sin(mata_edad*10.)*exp(-3.45*mata_edad);
		vec3 mata_impulso = vec3(.49*mata_rumbo.x+.28*mata_rama.x,-.14,.49*mata_rumbo.y+.1*mata_rama.z);
		vec3 mata_flexion = mata_peso*(mata_impulso*mata_latido+vec3(.035*mata_onda,.075*mata_onda,.03)*mata_temblor);
		mata_flexion.y -= mojado_mata*(.035+.055*length(mata_rama.xz))*smoothstep(.02,.56,mata_rama.y);
		VERTEX += inverse(mat3(MODEL_MATRIX)) * (mata_flexion * escala_mata);
	}
}

void fragment() {
	if (wy < corte_y) {
		discard;
	}
	vec2 uv = UV * uv_escala.xy + uv_desp.xy;
	vec4 a = texture(tex_albedo, uv) * color;
	if (recorte > 0.0 && a.a < recorte) {
		discard;
	}
	if (caras_iguales > 0.5 && !FRONT_FACING) {
		// Godot da la vuelta a la normal en las caras de atrás; en una tarjeta de normal fija eso la deja mirando al suelo, sin luz. Se deshace.
		NORMAL = -NORMAL;
	}
	if (usa_vertex > 0.5) {
		a *= COLOR;
	}
	if (fuerza_contacto > 0.0) {
		float base = 1.0 - smoothstep(contacto_altura.x, contacto_altura.y, vy);
		vec3 suelo = texture(contacto_suelo, contacto_xz / contacto_extension).rgb;
		a.rgb = mix(a.rgb, suelo, base * fuerza_contacto);
	}
	if (fuerza_paleta_copa > 0.0) {
		// Selecciona verdes y turquesas de la textura. Las cortezas cálidas quedan fuera.
		float pico = max(max(a.r, a.g), max(a.b, 0.001));
		float verde = smoothstep(-0.025, 0.09, (a.g - a.r) / pico);
		verde *= smoothstep(-0.12, 0.10, (a.g - a.b) / pico);
		const vec3 pesos = vec3(0.2126, 0.7152, 0.0722);
		float valor = dot(a.rgb, pesos);
		float referencia = dot(paleta_copa, pesos);
		float ajuste = mix(valor, referencia, 0.28 * smoothstep(0.04, 0.20, valor));
		vec3 hoja = paleta_copa * (ajuste / max(referencia, 0.001));
		a.rgb = mix(a.rgb, hoja, verde * fuerza_paleta_copa);
	}
	if (musgo_ruina > 0.0) {
		float altura = clamp((vy - musgo_altura.x) / musgo_altura.y, 0.0, 1.0);
		float base = 1.0 - smoothstep(0.05, 0.53, altura);
		float arriba = max((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0);
		float manchas = ruido3(po * 4.3) * 0.73 + ruido3(po * 13.0) * 0.27;
		float cobertura = smoothstep(0.43, 0.68, manchas + base * 0.38 + arriba * 0.22);
		float valor = dot(a.rgb, vec3(0.2126, 0.7152, 0.0722));
		vec3 musgo = vec3(0.60, 0.82, 0.32) * (valor + 0.08 * manchas);
		a.rgb = mix(a.rgb, musgo, cobertura * musgo_ruina);
	}
	vec3 brillo_extra = vec3(0.0);

	// DISOLVER: cada celda tiene una «vida» aleatoria (con un sesgo para que lo alto se vaya antes); al avanzar `disolver` las celdas de vida
	// menor desaparecen y las que están a punto de hacerlo brillan. Descarta también en la pasada de sombras: la sombra se deshace con la pieza.
	if (disolver > 0.0) {
		vec3 v = voronoi(po / celda);
		float altura = caja_y.y > 0.0001 ? clamp((vy - caja_y.x) / caja_y.y, 0.0, 1.0) : 0.5;
		// 7/12 (MS-320): en un combustible las puntas se van antes (las ramas se consumen de fuera adentro) y el borde es brasa roja, no naranja claro.
		float sesgo = combustion_activa > 0.5 ? 0.6 : 0.25;
		float vida = mix(v.x, 1.0 - altura, sesgo);
		float resto = vida - disolver * (1.0 + borde);
		if (resto < 0.0) {
			discard;
		}
		float brillo = 1.0 - smoothstep(0.0, borde, resto);
		float orilla = 1.0 - smoothstep(0.0, 0.18, v.z);
		brillo *= mix(0.7, 1.0, orilla);
		vec3 borde_c = combustion_activa > 0.5 ? mix(vec3(1.0, 0.10, 0.015), vec3(1.0, 0.26, 0.03), fract(v.x * 7.31)) * 0.55 : disolver_color.rgb;
		brillo_extra += borde_c * brillo * disolver_energia;
	}

	// QUEMADO: el frente avanza con `quemado`; p es «cuándo le toca» a cada punto (ruido + altura: el fuego sube).
	if (combustion_activa > 0.5 && combustion_progreso > 0.0) {
		vec3 local_c = (combustion_espacio * vec4(combustion_pos, 1.0)).xyz;
		vec3 cp = local_c - combustion_origen;
		float n = ruido3(local_c * 12.0);
		float llegada = length(cp) / max(combustion_radio, 0.01) * 0.86 + n * 0.10;
		float avance = combustion_progreso * 1.14 - llegada;
		float carbon = smoothstep(0.0, 0.09, avance);
		float brasa = (1.0 - smoothstep(0.025, 0.10, abs(avance - 0.025))) * combustion_calor;
		// En los modelos de cuerda el hierro comparte atlas con la fibra cálida.
		float fibra = mix(1.0, smoothstep(0.025, 0.12, a.r - a.b), combustion_fibra);
		carbon *= fibra;
		brasa *= fibra;
		if (combustion_tela > 0.5 && avance > 0.15) { discard; }
		// 7/12 (MS-320): antes era albedo × 0,06 (casi negro y plano). Ahora CARBÓN MARRÓN OSCURO que conserva el relieve de la textura
		// (las vetas claras quedan algo más claras), con manchas de ceniza parda en lo más quemado y PUNTOS INCANDESCENTES que laten detrás
		// del frente (rojo y naranja, nunca amarillo) mientras queda calor. Con agua (calor 0) el carbón se queda sin brasas.
		float lum = dot(a.rgb, vec3(0.2126, 0.7152, 0.0722));
		float mota = ruido3(local_c * 9.0 + 7.0);
		vec3 carbon_c = vec3(0.085, 0.040, 0.020) * mix(0.55, 1.35, mota) * (0.55 + 1.6 * lum);
		float ceniza_c = smoothstep(0.35, 0.9, avance) * smoothstep(0.62, 0.85, ruido3(local_c * 15.0 + 2.0));
		carbon_c = mix(carbon_c, vec3(0.16, 0.135, 0.115) * mix(0.8, 1.15, mota), ceniza_c * 0.55);
		a.rgb = mix(a.rgb, carbon_c, carbon);
		a.rgb *= 1.0 - 0.23 * combustion_humedad;
		brillo_extra += vec3(1.0, 0.19, 0.012) * brasa * (1.1 + 0.35 * sin(TIME * 17.0 + n * 19.0));
		float punto = smoothstep(0.72, 0.80, ruido3(local_c * 30.0 + 3.0)) * smoothstep(0.08, 0.20, avance) * (1.0 - ceniza_c);
		float latido = 0.5 + 0.5 * sin(TIME * (2.4 + 1.8 * mota) + n * 23.0);
		vec3 brasa_c = mix(vec3(1.0, 0.07, 0.01), vec3(1.0, 0.24, 0.025), mota);
		brillo_extra += brasa_c * punto * carbon * combustion_calor * (0.35 + 1.15 * latido * latido);
	}
	if (quemado > 0.0 && combustion_activa < 0.5) {
		float n = ruido3(po * ruido_escala) * 0.65 + ruido3(po * ruido_escala * 2.7 + 5.0) * 0.35;
		n = clamp((n - 0.2) / 0.6, 0.0, 1.0);
		float altura_q = caja_y.y > 0.0001 ? clamp((vy - caja_y.x) / caja_y.y, 0.0, 1.0) : 0.5;
		float p = mix(n, altura_q, 0.35);
		float m = quemado * (1.0 + 2.0 * frente) - p;
		float c = smoothstep(0.0, frente, m);
		float banda = smoothstep(-0.02, frente * 0.3, m) * (1.0 - smoothstep(frente * 0.3, frente * 1.0, m));
		float ceniza = smoothstep(0.8, 1.0, quemado) * c;
		float mota = ruido3(po * ruido_escala * 3.0 + 11.0);
		vec3 quemada = a.rgb * carbon_color.rgb * mix(0.6, 1.5, mota);
		quemada = mix(quemada, ceniza_color.rgb * mix(0.75, 1.2, mota), ceniza);
		a.rgb = mix(a.rgb, quemada, c);
		float parpadeo = 0.65 + 0.35 * ruido3(po * ruido_escala * 4.0 + vec3(TIME * 3.0));
		float brasa = banda * parpadeo * (1.0 - smoothstep(0.85, 1.0, quemado));
		// Algunas brasas sueltas detrás del frente, que se apagan antes de llegar a ceniza.
		brasa += c * (1.0 - smoothstep(0.5, 0.9, quemado)) * smoothstep(0.72, 0.9, mota) * parpadeo * 0.4;
		brillo_extra += brasa_color.rgb * brasa_energia * brasa;
	}

	float seta_copa = caja_y.y > 0.0001 ? smoothstep(0.32, 0.65, (vy - caja_y.x) / caja_y.y) : 0.0;
	if (seta_hielo + seta_agua + seta_resonante > 0.0) {
		float grano = ruido3(po * 85.0);
		float hielo = seta_copa * seta_hielo * (0.6 + 0.4 * smoothstep(0.35, 0.7, grano));
		a.rgb = mix(a.rgb, vec3(0.63, 0.84, 0.95), hielo * 0.83);
		a.rgb *= 1.0 - seta_copa * seta_agua * 0.12;
		vec3 hongo_resonante = vec3(0.32, 0.66, 0.9) * (0.5 + dot(a.rgb, vec3(0.2126, 0.7152, 0.0722)));
		a.rgb = mix(a.rgb, hongo_resonante, seta_copa * seta_resonante * 0.78);
		brillo_extra += vec3(0.18, 0.52, 0.85) * seta_copa * seta_resonante * 0.25;
		float chispa = pow(max(0.0, sin(TIME * 2.0 + grano * 60.0)), 18.0) * smoothstep(0.85, 0.95, grano);
		brillo_extra += vec3(0.45, 0.7, 1.0) * chispa * hielo * 0.4;
	}
	if (obj_mojado + obj_hielo + obj_calor + obj_energia + obj_agotado > 0.0) {
		float fruto = smoothstep(0.42,0.62,(a.r-a.g)/max(a.r,0.001));
		if (obj_frutos_vacios > 0.5 && fruto > 0.35) { discard; }
		float trama = ruido3(po * 24.0);
		float altura_obj = caja_y.y > 0.0001 ? clamp((vy-caja_y.x)/caja_y.y,0.0,1.0) : 0.5;
		float humedo = 1.0-smoothstep(obj_mojado-0.15,obj_mojado+0.12,altura_obj+trama*0.1);
		a.rgb *= 1.0-0.22*humedo*obj_mojado;
		if (obj_hielo > 0.0) {
			// Frente irregular de abajo arriba. Las facetas quedan fijas en la pieza.
			vec3 cristal = voronoi(po * 3.65);
			float altura = altura_obj + (cristal.x-0.5)*0.13 + (trama-0.5)*0.08;
			float avance = obj_frente_hielo * 1.38 - 0.18 - altura;
			float capa = smoothstep(-0.06,0.06,avance) * smoothstep(0.0,0.16,obj_hielo);
			float arista = 1.0 - smoothstep(0.008,0.068,cristal.z);
			float filo = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),2.0);
			float filo_helado = 1.0-smoothstep(0.0,0.11,abs(avance));
			vec3 azul = mix(vec3(0.035,0.27,0.45),vec3(0.35,0.77,0.98),0.68*cristal.x+0.32*trama);
			a.rgb = mix(a.rgb,azul,0.68*capa);
			brillo_extra += vec3(0.45,0.85,1.0)*capa*(0.07+0.19*arista+0.42*filo+0.83*filo_helado);
		}
		float gris = dot(a.rgb,vec3(0.2126,0.7152,0.0722));
		a.rgb = mix(a.rgb,vec3(gris*0.55),obj_agotado*0.8*(1.0-obj_frutos_vacios));
		brillo_extra += vec3(1.0,0.12,0.015)*obj_calor*(0.35+trama*0.4);
		brillo_extra += vec3(0.75,0.63,0.08)*obj_energia*(0.15+0.12*sin(TIME*6.0+po.y*4.0));
	}
	ALBEDO = a.rgb;
	SPECULAR = especular;
	if (usa_orm > 0.5) {
		vec3 orm = texture(tex_orm, uv).rgb;
		ROUGHNESS = orm.g * rugosidad;
		METALLIC = orm.b * metalico;
	} else {
		ROUGHNESS = rugosidad;
		METALLIC = metalico;
	}
	if (piedra_mate > 0.0) {
		ROUGHNESS = mix(ROUGHNESS, max(ROUGHNESS, 0.88), piedra_mate);
		SPECULAR *= mix(1.0, 0.42, piedra_mate);
	}
	if (usa_normal > 0.5) {
		NORMAL_MAP = texture(tex_normal, uv).rgb;
	}
	ROUGHNESS = mix(ROUGHNESS, 0.18, seta_copa * seta_agua * 0.9);
	SPECULAR = mix(SPECULAR, 0.9, seta_copa * seta_agua);
	ROUGHNESS = mix(ROUGHNESS, 0.38, seta_copa * seta_hielo);
	ROUGHNESS = mix(ROUGHNESS,0.22,obj_mojado*0.8);
	ROUGHNESS = mix(ROUGHNESS,0.24,smoothstep(0.0,0.22,obj_hielo)*obj_frente_hielo);
	EMISSION = emision.rgb * emision_energia * texture(tex_emision, uv).rgb + brillo_extra;

	if (mojado_mata > 0.0) {
		ALBEDO *= mix(vec3(1.),vec3(.48,.72,.84),mojado_mata);
		ROUGHNESS = mix(ROUGHNESS,.32,mojado_mata);
		float brillo_mata = pow(max(0.,dot(NORMAL,normalize(vec3(-.28,.45,.82)))),26.);
		EMISSION += vec3(.28,.49,.5)*mojado_mata*brillo_mata;
	}
	if (oc_jugador.w > 0.0 && !IN_SHADOW_PASS) {
		// Todo en espacio de cámara: el círculo es de pantalla y el radio va en metros (ortogonal o perspectiva).
		vec3 pv = (VIEW_MATRIX * vec4(oc_jugador.xyz, 1.0)).xyz;
		vec2 f = VERTEX.xy;
		if (PROJECTION_MATRIX[3][3] < 0.5) {
			f = VERTEX.xy * (pv.z / VERTEX.z);
		}
		float r = oc_jugador.w;
		float d = length(f - pv.xy);
		// Solo lo que está más cerca de la cámara que el jugador.
		bool delante = (-VERTEX.z) < (-pv.z - margen);
		if (delante && d < r) {
			float k = smoothstep(r * 0.55, r, d);
			float alfa = mix(alfa_min, 1.0, k);
			float ruido = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			if (alfa < ruido) {
				discard;
			}
		}
	}
	if (cerca_camara > 0.0 && !IN_SHADOW_PASS && PROJECTION_MATRIX[3][3] < 0.5) {
		float trama_c = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (smoothstep(cerca_camara - 0.9, cerca_camara, -VERTEX.z) < trama_c) {
			discard;
		}
	}
}

// Luz con la MISMA rampa toon que el suelo (Ambiente3D): tapa clara y sombra tintada, en vez del Lambert continuo de Godot.
// Al tener light() propio Godot deja de calcular su iluminacion, asi que el especular se rehace aqui respetando ROUGHNESS y METALLIC.
void light() {
	float nl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL && amb_rampa.x > 0.5) {
		float luz = smoothstep(0.0, 1.0, clamp(nl * (amb_sombra.a * rampa_contraste), 0.0, 1.0)) * ATTENUATION;
		DIFFUSE_LIGHT += mix(mix(vec3(1.0), amb_sombra.rgb, rampa_sombra), vec3(1.0), luz) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += max(nl, 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
	// Especular modesto: el exponente va de brillo estrecho (liso) a ancho y suave (rugoso); el metal lo tine con su albedo.
	vec3 h = normalize(VIEW + LIGHT);
	float exponente = mix(80.0, 5.0, ROUGHNESS);
	float fuerza = (1.0 - ROUGHNESS) * (1.0 - ROUGHNESS) * SPECULAR_AMOUNT * mix(0.5, 1.5, METALLIC);
	float cara = clamp(nl * 4.0, 0.0, 1.0);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), exponente) * fuerza * cara * mix(vec3(1.0), ALBEDO, METALLIC) * LIGHT_COLOR * ATTENUATION;
}
"""


static func preparar() -> void:
	if _listo:
		return
	_listo = true
	Ambiente3D.poner_rampa(usar_rampa)
	Ambiente3D.preparar_global()    # bloque de ambiente: amb_sombra (lo lee la rampa del shader común)
	RenderingServer.global_shader_parameter_add(PARAM, RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0.0, 0.0, 0.0, 0.0))
	for n in PARAMS_APARTAR:      # W5: apartado de arbustos y helechos (todo a 0 = apagado)
		RenderingServer.global_shader_parameter_add(n, RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(0.0, 0.0, 0.0, 0.0))
	_registrar_viento()


## --- 7/12 (Pablo: «enredaderas y viento»): VIENTO COMÚN, RACHAS y RÁFAGA DE IMPACTO ---
## Lo afinable. La hierba (Hierba3D) lee los mismos valores, así que hierba, arbustos, árboles y enredaderas se mueven a la vez.
static var VIENTO_DIR: Vector2 = Vector2(0.8, 0.6)       ## hacia dónde sopla (plano XZ); la de siempre
static var RACHA_FUERZA: float = 1.0                     ## 0 = sin rachas (el balanceo de antes); 1 = rachas que cruzan el mapa cada ~7 s
static var RAFAGA_DURA: float = 1.1                      ## s que tarda en apagarse el soplo de un impacto
static var RAFAGA_VEL: float = 14.0                      ## m/s a los que se abre el frente desde el impacto (lo que ya alcanzó se inclina hacia fuera)
static var RAFAGA_ALCANCE: float = 7.0                   ## m: más allá ya no empuja (de 2 m a este, cada vez menos)
static var RAFAGA_MUELLE_HZ: float = 1.8                 ## vaivén de vuelta: se inclina hacia fuera, pasa un poco al otro lado y se queda quieta
static var RAFAGA_AMORTIGUA: float = 3.2                 ## cuánto se frena el vaivén (más = vuelve antes)
## Fuerza del soplo por elemento (0 = no sopla). El viento es el que más empuja.
static var RAFAGA_ELEMENTO: Dictionary = {"viento": 1.6, "tierra": 1.0, "fuego": 0.8, "rayo": 0.8, "agua": 0.6, "hielo": 0.5}
static var _viento_listo: bool = false
static var _raf_centro: Vector2 = Vector2.ZERO
static var _raf_t0_ms: int = -100000
static var _raf_fuerza: float = 0.0
static var rafaga_ultima: Vector4 = Vector4.ZERO         ## lo último que se mandó como `vi_rafaga` (para las pruebas: no se pueden leer los globales)


## Registra `vi_viento` y `vi_rafaga` (una vez). Hace falta antes de compilar el shader común.
static func _registrar_viento() -> void:
	if _viento_listo:
		return
	_viento_listo = true
	RenderingServer.global_shader_parameter_add("vi_viento", RenderingServer.GLOBAL_VAR_TYPE_VEC4, viento_global())
	RenderingServer.global_shader_parameter_add("vi_rafaga", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)
	RenderingServer.global_shader_parameter_add("vi_rafaga2", RenderingServer.GLOBAL_VAR_TYPE_VEC4, rafaga_params())


## (dir x, dir z, fuerza de las rachas, alcance de la ráfaga en m): lo que va en `vi_viento`.
static func viento_global() -> Vector4:
	var d: Vector2 = VIENTO_DIR.normalized() if VIENTO_DIR.length() > 0.01 else Vector2(0.8, 0.6)
	return Vector4(d.x, d.y, RACHA_FUERZA, RAFAGA_ALCANCE)


## Cambia la dirección o la fuerza de las rachas en caliente (todos los materiales a la vez).
static func poner_viento_global(dir: Vector2, racha: float) -> void:
	VIENTO_DIR = dir
	RACHA_FUERZA = racha
	_registrar_viento()
	RenderingServer.global_shader_parameter_set("vi_viento", viento_global())


## Un impacto en `punto` sopla las plantas de alrededor (`fuerza` 1 = tierra). Si ya había un soplo, manda el más fuerte que quede.
static func rafaga(punto: Vector3, fuerza: float) -> void:
	if fuerza <= 0.0:
		return
	if _envolvente_rafaga() > fuerza:
		return
	_raf_centro = Vector2(punto.x, punto.z)
	_raf_t0_ms = Time.get_ticks_msec()
	_raf_fuerza = fuerza


## Lo que queda de fuerza del soplo en curso (sin el vaivén) junto al impacto, para decidir si uno nuevo lo pisa.
static func _envolvente_rafaga() -> float:
	var t: float = float(Time.get_ticks_msec() - _raf_t0_ms) / 1000.0
	if t < 0.0 or t >= RAFAGA_DURA or _raf_fuerza <= 0.0:
		return 0.0
	return _raf_fuerza * exp(-RAFAGA_AMORTIGUA * t)


## Lo que va en `vi_rafaga`: (centro x, centro z, segundos desde el impacto, fuerza). Cero cuando el frente ya pasó del alcance y el último
## vaivén acabó. El VAIVÉN lo calcula el shader para cada planta desde que le llega el frente (`rafaga_muelle`), con `rafaga_params`.
static func _rafaga_ahora() -> Vector4:
	var t: float = float(Time.get_ticks_msec() - _raf_t0_ms) / 1000.0
	if t < 0.0 or _raf_fuerza <= 0.0 or t >= RAFAGA_DURA + RAFAGA_ALCANCE / maxf(RAFAGA_VEL, 0.1):
		return Vector4.ZERO
	return Vector4(_raf_centro.x, _raf_centro.y, t, _raf_fuerza)


## Lo que va en `vi_rafaga2`: (velocidad del frente, vaivén en Hz, amortiguación, duración del vaivén de cada planta).
static func rafaga_params() -> Vector4:
	return Vector4(maxf(RAFAGA_VEL, 0.1), RAFAGA_MUELLE_HZ, RAFAGA_AMORTIGUA, maxf(RAFAGA_DURA, 0.05))


## Lo mismo que el shader (`rafaga_muelle`) en GDScript, para las pruebas: cuánto se inclina hacia fuera una planta a `d` m del impacto, ahora.
static func rafaga_en(d: float) -> float:
	var r: Vector4 = _rafaga_ahora()
	return _muelle(d, r.z, r.w, rafaga_params()) * (1.0 - smoothstep(RAFAGA_ALCANCE * 0.3, RAFAGA_ALCANCE, d))


static func _muelle(d: float, t: float, f: float, p: Vector4) -> float:
	var tau: float = t - d / p.x
	if f == 0.0 or tau <= 0.0 or tau >= p.w:
		return 0.0
	return f * exp(-p.z * tau) * cos(TAU * p.y * tau) * (1.0 - tau / p.w) * (1.0 - exp(-tau * 30.0))


## Cada fotograma (lo llama `Caminar3D.actualizar`): manda el soplo al shader común y lo devuelve para la hierba.
static func tick_rafaga() -> Vector4:
	var r: Vector4 = _rafaga_ahora()
	if r != rafaga_ultima and _viento_listo:
		RenderingServer.global_shader_parameter_set("vi_rafaga", r)
		if rafaga_ultima == Vector4.ZERO:
			RenderingServer.global_shader_parameter_set("vi_rafaga2", rafaga_params())     # por si se afinó en caliente
	rafaga_ultima = r
	return r


## Pecho del jugador (mundo) y radio del círculo en metros. radio <= 0 lo apaga.
static func actualizar(pos: Vector3, radio: float) -> void:
	if not _listo:
		return
	RenderingServer.global_shader_parameter_set(PARAM, Vector4(pos.x, pos.y, pos.z, radio))


static func _shader(cull: String) -> Shader:
	Ambiente3D.preparar_global()    # el shader declara amb_sombra y amb_rampa: han de existir antes de compilar
	_registrar_viento()             # 7/12: y vi_viento / vi_rafaga
	if not _shaders.has(cull):
		var sh := Shader.new()
		sh.code = CODIGO.replace("render_mode CULL;", "render_mode %s;" % cull)
		_shaders[cull] = sh
	return _shaders[cull]


## Un ShaderMaterial equivalente a `origen` con el círculo de transparencia, o `origen` tal cual si no se puede.
static func convertir(origen: Material) -> Material:
	if not _listo or not (origen is StandardMaterial3D):
		return origen
	var m: StandardMaterial3D = origen as StandardMaterial3D
	# 7/11: el alpha scissor (follaje de tarjetas) SI se convierte: conserva su umbral (`recorte`) y su culling. Cualquier otra transparencia sigue sin convertirse.
	var scissor: bool = m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	if (m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and not scissor) or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED \
			or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or m.next_pass != null:
		return origen
	var cull: String = "cull_back"
	match m.cull_mode:
		BaseMaterial3D.CULL_DISABLED:
			cull = "cull_disabled"
		BaseMaterial3D.CULL_FRONT:
			cull = "cull_front"
	var sm := ShaderMaterial.new()
	sm.shader = _shader(cull)
	sm.set_shader_parameter("color", m.albedo_color)
	if m.albedo_texture != null:
		sm.set_shader_parameter("tex_albedo", m.albedo_texture)
	else:
		sm.set_shader_parameter("tex_albedo", _blanca())
	sm.set_shader_parameter("metalico", m.metallic)
	sm.set_shader_parameter("rugosidad", m.roughness)
	sm.set_shader_parameter("especular", m.metallic_specular)
	# glTF: una sola imagen con rugosidad en G y metálico en B (Godot la deja en metallic_texture y roughness_texture).
	var orm: Texture2D = m.roughness_texture if m.roughness_texture != null else m.metallic_texture
	if orm != null:
		sm.set_shader_parameter("tex_orm", orm)
		sm.set_shader_parameter("usa_orm", 1.0)
		sm.set_shader_parameter("metalico", 1.0 if m.metallic_texture != null else m.metallic)
		sm.set_shader_parameter("rugosidad", 1.0 if m.roughness_texture != null else m.roughness)
	if m.normal_enabled and m.normal_texture != null:
		sm.set_shader_parameter("tex_normal", m.normal_texture)
		sm.set_shader_parameter("usa_normal", 1.0)
	if m.emission_enabled:
		sm.set_shader_parameter("emision", m.emission)
		sm.set_shader_parameter("emision_energia", m.emission_energy_multiplier)
		if m.emission_texture != null:
			sm.set_shader_parameter("tex_emision", m.emission_texture)
	if m.vertex_color_use_as_albedo:
		sm.set_shader_parameter("usa_vertex", 1.0)
	sm.set_shader_parameter("uv_escala", m.uv1_scale)
	sm.set_shader_parameter("uv_desp", m.uv1_offset)
	if scissor:
		sm.set_shader_parameter("recorte", m.alpha_scissor_threshold)
	sm.set_shader_parameter("alfa_min", ALFA_MIN)
	sm.set_shader_parameter("margen", MARGEN_PROFUNDIDAD)
	sm.set_shader_parameter("carbon_color", QUEMADO_CARBON)
	sm.set_shader_parameter("ceniza_color", QUEMADO_CENIZA)
	sm.set_shader_parameter("brasa_color", QUEMADO_BRASA)
	sm.set_shader_parameter("brasa_energia", QUEMADO_BRASA_ENERGIA)
	sm.set_shader_parameter("frente", QUEMADO_ANCHO_FRENTE)
	sm.set_shader_parameter("ruido_escala", QUEMADO_RUIDO_ESCALA)
	sm.set_shader_parameter("celda", DISOLVER_CELDA)
	sm.set_shader_parameter("borde", DISOLVER_BORDE)
	sm.set_shader_parameter("disolver_color", DISOLVER_COLOR)
	sm.set_shader_parameter("disolver_energia", DISOLVER_ENERGIA)
	return sm


## --- V6: manejo del quemado y el disolver (cualquier otro material se ignora; quien llama decide el plan B con `es_comun`) ---

## ¿Es este material el común de arriba (el único que sabe quemarse y disolverse)?
static func es_comun(mat: Material) -> bool:
	return mat is ShaderMaterial and (mat as ShaderMaterial).shader != null and _shaders.values().has((mat as ShaderMaterial).shader)


static func poner_quemado(mat: Material, v: float) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("quemado", clampf(v, 0.0, 1.0))


static func poner_disolver(mat: Material, v: float) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("disolver", clampf(v, 0.0, 1.0))


static func quemado_de(mat: Material) -> float:
	if mat is ShaderMaterial:
		var v: Variant = (mat as ShaderMaterial).get_shader_parameter("quemado")
		return float(v) if v != null else 0.0
	return 0.0


static func disolver_de(mat: Material) -> float:
	if mat is ShaderMaterial:
		var v: Variant = (mat as ShaderMaterial).get_shader_parameter("disolver")
		return float(v) if v != null else 0.0
	return 0.0


## Color del borde brillante, tamaño de celda en metros (<= 0 deja el de serie).
static func configurar_disolver(mat: Material, color: Color, tam_celda: float = 0.0) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("disolver_color", color)
		if tam_celda > 0.0:
			(mat as ShaderMaterial).set_shader_parameter("celda", tam_celda)


## Altura de la malla (y mínima y alto, en su espacio local) para que el frente del fuego suba por ella.
static func poner_caja(mat: Material, malla: Mesh) -> void:
	if mat is ShaderMaterial and malla != null:
		var c: AABB = malla.get_aabb()
		(mat as ShaderMaterial).set_shader_parameter("caja_y", Vector2(c.position.y, c.size.y))


## Bloque 1 EoW: la pieza se mece con el viento (`fuerza` 0 = quieta, 1 = árbol). Pone también la caja de la malla, que da la altura
## (el pie quieto, la copa moviéndose). Solo mueve lo que se VE: la colisión es otro cuerpo y no se entera.
static func poner_viento(mat: Material, fuerza: float, malla: Mesh) -> void:
	if mat is ShaderMaterial and es_comun(mat):
		poner_caja(mat, malla)
		# 16/12: la corteza (árboles del pack, que la traen en su propia superficie) no se mueve nunca.
		(mat as ShaderMaterial).set_shader_parameter("viento", 0.0 if es_corteza(mat) else fuerza)
		(mat as ShaderMaterial).set_shader_parameter("viento_desde", inicio_copa(malla))


## 16/12: el material es de tronco o corteza (por el nombre de su textura o del material).
static func es_corteza(mat: Material) -> bool:
	var nombre := mat.resource_name
	if mat is ShaderMaterial:
		var tex = (mat as ShaderMaterial).get_shader_parameter("tex_albedo")
		if tex is Texture2D:
			nombre += " " + (tex as Texture2D).resource_path.get_file() + " " + (tex as Texture2D).resource_name
	nombre = nombre.to_lower()
	for clave in ["trunk", "bark", "tronco", "corteza"]:
		if nombre.contains(clave):
			return true
	return false


static var _inicio_copa: Dictionary = {}    ## malla -> fracción de su altura donde empieza la copa

## 16/12 (Pablo: «el viento no debería afectar a los troncos»): dónde empieza la copa, en fracción de la altura de la malla.
## Corta la malla en 24 rodajas y mira lo ancha que es cada una en planta: el tronco es estrecho, la copa no. Subiendo desde
## el pie (pasadas las raíces, si son anchas), la copa empieza en la primera rodaja que llega al 60 % del ancho de la pieza.
## Un arbusto, ancho desde abajo, da 0 (se mece entero como siempre). Se calcula una vez por malla.
static func inicio_copa(malla: Mesh) -> float:
	if malla == null:
		return 0.0
	# 22/12: por la malla de ORIGEN (`origen_de`), no por el id de la copia: cada nivel hace copias nuevas y con su id se volvía a calcular todo y se acumulaba.
	# Una malla hecha en el juego, sin origen conocido, lo lleva apuntado ella misma y se va con ella.
	var clave: String = origen_de(malla)
	if clave == "" and malla.has_meta(&"inicio_copa"):
		return float(malla.get_meta(&"inicio_copa"))
	if _inicio_copa.has(clave):
		return _inicio_copa[clave]
	var caja: AABB = malla.get_aabb()
	var desde := 0.0
	if caja.size.y > 0.0001 and malla is ArrayMesh:
		const RODAJAS := 24
		var verts := PackedVector3Array()
		for s in malla.get_surface_count():
			var arr: Array = (malla as ArrayMesh).surface_get_arrays(s)
			if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				verts.append_array(arr[Mesh.ARRAY_VERTEX])
		# Ancho de cada rodaja: lo que ocupa en planta (caja XZ de sus vértices), sin depender de dónde esté el eje.
		var minimo := PackedVector2Array()
		var maximo := PackedVector2Array()
		minimo.resize(RODAJAS)
		maximo.resize(RODAJAS)
		minimo.fill(Vector2(INF, INF))
		maximo.fill(Vector2(-INF, -INF))
		for v in verts:
			var r: int = clampi(int((v.y - caja.position.y) / caja.size.y * RODAJAS), 0, RODAJAS - 1)
			minimo[r] = minimo[r].min(Vector2(v.x, v.z))
			maximo[r] = maximo[r].max(Vector2(v.x, v.z))
		var ancho := PackedFloat32Array()
		ancho.resize(RODAJAS)
		for r in RODAJAS:
			ancho[r] = maxf(maximo[r].x - minimo[r].x, maximo[r].y - minimo[r].y) if minimo[r].x < INF else -1.0
		var total: float = maxf(caja.size.x, caja.size.z)
		var en_tronco := false
		for r in RODAJAS:
			if ancho[r] < 0.0:
				continue
			if ancho[r] < total * 0.6:
				en_tronco = true
			elif en_tronco:
				desde = float(r) / RODAJAS
				break
		desde = minf(desde, 0.7)
	if clave == "":
		malla.set_meta(&"inicio_copa", desde)
	else:
		_inicio_copa[clave] = desde
	return desde


## 22/12: la ruta de la malla de la que sale `malla` (la suya, o la que le apuntó quien la copió en el meta `malla_origen`). "" = hecha en el juego, sin archivo.
## Vale de clave para lo que solo depende de la GEOMETRÍA y se quiere guardar entre niveles. Quien cambie los vértices de una copia tiene que quitarle el meta.
static func origen_de(malla: Mesh) -> String:
	return String(malla.get_meta(&"malla_origen", malla.resource_path)) if malla != null else ""


## W5 (2/11): la pieza se aparta de la jugadora (`fuerza` 0 = no, 1 = arbusto). Pone también la caja de la malla (la altura: el pie no se mueve). Como el viento, solo en el material común.
static func poner_apartar(mat: Material, fuerza: float, malla: Mesh) -> void:
	if mat is ShaderMaterial and es_comun(mat):
		poner_caja(mat, malla)
		(mat as ShaderMaterial).set_shader_parameter("apartar", fuerza)


## W5: dónde está la jugadora y su rastro para todos los materiales con `apartar` > 0. `radio` <= 0 lo apaga. `rastro`: hasta 5 Vector4 (xyz, peso del muelle).
static var rastro_ultimo: Vector4 = Vector4.ZERO         ## lo último que se mandó como `ap_p` (el renderizador de pruebas no deja leer los globales)

static func poner_rastro(pos: Vector3, radio: float, rastro: Array) -> void:
	if not _listo:
		return
	rastro_ultimo = Vector4(pos.x, pos.y, pos.z, radio)
	RenderingServer.global_shader_parameter_set("ap_p", Vector4(pos.x, pos.y, pos.z, radio))
	for i in range(5):
		RenderingServer.global_shader_parameter_set("ap_r%d" % (i + 1), (rastro[i] as Vector4) if i < rastro.size() else Vector4.ZERO)


## Altura del MUNDO por debajo de la cual no se dibuja nada (la enredadera que brota del suelo). -1000 = sin recorte.
static func poner_corte_y(mat: Material, y: float) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("corte_y", y)


## Pasa al material común TODAS las superficies de `nodo` (copias propias: el original no se toca, ni lo comparten otras piezas) y devuelve
## los materiales resultantes (los que no se pueden convertir —transparentes, sin sombreado— se quedan como estaban y no entran en la lista).
## Lo usa el escudo, que dibuja con `PiezaFuego3D` (materiales sin círculo de transparencia). Necesita `preparar()`.
static func convertir_nodo(nodo: Node) -> Array[ShaderMaterial]:
	var res: Array[ShaderMaterial] = []
	if not _listo or nodo == null:
		return res
	for n in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		if mi.material_override != null:
			# `material_override` MANDA sobre el de superficie: hay que sustituir ese (las primitivas de PiezaFuego3D lo usan).
			var c: Material = convertir(mi.material_override.duplicate() as Material)
			if c is ShaderMaterial:
				mi.material_override = c
				poner_caja(c, mi.mesh)
				res.append(c as ShaderMaterial)
			continue
		for s in range(mi.mesh.get_surface_count()):
			var base: Material = mi.get_active_material(s)
			if base == null:
				continue
			var c2: Material = convertir(base.duplicate() as Material)
			if c2 is ShaderMaterial:
				mi.set_surface_override_material(s, c2)
				poner_caja(c2, mi.mesh)
				res.append(c2 as ShaderMaterial)
	return res


static var _tex_blanca: ImageTexture = null

static func _blanca() -> Texture2D:
	if _tex_blanca == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_tex_blanca = ImageTexture.create_from_image(img)
	return _tex_blanca


## Una copia de `malla` con todos los materiales convertidos (la malla original no se toca).
static func malla_con_hueco(malla: Mesh) -> Mesh:
	if not _listo or malla == null:
		return malla
	var res: Mesh = malla.duplicate() as Mesh
	# 29/11: de qué malla sale la copia: MallaReducida3D guarda por ella el cálculo de la malla de sombra.
	res.set_meta(&"malla_origen", origen_de(malla))
	for i in range(res.get_surface_count()):
		var mat: Material = res.surface_get_material(i)
		if mat != null:
			var nuevo: Material = convertir(mat)
			# 2/12: follaje de tarjetas a dos caras (recorte + sin culling) cuya malla lleva UNA sola normal: las dos caras se iluminan igual
			if nuevo is ShaderMaterial and nuevo != mat and mat is StandardMaterial3D and (mat as StandardMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED \
					and (mat as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and _normal_fija(res, i):
				(nuevo as ShaderMaterial).set_shader_parameter("caras_iguales", 1.0)
			res.surface_set_material(i, nuevo)
	return res


## ¿Todos los vértices de la superficie llevan la misma normal? (las tarjetas de hierba de los packs: normal hacia arriba para que la luz sea pareja).
static func _normal_fija(malla: Mesh, superficie: int) -> bool:
	var arrays: Array = malla.surface_get_arrays(superficie)
	if arrays.size() <= Mesh.ARRAY_NORMAL or arrays[Mesh.ARRAY_NORMAL] == null:
		return false
	var normales: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if normales.size() < 3:
		return false
	var primera: Vector3 = normales[0]
	for n in normales:
		if n.dot(primera) < 0.999:
			return false
	return true


## --- Tinte: sirve para StandardMaterial3D y para el ShaderMaterial de arriba ---

static func poner_color(mat: Material, c: Color) -> void:
	if mat is StandardMaterial3D:
		(mat as StandardMaterial3D).albedo_color = c
	elif mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("color", c)


static func color_de(mat: Material) -> Color:
	if mat is StandardMaterial3D:
		return (mat as StandardMaterial3D).albedo_color
	if mat is ShaderMaterial:
		var v: Variant = (mat as ShaderMaterial).get_shader_parameter("color")
		return v if v is Color else Color.WHITE
	return Color.WHITE


static func poner_emision(mat: Material, c: Color, energia: float) -> void:
	if mat is StandardMaterial3D:
		var s: StandardMaterial3D = mat as StandardMaterial3D
		s.emission_enabled = energia > 0.001
		s.emission = c
		s.emission_energy_multiplier = energia
	elif mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("emision", c)
		(mat as ShaderMaterial).set_shader_parameter("emision_energia", maxf(energia, 0.0))


## --- Puesto de mercado: quita la mitad delantera del techo para que se vea al tendero ---

static func recortar_toldo(malla: Mesh) -> Mesh:
	if malla == null:
		return malla
	var res := ArrayMesh.new()
	var caja: AABB = malla.get_aabb()
	var y0: float = caja.position.y + caja.size.y * 0.55
	var z0: float = caja.position.z + caja.size.z * 0.5 - caja.size.z * 0.12
	for i in range(malla.get_surface_count()):
		var arr: Array = malla.surface_get_arrays(i)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(v.size())
			for k in range(v.size()):
				idx[k] = k
		var nuevo := PackedInt32Array()
		var t: int = 0
		while t + 2 < idx.size():
			var a: int = idx[t]
			var b: int = idx[t + 1]
			var c: int = idx[t + 2]
			var m: Vector3 = (v[a] + v[b] + v[c]) / 3.0
			if not (m.y > y0 and m.z > z0):
				nuevo.append(a)
				nuevo.append(b)
				nuevo.append(c)
			t += 3
		arr[Mesh.ARRAY_INDEX] = nuevo
		res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		res.surface_set_material(res.get_surface_count() - 1, malla.surface_get_material(i))
	return res
