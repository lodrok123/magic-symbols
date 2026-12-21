class_name LimoVisual3D
extends Node3D
## Lesmas elementales. El cuerpo y la cola comparten una piel animada.

signal salto_terminado
signal dividido(hijos: Array)
signal crecio(tamano: float)

const TAMANO_PEQUENO: float = 0.6
const TAMANO_NORMAL: float = 1.0
const TAMANO_GRANDE: float = 1.6                 ## un limo que recibe OTRA VEZ su elemento absorbe y crece (pequeño → normal → grande)
const T_CRECER: float = 0.7

const ALTO: float = 0.6                          ## alto total en reposo (u)
const ANCHO: float = 1.0
const PROFUNDO: float = 0.9
const ESCALA_CUERPO: Vector3 = Vector3(1.04, 0.69, 0.94)   ## sobre una esfera de radio 0,5: 1,0 × 0,72 × 0,9 con la base recortada (≈0,6 de alto)
const PLANO_BASE: float = -0.34                  ## y local (esfera de radio 0,5) donde se aplasta la base
const CASILLA: float = 2.3
const ALTO_SALTO: float = 0.9
const T_PREPARA: float = 0.18
const T_AIRE: float = 0.5
const T_CAE: float = 0.24
const T_DIVIDE: float = 0.32
## Cara: tamaño de los ojos (multiplica 0,10 × 0,15 u) y altura sobre la esfera (y local, radio 0,5). Pablo la quiere más grande y alta que en el concepto.
const ESCALA_OJOS: float = 0.98
const ALTO_CARA: float = 0.315
const SEPARACION_OJOS: float = 0.122
const ALTO_BOCA: float = 0.223
const N_BURBUJAS: int = 5
const TINTE_CUERPO := 0.96
const RIM_FUERZA: float = 0.95                   ## 0..1: cuánto se tiñe el contorno (fresnel) del tono claro del elemento al teñirse
const RIM_EMISION: float = 0.6                  ## brillo propio del contorno teñido
const INTERIOR_OSCURO: float = 0.35              ## 0..1: cuánto se oscurece y satura el interior hacia la base
const SOMBRA_TOON: float = 0.4                   ## 0..1: profundidad de la sombra suave del cuerpo teñido
## Color del contorno por elemento (franja clara del mismo tono); el resto, el color de su runa aclarado.
const RIMS: Dictionary = {"fuego": Color(1.0, 0.46, 0.12), "agua": Color(0.36, 0.82, 1.0), "tierra": Color(0.80, 0.46, 0.18), "hielo": Color(0.50, 0.68, 1.0), "rayo": Color(1.0, 0.72, 0.16), "viento": Color(0.55, 0.92, 0.90)}
const RIM_NEUTRO: Color = Color(0.97, 0.98, 1.0)
const TINTE_CUERPO_MUERTE: float = 0.95          ## ídem tras `tenir_muerte` (el carbón o el hielo sí tiñen el cuerpo entero)
const PUNTA_ANILLOS: int = 44                    ## anillos del tubo de la punta (a lo largo)
const PUNTA_LADOS: int = 22
const PUNTA_GROSOR: float = 0.118
const PUNTA_RAIZ: Vector3 = Vector3(0.19, 0.33, -0.21)
const PUNTA_DIR: Vector3 = Vector3(-0.99, 0.0, 0.1)
## Tono vivo del cuerpo por elemento (más saturado que el color de la runa): lo que de verdad se ve en la gelatina.
const CENTROS: Dictionary = {
	"sonido": Color(1.0,0.77,0.91,0.8), "naturaleza": Color(1.0,0.95,0.69,0.95),   ## crema del centro de la gelatina por elemento (el centro claro de la lámina, nunca rosado)
	"fuego": Color(1.0, 0.82, 0.52, 0.85), "agua": Color(0.80, 0.93, 1.0, 0.7), "tierra": Color(0.80, 0.40, 0.14, 0.45),
	"hielo": Color(0.86, 0.93, 1.0, 0.7), "rayo": Color(1.0, 0.93, 0.66, 0.85), "viento": Color(0.88, 1.0, 0.98, 0.7),
}
const TONOS_CUERPO: Dictionary = {
	"sonido": Color("ec439e"), "naturaleza": Color("7aba17"),
	"fuego": Color("ef3911"), "agua": PALETA_AGUA.SOMERO, "tierra": Color("9b6036"),
	"hielo": Color("709fff"), "rayo": Color("ffb311"), "viento": Color("19c697"),
}
# ---- VFX vivo alrededor del limo teñido (quinta pasada). Neutro: nada. Pequeños, baratos y blandos; se apagan al congelar. ----
const VFX_ACTIVO: bool = true
const VFX_CANTIDAD: float = 1.0                  ## × la cantidad de partículas de cada emisor (0 = sin VFX; 0,5 = la mitad)
const VFX_TAMANO: float = 1.0                    ## × el tamaño de las partículas (el limo grande ya las trae × su tamaño)
const VFX_VELOCIDAD: float = 1.0                 ## × la velocidad y la vida (más = más rápido)
const VFX_CENTRO: Vector3 = Vector3(0.0, 0.22, 0.0)         ## desde dónde nacen (sobre el cuerpo, en el nodo Escala)
const VFX_FORMA_EMISION: Vector3 = Vector3(0.6, 0.34, 0.5)  ## semiejes de la superficie desde la que nacen (la piel del cuerpo)
const VFX_TOLERANCIA_CONGELADO: float = 0.35     ## por encima de este `congelado` se apaga todo
## Un emisor: n partículas, vida (s), forma (0 disco blando, 1 lengua, 2 gota, 3 chispa, 4 granito, 5 cristal, 6 arco de rayo), tam (min, max u),
## vel (min, max u/s), dir, spread (°), grav, colores = [[desplazamiento, Color], …] (el alfa es la opacidad en esa edad), esc = [inicio, medio, fin]
## del tamaño relativo, atras (true = se pinta detrás del cuerpo: solo asoma por la silueta y no tapa la cara), expl (explosividad: 0 continuo, 1 todo a la vez), giro (° máx. de rotación al nacer), emision: «piel» o «dentro».
const VFX: Dictionary = {
	"sonido": [
		{"n": 6, "vida": 2.4, "forma": 7, "tam": Vector2(0.13, 0.13), "vel": Vector2.ZERO, "dir": Vector3.UP, "spread": 18.0, "grav": Vector3.ZERO, "giro": 17.0, "expl": 0.0, "esc": Vector3.ONE,
			"colores": [[0.0,Color(1,0.2,0.55,0)], [0.17,Color(0.91,0.035,0.51,1)], [0.76,Color(0.87,0.05,0.51,1)], [1.0,Color(1,0.45,0.7,0)]]},
	],
	"naturaleza": [
		{"n": 7, "vida": 2.2, "forma": 8, "tam": Vector2(0.06,0.11), "vel": Vector2(0.05,0.17), "dir": Vector3.UP, "spread": 42.0, "grav": Vector3(0,-0.05,0), "giro": 65.0, "expl": 0.0, "esc": Vector3(0.6,1.0,0.65),
			"colores": [[0.0,Color(0.35,0.61,0.08,0)], [0.22,Color(0.4,0.65,0.04,1)], [0.76,Color(0.54,0.72,0.05,0.95)], [1.0,Color(0.95,0.82,0.12,0)]]},
	],
	"fuego": [
		{"n": 16, "vida": 0.85, "forma": 1, "tam": Vector2(0.24, 0.42), "vel": Vector2(0.15, 0.42), "dir": Vector3(0, 1, 0), "spread": 50.0, "grav": Vector3(0, 0.55, 0), "giro": 12.0, "expl": 0.0, "atras": true, "esc": Vector3(0.55, 1.0, 0.25),
			"colores": [[0.0, Color(1.0, 0.58, 0.24, 0.0)], [0.12, Color(1.0, 0.46, 0.12, 0.92)], [0.6, Color(0.92, 0.22, 0.05, 0.75)], [1.0, Color(0.50, 0.05, 0.03, 0.0)]]},
		{"n": 8, "vida": 1.3, "forma": 0, "tam": Vector2(0.03, 0.055), "vel": Vector2(0.25, 0.6), "dir": Vector3(0, 1, 0), "spread": 70.0, "grav": Vector3(0, 0.15, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(1.0, 1.0, 0.4),
			"colores": [[0.0, Color(1.0, 0.7, 0.35, 0.0)], [0.15, Color(1.0, 0.48, 0.14, 1.0)], [1.0, Color(0.9, 0.18, 0.05, 0.0)]]},
	],
	"agua": [
		{"n": 9, "vida": 1.0, "forma": 2, "tam": Vector2(0.06, 0.1), "vel": Vector2(0.35, 0.7), "dir": Vector3(0, 1, 0), "spread": 60.0, "grav": Vector3(0, -2.0, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(0.6, 1.0, 0.8),
			"colores": [[0.0, Color(0.66, 0.95, 0.92, 0.0)], [0.1, Color(0.34, 0.74, 0.72, 0.95)], [0.8, Color(0.20, 0.60, 0.90, 0.8)], [1.0, Color(0.12, 0.46, 0.50, 0.0)]]},
		{"n": 6, "vida": 1.8, "forma": 0, "atras": true, "tam": Vector2(0.16, 0.26), "vel": Vector2(0.05, 0.15), "dir": Vector3(0, 1, 0), "spread": 90.0, "grav": Vector3(0, 0.08, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(0.7, 1.0, 1.2),
			"colores": [[0.0, Color(0.70, 0.92, 1.0, 0.0)], [0.35, Color(0.62, 0.88, 1.0, 0.22)], [1.0, Color(0.62, 0.88, 1.0, 0.0)]]},
	],
	"tierra": [
		{"n": 6, "vida": 0.9, "forma": 4, "tam": Vector2(0.04, 0.07), "vel": Vector2(0.15, 0.4), "dir": Vector3(0, 1, 0), "spread": 80.0, "grav": Vector3(0, -2.4, 0), "giro": 180.0, "expl": 0.0, "esc": Vector3(1.0, 1.0, 0.8),
			"colores": [[0.0, Color(0.62, 0.45, 0.26, 0.0)], [0.1, Color(0.55, 0.38, 0.20, 1.0)], [0.85, Color(0.45, 0.31, 0.17, 0.9)], [1.0, Color(0.40, 0.28, 0.16, 0.0)]]},
		{"n": 6, "vida": 1.8, "forma": 0, "atras": true, "tam": Vector2(0.2, 0.32), "vel": Vector2(0.03, 0.1), "dir": Vector3(0, 1, 0), "spread": 100.0, "grav": Vector3(0, 0.05, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(0.7, 1.0, 1.2),
			"colores": [[0.0, Color(0.50, 0.34, 0.20, 0.0)], [0.3, Color(0.50, 0.34, 0.20, 0.3)], [1.0, Color(0.42, 0.30, 0.20, 0.0)]]},
	],
	"hielo": [
		{"n": 8, "vida": 1.6, "forma": 5, "tam": Vector2(0.05, 0.09), "vel": Vector2(0.05, 0.2), "dir": Vector3(0, 1, 0), "spread": 180.0, "grav": Vector3(0, -0.18, 0), "giro": 180.0, "expl": 0.0, "esc": Vector3(0.6, 1.0, 0.7),
			"colores": [[0.0, Color(0.90, 0.97, 1.0, 0.0)], [0.15, Color(0.82, 0.94, 1.0, 0.95)], [0.8, Color(0.62, 0.80, 1.0, 0.7)], [1.0, Color(0.55, 0.75, 1.0, 0.0)]]},
		{"n": 6, "vida": 2.0, "forma": 0, "atras": true, "tam": Vector2(0.22, 0.34), "vel": Vector2(0.02, 0.08), "dir": Vector3(0, -1, 0), "spread": 90.0, "grav": Vector3(0, -0.1, 0), "giro": 0.0, "expl": 0.0, "esc": Vector3(0.8, 1.0, 1.2),
			"colores": [[0.0, Color(0.80, 0.92, 1.0, 0.0)], [0.35, Color(0.78, 0.90, 1.0, 0.2)], [1.0, Color(0.70, 0.85, 1.0, 0.0)]]},
	],
	"rayo": [
		{"n": 8, "vida": 0.35, "forma": 3, "tam": Vector2(0.14, 0.26), "vel": Vector2(0.15, 0.4), "dir": Vector3(0, 1, 0), "spread": 180.0, "grav": Vector3(0, 0, 0), "giro": 180.0, "expl": 0.0, "esc": Vector3(1.0, 1.0, 0.4),
			"colores": [[0.0, Color(1.0, 0.95, 0.70, 0.0)], [0.1, Color(1.0, 0.88, 0.42, 1.0)], [1.0, Color(1.0, 0.72, 0.18, 0.0)]]},
		{"n": 3, "vida": 0.5, "forma": 6, "tam": Vector2(0.22, 0.34), "vel": Vector2(0.0, 0.0), "dir": Vector3(0, 1, 0), "spread": 0.0, "grav": Vector3(0, 0, 0), "giro": 180.0, "expl": 0.0, "esc": Vector3(1.0, 1.0, 1.0),
			"colores": [[0.0, Color(1.0, 0.85, 0.30, 0.0)], [0.05, Color(1.0, 0.88, 0.40, 1.0)], [0.3, Color(1.0, 0.80, 0.25, 0.8)], [0.55, Color(1.0, 0.70, 0.20, 0.0)], [1.0, Color(1.0, 0.70, 0.20, 0.0)]]},
	],
}
## Cintas de aire del viento (mallas propias, sin partículas): radio (u), ancho (u), arco (°), velocidad de giro (°/s), inclinación (°), altura (u).
const VFX_CINTAS: Array = [
	{"radio": 0.62, "ancho": 0.07, "arco": 230.0, "vel": 85.0, "incl": 12.0, "alto": 0.28},
	{"radio": 0.66, "ancho": 0.19, "arco": 330.0, "vel": 38.0, "incl": 4.0, "alto": 0.12},   # el anillo translúcido que rodea el cuerpo
	{"radio": 0.70, "ancho": 0.06, "arco": 150.0, "vel": 65.0, "incl": 22.0, "alto": 0.38},
]
const VFX_COLOR_CINTA: Color = Color(0.09, 0.71, 0.67, 0.95)

const CODIGO_VFX: String = """
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
uniform int forma = 0;
varying vec4 vcol;
void vertex() {
	vcol = COLOR;
	float ang = INSTANCE_CUSTOM.x;
	mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	mv = mv * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	float c = cos(ang);
	float s = sin(ang);
	VERTEX.xy = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy;
	if (forma == 7) {
		// El arco se orienta hacia la cámara y escala con cada lesma.
		float i = float(INSTANCE_ID);
		float angulo = 0.09+0.59*i+0.065*sin(TIME*2.0+i);
		float escala = length(MODEL_MATRIX[0].xyz)/0.13;
		mv[3].xy += escala*vec2(0.622*cos(angulo),0.47*sin(angulo)+0.04*sin(TIME*3.1+i));
	}
	MODELVIEW_MATRIX = mv;
	MODELVIEW_NORMAL_MATRIX = mat3(mv);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = vec2(p.x, -p.y);                               // q.y hacia arriba
	float a = 0.0;
	vec3 col = vcol.rgb;
	if (forma == 0) {
		a = smoothstep(1.0, 0.15, length(p));
	} else if (forma == 1) {                                // lengua: gota de pico arriba, blanda
		float t = (q.y + 1.0) * 0.5;
		float xq = q.x + 0.22 * sin(t * 7.0 + float(1)) * t;       // la lengua ondula
		float hw = t < 0.32 ? 0.66 * sqrt(max(1.0 - pow((0.32 - t) / 0.32, 2.0), 0.0)) : 0.66 * pow(max(1.0 - (t - 0.32) / 0.68, 0.0), 1.35);   // base redonda, punta que se afila
		a = (1.0-smoothstep(hw*0.05,max(hw,0.001),abs(xq))) * step(0.001, t) * (1.0 - smoothstep(0.94, 1.0, t));
		col = mix(col, vec3(1.0, 0.86, 0.66), 0.4 * smoothstep(0.5, 0.0, length(vec2(q.x * 1.8, q.y + 0.6))));   // núcleo claro y pequeño, abajo
	} else if (forma == 2) {                                // gota: redonda abajo, pico arriba
		float t = (q.y + 1.0) * 0.5;
		float hw = t < 0.38 ? 0.62 * sqrt(max(1.0 - pow((0.38 - t) / 0.38, 2.0), 0.0)) : 0.62 * (1.0 - (t - 0.38) / 0.62);
		a = (1.0-smoothstep(0.48*hw, max(hw,0.001), abs(q.x))) * smoothstep(0.0,0.03,t) * (1.0-smoothstep(0.95,1.0,t));
		col += vec3(0.25) * smoothstep(0.3, 0.0, length(q - vec2(-0.2, 0.0)));     // brillo de la gota
	} else if (forma == 3) {                                // chispa: raya fina
		float hw = 0.1 * (1.0 - abs(q.y));
		a = smoothstep(hw, hw * 0.3, abs(q.x)) * (1.0 - smoothstep(0.7, 1.0, abs(q.y)));
	} else if (forma == 4) {                                // Mineral irregular de dos caras.
		float corte = max(abs(p.x)*0.85+abs(p.y)*0.45,abs(p.y));
		a = 1.0-smoothstep(0.66,0.80,corte);
		col *= (0.32+0.52*step(q.x*0.52,q.y));
	} else if (forma == 5) {                                // cristalito: rombo estrecho blando
		a = smoothstep(1.0, 0.4, abs(p.x) * 1.7 + abs(p.y) * 0.75);
	} else if (forma == 7) {
		// Corchea doble dibujada con dos óvalos, plicas y una barra inclinada.
		vec2 z = q;
		z.y -= 0.26*q.x;
		float cabeza = length(vec2((abs(z.x+0.12)-0.44)*0.82,z.y+0.53));
		float palo = max(abs(abs(z.x-0.09)-0.44)-0.063,abs(z.y-0.02)-0.57);
		float barra = max(abs(z.x-0.09)-0.505,abs(z.y-0.53)-0.103);
		a = 1.0-smoothstep(-0.02,0.044,min(cabeza-0.217,min(palo,barra)));
		col *= 0.84+0.38*q.y;
	} else if (forma == 8) {
		float forma_hoja = abs(q.x+q.y*0.17)+0.56*q.y*q.y;
		a = 1.0-smoothstep(0.42,0.49,forma_hoja);
		col *= 0.62+0.44*step(0.0,q.x+0.17*q.y);
	} else {                                                // arco de rayo: zigzag corto
		float x = p.x * 3.0;
		float zz = (abs(fract(x * 0.5 + 0.25) - 0.5) * 2.0 - 0.5) * 0.7;
		float d = abs(p.y - zz * (1.0 - abs(p.x) * 0.5));
		a = smoothstep(0.2, 0.0, d) * (1.0 - smoothstep(0.75, 1.0, abs(p.x)));
		col = mix(col, vec3(1.0, 0.97, 0.85), 0.55 * smoothstep(0.08, 0.0, d));
	}
	ALBEDO = col;
	ALPHA = a * vcol.a;
}
"""
const CODIGO_CINTA: String = """
shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled;
uniform vec4 color : source_color = vec4(0.74, 0.95, 0.92, 0.6);
void fragment() {
	float a = sin(UV.x * 3.14159265);
	float hilo = 1.0-smoothstep(0.012,0.063,abs(UV.y-0.42-0.16*sin(UV.x*8.0+TIME*2.0)));
	a = a * a * smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.65, 1.0, UV.y));
	ALBEDO = mix(color.rgb,vec3(0.72,1.0,0.94),hilo);
	ALPHA = color.a * a * (0.68 + 0.22 * sin(TIME * 2.0 + UV.x * 6.0) + 0.1*hilo);
}
"""

const T_FORMA: float = 0.45                      ## s que tarda la silueta en pasar a la de un elemento (y en volver al neutro)
const FORMA_NEUTRA: Dictionary = {
	"lobulos": 0.10,      # amplitud de los 3-4 lóbulos suaves de la base
	"punta": 0.42,        # largo de la punta posterior (u locales)
	"curl": 0.24,         # cuánto se riza hacia arriba la punta
	"llama": 0.0,         # fuego: lenguas en el borde de arriba
	"ola": 0.0,           # agua: cresta que rompe hacia delante y borde que gotea
	"bajo": 0.0,          # + achaparrado y ancho, − más alto y ligero
	"roca": 0.0,          # tierra: terrones en la base y punta roma
	"faceta": 0.0,        # hielo: facetas y punta de carámbano
	"zig": 0.0,           # rayo: bordes quebrados y punta en zigzag
	"onda": 0.0, "hoja": 0.0,
	"remolino": 0.0,      # viento: cuerpo retorcido y punta en espiral
}
## Diferencias respecto a FORMA_NEUTRA por elemento (lo que no se nombra se queda como el neutro).
const FORMAS: Dictionary = {
	"fuego": {"lobulos": 0.05, "punta": 0.55, "curl": 0.08, "llama": 1.0, "bajo": -0.04},
	"agua": {"lobulos": 0.05, "punta": 0.50, "curl": 0.36, "ola": 1.0, "bajo": 0.12},
	"tierra": {"lobulos": 0.04, "punta": 0.40, "curl": 0.20, "roca": 1.0, "bajo": 0.16},
	"hielo": {"lobulos": 0.03, "punta": 0.52, "curl": 0.0, "faceta": 1.0},
	"rayo": {"lobulos": 0.04, "punta": 0.50, "curl": 0.0, "zig": 1.0},
	"sonido": {"lobulos": 0.08, "punta": 0.45, "curl": 0.31, "onda": 1.0},
	"naturaleza": {"lobulos": 0.12, "punta": 0.46, "curl": 0.50, "hoja": 1.0, "bajo": 0.035},
	"viento": {"lobulos": 0.06, "punta": 0.50, "curl": 0.50, "remolino": 1.0, "bajo": -0.02},
}
const COLORES_LESMA := {"sonido": Color(0.98, 0.26, 0.66), "naturaleza": Color(0.35, 0.62, 0.22)}
const PATRONES: Dictionary = {"sonido": 7, "naturaleza": 8, "": 0, "fuego": 1, "agua": 2, "tierra": 3, "hielo": 4, "rayo": 5, "viento": 6, "tiempo": 0}
const PALETA_AGUA = preload("res://presentacion/vfx/toy/agua_paleta.gd")   ## la paleta del agua del mundo (turquesa)

const CODIGO_GELATINA: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform vec4 color_elemento : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform vec4 tono_cuerpo : source_color = vec4(0.0);   // si alfa > 0, es el tono vivo del cuerpo (más saturado que el de la runa); si no, color_elemento
uniform float carga = 0.0;        // 0 blanco lechoso ... 1 teñido del elemento
uniform float aplastar = 0.0;     // 0..1: temblor de gelatina (golpe)
uniform float congelado = 0.0;    // 0 gelatina ... 1 cubo de hielo
uniform float intensidad = 0.0;   // 0..1: el limo GRANDE tiñe más fuerte
uniform bool es_punta = false;
uniform float tinte_cuerpo = 0.96;
uniform float absorcion = 0.0;
uniform float apagada = 0.0;
// Cada lesma enlaza solo las texturas de su elemento.
uniform sampler2D mapa_piel : filter_linear_mipmap, repeat_enable;
uniform sampler2D mapa_flujo : filter_linear_mipmap, repeat_enable;
uniform sampler2D rampa_calor : source_color, filter_linear, repeat_disable;
uniform vec3 agua_profunda : source_color;
uniform vec3 agua_clara : source_color;
uniform vec3 agua_red : source_color;
uniform float plano = -0.34;
uniform vec4 rim_color : source_color = vec4(0.97, 0.98, 1.0, 1.0);   // color del contorno: blanco nacarado en neutro, tono claro del elemento al teñirse
uniform float rim_fuerza = 0.85;    // cuánto se tiñe el contorno de rim_color
uniform float rim_emision = 0.45;   // cuánto brilla el contorno
uniform float interior = 0.35;      // cuánto se oscurece el interior hacia la base (dispersión)
uniform float sombra_toon = 0.4;    // profundidad de la sombra suave (tono oscuro del elemento)
// Silueta paramétrica (se mezcla por elemento desde GDScript; ver FORMA_NEUTRA)
uniform float fo_lobulos = 0.1;
uniform float fo_punta = 0.3;
uniform float fo_curl = 0.22;
uniform float fo_llama = 0.0;
uniform float fo_ola = 0.0;
uniform float fo_bajo = 0.0;
uniform float fo_roca = 0.0;
uniform float fo_faceta = 0.0;
uniform float fo_zig = 0.0;
uniform float fo_remolino = 0.0;
uniform float fo_onda = 0.0;
uniform float fo_hoja = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);   // tarea H: color del destello de un golpe (el del elemento aclarado)
uniform float flash_fuerza = 0.0;                                      // 0..1: cuánto se tiñe y brilla; baja sola a 0 en T_FLASH
varying vec3 pos_c;
varying vec3 pos_l;
varying vec3 nobj;
uniform vec4 centro_color : source_color = vec4(0.0);   // crema del centro por elemento (alfa 0 = blanco lechoso)
float poli(vec3 n) {                 // radio de un poliedro de 13 pares de caras (cristal) en la dirección n
	vec3 a = abs(n);
	float m = max(max(a.x, a.y), a.z) / 0.43;
	m = max(m, 0.7071 * (a.x + a.y) / 0.45);
	m = max(m, 0.7071 * abs(n.x - n.y) / 0.45);
	m = max(m, 0.7071 * (a.x + a.z) / 0.45);
	m = max(m, 0.7071 * abs(n.x - n.z) / 0.45);
	m = max(m, 0.7071 * (a.y + a.z) / 0.45);
	m = max(m, 0.7071 * abs(n.y - n.z) / 0.45);
	m = max(m, 0.5774 * (a.x + a.y + a.z) / 0.47);
	m = max(m, 0.5774 * abs(n.x + n.y - n.z) / 0.47);
	m = max(m, 0.5774 * abs(n.x - n.y + n.z) / 0.47);
	m = max(m, 0.5774 * abs(-n.x + n.y + n.z) / 0.47);
	return 1.0 / m;
}
void vertex() {
	vec3 v = VERTEX;
	vec3 a = abs(v);
	float m = max(max(a.x, a.y), a.z);
	vec3 cubo = v / max(m, 0.0001) * 0.5;
	vec3 ncubo = vec3(0.0, 0.0, sign(v.z));
	if (a.x >= a.y && a.x >= a.z) { ncubo = vec3(sign(v.x), 0.0, 0.0); }
	else if (a.y >= a.z) { ncubo = vec3(0.0, sign(v.y), 0.0); }
	// gelatina: base aplastada, algo más ancha y con un ruido muy suave para que no sea perfecta
	float f = 1.0 - smoothstep(-0.31,0.06,v.y);
	float r = sin(v.x * 9.0 + 1.3) * sin(v.z * 8.0 + 0.4) * 0.03 + sin(v.x * 3.0 - v.z * 4.0) * 0.02;
	vec3 g = v;
	vec3 n0 = normalize(v);
	float ang = atan(v.z, v.x+0.000001);
	float alto = smoothstep(plano, 0.5, v.y);                     // 0 en la base, 1 arriba
	float libre = 1.0 - smoothstep(-0.18, 0.74, n0.z) * smoothstep(-0.21, 0.19, v.y);   // 0 en la cara (ojos y boca van pegados ahí), 1 en el resto
	// achaparrado (+) o más ligero (-)
	g.y = plano + (g.y - plano) * (1.0 - fo_bajo);
	g.xz *= 1.0 + fo_bajo * 0.18;
	// viento: el cuerpo se retuerce en remolino
	g.xz *= 1.0 + f*(fo_onda*0.058*sin(6.0*ang-TIME*4.5) + fo_hoja*0.045*cos(9.0*ang));
	float giro = fo_remolino * (0.5 * alto + 0.12 * sin(TIME * 1.5)) ;
	g.xz = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro))) * g.xz;
	// base: 3-4 lóbulos suaves de distinta altura (en la base plana) + terrones (tierra)
	float lob = fo_lobulos * (0.6 * sin(3.0 * ang + 0.7) + 0.4 * sin(4.0 * ang + 2.1));
	lob += fo_roca * 0.1 * (sin(2.0 * ang + 1.0) * 0.8 + sin(5.0 * ang));
	// Los lóbulos tienen anchos distintos. La deformación se desvanece
	// junto a la cara, en los polos y al convertirse en bloque.
	float fase = TIME*1.35;
	float asim = 0.49*sin(3.0*ang+1.3)+0.29*cos(5.0*ang-0.8)+0.22*sin(2.0*ang+fase);
	float pies = 0.5+0.5*cos(5.0*ang+0.92+0.73*sin(2.0*ang+0.22)+0.16*sin(fase+ang));
	float costado = (1.0-smoothstep(0.26,0.50,v.y))*smoothstep(-0.42,-0.19,v.y)*mix(0.22,1.0,libre);
	float sesgo = 0.12*asim+0.038*sin(4.0*ang+v.y*8.0+fase);
	float elevacion = 0.052*asim;
	if (fo_llama>0.0) {
		float lengua = pow(max(0.0,cos(7.0*ang+0.63*sin(fase*2.0+3.0*ang)+3.0*v.y)),3.0);
		elevacion += fo_llama*lengua*(0.105+0.043*sin(ang*3.0+fase*2.0));
		sesgo += fo_llama*(0.13*lengua-0.045);
	}
	if (fo_ola>0.0) {
		float ola = sin(3.0*ang+fase*1.43+v.y*4.8);
		sesgo += fo_ola*(0.122*ola+0.063*cos(5.0*ang-fase));
		elevacion += fo_ola*(0.093*ola-0.038);
	}
	if (fo_roca+fo_faceta+fo_zig>0.0) {
		float faceta = 1.0-4.0*abs(fract(7.0*ang/6.283185+0.26+0.33*v.y)-0.5);
		sesgo += (0.114*fo_roca+0.073*fo_faceta+0.08*fo_zig)*faceta;
		elevacion += fo_roca*(0.048*faceta-0.046)+fo_faceta*0.102*abs(faceta);
	}
	float aire = 4.0*ang+8.0*v.y-fase*1.8;
	sesgo += fo_remolino*0.114*sin(aire)+fo_onda*0.098*sin(6.0*ang-2.9*fase+v.y*6.0);
	elevacion += fo_remolino*0.082*cos(aire)+fo_onda*0.07*sin(5.0*ang-2.9*fase);
	float petalo = pow(0.5+0.5*cos(7.0*ang+sin(ang*3.0)+0.19*sin(fase)),1.6);
	sesgo += fo_hoja*(0.165*petalo-0.05);
	elevacion += fo_hoja*0.12*petalo;
	g.xz *= 1.0+0.83*costado*sesgo;
	g.y += 0.77*costado*elevacion;
	g.x += alto*alto*(0.045+0.012*sin(fase))*smoothstep(0.29,0.5,v.y);
	g.xz *= 0.94 + f * (0.135 + 0.245*pies + r + lob*0.58+0.045*asim);
	g.y -= 0.045 * pies * f;
	g.y += lob * 0.35 * smoothstep(plano + 0.3, plano + 0.02, v.y) * 0.5;
	float terr = sin(ang * 4.0 + 0.5) * sin(v.y * 8.0 + ang * 1.0);
	g += n0 * fo_roca * 0.038 * smoothstep(-0.6, 0.6, terr) * costado;   // terrones   // alturas distintas en los lóbulos
	// agua: el borde de abajo gotea en ondas
	g.xz *= 1.0 + fo_ola * 0.05 * sin(ang * 7.0 + TIME * 2.0) * f;
	float atras_ola = smoothstep(0.1, -0.7, n0.z) * smoothstep(-0.1, 0.4, v.y);   // cresta de ola por detrás que rompe hacia delante
	g.y += fo_ola * 0.145 * atras_ola;
	g.z += fo_ola * 0.1 * atras_ola * (0.5 + 0.5 * sin(TIME * 1.3));
	// fuego: lenguas de llama en el borde de arriba, con parpadeo lento
	float lenguas = pow(max(sin(ang * 4.0 + 0.6 + sin(TIME * 1.3) * 0.25), 0.0), 0.8) * smoothstep(0.0, 0.4, v.y);
	lenguas *= 1.0 - smoothstep(0.39,0.5,v.y);
	g.y += fo_llama * 0.235 * lenguas * (0.4 + 0.6 * libre);
	g.x += fo_llama * 0.09 * lenguas * sin(TIME * 1.8 + ang * 3.0);          // la punta de cada llama se curva y se mece
	g.xz *= 1.0 - fo_llama * 0.14 * lenguas * libre;
	// rayo: bordes quebrados en zigzag
	g.xz *= 1.0 + fo_zig * 0.16 * (1.0-4.0*abs(fract(ang*0.955 + v.y * 1.43)-0.5)) * (0.3 + alto) * libre;
	g.y += fo_zig * 0.11 * pow(max(sin(ang * 6.0 + 1.0), 0.0), 3.0) * smoothstep(0.1, 0.45, v.y) * (1.0-smoothstep(0.4,0.5,v.y));
	// hielo: facetado cristalino (la posición se acerca a una rejilla gruesa)
	float rp = poli(n0);
	g = mix(g, g * (rp / 0.5), 0.9 * fo_faceta * libre);
	// PUNTA POSTERIOR: una pincelada que se riza hacia arriba y atrás (cola de la lámina)
	// La base se ensancha y vuelve a curvarse bajo los lóbulos.
	vec3 ng = normalize(vec3(n0.x, n0.y + f*(0.62+0.21*pies), n0.z));
	if (v.y <= plano) { ng = vec3(0.0, -1.0, 0.0); }
	g.y = max(g.y, plano);
	g.xz += aplastar * 0.045 * sin(TIME * 38.0 + v.y * 14.0 + v.x * 6.0) * vec2(1.0, 0.8);
	pos_c = cubo;
	pos_l = v;
	nobj = n0;
	VERTEX = mix(g, cubo, congelado);
	NORMAL = normalize(mix(ng, ncubo, congelado));
}
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 nq = normalize(floor(nobj * 1.5 + 0.5));                   // hielo: sombreado por caras planas (la dirección se cuantiza)
	vec3 nqv = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * nq, 0.0)).xyz);
	n = normalize(mix(n, nqv, 0.85 * fo_faceta));
	vec3 fq = fract(nobj * 1.5 + 0.5);
	float arista_f = (1.0 - smoothstep(0.0, 0.07, min(min(min(fq.x, 1.0 - fq.x), min(fq.y, 1.0 - fq.y)), min(fq.z, 1.0 - fq.z)))) * fo_faceta;
	float fres = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.2);
	float grosor = 1.0 - fres;                                     // más grueso hacia el centro
	// Nácar cálido con reflejo violeta y pigmento en los pliegues.
	vec3 el = mix(color_elemento.rgb, tono_cuerpo.rgb, tono_cuerpo.a);
	float cg = min(1.0,carga * tinte_cuerpo*1.1);
	float anillo = smoothstep(0.005,0.34,fres);
	float pie = max(1.0-smoothstep(-0.31,-0.09,pos_l.y), es_punta ? 0.64 : 0.0);
	// La silueta se lee en tres tonos. La zona de la cara queda despejada.
	float y = es_punta ? pos_c.x : clamp((pos_l.y-plano)/0.84,0.0,1.0);
	float cara = es_punta ? 0.0 : smoothstep(0.05,0.26,pos_l.z)*(1.0-smoothstep(0.21,0.40,length(vec2(pos_l.x,pos_l.y-0.27))));
	float borde = (1.0-cara)*(1.0-apagada)*carga;
	float giro = atan(pos_l.z,pos_l.x+0.00001);
	float t = TIME;
	float onda = sin(giro*5.0+2.7*t);
	float luz_lateral = dot(n,normalize(vec3(-0.49,0.68,0.60)));
	float nivel = 0.62*y + 0.38*(0.5+0.5*luz_lateral);
	float luz_suave = smoothstep(0.27,0.82,nivel);
	float banda = smoothstep(0.44,0.48,nivel);
	vec3 neutra = mix(vec3(0.16,0.12,0.39),vec3(0.63,0.55,0.87),luz_suave);
	vec3 base = el*(0.28+0.41*luz_suave+sombra_toon*0.39*banda);
	base *= 1.0-interior*pie*0.63;
	base += centro_color.rgb*(0.008+0.038*luz_suave+0.038*cara);
	vec3 col = mix(neutra,base,cg);
	float brillo = 0.0;
	float calor_piel = 0.0;
	if (fo_llama>0.0) {
		vec2 uv = vec2(giro/6.283185*3.0,y*0.81-t*0.54);
		float remolino = texture(mapa_flujo,uv*0.63+vec2(t*0.1,0.0)).r;
		float lengua = texture(mapa_piel,uv+vec2(0.13*remolino,0.08*onda)).r;
		float zona = es_punta ? 0.64*(1.0-y) : 1.0-smoothstep(0.0,0.85,y);
		calor_piel = clamp(0.05+zona*0.46+0.29*lengua+0.16*(remolino-0.5)+0.06*onda,0.0,0.68);
		vec3 fuego = texture(rampa_calor,vec2(calor_piel,0.5)).rgb;
		float borde_fuego = smoothstep(0.44,0.5,calor_piel);
		fuego *= 0.77+0.38*borde_fuego+0.17*luz_suave;
		col = mix(col,fuego,fo_llama*borde);
		brillo += 0.11*borde_fuego*fo_llama;
	}
	if (fo_ola>0.0) {
		// Red de luz móvil con los mismos dos mapas de ruido que el agua del nivel.
		vec2 uv = (pos_l.xy+pos_l.z*vec2(0.36,-0.46))*0.72;
		vec2 flujo = (texture(mapa_flujo,uv*0.35+vec2(0.03,-0.022)*t).rg-0.5)*0.24;
		float ca = texture(mapa_piel,uv+flujo+t*vec2(0.05,0.032)).r;
		float cb = texture(mapa_piel,uv*1.37-flujo+t*vec2(-0.038,0.052)+0.41).r;
		float red = smoothstep(0.12,0.44,sqrt(ca*cb));
		float oleaje = y+0.053*onda+0.024*sin(9.0*giro-t*4.0);
		float espuma = 1.0-smoothstep(0.005,0.023,abs(oleaje-0.36));
		float nivel_mar = smoothstep(0.14,0.84,oleaje);
		vec3 mar = mix(agua_profunda*vec3(0.48,0.95,1.04),agua_clara*vec3(0.58,1.0,0.92),nivel_mar);
		mar = mix(mar,agua_red,0.49*red+0.52*espuma);
		col = mix(col,mar,borde*fo_ola);
		col += vec3(0.18,0.39,0.40)*espuma*borde*fo_ola;
	}
	if (fo_roca>0.0) {
		vec2 uv = pos_l.xy*0.83+pos_l.z*vec2(0.21,0.27);
		float grano = texture(mapa_piel,uv).r;
		float estrato = y+0.042*sin(giro*4.0)+0.021*sin(giro*7.0)+0.057*(grano-0.5);
		vec3 arcilla = mix(vec3(0.066,0.024,0.011),vec3(0.46,0.21,0.067),0.72*smoothstep(0.15,0.75,estrato)+0.28*luz_suave);
		float veta = 1.0-smoothstep(0.004,0.021,abs(estrato-0.45));
		arcilla *= 0.36+1.03*grano;
		col = mix(col,arcilla+vec3(0.58,0.30,0.064)*veta,borde*fo_roca);
	}
	if (fo_zig>0.0) {
		float zig = abs(fract(7.0*giro/6.283185+0.32)-0.5)*0.46;
		float chispa = 1.0-smoothstep(0.024,0.052,abs(y-0.27-zig));
		col = mix(col,vec3(1.14,0.47,0.004),fo_zig*borde*0.66);
		col += vec3(1.0,0.91,0.48)*chispa*fo_zig*borde;
		brillo += chispa*fo_zig*(0.5+0.42*sin(t*9.0));
	}
	float eco = pow(0.5+0.5*cos(31.0*y+2.6*onda-4.0*t),9.0);
	col += vec3(0.66,0.22,0.44)*eco*fo_onda*borde;
	float hoja = 0.5+0.5*cos(giro*12.0+sin(y*4.0+t)*0.5);
	float hojas = es_punta ? smoothstep(0.20,0.67,abs(sin(pos_c.x*27.0+pos_c.y*2.7))) : smoothstep(0.46,0.52,(1.0-y)+0.16*hoja);
	col = mix(col,mix(vec3(0.018,0.15,0.009),vec3(0.23,0.55,0.017),hoja),fo_hoja*borde*hojas);
	float brisa = fo_remolino*borde;
	col += brisa*vec3(0.34,0.63,0.58)*pow(0.5+0.5*sin(22.0*y+3.0*giro+t*3.0),7.0);
	// El perfil sigue el relieve real. El normal suave evita que las facetas
	// de la malla se conviertan en líneas en mitad de la cara.
	vec3 cruz = cross(dFdx(VERTEX),dFdy(VERTEX));
	float tangente = abs(dot(cruz,normalize(VIEW)))/max(length(cruz),0.00000001);
	float perfil = mix(clamp(dot(n,normalize(VIEW)),0.0,1.0),tangente,0.36);
	float ancho_borde = 0.435 + 0.058*fo_ola + 0.032*onda*fo_llama + 0.039*fo_onda*sin(y*14.0-t*4.0);
	float filo = (1.0-smoothstep(0.05,ancho_borde,perfil))*(1.0-cara)*(1.0-apagada)*(1.0-congelado);
	vec3 canto = mix(vec3(0.30,0.19,0.65),rim_color.rgb,carga);
	canto = mix(canto,vec3(1.0,0.085+0.13*calor_piel,0.007),fo_llama);
	canto = mix(canto,mix(agua_red,vec3(0.62,0.92,1.0),0.36+0.29*onda),fo_ola);
	canto = mix(canto,vec3(0.105,0.043,0.016)*(1.0+0.34*onda),fo_roca);
	canto = mix(canto,vec3(0.69,0.92,1.0),fo_faceta);
	canto = mix(canto,vec3(0.96,0.68,0.047),fo_zig);
	canto = mix(canto,vec3(0.29,1.0,0.83),fo_remolino);
	canto = mix(canto,vec3(1.0,0.17,0.61),fo_onda);
	canto = mix(canto,vec3(0.085,0.35,0.028),fo_hoja);
	col = mix(col,canto,rim_fuerza*anillo*0.30);
	col = mix(col,canto,0.85*filo);
	float borde_luz = 1.0-0.98*fo_roca-0.85*fo_hoja;
	col += vec3(0.19,0.15,0.08)*absorcion;
	col = mix(col,el,apagada);
	// Gel translúcido: el pigmento se concentra justo detrás del borde.
	float gel = (1.0-apagada)*(1.0-congelado);
	float densidad = 0.795+0.06*fo_roca+0.04*fo_llama-0.075*fo_ola-0.115*fo_remolino+0.04*fo_hoja;
	float piel = 1.0-smoothstep(0.06,0.64,perfil);
	float tinta = 4.0*piel*(1.0-piel);
	float alfa = mix(0.99,min(0.96,densidad+0.20*piel+0.015*cara+0.045*pie),gel);
	vec3 leche = mix(vec3(1.0,0.83,0.75),centro_color.rgb,centro_color.a);
	vec3 miel = mix(leche,vec3(1.0,0.61,0.20),0.50*fo_roca+0.75*fo_llama);
	float luz_interna = (0.018+0.14*cara)*grosor*(1.0-0.45*pie);
	col = mix(col,miel,gel*luz_interna);
	vec3 pigmento = mix(vec3(0.35,0.22,0.72),el,cg);
	pigmento = mix(pigmento,vec3(0.025,0.35,0.89),fo_ola);
	pigmento = mix(pigmento,vec3(0.12,0.064,0.015),fo_roca);
	float curva = smoothstep(0.10,0.46,perfil)*(1.0-smoothstep(0.51,0.92,perfil));
	col = mix(col,pigmento*0.51,gel*curva*0.66*(1.0-cara));
	col *= 1.0-gel*0.24*tinta;
	// Dos reflejos alargados de una misma fuente y una línea de luz en la base.
	vec2 uv_luz = mat2(vec2(0.76,-0.65),vec2(0.65,0.76))*n.xy;
	float pulso = 0.018*sin(2.4*t+pos_l.x*6.0+pos_l.y*3.0);
	uv_luz.y += pulso;
	float mancha = length((uv_luz-vec2(0.12,0.815))*vec2(3.85,13.0));
	float gota = length((uv_luz-vec2(-0.21,0.755))*vec2(14.0,23.0));
	float chispa_gel = (1.0-smoothstep(0.46,1.05,mancha))+0.79*(1.0-smoothstep(0.45,1.0,gota));
	float seda = exp(-2.0*mancha*mancha*0.13);
	float orla = 1.0-smoothstep(0.0,0.085,abs(perfil-0.25-pulso));
	float rebote = smoothstep(0.12,0.74,-n.y+0.23*n.x);
	vec3 nacar = mix(vec3(0.39,0.74,1.0),vec3(1.0,0.62,0.38),0.5+0.5*sin(11.0*n.x+7.0*n.y+pulso*12.0));
	vec3 reflejos = (vec3(1.0,0.98,0.93)*chispa_gel*1.7+nacar*seda*0.52+orla*(0.23+0.49*rebote)*nacar+piel*piel*0.23*leche)*(1.0-0.28*cara);
	reflejos += miel*rebote*(0.07+0.36*tinta)+miel*0.035*cara;
	// Cáustica ámbar y azul dentro del pliegue inferior.
	float pliegue = es_punta ? perfil-0.36 : y-0.15-0.045*sin(giro*4.0+0.45*sin(2.2*t))-0.09*n.x*n.x;
	float caustica = exp(-345.0*pliegue*pliegue)*(0.55+0.45*sin(giro*7.0+pulso*22.0));
	float arco = 1.0-smoothstep(0.0,0.039,abs(length(n.xy)-0.925+pulso));
	float lustre = (0.18+0.66*abs(n.x))*(1.0-0.85*cara);
	col *= 1.0-gel*(0.26*curva+0.18*(1.0-luz_suave));
	reflejos += caustica*(miel*0.74+nacar*0.3)+arco*lustre*(nacar+0.15);
	alfa = mix(alfa,0.99,gel*clamp(0.5*caustica+arco*lustre,0.0,1.0));
	alfa = mix(alfa,0.99,gel*clamp(chispa_gel+0.31*orla,0.0,1.0));
	vec3 hielo_h = mix(vec3(0.62, 0.86, 0.98), el, carga * 0.35);
	vec3 hielo_b = vec3(0.90, 0.98, 1.0);
	vec3 chielo = mix(hielo_h, hielo_b, fres);
	float e = smoothstep(0.43, 0.49, abs(pos_c.x)) + smoothstep(0.43, 0.49, abs(pos_c.y)) + smoothstep(0.43, 0.49, abs(pos_c.z));
	float arista = clamp(e - 1.0, 0.0, 1.0);
	float grieta = smoothstep(0.93, 1.0, abs(sin(pos_l.x * 17.0 + pos_l.y * 11.0) * sin(pos_l.z * 14.0 - pos_l.y * 9.0)));
	chielo = mix(chielo, vec3(1.0), arista * 0.8 + grieta * 0.25);
	col = mix(col, vec3(1.0), arista_f * 0.46 * borde);
	float grieta_r = smoothstep(0.94, 1.0, abs(sin(pos_l.x * 13.0 + pos_l.y * 9.0 + sin(pos_l.z * 7.0) * 2.0) * sin(pos_l.z * 11.0 - pos_l.y * 8.0)));   // rayo: grietas de luz
	col = mix(col, vec3(1.0, 0.93, 0.58), grieta_r * fo_zig * 0.5 * carga);
	col = mix(col, chielo, congelado);
	alfa = mix(alfa, mix(0.62, 0.95, max(fres, arista)), congelado);
	col = mix(col, flash_color.rgb, 0.85 * flash_fuerza);
	alfa = mix(alfa, 0.95, flash_fuerza);
	ALBEDO = col;
	ALPHA = alfa*(es_punta ? smoothstep(0.0,0.19,pos_c.x) : 1.0);
	ROUGHNESS = mix(0.17+0.15*fo_roca, 0.05, congelado);
	SPECULAR = (0.44+0.18*fo_ola)*(1.0-0.36*fo_roca)*(1.0-0.94*cara);
	vec3 L = normalize(vec3(-0.35, 0.65, 0.7));                     // brillo pequeño de ventana, en el espacio de la cámara
	float h = pow(max(dot(n, normalize(L + normalize(VIEW))), 0.0), 90.0);
	float reflejo = pow(max(0.0,dot(n,normalize(vec3(-0.54,0.57,0.62)))),115.0);
	float luz = 0.024*anillo*borde_luz + brillo*borde*0.35 + ((0.36*reflejo + 0.18*h)*(1.0-0.92*fo_roca))*(1.0-0.93*cara);
	EMISSION = gel*reflejos + canto*filo*rim_emision*borde_luz*0.76 + col*(0.16+0.08*intensidad) + vec3(1.0,0.93,0.85)*luz + vec3(1.0,0.7,0.24)*grieta_r*fo_zig*carga + flash_color.rgb*flash_fuerza + col*calor_piel*fo_llama*borde*0.51;
}
"""

## PUNTA POSTERIOR: un rizo grueso de la misma gelatina (tubo con volumen real). La malla solo da (u, ángulo) en el UV; el centro, el radio y el
## marco del tubo se calculan aquí, así cada elemento cambia su camino y su sección: fuego = lengua que parpadea, agua = cresta plana que rompe,
## tierra = rizo romo y rugoso, hielo = carámbano de tramos rectos y sección pentagonal, rayo = punta quebrada, viento = cinta retorcida.
## El fragmento es el de la gelatina (se le pega a la cabecera de CODIGO_GELATINA, que ya declara los uniforms y los varyings).
const CODIGO_PUNTA_VERTEX: String = """
uniform vec3 raiz = vec3(0.10, 0.24, -0.40);       // dónde nace la punta (coordenadas del cuerpo ya escalado, en el nodo Aplaste)
uniform vec3 dir_u = vec3(-0.92, 0.0, -0.12);      // hacia dónde se enrosca (en el plano del rizo)
uniform float grosor_punta = 0.115;                // radio del tubo en la raíz
uniform float corte = 1.0;                         // 0 = sin punta (bloque de hielo), 1 = entera
vec3 camino(float u) {
	float th = -1.32 + (4.72 + fo_curl * 2.8) * u;
	vec3 U = normalize(dir_u);
	vec3 V = vec3(0.0, 1.0, 0.0);
	float r = fo_punta * (0.53 - 0.36*u);
	vec3 p = raiz - U*(r*cos(th) - 0.06) + V*(0.196+r*sin(th)+0.125*u);
	p.z -= 0.17*u;
	p.y += fo_ola*0.034*sin(TIME*2.7-u*5.0)*u;
	p.x += fo_ola*0.044*sin(TIME*2.7-u*4.0)*u;
	float tri = abs(fract(u * 2.0) - 0.5) * 2.0;                                    // rayo: tres tramos en zigzag
	vec3 pz = raiz + V * (fo_punta * 1.06 * u) + U * ((tri - 0.5) * 0.27 * smoothstep(0.0, 0.25, u));
	p = mix(p, pz, fo_zig);
	vec3 llama = raiz + V*(u*0.54) - U*(0.17*u+0.052*sin(u*8.6)) - vec3(0.0,0.0,u*0.09);
	p = mix(p, llama, fo_llama);
	p += U * fo_llama * 0.046 * sin(TIME * 3.2 + u * 7.0) * u * u;                      // fuego: la lengua se mece
	p += U * fo_llama * 0.025 * sin(TIME * 5.1 + u * 11.0) * u;
	return p;
}
vec3 camino_q(float u) {
	float q = u * 4.0;                                                                // hielo: cuatro tramos rectos
	float i = floor(min(q, 3.999));
	vec3 pq = mix(camino(i / 4.0), camino((i + 1.0) / 4.0), q - i);
	return mix(camino(u), pq, fo_faceta);
}
void vertex() {
	float u = clamp(UV.x, 0.0, 1.0);
	float a = UV.y * 6.2831853;
	vec3 V = vec3(0.0, 1.0, 0.0);
	vec3 U = normalize(dir_u);
	vec3 W = normalize(cross(U, V));
	vec3 c = camino_q(u);
	vec3 T = normalize(camino_q(min(u + 0.02, 1.0)) - camino_q(max(u - 0.02, 0.0)));
	vec3 N1 = normalize(cross(W, T));
	// radio: grueso en la raíz (se funde con el cuerpo) y se cierra en la punta, redondeado
	float expo = mix(0.62, 0.52, fo_roca);
	expo = mix(expo, 0.85, fo_llama);
	expo = mix(expo, 1.0, fo_zig);
	float rr = grosor_punta * pow(max(1.0 - u, 0.0), expo) * (1.0 + 0.45 * (1.0 - smoothstep(0.0, 0.2, u)));
	rr *= 1.0 + fo_llama * 0.32 * sin(u * 14.0 - TIME * 4.0);
	rr *= 1.0 + fo_ola*0.26*sin(3.14*u) + fo_roca * 0.13 * sin(u * 9.0 + a * 2.0);                        // tierra: rugosa, a bultos
	rr *= mix(1.0, 0.88, fo_zig);
	float pent = cos(3.14159265 / 5.0) / cos(mod(a, 6.2831853 / 5.0) - 3.14159265 / 5.0);   // hielo: sección pentagonal
	rr *= mix(1.0, pent * 1.1, max(fo_faceta,fo_roca));
	rr *= 1.0+fo_hoja*0.11*sin(54.0*u+2.0*a)+fo_onda*0.075*sin(19.0*u-TIME*4.5);
	float tw = a + u * 4.7 * fo_remolino;                                              // viento: la cinta se retuerce
	float ex = mix(1.0, 0.78, fo_ola);                                                  // agua: sección plana y ancha (cresta)
	float ey = mix(1.0, 1.38, fo_ola);
	ex = mix(ex, 0.22, fo_remolino);
	ey = mix(ey, 1.6, fo_remolino);
	vec3 d = N1 * cos(tw) * ex + W * sin(tw) * ey;
	vec3 g = c + d * rr * corte;
	g = raiz + (g - raiz) * corte;
	vec3 ng = normalize(N1 * cos(tw) / max(ex, 0.05) + W * sin(tw) / max(ey, 0.05));
	pos_c = vec3(u, sin(a), 0.0);
	pos_l = g - vec3(0.0, 0.5, 0.0);
	nobj = ng;
	VERTEX = g;
	NORMAL = ng;
}
"""
## Elemento con el que está teñido («» = neutro). `tamano`: 1,0 normal, 0,6 pequeño.
var elemento: String = ""
var tamano: float = 1.0:
	set(v):
		tamano = v
		_tam_mostrado = v
		if _escala != null:
			_escala.scale = Vector3.ONE * v
## 0 = gelatina, 1 = bloque de hielo (animado).
var congelado: float = 0.0
var hijos: Array = []                            ## los limos pequeños de la última `dividir()`
var material_cuerpo: ShaderMaterial = null
var en_salto: bool = false

var _escala: Node3D = null                       ## aplica `tamano`
var _squash: Node3D = null                       ## aplasta y estira desde el suelo
var _cuerpo: MeshInstance3D = null
var material_punta: ShaderMaterial = null         ## gelatina de la punta posterior (comparte uniforms con `material_cuerpo`)
var _punta: MeshInstance3D = null
var _vfx: Array[GPUParticles3D] = []              ## emisores de partículas (se crean la primera vez que el limo se tiñe; neutro no cuesta nada)
var _vfx_cintas: Array[MeshInstance3D] = []       ## cintas de aire del viento
var _vfx_elem: String = "#"                       ## elemento para el que están configurados («#» = ninguno todavía)
var _vfx_nodo: Node3D = null                      ## contenedor «Vfx» bajo Escala (crece con el limo grande)
static var _sh_vfx: Shader = null
static var _sh_cinta: Shader = null
var _forma: Dictionary = FORMA_NEUTRA.duplicate()   ## silueta actual (parámetros de FORMA_NEUTRA, animados hacia la del elemento)
var _forma_obj: Dictionary = FORMA_NEUTRA.duplicate()
var _muerte: float = 0.0                          ## 1 tras `tenir_muerte`: el cuerpo entero toma el color
var _cara: Node3D = null
# Un material por lesma, compartido por los dos ojos. Las cejas conservan su tinta.
const BORDES_OJO := {
	"": Color("9163d7"), "fuego": Color("ff5216"), "agua": Color("008cff"),
	"tierra": Color("bc651f"), "viento": Color("00bda6"), "hielo": Color("829eff"),
	"rayo": Color("ffb300"), "sonido": Color("ee319b"), "naturaleza": Color("63ac13")
}
const CODIGO_OJO := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform vec4 borde : source_color;
uniform float dolor;
varying vec3 local;
void vertex() {
	local = NORMAL;
	VERTEX.y += dolor*2.7*abs(VERTEX.x);
}
void fragment() {
	// Medir el borde en la esfera sin estirar conserva el óvalo al girar.
	vec3 vista = normalize((VIEW * mat3(VIEW_MATRIX)) * MODEL_NORMAL_MATRIX);
	float centro = clamp(dot(normalize(local),vista),0.0,1.0);
	float anillo = 1.0-smoothstep(0.52,0.65,centro);
	float bajo = smoothstep(-0.65,0.9,-NORMAL.y);
	vec3 tinta = vec3(0.010,0.003,0.023)+borde.rgb*(0.012+0.12*bajo*bajo);
	vec3 tono = borde.rgb*(0.37+0.72*bajo)+vec3(0.08,0.06,0.045)*bajo*bajo;
	ALBEDO = mix(tinta,tono,anillo);
	ALPHA = 1.0;
}
"""
static var _shader_ojo: Shader
var _material_ojo: ShaderMaterial
var _ojos: Array[Node3D] = []
var _boca: MeshInstance3D = null
var _burbujas: Array[MeshInstance3D] = []
var _datos_burbuja: Array[Vector4] = []          ## x, z, velocidad, fase
var _t: float = 0.0
var _cong_obj: float = 0.0
var _carga: float = 0.0
var _carga_obj: float = 0.0
var _estado: String = "reposo"
var _te: float = 0.0
var _origen: Vector3 = Vector3.ZERO
var _dir: Vector3 = Vector3.ZERO
var _sq: float = 1.0
var _sx: float = 1.0
var _sz: float = 1.0
var _temblor: float = 0.0
var _lado: Vector3 = Vector3.ZERO
var _desde: Vector3 = Vector3.ZERO
var _tam_mostrado: float = 1.0                  ## tamaño que se ve (anima el crecimiento hacia `tamano`)
var _tam_ini: float = 1.0
var _crec_te: float = -1.0                       ## <0 = no está creciendo
var _pulso_te: float = -1.0                      ## pulso de absorción del grande
var _destello: float = 0.0                       ## la piel destella al absorber
const T_FLASH: float = 0.25                      ## s que tarda el destello del cuerpo (golpe) en bajar de 1 a 0
var _flash_color: Color = Color.WHITE            ## color del destello del cuerpo
var _flash_fuerza: float = 0.0                   ## 1 al golpear, baja a 0 en T_FLASH
var _g: float = 0.0                              ## 0..1: cuánto «grande» se ve (cejas, ojos, color, respiración)
var _cejas: Array[MeshInstance3D] = []
var _sep_hijos: float = 0.9
var _salto_dist: float = CASILLA                 ## E1 (28/10): u que avanza el salto en curso (el limo de combate la recorta contra las paredes)
var _salto_alto: float = 1.0                     ## × ALTO_SALTO
var _salto_prep: float = T_PREPARA               ## s agachado antes de saltar (la acometida se agacha más: es su aviso)
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2710
	_construir()
	tamano = tamano
	if elemento != "":
		cargar(elemento)
		_carga = _carga_obj
		_forma = _forma_obj.duplicate()
	_g = 1.0 if esta_grande() else 0.0
	_actualizar_aspecto(0.0)


