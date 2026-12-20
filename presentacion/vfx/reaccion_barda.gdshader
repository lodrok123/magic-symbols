shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled;

// Una capa por armadura. La textura queda anclada a cada pieza al moverse los huesos.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec4 carbon : source_color;
uniform bool piedra;
uniform bool danada;
uniform float golpe = 0.0;
uniform float bloqueo = 0.0;
varying vec3 local_m;

void vertex() {
	local_m = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 color = vec3(0.0);
	float alfa = 0.0;
	if (danada) {
		vec2 uv = vec2(local_m.z + local_m.x * 0.47, local_m.y - local_m.x * 0.62);
		float n = texture(ruido, uv * 0.52).r;
		float veta = piedra ? 1.0 - smoothstep(0.012, 0.058, abs(n - 0.45)) : 1.0 - smoothstep(0.011, 0.040, abs(n - 0.445));
		float inicio = smoothstep(0.47, 1.0, golpe);
		if (piedra) {
			// Polvo calizo breve. Queda el relieve del modelo fracturado.
			color = vec3(1.35, 1.07, 0.65);
			alfa = inicio * (0.32 + 0.45 * borde + 0.23 * veta);
		} else {
			// Un frente caliente se enfría hasta dejar carbón y rescoldos aislados.
			float ascua = veta * (0.50 + 0.50 * smoothstep(0.18, 0.55, texture(ruido, uv * 0.88 + 0.23).r + golpe * 0.26));
			float calor = ascua * (1.03 + golpe * 0.43) + inicio * (0.19 + 0.54 * borde);
			color = carbon.rgb + vec3(1.65, 0.18, 0.009) * calor + vec3(0.6, 0.52, 0.09) * smoothstep(0.83, 1.53, calor);
			alfa = clamp(carbon.a + 0.05 - 0.10 * n + 0.48 * calor, 0.0, 1.0);
		}
	}
	// Un reflejo frío que se retira sin dejar marca indica bloqueo.
	float reflejo = bloqueo * (0.32 + 0.68 * borde);
	ALBEDO = mix(color, vec3(1.05, 1.48, 1.85), reflejo);
	ALPHA = max(alfa, reflejo);
}
