shader_type spatial;
render_mode cull_disabled;

// 27/12/2026 · El trapo rojo anudado a la tapadera. Sin física de telas: cada vértice gira alrededor del nudo según cuánto se mueve (color de vértice rojo:
// 0 en el nudo, 1 en las puntas), así cuelga hacia abajo esté como esté el disco y se retrasa al moverse (el péndulo lo lleva `TapaderaViva3D`). En el suelo
// queda tendido sin hundirse. Desde `calor` 0,6 se le chamuscan las puntas y se encienden.

uniform vec3 color_base : source_color = vec3(0.62, 0.07, 0.05);
uniform sampler2D textura : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float color_vertice = 0.0;
uniform float brillo_frio = 0.10;

uniform mat4 al_disco = mat4(1.0);
uniform mat4 de_disco = mat4(1.0);
uniform vec3 nudo = vec3(0.0);          // en el espacio de la tapadera
uniform vec3 eje = vec3(0.0, 0.0, 1.0); // del giro que lleva el trapo de su reposo a donde cuelga
uniform float angulo = 0.0;
uniform float suelo_y = -100000.0;      // altura del suelo en el mundo
uniform float tendido = 0.0;            // 1 = la tapadera está plana en el suelo
uniform vec3 reposo = vec3(0.0, -1.0, 0.0);   // del nudo a las puntas, tal como viene la malla
uniform vec3 fuera = vec3(1.0, 0.0, 0.0);     // en el mundo y sobre el suelo: hacia dónde se tiende (lo lleva `TapaderaViva3D`, con retraso: lo arrastra)
uniform float calor = 0.0;
uniform float chamusco = 0.0;           // lo más que se ha calentado (lo quemado no vuelve)

varying float peso;
varying vec3 en_disco;

vec3 girar(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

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
	peso = COLOR.r;
	vec3 p = (al_disco * vec4(VERTEX, 1.0)).xyz;
	float a = angulo * smoothstep(0.0, 0.55, peso);
	p = nudo + girar(p - nudo, eje, a);
	// Un flamear mínimo en las puntas.
	p.z += sin(TIME * 3.3 + peso * 4.0 + p.x * 30.0) * 0.005 * peso * (1.0 - tendido);
	en_disco = p;
	vec3 v = (de_disco * vec4(p, 1.0)).xyz;
	vec3 mundo = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	if (suelo_y > -99999.0) {
		// Tendido: la tela se abre sobre el suelo, del nudo hacia fuera del disco, con las colas separadas y algún pliegue.
		vec3 q = (al_disco * vec4(VERTEX, 1.0)).xyz - nudo;
		vec3 a_lo_ancho = normalize(cross(reposo, vec3(0.0, 0.0, 1.0)) + vec3(0.0001));
		float largo = max(dot(q, reposo), -0.02);
		float ancho = dot(q, a_lo_ancho);
		ancho = ancho * (1.0 + 1.7 * peso) + ancho / (abs(ancho) + 0.02) * largo * 0.42 * peso + sin(largo * 27.0) * 0.028 * peso;
		float escala = length((MODEL_MATRIX * de_disco * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
		vec3 nudo_w = (MODEL_MATRIX * de_disco * vec4(nudo, 1.0)).xyz;
		vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), fuera));
		vec3 tela = nudo_w + (fuera * largo * 0.78 + lado * ancho) * escala;
		tela.y = suelo_y + 0.007 + 0.014 * peso * max(0.0, sin(largo * 58.0 + ancho * 45.0)) + abs(q.z) * 0.25 * escala;
		float caida = tendido * smoothstep(0.03, 0.34, peso);
		mundo = mix(mundo, tela, caida);
		mundo.y = max(mundo.y, suelo_y + 0.006);
		v = (inverse(MODEL_MATRIX) * vec4(mundo, 1.0)).xyz;
	}
	VERTEX = v;
	NORMAL = mat3(de_disco) * girar(mat3(al_disco) * NORMAL, eje, a);
	NORMAL = normalize(NORMAL);
	if (suelo_y > -99999.0 && tendido * peso > 0.15) {
		NORMAL = normalize(mix(NORMAL, normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz), tendido * 0.8));
	}
}

void fragment() {
	vec3 base = color_base * texture(textura, UV).rgb * mix(vec3(1.0), COLOR.rgb, color_vertice);
	float trama = 0.86 + 0.28 * ruido(en_disco.xy * 120.0);
	base *= trama;
	float roto = ruido(en_disco.xy * 55.0) * 0.22;
	float quema = smoothstep(0.60, 1.0, chamusco);
	float frente = 1.0 - quema * 0.38;                     // hasta aquí llega lo quemado desde las puntas
	float negro = quema > 0.0 ? smoothstep(frente - 0.16, frente, peso + roto - 0.11) : 0.0;
	ALBEDO = mix(base, vec3(0.012, 0.007, 0.005), negro);
	ROUGHNESS = 1.0;
	float ascua = smoothstep(0.60, 0.72, calor) * quema;
	float filo = exp(-pow((peso + roto - 0.11 - frente) / 0.075, 2.0));
	float vivo = 0.6 + 0.4 * sin(TIME * 11.0 + ruido(en_disco.xy * 40.0) * 9.0);
	EMISSION = base * brillo_frio * (1.0 - negro) + vec3(1.0, 0.17, 0.004) * filo * ascua * vivo * 2.2 + vec3(0.5, 0.02, 0.0) * negro * ascua * smoothstep(0.62, 0.9, ruido(en_disco.xy * 70.0)) * vivo;
}
