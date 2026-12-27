shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

// RESPLANDOR CONTENIDO detrás de cada cruz de cura: un velo redondo de cara a la cámara. INSTANCE_CUSTOM.z = apagado.
uniform vec3 c_menta : source_color;
uniform float fuerza = 0.34;

varying float apagado;

void vertex() {
	apagado = INSTANCE_CUSTOM.z;
	vec3 esc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * esc.x, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * esc.y, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * esc.z, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float v = pow(clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0), 2.0);
	ALBEDO = c_menta;
	ALPHA = v * fuerza * (1.0 - apagado);
}
