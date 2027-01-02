class_name MaterialPersonaje3D
extends RefCounted
## Los dos pases extra que hacen que un personaje parezca «juguete» (V5 de docs/PLAN_EOW_VISUAL.md): el rim/fresnel de color y la silueta
## a través de lo que lo tapa. Los dos son ShaderMaterial en `next_pass` del material del modelo, NO sustituyen al StandardMaterial3D:
## así el tinte de `Combate3D` (quemado, congelado, golpe, que escribe `albedo_color` y la emisión) sigue funcionando sin enterarse.
##
## RIM. Aditivo y sin iluminar: suma `color * fresnel * intensidad` al píxel del borde. Se eligió esto en vez de `rim_enabled` del
## StandardMaterial3D porque ese rim toma el color de la LUZ (y se mezcla con el albedo), y aquí se quiere un color propio por rol
## (cálido la jugadora, el de su debilidad los enemigos). Con cámara ortogonal `VIEW` es constante, así que el brillo cae en las aristas
## que miran de lado: justo el contorno de plástico de Echoes of Wisdom.
##
## SILUETA. Un color plano semitransparente que se pinta SOLO donde el personaje está tapado. El truco: `depth_test_disabled` (se pinta encima
## de todo) y, en el fragmento, se lee la profundidad de la escena opaca (`hint_depth_texture`) y se descarta el píxel si lo que hay delante NO
## está claramente más cerca que el personaje. «Claramente» = `sesgo`: el propio personaje también está en esa textura, y un brazo detrás del
## torso quedaría «tapado» por el torso; el sesgo (una fracción de su altura) lo absorbe. Un árbol, un muro o un bloque suben mucho más que eso.
## POR QUÉ NO STENCIL: el «fallo de profundidad» del stencil también se activa con la autooclusión del propio modelo; habría el mismo problema
## y además solo existe desde 4.5 en Forward+/Mobile.

const CODIGO_RIM: String = """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.75, 0.45);
uniform float potencia : hint_range(0.5, 8.0) = 2.2;
uniform float intensidad : hint_range(0.0, 3.0) = 0.7;
// 5/12 (revisión de arte en perspectiva: «la capucha se confunde con el fondo verde»): 0 = el borde de siempre; 1 = solo en lo que mira
// hacia arriba (hombros, cabeza y capucha), como una luz de borde que viene de arriba.
uniform float arriba : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), potencia);
	if (arriba > 0.0) {
		float ny = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		f *= mix(1.0, smoothstep(-0.05, 0.55, ny), arriba);
	}
	ALBEDO = color * f * intensidad;
}
"""

## 4/11 (Pablo, tras el Bosque 02): «en vez de crear una transparencia haz un contorno para el personaje para que se pueda seguir viendo todo».
## El decorado ya no se agujerea (Ocluso3D.actualizar con radio 0); la jugadora se pinta en dos pases más, SOLO donde algo la tapa:
##   1. CONTORNO (prioridad 19): el mismo modelo inflado a lo largo de la normal (`grosor_px` píxeles de pantalla), solo las caras traseras (`cull_front`),
##      de un color plano claro. Asoma como un anillo alrededor de la silueta.
##   2. RELLENO (prioridad 20, el de siempre): la silueta de la jugadora en un color plano un poco apagado, con un leve claroscuro por la normal para que
##      se lean brazos y cabeza. Se pinta ENCIMA del contorno, así que del contorno solo queda el anillo.
## Los dos con `depth_test_disabled`, `depth_draw_never` y sin sombra, y los dos descartan el fragmento si la escena opaca no está claramente más cerca
## (misma prueba de profundidad por textura, ver el párrafo SILUETA de arriba). Godot 4.7 no trae `depth_test_inverted` (ver el informe del diario 351):
## el sesgo por textura es lo que permite distinguir «me tapa un árbol» de «mi brazo está detrás de mi torso».
## Los dos pases solo cuelgan de la JUGADORA (`Pj3D.set_rol_visual`): enemigos, NPC y VFX no los llevan.
##
## PLANTILLA (11/11, Pablo: «revisa la última prenda para ver por qué aparecen manchas violetas al hacer acciones»). Las manchas eran estos dos
## pases pintándose sobre la PROPIA jugadora: lavanda (relleno) con borde ciruela (contorno). El sesgo de arriba distingue «me tapa un árbol» de
## «mi brazo está detrás de mi torso» solo mientras ninguna parte del personaje tape a otra por más de 0,4 alturas, y el uniforme de Sumicio lo
## rompe: la punta caída de la capucha queda detrás de la capucha incluso en reposo, y agachada o rodando el cuerpo queda detrás de la capa.
## Medido con herramientas/medidas_manchas_color.gd: en reposo, 0 píxeles sin la capucha y 6000 con ella; rodando, el triple con el uniforme.
## Subir el sesgo lo taparía a costa de perder la silueta junto a muros cercanos. Lo correcto es no pintarla donde el personaje YA SE VE, y eso
## lo da el búfer de plantilla: el material de juguete escribe 1 en cada píxel donde se dibuja (o sea, donde supera la prueba de profundidad
## contra el decorado), y el relleno y el contorno solo pintan donde NO hay un 1. La prueba de profundidad con sesgo se queda: es la que evita
## que el anillo del contorno, que cae fuera de la figura, se pinte alrededor de la jugadora cuando nada la tapa.
## (El comentario de arriba descarta el stencil por la autooclusión: eso es el «fallo de profundidad». Escribir donde se ve y leer donde no
## es otra técnica y no lo sufre. Y el búfer existe desde Godot 4.5; el proyecto va en 4.7.)
const CODIGO_SILUETA: String = """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;    // nunca encima de donde el personaje ya se ve
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 color : source_color = vec4(1.0, 0.8, 0.5, 0.42);
uniform float sesgo = 0.4;
uniform float claroscuro = 0.0;     // 0 = color plano; > 0 aclara lo que mira hacia arriba y oscurece lo que mira hacia abajo
void fragment() {
	float d = textureLod(profundidad, SCREEN_UV, 0.0).x;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float escena = -v.z / v.w;      // distancia (vista) a lo más cercano que hay en ese píxel
	float propio = -VERTEX.z;       // distancia (vista) de este fragmento del personaje
	if (escena > propio - sesgo) {
		discard;                    // nada lo tapa: no se ve silueta
	}
	ALBEDO = color.rgb * (1.0 + claroscuro * (normalize(NORMAL).y - 0.35));
	ALPHA = color.a;
}
"""

