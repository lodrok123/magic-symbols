uniform sampler2D escena_profundidad : hint_depth_texture, repeat_disable, filter_nearest;
uniform float suavidad_contacto = 0.35;

float contacto_suave(vec2 uv, float z_vista, mat4 inversa_proyeccion) {
	if (suavidad_contacto <= 0.0) { return 1.0; }
	float d = textureLod(escena_profundidad, uv, 0.0).r;
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = d * 2.0 - 1.0;
#endif
	vec4 p = inversa_proyeccion * vec4(ndc, 1.0);
	return clamp((-p.z / p.w + z_vista) / suavidad_contacto, 0.0, 1.0);
}