# ---------------------------------------------------------------------------------------------------------------------
#  Construcción
# ---------------------------------------------------------------------------------------------------------------------

func _construir() -> void:
	_escala = Node3D.new()
	_escala.name = "Escala"
	add_child(_escala)
	_squash = Node3D.new()
	_squash.name = "Aplaste"
	_escala.add_child(_squash)

	var sh := Shader.new()
	sh.code = CODIGO_GELATINA
	material_cuerpo = ShaderMaterial.new()
	material_cuerpo.shader = sh
	_param("color_elemento", Pulso3D.COLOR_BASE)
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 88
	esf.rings = 42
	_cuerpo = MeshInstance3D.new()
	_cuerpo.name = "Cuerpo"
	_cuerpo.mesh = esf
	_cuerpo.material_override = material_cuerpo
	_cuerpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_squash.add_child(_cuerpo)

	_construir_punta()

	_construir_cara()
	_construir_burbujas()


## Tubo de la punta posterior: solo da (u, ángulo) en el UV; el shader pone el camino, el radio y la sección de cada elemento.
func _construir_punta() -> void:
	var sh := Shader.new()
	var i: int = CODIGO_GELATINA.find("void vertex()")
	var j: int = CODIGO_GELATINA.find("void fragment()")
	sh.code = CODIGO_GELATINA.substr(0, i) + CODIGO_PUNTA_VERTEX + CODIGO_GELATINA.substr(j)
	material_punta = ShaderMaterial.new()
	material_punta.shader = sh
	material_punta.set_shader_parameter("es_punta", true)
	material_punta.render_priority = -1                              # antes que el velo del cuerpo: el cuerpo se superpone a su raíz
	material_punta.set_shader_parameter("raiz", PUNTA_RAIZ)
	material_punta.set_shader_parameter("dir_u", PUNTA_DIR)
	material_punta.set_shader_parameter("grosor_punta", PUNTA_GROSOR)
	material_punta.set_shader_parameter("color_elemento", Pulso3D.COLOR_BASE)
	var vs := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for a in PUNTA_ANILLOS + 1:
		for k in PUNTA_LADOS + 1:
			vs.append(Vector3.ZERO)
			uvs.append(Vector2(float(a) / PUNTA_ANILLOS, float(k) / PUNTA_LADOS))
	for a in PUNTA_ANILLOS:
		for k in PUNTA_LADOS:
			var c0: int = a * (PUNTA_LADOS + 1) + k
			idx.append_array(PackedInt32Array([c0, c0 + PUNTA_LADOS + 1, c0 + 1, c0 + 1, c0 + PUNTA_LADOS + 1, c0 + PUNTA_LADOS + 2]))
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	malla.custom_aabb = AABB(Vector3(-1.2, -0.2, -1.6), Vector3(2.4, 2.4, 2.4))
	_punta = MeshInstance3D.new()
	_punta.name = "Punta"
	_punta.mesh = malla
	_punta.material_override = material_punta
	_punta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_punta.extra_cull_margin = 2.0
	_squash.add_child(_punta)