const CODIGO_CONTORNO: String = """
shader_type spatial;
render_mode skip_vertex_transform, unshaded, depth_test_disabled, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;    // nunca encima de donde el personaje ya se ve
uniform sampler2D profundidad : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 color : source_color = vec4(0.87, 0.71, 0.42, 1.0);
uniform float sesgo = 0.4;
uniform float grosor_px = 2.5;      // grosor del anillo en píxeles de pantalla (cámara ortogonal; con perspectiva, en metros)
void vertex() {
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODELVIEW_NORMAL_MATRIX * NORMAL));
	float m;
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		m = grosor_px * (2.0 / PROJECTION_MATRIX[1][1]) / VIEWPORT_SIZE.y;      // cámara ortogonal: tamaño de la vista / alto de la ventana = metros por píxel
	} else {
		m = grosor_px * 0.01;
	}
	n.z = 0.0;                                                                 // se infla en el plano de la pantalla: no se acerca ni se aleja
	VERTEX = p + normalize(n + vec3(0.0001)) * m;
	NORMAL = n;
}
void fragment() {
	float d = textureLod(profundidad, SCREEN_UV, 0.0).x;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float escena = -v.z / v.w;
	float propio = -VERTEX.z;
	if (escena > propio - sesgo) {
		discard;
	}
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
"""

