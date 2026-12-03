// ORILLA CONTRA PARED (3/12/2026, Pablo: «¿por qué la orilla no queda del todo natural?» → «Sí, arréglalo»).
//
// El menisco (franja clara por dentro de la orilla) y la línea de espuma de orilla están pensados para una orilla en PENDIENTE: el fondo
// sube y el agua se queda sin profundidad hasta la tierra. Contra una PARED vertical (el foso de una piscina, un muro) el agua tiene la
// misma profundidad hasta el borde; ahí esa franja salía como un marco lechoso de cristal. Ahora, donde el agua toca pared:
//   · sin menisco ni franja de espuma;
//   · una LÍNEA DE CONTACTO fina y clara justo en el borde (el filo que deja el agua contra la piedra).
// `pared_mapa` (R8, un texel por trocito, filtrado) lo calcula AguaRender3D._actualizar_mascara_pared: 1 en los trocitos con agua que
// tocan un escalón (vecino seco o cerrado con el suelo más alto que `PARED_ESCALON`) o un borde de la simulación, y en ese vecino.
// pared_activa = 0 → como antes.

uniform sampler2D pared_mapa : filter_linear, repeat_disable, hint_default_black;
uniform float pared_activa = 0.0;
uniform float contacto_luz = 0.55;         // espuma de la línea de contacto (0 = sin línea)
uniform float contacto_ancho = 0.35;       // ancho de la línea, en fracción de la transición de orilla

// 0-1: cuánto está este punto junto a una pared.
float junto_a_pared(vec2 xz, float lado) {
	if (pared_activa < 0.5) {
		return 0.0;
	}
	vec2 tam = vec2(textureSize(pared_mapa, 0));
	return texture(pared_mapa, xz / (lado * tam)).r;
}
