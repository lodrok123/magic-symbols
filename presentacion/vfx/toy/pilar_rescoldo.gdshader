shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

// FUEGO POR TEXTURAS (ronda 3), variante de mezcla en malla de revolución abierta (cilindros). El cuerpo está en fuego_lelu.gdshaderinc.
// FUEGO POR TEXTURAS, ronda 3 de la prueba 3 de VFX (método del tutorial de Le Lu «GODOT - Tutorial Fuego (shader) VFX»). Cuerpo común de las variantes:
// fuego_lelu (cilindros, mezcla), fuego_lelu_add (aditivo), fuego_lelu_atras / fuego_lelu_delante (la esfera de la barrera, dos pasadas).
// Pasos: (1) malla abierta con V = 0 abajo y 1 arriba y U alrededor; (2) la textura de lenguas sube con el tiempo y gira un poco en U; (3) un segundo ruido
// con otra velocidad y escala, sumado; (4) se resta un gradiente vertical que erosiona hacia arriba; (5) ALPHA = smoothstep(umbral, umbral + blandura, f);
// (6) color por una rampa 1D indexada por f; (7) los vértices se desplazan con un ruido que sube, más cuanto más arriba; (8) fundido arriba.
// Texturas: pack gratuito de Le Lu (assets/vfx/lelu_noise/, uso libre sin acreditar según su readme.txt).

group_uniforms mandos;
uniform float altura : hint_range(0.3, 3.0) = 1.0;            // estira la malla hacia arriba
uniform float ancho : hint_range(0.3, 2.0) = 1.0;
uniform float blandura : hint_range(0.05, 1.0) = 0.22;        // anchura del smoothstep del borde (0,22: lenguas con punta, ni duro ni borroso)
uniform float ondulacion : hint_range(0.0, 1.5) = 0.6;        // desplazamiento de vértices y deformación del ruido
uniform float velocidad : hint_range(0.1, 4.0) = 1.0;
uniform float brillo : hint_range(0.3, 3.0) = 1.0;
uniform float tono : hint_range(0.0, 1.0) = 0.0;              // 0 fuego, 1 azul
uniform float transparencia : hint_range(0.2, 1.0) = 0.95;
uniform float chisporroteo : hint_range(0.0, 1.0) = 0.6;      // ruido fino y rápido que rompe las puntas + titileo
group_uniforms;

group_uniforms texturas;
uniform sampler2D lenguas : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D ruido_a : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D ruido_v : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D ruido_fino : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D rampa : source_color, filter_linear, repeat_disable;
uniform sampler2D rampa_azul : source_color, filter_linear, repeat_disable;
group_uniforms;