## ---- V5 punto 5 «personaje de juguete» (Echoes of Wisdom): material casi plano con rampa suave y MATCAP, en vez de PBR ----
## El ShaderMaterial `juguete()` SUSTITUYE al StandardMaterial3D en las superficies opacas del modelo (las de alfa —pelo, hojas— se quedan con su
## StandardMaterial3D y su recorte). El StandardMaterial3D duplicado sigue existiendo como «material de control»: Combate3D le escribe el tinte
## (albedo_color, emisión) y `Pj3D.sincronizar_juguete()` lo copia cada fotograma a los uniforms de este shader. Así Combate3D no se toca.
##  - Color: textura del modelo × `albedo_color` (el tinte), sin normal map ni especular PBR (un normal map de Meshy ensucia el aspecto plano).
##  - Luz (función light()): half-lambert con rampa de 3 tonos suaves (smoothstep) × sombras del sol (ATTENUATION); la parte en sombra NO es negra:
##    recibe `amb_sombra_pers` (global de Ambiente3D; frío/cálido según la zona) × `piso_sombra`.
##  - MATCAP: textura de esfera PROCEDURAL (`textura_matcap()`, un lóbulo suave arriba-izquierda; ver su comentario) indexada por la normal en espacio de
##    vista. Se suma como emisión proporcional al color (no lava el color) con `matcap_intensidad`: el brillo ancho de plástico de juguete.
##  - `plano` = 1 (modo_luz 0 del laboratorio): sin luz directa, sin matcap, color puro salvo en la jugadora pintada (equivale al UNSHADED de antes).
##  - RECOLOR (1/1/2027, habitantes): el pelo y la piel de `jugadora_intermedia` van en la MISMA textura y no se separan por superficie: las superficies
##    `pelo_*` son «lo que tapa cada capucha» (llevan las orejas) y el flequillo va en la superficie `piel`. Teñir por superficie dejaba el flequillo naranja
##    sobre una melena castaña y las orejas grises. Se separan por COLOR del texel, medido en la textura (en lineal): pelo, saturación 0,88–0,90 y valor
##    0,5–0,85; piel, saturación 0,40–0,60 y valor > 0,9; blancos (ojo, ropa interior), saturación < 0,2; iris, valor < 0,2. Entre pelo y piel solo hay un
##    0,7 % de texels (colorete y labios), que se quedan casi como están. El pelo toma `color_pelo` conservando el claroscuro de los mechones (valor / 0,76),
##    así que vale cualquier color, también más claro que el original (rubio, cano). Lo pone `Pj3D.colorear`; con `recolor` = 0 nada cambia.
##  - TEÑIR (1/1/2027, piezas de los habitantes): la misma prenda en varios colores sin otra textura. Un giro de tono a toda la prenda cambiaría también
##    los ribetes dorados, el cuero y la camisa de debajo; por eso se tiñe una VENTANA: los texels cuyo tono y valor caen en la de la tela (medida en la
##    textura de cada prenda: la túnica oliva es tono 0,21–0,29 y valor < 0,06; su ribete dorado, tono 0,04–0,12 y valor > 0,35). Dos ventanas por material
##    (el conjunto lleva camisa y pantalón en la misma textura). Lo pone `Pj3D.tenir_prenda`; con `tenir` = 0 nada cambia.
const CODIGO_JUGUETE: String = """
shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert;
stencil_mode write, compare_always, 1;      // marca los píxeles donde el personaje SE VE: ver PLANTILLA más arriba
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool tiene_tex = true;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec4 emision : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emision_energia = 0.0;
uniform sampler2D matcap : filter_linear, repeat_disable;
uniform float matcap_intensidad : hint_range(0.0, 1.5) = 0.35;
global uniform vec4 amb_sombra_pers;   // lo que llega a la sombra del personaje (rgb) y contraste (a): Ambiente3D
uniform float piso_sombra : hint_range(0.0, 1.0) = 0.3;
uniform float brillo_luz : hint_range(0.3, 1.5) = 0.85;
uniform float plano = 0.0;
// 1/1/2027 (habitantes, Complexion): color de pelo y tono de piel POR TEXEL. Apagado (recolor = 0) el shader hace lo de siempre.
uniform float recolor = 0.0;
uniform vec4 color_pelo : source_color = vec4(0.0);     // a = cuánto sustituye al color del pelo de la textura (0 = el suyo)
uniform vec3 tinte_piel : source_color = vec3(1.0);     // multiplica la piel
// 1/1/2027 (habitantes, piezas): TEÑIR LA TELA de una prenda. Dos ventanas (tela 1 y tela 2); cada una elige texels por tono y valor y les gira el tono
// y les escala la saturación y el valor. Apagado (tenir = 0) nada cambia.
uniform float tenir = 0.0;
uniform vec4 tela1 = vec4(0.0, 0.0, 0.0, 1.0);          // tono central, medio ancho de tono, valor mínimo, valor máximo
uniform vec3 tinte1 = vec3(0.0, 1.0, 1.0);              // giro de tono (vueltas), × saturación, × valor
uniform vec4 tela2 = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec3 tinte2 = vec3(0.0, 1.0, 1.0);
vec3 a_tsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}
vec3 de_tsv(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}
// Cuánto es de la tela un texel (0..1): dentro de la ventana de tono (con un borde suave del 40 % del medio ancho) y de la de valor. Los grises no tienen tono:
// solo entran si la ventana los abarca todos (medio ancho >= 0,5).
float es_tela(vec3 tsv, vec4 tela) {
	if (tela.y <= 0.0) {
		return 0.0;
	}
	float dt = abs(fract(tsv.x - tela.x + 0.5) - 0.5);
	float en_tono = tela.y >= 0.5 ? 1.0 : (1.0 - smoothstep(tela.y, tela.y * 1.4, dt)) * smoothstep(0.08, 0.2, tsv.y);
	return en_tono * smoothstep(tela.z * 0.8, tela.z + 0.0001, tsv.z) * (1.0 - smoothstep(tela.w, tela.w * 1.25 + 0.0001, tsv.z));
}
uniform bool jugadora_pintada = false;
uniform bool piel_suave = false;
uniform bool tela_canesu = false;
uniform bool tela_pintada = false;

// Manchas alargadas en las UV de la prenda. El filtro evita parpadeos
// cuando el tamaño de la pincelada cae por debajo de un píxel.
float pincel_tela(vec2 uv_tela) {
	vec2 q = vec2(uv_tela.x + 0.26*uv_tela.y,uv_tela.y)*vec2(54.0,138.0);
	float detalle = 1.0-smoothstep(0.7,3.0,length(fwidth(q)));
	float trazo = sin(q.y+1.6*sin(q.x)) * cos(0.71*q.x-0.31*q.y);
	return detalle*trazo;
}
uniform bool rostro_elfa = false;

// Coordenadas del atlas original de jugadora_intermedia. El detalle se desvanece a distancia.
float velo(vec2 p, vec2 radio) {
	vec2 q = p / radio;
	return exp(-dot(q,q));
}
vec3 detalle_elfa(vec3 col, vec2 uv) {
	vec2 p = uv * 2048.0;
	vec2 mejilla = p.x < 1250.0 ? p - vec2(1186.,1927.) : p - vec2(1319.,1980.);
	float rubor = velo(mejilla,vec2(27.,16.)) + 0.40 * velo(p-vec2(1256.,1952.),vec2(11.,9.));
	col *= vec3(1.,1.,1.) + rubor * vec3(0.035,-0.235,-0.143);
	float detalle = 1.0-smoothstep(3.,11.,length(fwidth(p)));
	vec2 q = vec2(abs(mejilla.x),mejilla.y);
	float pecas = velo(q-vec2(9.,0.),vec2(1.7)) + velo(mejilla-vec2(-2.,4.),vec2(1.8)) + velo(mejilla-vec2(4.,-4.),vec2(1.4));
	col *= 1.0 - 0.37 * detalle * pecas;
	vec2 labio = p - vec2(1241.,1985.);
	labio.y -= labio.x * 0.40;
	col *= vec3(1.) - vec3(.09,.38,.30)*velo(labio,vec2(21.,5.));
	vec2 iris = p.x < 1250. ? p-vec2(1201.,1883.) : p-vec2(1337.,1937.);
	col += detalle * vec3(.96,.95,.89) * velo(iris-vec2(-5.,-7.),vec2(3.2));
	return col;
}
// El color de partida incluye los bordados. La pincelada se fija a las UV al animar.
vec3 pintar_jugadora(vec3 col, vec3 sin_sombra, vec4 t, vec2 uv, vec3 n) {
	float l = dot(n,normalize(vec3(-0.54,0.73,0.42)));
	float pinc = pincel_tela(uv*2.7)+0.56*pincel_tela(uv*5.6+0.12)+0.35*pincel_tela(uv*11.4);
	float grano = pinc*0.048;
	float valor_p = l+grano;
	float ancho = 0.195;
	float luz_p = smoothstep(-ancho,ancho,valor_p+0.14);
	float alta = smoothstep(0.52-ancho,0.52+ancho,valor_p);
	if (piel_suave) {
		vec3 base = sin_sombra;
		float pelo = 0.0;
		if (rostro_elfa) {
			base = detalle_elfa(base,uv);
			pelo = (1.0-smoothstep(0.31,0.48,t.g/max(t.r,0.001)))*smoothstep(0.12,0.35,t.r);
		}
		float mascara = smoothstep(0.24,0.58,base.r)*(1.0-smoothstep(0.74,0.96,base.g/max(base.r,0.01)));
		vec3 plano_piel = mix(base,vec3(1.,0.692,0.532),mascara*0.33);
		vec3 sombra = vec3(0.77,0.49,0.49);
		vec3 paleta = mix(sombra,vec3(1.0,0.94,0.91),luz_p);
		paleta *= 1.0+(alta-0.4)*0.08+grano*0.35;
		float cara_luz = smoothstep(-0.59,-0.07,l+grano*0.42);
		vec3 cara_tono=mix(vec3(0.84,0.61,0.57),vec3(1.05,0.99,0.94),cara_luz);
		cara_tono *= 1.0+grano*0.20+(alta-0.45)*0.06;
		col = plano_piel*(rostro_elfa ? cara_tono : paleta);
		if (rostro_elfa) {
			vec2 px = uv*2048.;
			vec2 mej = px.x<1250.?px-vec2(1186.,1927.):px-vec2(1319.,1980.);
			float rub = velo(mej,vec2(32.,17.));
			col *= vec3(1.0)+vec3(0.055,-0.28,-0.15)*rub*0.85;
			// Coordenadas faciales enderezadas a partir de los centros de los iris.
			vec2 d = px-vec2(1269.,1910.);
			vec2 f = vec2(dot(d,vec2(.93,.37)),dot(d,vec2(-.37,.93)));
			float cara = 1.-smoothstep(.80,1.,length(f/vec2(145.,128.)));
			float fleco = smoothstep(-36.,-6.,f.x)* (1.-smoothstep(-102.,-56.,f.y-0.65*f.x+8.*sin(f.x*.043)));
			float lateral = smoothstep(68.,110.,f.x+0.32*f.y);
			float barbilla = smoothstep(69.,93.,f.y);
			float sombra_uv = cara*max(fleco*.76,max(lateral,barbilla));
			col *= vec3(1.055,1.04,1.02)-sombra_uv*vec3(.12,.29,.26);
			vec2 ojo = px.x<1250.?px-vec2(1201.,1883.):px-vec2(1337.,1937.);
			vec2 iris = vec2(dot(ojo,vec2(.93,.37)),dot(ojo,vec2(-.37,.93)));
			float cerca = 1.-smoothstep(3.,10.,length(fwidth(px)));
			float interior = 1.-smoothstep(.74,1.,length(iris/vec2(19.,23.)));
			float arco = velo(iris-vec2(0.,12.),vec2(13.,6.))*interior;
			col *= 1.-.24*velo(iris-vec2(0.,-13.),vec2(28.,9.));
			col += vec3(.34,.14,.026)*arco;
			col += cerca*vec3(1.,.94,.76)*(0.88*velo(ojo-vec2(-5.,-7.),vec2(3.8))+0.60*velo(iris-vec2(8.,8.),vec2(1.9)));
			// Mechones cobrizos con menos contraste en las hendiduras.
			grano=pinc*0.068;
			valor_p=l+grano;
			ancho=0.17;
			luz_p=smoothstep(-ancho,ancho,valor_p+.14);
			alta=smoothstep(.52-ancho,.52+ancho,valor_p);
			float rel = clamp((t.g-texture(albedo_tex,uv,2.1).g)*3.2,-0.23,0.20);
			vec3 pigmento = mix(vec3(0.50,0.24,0.36),vec3(0.90,0.77,0.73),luz_p);
			pigmento = mix(pigmento,vec3(1.15,1.14,0.95),alta);
			vec3 pelo_p = sin_sombra*pigmento*(1.0+grano+rel*1.5);
			float banda = smoothstep(0.46,0.53,valor_p)*(1.0-smoothstep(0.63,0.73,valor_p));
			pelo_p += vec3(0.26,0.15,0.055)*banda;
			vec3 aclarado=sin_sombra*vec3(1.16,1.08,.96)+vec3(.039,.015,.007);
			pelo_p=mix(pelo_p,aclarado,(.22+.14*(1.-luz_p)));
			pelo_p+=vec3(.055,.027,.009)*(1.-.55*alta);
			col=mix(col,pelo_p,pelo);
		}
	} else {
		vec3 tinte=mix(vec3(0.53,0.50,0.66),vec3(1.02,1.02,1.0),luz_p);
		tinte+=vec3(0.26,0.21,0.12)*alta*0.8;
		col=mix(col,sin_sombra*tinte*(1.0+grano),0.72)*1.40;
		col+=sqrt(max(col,vec3(0.)))*vec3(.11,.145,.076);
	}
	return col;
}
// El índice cero deja intactos a los personajes sin pintura de sumicio.
uniform int sumicio = 0;
const int GUERRERO = 1;
const int ESPADACHIN = 2;
const int ARQUERO = 3;
const int CHAMAN = 5;

vec3 pintar_sumicio(vec3 col, vec4 t, vec2 uv, vec3 n) {
	float L=dot(n,normalize(vec3(-.57,.72,.44)));
	float trazo=pincel_tela(uv*1.52)+.62*pincel_tela(uv*3.25)+.27*pincel_tela(uv*6.6);
	float valor=dot(t.rgb,vec3(.30,.59,.11));
	vec3 bajo=texture(albedo_tex,uv,1.8).rgb;
	float borde=clamp(dot(t.rgb-bajo,vec3(.55,1.1,.35)),-.12,.12);
	vec3 rgb=pow(max(t.rgb,vec3(.00001)),vec3(.4545));
	float verde=smoothstep(.15,.26,rgb.g-rgb.b)*smoothstep(.45,.7,rgb.g)*smoothstep(-.13,-.035,rgb.g-rgb.r);
	float piel=verde;
	float blanco=smoothstep(.68,.94,rgb.b)*smoothstep(.75,.92,rgb.g);
	float calido=smoothstep(.06,.17,rgb.r-rgb.g)*(1.-piel);
	float corte=L+.08*trazo+.61*borde;
	float medio=smoothstep(-.27,-.015,corte);
	float alto=smoothstep(.38,.62,corte);
	vec3 osc=vec3(.48,.37,.45);
	vec3 pigmento=mix(osc,vec3(.98,.91,.89),medio);
	pigmento=mix(pigmento,vec3(1.22,1.13,1.02),alto);
	vec3 tejido=col*pigmento*(1.+.055*trazo+.52*borde);
	tejido+=sqrt(col)*vec3(.052,.04,.035)*medio;
	tejido=mix(tejido,col*mix(vec3(.68,.63,.74),vec3(1.,.98,.93),smoothstep(-.38,.49,L))*(1.+.018*trazo),blanco);
	float brillo=smoothstep(.39,.55,corte)*(1.-smoothstep(.65,.84,corte));
	vec3 pelo=col*mix(vec3(.59,.38,.43),vec3(1.15,.97,.86),smoothstep(-.26,.08,corte));
	pelo*=1.+alto*.20+.085*trazo+.62*borde;
	pelo+=vec3(.12,.061,.025)*brillo*smoothstep(-.07,.08,borde+.033*trazo);
	if (sumicio == GUERRERO || sumicio == ESPADACHIN) {
		tejido=mix(tejido,pelo,.79*calido);
	}else if(sumicio == ARQUERO){
		tejido*=mix(vec3(1.),vec3(.79,.81,.92),calido);
	}else{
		tejido*=mix(vec3(1.),vec3(1.14,.91,.95),smoothstep(.01,.13,rgb.b-rgb.g+.09));
	}
	float suave=smoothstep(-.44,.08,L+trazo*.029);
	vec3 carne=col*mix(vec3(.54,.62,.40),vec3(.96,1.03,.82),suave);
	carne+=alto*vec3(.055,.037,.008);
	float oreja=smoothstep(.11,.2,rgb.r-rgb.g)*smoothstep(.73,.88,rgb.r)*smoothstep(.40,.58,rgb.b);
	tejido=mix(tejido,col*vec3(1.03,.72,.65),oreja);
	col=mix(tejido,carne,piel);
	col=mix(col,t.rgb,.11+.14*float(sumicio == CHAMAN));
	vec3 acento=vec3(1.);
	if(sumicio == GUERRERO) acento=vec3(1.34,.77,.57);
	if(sumicio == ESPADACHIN) acento=vec3(.69,.87,1.32);
	if(sumicio == ARQUERO) acento=vec3(.52,1.10,.99);
	if(sumicio == CHAMAN) acento=vec3(1.24,1.06,.65);
	float tinte_ropa=smoothstep(.04,.17,rgb.r-rgb.b)*(1.-piel)*(1.-blanco);
	col*=mix(vec3(1.),acento,tinte_ropa*.61);
	if(sumicio == ESPADACHIN || sumicio == ARQUERO){
		float v=dot(col,vec3(.30,.58,.12));
		vec3 azulado=sumicio == ESPADACHIN?vec3(.58,.93,1.40):vec3(.40,1.17,.82);
		col=mix(col,azulado*v,tinte_ropa*(sumicio == ESPADACHIN?.34:.53));
	}
	if(sumicio == ARQUERO) col*=mix(vec3(1.),vec3(1.25,1.24,1.15),tinte_ropa);
	col=mix(vec3(dot(col,vec3(.299,.587,.114))),col,1.035);
	col=max(col,vec3(0.));
	float reflejo=smoothstep(.65,.86,valor)*smoothstep(.10,.40,borde*4.)*(1.-smoothstep(2.,6.,length(fwidth(uv*1024.))));
	col+=vec3(.055,.05,.04)*reflejo;
	return col;
}

// 27/12/2026 · DRUIDA GOBLIN: comparte modelo (de un solo material) con el chamán, así que gorro y ropa se separan por el color de la textura y se repintan de verde.
// La piel, las orejas, las plumas y el pelo claro no se tocan. Las bolsas de brillo y sombra de la pintura se conservan.
uniform bool druida = false;
uniform vec3 druida_gorro : source_color = vec3(0.36, 0.45, 0.16);
uniform vec3 druida_ropa : source_color = vec3(0.40, 0.50, 0.20);

vec3 pintar_druida(vec3 col, vec4 t, vec3 tinte) {
	vec3 rgb = pow(max(t.rgb, vec3(.00001)), vec3(.4545));
	float piel = smoothstep(.09,.19,rgb.g-rgb.b) * smoothstep(-.11,-.04,rgb.g-rgb.r) * smoothstep(.38,.55,rgb.g);
	float oreja = smoothstep(.73,.86,rgb.r) * smoothstep(.40,.56,rgb.b) * smoothstep(.10,.19,rgb.r-rgb.g);
	float croma = max(rgb.r,max(rgb.g,rgb.b)) - min(rgb.r,min(rgb.g,rgb.b));
	float claro = smoothstep(.54,.66,max(rgb.r,rgb.g)) * (1.0-smoothstep(.20,.30,croma));	// plumas, pelo y vendas
	float ropa = (1.0-piel) * (1.0-oreja) * (1.0-claro);
	float gorro = smoothstep(.09,.17,rgb.r-rgb.g) * (1.0-smoothstep(.09,.19,rgb.g-rgb.b));	// el rojo teja del gorro y la capa
	vec3 base = mix(druida_ropa, druida_gorro, gorro);
	float v = dot(rgb, vec3(.30,.59,.11));
	float ref = mix(.44, .43, gorro);
	float detalle = pow(clamp(v/ref, .55, 1.45), 1.6);
	float sombra = clamp(dot(col,vec3(.30,.59,.11)) / max(dot(t.rgb*tinte,vec3(.30,.59,.11)),.0001), .75, 1.2);
	// × 0.6: la emisión más la luz del personaje aclaran; así en pantalla queda el color pedido y no un verde lima.
	return mix(col, base * detalle * sombra * tinte * 0.6, ropa);
}

void fragment() {
	vec4 t = tiene_tex ? texture(albedo_tex, UV) : vec4(1.0);
	if (recolor > 0.0) {
		float mx = max(t.r, max(t.g, t.b));
		float mn = min(t.r, min(t.g, t.b));
		float sat = mx > 0.001 ? (mx - mn) / mx : 0.0;
		float es_pelo = smoothstep(0.72, 0.82, sat) * smoothstep(0.25, 0.40, mx);
		float es_piel = smoothstep(0.25, 0.38, sat) * (1.0 - smoothstep(0.62, 0.75, sat)) * smoothstep(0.5, 0.7, mx);
		t.rgb = mix(t.rgb, color_pelo.rgb * clamp(mx / 0.76, 0.5, 1.3), es_pelo * color_pelo.a * recolor);
		t.rgb = mix(t.rgb, t.rgb * tinte_piel, es_piel * recolor);
	}
	if (tenir > 0.0) {
		vec3 tsv = a_tsv(t.rgb);
		float w1 = es_tela(tsv, tela1);
		float w2 = es_tela(tsv, tela2) * (1.0 - w1);
		vec3 c1 = de_tsv(vec3(tsv.x + tinte1.x, clamp(tsv.y * tinte1.y, 0.0, 1.0), tsv.z * tinte1.z));
		vec3 c2 = de_tsv(vec3(tsv.x + tinte2.x, clamp(tsv.y * tinte2.y, 0.0, 1.0), tsv.z * tinte2.z));
		t.rgb = mix(mix(t.rgb, c1, w1 * tenir), c2, w2 * tenir);
	}
	vec3 col = t.rgb * albedo_color.rgb;
	if (sumicio != 0 && tiene_tex) {
		col = pintar_sumicio(col, t, UV, normalize(mat3(INV_VIEW_MATRIX)*NORMAL));
	}
	if (druida && tiene_tex) {
		col = pintar_druida(col, t, albedo_color.rgb);
	}
	vec3 sin_sombra = col;
	vec3 rebote_tela = vec3(0.0);
	if (tela_pintada) {
		// El volumen sigue la orientación del tejido en el mundo al mover la cámara.
		vec3 normal_mundo = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
		float trazo = pincel_tela(UV);
		float valor = dot(normal_mundo,normalize(vec3(-0.43,0.79,0.46))) + 0.09*trazo;
		float medio = smoothstep(-0.32,-0.05,valor);
		float claro = smoothstep(0.36,0.62,valor);
		vec3 tono_tela = mix(vec3(0.80,0.88,1.08),vec3(1.04,1.05,1.04),medio);
		tono_tela = mix(tono_tela,vec3(1.31,1.20,1.06),claro);
		col *= mix(tono_tela*(1.0+0.052*trazo),vec3(1.0),plano);
		// Luz de relleno teñida por el propio paño, sin reflejo blanco de plástico.
		rebote_tela = sqrt(max(col,vec3(0.0))) * mix(vec3(0.039,0.053,0.076),vec3(0.105,0.081,0.049),claro);
	} else if (tela_canesu) {
		float pliegue = dot(normalize(NORMAL), normalize(vec3(-0.45,0.65,0.75)));
		col *= 0.60 + 0.52 * smoothstep(-0.28, 1.0, pliegue);
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (jugadora_pintada) {
		col = pintar_jugadora(col, sin_sombra, t, UV, normalize(mat3(INV_VIEW_MATRIX)*NORMAL));
		ALBEDO = col * (piel_suave ? 0.30 : 0.60);
		EMISSION = col * (piel_suave ? 0.62 : 0.44) + emision.rgb * emision_energia;
	} else {
		vec2 mc = NORMAL.xy * vec2(0.5, -0.5) + 0.5;
		float hl = texture(matcap, mc).r;
		vec3 brillo = mix(col, vec3(1.0), 0.35) * hl * matcap_intensidad * (1.0 - plano);
		ALBEDO = col * (1.0 - plano);
		EMISSION = col * plano + brillo + rebote_tela * (1.0-plano) + emision.rgb * emision_energia;
	}
}
void light() {
	float w = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float tono = 0.5 * smoothstep(0.15, 0.40, w) + 0.5 * smoothstep(0.55, 0.80, w);
	if (piel_suave) {
		tono = 0.75; // El sombreado facial ya está pintado en el fragmento.
	}
	float lit = tono * ATTENUATION;
	vec3 pasos = mix(amb_sombra_pers.rgb * piso_sombra, vec3(brillo_luz), lit);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * pasos * (1.0 - plano);
}
"""

