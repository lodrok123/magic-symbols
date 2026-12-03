// ACABADO «C» DEL AGUA (3/12/2026, decisión de Pablo «Sí, monta el C»; ver docs/REVISION_AGUA_JUGABLE_2026-12-03.md).
//
// El agua oficial (A) más lo que la acerca a Echoes of Wisdom, sin depender de hacia dónde mire el sol:
//   · CHISPAS con SOL VIRTUAL: dos mapas de micro-normales (los del laboratorio de referencia, B) inclinan la normal; donde esa normal
//     coincide con una dirección fija «de reflejo» (c_chispa_dir, en mundo, casi vertical) sale una chispa diminuta. Con la luz real el
//     reflejo del sol suele caer fuera de la cámara del juego; con esta dirección virtual siempre hay chispas repartidas, como en Echoes.
//     c_hay_sol (0-1) las apaga sin sol (cueva).
//   · AGUA SOMERA VISIBLE: con poca agua (hasta c_somero_prof u) lo que se ve se aclara y se tiñe de turquesa claro. Antes una lámina de
//     0,2 u era invisible: cantos oscuros sin nada que dijera «agua».
//   · LECHO TEÑIDO: lo visto bajo el agua pasa por una rampa de color (claro turquesa en lo somero → azul en lo hondo), como el lecho de
//     Echoes, que ya es azul; nuestros cantos gris-marrón oscurecían toda el agua.
// El especular ancho de A (las manchas lechosas) se quita desde GDScript con `filtro_espec`; no hace falta código aquí.
// c_activo = 0 → el agua queda exactamente como A.

uniform float c_activo = 0.0;
uniform sampler2D c_micro_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D c_micro_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float c_micro_escala = 2.1;            // u por repetición del primer mapa (el segundo, × 0,61)
uniform float c_micro_fuerza = 0.55;           // cuánto inclinan las micro-normales
uniform vec3 c_chispa_dir = vec3(0.10, 1.0, 0.18);   // «reflejo virtual» en mundo: donde la normal apunta aquí, chispa
uniform float c_chispa_nitidez = 900.0;        // más alto = chispas más pequeñas y escasas
uniform float c_chispa_fuerza = 2.2;           // luz de una chispa entera
uniform vec3 c_chispa_color : source_color = vec3(0.95, 1.0, 1.0);
uniform float c_hay_sol = 1.0;                     // 0 = sin sol (sin chispas)
uniform float c_somero = 1.0;                  // 0 = sin realce de lo somero
uniform float c_somero_prof = 0.45;            // u de agua hasta la que cuenta como somera
uniform vec3 c_somero_color : source_color = vec3(0.50, 0.92, 0.90);  // tinte del agua somera
uniform float c_somero_luz = 0.11;             // luz que suma lo somero (que se lea como agua sobre cantos oscuros)
uniform float c_lecho = 1.0;                   // 0 = sin teñir el lecho
uniform vec3 c_lecho_claro : source_color = vec3(0.92, 1.10, 1.12);   // multiplica lo visto con poca agua
uniform vec3 c_lecho_hondo : source_color = vec3(0.62, 0.92, 1.18);   // y con mucha
uniform float c_lecho_luz = 0.05;              // un poco de luz azulada sumada al lecho (levanta los cantos oscuros)

// 0-1: chispa en este punto. `pm` posición de mundo, `nm` normal de mundo del agua, `prof` u de agua, `t` = TIME.
float c_chispas(vec3 pm, vec3 nm, float prof, float t) {
	vec2 a = texture(c_micro_a, pm.xz / c_micro_escala + t * vec2(0.012, 0.008)).xy * 2.0 - 1.0;
	vec2 b = texture(c_micro_b, pm.xz / (c_micro_escala * 0.61) + t * vec2(-0.009, 0.013) + vec2(0.31, 0.57)).xy * 2.0 - 1.0;
	vec2 m = (a + b) * c_micro_fuerza;
	vec3 n = normalize(vec3(nm.x + m.x, nm.y, nm.z + m.y));
	float al = max(dot(n, normalize(c_chispa_dir)), 0.0);
	float ch = pow(al, c_chispa_nitidez);
	return ch * c_chispa_fuerza * c_hay_sol * smoothstep(0.03, 0.10, prof);
}

// Lo que se ve bajo el agua, con el lecho teñido y lo somero aclarado. `pf` = u de agua sobre lo visto.
vec3 c_visto(vec3 visto, float pf) {
	float hondo = smoothstep(0.08, 0.9, pf);
	vec3 tinte = mix(c_lecho_claro, c_lecho_hondo, hondo);
	vec3 v = mix(visto, visto * tinte + c_lecho_hondo * c_lecho_luz, c_lecho);
	float somero = smoothstep(0.01, 0.05, pf) * (1.0 - smoothstep(c_somero_prof * 0.4, c_somero_prof, pf));
	v = mix(v, v * c_somero_color * 1.15 + c_somero_color * c_somero_luz, somero * c_somero * 0.85);
	return v;
}