group_uniforms forma;
uniform vec2 repeticion = vec2(2.0, 1.0);        // veces que se repite la textura de lenguas (alrededor, en altura)
uniform float giro : hint_range(-1.0, 1.0) = 0.04;
uniform vec2 rep_ruido = vec2(3.0, 1.5);
uniform float vel_ruido = 0.55;
uniform float peso_ruido : hint_range(0.0, 1.5) = 0.5;
uniform float pot_grad = 1.3;                    // potencia del gradiente vertical (1 - V)
uniform float fuerza_grad = 1.1;
uniform float desfase = 0.3;                     // se suma a f para que la base no se erosione
uniform float umbral : hint_range(0.0, 1.0) = 0.3;
uniform float escala_rampa = 1.0;
uniform float contraste = 1.1;                   // pow de la rampa: baja el amarillo, sube el salto núcleo-cuerpo
uniform float calor_extra = 0.0;                 // sube la rampa (el cilindro de dentro es más caliente)
uniform float amplitud_vert = 0.16;
uniform float semilla = 0.0;
uniform float v_base : hint_range(0.0, 0.9) = 0.0;   // V a la que empieza el fuego (la esfera de la barrera: donde toca el suelo)
uniform float resplandor_borde : hint_range(0.0, 1.0) = 0.0;
uniform float vida : hint_range(0.0, 1.0) = 1.0;
uniform float vert_polo : hint_range(0.0, 1.0) = 0.0;     // 1 = el desplazamiento de vértices se apaga en la punta (silueta redonda en el polo)
uniform float base_irreg : hint_range(0.0, 0.5) = 0.0;   // > 0 (V): la base deja de ser un borde uniforme: el contacto con el suelo sube a alturas distintas según el ruido (lenguas de distinta altura y grosor)
uniform float vaiven = 0.0;                      // > 0 (m): TODA la malla se ladea a la vez con una onda que sube (el pilar de una lengua); no depende de `semilla`: las capas van juntas
// INICIO Y FINAL (17/11, Pablo: «quiero un inicio y un final en los hechizos»; primero el pilar). Los dos neutros por defecto: nada más cambia.
uniform float precalor = 0.0;
uniform float altura_brasa = 0.0;
uniform float brote : hint_range(0.0, 1.0) = 1.0;    // 0 → 1 al nacer: primero SUBE un chorro fino (alto) y luego ENGORDA (ancho)
uniform float suelta : hint_range(0.0, 1.0) = 0.0;   // 0 → 1 al morir: un corte roído sube desde la base (la raíz se estrecha y se suelta; lo de arriba se va el último)
uniform float apaga : hint_range(0.0, 1.0) = 0.0;    // 0 → 1 al morir: el color se va del fuego al pardo oscuro del humo (caliente → frío → humo)
// MURO, inicio y final (17/11): con `semilargo` > 0 la altura depende de la distancia al centro a lo largo de X (0 centro, 1 extremos): `cierre` 0 → 1 lo SUBE como una cremallera
// del centro a los extremos; `retira` 0 → 1 lo BAJA de los extremos al centro. Neutros por defecto.
uniform float semilargo = 0.0;
uniform float cierre = 1.0;
uniform float retira : hint_range(0.0, 1.0) = 0.0;
uniform float fade_base : hint_range(0.0, 0.5) = 0.0;     // fundido de la base (V de 0 a este valor) para que no se vea el pellizco de la UV en el polo
group_uniforms;

// SUAVIZADO (revisión de Pablo, 2/11/2026): «las láminas se notan muy 2D» y «se ve el corte recto con el suelo». Ambos APAGADOS por defecto (0), así que las escenas validadas se ven igual;
// FuegoToy los enciende en sus propios materiales.
group_uniforms suavizado;
uniform float fade_canto : hint_range(0.0, 1.0) = 0.0;        // > 0: la lámina se desvanece cuando se ve de canto (|normal · vista| por debajo de este valor)
uniform float suave_prof : hint_range(0.0, 3.0) = 0.0;        // > 0: fundido contra la geometría opaca de detrás (partículas blandas), en metros
uniform sampler2D tex_prof : hint_depth_texture, repeat_disable, filter_nearest;
group_uniforms;

// Impulso corto con un pequeño rebote al alcanzar la altura de reposo.
float brote_alto() { return 1.09 * smoothstep(0.0, 0.68, brote) - 0.09 * smoothstep(0.68, 1.0, brote); }
float brote_ancho() { return 0.46 + 0.54 * smoothstep(0.12, 0.85, brote) + 0.12 * sin(PI * brote); }

float suavizado(vec2 suv, vec3 vert, vec3 nrm, vec3 vista, mat4 inv_proj) {
	float s = 1.0;
	if (fade_canto > 0.0) {
		s *= smoothstep(0.0, fade_canto, abs(dot(normalize(nrm), normalize(vista))));
	}
	if (suave_prof > 0.0) {
		float d = texture(tex_prof, suv).r;
		if (d > 0.00001) {
			vec4 w = inv_proj * vec4(suv * 2.0 - 1.0, d, 1.0);
			s *= clamp((-w.z / w.w + vert.z) / suave_prof, 0.0, 1.0);
		}
	}
	return s;
}