## Cuánto brilla el matcap, el suelo de la sombra tintada y la compensación de brillo de la rampa (más generosa que Lambert).
const MATCAP_INTENSIDAD: float = 0.35
const PISO_SOMBRA: float = 0.3
const BRILLO_LUZ: float = 0.85
const MATCAP_TAMANO: int = 64
static var _matcap: ImageTexture = null


## MATCAP procedural: 64×64 gris. Valor = lóbulo suave de una esfera iluminada desde arriba a la izquierda y algo hacia la cámara
## (coseno elevado a 10); fuera del disco, 0. Es una textura de «cuánto brilla la esfera según hacia dónde mira la normal», no un color.
static func textura_matcap() -> ImageTexture:
	if _matcap != null:
		return _matcap
	var img := Image.create(MATCAP_TAMANO, MATCAP_TAMANO, false, Image.FORMAT_RGB8)
	var l: Vector3 = Vector3(-0.45, 0.55, 0.7).normalized()
	for y in range(MATCAP_TAMANO):
		for x in range(MATCAP_TAMANO):
			var p := Vector2((x + 0.5) / MATCAP_TAMANO * 2.0 - 1.0, 1.0 - (y + 0.5) / MATCAP_TAMANO * 2.0)
			var r2: float = p.length_squared()
			var v: float = 0.0
			if r2 < 1.0:
				var n := Vector3(p.x, p.y, sqrt(1.0 - r2))
				v = pow(maxf(n.dot(l), 0.0), 10.0)
			img.set_pixel(x, y, Color(v, v, v))
	_matcap = ImageTexture.create_from_image(img)
	return _matcap


