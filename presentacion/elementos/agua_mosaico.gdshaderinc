// ESPUMA Y RIZADO SIN MOSAICO (3/12/2026, Pablo: «que no se note el mosaico de la textura»; idea del agua IWS, código nuestro).
//
// La espuma de manchas y el borde salen de un ruido de rejilla cuadrada (`ruido`), y el rizado fino de las ruinas es una textura
// que se repite cada normal_detalle_tam u: los dos dejan ver la cuadrícula (filas y columnas de manchas, el mismo dibujo una y
// otra vez). Aquí cada lectura se hace DOS veces, la segunda girada 60° y desplazada, y se mezclan con un campo lento y
// grande (no sigue la rejilla): en cada sitio domina una orientación distinta y la repetición deja de leerse.
// Lo mismo con las OLAS (`ola_est`, senos fijos): su brillo del sol salía en manchas regulares cada ~3,3 u; ahora `ola_est` mezcla la ola recta
// con la girada (ver `ola_est` en los fragmentos). Medido en herramientas/captura_causticas_estela.gd (caso 4).
// `mosaico_romper` = 0 deja todo como antes. Va DESPUÉS de `ruido` (lo usa).

uniform float mosaico_romper = 1.0;            // 0 = como antes, 1 = las dos lecturas mezcladas
uniform float mosaico_escala = 0.23;           // ciclos por u del campo que decide qué orientación manda (grande: manchas de ~4 u)

const mat2 MOSAICO_GIRO = mat2(vec2(0.5, 0.8660254), vec2(-0.8660254, 0.5));     // 60°

// Peso (0-1) de la lectura girada en `xz`: campo suave de dos senos cruzados, en mundo.
float mosaico_peso(vec2 xz) {
	float s = sin(xz.x * mosaico_escala * 6.2831 * 0.73 + xz.y * mosaico_escala * 6.2831 * 0.41)
			+ sin(xz.x * mosaico_escala * 6.2831 * -0.37 + xz.y * mosaico_escala * 6.2831 * 0.89 + 1.7);
	return smoothstep(-0.6, 0.6, s) * mosaico_romper;
}

// `ruido` sin cuadrícula: la misma media y el mismo rango (0-1), mezcla de la lectura recta y la girada.
float ruido_sm(vec2 p, float peso) {
	float a = ruido(p);
	if (peso <= 0.001) {
		return a;
	}
	return mix(a, ruido(MOSAICO_GIRO * p + vec2(17.31, 5.73)), peso);
}

// Pendiente (xy de -1 a 1) de un mapa de normales que se repite, mezclada con su lectura girada 60°. La lectura girada también
// gira su vector, para que la luz siga viniendo del mismo lado.
vec2 detalle_sm(sampler2D tex, vec2 uv, float peso) {
	vec2 a = texture(tex, uv).xy * 2.0 - 1.0;
	if (peso <= 0.001) {
		return a;
	}
	vec2 b = texture(tex, MOSAICO_GIRO * uv + vec2(0.413, 0.271)).xy * 2.0 - 1.0;
	return mix(a, transpose(MOSAICO_GIRO) * b, peso);
}
