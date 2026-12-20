shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float edad = 0.0;
uniform float fase;
uniform float lado;
void vertex() {
	float t = edad;
	float abre = 1.0 - pow(1.0-t, 4.0);
	float centro = 1.0-abs(lado);
	float escala = length(MODEL_MATRIX[0].xyz);
	vec3 o = MODEL_MATRIX[3].xyz;
	o.y += escala * (0.06 + 0.16*abre + t*(0.62+0.47*centro));
	o += INV_VIEW_MATRIX[0].xyz * escala * (0.27*lado*abre + 0.08*t*sin(fase+5.0*t));
	vec2 tam = vec2(0.52+0.42*abre+0.30*t,0.21+0.51*abre+0.82*t);
	VERTEX.xy *= escala*tam;
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(o,1.0));
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	vec2 uv = UV+vec2(fase,edad*0.68);
	float n = texture(ruido,uv*1.35).r;
	float f = texture(ruido,uv*3.1+n*0.34).r;
	p.x += 0.13*sin(p.y*4.2+fase+edad*4.0);
	float d = length(p)+0.62*(0.5-n)+0.33*(0.5-f);
	float aire = smoothstep(0.3,1.0,edad);
	float cuerpo = 1.0-smoothstep(0.33-0.38*aire,0.91,d);
	ALBEDO = mix(vec3(0.36,0.63,0.76),vec3(1.24,1.31,1.32),smoothstep(0.23,0.78,n+0.18*(1.0-UV.y)));
	ALPHA = 0.72*cuerpo*smoothstep(0.0,0.11,edad)*(1.0-smoothstep(0.22,0.98,edad));
}
