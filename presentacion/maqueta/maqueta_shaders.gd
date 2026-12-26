@abstract
# Maqueta (prueba_test2), capa 2 de 12: los dos shaders grandes en texto (CODIGO_SUELO y CODIGO_AGUA).
extends "res://presentacion/maqueta/maqueta_datos.gd"

const CODIGO_SUELO: String = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform sampler2D campo : filter_linear, repeat_enable;
uniform sampler2D t_hierba : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_camino : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_tierra : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_piedra : source_color, filter_linear_mipmap, repeat_enable;
// 15/10 (Juego, DIARIO 84): BORDE DE HIERBA. Una franja de hojas (hierba_borde.png, 885x172, alfa) tendida sobre la frontera entre la hierba y
// cualquier otro suelo, con su lado deshilachado hacia el otro suelo, y la hierba junto a la frontera algo más oscura. Sin textura: borde_fuerza = 0.
uniform sampler2D t_borde : source_color, filter_linear, repeat_enable;
uniform float borde_fuerza = 0.0;                                       // 0 = sin borde (no hay textura) · 1 = el borde completo
uniform float borde_ancho = 0.9;                                        // alto de la franja en unidades de mundo (0,4 casillas)
uniform float borde_oscuro = 0.78;                                      // lo que se oscurece la hierba pegada a la frontera (1 = nada)
uniform vec3 borde_tinte : source_color = vec3(0.80, 0.90, 0.72);       // las hojas de Meshy son más claras que la hierba del suelo
uniform float mezcla_hierba = 0.0;      // 14/11: cuánto rompe el ruido fino la frontera de la hierba (matas y calvas entremezcladas); 0 = degradado liso, como siempre
uniform float borde_fundido = 0.0;      // 14/11: 1 = la franja se desvanece hacia el otro suelo con el corte roto por ruido (calvas entre las hojas); 0 = como siempre
uniform float borde_extiende = 0.0;     // 14/11: 1 = la franja se extiende en coordenadas de mundo (sin abanicos en curvas); 0 = proyectada sobre la frontera, como siempre
// 16/10 (Juego, 14.2 · P4): BORDES ENTRE TODOS LOS MATERIALES. El borde de hierba de arriba cubre «hierba contra lo que sea»; esto cubre las parejas
// que quedaban en una mezcla blanda y difusa: camino↔tierra, camino↔piedra y tierra↔piedra. En cada pareja un material «lame» al otro: su color
// se funde sobre el vecino en un degradado de `par_lame` u, con el filo deshilachado por un ruido fino de `par_ruido` u y un poco de sombra en el
// propio filo. Los tres valores van en el orden (camino↔tierra, camino↔piedra, tierra↔piedra); el que lame es siempre el primero de la pareja
// (la arena del camino lame la tierra y la piedra; la tierra lame la piedra). Además la hierba «invade» la tierra con matas sueltas.
// `par_fuerza` = 0 vuelve a la mezcla de antes; `invade_hierba` = 0 quita las matas.
uniform float par_fuerza = 1.0;
uniform vec3 par_lame = vec3(0.5, 0.4, 0.25);                           // u de degradado de cada pareja (camino↔tierra, camino↔piedra, tierra↔piedra)
uniform vec3 par_ruido = vec3(0.30, 0.25, 0.40);                        // u de desflecado del filo de cada pareja
uniform float par_sombra = 0.18;                                        // lo que se oscurece el filo del que lame (0 = nada)
uniform float invade_hierba = 1.0;                                      // matas de hierba sueltas sobre la tierra junto a la hierba (0 = ninguna)
// joints: TIRAS DE TRANSICIÓN (PLAN_EOW_VISUAL §1.3). `joints_fuerza` = 0 las quita (queda el suelo de antes). La TABLA de pares (ancho, amplitud del
// ruido, densidad, escala, tinte) vive en prueba_test2.gd (`JOINTS_PARES`) y llega por estos uniforms. Cada tira es una banda de MIGAS del suelo que
// «lame» (su color, tinte incluido) tendida sobre el otro, con el filo cortado por ruido (no por casilla) y un borde algo más oscuro; las matas de
// hierba (hierba→camino, hierba→piedra) reutilizan la máscara de `invade_hierba`. Va ANTES del estado: lo mojado, quemado o helado también pinta la tira.
// `mapa_fuera` (R = 1 en agua, cauce seco y huecos) apaga las tiras junto a ellos: el agua y las orillas no llevan tira de suelo.
uniform float joints_fuerza = 0.0;
uniform sampler2D mapa_fuera : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D corros : hint_default_black, filter_linear, repeat_disable;      // 6/11: R corro de hierba · G calva (por casilla; ver `_textura_corros`)
uniform float fuerza_corro = 0.0;                                                  // 0 = sin tinte (laboratorios, Test 2); la maqueta lo pone con `SUELO_CORROS`
uniform vec3 tinte_corro = vec3(0.78, 0.90, 0.70);
uniform vec3 tinte_calva = vec3(1.04, 0.98, 0.86);
uniform vec4 joint_ct = vec4(0.55, 0.22, 0.9, 2.3);                     // camino→tierra: (ancho u, amplitud del ruido u, densidad 0-1, escala del grano)
uniform vec4 joint_cp = vec4(0.50, 0.20, 0.85, 2.3);                    // camino→piedra
uniform vec4 joint_tp = vec4(0.60, 0.25, 0.9, 2.3);                     // tierra→piedra
uniform vec3 joint_tinte_ct : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 joint_tinte_cp : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 joint_tinte_tp : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 joint_matas = vec3(0.7, 0.0, 0.8);                         // fuerza de las matas de hierba sobre camino, (tierra: ya lo hace invade_hierba), piedra
uniform vec3 joint_matas_ancho = vec3(1.4, 0.0, 1.2);                   // y hasta dónde se adentran (u) sobre camino, tierra, piedra
// joints lámina: ATLAS pintado (arte/suelo_meshy/joints_atlas.png, 1024 x 640 = 5 filas de 128 px; orden y orientación en herramientas/joints_atlas.py:
// 0 camino→tierra · 1 camino→piedra · 2 tierra→piedra · 3 hierba→camino · 4 hierba→piedra; arriba = lado denso = suelo de origen, abajo = migas sobre el vecino).
// `joints_lamina` 1 = usa el atlas en esas cinco parejas (0 = la tira procedural de antes; se pone a 0 sola si falta el archivo). Hierba→tierra no
// tiene fila: sigue con las matas de `invade_hierba`.
uniform sampler2D t_joints : source_color, filter_linear_mipmap, repeat_enable;
uniform float joints_lamina = 0.0;
uniform float joints_contraste = 0.85;     // CONSERVACIÓN del contraste pintado: 1 = como está pintada (máximo contraste); 0 = todo a la media local (liso). Más alto = más contraste y más presencia
uniform float joints_escala = 5.5;         // u de mundo que mide el atlas a lo ancho (1024 px); la altura de la fila (128 px) es la octava parte de eso, multiplicada por `joints_ancho` de la pareja
uniform vec4 joints_ancho = vec4(1.6, 1.8, 1.8, 1.6);   // estiramiento a lo ancho de la tira (a lo largo de su eje perpendicular a la frontera) de las filas 0-3: 1 = proporción pintada; 2 = el doble de ancha
uniform float joints_ancho4 = 1.8;         // lo mismo de la fila 4 (hierba→piedra)
uniform float joints_afina = 0.6;          // 0-1: cuánto se acerca el color de las losas (todo) y el de la arena/tierra (parcial) del atlas al de su suelo de origen
uniform float joints_piedra_ref = 0.30;    // luminancia lineal media de las losas del atlas (para conservar su luminancia relativa al teñirlas)
uniform float joints_sigue = 0.4;         // 0 = la tira sigue la frontera lisa de la rejilla; 1 = la frontera ruidosa real del suelo (la misma que corta el degradado)
uniform float joints_linea = 0.44;         // v (0-1 dentro de la fila) donde cae la frontera de los dos suelos
uniform vec3 color_ceniza : source_color = vec3(0.22, 0.20, 0.18);
uniform float fuerza_ceniza = 0.0;     // 6.14: el suelo NO se ennegrece al quemarse (0 = nada; 1 = el antiguo suelo de ceniza)
uniform vec3 color_escarcha : source_color = vec3(0.84, 0.94, 0.98);
// 21/10 (Juego/Pipeline, V4 de PLAN_EOW_VISUAL + B2): ESTADO DEL SUELO, una casilla por píxel, de UNA sola fuente:
//   estado_juego  = Mundo3D.textura_estados() = Terreno3D.estados (OFICIAL): R quemada · G mojada · B helada · A segada (cada canal con su intensidad)
// (Lo pisado de la hierba no es del suelo: lo lee solo el shader de la hierba, de `_tex_pisado`.) `estado_eow` = 0 devuelve el aspecto de antes de V4
// (bordes de casilla, quemado sin pintar, mojado y hielo sin reflejo) con la misma textura.
// Sin casillas: el canal filtrado (bilineal) sube de 0 a 1 en una casilla; en vez de cortarlo en 0,5 (el borde de la casilla) se le suma un ruido de
// `estado_ruido` y se corta ahí con un filo de `estado_filo` de ancho: el contorno sale irregular y pintado, no un cuadrado.
uniform sampler2D estado_juego : hint_default_black, filter_linear, repeat_disable;
uniform float estado_eow = 1.0;
// 6/11 (arte del entorno): ESCOMBRO. No cabía en el RGBA de arriba: va en una segunda imagen (`Mundo3D.textura_estados_extra()`: R escombro · G costra de magma) y se pinta con
// escombro_arriba.png (1024 cenital, repetible) encima del suelo y del quemado, debajo de lo mojado y lo helado. Sin textura (`escombro_fuerza` = 0) no pinta nada.
uniform sampler2D estado_extra : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D t_escombro : source_color, filter_linear_mipmap, repeat_enable;
uniform float escombro_fuerza = 0.0;
uniform float escombro_escala = 1.0;      // repeticiones de la textura por cada tam_tex de mundo
uniform vec3 costra_tinte = vec3(0.42, 0.36, 0.34);   // la costra de magma es la misma grava pero oscura y rojiza (la roca pequeña sí es la de magma)
// 7/12 (MS-205): BABA del tarro (canal A de `estado_extra` = la casilla pegajosa). Lámina verde amarillenta y brillante, con grumos más espesos, que deja ver el suelo debajo.
uniform float baba_fuerza = 1.0;
uniform vec3 baba_tinte = vec3(0.78, 0.95, 0.42);         // el suelo de debajo, teñido (se sigue leyendo su dibujo)
uniform vec3 color_baba : source_color = vec3(0.62, 0.80, 0.16);
uniform float baba_cubre = 0.24;                          // cuánto color propio pone la baba encima (los grumos, más)
uniform float rug_baba = 0.10;
uniform float espec_baba = 0.75;
uniform float estado_ruido = 0.6;        // cuánto desplaza el ruido el contorno (en unidades del canal: 0,5 ≈ media casilla)
uniform float estado_filo = 0.06;        // ancho del filo del contorno (en unidades del canal)
// Quemado: albedo × carbón, un borde chamuscado hacia fuera y manchas de ceniza gris encima. Fuera de la hierba se pinta un poco menos.
uniform float fuerza_quemado = 1.0;
uniform vec3 carbon_mult = vec3(0.10, 0.09, 0.085);        // el albedo se multiplica por esto en lo quemado
uniform vec3 chamusco_mult = vec3(0.50, 0.38, 0.27);      // y por esto en el filo, antes del carbón
uniform vec3 color_ceniza_gris : source_color = vec3(0.50, 0.49, 0.47);
uniform float ceniza_gris = 0.3;                          // cuánto cubren las manchas de ceniza gris (0 = nada)
uniform float quemado_sin_hierba = 0.75;                  // fuerza del quemado sobre tierra, camino o piedra (1 = igual que en la hierba)
// Mojado: oscuro y azulado, con el filo un poco más oscuro, y brillante: baja la rugosidad y sube SPECULAR para que refleje la sonda de la sala.
uniform vec3 tinte_mojado = vec3(0.62, 0.66, 0.78);       // el mismo tinte del 2D
uniform float filo_mojado = 0.14;                         // lo que se oscurece el borde del charco
uniform float rug_mojado = 0.18;
uniform float espec_mojado = 0.6;
// Helado: escarcha clara con un borde azulado de fresnel (más azul y más brillo donde el suelo se ve de refilón) y rugosidad baja.
uniform vec3 color_fresnel_hielo : source_color = vec3(0.45, 0.72, 1.0);
uniform float fresnel_hielo = 1.1;
uniform float fresnel_exp = 2.0;
uniform float rug_hielo = 0.12;
uniform float espec_hielo = 0.7;
uniform float celda = 2.3;
uniform float lado = 40.0;
uniform float tam_tex = 4.6;
uniform float ruido = 0.45;
uniform float dureza = 0.16;
uniform float variacion = 0.07;
uniform float brillo = 1.0;
// albedos (22/10, `Albedos3D`, PLAN_EOW_VISUAL §1.2): por familia (x = K, y = VALOR): c' = (media + (c - media) * K) * VALOR, con la media de la propia textura
// (mip alto). (1, 1) = como antes. Los pone `Albedos3D.aplicar_suelo` según el export `albedos_eow` de la maqueta.
uniform vec2 alb_hierba = vec2(1.0);
uniform vec2 alb_camino = vec2(1.0);
uniform vec2 alb_tierra = vec2(1.0);
uniform vec2 alb_piedra = vec2(1.0);
uniform float alb_mip = 12.0;
uniform float contraste = 2.5;                                          // rampa de luz: 1 = como el PBR · 4 = cel
global uniform vec4 amb_sombra;     // lo que llega a la sombra (rgb) y contraste base (a): Ambiente3D
// Rugosidad: relieve fino por mapa de normales (ruido generado si no hay textura). Con la rampa de luz, los bultos
// salen como moteado claro/oscuro, que es lo que hace que la arena y la tierra no parezcan una lámina lisa.
uniform sampler2D normal_suelo : hint_normal, filter_linear_mipmap, repeat_enable;
// 12/10 (11.10): suelo mojado por la simulación del agua (AguaSim3D.textura_mojado(): R8, 0-1, un texel por trocito). Filtrada, el borde del
// mojado se difumina. Oscurece y baja la rugosidad igual que el mojado de la casilla; sin simulación no hay textura y no hace nada.
uniform sampler2D mojado_fisico : hint_default_black, filter_linear, repeat_disable;
uniform vec4 mojado_rect = vec4(0.0, 0.0, 1.0, 1.0);   // x0, z0, ancho y alto (u) de la zona que cubre la textura
uniform float mojado_activo = 0.0;
uniform sampler2D ribera_mascara : hint_default_black, filter_linear, repeat_disable;
uniform bool ribera_activa = false;
uniform sampler2D manta_bosque : hint_default_black, filter_linear, repeat_disable;
uniform bool manta_bosque_activa = false;
uniform bool junta_vegetal_suave = false;
uniform bool junta_piedra_suave = false;
uniform bool ruina_integrada = false;
uniform vec2 centro_ruina;
uniform bool acceso_cueva_integrado = false;
uniform bool respetar_especular_luz = false;
uniform float rugosidad = 0.5;            // 0 liso · 1 muy rugoso (tecla B)
uniform float tam_rugosidad = 1.4;        // unidades de mundo por repetición del relieve
uniform float relieve_hierba = 0.0;       // 14/11: relieve de más en la hierba (que por defecto lleva la mitad que el camino); 0 = como siempre
uniform float relieve_junta = 1.0;        // 14/11: relieve que conserva la franja pintada de la junta hierba→otro suelo: 1 = como siempre · 0 = lisa
// 26/11 (Pablo: «baja la normal de la hierba y la arena; la tierra no la toques»): multiplican el relieve SOLO de la hierba (w.r) y de la
// arena del camino (w.g). 1 = como antes · 0 = lisa. La tierra (w.b) y la piedra (w.a) no cambian.
uniform float relieve_hierba_k = 0.5;
uniform float relieve_arena_k = 0.5;
// Relieve PROPIO de la tierra: mapa de normales sacado de su textura (piedras en relieve, musgo y gravilla). Si no hay
// (usa_normal_tierra = 0) la tierra usa el relieve genérico de arriba, como siempre.
uniform sampler2D normal_tierra : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float usa_normal_tierra = 0.0;
// 2/12/2026 (ruinas; Pablo: «las texturas como pintadas, sin profundidad»): relieve PROPIO de la piedra, sacado de sus losas (la junta hundida).
// Con él la piedra se muestrea UNA vez (sin la segunda copia girada que se usa contra la repetición: sobre losas se leía como otro enlosado
// en diagonal pintado encima), a su propio tamaño (`tam_piedra`, u por repetición), y el ruido genérico casi se apaga en ella.
uniform sampler2D normal_piedra : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float usa_normal_piedra = 0.0;
uniform float tam_piedra = 4.6;
uniform float relieve_piedra_k = 1.8;     // cuánto se marca el bisel de las losas (1 = el del mapa de normales)
// 2/12: hierba del terreno (presentacion/hierba_terreno.gd). De serie no cambia nada.
uniform sampler2D normal_hierba : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float usa_normal_hierba = 0.0;
uniform float relieve_hierba_tex = 1.0;   // fuerza del mapa de normales propio de la hierba
uniform float esc_hierba = 1.0;           // repeticiones de la hierba por cada tam_tex de mundo
uniform vec3 tinte_hierba = vec3(1.0);
uniform float macro_hierba = 0.0;         // manchas de tono a gran escala (0 = ninguna)
uniform vec3 macro_oscuro = vec3(0.80, 0.88, 0.82);
uniform vec3 macro_claro = vec3(1.12, 1.08, 0.92);
// 5/12 (revisión de arte en perspectiva, presentacion/arte_bosque.gd). Con estos valores de serie el suelo es el de siempre.
uniform float contraste_hierba = 1.0;     // contraste de las briznas dibujadas hacia la media de la textura (menos = base más tranquila)
uniform float sat_hierba = 1.0;           // saturación de la hierba (0,8 = un 20 % menos)
uniform float macro_escala = 1.0;         // frecuencia de las manchas de tono (menos = zonas más amplias)
uniform sampler2D zonas_hierba : hint_default_black, filter_linear, repeat_disable;   // R junto a los árboles · G al sol · B sendero (por casilla)
uniform float zonas_fuerza = 0.0;
uniform vec3 zona_frio = vec3(0.86, 0.95, 0.93);
uniform vec3 zona_sol = vec3(1.08, 1.05, 0.84);
uniform vec3 zona_sendero = vec3(0.93, 0.90, 0.74);
uniform float sendero_tierra = 0.0;       // cuánta tierra asoma entre la hierba aplastada del sendero
// 7/12 (MS-312, revisión del vídeo, punto 3): humedad junto al río. zonas_hierba.a = cercanía al agua (1 a una casilla, 0 a ~2,5). De serie no cambia nada.
uniform float humedad_rio = 0.0;
uniform vec3 zona_humeda = vec3(1.0);
uniform float humedad_liso = 0.0;          // cuánto se calma el dibujo de las briznas en lo húmedo (0 = nada)
uniform float humedad_valor = 0.10;        // valor (luminancia lineal) hacia el que se calma
// 5/12 (revisión del vídeo, punto 5: «la orilla brilla tanto que parece agua»): 0 = como siempre (brilla todo lo mojado y toda la ribera);
// 1 = el brillo solo en la banda pegada al agua (ribera_mascara ≥ orilla_banda_desde). Lo mojado se sigue oscureciendo igual. No toca el mojado de los hechizos.
uniform float orilla_banda = 0.0;
uniform float orilla_banda_desde = 0.85;
// 2/12: arena del terreno (presentacion/arena_terreno.gd): lo mismo para el suelo de «camino». De serie no cambia nada.
uniform sampler2D normal_arena : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float usa_normal_arena = 0.0;
uniform float relieve_arena_tex = 1.0;
uniform float esc_arena = 1.0;
uniform vec3 tinte_arena = vec3(1.0);
uniform float macro_arena = 0.0;
uniform vec3 macro_arena_oscuro = vec3(0.86, 0.82, 0.76);
uniform vec3 macro_arena_claro = vec3(1.08, 1.06, 1.0);
// 2/12: tierra del terreno (presentacion/tierra_terreno.gd): lo mismo para la tierra. De serie no cambia nada. `tierra_terreno` = 1 marca que
// está puesta (lo leen las herramientas de captura); el relieve usa `normal_tierra`, el mismo hueco que la tierra de antes.
uniform float tierra_terreno = 0.0;
uniform float relieve_tierra_tex = 1.0;
uniform float esc_tierra = 1.0;
uniform vec3 tinte_tierra = vec3(1.0);
uniform float macro_tierra = 0.0;
uniform vec3 macro_tierra_oscuro = vec3(0.80, 0.78, 0.76);
uniform vec3 macro_tierra_claro = vec3(1.12, 1.08, 1.0);
// 17/12 (plan de capacidades F3): embaldosado HEXAGONAL contra la repetición. La textura se muestrea tres veces, cada una desplazada al azar
// según la celda de una rejilla triangular, y se mezcla con pesos que conservan el contraste (potencia 4): la misma textura deja de dibujar la
// cuadrícula de repetición. Sin giros: la hierba y las vetas de la roca mantienen su dirección. Lo enciende Capacidades3D (hex_tiling = 1).
uniform float hex_tiling = 0.0;
uniform float hex_escala = 1.6;            // celdas hexagonales por cada repetición de la textura
vec2 hex_azar(vec2 c) { return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453); }
vec3 hex_muestra(sampler2D t, vec2 p) {
	vec2 sk = mat2(vec2(1.0, -0.57735027), vec2(0.0, 1.15470054)) * (p * hex_escala * 1.7320508);
	vec2 b = floor(sk);
	vec2 f = fract(sk);
	float z = 1.0 - f.x - f.y;
	vec2 v1; vec2 v2; vec2 v3; vec3 w;
	if (z > 0.0) { w = vec3(z, f.y, f.x); v1 = b; v2 = b + vec2(0.0, 1.0); v3 = b + vec2(1.0, 0.0); }
	else { w = vec3(-z, 1.0 - f.y, 1.0 - f.x); v1 = b + vec2(1.0); v2 = b + vec2(1.0, 0.0); v3 = b + vec2(0.0, 1.0); }
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec3 c1 = textureGrad(t, p + hex_azar(v1), dx, dy).rgb;
	vec3 c2 = textureGrad(t, p + hex_azar(v2), dx, dy).rgb;
	vec3 c3 = textureGrad(t, p + hex_azar(v3), dx, dy).rgb;
	w = pow(w, vec3(4.0));
	w /= max(dot(w, vec3(1.0)), 0.0001);
	return c1 * w.x + c2 * w.y + c3 * w.z;
}
vec3 muestra(sampler2D t, vec2 p, float mezcla) {
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 0.73 + vec2(0.37, 0.11);
	if (hex_tiling > 0.5) {
		return hex_muestra(t, p);
	}
	return mix(texture(t, p).rgb, texture(t, q).rgb, mezcla);
}
// albedos: la muestra de cada familia, con su compresión de contraste hacia la media de su textura y su ajuste de valor.
vec3 alb_corr(sampler2D t, vec3 c, vec2 kv) {
	vec3 med = textureLod(t, vec2(0.5), alb_mip).rgb;
	return (med + (c - med) * kv.x) * kv.y;
}
// 2/12: el ruido `campo` no casa de un borde al otro: repetido tal cual dejaba escalones de tono rectos en las manchas (se veían en la tierra lisa).
// Con esto se repite en espejo y no hay salto.
// Se queda medio texel dentro del borde: si no, el filtro mezcla con el borde contrario y deja una raya fina en cada pliegue.
vec2 espejo(vec2 u) {
	vec2 medio = 0.5 / vec2(textureSize(campo, 0));
	return mix(medio, 1.0 - medio, abs(fract(u * 0.5) * 2.0 - 1.0));
}
// 2/12 (hierba del terreno, presentacion/hierba_terreno.gd): la hierba con su propia escala, un tinte y manchas de tono a gran escala. Con los valores
// de serie (esc 1, tinte 1, macro 0) es la muestra de siempre.
vec3 mh(vec2 p, float mezcla) {
	vec3 ch = alb_corr(t_hierba, muestra(t_hierba, p * esc_hierba, mezcla), alb_hierba) * tinte_hierba;
	if (contraste_hierba != 1.0) {
		vec3 med = alb_corr(t_hierba, textureLod(t_hierba, p * esc_hierba, 7.0).rgb, alb_hierba) * tinte_hierba;
		ch = med + (ch - med) * contraste_hierba;
	}
	if (macro_hierba > 0.0) {
		vec2 q = p * tam_tex / (celda * lado) * macro_escala;
		float nm = texture(campo, espejo(q * 2.3 + vec2(0.21, 0.67))).a * 0.6 + texture(campo, espejo(q * 6.1 + vec2(0.58, 0.13))).b * 0.4;
		ch *= mix(vec3(1.0), mix(macro_oscuro, macro_claro, smoothstep(0.3, 0.7, nm)), macro_hierba);
	}
	if (sat_hierba != 1.0) {
		ch = mix(vec3(dot(ch, vec3(0.2126, 0.7152, 0.0722))), ch, sat_hierba);
	}
	return ch;
}
// 2/12 (arena del terreno): como `mh`, con otras manchas (otro desfase del ruido) para que no coincidan con las de la hierba.
vec3 mc(vec2 p, float mezcla) {
	vec3 cc = alb_corr(t_camino, muestra(t_camino, p * esc_arena, mezcla), alb_camino) * tinte_arena;
	if (macro_arena > 0.0) {
		vec2 q = p * tam_tex / (celda * lado);
		float nm = texture(campo, espejo(q * 2.9 + vec2(0.71, 0.33))).a * 0.6 + texture(campo, espejo(q * 7.3 + vec2(0.17, 0.82))).b * 0.4;
		cc *= mix(vec3(1.0), mix(macro_arena_oscuro, macro_arena_claro, smoothstep(0.3, 0.7, nm)), macro_arena);
	}
	return cc;
}
// 2/12 (tierra del terreno): como `mh` y `mc`, con sus propias manchas.
vec3 mt(vec2 p, float mezcla) {
	vec3 ct = alb_corr(t_tierra, muestra(t_tierra, p * esc_tierra, mezcla), alb_tierra) * tinte_tierra;
	if (macro_tierra > 0.0) {
		vec2 q = p * tam_tex / (celda * lado);
		float nm = texture(campo, espejo(q * 2.6 + vec2(0.43, 0.09))).a * 0.6 + texture(campo, espejo(q * 6.7 + vec2(0.91, 0.47))).b * 0.4;
		ct *= mix(vec3(1.0), mix(macro_tierra_oscuro, macro_tierra_claro, smoothstep(0.3, 0.7, nm)), macro_tierra);
	}
	return ct;
}
uniform vec3 tinte_piedra = vec3(1.0);     // 7/12: piedra cálida de Terra Fina (presentacion/tinte_piedra_3d.gd); 1 = la de siempre
vec3 mp(vec2 p, float mezcla) { return alb_corr(t_piedra, muestra(t_piedra, p, mezcla), alb_piedra) * tinte_piedra; }
// Una pareja de materiales. `k` selecciona los canales de `mapa` (+ el que lame, - el lamido): `d` = +1 dentro del que lame, -1 dentro del otro,
// 0 en la frontera. De d y de su gradiente sale la distancia con signo `sd` (u; + = dentro del que lame) a la frontera, igual que el borde de hierba.
// Devuelve el color de la pareja y, en `peso`, cuánto manda esa pareja en este punto (0 lejos de ella).
vec3 pareja(vec3 c_lame, vec3 c_otro, vec4 k, float lame, float rug, vec2 uvm, vec2 fino, out float peso, out float sd_o, out vec3 nrm_o) {
	float eb = 0.5 / lado;
	vec4 m0 = texture(mapa, uvm);
	float d = dot(m0, k);
	vec2 g = vec2(dot(texture(mapa, uvm + vec2(eb, 0.0)), k) - dot(texture(mapa, uvm - vec2(eb, 0.0)), k),
		dot(texture(mapa, uvm + vec2(0.0, eb)), k) - dot(texture(mapa, uvm - vec2(0.0, eb)), k));
	float gl = max(length(g), 0.3);
	float sd = d / gl * celda + (fino.x - 0.5) * 2.0 * rug;
	float wl = smoothstep(-max(lame, 0.08), 0.0, sd);                      // 1 en el que lame; decae hacia el otro en `lame` u
	vec3 col = mix(c_otro, c_lame, wl);
	col *= 1.0 - par_sombra * (1.0 - smoothstep(0.0, 0.5, sd)) * step(0.0, sd);   // el filo del que lame, algo más oscuro
	peso = smoothstep(0.5, 0.85, dot(m0, abs(k)));
	sd_o = sd;
	nrm_o = vec3(g / max(length(g), 0.0001), smoothstep(0.2, 0.5, length(g)));   // joints lámina: hacia el que lame (xy) y cuánto fiarse de ello (z)
	return col;
}
// joints lámina: una muestra del atlas. `dir` = dirección de la frontera (el eje de la tira sale perpendicular a ella), `sabajo` = u de mundo desde la
// frontera hacia el lado de las migas (+), `fila` = 0-4. Devuelve el alfa y en `rgb` el color con el contraste ya bajado (mezcla hacia la media local,
// nivel 3 de mipmap; el PNG no se toca).
// A lo largo de la tira, u = pm.x o pm.z según hacia dónde mire la frontera (y una mezcla suave en las diagonales): proyectar la posición sobre una
// dirección que gira con el suelo (u = pm · tangente) da un u que corre decenas de veces más deprisa de lo debido y estira el atlas en rayas.
// joints lámina: tono de una muestra del atlas hacia el de sus suelos. Las losas (poco saturadas, filas 1, 2 y 4) toman el color MEDIO de la textura
// de piedra del suelo × su luminancia relativa; la arena (filas 0, 1, 3) y la tierra (fila 2) se acercan parcialmente a la del camino / la tierra.
vec3 lamina_tono(float fila, vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.01);
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float losa = (fila == 1.0 || fila == 2.0 || fila == 4.0) ? 1.0 - smoothstep(0.34, 0.5, sat) : 0.0;
	vec3 pie = textureLod(t_piedra, vec2(0.5), 11.0).rgb * alb_piedra.y * clamp(lum / joints_piedra_ref, 0.3, 1.8);   // albedos: × el VALOR de la piedra
	float calido = (1.0 - losa) * smoothstep(0.03, 0.1, c.r - c.g);          // arena / tierra (la hierba tiene g > r)
	vec3 ref = fila == 2.0 ? vec3(0.35, 0.18, 0.10) : vec3(0.62, 0.38, 0.18);   // color medio lineal de la arena / tierra pintada
	vec3 des = fila == 2.0 ? textureLod(t_tierra, vec2(0.5), 11.0).rgb * alb_tierra.y : textureLod(t_camino, vec2(0.5), 11.0).rgb * alb_camino.y;   // albedos: × su VALOR
	vec3 mult = pow(des / ref, vec3(joints_afina));
	return mix(mix(c, c * mult, calido), pie, losa * joints_afina);
}
float lamina_tira(float fila, vec2 dir, float sabajo, vec2 pmxz, out vec3 rgb) {
	float pxu = 1024.0 / joints_escala;                                  // píxeles del atlas por u de mundo (a lo largo de la tira)
	float anch = fila < 0.5 ? joints_ancho.x : (fila < 1.5 ? joints_ancho.y : (fila < 2.5 ? joints_ancho.z : (fila < 3.5 ? joints_ancho.w : joints_ancho4)));
	float pyu = pxu / anch;                                              // y a lo ancho: estirado, la tira es `anch` veces más ancha
	float ypx = joints_linea * 128.0 + sabajo * pyu;
	float vv = (fila * 128.0 + clamp(ypx, 1.0, 127.0)) / 640.0;
	vec2 uva = vec2(pmxz.x / joints_escala, vv);
	vec2 uvb = vec2(pmxz.y / joints_escala + 0.37, vv);
	vec2 dsx = vec2(0.0, dFdx(sabajo) * pyu / 640.0);                    // derivadas explícitas (fuera de ramas): sin costuras de mipmap
	vec2 dsy = vec2(0.0, dFdy(sabajo) * pyu / 640.0);
	vec4 ta = textureGrad(t_joints, uva, vec2(dFdx(pmxz.x) / joints_escala, dsx.y), vec2(dFdy(pmxz.x) / joints_escala, dsy.y));
	vec4 tb = textureGrad(t_joints, uvb, vec2(dFdx(pmxz.y) / joints_escala, dsx.y), vec2(dFdy(pmxz.y) / joints_escala, dsy.y));
	float wa = smoothstep(0.35, 0.65, abs(dir.y));                       // tangente = (-dir.y, dir.x): si es sobre todo horizontal, u = x
	vec4 tx = mix(tb, ta, wa);
	vec3 media = mix(textureLod(t_joints, uvb, 3.0).rgb, textureLod(t_joints, uva, 3.0).rgb, wa);
	float ct = (fila == 1.0 || fila == 2.0 || fila == 4.0) ? joints_contraste : mix(1.0, joints_contraste, 0.35);   // las losas (filas 1, 2, 4) pierden todo el contraste pedido; la arena/tierra y la hierba pintada solo un poco: la media local de esas filas mezcla verde con arena y ensucia
	rgb = lamina_tono(fila, mix(media, tx.rgb, ct));
	return tx.a * step(1.0, ypx) * step(ypx, 127.0);
}// joints: la tira de migas de una pareja. `sd` = distancia con signo de `pareja` (+ dentro del que lame): las migas caen en el lado del otro suelo
// (sd < 0), densas en la frontera y cada vez más raras hasta `ancho` u; el ruido de `amp` u desplaza la frontera antes de cortar, y el grano son dos
// octavas del campo de ruido. `rim` (0-1) = el borde de cada miga, para oscurecerlo un poco.
float migas(float sd, vec4 p, vec2 c, out float rim) {
	float n = texture(campo, c / lado * 3.1 + vec2(0.17, 0.43)).g;
	float s2 = sd + (n - 0.5) * 2.0 * p.y;
	float dens = (1.0 - smoothstep(0.0, p.x, -s2)) * step(s2, 0.0);
	float g = smoothstep(0.2, 0.8, texture(campo, c / lado * p.w).r * 0.6 + texture(campo, c / lado * p.w * 2.6 + vec2(0.3, 0.7)).g * 0.4);
	float m = dens * p.z - g;
	rim = 1.0 - smoothstep(0.0, 0.12, m);
	return smoothstep(0.0, 0.035, m);
}
// joints lámina: distancia con signo (u; + = en el que lame) y dirección de la frontera de una pareja leídas del mapa SIN el ruido de borde: xy = hacia el que lame,
// z = fiabilidad (0 en esquinas y huecos sueltos), w = distancia.
vec4 sd_limpia(vec4 k, vec2 c) {
	float eb = 0.5 / lado;
	vec2 u0 = c / lado;
	float d = dot(texture(mapa, u0), k);
	vec2 g = vec2(dot(texture(mapa, u0 + vec2(eb, 0.0)), k) - dot(texture(mapa, u0 - vec2(eb, 0.0)), k),
		dot(texture(mapa, u0 + vec2(0.0, eb)), k) - dot(texture(mapa, u0 - vec2(0.0, eb)), k));
	float gl = length(g);
	return vec4(g / max(gl, 0.0001), smoothstep(0.2, 0.5, gl), d / max(gl, 0.3) * celda);
}
// joints lámina: cobertura de la tira de migas de una pareja (`fila` del atlas) y su color. Mezcla la procedural (`migas`) con el atlas según `joints_lamina`
// (`sd_limpia`: la distancia y la dirección de la frontera SIN el ruido de borde de `uvm` ni el desflecado fino de `pareja`, que varían tan deprisa que estiran el atlas en rayas) y la fiabilidad de la dirección (`nrm.z`: en esquinas y huecos sueltos cae a la procedural sola).
float joint_migas(float fila, vec4 p, float sdp, vec4 k, vec3 nrm, vec2 c, vec2 pmxz, vec3 base, vec3 tinte, out vec3 colo) {
	float rim;
	float mp = migas(sdp, p, c, rim);
	colo = base * tinte * (1.0 - 0.14 * rim);
	float L = joints_lamina * nrm.z;
	if (L > 0.0) {
		vec3 rgb;
		vec4 sl = sd_limpia(k, c);
		float a = lamina_tira(fila, sl.xy, -(mix(sl.w, sdp, joints_sigue) + (texture(campo, c / lado).a - 0.5) * 0.9 * (1.0 - joints_sigue)), pmxz, rgb);
		L = joints_lamina * sl.z;
		colo = mix(colo, rgb * tinte, L);
		mp = mix(mp, a, L);
	}
	return mp;
}
void fragment() {
	vec3 pm = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 pm_real = pm.xz;
	pm.xz += UV2;     // V3: el labio de BordePiedras3D «dobla» la textura de la tapa por la pared (sin rayas); la malla del bloque no trae UV2 y vale 0
	// 30/11 (v2): las mallas de OrillaNatural3D (playa y labio) van con COLOR NEGRO: el TIPO de casilla y el ruido se leen en el punto doblado (UV2, para que sigan la tierra de al lado), pero la
	// TEXTURA se proyecta con la posición REAL del mundo (misma densidad y continua con el suelo vecino: sin tiras ni peine). El resto de mallas (COLOR blanco o de color) no cambian.
	vec2 pm_tex = mix(pm.xz, pm_real, step(COLOR.r + COLOR.g + COLOR.b, 0.01));
	vec2 c = pm.xz / celda;
	vec4 r = texture(campo, c / lado);
	vec2 uvm = (c + (r.rg - 0.5) * 2.0 * ruido) / lado;
	vec4 w0 = texture(mapa, uvm);
	if (mezcla_hierba > 0.0) {
		// 14/11 (Pablo: «la junta… un fade que se entremezcle con la tierra»): el mapa es de un tipo por casilla, filtrado, así que la hierba pasa a
		// lo vecino en un degradado liso. Aquí la frontera de la hierba se empuja con ruido FINO solo cerca de ella: salen matas de hierba sobre la
		// tierra y calvas de tierra en la hierba, entremezcladas, en vez de la mancha borrosa.
		float nf = texture(campo, c / lado * 47.0).b * 0.6 + texture(campo, c / lado * 121.0 + vec2(0.13, 0.57)).g * 0.4;
		float cerca_h = clamp(w0.r * (1.0 - w0.r) * 4.0, 0.0, 1.0);          // 1 en la frontera, 0 dentro de la hierba o fuera de ella
		w0.r = clamp(w0.r + (nf - 0.5) * mezcla_hierba * cerca_h, 0.0, 1.0);
	}
	vec4 w = smoothstep(vec4(0.5 - dureza), vec4(0.5 + dureza), w0);
	float s = w.r + w.g + w.b + w.a;
	if (s < 0.05) {
		w = w0;
		s = w.r + w.g + w.b + w.a;
	}
	w /= max(s, 0.0001);
	float apaga = 1.0 - smoothstep(0.05, 0.4, texture(mapa_fuera, uvm).r);
	float junta_vegetal = 0.0;
	if (junta_vegetal_suave) {
		// La mezcla filtrada de los materiales da una transición más ancha que el umbral de cada casilla.
		float seco = w0.g + w0.b;
		junta_vegetal = smoothstep(0.01, 0.17, w0.r) * smoothstep(0.01, 0.17, seco);
		junta_vegetal *= apaga * (1.0 - smoothstep(0.04, 0.20, w0.a));
			w = mix(w, w0 / max(dot(w0, vec4(1.0)), 0.0001), junta_vegetal);
	}
	float junta_piedra = 0.0;
	if (junta_piedra_suave) {
		// Solo el contorno de la piedra mezcla con el terreno vecino; el dibujo de las juntas interiores se conserva.
		junta_piedra = smoothstep(0.01, 0.18, w0.a) * smoothstep(0.01, 0.18, w0.r + w0.g + w0.b) * apaga;
		w = mix(w, w0 / max(dot(w0, vec4(1.0)), 0.0001), junta_piedra);
	}
	vec2 t = pm_tex / tam_tex;
	float m = smoothstep(0.3, 0.7, r.b);
	// 26/12: hierba, arena y tierra se calculan UNA vez por píxel. La tierra se pedía hasta once veces, con unas seis lecturas de textura cada una (1 ms de GPU en el Bosque 01).
	// Los `#define` hacen que toda llamada de aquí abajo, también las que añaden los acabados al sustituir texto, use el valor ya calculado: siempre se piden con (t, m).
	vec3 k_mh = mh(t, m);
	vec3 k_mc = mc(t, m);
	vec3 k_mt = mt(t, m);
#define mh(p_, mezcla_) k_mh
#define mc(p_, mezcla_) k_mc
#define mt(p_, mezcla_) k_mt
	vec2 tp = usa_normal_piedra > 0.5 ? pm_tex / tam_piedra : t;
	vec3 losa = mp(tp, usa_normal_piedra > 0.5 ? 0.0 : m);
	if (ruina_integrada && junta_piedra > 0.0) {
		// El sedimento ocupa primero los tonos hundidos de la losa y deja visibles las caras claras.
		float cerca_ruina = 1.0 - smoothstep(4.0, 8.0, distance(pm.xz, centro_ruina));
		float relieve_losa = dot(losa, vec3(0.2126, 0.7152, 0.0722));
		float grano = (texture(campo, c / lado * 7.0).g - 0.5) * 0.14;
		float asoma = smoothstep(0.34, 0.67, w.a + (relieve_losa - 0.35) * 0.70 + grano);
		float piedra = mix(w.a, asoma, junta_piedra * cerca_ruina * 0.94);
		w.rgb *= (1.0 - piedra) / max(1.0 - w.a, 0.0001);
		w.a = piedra;
	}
	vec3 col = mh(t, m) * w.r + mc(t, m) * w.g
		+ mt(t, m) * w.b + losa * w.a;
	if (junta_vegetal > 0.0) {
		// Un tono intermedio menos saturado en el centro, sin deslavar el interior de la hierba o de la tierra.
		float medio = 1.0 - abs(2.0 * w.r - 1.0);
		float valor = dot(col, vec3(0.2126, 0.7152, 0.0722));
		col = mix(col, vec3(valor * 1.04, valor, valor * 0.83), junta_vegetal * medio * 0.33);
	}
	if (manta_bosque_activa) {
		float copa = texture(manta_bosque, c / lado).r;
		copa *= 0.68 + 0.32 * smoothstep(0.25, 0.72, r.a);
		float suelo_vegetal = clamp(w.r + w.b + w.g * 0.22, 0.0, 1.0);
		vec3 humus = mix(mt(t, m), col * vec3(0.76, 0.75, 0.68), 0.42);
		col = mix(col, humus, copa * suelo_vegetal * 0.82);
	}
	if (zonas_fuerza > 0.0) {
		// 5/12: zonas amplias de tono sobre la hierba (frío junto a los árboles, cálido al sol) y el sendero: hierba aplastada con tierra que asoma.
		vec3 zn = texture(zonas_hierba, c / lado).rgb;
		col = mix(col, col * zona_frio, zn.r * w.r * zonas_fuerza);
		col = mix(col, col * zona_sol, zn.g * w.r * zonas_fuerza);
		col = mix(col, col * zona_sendero, zn.b * w.r * zonas_fuerza);
		float grano_s = texture(campo, espejo(c / lado * 11.0)).g;
		float asoma_s = smoothstep(0.45, 0.75, zn.b * (0.55 + 0.9 * grano_s));
		col = mix(col, mt(t, m), asoma_s * w.r * sendero_tierra * zonas_fuerza);
		if (humedad_rio > 0.0) {
			// Lo húmedo: más oscuro y algo más frío, y las briznas dibujadas más calmadas (hacia su propio valor medio: suelo más liso).
			float hu = texture(zonas_hierba, c / lado).a * (w.r + w.g) * humedad_rio * zonas_fuerza;
			// Calmar = acercar el VALOR de cada píxel a uno de referencia (el de la hierba media), manteniendo su tono: menos claroscuro entre briznas.
			float valor_h = max(dot(col, vec3(0.2126, 0.7152, 0.0722)), 0.0001);
			vec3 calmado = col * (mix(valor_h, humedad_valor, humedad_liso) / valor_h);
			col = mix(col, calmado * zona_humeda, hu);
		}
	}
	float humedad_ribera = 0.0;
	float brillo_ribera = 0.0;
	if (ribera_activa) {
		// Un solo campo da la transición de sedimento y la humedad de contacto.
		float ribera = texture(ribera_mascara, c / lado).r;
		ribera = clamp(ribera + (r.g - 0.5) * 0.35 * smoothstep(0.0, 0.25, ribera), 0.0, 1.0);
		float sedimento = smoothstep(0.04, 0.70, ribera);
		humedad_ribera = smoothstep(0.48, 0.98, ribera);
		brillo_ribera = humedad_ribera * mix(1.0, smoothstep(orilla_banda_desde, 1.0, ribera), orilla_banda);
		vec3 limo = mix(mc(t, m), mt(t, m), 0.52);
		col = mix(col, limo, sedimento * 0.82);
		col *= mix(vec3(1.0), vec3(0.62, 0.68, 0.65), humedad_ribera);
	}
	if (par_fuerza > 0.0) {
		float relieve_piedra = mix(1.0, 0.28, junta_piedra);
		vec3 cg = mc(t, m);
		vec3 cb = mt(t, m);
		vec3 ca = losa;          // 2/12: la misma muestra de piedra de arriba (antes `mp(t, m)`, que era idéntica; con relieve propio era la copia girada «fantasma»)
		vec2 fino = texture(campo, c / lado * 3.7).rg;                           // ruido fino del filo (campo se repite)
		float pw;
		float sdp;
		vec3 nrmj;
		vec3 cmj;
		col = mix(col, pareja(cg, cb, vec4(0.0, 1.0, -1.0, 0.0), par_lame.x, par_ruido.x, uvm, fino, pw, sdp, nrmj), pw * par_fuerza);
		if (joints_fuerza > 0.0 && pw > 0.0) {      // joints camino→tierra: sobre la mezcla de la pareja, las migas del camino
			float mk = joint_migas(0.0, joint_ct, sdp, vec4(0.0, 1.0, -1.0, 0.0), nrmj, c, pm.xz, cg, joint_tinte_ct, cmj) * pw * apaga * joints_fuerza;
			col = mix(col, cmj, mk);
		}
		col = mix(col, pareja(cg, ca, vec4(0.0, 1.0, 0.0, -1.0), par_lame.y, par_ruido.y, uvm, fino, pw, sdp, nrmj), pw * par_fuerza * relieve_piedra);
		if (joints_fuerza > 0.0 && pw > 0.0) {      // camino→piedra
			float mk = joint_migas(1.0, joint_cp, sdp, vec4(0.0, 1.0, 0.0, -1.0), nrmj, c, pm.xz, cg, joint_tinte_cp, cmj) * pw * apaga * joints_fuerza * relieve_piedra;
			col = mix(col, cmj, mk);
		}
		col = mix(col, pareja(cb, ca, vec4(0.0, 0.0, 1.0, -1.0), par_lame.z, par_ruido.z, uvm, fino, pw, sdp, nrmj), pw * par_fuerza * relieve_piedra);
		if (joints_fuerza > 0.0 && pw > 0.0) {      // tierra→piedra
			float mk = joint_migas(2.0, joint_tp, sdp, vec4(0.0, 0.0, 1.0, -1.0), nrmj, c, pm.xz, cb, joint_tinte_tp, cmj) * pw * apaga * joints_fuerza * relieve_piedra;
			col = mix(col, cmj, mk);
		}
	}
	// BORDE DE HIERBA. `mapa` guarda un tipo por casilla y, filtrado, su canal R (hierba) sube de 0 a 1 en una casilla: ahí está la frontera.
	// De él salen la dirección (el gradiente) y la distancia con signo `sb` (u de mundo; + = hacia el otro suelo) a la línea R = 0,5. uvm ya
	// lleva el ruido de borde, así la franja sigue la frontera orgánica del suelo y no la recta de la rejilla.
	float tapa_junta = 0.0;     // 14/11: cuánto de este píxel es la franja pintada de la junta (hojas del borde o lámina): ahí el relieve se quita según `relieve_junta`
	if (borde_fuerza > 0.0) {
		float eb = 0.5 / lado;
		vec2 gb = vec2(texture(mapa, uvm + vec2(eb, 0.0)).r - texture(mapa, uvm - vec2(eb, 0.0)).r,
			texture(mapa, uvm + vec2(0.0, eb)).r - texture(mapa, uvm - vec2(0.0, eb)).r);
		float gl = length(gb);                                                // ~1 por casilla en una frontera recta; 0 lejos de ella
		if (gl > 0.2) {
			float sb = (0.5 - texture(mapa, uvm).r) / gl * celda;
			vec2 nb = -gb / gl;                                               // hacia el otro suelo
			float suaviza_borde = 0.0;
			if (junta_vegetal_suave || junta_piedra_suave) {
				vec4 vecino = texture(mapa, uvm + nb * (0.75 / lado));
				float seco = junta_vegetal_suave ? vecino.g + vecino.b : 0.0;
				float piedra = junta_piedra_suave ? vecino.a : 0.0;
				suaviza_borde = smoothstep(0.15, 0.64, seco + piedra) * apaga;
			}
			float fb = smoothstep(0.2, 0.5, gl);                              // en esquinas y huecos sueltos el gradiente es poco fiable: se apaga
			// La hierba pegada a la frontera, más oscura (solo en su lado).
			float oscuro = (1.0 - smoothstep(0.0, 1.2 * borde_ancho, -sb)) * step(sb, 0.0);
			col *= mix(1.0, borde_oscuro, oscuro * w.r * fb * borde_fuerza * (1.0 - suaviza_borde));
			// La hierba invade la tierra: matas sueltas (manchas de ruido) en la tierra junto a la frontera, cada vez más raras.
			if (invade_hierba > 0.0 || joints_fuerza > 0.0) {
				float mata = smoothstep(0.58, 0.66, texture(campo, c / lado * 5.3).b + (texture(campo, c / lado * 9.1).g - 0.5) * 0.35);
				float cerca = (1.0 - smoothstep(0.1, 1.5 * borde_ancho + 0.6, sb)) * step(0.0, sb);
				col = mix(col, mh(t, m) * borde_tinte, mata * cerca * w.b * fb * invade_hierba * borde_fuerza * mix(1.0, 0.22, suaviza_borde));
				// joints (hierba→camino, hierba→piedra): matas sueltas sobre el camino y entre las losas, con su propio alcance.
				if (joints_fuerza > 0.0) {
					float cj = (1.0 - smoothstep(0.1, max(dot(w.gba, joint_matas_ancho), 0.11), sb)) * step(0.0, sb);
					float fj = (w.g * joint_matas.x + w.a * joint_matas.z) * apaga;
					col = mix(col, mh(t, m) * borde_tinte * 0.96, mata * cj * fj * fb * joints_fuerza * borde_fuerza * (1.0 - joints_lamina));
				}
			}
			float cubre = 0.0;     // cuánto de este píxel lo cubre la lámina: las hojas de hierba_borde no la tapan donde hay lámina
			if (joints_lamina > 0.0 && joints_fuerza > 0.0) {      // joints lámina: hierba→camino (fila 3) y hierba→piedra (fila 4) del atlas: la hierba densa en el lado de arriba, las matas sueltas sobre el vecino
				vec4 ot = texture(mapa, uvm + nb * (0.75 / lado));          // qué hay al otro lado de la frontera: camino (G) o piedra (A); tierra no tiene fila
				vec3 rgbl;
				float al = lamina_tira(ot.a > ot.g ? 4.0 : 3.0, nb, sb + (texture(campo, c / lado).a - 0.5) * 0.5, pm.xz, rgbl);
				cubre = al * clamp(ot.g + ot.a, 0.0, 1.0) * apaga * fb * joints_fuerza * joints_lamina * (1.0 - suaviza_borde);
				col = mix(col, rgbl * mix(vec3(1.0), borde_tinte, 0.5), cubre);       // el tinte de las hojas, a medias: la hierba del atlas ya es del tono bueno
			}
			// La franja: v = 0 en su lado de hierba (65 % del alto) y v = 1 en el lado deshilachado (35 %), que cae sobre el otro suelo.
			float vb = (sb + 0.65 * borde_ancho) / borde_ancho;
			if (vb > 0.0 && vb < 1.0) {
				float ub = dot(pm.xz, vec2(-nb.y, nb.x)) / (borde_ancho * 5.15);   // 5,15 = 885 / 172, para no estirar las hojas
				vec4 hb = texture(t_borde, vec2(ub, vb));
				if (borde_extiende > 0.0) {
					// 14/11 (Pablo: «sospecho que estás estirando la textura en vez de extenderla»): `ub` proyecta sobre la tangente de la frontera, que gira
					// píxel a píxel en curvas y esquinas: ahí la coordenada se dispara y las hojas salen en abanico (rayas). Como la lámina de joints, se
					// extiende en coordenadas de MUNDO: una muestra a lo largo de X y otra a lo largo de Z, mezcladas según hacia dónde corre la frontera.
					float esc_b = borde_ancho * 5.15;
					vec4 hx = texture(t_borde, vec2(pm.x / esc_b, vb));
					vec4 hz = texture(t_borde, vec2(pm.z / esc_b + 0.37, vb));
					float corre_x = smoothstep(0.25, 0.75, nb.y * nb.y);           // frontera tendida a lo largo de X (su normal mira en Z)
					hb = mix(hb, mix(hz, hx, corre_x), borde_extiende);
				}
				if (borde_fundido > 0.0) {
					// 14/11 (Pablo: «debería tener la textura como un fade y entremezclarse con la tierra»): la franja se desvanece hacia el otro suelo
					// con el corte roto por ruido (quedan calvas de tierra entre las hojas) y entra suave por el lado de la hierba, sin canto duro.
					// Ruido de grano fino (~1 m y ~0,4 m): con el de grano grueso la franja solo se difuminaba, no se entremezclaba.
					float rb = texture(campo, c / lado * 55.0).b * 0.55 + texture(campo, c / lado * 140.0 + vec2(0.31, 0.67)).g * 0.45;
					float hacia_fuera = smoothstep(0.15, 1.0, vb);                                     // 0 en la hierba, 1 en el filo
					float queda = smoothstep(0.35, 0.65, (1.0 - hacia_fuera) * 1.15 + (rb - 0.5) * 1.6);
					float desde_hierba = smoothstep(0.0, 0.25, vb);
					hb.a *= mix(1.0, queda * mix(0.5, 1.0, desde_hierba), borde_fundido);
				}
				col = mix(col, hb.rgb * borde_tinte, hb.a * fb * borde_fuerza * (1.0 - 0.85 * cubre) * (1.0 - suaviza_borde));
				tapa_junta = max(tapa_junta, hb.a * fb * borde_fuerza * (1.0 - suaviza_borde));
			}
			tapa_junta = max(tapa_junta, cubre);

		}
	}
	float humedad_cueva = 0.0;
	if (acceso_cueva_integrado) {
		vec2 acceso = (pm.xz - centro_ruina) / vec2(5.2, 2.9);
		humedad_cueva = 1.0 - smoothstep(0.10, 1.0, length(acceso));
		vec3 roca_fria = mix(col * vec3(0.65, 0.75, 0.82), losa * vec3(0.59, 0.73, 0.77), 0.48);
		col = mix(col, roca_fria, humedad_cueva * 0.88);
	}
	// Estado por celda (ESTADOS_SUELO.md §4). uvm ya lleva el ruido de borde: la ceniza y el charco quedan orgánicos.
	vec4 e = texture(estado_juego, uvm);
	float q;
	float mo;
	float he;
	float espec = 0.0;
	float rug = 1.0;
	if (estado_eow > 0.5) {
		// V4. El estado oficial por canal (R quemada · G mojada · B helada) y el contorno cortado por ruido, no por casilla.
		vec3 est = e.rgb;
		// 26/12: el ruido corre el contorno como mucho `llega`; por debajo de eso el estado es 0 exacto y no hace falta leerlo (casi todo el suelo casi siempre).
		float llega = 0.5 - estado_filo - 0.5 * estado_ruido;
		float nq = est.r > llega ? texture(campo, c / lado * 2.3).r * 0.55 + texture(campo, c / lado * 5.7 + vec2(0.37, 0.11)).g * 0.45 : 0.0;
		float nm = est.g > llega ? texture(campo, c / lado * 2.9 + vec2(0.52, 0.23)).g * 0.55 + texture(campo, c / lado * 6.3 + vec2(0.11, 0.71)).r * 0.45 : 0.0;
		float nh = est.b > llega ? texture(campo, c / lado * 3.3 + vec2(0.81, 0.47)).r * 0.55 + texture(campo, c / lado * 7.1 + vec2(0.29, 0.93)).g * 0.45 : 0.0;
		// QUEMADO: carbón con manchas de ceniza gris y un filo chamuscado hacia fuera.
		float fq = est.r + (nq - 0.5) * estado_ruido;
		q = smoothstep(0.5 - estado_filo, 0.5 + estado_filo, fq) * mix(quemado_sin_hierba, 1.0, w.r) * fuerza_quemado;
		float dentro = smoothstep(0.5 + estado_filo, 0.5 + estado_filo + 0.22, fq);   // 0 en el filo, 1 dentro
		float mancha = q > 0.0 ? smoothstep(0.46, 0.64, texture(campo, c / lado * 9.0).b * 0.5 + texture(campo, c / lado * 15.0 + vec2(0.2, 0.6)).g * 0.5) : 0.0;
		vec3 negro = col * carbon_mult;
		vec3 gris = color_ceniza_gris * (0.8 + 0.4 * r.a);
		vec3 quemado = mix(col * chamusco_mult, mix(negro, gris, mancha * ceniza_gris), dentro);
		col = mix(col, quemado, q);
		// ESCOMBRO (segunda imagen de estado): grava encima del suelo, con el contorno cortado por ruido como los demás estados.
		if (escombro_fuerza > 0.0) {
			vec2 ex = texture(estado_extra, uvm).rg;
			float ne = ex.r > llega ? texture(campo, c / lado * 3.7 + vec2(0.63, 0.17)).g * 0.55 + texture(campo, c / lado * 8.3 + vec2(0.41, 0.77)).r * 0.45 : 0.0;
			float fe = ex.r + (ne - 0.5) * estado_ruido;
			float es = smoothstep(0.5 - estado_filo, 0.5 + estado_filo, fe) * escombro_fuerza;
			vec3 grava = es > 0.0 ? texture(t_escombro, t * escombro_escala).rgb : vec3(0.0);
			grava *= mix(vec3(1.0), costra_tinte, clamp(ex.g * 2.0, 0.0, 1.0));
			col = mix(col, grava, es);
		}
		// MOJADO: oscuro y azulado; el filo del charco algo más oscuro.
		float fm = est.g + (nm - 0.5) * estado_ruido;
		mo = smoothstep(0.5 - estado_filo, 0.5 + estado_filo, fm);
		float filo_m = mo * (1.0 - smoothstep(0.5 + estado_filo, 0.5 + estado_filo + 0.2, fm));
		float mo_brillo = mo;     // 5/12: lo que BRILLA de lo mojado (el estado del suelo, entero; el agua física de la orilla, ver `orilla_banda`)
		if (mojado_activo > 0.5) {
			vec2 uvf = (pm.xz - mojado_rect.xy) / mojado_rect.zw;
			if (uvf.x > 0.0 && uvf.y > 0.0 && uvf.x < 1.0 && uvf.y < 1.0) {
				float mo_f = smoothstep(0.05, 0.6, texture(mojado_fisico, uvf).r);   // 11.10: el suelo que moja el agua física
				mo = max(mo, mo_f);
				float junto_agua = smoothstep(orilla_banda_desde, 1.0, texture(ribera_mascara, c / lado).r);
				mo_brillo = max(mo_brillo, mo_f * mix(1.0, junto_agua, orilla_banda));
			}
		}
		col = mix(col, col * tinte_mojado, mo);
		col *= 1.0 - filo_mojado * filo_m;
		// BABA (7/12, MS-205): canal A de la segunda imagen, con el contorno roto por ruido como los demás; el filo, algo más claro (el borde viscoso de la lámina).
		float ba = 0.0;
		float ba_e = baba_fuerza > 0.0 ? texture(estado_extra, uvm).a : 0.0;
		if (baba_fuerza > 0.0 && ba_e > llega) {
			float ba_n = texture(campo, c / lado * 3.1 + vec2(0.27, 0.83)).r * 0.55 + texture(campo, c / lado * 7.7 + vec2(0.69, 0.05)).g * 0.45;
			float ba_f = ba_e + (ba_n - 0.5) * estado_ruido;
			ba = smoothstep(0.5 - estado_filo, 0.5 + estado_filo, ba_f) * baba_fuerza;
			float grumo = smoothstep(0.42, 0.72, texture(campo, c / lado * 13.0 + vec2(0.13, 0.58)).b);
			float filo_b = ba * (1.0 - smoothstep(0.5 + estado_filo, 0.5 + estado_filo + 0.16, ba_f));
			vec3 baba = mix(col * baba_tinte, color_baba, baba_cubre * (0.6 + 0.6 * grumo));
			baba += color_baba * 0.25 * filo_b;
			col = mix(col, baba, ba);
		}
		// HELADO: escarcha por encima de todo, con el azul de fresnel en lo que se ve de refilón.
		float fh = est.b + (nh - 0.5) * estado_ruido;
		he = smoothstep(0.5 - estado_filo, 0.5 + estado_filo, fh);
		col = mix(col, mix(col * vec3(0.8, 0.95, 1.05), color_escarcha * (0.9 + 0.2 * r.a), 0.7), he);
		float refilon = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), fresnel_exp);
		col += color_fresnel_hielo * refilon * fresnel_hielo * he;
		rug = mix(mix(1.0, rug_mojado, mo_brillo), rug_hielo, he);
		espec = max(mo_brillo * espec_mojado, he * espec_hielo);
		rug = min(rug, mix(1.0, rug_baba, ba * (1.0 - he)));          // la baba brilla (bajo la escarcha, no)
		espec = max(espec, ba * (1.0 - he) * espec_baba);
	} else {
		q = smoothstep(0.5 - dureza, 0.5 + dureza, e.r) * w.r;               // quemado: solo donde hay hierba
		col = mix(col, color_ceniza * (0.8 + 0.4 * r.a), q * fuerza_ceniza);
		mo = smoothstep(0.35, 0.65, e.g);                                    // mojado: el tinte del 2D (0,62 0,66 0,78)
		if (mojado_activo > 0.5) {
			vec2 uvf = (pm.xz - mojado_rect.xy) / mojado_rect.zw;
			if (uvf.x > 0.0 && uvf.y > 0.0 && uvf.x < 1.0 && uvf.y < 1.0) {
				mo = max(mo, smoothstep(0.05, 0.6, texture(mojado_fisico, uvf).r));   // 11.10: el suelo que moja el agua física
			}
		}
		col = mix(col, col * vec3(0.62, 0.66, 0.78), mo);
		he = smoothstep(0.4, 0.6, e.b);                                      // helado: escarcha por encima de todo
		col = mix(col, mix(col * vec3(0.8, 0.95, 1.05), color_escarcha * (0.9 + 0.2 * r.a), 0.7), he);
		rug = mix(1.0, 0.35, mo);
	}
	// 6/11 (2.ª pasada, «más contraste»): bajo cada corro de hierba el suelo tira a verde oscuro y en las calvas a tierra clara (textura `corros`: R corro, G calva;
	// la escribe la maqueta desde el campo de matas y `Hierba3D.es_calva`). Solo en hierba y suelo llano (w.r), no en camino, tierra ni piedra.
	vec2 cr = texture(corros, c / lado).rg;
	col = mix(col, col * tinte_corro, cr.r * fuerza_corro * w.r);
	col = mix(col, col * tinte_calva, cr.g * fuerza_corro * w.r);
	ALBEDO = col * brillo * (1.0 + (r.a - 0.5) * 2.0 * variacion);
	ROUGHNESS = min(rug, mix(1.0, 0.62, max(brillo_ribera, humedad_cueva * 0.65)));
	SPECULAR = max(espec, brillo_ribera * 0.22);
	// Relieve: dos escalas del mismo mapa (gruesa y fina) para que no se vea la repetición; la escarcha lo alisa,
	// la hierba lo suaviza (sus briznas ya dan textura) y la piedra lo marca más.
	vec2 tr = pm_tex / tam_rugosidad;
	vec3 n1 = texture(normal_suelo, tr).rgb * 2.0 - 1.0;
	vec3 n2 = texture(normal_suelo, tr * 3.1 + vec2(0.5, 0.25)).rgb * 2.0 - 1.0;
	vec3 nr = normalize(vec3(n1.xy * 0.65 + n2.xy * 0.35, 1.0));
	if (usa_normal_tierra > 0.5) {
		// Mismas dos muestras que el color (la segunda girada y a otra escala): la normal gira con ella.
		mat2 giro = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
		vec2 tt = t * esc_tierra;
		vec2 g1 = texture(normal_tierra, tt).xy * 2.0 - 1.0;
		vec2 g2 = transpose(giro) * (texture(normal_tierra, giro * tt * 0.73 + vec2(0.37, 0.11)).xy * 2.0 - 1.0);
		vec2 gt = mix(g1, g2, m) * relieve_tierra_tex;
		nr = normalize(vec3(mix(nr.xy, gt + nr.xy * 0.3, w.b), 1.0));
	}
	if (usa_normal_hierba > 0.5) {
		// 2/12: el relieve propio de la hierba del terreno, con las mismas dos muestras que su color.
		mat2 giro_h = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
		vec2 th = t * esc_hierba;
		vec2 h1 = texture(normal_hierba, th).xy * 2.0 - 1.0;
		vec2 h2 = transpose(giro_h) * (texture(normal_hierba, giro_h * th * 0.73 + vec2(0.37, 0.11)).xy * 2.0 - 1.0);
		nr = normalize(vec3(mix(nr.xy, mix(h1, h2, m) * relieve_hierba_tex + nr.xy * 0.3, w.r), 1.0));
	}
	if (usa_normal_arena > 0.5) {
		// 2/12: el relieve propio de la arena del terreno, igual que el de la hierba.
		mat2 giro_a = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
		vec2 ta = t * esc_arena;
		vec2 a1 = texture(normal_arena, ta).xy * 2.0 - 1.0;
		vec2 a2 = transpose(giro_a) * (texture(normal_arena, giro_a * ta * 0.73 + vec2(0.37, 0.11)).xy * 2.0 - 1.0);
		nr = normalize(vec3(mix(nr.xy, mix(a1, a2, m) * relieve_arena_tex + nr.xy * 0.3, w.g), 1.0));
	}
	if (usa_normal_piedra > 0.5) {
		vec2 gp = texture(normal_piedra, tp).xy * 2.0 - 1.0;
		nr = normalize(vec3(mix(nr.xy, gp * relieve_piedra_k + nr.xy * 0.12, w.a), 1.0));
	}
	// 14/11: `relieve_hierba` suma relieve SOLO en la hierba (w.r); 0 en todos los niveles salvo los que lo pidan (Monte Sumicio).
	float fuerza = rugosidad * (0.5 + 0.5 * (w.g + w.b) + 0.8 * w.a + relieve_hierba * w.r) * (1.0 - he);
	fuerza *= mix(1.0, relieve_junta, tapa_junta);     // la franja pintada de la junta ya trae su dibujo: el ruido de la normal la ensucia
	fuerza *= 1.0 - (1.0 - relieve_hierba_k) * w.r - (1.0 - relieve_arena_k) * w.g;    // 26/11: menos relieve en hierba y arena (tierra igual)
	NORMAL_MAP = nr * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = fuerza * 2.2;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		// Rampa suave en vez de coseno: tapa clara, sombra fría. ATTENUATION lleva la sombra proyectada.
		float luz = smoothstep(0.0, 1.0, clamp(dot(NORMAL, LIGHT) * contraste, 0.0, 1.0)) * ATTENUATION;
		DIFFUSE_LIGHT += mix(amb_sombra.rgb, vec3(1.0), luz) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
	// La luz portátil conserva el relieve sin convertir la humedad en un reflejo blanco.
	vec3 h = normalize(VIEW + LIGHT);
	float especular_luz = respetar_especular_luz && !LIGHT_IS_DIRECTIONAL ? SPECULAR_AMOUNT : 1.0;
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), 40.0) * (1.0 - ROUGHNESS) * LIGHT_COLOR * ATTENUATION * especular_luz;
}
"""

## Agua estilizada (docs/IMPLEMENTAR_TECNICAS.md Paso 2): claro en la orilla y hondo en el centro por la
## DISTANCIA A LA ORILLA de cada celda (no hay lecho bajo el agua: el depth buffer daría una profundidad
## constante), espuma rota junto a tierra, ondas con dos normales que se cruzan y hielo cuando B (helado) sube.
const CODIGO_AGUA: String = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D orilla : filter_linear, repeat_disable;                       // distancia a tierra / 4 (en casillas)
uniform sampler2D campo : filter_linear, repeat_enable;                         // el mismo ruido del suelo
uniform sampler2D estado : hint_default_black, filter_linear, repeat_disable;   // B = helado
uniform sampler2D normal_agua : filter_linear_mipmap, repeat_enable;
uniform sampler2D t_agua : source_color, filter_linear_mipmap, repeat_enable;   // water_arriba.png
uniform vec3 color_somero : source_color = vec3(0.52, 0.84, 0.86);
uniform vec3 color_hondo : source_color = vec3(0.16, 0.44, 0.66);
uniform vec3 color_espuma : source_color = vec3(0.96, 0.99, 1.0);
uniform vec3 color_hielo : source_color = vec3(0.82, 0.93, 0.97);
uniform float celda = 2.3;
uniform float lado = 40.0;
uniform float tam_tex = 4.6;
uniform float ruido = 0.45;
uniform float fuerza_normal = 0.5;      // 6.16: más ondas (antes 0,35)
uniform float ancho_espuma = 0.16;
uniform float brillo = 1.0;
uniform float contraste = 1.5;
global uniform vec4 amb_sombra;     // lo que llega a la sombra (rgb) y contraste base (a): Ambiente3D
// 13/10 · AGUA ESTILIZADA (el aspecto de paddy-exe/Godot-3D-Stylized-Water, MIT, rehecho sin profundidad de escena):
// facetas planas que se inclinan con las olas (low-poly), dos tonos en bandas por la distancia a la orilla, línea de espuma
// nítida junto a tierra y manchas de espuma de dos ruidos que corren en sentidos opuestos. 0 = el agua pintada de antes.
uniform float estilizada : hint_range(0.0, 1.0) = 1.0;
uniform float faceta = 0.75;                // lado de los triángulos de agua (u)
uniform float altura_ola = 0.32;            // cuánto se inclinan
uniform vec3 color_somero_est : source_color = vec3(0.44, 0.80, 0.91);
uniform vec3 color_hondo_est : source_color = vec3(0.20, 0.52, 0.80);
uniform float bandas = 3.0;                 // escalones entre somero y hondo
uniform float espuma_manchas = 0.5;         // umbral de las manchas (más alto = menos manchas)
uniform float contraste_faceta = 0.2;       // cuánto se oscurecen las facetas que no miran a la luz (low-poly)
uniform float transicion_orilla = 0.4;      // 10/10: casillas que tarda la espuma de la orilla en fundirse con el agua (antes un corte seco)

float ola_est(vec2 p, float t) {
	return sin(p.x * 1.9 + t * 1.1) * 0.5 + sin(p.y * 2.3 - t * 0.9) * 0.35 + sin((p.x + p.y) * 1.3 + t * 0.7) * 0.25;
}

// Normal plana del triángulo de la rejilla en el que cae `p`: la altura de la ola en sus tres esquinas. La rejilla va girada
// y sesgada (triángulos casi equiláteros) para que no se lean cuadros alineados con las casillas.
const mat2 GIRO_FACETA = mat2(vec2(0.90, 0.43), vec2(-0.43, 0.90));
const mat2 SESGO_FACETA = mat2(vec2(1.0, 0.0), vec2(-0.577, 1.155));
vec3 normal_faceta(vec2 p, float t) {
	vec2 g = SESGO_FACETA * (GIRO_FACETA * p) / faceta;
	vec2 b = floor(g);
	vec2 f = fract(g);
	vec2 a1 = f.x > f.y ? b + vec2(1.0, 0.0) : b + vec2(1.0, 1.0);
	vec2 a2 = f.x > f.y ? b + vec2(1.0, 1.0) : b + vec2(0.0, 1.0);
	vec3 v0 = vec3(b.x, ola_est(b * faceta, t) * altura_ola / faceta, b.y);
	vec3 v1 = vec3(a1.x, ola_est(a1 * faceta, t) * altura_ola / faceta, a1.y);
	vec3 v2 = vec3(a2.x, ola_est(a2 * faceta, t) * altura_ola / faceta, a2.y);
	vec3 n = normalize(cross(v2 - v0, v1 - v0));
	return n.y < 0.0 ? -n : n;
}

void fragment() {
	vec3 pm = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 c = pm.xz / celda;
	vec4 r = texture(campo, c / lado);
	vec2 uvm = (c + (r.rg - 0.5) * 2.0 * ruido) / lado;      // misma deformación que el suelo
	float dist = max(texture(orilla, uvm).r * 4.0 - 0.5, 0.0);   // casillas desde el borde de la tierra
	vec2 uv = pm.xz / tam_tex;
	// Dos muestras de la normal con rumbos y velocidades distintas: rompe la repetición.
	vec2 na = texture(normal_agua, uv + TIME * vec2(0.034, 0.019)).rg * 2.0 - 1.0;
	vec2 nb = texture(normal_agua, uv * 1.7 - TIME * vec2(0.022, 0.028)).rg * 2.0 - 1.0;
	vec2 n = (na + nb) * fuerza_normal;
	float hielo = smoothstep(0.4, 0.6, texture(estado, uvm).b);
	n *= 1.0 - hielo;                                         // el hielo está quieto
	// Claro en la orilla, hondo en el centro.
	vec3 col = mix(color_somero, color_hondo, 1.0 - exp(-dist * 0.9));
	// La pintura actual como detalle, desplazada por la onda para que "ondee".
	col *= mix(vec3(1.0), texture(t_agua, uv + n * 0.08).rgb, 0.45);
	// Espuma: banda junto a la orilla, rota por el ruido y por la onda, que avanza y retrocede.
	float borde = dist + (r.b - 0.5) * 0.15 + n.x * 0.1 + sin(TIME * 0.8 + r.g * 6.28) * 0.03;
	float espuma = 1.0 - smoothstep(0.0, ancho_espuma, borde);
	espuma *= 0.55 + 0.45 * step(0.4, fract((uv.x + uv.y) * 2.5 + TIME * 0.3 + r.r));   // a trozos
	col = mix(col, color_espuma, espuma * 0.9 * (1.0 - hielo));
	// Hielo: pálido, con la textura del agua casi apagada.
	col = mix(col, color_hielo * (0.9 + 0.2 * r.a), hielo);
	vec3 nm = vec3(n.x, 1.0, n.y);
	if (estilizada > 0.5) {
		nm = normalize(mix(normal_faceta(pm.xz, TIME), vec3(0.0, 1.0, 0.0), hielo));
		float hondo = 1.0 - exp(-dist * 0.9);
		hondo = floor(hondo * bandas + 0.5) / bandas;                     // dos tonos (y un intermedio) en bandas
		vec3 ce = mix(color_somero_est, color_hondo_est, hondo);
		// Sombreado propio de cada faceta (como el low-poly del GIF): la que mira a la luz, clara; la que no, oscura.
		float lf = clamp(dot(nm, normalize(vec3(0.45, 1.0, 0.3))), 0.0, 1.0);
		ce *= 1.0 - contraste_faceta + contraste_faceta * 1.3 * smoothstep(0.7, 1.0, lf);
		float s1 = texture(campo, uv * 0.35 + TIME * vec2(0.012, 0.007)).r;
		float s2 = texture(campo, uv * 0.5 - TIME * vec2(0.008, 0.011) + 0.37).g;
		float suma = s1 + s2 - 1.0;
		float manchas = step(espuma_manchas, suma) + step(0.22, suma) * (1.0 - step(0.3, suma)) * 0.12;
		float borde_e = dist + (r.b - 0.5) * 0.15 + sin(TIME * 0.8 + r.g * 6.28) * 0.03;
		float linea = 1.0 - smoothstep(0.0, transicion_orilla, borde_e);    // espuma que se funde con el agua (antes step: corte seco)
		linea *= linea;                                                     // cae rápido al principio y se alarga al final
		ce = mix(ce, color_espuma, clamp(max(linea, manchas * 0.85), 0.0, 1.0) * (1.0 - hielo));
		col = mix(ce, color_hielo * (0.9 + 0.2 * r.a), hielo);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 4.0);
	col = mix(col, vec3(0.88, 0.94, 1.0), fres * 0.25 * (1.0 - hielo));
	ALBEDO = col * brillo;
	ROUGHNESS = mix(0.18, 0.6, hielo);
	SPECULAR = 0.5;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float luz = smoothstep(0.0, 1.0, clamp(dot(NORMAL, LIGHT) * contraste, 0.0, 1.0)) * ATTENUATION;
		DIFFUSE_LIGHT += mix(amb_sombra.rgb, vec3(1.0), luz) * LIGHT_COLOR / PI;
	} else {
		DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
	}
	// Brillo del sol sobre las ondas (Blinn-Phong: al definir light() se pierde el especular del PBR).
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), mix(24.0, 90.0, 1.0 - ROUGHNESS)) * 0.5 * LIGHT_COLOR * ATTENUATION;
}
"""