#ifndef VBB
varying float v_alto_l;
void vertex() {
		vec2 radial_p = VERTEX.xz;
	float vertical_p = smoothstep(0.76,1.0,brote);
	vec2 uvn = vec2(UV.x * 3.0 + semilla * 1.7, (1.0 - UV.y) * 1.5 + TIME * velocidad * 0.5);
	float n = textureLod(ruido_v, uvn, 0.0).r;
	float sube = smoothstep(0.0, 0.8, UV.y) * (1.0 - vert_polo * smoothstep(0.8, 1.0, UV.y));
	VERTEX += NORMAL * (n - 0.5) * 1.1 * amplitud_vert * ondulacion * sube;
	if (vaiven > 0.0) {
		vec2 q = vec2(0.13, UV.y * 0.55 - TIME * 0.45);
		vec2 lado = vec2(textureLod(ruido_v, q, 0.0).r, textureLod(ruido_v, q + vec2(0.51, 0.27), 0.0).r) - 0.5;
		VERTEX.xz += lado * mix(2.0,0.85,vertical_p) * vaiven * smoothstep(0.05, 0.9, UV.y);
	}
		// Desfase entre las dos masas de fuego, con el pie fijo.
	float h_p = smoothstep(0.03,0.87,UV.y);
	float nuc = smoothstep(0.25,0.55,semilla);
	float onda = 6.4*UV.y-4.3*TIME+semilla*3.0;
	float late = sin(onda+1.35*UV.y);
	
	float amplitud_p = min(0.13*VERTEX.y,0.56);
	vec2 deriva = vec2(0.66*sin(onda)+0.48*(1.0-2.0*nuc),0.40*cos(onda*0.86));
	VERTEX.xz *= 1.0+h_p*(0.14*late-0.18*nuc);
	VERTEX.xz += amplitud_p*h_p*deriva*(1.0-0.58*vertical_p);
	VERTEX.y *= 1.0+h_p*(0.075*late+0.085*sin(UV.x*TAU*3.0+onda)-0.07*nuc);
		// Las puntas exteriores se abren al pasar el frente de calor.
	float ang_p = UV.x*TAU;
	float fase_p = 3.0*ang_p+0.85*sin(ang_p+1.9*TIME)+1.2*UV.y;
	float abre_p = smoothstep(0.41,0.95,UV.y)*(1.0-nuc)*smoothstep(0.48,0.97,brote);
	float soplo_p = sin(12.0*UV.y-6.8*TIME+2.0*ang_p);
	VERTEX.xz += radial_p*(abre_p*(0.83+0.39*cos(fase_p)+0.29*soplo_p)
		+0.66*(1.0-smoothstep(0.1,0.56,UV.y))*(1.0-brote));
	VERTEX.xz += vec2(-radial_p.y,radial_p.x)*abre_p*0.52*sin(onda+ang_p);
	VERTEX.y *= 1.0+abre_p*(0.06*cos(fase_p)+0.045*soplo_p-0.105)
		+0.14*sin(PI*brote)*sin(2.0*ang_p+onda);
		// Más cuerpo una vez formado el pilar. La punta conserva una deriva leve.
	vec2 ancho_p = radial_p*(0.36-0.49*smoothstep(0.45,0.93,UV.y));
	vec2 abanico_p = radial_p*(0.83+0.39*cos(fase_p)+0.29*soplo_p)
		+vec2(-radial_p.y,radial_p.x)*0.52*sin(onda+ang_p);
	VERTEX.xz += vertical_p*(ancho_p-0.83*abre_p*abanico_p);
	VERTEX.y *= 1.0+vertical_p*0.055*h_p;
		// Recuperar el radio del cuerpo a partir del perfil original de la malla.
	float perfil = mix(0.45,1.0,smoothstep(0.0,0.55,UV.y));
	float cuerpo = vertical_p*(1.0-smoothstep(0.56,0.80,UV.y));
	VERTEX.xz += radial_p*(1.36*(1.0/perfil-1.0)+0.49*smoothstep(0.45,0.93,UV.y))*cuerpo;
	float raiz_suelta = (1.0 - smoothstep(0.0, 0.3, UV.y - suelta)) * min(suelta * 6.0, 1.0);
	v_alto_l = 1.0;
	if (semilargo > 0.0) {
		float dl = abs(VERTEX.x) / semilargo;
		v_alto_l = smoothstep(0.0, 0.35, cierre * 1.35 - dl) * (1.0 - smoothstep(0.0, 0.35, dl - (1.0 - retira * 1.35)));
	}
	// El mismo volumen dibuja las pequeñas llamas alrededor de la base.
	float salida = brote_alto();
	if (precalor > 0.0) {
		float foco = sin(6.0 * ang_p + 1.3 * sin(ang_p * 3.0 - TIME * 7.0) + UV.y * 1.2);
		float punta = smoothstep(-0.65, 0.9, foco + 0.4 * late);
		salida += precalor * altura_brasa * (0.32 + 0.75 * punta);
		VERTEX.xz = mix(VERTEX.xz, radial_p * (1.12 + punta * 0.24), precalor);
	}
	VERTEX.y *= altura * salida * v_alto_l;
	VERTEX.xz *= ancho * mix(brote_ancho(), 1.0, precalor) * mix(1.0, 0.68, raiz_suelta);
}
#endif