## El material de juguete para una superficie opaca. `base` es el StandardMaterial3D duplicado del modelo (de él salen la textura y el color de partida).
## 13/11 (viajes entre niveles): un Shader por código, compartido por todos los materiales (los parámetros van en cada ShaderMaterial). Antes cada
## superficie de cada personaje estrenaba su Shader y Godot volvía a compilar sus pipelines en el primer fotograma de cada nivel (~1 s en negro al volver al Bosque 02).
static var _shaders: Dictionary = {}

static func _shader_de(codigo: String) -> Shader:
	if not _shaders.has(codigo):
		var sh := Shader.new()
		sh.code = codigo
		_shaders[codigo] = sh
	return _shaders[codigo]


static func juguete(base: StandardMaterial3D) -> ShaderMaterial:
	Ambiente3D.preparar_global()   # antes de compilar: el shader declara amb_sombra_pers
	var m := ShaderMaterial.new()
	m.shader = _shader_de(CODIGO_JUGUETE.replace("cull_back", "cull_disabled") if base.cull_mode == BaseMaterial3D.CULL_DISABLED else CODIGO_JUGUETE)   # la elfa viene a doble cara
	m.set_shader_parameter("tiene_tex", base.albedo_texture != null)
	if base.albedo_texture != null:
		m.set_shader_parameter("albedo_tex", base.albedo_texture)
	m.set_shader_parameter("matcap", textura_matcap())
	m.set_shader_parameter("matcap_intensidad", MATCAP_INTENSIDAD)
	m.set_shader_parameter("piso_sombra", PISO_SOMBRA)
	m.set_shader_parameter("brillo_luz", BRILLO_LUZ)
	copiar_estado(base, m)
	return m