## Pasa un uniform a la gelatina del cuerpo Y a la de la punta (comparten aspecto).
func _param(nombre: String, valor: Variant) -> void:
	if material_cuerpo != null:
		material_cuerpo.set_shader_parameter(nombre, valor)
	if material_punta != null:
		material_punta.set_shader_parameter(nombre, valor)

static func color_de(el: String) -> Color:
	return COLORES_LESMA.get(el, Pulso3D.color_de(el))


func _rim_elemento() -> Color:
	if _muerte > 0.5 and material_cuerpo != null:
		return (material_cuerpo.get_shader_parameter("color_elemento") as Color).lightened(0.4)
	if elemento == "":
		return RIM_NEUTRO
	return RIMS.get(elemento, color_de(elemento).lightened(0.45))


## Parámetros de silueta de un elemento (los de FORMA_NEUTRA con las diferencias de FORMAS).
func _forma_de(p_elem: String) -> Dictionary:
	var f: Dictionary = FORMA_NEUTRA.duplicate()
	f.merge(FORMAS.get(p_elem, {}), true)
	return f

func _comp() -> Vector3:
	return Vector3(1.0 / ESCALA_CUERPO.x, 1.0 / ESCALA_CUERPO.y, 1.0 / ESCALA_CUERPO.z)