void fragment() {
#ifdef VBB
	if (vbb_factor(UV) < 0.004) {
		ALPHA = 0.0;                                      // lámina invisible desde esta cámara (cámara alta): no gasta las lecturas de textura (el resto del fragment va en el else)
	} else {
	float sm = semilla + sem_i;                      // lámina billboard de eje vertical: cada una con su semilla y su fase de tiempo (varyings de fuego_lelu_vbb.gdshader)
	float t = (TIME + fase_i) * velocidad;
#else
	float sm = semilla;
	float t = TIME * velocidad;
#endif
	float vg = clamp((UV.y - v_base) / max(1.0 - v_base, 0.01), 0.0, 1.0);
	float v_inv = 1.0 - vg;
#ifdef VBB
	float ux = UV.x * w_i;                              // repeticiones POR METRO (la lámina mide w_i × h_i m): la densidad de lenguas no depende del tamaño de cada una
	float vs = h_i;
	const float FX = 0.5;
#else
	float ux = UV.x + 0.055*vg*sin(5.2*vg-2.4*TIME+sm*4.0)+0.21*vg;
	float vs = 1.0;
	const float FX = 6.0;
#endif
	// (2) lenguas que suben y giran un poco
	vec2 uvt = vec2(ux * repeticion.x + giro * t + sm, v_inv * vs * repeticion.y + t * 0.35);
	float l = texture(lenguas, uvt).r;
	// (3) segundo ruido, otra velocidad y escala
	float r2 = texture(ruido_a, vec2(ux * rep_ruido.x - giro * t * 1.7 + 0.37 + sm * 0.5, v_inv * vs * rep_ruido.y * 0.55 + t * vel_ruido * 0.67)).r;
	// (4) gradiente vertical que erosiona
	float grad = pow(vg, pot_grad) * fuerza_grad;
	float f = l + (r2 - 0.5) * peso_ruido * (0.5 + ondulacion) - grad + desfase;
	// puntas rotas: ruido fino y rápido solo arriba
	float fino = texture(ruido_fino, vec2(ux * FX + sm * 3.0, v_inv * 3.5 + t * 2.4)).r;
	f -= (fino - 0.4) * 1.1 * chisporroteo * smoothstep(0.3, 0.85, vg);
		// Un estrechamiento ascendente aísla fragmentos que siguen subiendo.
	float az = UV.x*TAU;
	float cresta = cos(3.0*az+0.85*sin(az+1.9*TIME)+1.2*UV.y+0.52*sin(9.0*vg-5.0*TIME));
	float superior = smoothstep(0.38,0.79,vg)*(1.0-smoothstep(0.25,0.55,sm));
	float pulso_p = 15.0*vg-7.4*TIME+1.9*sin(2.0*az+0.9*TIME)+0.65*r2;
	float corte_p = smoothstep(0.47,0.98,cos(pulso_p));
	float brasa_p = smoothstep(0.18,0.85,cresta)*smoothstep(0.0,0.85,sin(pulso_p));
	float previo_p = 0.65*f+0.27+0.26*cresta+0.50*brasa_p-0.78*corte_p-0.20*vg;
	float vertical_f = smoothstep(0.76,1.0,brote);
	float filamento = cos(7.0*az+1.35*sin(3.0*az+6.0*vg-2.6*TIME)+1.2*r2);
	float ascenso = 24.0*vg-10.0*TIME+2.6*sin(3.0*az+TIME)+2.0*r2;
	float chispa = smoothstep(0.52,0.98,filamento)*smoothstep(0.28,0.90,sin(ascenso));
	float rotura = smoothstep(0.16,0.95,cos(ascenso));
	float punta_f = 0.71*f+0.28+0.15*filamento+0.08*cresta-0.32*vg
		+0.64*chispa-0.45*rotura*smoothstep(0.52,0.81,vg);
	f = mix(f,mix(previo_p,punta_f,vertical_f),superior);
	brasa_p = mix(brasa_p,chispa,vertical_f);
	f += 0.19*sin(PI*brote)*(1.0-vg);
	// Vetas largas que dejan asomar el núcleo entre las lenguas exteriores.
	float veta = sin(5.0 * TAU * ux + 3.2 * r2 - t * 1.7);
	float piel = 1.0 - smoothstep(0.25, 0.55, sm);
	f += piel * (0.16 * veta + 0.15 * (r2 - 0.5) - 0.065) * smoothstep(0.03, 0.45, vg);
	// (5) transparencia
	float a = smoothstep(umbral, umbral + blandura, f);
	a *= (fade_base > 0.0 ? smoothstep(0.0, fade_base, UV.y) : 1.0);
	a *= step(v_base, UV.y) * (1.0 - smoothstep(0.88, 1.0, vg));          // (8) fundido arriba
#ifndef VBB
	a *= smoothstep(0.0, 0.12, v_alto_l);
#endif
	float borde_fuego = 0.0;
 if (suelta > 0.0) {
				float irregular = (r2-0.5)*0.20+(fino-0.5)*0.08+0.048*sin(5.0*az+3.0*TIME);
		float corte_s = (suelta*1.10-0.045+irregular*smoothstep(0.0,0.15,suelta))/mix(1.0,0.775,smoothstep(0.25,0.55,sm));
		borde_fuego = (1.0-smoothstep(0.01,0.14,UV.y-corte_s))*smoothstep(0.0,0.12,suelta);
		a *= smoothstep(corte_s - 0.025, corte_s + 0.047, UV.y);
	}
#ifndef VBB
	if (base_irreg > 0.0) {
		float nb = texture(ruido_a, vec2(UV.x * rep_ruido.x * 2.5 + sm * 3.0, 0.31)).r * 0.65 + texture(ruido_fino, vec2(UV.x * rep_ruido.x * 6.1 + 0.4, 0.7)).r * 0.35;
		float hb = base_irreg * smoothstep(0.25, 0.8, nb);
		a *= smoothstep(hb, hb + 0.04, UV.y);
	}
#endif
	// (6) color por rampa
	float calor = calor_extra;
#ifdef VBB
	calor += hot_i * 0.3;
#endif
	float idx = clamp((f - umbral) * escala_rampa + calor, 0.0, 1.0);
		idx = pow(idx, contraste);
	float interior_p = smoothstep(0.25,0.55,sm);
	float pie = 1.0 - smoothstep(0.05, 0.61, vg);
	idx = clamp(0.19*brasa_p*superior + 0.15*sin(PI*brote) + idx*0.78 + 0.26*interior_p
		+ 0.25*pie + 0.10*veta*piel - 0.11*vg - 0.15*precalor, 0.0, 1.0);
	vec3 col = mix(texture(rampa, vec2(idx, 0.5)).rgb, texture(rampa_azul, vec2(idx, 0.5)).rgb, tono);
	float titila = 1.0 + 0.14 * chisporroteo * (sin(TIME * 9.3 + sm * 31.0) * 0.6 + sin(TIME * 14.1 + sm * 17.0) * 0.4);
	float alfa = a * transparencia;
#ifdef VBB
	alfa *= vbb_factor(UV);
#endif
	if (resplandor_borde > 0.0) {
		float fres = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.4) * resplandor_borde * step(v_base, UV.y);
		col = mix(col, texture(rampa, vec2(0.3, 0.5)).rgb, clamp(fres * 2.0, 0.0, 1.0) * (1.0 - a));
		alfa = max(alfa, fres * 0.35);
	}
		vec3 miel = mix(vec3(0.74,0.046,0.005),vec3(1.33,0.33,0.014),smoothstep(0.05,0.58,idx));
	miel = mix(miel,vec3(1.48,1.03,0.39),smoothstep(0.56,0.95,idx));
	col = mix(col,miel,0.82*(1.0-tono));
	alfa *= (1.0 - 0.28*piel*smoothstep(0.15,0.76,vg)) * (1.0 - 0.25*precalor);
	col = mix(col, vec3(0.2, 0.1, 0.06), apaga * 0.26);
 col = mix(col,vec3(1.65,0.69,0.07),0.84*borde_fuego);
	ALBEDO = col * brillo * titila;
	ALPHA = clamp(alfa * vida * suavizado(SCREEN_UV, VERTEX, NORMAL, VIEW, INV_PROJECTION_MATRIX), 0.0, 1.0);
#ifdef VBB
	}
#endif
}