## Copia el estado que Combate3D escribe en el material de control (tinte, emisión, luz plana) al shader.
static func copiar_estado(base: StandardMaterial3D, m: ShaderMaterial) -> void:
	m.set_shader_parameter("albedo_color", base.albedo_color)
	m.set_shader_parameter("emision", base.emission)
	m.set_shader_parameter("emision_energia", base.emission_energy_multiplier if base.emission_enabled else 0.0)
	m.set_shader_parameter("plano", 1.0 if base.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED else 0.0)


## Color de pelo y tono de piel por texel (ver RECOLOR arriba). `pelo` con alfa 0 deja el pelo de la textura; `piel` blanco deja la piel como está.
static func recolorear(m: ShaderMaterial, pelo: Color, piel: Color) -> void:
	m.set_shader_parameter("recolor", 1.0 if (pelo.a > 0.0 or not piel.is_equal_approx(Color.WHITE)) else 0.0)
	m.set_shader_parameter("color_pelo", pelo)
	m.set_shader_parameter("tinte_piel", Vector3(piel.r, piel.g, piel.b))


## Tiñe la tela de una prenda (ver TEÑIR arriba). `telas`: hasta dos {"tono": centro 0..1, "ancho": medio ancho de tono, "valor": [mín, máx],
## "giro": vueltas de tono, "sat": × saturación, "val": × valor}. Vacío = sin teñir.
static func tenir(m: ShaderMaterial, telas: Array) -> void:
	m.set_shader_parameter("tenir", 0.0 if telas.is_empty() else 1.0)
	for i in 2:
		var t: Dictionary = telas[i] if i < telas.size() else {}
		var valor: Array = t.get("valor", [0.0, 1.0])
		m.set_shader_parameter("tela%d" % (i + 1), Vector4(float(t.get("tono", 0.0)), float(t.get("ancho", 0.0)), float(valor[0]), float(valor[1])))
		m.set_shader_parameter("tinte%d" % (i + 1), Vector3(float(t.get("giro", 0.0)), float(t.get("sat", 1.0)), float(t.get("val", 1.0))))