## Pega algo a la superficie de la esfera (radio 0,5) en (x, y) locales, mirando hacia fuera.
func _sobre_superficie(x: float, y: float, fuera: float) -> Transform3D:
	var z: float = sqrt(maxf(0.25 - x * x - y * y, 0.01))
	var n := Vector3(x, y, z).normalized()
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z) + n * fuera)   # sin girar: el cuerpo es anisótropo y un giro sesgaría los ojos


func _construir_cara() -> void:
	_azar_cara.seed = get_instance_id()
	_proximo_parpadeo = _azar_cara.randf_range(0.6,3.8)
	_cara = Node3D.new()
	_cara.name = "Cara"
	_cuerpo.add_child(_cara)
	var comp := _comp()
	if _shader_ojo == null:
		_shader_ojo = Shader.new()
		_shader_ojo.code = CODIGO_OJO
	_material_ojo = ShaderMaterial.new()
	_material_ojo.shader = _shader_ojo
	_material_ojo.render_priority = 5
	_material_ojo.set_shader_parameter("borde", BORDES_OJO[""])
	var mat_ceja := StandardMaterial3D.new()
	mat_ceja.albedo_color = Color(0.129, 0.051, 0.17, 1.0)
	mat_ceja.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_ceja.roughness = 0.2
	mat_ceja.render_priority = 5
	var mat_brillo := StandardMaterial3D.new()
	mat_brillo.albedo_color = Color(1, 1, 1, 1)
	mat_brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_brillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_brillo.render_priority = 6
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 20
	esf.rings = 10
	for lado in [-1.0, 1.0]:
		var raiz := Node3D.new()
		raiz.name = "Ojo"
		raiz.transform = _sobre_superficie(lado * SEPARACION_OJOS, ALTO_CARA, -0.012)
		_cara.add_child(raiz)
		var o := MeshInstance3D.new()
		o.mesh = esf
		o.material_override = _material_ojo
		o.scale = Vector3(0.073, 0.145, 0.056) * ESCALA_OJOS * comp
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(o)
		var b := MeshInstance3D.new()
		b.mesh = esf
		b.material_override = mat_brillo
		b.scale = Vector3(0.015, 0.018, 0.02) * ESCALA_OJOS * comp
		b.position = Vector3(-0.02 * ESCALA_OJOS, 0.045 * ESCALA_OJOS, 0.03) * comp
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(b)
		_ojos.append(raiz)
	# Cejas (solo el grande): trazos oscuros inclinados hacia dentro, ceño enfadado.
	var caja := BoxMesh.new()
	for lado in [-1.0, 1.0]:
		var c := MeshInstance3D.new()
		c.name = "Ceja"
		c.mesh = caja
		c.material_override = mat_ceja
		var tf := _sobre_superficie(lado * (SEPARACION_OJOS - 0.005), ALTO_CARA + 0.085, 0.004)
		tf.basis = Basis(Vector3.BACK, lado * 0.42)      # el extremo de dentro más bajo
		c.transform = tf
		c.scale = Vector3(0.0, 0.0, 0.0)
		c.visible = false
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cara.add_child(c)
		_cejas.append(c)
	# Boca: textura pintada en un quad pegado a la superficie.
	if _shader_boca == null:
		_shader_boca = Shader.new()
		_shader_boca.code = BOCA_VIVA
	_labios = ShaderMaterial.new()
	_labios.shader = _shader_boca
	_labios.render_priority = 5
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 0.5)
	_boca = MeshInstance3D.new()
	_boca.name = "Boca"
	_boca.mesh = q
	_boca.material_override = _labios
	_boca.transform = _sobre_superficie(0.0, ALTO_BOCA, 0.004)
	_boca.rotation.x = -0.88
	_boca.scale = Vector3(0.22, 0.16, 1.0) * ESCALA_OJOS * comp
	_boca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cara.add_child(_boca)


## Boquita fruncida: un óvalo pequeño y oscuro, como una «o» (legible a la distancia de la cámara del juego).
# Misma sonrisa de reposo. La boca se tensa, se abre al saltar y tiembla al recibir daño.
const BOCA_VIVA := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec3 gesto;
void fragment() {
	vec2 p = (UV-0.5)/vec2(0.17,0.36);
	float x = p.x;
	float y = p.y;
	float sonrisa = min(y+0.41+0.36*x*x,0.84-y-1.61*x*x);
	float tension = min(1.02-abs(x),0.17-abs(y+0.18-0.42*x*x));
	float grito = 1.0-length(p*vec2(1.12,0.84));
	float mueca = min(1.15-abs(x),0.46-abs(y+0.13-0.45*x*x+0.19*cos(x*7.0)));
	float d = mix(mix(mix(sonrisa,tension,gesto.x),grito,gesto.y),mueca,gesto.z);
	float lengua = smoothstep(0.02,0.16,y-0.45*x*x)*smoothstep(0.08,0.23,d)*(1.0-gesto.x)*(1.0-gesto.z);
	vec3 col = mix(vec3(0.030,0.007,0.022),vec3(0.91,0.081,0.16),lengua);
	col = mix(col,vec3(1.0,0.84,0.74),gesto.z*smoothstep(0.12,0.21,d));
	float aa = max(0.065,fwidth(d)*0.55);
	ALBEDO = col;
	ALPHA = smoothstep(-aa,aa,d);
}
"""
static var _shader_boca: Shader
var _labios: ShaderMaterial
var _parpadeo := 0.0
var _dolor := 0.0
var _proximo_parpadeo := 0.0
var _azar_cara := RandomNumberGenerator.new()

func parpadear() -> void:
	_parpadeo = 0.19
	_proximo_parpadeo = _azar_cara.randf_range(2.15,4.6)

func expresar_dano() -> void:
	_dolor = 0.69
	_parpadeo = 0.0

func _expresion(delta: float) -> void:
	_parpadeo = maxf(0.0,_parpadeo-delta)
	_dolor = maxf(0.0,_dolor-delta)
	var libre := (1.0-congelado)*(1.0-_muerte)
	var ataque := en_salto and _acometida
	if libre > 0.95 and not ataque and _dolor <= 0.0:
		_proximo_parpadeo -= delta
		if _proximo_parpadeo <= 0.0:
			parpadear()
	var dolor := smoothstep(0.06,0.31,_dolor)*libre
	var cierre := smoothstep(0.0,0.085,_parpadeo)*(1.0-smoothstep(0.12,0.19,_parpadeo))*libre
	var empuje := smoothstep(0.0,0.13,_te)*(1.0-smoothstep(_salto_prep+T_AIRE,_salto_prep+T_AIRE+0.14,_te))*libre*(1.0-dolor) if ataque else 0.0
	var grito := empuje*smoothstep(_salto_prep-0.12,_salto_prep+0.04,_te)
	var susto := smoothstep(0.0,0.085,_dolor)*(1.0-dolor)*libre
	_labios.set_shader_parameter("gesto",Vector3(empuje-grito,maxf(grito,susto),dolor))
	_material_ojo.set_shader_parameter("dolor",dolor)
	for i in _ojos.size():
		var o := _ojos[i]
		var lado := -1.0 if i==0 else 1.0
		o.scale *= Vector3(1.0+0.22*empuje+0.26*dolor,lerpf(1.0-0.42*empuje+0.15*grito+0.16*susto,0.14,maxf(cierre,dolor)),1.0)
		o.rotation.z = lado*(0.47*empuje-0.29*susto)
		o.get_child(1).visible = maxf(cierre,dolor)<0.42
		var ce := _cejas[i]
		var peso := maxf(_g,0.83*empuje)*(1.0-dolor)
		ce.visible = peso>0.02
		ce.scale = Vector3(0.125,0.026,0.03)*ESCALA_OJOS*_comp()*peso


func _construir_burbujas() -> void:
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 12
	esf.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.95, 1.0, 0.15)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.95, 1.0)
	mat.emission_energy_multiplier = 0.12
	mat.render_priority = 2
	var comp := _comp()
	for i in N_BURBUJAS:
		var m := MeshInstance3D.new()
		m.mesh = esf
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var r: float = _rng.randf_range(0.009, 0.022)
		m.scale = Vector3.ONE * r * 2.0 * comp
		_cuerpo.add_child(m)
		_burbujas.append(m)
		var d := Vector4(_rng.randf_range(0.2, 0.34) * (1.0 if _rng.randf() < 0.5 else -1.0), _rng.randf_range(-0.34, -0.12), _rng.randf_range(0.05, 0.11), _rng.randf() * TAU)
		_datos_burbuja.append(d)
		m.position = Vector3(d.x, _rng.randf_range(-0.22, 0.08), d.y)


# ---------------------------------------------------------------------------------------------------------------------
#  Órdenes
# ---------------------------------------------------------------------------------------------------------------------

## Tiñe hacia el color del elemento («» = neutro, blanco lechoso).
func cargar(p_elemento: String) -> void:
	var nuevo: String = p_elemento if (Pulso3D.COLORES.has(p_elemento) or COLORES_LESMA.has(p_elemento)) else ""
	# El MISMO elemento otra vez: absorbe y crece (el grande solo palpita).
	var repite: bool = nuevo != "" and nuevo == elemento and _carga_obj > 0.5
	elemento = nuevo
	_carga_obj = 1.0 if elemento != "" else 0.0
	if elemento != "" and material_cuerpo != null:
		_param("color_elemento", color_de(elemento))
		match elemento:
			"fuego":
				_param("mapa_piel",load(RUIDO_ELEMENTAL+"T_FirePanningCyl45.png"))
				_param("mapa_flujo",load(RUIDO_ELEMENTAL+"T_Noise_W5i.png"))
				_param("rampa_calor",FuegoToy._rampa_de_bola())
			"agua":
				_param("mapa_piel",load(RUIDO_ELEMENTAL+"T_Noise_Wf4.png"))
				_param("mapa_flujo",load(RUIDO_ELEMENTAL+"T_Noise_W5i.png"))
				_param("agua_profunda",PALETA_AGUA.HONDO)
				_param("agua_clara",PALETA_AGUA.SOMERO)
				_param("agua_red",PALETA_AGUA.CAUSTICAS)
			"tierra":
				_param("mapa_piel",load(TierraToy.TEX_PLATAFORMA))
		_param("tono_cuerpo", TONOS_CUERPO.get(elemento, Color(0, 0, 0, 0)))
		_param("centro_color", CENTROS.get(elemento, Color(0, 0, 0, 0)))
	_muerte = 0.0
	_forma_obj = _forma_de(elemento)
	if repite and _squash != null:
		if tamano < TAMANO_GRANDE - 0.01:
			crecer()
		else:
			_pulso_te = 0.0
			_destello = 1.0


## Absorbe y crece un escalón (pequeño 0,6 → normal 1,0 → grande 1,6). Se encoge un instante, se infla con rebote elástico y se asienta.
func crecer() -> void:
	if tamano >= TAMANO_GRANDE - 0.01:
		_pulso_te = 0.0
		_destello = 1.0
		return
	_tam_ini = _tam_mostrado
	tamano = TAMANO_NORMAL if tamano < 0.8 else TAMANO_GRANDE   # fija el tamaño final y reinicia lo mostrado
	_tam_mostrado = _tam_ini
	_crec_te = 0.0
	_destello = 1.0
	crecio.emit(tamano)


func esta_grande() -> bool:
	return tamano >= 1.5


## Cuánto color de elemento lleva ahora (0..1).
func carga_actual() -> float:
	return _carga


func congelar(b: bool = true) -> void:
	_cong_obj = 1.0 if b else 0.0


func esta_congelado() -> bool:
	return _cong_obj > 0.5


## Salto de una casilla (2,3 u) hacia `dir` (en el plano horizontal): se aplasta, se estira en el aire y se aplasta al caer.
## E1 (28/10): `distancia` (u), `alto` (× ALTO_SALTO) y `prepara` (s agachado) para el limo de combate: el grande salta un 30 % más y la acometida se agacha más rato.
func saltar(dir: Vector3, distancia: float = CASILLA, alto: float = 1.0, prepara: float = T_PREPARA, ataque: bool = false) -> void:
	if _estado == "salto":
		return
	dir.y = 0.0
	_dir = dir.normalized() if dir.length() > 0.001 else Vector3.FORWARD
	_origen = position
	_salto_dist = maxf(distancia, 0.0)
	_salto_alto = alto
	_salto_prep = maxf(prepara, 0.01)
	_acometida = ataque
	_lado_paso *= -1.0
	_estado = "salto"
	_te = 0.0
	en_salto = true



## E1: corta el salto donde esté (lo han golpeado, congelado o empujado): vuelve al suelo en su sitio, sin la caída.
func cancelar_salto() -> void:
	if _estado != "salto":
		return
	position.y = _origen.y
	_estado = "golpe"
	_te = 0.0
	en_salto = false


## Tarea H: `color` y `fuerza` son el destello del cuerpo (el color del elemento que lo golpea; `fuerza` 0 = sin destello). Sin argumentos: destello blanco.
func golpe(color: Color = Color.WHITE, fuerza: float = 1.0) -> void:
	_flash_color = color
	_flash_fuerza = clampf(fuerza, 0.0, 1.0)
	if material_cuerpo != null:
		_param("flash_color", _flash_color)
		_param("flash_fuerza", _flash_fuerza)
	if _estado == "salto" or _estado == "dividir":
		return
	_estado = "golpe"
	_te = 0.0


## Tarea E3 (1/11): la muerte por elemento tiñe el cuerpo de `color` (carbón del fuego, azul claro del hielo): el tinte del elemento (`color_elemento`) pasa a ser éste y la carga sube a 1.
func tenir_muerte(color: Color) -> void:
	if material_cuerpo != null:
		_param("color_elemento", color)
		_param("tono_cuerpo", Color(0, 0, 0, 0))
	_muerte = 1.0
	_carga_obj = 1.0


## Se estira en horizontal y se parte en dos limos un escalón más pequeños (grande → 2 normales, normal → 2 pequeños de 0,6; un pequeño no se divide) que salen a los lados. Los hijos son hermanos (hijos del
## mismo padre); nacen ocultos y aparecen cuando el original acaba de estirarse. Devuelve los hijos.
func dividir() -> Array:
	if _estado == "dividir" or _estado == "dividido":
		return hijos
	if tamano < 0.8:                                 # un pequeño ya no se divide: solo encaja el golpe
		golpe()
		return []
	var tam_hijo: float = TAMANO_NORMAL if esta_grande() else TAMANO_PEQUENO
	_estado = "dividir"
	_te = 0.0
	_lado = global_transform.basis.x.normalized() if is_inside_tree() else Vector3.RIGHT
	hijos = []
	var padre: Node = get_parent()
	for s in [-1.0, 1.0]:
		var h := LimoVisual3D.new()
		h.tamano = tam_hijo
		h.elemento = elemento
		if padre != null:
			padre.add_child(h)
		else:
			add_child(h)
		h.position = position + _lado * s * 0.2 if padre != null else _lado * s * 0.2
		h.visible = false
		h._estado = "oculto"
		h._desde = h.position
		h._lado = _lado * s
		h._sep_hijos = 0.9 * maxf(1.0, tamano)
		h._carga = _carga
		h._carga_obj = _carga_obj
		h._forma = _forma.duplicate()                    # y con la misma silueta
		hijos.append(h)
	return hijos


## Vuelve a la forma normal tras una división (el original reaparece, por si se quiere reutilizar).
func reunir() -> void:
	for h in hijos:
		if is_instance_valid(h):
			(h as Node).queue_free()
	hijos = []
	_squash.visible = true
	_estado = "reposo"


# ---------------------------------------------------------------------------------------------------------------------
#  VFX alrededor del limo teñido
# ---------------------------------------------------------------------------------------------------------------------

func _gradiente(paradas: Array) -> GradientTexture1D:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for s in paradas:
		offs.append(float(s[0]))
		cols.append(s[1] as Color)
	g.offsets = offs
	g.colors = cols
	var gt := GradientTexture1D.new()
	gt.gradient = g
	gt.width = 64
	return gt


func _curva(e: Vector3) -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0.0, e.x))
	c.add_point(Vector2(0.4, e.y))
	c.add_point(Vector2(1.0, e.z))
	var ct := CurveTexture.new()
	ct.curve = c
	ct.width = 32
	return ct


## Doce piezas en la base y tres en la coronilla. UV describe cada sección y UV2 identifica
## la pieza y su posición alrededor de la base. El viento usa sus propias cintas.
static var _malla_elemental: ArrayMesh
static var _materiales_elementales: Dictionary = {}
const PALETA_HIELO = preload("res://presentacion/vfx/toy/hielo_paleta.gd")
const PALETA_RAYO = preload("res://presentacion/vfx/toy/rayo_paleta.gd")
const RUIDO_ELEMENTAL := "res://assets/vfx/lelu_noise/"
var _relieve: MeshInstance3D
const CODIGO_RELIEVE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// TIPO_ELEMENTAL
#ifdef AGUA_LESMA
#include "res://presentacion/vfx/toy/agua_toy.gdshaderinc"
#endif
#ifdef HIELO_LESMA
#include "res://presentacion/vfx/toy/hielo_toy.gdshaderinc"
#endif
#ifdef RAYO_LESMA
#include "res://presentacion/vfx/toy/rayo_toy.gdshaderinc"
#endif
#ifdef FUEGO_LESMA
uniform sampler2D gradiente_fuego : source_color, filter_linear, repeat_disable;
uniform sampler2D ruido_llama : filter_linear, repeat_enable;
#endif
#ifdef TIERRA_LESMA
uniform vec3 piedra : source_color;
uniform sampler2D roca_tex : source_color, filter_linear_mipmap, repeat_enable;
#endif
varying float fase;
varying float frente;
varying float pulso;
void vertex() {
	float u = UV.x;
	float k = UV2.x;
	float a = UV2.y;
	float b = UV.y * 6.2831853;
	float t = TIME;
	float sem = fract(k * 0.618 + 0.18);
	float l = 0.60 + 0.40*sem;
	float altura = 0.08;
	float radio = 0.46;
	float ancho = 0.08;
	float espesor = 0.065;
	float sesgo = 0.0;
	float onda = sin(4.0*t+7.0*k);
	fase = k;
	pulso = 1.0;
	if (tipo == 1) {
		// Lenguas de fuego con raíces anchas y puntas que ondean a destiempo.
		float h = (0.44 + 0.34*max(0.0,-sin(a))) * (l + 0.11*onda);
		h *= 1.0-0.76*smoothstep(0.21,0.90,sin(a));
		altura = 0.023 + h*u;
		radio = 0.455 + 0.075*sin(3.14*u) - 0.078*u;
		sesgo = u*(0.079+0.047*sin(7.5*u-4.1*t+k));
		ancho = 0.119*pow(1.0-u,0.78)*(1.0+0.28*sin(9.0*u-5.0*t+k));
		espesor = 0.58*ancho;
	} else if (tipo == 2) {
		// Olas que se levantan, rompen hacia dentro y se encadenan.
		a += t*0.67;
		float cresta = 0.5+0.5*sin(3.0*a-2.4*t);
		altura = 0.027 + (0.089+0.135*cresta)*sin(2.12*u);
		radio = 0.48 + 0.068*sin(3.9*u);
		sesgo = 0.19*u*u;
		ancho = (0.164+0.027*cresta)*(1.0-0.82*pow(u,3.0));
		espesor = 0.075*(1.0-0.69*u);
	} else if (tipo == 3) {
		// Cantos de basalto de diferentes alturas y caras planas.
		float perfil = min(1.0,min(0.55+u*2.8,(1.0-u)*4.2));
		altura = 0.014 + u*(0.096+0.125*sem);
		radio = 0.455+0.062*sem-0.055*u;
		ancho = (0.11+0.047*l)*perfil;
		espesor = 0.108*perfil;
		sesgo = 0.052*u*sin(k*9.0);
	} else if (tipo == 4) {
		// Prismas hexagonales, más altos en la espalda.
		float perfil = min(1.0,(1.0-u)*2.65);
		altura = 0.026 + u*(0.214+0.39*max(-sin(a),0.0))*l;
		radio = 0.39+u*(0.156+0.097*sem);
		sesgo = 0.055*u*sin(k*13.0);
		ancho = 0.092*perfil*l;
		espesor = 0.079*perfil;
	} else if (tipo == 7) {
		// Banda ondulante continua. Los extremos de cada tramo coinciden.
		a += 6.2831853*u/12.0;
		float pico = sin(5.0*a-3.6*t);
		altura = 0.153+0.072*pico+0.023*sin(8.0*a-2.7*t);
		altura += 0.047*cos(b);
		radio = 0.548+0.031*sin(3.0*a+2.6*t);
		ancho = 0.0;
		espesor = 0.014;
	} else if (tipo == 8) {
		// Brotes curvados con hojas lanceoladas que se abren hacia fuera.
		float hoja = pow(max(0.0,sin(u*3.14159)),0.82);
		altura = 0.038+(0.10+0.16*sem+0.14*(1.0-sin(a)))*u+0.044*hoja;
		radio = 0.415+0.19*u;
		sesgo = (0.17+0.046*sin(t*2.1+fase))*u;
		ancho = 0.104*hoja;
		espesor = 0.041*hoja;
	} else {
		// Filamentos eléctricos angulosos entre puntos de la corona.
		float salto = floor(t*5.0+k);
		float zig = abs(fract(3.0*u)*2.0-1.0)-0.5;
		pulso = 0.4+0.6*smoothstep(-0.2,0.4,sin(salto*2.3+k*7.0));
		a += 0.524*u;
		radio = 0.53+0.068*zig+0.025*sin(4.0*a+t*3.0);
		altura = 0.135+0.074*sin(3.0*a+t*3.0)+0.085*zig;
		ancho = (0.012+0.015*pulso)*(0.65+0.35*sin(3.14*u));
		espesor = ancho;
		altura += ancho*cos(b);
		ancho = 0.0;
	}
	vec3 fuera = vec3(cos(a),0.0,sin(a));
	vec3 lado = vec3(-sin(a),0.0,cos(a));
	VERTEX = fuera*(radio+espesor*sin(b)) + lado*(sesgo+ancho*cos(b)) + vec3(0.0,altura,0.0);
	frente = dot(mat3(MODELVIEW_MATRIX)*fuera,vec3(0.0,0.0,1.0));
	// Tres piezas en la coronilla para distinguir la silueta a distancia.
	if (k >= 12.0) {
		float j = k-13.0;
		float centro = 1.0-abs(j);
		frente = 1.0;
		VERTEX = vec3(0.0);
		if (tipo==8) {
			float h = (0.18+0.086*centro)*u;
			float ancho_hoja = 0.077*pow(max(0.0,sin(u*3.14159)),0.72);
			float x = j*(0.17*u+0.043*sin(3.14*u)) + 0.032*u*sin(t*2.7+j);
			VERTEX = vec3(-0.09+x+ancho_hoja*cos(b),0.495+h+0.055*sin(3.14*u)-j*ancho_hoja*cos(b),0.024-0.085*u+0.023*sin(b)*sin(u*3.14));
		} else if (tipo==4 || tipo==3) {
			float punta = tipo==4 ? 0.42 : 0.17;
			float grosor = (tipo==4 ? 0.071 : 0.14)*min(1.0,(1.0-u)/punta);
			float h = tipo==4 ? 0.24+0.11*centro : 0.137+0.107*centro;
			VERTEX = vec3(-0.092+j*(0.10+0.084*u)+grosor*cos(b), (tipo==4 ? 0.434 : 0.386)+h*u-0.036*abs(j),0.014+grosor*sin(b)-u*0.084);
		} else if (tipo==1) {
			float r = 0.118*pow(1.0-u,0.83)*(1.0+0.22*sin(u*12.0-t*5.0+j));
			float h = u*(0.22+0.174*centro+0.062*sin(t*4.2+k*2.7)-0.045*j);
			VERTEX = vec3(-0.035+j*0.136+r*cos(b)+0.067*u+0.036*u*sin(u*6.8-t*3.1+j),0.46+h, -0.035+r*sin(b)-u*0.10);
		}
	}
}
void fragment() {
	float u = UV.x;
	float cara = floor(UV.y*5.999);
	float luz = 0.5+0.5*sin(2.7*cara+fase*3.0);
	float filo = 1.0-smoothstep(0.0,0.075,abs(fract(UV.y*6.0+0.5)-0.5));
	vec3 c = vec3(0.0);
	float op = 0.95;
	if (tipo==1) {
		float llama = u+0.14*sin(6.283*UV.y+u*4.0);
		#ifdef FUEGO_LESMA
		float ruido = texture(ruido_llama, vec2(UV.y, u*0.68-TIME*0.76)).r;
		float calor = clamp(0.82-llama*0.70+0.44*(ruido-0.5),0.0,0.65);
		c = texture(gradiente_fuego,vec2(calor,0.5)).rgb*(1.1+0.48*calor);
#endif
		op = 0.87*smoothstep(0.02,0.41,u);
	} else if (tipo==2) {
		float espuma = smoothstep(0.56,0.69,u+0.14*sin(18.8*UV.y+fase+TIME*3.2));
		#ifdef AGUA_LESMA
		float red = agua_cau(vec2((fase+u)*0.12,UV.y*0.26+u*0.36),TIME);
		c = agua_tonos(0.18+0.54*u+0.24*red,0.37,0.83,0.05);
		c = mix(agua_cau_color(c,red,0.74),tono_c,espuma);
#endif
		op = 0.8*smoothstep(0.0,0.37,u);
	} else if (tipo==3) {
		float veta = 1.0-smoothstep(0.005,0.044,abs(u-0.57+0.16*sin(UV.y*6.28+fase)));
		c = mix(vec3(0.083,0.027,0.012),vec3(0.53,0.207,0.048),0.24*luz+0.59*u);
		c *= 0.5+0.56*luz+0.32*step(0.68,u);
		#ifdef TIERRA_LESMA
		vec3 grano = texture(roca_tex, vec2(UV.y*0.22,u*0.13)+fract(fase*vec2(0.39,0.57))).rgb;
		c = mix(piedra,grano,0.49)*vec3(1.13,0.97,0.79)*(0.48+0.61*luz+0.43*step(0.68,u));
		c += vec3(0.25,0.119,0.027)*veta;
#endif
		op = 0.88*smoothstep(0.0,0.3,u);
	} else if (tipo==4) {
		#ifdef HIELO_LESMA
		float arista = smoothstep(0.86,1.0,sin(TIME*2.7+fase+u*4.0));
		c = hielo_tonos(0.42*luz+0.56*u,0.78,0.04);
		c = mix(c,color_grieta,0.55*(1.0-luz)) + color_borde*filo*(0.47+arista);
#endif
		op = 0.88*smoothstep(0.0,0.31,u);
	} else if (tipo==7) {
		float h = abs(cos(6.2831853*UV.y));
		float linea = 1.0-smoothstep(0.01,0.063,abs(fract(u*4.0)-0.5));
		c = mix(vec3(0.79,0.014,0.32),vec3(1.18,0.26,0.61),h);
		c += vec3(0.79,0.58,0.67)*(smoothstep(0.8,0.95,h)+0.4*linea);
		op = 0.84;
	} else if (tipo==8) {
		float lado = cos(6.2831853*UV.y);
		float vena = 1.0-smoothstep(0.0,0.075,abs(lado));
		float ramita = 1.0-smoothstep(0.0,0.047,abs(fract(u*5.0-abs(lado)*0.75)-0.5));
		c = mix(vec3(0.041,0.135,0.005),vec3(0.42,0.62,0.014),0.52*u+0.34*step(0.0,lado));
		c += vec3(0.37,0.32,0.014)*(vena+0.47*ramita);
		op = smoothstep(0.0,0.22,u);
	} else {
		#ifdef RAYO_LESMA
		float radio_hilo = abs(sin(6.2831853*UV.y));
		c = rayo_perfil(radio_hilo*0.68)*(1.0+pulso)+color_halo*0.55*radio_hilo;
		c += color_cuerpo*(1.0-smoothstep(0.35,0.83,radio_hilo)) + color_nucleo*0.34*pulso;
#endif
		op = pulso;
	}
	ALBEDO = c;
	ALPHA = op*smoothstep(-0.42,-0.01,frente);
}
"""