## Hace que un StandardMaterial3D marque la plantilla igual que el material de juguete (ver PLANTILLA). Para lo que el personaje lleva y NO pasa
## por `juguete()`: el pelo y demás superficies con alfa, y las piezas de equipo (el grimorio en la cadera). Sin esto la silueta del cuerpo se
## pintaba encima del libro.
static func marcar_plantilla(m: BaseMaterial3D) -> void:
	m.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	m.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	m.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
	m.stencil_reference = 1


## Prioridad de dibujo de la silueta: por encima de las transparencias normales (agua, humo, hierba) para que no la tape un velo.
const PRIORIDAD_SILUETA: int = 20


static func rim(color: Color, potencia: float, intensidad: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader_de(CODIGO_RIM)
	m.set_shader_parameter("color", Vector3(color.r, color.g, color.b))
	m.set_shader_parameter("potencia", potencia)
	m.set_shader_parameter("intensidad", intensidad)
	return m


const PRIORIDAD_CONTORNO: int = 19

static func contorno(color: Color, sesgo: float, grosor_px: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader_de(CODIGO_CONTORNO)
	m.render_priority = PRIORIDAD_CONTORNO
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("sesgo", sesgo)
	m.set_shader_parameter("grosor_px", grosor_px)
	return m


static func silueta(color: Color, sesgo: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader_de(CODIGO_SILUETA)
	m.render_priority = PRIORIDAD_SILUETA
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("sesgo", sesgo)
	return m