## Una variante de shader por elemento. Solo se compilan los módulos que usa
## cada material y se comparten entre todas las lesmas, incluidos los hijos.
static func _material_elemental(el: String) -> ShaderMaterial:
	if _materiales_elementales.has(el):
		return _materiales_elementales[el]
	var mat := ShaderMaterial.new()
	mat.render_priority = 2
	var sh := Shader.new()
	var cabecera := "#define %s_LESMA\nconst int tipo = %d;" % [el.to_upper(), PATRONES[el]]
	sh.code = CODIGO_RELIEVE.replace("// TIPO_ELEMENTAL", cabecera)
	mat.shader = sh
	var paleta: Dictionary = {}
	match el:
		"agua":
			paleta = PALETA_AGUA.uniforms()
			mat.set_shader_parameter("causticas", load(RUIDO_ELEMENTAL+"T_Noise_Wf4.png"))
			mat.set_shader_parameter("flujo", load(RUIDO_ELEMENTAL+"T_Noise_W5i.png"))
		"hielo":
			paleta = PALETA_HIELO.uniforms()
		"rayo":
			paleta = PALETA_RAYO.uniforms()
		"fuego":
			mat.set_shader_parameter("gradiente_fuego", FuegoToy._rampa_de_bola())
			mat.set_shader_parameter("ruido_llama", load(RUIDO_ELEMENTAL+"T_Noise_W5i.png"))
		"tierra":
			mat.set_shader_parameter("piedra", TierraToy.COLOR_PUA)
			mat.set_shader_parameter("roca_tex",load(TierraToy.TEX_ALBEDO))
	for k in paleta:
		mat.set_shader_parameter(k,paleta[k])
	_materiales_elementales[el] = mat
	return mat


func _crear_relieve() -> void:
	if _malla_elemental == null:
		var vertices := PackedVector3Array()
		var uv := PackedVector2Array()
		var piezas := PackedVector2Array()
		var indices := PackedInt32Array()
		for k in 15:
			for i in 13:
				for j in 7:
					var v := vertices.size()
					vertices.append(Vector3.ZERO)
					uv.append(Vector2(i / 12.0, j / 6.0))
					piezas.append(Vector2(k, TAU * k / 12.0))
					if i < 12 and j < 6:
						indices.append_array(PackedInt32Array([v,v+1,v+7,v+1,v+8,v+7]))
		var datos := []
		datos.resize(Mesh.ARRAY_MAX)
		datos[Mesh.ARRAY_VERTEX] = vertices
		datos[Mesh.ARRAY_TEX_UV] = uv
		datos[Mesh.ARRAY_TEX_UV2] = piezas
		datos[Mesh.ARRAY_INDEX] = indices
		_malla_elemental = ArrayMesh.new()
		_malla_elemental.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		_malla_elemental.custom_aabb = AABB(Vector3(-0.8,-0.1,-0.8),Vector3(1.6,1.1,1.6))
	_relieve = MeshInstance3D.new()
	_relieve.name = "RelieveElemental"
	_relieve.mesh = _malla_elemental
	_relieve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_squash.add_child(_relieve)


## Configura (o crea) los emisores del elemento. Neutro, muerte y VFX_ACTIVO = false: no se crea nada.
func _vfx_configurar(p_elem: String) -> void:
	if p_elem == _vfx_elem:
		return
	_vfx_elem = p_elem
	var tipo := int(PATRONES.get(p_elem, 0))
	if VFX_ACTIVO and tipo in [1,2,3,4,5,7,8]:
		if _relieve == null:
			_crear_relieve()
		_relieve.material_override = _material_elemental(p_elem)
	elif _relieve != null:
		_relieve.visible = false
	var lista: Array = VFX.get(p_elem, []) if VFX_ACTIVO else []
	if lista.is_empty() and p_elem != "viento":
		for v in _vfx:
			v.emitting = false
		for c in _vfx_cintas:
			c.visible = false
		return
	if _vfx_nodo == null:
		_vfx_nodo = Node3D.new()
		_vfx_nodo.name = "Vfx"
		_escala.add_child(_vfx_nodo)
	if _sh_vfx == null:
		_sh_vfx = Shader.new()
		_sh_vfx.code = CODIGO_VFX
	for i in lista.size():
		if i >= _vfx.size():
			var np := GPUParticles3D.new()
			np.name = "Particulas" + str(i + 1)
			np.local_coords = true
			np.visibility_aabb = AABB(Vector3(-1.6, -0.8, -1.6), Vector3(3.2, 3.2, 3.2))
			np.draw_order = GPUParticles3D.DRAW_ORDER_INDEX
			np.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			np.draw_pass_1 = q
			_vfx_nodo.add_child(np)
			_vfx.append(np)
		var d: Dictionary = lista[i]
		var gp: GPUParticles3D = _vfx[i]
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
		pm.emission_sphere_radius = 1.0
		pm.emission_shape_scale = Vector3(0.65,0.27,0.48) if tipo >= 7 else VFX_FORMA_EMISION
		pm.emission_shape_offset = VFX_CENTRO
		if tipo == 7:
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
		pm.direction = d["dir"]
		pm.spread = d["spread"]
		pm.initial_velocity_min = float(d["vel"].x) * VFX_VELOCIDAD
		pm.initial_velocity_max = float(d["vel"].y) * VFX_VELOCIDAD
		pm.gravity = (d["grav"] as Vector3) * VFX_VELOCIDAD
		pm.scale_min = float(d["tam"].x) * VFX_TAMANO
		pm.scale_max = float(d["tam"].y) * VFX_TAMANO
		pm.scale_curve = _curva(d["esc"])
		pm.color_ramp = _gradiente(d["colores"])
		pm.angle_min = -float(d["giro"])
		pm.angle_max = float(d["giro"])
		gp.process_material = pm
		gp.amount = maxi(1, roundi(float(d["n"]) * VFX_CANTIDAD))
		gp.lifetime = float(d["vida"]) / VFX_VELOCIDAD
		gp.explosiveness = float(d["expl"])
		gp.randomness = 0.5
		gp.preprocess = float(d["vida"]) * 0.6                    # nace ya con partículas en vuelo
		var m := ShaderMaterial.new()
		m.shader = _sh_vfx
		m.render_priority = -2 if bool(d.get("atras", false)) else 4      # «atrás»: se pinta ANTES que el cuerpo y solo asoma por la silueta (no tapa la cara)
		m.set_shader_parameter("forma", int(d["forma"]))
		(gp.draw_pass_1 as QuadMesh).material = m
		gp.visible = true
	for i in range(lista.size(), _vfx.size()):
		_vfx[i].emitting = false
	if p_elem == "viento":
		_vfx_construir_cintas()
	for c in _vfx_cintas:
		c.visible = p_elem == "viento"


func _vfx_construir_cintas() -> void:
	if not _vfx_cintas.is_empty():
		return
	if _sh_cinta == null:
		_sh_cinta = Shader.new()
		_sh_cinta.code = CODIGO_CINTA
	for d in VFX_CINTAS:
		var n: int = 28
		var vs := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		var arco: float = deg_to_rad(float(d["arco"]))
		var w: float = float(d["ancho"])
		for i in n + 1:
			var u: float = float(i) / n
			var a: float = u * arco
			var r: float = float(d["radio"]) * (1.0 - 0.18 * u)
			var y: float = 0.1 * sin(u * PI * 1.5)
			for k in 2:
				var rr: float = r + (w if k == 1 else -w) * (0.4 + 0.6 * sin(u * PI))
				vs.append(Vector3(cos(a) * rr, y, sin(a) * rr))
				uvs.append(Vector2(u, float(k)))
		for i in n:
			var c0: int = i * 2
			idx.append_array(PackedInt32Array([c0, c0 + 1, c0 + 2, c0 + 1, c0 + 3, c0 + 2]))
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "Cinta" + str(_vfx_cintas.size() + 1)
		mi.mesh = malla
		var m := ShaderMaterial.new()
		m.shader = _sh_cinta
		m.render_priority = 4
		m.set_shader_parameter("color", VFX_COLOR_CINTA.lerp(VientoToy.SOMBRA,0.45))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1.0
		mi.position = VFX_CENTRO + Vector3(0.0, float(d["alto"]) - 0.1, 0.0)
		mi.rotation_degrees = Vector3(float(d["incl"]), 0.0, -float(d["incl"]) * 0.6)
		_vfx_nodo.add_child(mi)
		_vfx_cintas.append(mi)


## Cada fotograma: configura el elemento si cambió, apaga todo al congelar o tras la muerte, y gira las cintas del viento.
func _animar_vfx(delta: float) -> void:
	var quiere: String = elemento if (elemento != "" and _muerte < 0.5) else ""
	if quiere != _vfx_elem:
		_vfx_configurar(quiere)
	if _vfx_nodo == null:
		return
	_vfx_nodo.position = _squash.position
	var activo: bool = quiere != "" and congelado < VFX_TOLERANCIA_CONGELADO and _carga > 0.3 and _squash.visible
	if _relieve != null:
		_relieve.visible = activo and VFX.has(quiere)
	var n_emisores: int = (VFX.get(_vfx_elem, []) as Array).size()
	for i in _vfx.size():
		_vfx[i].emitting = activo and i < n_emisores
		_vfx[i].visible = activo and i < n_emisores
	for i in _vfx_cintas.size():
		var c: MeshInstance3D = _vfx_cintas[i]
		c.visible = activo and _vfx_elem == "viento"
		c.rotation.y += deg_to_rad(float(VFX_CINTAS[i]["vel"])) * delta * VFX_VELOCIDAD


## Cuántos nodos y partículas añade este limo ahora mismo (para medir el coste): [nodos, partículas vivas posibles].
func vfx_coste() -> Array:
	var nodos: int = 0
	var parts: int = 0
	if _vfx_nodo != null:
		nodos = 1 + int(_relieve != null and _relieve.visible)
		for v in _vfx:
			if v.emitting:
				nodos += 1
				parts += v.amount
		for c in _vfx_cintas:
			if c.visible:
				nodos += 1
	return [nodos, parts]


## Hay VFX encendido (emisores emitiendo o cintas visibles).
func vfx_activo() -> bool:
	for v in _vfx:
		if v.emitting:
			return true
	for c in _vfx_cintas:
		if c.visible:
			return true
	return false

# ---------------------------------------------------------------------------------------------------------------------
#  Animación
# ---------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _squash == null:
		return
	_t += delta
	_te += delta
	_g = move_toward(_g, 1.0 if esta_grande() else 0.0, delta / 0.3)
	_destello = move_toward(_destello, 0.0, delta / 0.5)
	_flash_fuerza = move_toward(_flash_fuerza, 0.0, delta / T_FLASH)
	_animar_tamano(delta)
	congelado = move_toward(congelado, _cong_obj, delta / 0.45)
	_carga = move_toward(_carga, _carga_obj, delta / 0.35)
	_temblor = 0.0
	_sx = 1.0
	_sz = 1.0
	_squash.rotation = Vector3.ZERO
	_squash.position = Vector3.ZERO
	var desplaza_x: float = 0.0
	match _estado:
		"reposo":
			_sq = 1.0 + lerpf(0.04, 0.05, _g) * sin(_t * TAU * lerpf(0.8, 0.6, _g)) * (1.0 - congelado)   # el grande respira más lento y más hondo
			_sx = 1.0 / sqrt(_sq)
			_sz = _sx
		"salto":
			_animar_salto()
		"golpe":
			var k: float = _te
			_sq = 1.0 - 0.45 * exp(-5.0 * k) * cos(k * 22.0)
			_sx = 1.0 / sqrt(_sq)
			_sz = _sx
			_temblor = exp(-4.0 * k)
			desplaza_x = sin(k * 70.0) * 0.03 * exp(-5.0 * k)
			if k > 0.7:
				_estado = "reposo"
		"dividir":
			_animar_dividir()
		"sale":
			var k2: float = clampf(_te / 0.42, 0.0, 1.0)
			var e: float = 1.0 - pow(1.0 - k2, 3.0)
			position = _desde + _lado * _sep_hijos * e
			_sq = 0.75 + 0.25 * e + 0.12 * sin(k2 * PI * 2.0) * (1.0 - k2)
			_sx = 1.0 / sqrt(_sq)
			_sz = _sx
			if k2 >= 1.0:
				_estado = "reposo"
		_:
			pass
	_squash.scale = Vector3(_sx, _sq, _sz)
	_squash.position.x += desplaza_x
	_actualizar_aspecto(delta)


func _actualizar_aspecto(delta: float) -> void:
	_aplicar_forma()
	_expresion(delta)
	_animar_burbujas(delta)
	_param("intensidad", _g)
	_param("absorcion", _destello)
	_param("apagada", _muerte)
	_animar_vfx(delta)
	_param("carga", _carga)
	material_punta.set_shader_parameter("corte", 1.0 - smoothstep(0.0, 1.0, congelado))
	_param("congelado", congelado)
	_param("aplastar", _temblor)
	_param("flash_color", _flash_color)
	_param("flash_fuerza", _flash_fuerza)
	_param("tinte_cuerpo", lerpf(TINTE_CUERPO, TINTE_CUERPO_MUERTE, _muerte))
	if _material_ojo != null:
		var color_ojo: Color = BORDES_OJO[""]
		color_ojo = color_ojo.lerp(BORDES_OJO.get(elemento, color_ojo), _carga)
		color_ojo = color_ojo.lerp(BORDES_OJO["hielo"], congelado).lerp(Color("403549"), _muerte)
		_material_ojo.set_shader_parameter("borde", color_ojo)
	_param("rim_color", RIM_NEUTRO.lerp(_rim_elemento(), _carga))
	_param("rim_fuerza", RIM_FUERZA)
	_param("rim_emision", RIM_EMISION * (0.45 if (elemento == "tierra" or elemento == "rayo") else 1.0))
	_param("interior", INTERIOR_OSCURO)
	_param("sombra_toon", SOMBRA_TOON)
	_animar_forma(delta)

func _animar_forma(delta: float) -> void:
	for k in _forma:
		_forma[k] = move_toward(float(_forma[k]), float(_forma_obj[k]), delta / T_FORMA)
	for k in _forma:
		_param("fo_" + String(k), float(_forma[k]))

## Tamaño que se ve: crecimiento elástico (se encoge ~0,1 s, se infla pasándose un ~12 % y se asienta) y pulso de absorción del grande.
func _animar_tamano(delta: float) -> void:
	var factor: float = 1.0
	if _crec_te >= 0.0:
		_crec_te += delta
		var s0: float = _tam_ini * 0.9
		if _crec_te < 0.1:
			_tam_mostrado = lerpf(_tam_ini, s0, _crec_te / 0.1)
		elif _crec_te < T_CRECER:
			var u: float = (_crec_te - 0.1) / (T_CRECER - 0.1)
			var p: float = 1.0 - exp(-3.27 * u) * cos(2.5 * PI * u)      # pico ~+27 % del salto = ~+12 % sobre el tamaño final
			_tam_mostrado = s0 + (tamano - s0) * p
		else:
			_tam_mostrado = tamano
			_crec_te = -1.0
	if _pulso_te >= 0.0:
		_pulso_te += delta
		factor += 0.08 * sin(PI * clampf(_pulso_te / 0.4, 0.0, 1.0))
		if _pulso_te >= 0.4:
			_pulso_te = -1.0
	_escala.scale = Vector3.ONE * _tam_mostrado * factor


## La IA sigue el segmento que comprobó como libre. Solo la malla se aparta
## de él al ladearse, girar o variar la altura. El aviso conserva su destino.
var _acometida := false
var _lado_paso := 1.0

## Fracción horizontal que comparten la animación y la guía de Buscar.
func avance_salto(u: float) -> float:
	match elemento:
		"fuego": return u*u if _acometida else pow(u,1.4)
		"agua": return smoothstep(0.0,1.0,u)
		"tierra": return smoothstep(0.0,0.76,u) if _acometida else u
		"hielo": return 1.0-pow(1.0-u,2.1) if _acometida else smoothstep(0.0,1.0,u)
		"rayo": return smoothstep(0.34,0.90,u) if _acometida else 0.52*smoothstep(0.04,0.32,u)+0.48*smoothstep(0.53,0.86,u)
	return u


func _animar_salto() -> void:
	var ataque := _acometida
	var carga := clampf(_te / _salto_prep,0.0,1.0)
	var u := clampf((_te-_salto_prep)/T_AIRE,0.0,1.0)
	var caida := clampf((_te-_salto_prep-T_AIRE)/T_CAE,0.0,1.0)
	var aire := 4.0*u*(1.0-u)
	var impulso := ALTO_SALTO*_salto_alto*lerpf(1.0,0.6,_g)
	var tensar := carga*carga*(1.0-smoothstep(0.0,0.24,u))
	var altura := aire
	var avance := avance_salto(u)
	var giro := 0.0
	var cabeceo := 0.0
	var balanceo := 0.0
	var lateral := 0.0
	var fondo := lerpf(0.62,0.55,_g)
	var estirar := 1.32
	var aterrizaje := lerpf(0.4,0.55,_g)
	var pulso := sin(TAU*u)
	match elemento:
		"fuego":
			# Ascuas a ras de suelo y cabezazo de cometa.
			altura *= 0.52 if ataque else 0.63
			cabeceo = -0.32*tensar + aire*(0.89 if ataque else 0.45)
			estirar = 1.66 if ataque else 1.38
			fondo = 0.49
			_temblor = 0.48*tensar
		"agua":
			# Oleaje lateral. La cresta se recoge antes de romper.
			altura *= (1.0-0.44*pulso) if ataque else 0.36
			balanceo = 0.43*pulso*_lado_paso
			lateral = _lado_paso*0.19*aire
			cabeceo = -0.26*tensar - (0.78 if ataque else 0.32)*pulso
			fondo = 0.56
			aterrizaje = 0.57
		"tierra":
			# Paso corto y pesado. En ataque se suspende arriba y cae a plomo.
			altura = (1.0-pow(abs(2.0*u-1.0),3.7))*1.28 if ataque else 0.25*aire
			fondo = 0.47
			estirar = 0.98
			aterrizaje = 0.59
			balanceo = 0.22*_lado_paso*aire
			_temblor = 0.35*tensar
		"viento":
			# Planeo en espiral y torbellino cargado.
			altura = pow(aire,0.68)*(1.23 if ataque else 0.84)
			lateral = 0.25*pulso*aire
			giro = TAU*smoothstep(0.0,1.0,u)*(2.0 if ataque else 1.0)-0.9*tensar
			balanceo = 0.32*pulso
			fondo = 0.83
			aterrizaje = 0.22
		"hielo":
			# Patinaje y embestida de punta con frenada seca.
			altura *= 0.20 if ataque else 0.095
			cabeceo = -0.22*tensar + (0.47 if ataque else 0.14)*aire
			balanceo = 0.20*aire*_lado_paso
			fondo = 0.82
			estirar = 1.08
			aterrizaje = 0.20
		"rayo":
			# Dos impulsos al perseguir, un solo latigazo al atacar.
			altura = aire*0.36 if ataque else absf(pulso)*0.20
			lateral = 0.145*sin(4.0*PI*u)*aire
			cabeceo = 0.97*aire if ataque else 0.46*absf(pulso)
			_temblor = 0.95*tensar
			estirar = 1.53
		"sonido":
			# Rebote doble, tres pulsos de anticipación y salto de resonancia.
			altura = aire*(1.0+0.20*cos(4.0*PI*u)) if ataque else absf(pulso)*0.48
			fondo = 0.70
			balanceo = _lado_paso*pulso*0.28
			estirar = 1.20
		"naturaleza":
			# Se inclina como un tallo y da una voltereta sobre la raíz.
			lateral = 0.23*aire*_lado_paso
			altura *= 1.16 if ataque else 0.78
			balanceo = _lado_paso*(0.47*aire-0.36*tensar)
			cabeceo = TAU*smoothstep(0.0,1.0,u) if ataque else -0.42*pulso
			fondo = 0.54
			estirar = 1.18
		_:
			# La neutra conserva el bote elástico, con un salto más amplio al atacar.
			if ataque:
				altura *= 1.18
				estirar = 1.58
				fondo = 0.43
				_temblor = 0.35*tensar
	if _te < _salto_prep:
		_sq = lerpf(1.0,fondo,carga*carga)
	elif u < 1.0:
		position = _origen + _dir*_salto_dist*avance + Vector3.UP*impulso*aire
		_sq = lerpf(fondo,estirar,u/0.25) if u < 0.25 else lerpf(estirar,0.92,(u-0.25)/0.75)
	else:
		position = _origen + _dir*_salto_dist
		_sq = 1.0-aterrizaje*exp(-4.0*caida)*cos(caida*TAU*0.9)
		_temblor = lerpf(0.25,0.6,_g)*(1.0-caida)
	if elemento == "sonido":
		_sq += 0.155*sin(6.0*PI*carga)*carga - 0.21*sin(5.0*PI*u)*aire
	if caida >= 1.0:
		_sq = 1.0
		_estado = "reposo"
		en_salto = false
		salto_terminado.emit()
	_sx = 1.0/sqrt(_sq)
	_sz = _sx
	# Rotación en torno al centro de la gelatina, no alrededor de los pies.
	var pivote := Vector3.UP*0.30*_sq
	_squash.rotation = Vector3(cabeceo,giro,balanceo)
	_squash.position = pivote-_squash.basis.orthonormalized()*pivote
	_squash.position += Vector3(lateral,(altura-aire)*impulso/maxf(_escala.scale.y,0.01),0.0)


func _animar_dividir() -> void:
	var k: float = clampf(_te / T_DIVIDE, 0.0, 1.0)
	var e: float = k * k
	_sx = lerpf(1.0, 1.75, e)
	_sq = lerpf(1.0, 0.62, e)
	_sz = lerpf(1.0, 0.8, e)
	_temblor = e * 0.6
	if _te >= T_DIVIDE and not hijos.is_empty() and not (hijos[0] as Node3D).visible:
		for h in hijos:                                      # los hijos aparecen y salen a los lados mientras el original se deshace
			if is_instance_valid(h):
				var hv: LimoVisual3D = h
				hv.visible = true
				hv._estado = "sale"
				hv._te = 0.0
		dividido.emit(hijos)
	if _te >= T_DIVIDE:
		var f: float = clampf((_te - T_DIVIDE) / 0.16, 0.0, 1.0)
		_sx *= lerpf(1.0, 0.3, f)
		_sq *= lerpf(1.0, 0.2, f)
		_sz *= lerpf(1.0, 0.3, f)
		if f >= 1.0:
			_squash.visible = false
			_estado = "dividido"


## Forma del cuerpo y de lo que lleva dentro según `congelado` (el cubo es más alto y se apoya en y = −0,5 local).
func _aplicar_forma() -> void:
	var c: float = congelado
	var s: Vector3 = ESCALA_CUERPO.lerp(Vector3(0.9, 0.95, 0.9), c)
	_cuerpo.scale = s
	var fondo: float = lerpf(PLANO_BASE, -0.5, c)
	_cuerpo.position = Vector3(0.0, -fondo * s.y, 0.0)
	# La cara avanza hasta la cara del cubo y los ojos se abren («sorprendidos»).
	_cara.position = Vector3(0.0, -0.64 * float(_forma["bajo"]) * (1.0 - c), 0.06 * c)
	for o in _ojos:
		o.scale = Vector3.ONE * (1.0 + 0.18 * c) * (1.0 - 0.1 * _g)      # el grande, con los ojos algo más pequeños, se ve más masivo



func _animar_burbujas(delta: float) -> void:
	var v: float = 1.0 - congelado
	for i in _burbujas.size():
		var d: Vector4 = _datos_burbuja[i]
		var p: Vector3 = _burbujas[i].position
		p.y += d.z * delta * v * (1.0 + (5.0 if _crec_te >= 0.0 else 0.0))      # al crecer suben rápido
		if p.y > 0.1:
			p.y = -0.2
			d.x = _rng.randf_range(0.2, 0.34) * (1.0 if _rng.randf() < 0.5 else -1.0)
			d.y = _rng.randf_range(-0.34, -0.12)
			_datos_burbuja[i] = d
		p.x = d.x + sin(_t * 1.3 + d.w) * 0.02
		p.z = d.y
		_burbujas[i].position = p
